# Topaz Packages

Run a script against these packages with `topaz -p release/packages/ script.tpz`.
Import a module as `use Package.Module(Name)`. The system packages need an
interpreter built from the current sources (`|else if ...|`, record `ref`
parameters and pointer aliases).

| Package | Contents | Status |
| --- | --- | --- |
| `StdC` | C library: math, ctype, stdlib, string, stdio, time | tested on Windows x64 |
| `Windows` | Kernel32, User32, Gdi32, Advapi32, Shell32, Ws2_32 and helpers | partly tested on Windows x64 |
| `Unix` | POSIX calls shared by Linux and macOS | parses only, never run |
| `Linux` | epoll, eventfd, timerfd, inotify and kernel helpers | parses only, never run |
| `Apple` | CoreFoundation, CoreGraphics, Dispatch, Security, libSystem | parses only, never run |
| `ObjC` | Objective-C runtime and message sends | parses only, never run |
| `AppKit` | Events, log, settings, localization | tested on Windows x64 (`I18n`: load only) |
| `REST` | Attribute-routed REST API server: typed path parameters, JSON results, `@Async` handlers, timeouts | tested on Windows x64 (`release/tests/rest-package.tpz`, `rest-live.tpz`) |
| `UnitTest` | Unit testing: attribute fixtures, fluent assertions, spies, parameterized tests, TAP, JSON and JUnit reports | tested on Windows x64 (`release/tests/unittest-package.tpz`) |
| `Crystal` | GUI toolkit | not covered by this table |

`Windows`, `Unix`-based code and `Apple` use `StdC` helpers, so install it too.

## Installing packages

`release/tools/tpm/tpm.tpz` is the package manager (see `release/tools/tpm/README.md`):
`topaz -p release/packages/ release/tools/tpm/tpm.tpz install NAME`. A package may declare
`requires := 'StdC' >= '1.0';` in `package.tpk`, which `tpm` installs and the interpreter verifies on import.
`topaz --package-set=FILE.zip script.tpz` runs a script against a zip archive or folder of packages.

## Binding conventions

- Imported functions and constants keep their original names.
- Libraries and symbols are resolved on the first call, so importing a module
  does not prove that every declaration exists on the system.
- Each package has a `Types` module with C type names, handle types and
  structures. Declare a structure variable and pass it with `ref`:
  `var Clock: SYSTEMTIME; GetSystemTime(ref Clock);`.
- Size fields such as `dwLength`, `cb` or `cbSize` are set by the structure's
  constructor when it is declared or created.
- Assigning a structure to a variable or passing it by value copies it. A `ref`
  parameter shares it. Records with a destructor are still shared, and storing a
  record in an array or map does not copy it.
- Fixed array fields such as `cFileName` are read and written in place:
  `Data.cFileName[0]`. The array taken from a field is a view of the structure
  and cannot be resized.
- Where an optional or opaque structure is typed `Pointer`, pass `nil` or a
  block from `StdC.Memory.Alloc`.
- `CString` and `Pointer` do not convert into each other. `nil` is a `Pointer`.
- Callbacks are `FunctionType(...)` values passed as `Pointer`.
- Names that clash with Topaz keywords or built-ins are not declared
  (for example `exit` and `system`).
