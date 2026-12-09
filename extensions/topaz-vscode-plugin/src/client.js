'use strict';

const vscode = require('vscode');
const { Connection } = require('./rpc');
const toolchain = require('./toolchain');

const selector = [
  { language: 'topaz', scheme: 'file' },
  { language: 'topaz', scheme: 'untitled' },
];

const position = (value) => new vscode.Position(value.line, value.character);
const range = (value) => new vscode.Range(position(value.start), position(value.end));
const location = (value) => new vscode.Location(vscode.Uri.parse(value.uri), range(value.range));
const textEdit = (value) => new vscode.TextEdit(range(value.range), value.newText);
const markdown = (value) => new vscode.MarkdownString(typeof value === 'string' ? value : value.value);

const locationParams = (document, at) => ({
  textDocument: { uri: document.uri.toString() },
  position: { line: at.line, character: at.character },
});

const documentParams = (document) => ({ textDocument: { uri: document.uri.toString() } });

function symbol(value) {
  const result = new vscode.DocumentSymbol(
    value.name, value.detail || '', value.kind - 1, range(value.range), range(value.selectionRange));
  result.children = (value.children || []).map(symbol);
  return result;
}

const foldingKinds = {
  comment: vscode.FoldingRangeKind.Comment,
  imports: vscode.FoldingRangeKind.Imports,
  region: vscode.FoldingRangeKind.Region,
};

class LanguageClient {
  constructor(output) {
    this.output = output;
    this.diagnostics = vscode.languages.createDiagnosticCollection('topaz');
    this.disposables = [];
    this.timers = new Map();
    this.opened = new Set();
    this.connection = undefined;
    this.crashes = 0;
    this.queue = Promise.resolve();
  }

  get running() {
    return this.connection !== undefined;
  }

  log(text) {
    this.output.appendLine(text);
  }

  start() {
    this.queue = this.queue.then(() => this.launch()).catch((error) => this.log(error.message));
    return this.queue;
  }

  stop() {
    this.queue = this.queue.then(() => this.shutdown()).catch((error) => this.log(error.message));
    return this.queue;
  }

  restart() {
    this.crashes = 0;
    this.stop();
    return this.start();
  }

  async launch() {
    if (this.connection || !toolchain.settings().get('useLanguageServer')) return;

    const server = toolchain.findServer();
    if (!server) {
      this.log('The topaz-lsp executable was not found.');
      if (!this.reportedMissing) {
        this.reportedMissing = true;
        toolchain.reportMissing('language server (topaz-lsp)', 'serverPath');
      }
      return;
    }

    const args = toolchain.commonArguments(server);
    const folder = (vscode.workspace.workspaceFolders || []).find((item) => item.uri.scheme === 'file');
    this.log(`Starting ${server} ${args.join(' ')}`);

    const connection = new Connection(server, args, folder && folder.uri.fsPath,
      (text) => this.log(text), (reason) => this.crashed(connection, reason));

    const result = await connection.request('initialize', {
      processId: process.pid,
      rootUri: folder ? folder.uri.toString() : null,
      initializationOptions: { indentWidth: toolchain.settings().get('indentWidth') },
      capabilities: {
        textDocument: { documentSymbol: { hierarchicalDocumentSymbolSupport: true } },
      },
    });
    connection.notify('initialized', {});

    this.connection = connection;
    this.register(result.capabilities);
    vscode.workspace.textDocuments.forEach((document) => this.open(document));
    this.log('Language server is running.');
  }

  crashed(connection, reason) {
    if (this.connection !== connection) return;
    this.log(`Language server stopped: ${reason}`);
    this.release();
    if (++this.crashes <= 3) this.start();
    else vscode.window.showErrorMessage('The Topaz language server keeps stopping. See the Topaz output channel.');
  }

  release() {
    this.connection = undefined;
    this.disposables.forEach((item) => item.dispose());
    this.disposables = [];
    this.timers.forEach((timer) => clearTimeout(timer));
    this.timers.clear();
    this.opened.clear();
    this.diagnostics.clear();
    if (this.onStopped) this.onStopped();
  }

