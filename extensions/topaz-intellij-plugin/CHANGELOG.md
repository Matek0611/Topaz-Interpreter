<!-- Keep a Changelog guide -> https://keepachangelog.com -->

# Topaz-intellij-plugin Changelog

## [Unreleased]

### Added

- Topaz Packages tool window backed by the `tpm` package manager, and package set and `tpm.tpz` settings (`--package-set` for run configurations).
- Language server support through `topaz-lsp`: completion, diagnostics, documentation, navigation, rename,
  structure, folding, formatting, semantic highlighting, parameter info and inlay hints.
- Settings page for the interpreter, language server and packages paths.
- Run configurations, gutter run icon, clickable error locations and an interactive console.
- New file templates and live templates.
- Comment and bracket handling.

### Fixed

- A `{** ... }` documentation comment no longer colours the rest of the file as a comment.
- Highlighting for `??`, `..`, `#[`, `extension` and type declarations.
