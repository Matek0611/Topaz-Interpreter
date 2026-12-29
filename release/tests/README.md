# Topaz Tests

```
topaz -m tests               every folder that needs no user
topaz -m tests language gpu only the named folders
topaz -m tests gui           the window tests
```

| Folder | Contents |
|---|---|
| `language` | Syntax, types, components, exceptions, reflection, async |
| `compiler` | Topaz assembly and natively compiled functions |
| `gpu` | GPU kernels |
| `ffi` | External libraries. `testdll` holds the source of the test library |
| `library` | `Core` modules |
| `packages` | Bundled packages and `tpm` |
| `platform` | Operating system bindings, one folder per system |
| `gui` | Windows and dialogs, not run by default |
| `demos` | Programs to try by hand |

`gui/crystal.tpz`, `gui/dialogs-native.tpz`, `gui/full-suite.tpz` and `gui/ribbon.tpz` are tried by hand:
each opens a window and waits until it is closed.

## Adding a test

Put it in the folder of its area, name it in `kebab-case.tpz` and let it fail with
`AssertTrue`. It must not depend on the folder it is started from.

`demos/video-window` keeps the names that the window designer generates.

`library/unicode-stdin.sh` is a shell script and is run by hand.
