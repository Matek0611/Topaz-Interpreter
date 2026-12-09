# Topaz for IntelliJ

Topaz language support for IntelliJ based IDEs, version 2025.3 and newer.

## Features

| Feature | Needs |
|---|---|
| Syntax highlighting, bracket matching, commenting | nothing |
| Live templates: `fun`, `comp`, `ife`, `fori`, `forin`, `wh`, `rep`, `case`, `trye`, `tryf`, `ext`, `pl` | nothing |
| New &#124; Topaz File: script, module, GUI application, package manifest | nothing |
| Run configurations, gutter run icon, clickable error locations | `topaz` |
| Tools &#124; Topaz Interactive Console | `topaz` |
| Completion, diagnostics, quick documentation, parameter info, inlay hints | `topaz-lsp` |
| Go to declaration (also into packages and modules), find usages, rename | `topaz-lsp` |
| Structure view, folding, formatting, semantic highlighting | `topaz-lsp` |

Without the language server, a basic structure view and folding are still provided.

Rename and find usages work within one file. Renaming from the editor needs IDE 2026.1 or newer.
There is no debugger.

The language server features use the IDE's built-in LSP client, so they are available only in IDEs that include it.

## Setting up

1. Build the interpreter and the language server (`interpreter/tpzlsp/topazlsp.lpi`, build mode `Release`).
2. Open **Settings &#124; Languages & Frameworks &#124; Topaz** and set the paths, or leave them empty.

Empty paths are searched, in this order, in `TOPAZ_HOME`, in `release/bin` of a trusted project (or of up to three
parent directories) and on `PATH`. The packages directory defaults to `packages` next to the executable's directory.

## Local modules

A module beside the importing file is imported with:

```
use module MyModule(*);
```

A module in a subfolder is imported with `use module MyModule(*) in 'folder';`. A relative `in` path that exists
under the current working directory takes precedence over one beside the importing file.

## Building the plugin

```powershell
./gradlew.bat buildPlugin
```

The archive is written to `build/distributions`. Install it with
**Settings &#124; Plugins &#124; gear icon &#124; Install Plugin from Disk**.

If the build fails with `Failed to delete one or more files`, a file synchronisation client (such as OneDrive)
is holding the `build` directory. Pause it, or move the build directory elsewhere.

## Layout

```
src/main/java/matek0611/    plugin sources
src/main/resources/         plugin.xml, lsp.xml, templates, TextMate bundle
../shared/                  TextMate grammar, copied into the bundle at build time
```
