# Topaz for Visual Studio Code

Support for the [Topaz](https://github.com/Matek0611/Topaz-Interpreter) language (`.tpz` and `.tpk` files).

## Features

- Syntax and semantic highlighting, bracket matching, auto-indent and snippets.
- Through the language server (`topaz-lsp`):
  - diagnostics while typing,
  - completion, hover with doc comments and parameter info,
  - go to definition, find references, highlight occurrences and rename,
  - outline, folding, inlay hints and code formatting.
- A basic outline when the language server is not available.
- **Run Topaz Script** from the editor's run button or the command palette.
- Topaz tasks for `tasks.json`, with the `$topaz` problem matcher.
- **Open Interactive Console** starts the REPL in a terminal.
- **New Topaz File...** creates a script, module, GUI application or package manifest.

## Requirements

You need the `topaz` interpreter, and `topaz-lsp` for the language features. Build them with Lazarus from the repository root:

```
lazbuild interpreter/tpzx/topazx.lpi --bm=Release
lazbuild interpreter/tpzlsp/topazlsp.lpi --bm=Release
```

Each executable is looked up in this order:

1. The path in the `topaz.interpreterPath` or `topaz.serverPath` setting. A path that does not exist is reported, not replaced by another one.
2. `TOPAZ_HOME/bin`, then `TOPAZ_HOME`.
3. `release/bin` in the workspace or up to three folders above it (trusted workspaces only).
4. `PATH`.

Packages are taken from `topaz.packagesPath`, or from the `packages` directory next to the executable's directory.

## Settings

| Setting | Default | Description |
| --- | --- | --- |
| `topaz.interpreterPath` | empty | Path to `topaz`. |
| `topaz.serverPath` | empty | Path to `topaz-lsp`. |
| `topaz.packagesPath` | empty | Packages directory. |
| `topaz.packageSet` | empty | Package set (`.zip` or folder) passed to the interpreter as `--package-set`. |
| `topaz.packageSources` | empty | Extra folders `tpm` searches when installing. |
| `topaz.tpmPath` | empty | Path to tpm's `main.tpz`. |
| `topaz.messageLanguage` | `en` | `en`, `pl` or `auto`. |
| `topaz.useLanguageServer` | `true` | Turn the language server on or off. |
| `topaz.indentWidth` | `2` | Indent width used by the formatter. |

**Restart Language Server** starts the server again, for example after rebuilding it.

## Tasks

```json
{
  "version": "2.0.0",
  "tasks": [
    {
      "label": "run main",
      "type": "topaz",
      "script": "${workspaceFolder}/main.tpz",
      "args": ["first", "second"],
      "optimizationLevel": 2
    }
  ]
}
```

`interpreterOptions`, `cwd` and `env` are also accepted. The working directory defaults to the script's directory.

## Limitations

- There is no debugger.
- Find references and rename work within one file.
- Run errors appear in the Problems panel when the interpreter reports a file and line. It does for compile errors, but not for every runtime error.

## Development

The extension is plain JavaScript with no dependencies and no build step.

- Press `F5` with this folder open to try it in an Extension Development Host.
- `python package.py` builds `dist/topaz-<version>.vsix`. It also refreshes the grammar from `../shared`.
- `python test/run.py` runs the integration tests in a separate VS Code profile. The VS Code, interpreter and server paths can be passed as arguments.

Install the package with **Extensions: Install from VSIX...** or:

```
code --install-extension dist/topaz-2026.1.0.vsix
```

## Packages

The **Topaz Packages** view in the Explorer lists installed packages and their requirements. The `Topaz: Install Package...`, `Install Package from Archive...`, `Uninstall Package...`, `Check Package Requirements`, `Pack Package Folder...` and `Add Package Source...` commands run the `tpm` package manager (`release/tools/tpm`).
