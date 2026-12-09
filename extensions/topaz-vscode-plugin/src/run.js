'use strict';

const path = require('path');
const vscode = require('vscode');
const toolchain = require('./toolchain');

function resolve(value, folder) {
  if (value.includes('${') || path.isAbsolute(value) || !folder) return value;
  return path.join(folder.uri.fsPath, value);
}

function createTask(definition, scope, name) {
  const interpreter = toolchain.findInterpreter();
  if (!interpreter) return undefined;

  const folder = typeof scope === 'object' ? scope : undefined;
  const script = resolve(definition.script, folder);
  const args = toolchain.commonArguments(interpreter);
  if (definition.optimizationLevel !== undefined) {
    args.push(`--optimization-level=${definition.optimizationLevel}`);
  }
  args.push(...(definition.interpreterOptions || []), script, ...(definition.args || []));

  let cwd = definition.cwd && resolve(definition.cwd, folder);
  if (!cwd) cwd = script === '${file}' ? '${fileDirname}' : path.dirname(script);

  const task = new vscode.Task(definition, scope, name || `Run ${path.basename(script)}`, 'topaz',
    new vscode.ProcessExecution(interpreter, args, { cwd, env: definition.env }), ['$topaz']);
  task.presentationOptions = { clear: true, focus: true, showReuseMessage: false };
  return task;
}

const taskProvider = {
  provideTasks: () => [],
  resolveTask(task) {
    return task.definition.script ? createTask(task.definition, task.scope, task.name) : undefined;
  },
};

async function requireTrust() {
  if (vscode.workspace.isTrusted) return true;
  await vscode.window.showWarningMessage('Trust this workspace to run Topaz code.');
  return false;
}

async function run(uri) {
  if (!(await requireTrust())) return undefined;

  const editor = vscode.window.activeTextEditor;
  const target = uri instanceof vscode.Uri ? uri : editor && editor.document.uri;
  if (!target || target.scheme !== 'file') {
    await vscode.window.showWarningMessage('Save the Topaz script before running it.');
    return undefined;
  }

  const document = await vscode.workspace.openTextDocument(target);
  if (document.isDirty && !(await document.save())) return undefined;

  const scope = vscode.workspace.getWorkspaceFolder(target) || vscode.TaskScope.Global;
  const task = createTask({ type: 'topaz', script: target.fsPath }, scope);
  if (!task) {
    await toolchain.reportMissing('interpreter', 'interpreterPath');
    return undefined;
  }
  return vscode.tasks.executeTask(task);
}

async function repl() {
  if (!(await requireTrust())) return undefined;

  const interpreter = toolchain.findInterpreter();
  if (!interpreter) {
    await toolchain.reportMissing('interpreter', 'interpreterPath');
    return undefined;
  }

  const folder = (vscode.workspace.workspaceFolders || [])[0];
  const terminal = vscode.window.createTerminal({
    name: 'Topaz REPL',
    shellPath: interpreter,
    shellArgs: [...toolchain.commonArguments(interpreter), '--interactive'],
    cwd: folder && folder.uri,
  });
  terminal.show();
  return terminal;
}

module.exports = { run, repl, taskProvider };
