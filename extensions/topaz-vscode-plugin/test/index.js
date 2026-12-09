'use strict';

const fs = require('fs');
const vscode = require('vscode');

const lines = [];
let failures = 0;

function expect(name, condition, details) {
  if (!condition) failures++;
  lines.push(`${condition ? 'ok  ' : 'FAIL'} ${name}${details === undefined ? '' : `: ${details}`}`);
  if (process.env.TOPAZ_TEST_RESULTS) fs.writeFileSync(process.env.TOPAZ_TEST_RESULTS, lines.join('\n') + '\n');
}

const sleep = (milliseconds) => new Promise((resolve) => setTimeout(resolve, milliseconds));

async function until(probe, timeout = 15000) {
  const end = Date.now() + timeout;
  for (;;) {
    const value = await probe();
    if (value || Date.now() > end) return value;
    await sleep(200);
  }
}

const execute = (command, ...args) => vscode.commands.executeCommand(command, ...args);

async function write(uri, text) {
  await vscode.workspace.fs.writeFile(uri, Buffer.from(text, 'utf8'));
}

function runTask(start) {
  return new Promise((resolve) => {
    const subscription = vscode.tasks.onDidEndTaskProcess((event) => {
      subscription.dispose();
      resolve(event.exitCode);
    });
    start();
    setTimeout(() => resolve('timeout'), 30000);
  });
}

async function check() {
  const folder = vscode.workspace.workspaceFolders[0].uri;
  const file = (name) => vscode.Uri.joinPath(folder, name);

  await write(file('Util.tpz'), 'module Util;\n\n{** Twice a number. *}\nfunction Twice(Value: Integer): Integer;\n  Result := Value * 2;\nend;\n');
  const source = [
    'use module Util(Twice);',
    'use Core.Diagnostics(*);',
    '',
    'function Add(Left: Integer, Right: Integer): Integer;',
    'Result := Left + Right;',
    'end;',
    '',
    'var Total := Add(Twice(1), 2);',
    'PrintLine("total ${Total}");',
    '',
  ].join('\n');
  await write(file('main.tpz'), source);

  const document = await vscode.workspace.openTextDocument(file('main.tpz'));
  await vscode.window.showTextDocument(document);
  expect('language id', document.languageId === 'topaz', document.languageId);

  const extension = vscode.extensions.getExtension('Matek0611.topaz');
  const api = await extension.activate();
  await api.ready;
  expect('language server running', api.client.running);

  const uri = document.uri;
  const add = new vscode.Position(7, 14);
  const imported = new vscode.Position(7, 19);

  const hover = await execute('vscode.executeHoverProvider', uri, imported);
  const hoverText = hover.map((item) => item.contents.map((part) => part.value).join(' ')).join(' ');
  expect('hover shows the doc comment', hoverText.includes('Twice a number.') && !hoverText.includes('number. *'));

  const completion = await execute('vscode.executeCompletionItemProvider', uri, new vscode.Position(7, 15));
  expect('completion', completion.items.some((item) => (item.label.label || item.label) === 'Add'), completion.items.length);

  const definition = await execute('vscode.executeDefinitionProvider', uri, imported);
  expect('definition in another file', definition.length > 0 && (definition[0].uri || definition[0].targetUri).path.endsWith('Util.tpz'));

  const references = await execute('vscode.executeReferenceProvider', uri, add);
  expect('references', references.length === 2, references.length);

  const highlights = await execute('vscode.executeDocumentHighlights', uri, add);
  expect('highlights', highlights.length === 2, highlights.length);

  const rename = await execute('vscode.executeDocumentRenameProvider', uri, add, 'Sum');
  expect('rename', rename.entries().length === 1 && rename.entries()[0][1].length === 2);

  const symbols = await execute('vscode.executeDocumentSymbolProvider', uri);
  expect('outline', symbols.some((item) => item.name === 'Add'), symbols.map((item) => item.name).join(', '));

  const folds = await execute('vscode.executeFoldingRangeProvider', uri);
  expect('folding', folds.some((item) => item.start === 3), folds.length);

  const edits = await execute('vscode.executeFormatDocumentProvider', uri, { tabSize: 2, insertSpaces: true });
  expect('formatting indents the body', edits.some((item) => item.newText.includes('  ')), edits.length);

  const tokens = await execute('vscode.provideDocumentSemanticTokens', uri);
  expect('semantic tokens', tokens && tokens.data.length > 0, tokens && tokens.data.length);

  const signature = await execute('vscode.executeSignatureHelpProvider', uri, new vscode.Position(7, 17), '(');
  expect('parameter info', signature && signature.signatures[0].label.includes('Add('));

  const hints = await execute('vscode.executeInlayHintProvider', uri, new vscode.Range(0, 0, document.lineCount, 0));
  expect('inlay hints', hints.length >= 2, hints.map((item) => item.label).join(' '));

  await write(file('broken.tpz'), 'var X := ;\n');
  const broken = await vscode.workspace.openTextDocument(file('broken.tpz'));
  const problems = await until(() => {
    const found = vscode.languages.getDiagnostics(broken.uri);
    return found.length > 0 && found;
  });
  expect('diagnostics while editing', problems, problems && problems[0].message);

  await write(file('fails.tpz'), 'var Y := ;');
  const failed = await runTask(() => execute('topaz.run', file('fails.tpz')));
  const matched = await until(() => {
    const found = vscode.languages.getDiagnostics(file('fails.tpz')).filter((item) => String(item.code).startsWith('TS'));
    return found.length > 0 && found;
  });
  expect('run errors reach the Problems panel', failed !== 0 && matched, matched && matched[0].message);

  const succeeded = await runTask(() => execute('topaz.run', file('main.tpz')));
  expect('run script', succeeded === 0, succeeded);

  await write(file('.vscode/tasks.json'), JSON.stringify({
    version: '2.0.0',
    tasks: [{ label: 'configured', type: 'topaz', script: '${workspaceFolder}/main.tpz', optimizationLevel: 2 }],
  }));
  const configured = await until(async () => (await vscode.tasks.fetchTasks()).find((item) => item.name === 'configured'));
  const ran = configured && await runTask(() => vscode.tasks.executeTask(configured));
  expect('task from tasks.json', ran === 0, `${ran}, found ${Boolean(configured)}, ${configured && JSON.stringify(configured.execution && configured.execution.args)}`);

  for (const [label, name] of [['Script', 'hello'], ['Module', 'Sample'], ['GUI application', 'app'], ['Package manifest', 'Pack']]) {
    const created = await api.createFile(folder, label, name);
    expect(`new ${label}`, created && !(await vscode.workspace.openTextDocument(created)).getText().includes('${'));
  }

  await vscode.workspace.getConfiguration('topaz').update('useLanguageServer', false, vscode.ConfigurationTarget.Workspace);
  await until(() => !api.client.running);
  await sleep(500);
  const fallback = await execute('vscode.executeDocumentSymbolProvider', uri);
  expect('outline without the server', !api.client.running && fallback.some((item) => item.name === 'Add'));
}

exports.run = async function run() {
  try {
    await check();
  } catch (error) {
    expect('unexpected error', false, error.stack);
  }
  if (failures > 0) throw new Error(`${failures} checks failed`);
};
