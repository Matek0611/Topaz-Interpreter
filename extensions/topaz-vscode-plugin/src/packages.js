'use strict';

const childProcess = require('child_process');
const fs = require('fs');
const path = require('path');
const vscode = require('vscode');
const toolchain = require('./toolchain');

function findTpm(interpreter) {
  const configured = (toolchain.settings().get('tpmPath') || '').trim();
  if (configured) return fs.existsSync(configured) ? configured : undefined;
  const candidates = [];
  if (process.env.TOPAZ_HOME) candidates.push(path.join(process.env.TOPAZ_HOME, 'tools', 'tpm', 'tpm.tpz'));
  if (interpreter) candidates.push(path.join(path.dirname(path.dirname(interpreter)), 'tools', 'tpm', 'tpm.tpz'));
  if (vscode.workspace.isTrusted) {
    for (const folder of vscode.workspace.workspaceFolders || []) {
      if (folder.uri.scheme === 'file') candidates.push(path.join(folder.uri.fsPath, 'release', 'tools', 'tpm', 'tpm.tpz'));
    }
  }
  return candidates.find((candidate) => fs.existsSync(candidate));
}

function context() {
  const interpreter = toolchain.findInterpreter();
  if (!interpreter) return { error: ['interpreter', 'interpreterPath'] };
  const script = findTpm(interpreter);
  if (!script) return { error: ['package manager (tpm.tpz)', 'tpmPath'] };
  const packages = toolchain.findPackages(interpreter);
  if (!packages) return { error: ['packages folder', 'packagesPath'] };
  return { interpreter, script, packages };
}

function tpm(args) {
  const found = context();
  if (found.error) return Promise.reject(Object.assign(new Error('missing'), { missing: found.error }));
  const sources = toolchain.settings().get('packageSources') || [];
  return new Promise((resolve, reject) => {
    childProcess.execFile(found.interpreter, [`--packages=${found.packages}`, found.script,
      ...sources.map((source) => `--source=${source}`), ...args],
    { windowsHide: true, maxBuffer: 16 * 1024 * 1024 }, (error, stdout, stderr) => {
      const output = `${stdout}${stderr}`.trim();
      if (error) reject(Object.assign(new Error(output || error.message), { output }));
      else resolve(output);
    });
  });
}

async function installed() {
  const text = await tpm(['--json', 'list']);
  return JSON.parse(text.slice(text.indexOf('[')));
}

class PackageTree {
  constructor() {
    this.emitter = new vscode.EventEmitter();
    this.onDidChangeTreeData = this.emitter.event;
  }

  refresh() {
    this.emitter.fire();
  }

  getTreeItem(item) {
    return item;
  }

  async getChildren(parent) {
    if (parent) {
      return (parent.info.requires || []).map((need) => {
        const child = new vscode.TreeItem(`requires ${need}`);
        child.iconPath = new vscode.ThemeIcon('link');
        return child;
      });
    }
    try {
      return (await installed()).map((info) => {
        const item = new vscode.TreeItem(info.name,
          info.requires.length ? vscode.TreeItemCollapsibleState.Collapsed : vscode.TreeItemCollapsibleState.None);
        item.description = info.version;
        item.tooltip = `${info.description}\n${info.path}`;
        item.contextValue = 'topazPackage';
        item.iconPath = new vscode.ThemeIcon('package');
        item.info = info;
        return item;
      });
    } catch (error) {
      if (error.missing) return [];
      const item = new vscode.TreeItem('Could not read the installed packages');
      item.tooltip = error.message;
      return [item];
    }
  }
}

async function report(action, error) {
  if (error.missing) {
    await toolchain.reportMissing(error.missing[0], error.missing[1]);
    return;
  }
  await vscode.window.showErrorMessage(`Topaz: ${action} failed. ${error.message}`);
}

function register(extensionContext, output) {
  const tree = new PackageTree();

  const perform = async (title, args) => {
    try {
      const text = await vscode.window.withProgress(
        { location: vscode.ProgressLocation.Notification, title }, () => tpm(args));
      output.appendLine(text);
      tree.refresh();
      return text;
    } catch (error) {
      output.appendLine(error.message);
      await report(title, error);
      return undefined;
    }
  };

  const pick = async (placeHolder, target) => {
    if (target && target.info) return target.info.name;
    try {
      const items = (await installed()).map((info) => ({ label: info.name, description: info.version, detail: info.description }));
      const chosen = await vscode.window.showQuickPick(items, { placeHolder });
      return chosen && chosen.label;
    } catch (error) {
      await report('Listing packages', error);
      return undefined;
    }
  };

  extensionContext.subscriptions.push(
    vscode.window.registerTreeDataProvider('topazPackages', tree),
    vscode.commands.registerCommand('topaz.packages.refresh', () => tree.refresh()),
    vscode.commands.registerCommand('topaz.packages.install', async () => {
      const value = await vscode.window.showInputBox({
        prompt: 'Package name, .tpkg archive or package folder to install',
        placeHolder: 'REST',
      });
      if (value && value.trim()) await perform(`Installing ${value.trim()}`, ['install', value.trim()]);
    }),
    vscode.commands.registerCommand('topaz.packages.installArchive', async () => {
      const files = await vscode.window.showOpenDialog({ canSelectMany: false, filters: { 'Topaz packages': ['tpkg'] } });
      if (files && files[0]) await perform('Installing package', ['install', files[0].fsPath]);
    }),
    vscode.commands.registerCommand('topaz.packages.uninstall', async (target) => {
      const name = await pick('Package to uninstall', target);
      if (name) await perform(`Removing ${name}`, ['uninstall', name]);
    }),
    vscode.commands.registerCommand('topaz.packages.show', async (target) => {
      const name = await pick('Package to show', target);
      if (!name) return;
      try {
        output.appendLine(await tpm(['show', name]));
        output.show(true);
      } catch (error) {
        await report('Showing the package', error);
      }
    }),
    vscode.commands.registerCommand('topaz.packages.check', async () => {
      try {
        const text = await tpm(['check']);
        await vscode.window.showInformationMessage(text);
      } catch (error) {
        output.appendLine(error.output || error.message);
        output.show(true);
        await vscode.window.showWarningMessage('Some package requirements are not satisfied. See the Topaz output.');
      }
    }),
    vscode.commands.registerCommand('topaz.packages.pack', async (uri) => {
      const folders = uri instanceof vscode.Uri ? [uri] : await vscode.window.showOpenDialog({
        canSelectFiles: false, canSelectFolders: true, canSelectMany: false, openLabel: 'Pack package folder',
      });
      if (folders && folders[0]) await perform('Packing', ['pack', folders[0].fsPath, `--output=${path.dirname(folders[0].fsPath)}`]);
    }),
    vscode.commands.registerCommand('topaz.packages.addSource', async () => {
      const folders = await vscode.window.showOpenDialog({
        canSelectFiles: false, canSelectFolders: true, canSelectMany: false, openLabel: 'Use as package source',
      });
      if (folders && folders[0]) await perform('Adding a package source', ['source', 'add', folders[0].fsPath]);
    }),
    vscode.workspace.onDidChangeConfiguration((event) => {
      if (event.affectsConfiguration('topaz.packagesPath') || event.affectsConfiguration('topaz.packageSources')) tree.refresh();
    }),
  );
  return tree;
}

module.exports = { register, tpm, installed, findTpm };
