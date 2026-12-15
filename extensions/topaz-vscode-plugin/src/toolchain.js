'use strict';

const fs = require('fs');
const path = require('path');
const vscode = require('vscode');

const windows = process.platform === 'win32';

function settings() {
  return vscode.workspace.getConfiguration('topaz');
}

function isFile(file) {
  try {
    return fs.statSync(file).isFile();
  } catch {
    return false;
  }
}

function isDirectory(directory) {
  try {
    return fs.statSync(directory).isDirectory();
  } catch {
    return false;
  }
}

function candidateDirectories() {
  const directories = [];
  const home = process.env.TOPAZ_HOME;
  if (home) directories.push(path.join(home, 'bin'), home);

  if (vscode.workspace.isTrusted) {
    for (const folder of vscode.workspace.workspaceFolders || []) {
      if (folder.uri.scheme !== 'file') continue;
      let current = folder.uri.fsPath;
      for (let level = 0; level < 4; level++) {
        directories.push(path.join(current, 'release', 'bin'));
        const parent = path.dirname(current);
        if (parent === current) break;
        current = parent;
      }
    }
  }

  for (const entry of (process.env.PATH || '').split(path.delimiter)) {
    if (entry && path.isAbsolute(entry)) directories.push(entry);
  }

  return directories;
}

function find(setting, name) {
  const configured = (settings().get(setting) || '').trim();
  if (configured) return isFile(configured) ? configured : undefined;

  const file = windows ? `${name}.exe` : name;
  return candidateDirectories().map((directory) => path.join(directory, file)).find(isFile);
}

function findInterpreter() {
  return find('interpreterPath', 'topaz');
}

function findServer() {
  return find('serverPath', 'topaz-lsp');
}

function findPackages(executable) {
  const configured = (settings().get('packagesPath') || '').trim();
  if (configured) return isDirectory(configured) ? configured : undefined;
  if (!executable) return undefined;
  const sibling = path.join(path.dirname(path.dirname(executable)), 'packages');
  return isDirectory(sibling) ? sibling : undefined;
}

function commonArguments(executable) {
  const result = [];
  const packages = findPackages(executable);
  if (packages) result.push(`--packages=${packages}`);
  const packageSet = (settings().get('packageSet') || '').trim();
  if (packageSet && (vscode.workspace.isTrusted || !vscode.workspace.workspaceFolders)) {
    result.push(`--package-set=${packageSet}`);
  }
  result.push(`--language=${settings().get('messageLanguage')}`);
  return result;
}

async function reportMissing(what, setting) {
  const choice = await vscode.window.showWarningMessage(`Topaz ${what} not found.`, 'Open Settings');
  if (choice) await vscode.commands.executeCommand('workbench.action.openSettings', `topaz.${setting}`);
}

module.exports = { settings, findInterpreter, findServer, findPackages, commonArguments, reportMissing };