  async shutdown() {
    const connection = this.connection;
    if (!connection) return;
    this.release();
    await connection.dispose();
  }

  async request(method, params, token) {
    if (!this.connection || (token && token.isCancellationRequested)) return undefined;
    const result = await this.connection.request(method, params);
    return token && token.isCancellationRequested ? undefined : result;
  }

  handles(document) {
    return vscode.languages.match(selector, document) > 0;
  }

  open(document) {
    const uri = document.uri.toString();
    if (!this.connection || !this.handles(document) || this.opened.has(uri)) return;
    this.opened.add(uri);
    this.connection.notify('textDocument/didOpen', {
      textDocument: { uri, languageId: 'topaz', version: document.version, text: document.getText() },
    });
    this.schedule(document, 0);
  }

  change(document) {
    const uri = document.uri.toString();
    if (!this.connection || !this.opened.has(uri)) return;
    this.connection.notify('textDocument/didChange', {
      textDocument: { uri, version: document.version },
      contentChanges: [{ text: document.getText() }],
    });
    this.schedule(document, 400);
  }

  close(document) {
    const uri = document.uri.toString();
    if (!this.connection || !this.opened.delete(uri)) return;
    clearTimeout(this.timers.get(uri));
    this.timers.delete(uri);
    this.diagnostics.delete(document.uri);
    this.connection.notify('textDocument/didClose', documentParams(document));
  }

  schedule(document, delay) {
    const uri = document.uri.toString();
    clearTimeout(this.timers.get(uri));
    this.timers.set(uri, setTimeout(() => this.check(document), delay));
  }

  async check(document) {
    const version = document.version;
    try {
      const report = await this.request('textDocument/diagnostic', documentParams(document));
      if (!report || document.isClosed || document.version !== version) return;
      this.diagnostics.set(document.uri, report.items.map((item) => {
        const result = new vscode.Diagnostic(range(item.range), item.message, (item.severity || 1) - 1);
        result.source = 'topaz';
        if (item.code !== undefined) result.code = item.code;
        return result;
      }));
    } catch (error) {
      this.log(`Diagnostics: ${error.message}`);
    }
  }

