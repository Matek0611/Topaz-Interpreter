# tpm, the Topaz package manager

`tpm` installs, removes and inspects Topaz packages, much like `pip` does for Python. It is written in Topaz and runs on the interpreter. `main.tpz` reads the command line, the modules are the `Tpm` package in `packages`:

```
topaz -m tpm [options] command [arguments]
```

The interpreter's packages folder is the target. Pass it with `--packages=DIR` (the default is the folder the interpreter loads packages from, normally `packages` beside `bin`).

## Commands

| Command | Meaning |
| --- | --- |
| `install NAME` | Find `NAME` in the sources and install it with everything it `requires` |
| `install FILE.tpkg` or `install FOLDER` | Install a package archive or a package folder |
| `uninstall NAME` | Remove a package. Refused while another installed package requires it (`--force` overrides) |
| `list` | List installed packages (`--json` for tools) |
| `show NAME` | Name, version, description, requirements and who requires it |
| `search TEXT` | Search the sources by name, description and keywords |
| `check` | Verify that the `requires` of every installed package are satisfied |
| `pack FOLDER [--output=DIR]` | Create `Name-Version.tpkg` from a package folder |
| `source list`, `source add DIR`, `source remove DIR` | Manage the folders `install` searches |

Other options: `--source=DIR` (search one more folder for this run), `--reinstall`.

## Sources and archives

A source is a folder. It can hold `.tpkg` archives named `Name-Version.tpkg`, and package folders that contain a `package.tpk`. For example `release/packages` is itself a valid source:

```
topaz -m tpm --packages=my/packages --source=release/packages install REST
```

A `.tpkg` is a zip archive with one top level folder, the package folder. Create one with `tpm pack`. Archives with absolute paths or `..` entries are rejected.

## Requirements

A package manifest states what it needs:

```
requires := 'StdC' >= '1.0', 'AppKit';
```

Operators are `<`, `<=`, `>`, `>=`, `=` and `<>`. `tpm install` installs missing requirements first and fails when no source offers a matching version. The interpreter also checks the requirements when a script imports the package, and reports a missing or too old requirement.

## Package sets

`topaz --package-set=FILE script.tpz` loads packages from a package set: a `.zip` archive, or a folder with one sub-folder per package. Packages of the set take precedence over those in the packages folder. An archive is unpacked once into a cache folder under the system temp folder.
