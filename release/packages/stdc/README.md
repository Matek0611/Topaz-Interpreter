# StdC

64-bit C library bindings (`msvcrt.dll`, `libc.so.6`, macOS `libSystem`).

| Module | Header / role |
| --- | --- |
| `StdC.Types` | C types: `CInt`, `size_t`, `int32_t`, `FILE`, `tm`, `timespec`, ... |
| `StdC.Math` | `math.h`, double and `f` variants |
| `StdC.Ctype` | `ctype.h` |
| `StdC.StdLib` | `stdlib.h`: allocation, conversion, `qsort`, `bsearch`, `getenv` |
| `StdC.Strings` | `string.h`, plus `Blank` for output buffers |
| `StdC.Stdio` | `stdio.h`, including variadic `printf`, `fprintf`, `sprintf` |
| `StdC.Time` | `time.h` |
| `StdC.Memory` | Topaz helpers: `Alloc`, `Resize`, `Offset`, `AddressOf`, `Read<T>`, `Write<T>` |
| `StdC.Text` | Topaz helpers: `ToPointer`, `FromPointer` (UTF-8), `FromSystemPointer` |

Only `StdC.Types` also supports 32-bit targets. `long double` is not supported.
Memory access is unchecked and nothing is released automatically.

`CString` encodes UTF-8, while `String(CString(...))` decodes with the ANSI code
page; use `FromPointer` for UTF-8 data. On Windows, `msvcrt.dll` reads narrow
paths as ANSI, so use `Windows` for non-ASCII paths.

Runtime tests cover a sample of the functions on Windows x64.