  register(capabilities) {
    const languages = vscode.languages;
    const add = (item) => this.disposables.push(item);
    const ask = (method, params, token) => this.request(`textDocument/${method}`, params, token);

    add(vscode.workspace.onDidOpenTextDocument((document) => this.open(document)));
    add(vscode.workspace.onDidChangeTextDocument((event) => {
      if (event.contentChanges.length > 0) this.change(event.document);
    }));
    add(vscode.workspace.onDidCloseTextDocument((document) => this.close(document)));
    add(vscode.workspace.onDidSaveTextDocument((saved) => {
      if (!this.handles(saved)) return;
      vscode.workspace.textDocuments
        .filter((document) => this.opened.has(document.uri.toString()))
        .forEach((document) => this.schedule(document, 100));
    }));

    add(languages.registerCompletionItemProvider(selector, {
      provideCompletionItems: async (document, at, token) => {
        const result = await ask('completion', locationParams(document, at), token);
        const items = Array.isArray(result) ? result : (result && result.items) || [];
        return items.map((value) => {
          const item = new vscode.CompletionItem(value.label, (value.kind || 1) - 1);
          item.detail = value.detail;
          if (value.documentation) item.documentation = markdown(value.documentation);
          if (value.insertText) item.insertText = value.insertText;
          return item;
        });
      },
    }, ...capabilities.completionProvider.triggerCharacters));

    add(languages.registerHoverProvider(selector, {
      provideHover: async (document, at, token) => {
        const result = await ask('hover', locationParams(document, at), token);
        return result ? new vscode.Hover(markdown(result.contents)) : undefined;
      },
    }));

    add(languages.registerSignatureHelpProvider(selector, {
      provideSignatureHelp: async (document, at, token) => {
        const result = await ask('signatureHelp', locationParams(document, at), token);
        if (!result) return undefined;
        const help = new vscode.SignatureHelp();
        help.signatures = result.signatures.map((value) => {
          const signature = new vscode.SignatureInformation(value.label);
          signature.parameters = (value.parameters || []).map((item) => new vscode.ParameterInformation(item.label));
          return signature;
        });
        help.activeSignature = result.activeSignature || 0;
        help.activeParameter = result.activeParameter || 0;
        return help;
      },
    }, ...capabilities.signatureHelpProvider.triggerCharacters));

    add(languages.registerDefinitionProvider(selector, {
      provideDefinition: async (document, at, token) => {
        const result = await ask('definition', locationParams(document, at), token);
        if (!result) return undefined;
        return (Array.isArray(result) ? result : [result]).map(location);
      },
    }));

    add(languages.registerReferenceProvider(selector, {
      provideReferences: async (document, at, context, token) => {
        const params = { ...locationParams(document, at), context };
        return ((await ask('references', params, token)) || []).map(location);
      },
    }));

    add(languages.registerDocumentHighlightProvider(selector, {
      provideDocumentHighlights: async (document, at, token) => {
        const result = await ask('documentHighlight', locationParams(document, at), token);
        return (result || []).map((value) => new vscode.DocumentHighlight(range(value.range), (value.kind || 1) - 1));
      },
    }));

    add(languages.registerRenameProvider(selector, {
      prepareRename: async (document, at, token) => {
        const result = await ask('prepareRename', locationParams(document, at), token);
        if (!result) throw new Error('This element cannot be renamed.');
        return { range: range(result.range), placeholder: result.placeholder };
      },
      provideRenameEdits: async (document, at, newName, token) => {
        const result = await ask('rename', { ...locationParams(document, at), newName }, token);
        if (!result) return undefined;
        const edit = new vscode.WorkspaceEdit();
        for (const [uri, edits] of Object.entries(result.changes || {})) {
          edit.set(vscode.Uri.parse(uri), edits.map(textEdit));
        }
        return edit;
      },
    }));

    add(languages.registerInlayHintsProvider(selector, {
      provideInlayHints: async (document, visible, token) => {
        const params = {
          ...documentParams(document),
          range: {
            start: { line: visible.start.line, character: visible.start.character },
            end: { line: visible.end.line, character: visible.end.character },
          },
        };
        return ((await ask('inlayHint', params, token)) || []).map((value) => {
          const hint = new vscode.InlayHint(position(value.position), value.label, value.kind);
          hint.paddingRight = value.paddingRight;
          return hint;
        });
      },
    }));

    add(languages.registerDocumentSymbolProvider(selector, {
      provideDocumentSymbols: async (document, token) =>
        ((await ask('documentSymbol', documentParams(document), token)) || []).map(symbol),
    }, { label: 'Topaz' }));

    add(languages.registerDocumentFormattingEditProvider(selector, {
      provideDocumentFormattingEdits: async (document, options, token) => {
        const params = {
          ...documentParams(document),
          options: { tabSize: options.tabSize, insertSpaces: options.insertSpaces },
        };
        return ((await ask('formatting', params, token)) || []).map(textEdit);
      },
    }));

    add(languages.registerFoldingRangeProvider(selector, {
      provideFoldingRanges: async (document, context, token) =>
        ((await ask('foldingRange', documentParams(document), token)) || []).map((value) =>
          new vscode.FoldingRange(value.startLine, value.endLine, foldingKinds[value.kind])),
    }));

    const legend = new vscode.SemanticTokensLegend(
      capabilities.semanticTokensProvider.legend.tokenTypes,
      capabilities.semanticTokensProvider.legend.tokenModifiers);
    add(languages.registerDocumentSemanticTokensProvider(selector, {
      provideDocumentSemanticTokens: async (document, token) => {
        const result = await ask('semanticTokens/full', documentParams(document), token);
        return result ? new vscode.SemanticTokens(new Uint32Array(result.data)) : undefined;
      },
    }, legend));
  }

  dispose() {
    this.stop().then(() => this.diagnostics.dispose());
    return this.queue;
  }
}

module.exports = { LanguageClient, selector };
