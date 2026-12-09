'use strict';

const fs = require('fs');
const os = require('os');
const path = require('path');
const vscode = require('vscode');

const kinds = [
  { label: 'Script', template: 'script.tpz', identifier: false },
  { label: 'Module', template: 'module.tpz', identifier: true },
  { label: 'GUI application', template: 'application.tpz', identifier: false },
  { label: 'Package manifest', template: 'package.tpk', identifier: true },
];

function render(extensionPath, template, name) {
  return fs.readFileSync(path.join(extensionPath, 'templates', template), 'utf8')
    .split('${NAME}').join(name)
    .split('${USER}').join(os.userInfo().username);
}

function validate(kind, name) {
  const pattern = kind.identifier ? /^[A-Za-z_]\w*$/ : /^[^\\/:*?"<>|]+$/;
  if (pattern.test(name)) return undefined;
  return kind.identifier ? 'Use letters, digits and underscores, not starting with a digit.' : 'Enter a file name.';
}

async function targetFolder(uri) {
  if (uri instanceof vscode.Uri) return uri;
  const folders = vscode.workspace.workspaceFolders || [];
  if (folders.length === 1) return folders[0].uri;
  if (folders.length > 1) {
    const folder = await vscode.window.showWorkspaceFolderPick();
    return folder && folder.uri;
  }
  const picked = await vscode.window.showOpenDialog({
    canSelectFiles: false, canSelectFolders: true, canSelectMany: false, openLabel: 'Create here',
  });
  return picked && picked[0];
}

async function create(extensionPath, folder, kind, name) {
  const target = vscode.Uri.joinPath(folder, `${name}${path.extname(kind.template)}`);
  const edit = new vscode.WorkspaceEdit();
  edit.createFile(target, {
    overwrite: false,
    ignoreIfExists: false,
    contents: Buffer.from(render(extensionPath, kind.template, name), 'utf8'),
  });
  if (!(await vscode.workspace.applyEdit(edit))) {
    await vscode.window.showErrorMessage(`Could not create ${target.fsPath}. Does it already exist?`);
    return undefined;
  }
  await vscode.window.showTextDocument(target);
  return target;
}

async function newFile(extensionPath, uri) {
  const kind = await vscode.window.showQuickPick(kinds, { title: 'New Topaz File' });
  if (!kind) return;

  const name = await vscode.window.showInputBox({
    title: `New Topaz ${kind.label}`,
    prompt: 'Name without extension',
    validateInput: (value) => validate(kind, value.trim()),
  });
  if (!name) return;

  const folder = await targetFolder(uri);
  if (folder) await create(extensionPath, folder, kind, name.trim());
}

module.exports = { newFile, create, kinds };
