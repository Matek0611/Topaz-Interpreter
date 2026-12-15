'use strict';

const vscode = require('vscode');
const { LanguageClient, selector } = require('./client');
const { newFile, create, kinds } = require('./newFile');
const outline = require('./outline');
const { run, repl, taskProvider } = require('./run');
const packages = require('./packages');

let client;

function activate(context) {
  const output = vscode.window.createOutputChannel('Topaz');
  client = new LanguageClient(output);

  let fallback;
  const useFallback = (wanted) => {
    if (wanted && !fallback) {
      fallback = vscode.languages.registerDocumentSymbolProvider(selector, outline);
    } else if (!wanted && fallback) {
      fallback.dispose();
      fallback = undefined;
    }
  };
  client.onStopped = () => useFallback(true);

  const sync = () => useFallback(!client.running);
  const start = () => client.start().then(sync);
  const restart = () => client.restart().then(sync);

  context.subscriptions.push(
    output,
    { dispose: () => useFallback(false) },
    vscode.commands.registerCommand('topaz.run', run),
    vscode.commands.registerCommand('topaz.repl', repl),
    vscode.commands.registerCommand('topaz.newFile', (uri) => newFile(context.extensionPath, uri)),
    vscode.commands.registerCommand('topaz.restartServer', restart),
    vscode.tasks.registerTaskProvider('topaz', taskProvider),
    vscode.workspace.onDidChangeConfiguration((event) => {
      if (event.affectsConfiguration('topaz')) restart();
    }),
    vscode.workspace.onDidGrantWorkspaceTrust(restart),
  );

  packages.register(context, output);

  const ready = start();

  return {
    client,
    ready,
    createFile: (folder, label, name) =>
      create(context.extensionPath, folder, kinds.find((kind) => kind.label === label), name),
  };
}

function deactivate() {
  return client && client.dispose();
}

module.exports = { activate, deactivate };
