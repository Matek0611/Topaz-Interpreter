# Windows

64-bit Win32 bindings using the original names (`CreateFileW`, `GENERIC_READ`).

- `Windows.Types`: numeric aliases (`DWORD`, `BOOL`, ...), handles (`HANDLE`,
  `HWND`, ...) and structures (`RECT`, `SYSTEMTIME`, `STARTUPINFOW`, ...).
  `SIZE` is declared as `SIZE_STRUCT`, and `MSG.message` as `message_`.
- `Windows.Kernel32`: processes, time, system information, environment, files,
  directories, console, modules, memory, synchronisation.
- `Windows.User32`: windows, messages, input, cursor, clipboard.
- `Windows.Gdi32`: device contexts and basic drawing.
- `Windows.Advapi32`: registry and user name. Roots are functions:
  `HKEY_LOCAL_MACHINE()`.
- `Windows.Shell32`, `Windows.Ws2_32`: shell and sockets.
- `Windows.SystemApi`: helpers such as `ProcessorCount`, `Environment`,
  `TempDirectory`, `ComputerName`, `UserName`, and `FromWide` for wide
  character fields such as `cFileName`.
- `Windows.Files`: `Exists`, `IsDirectory`, and the `FileStream` component from
  `OpenRead` / `OpenWrite`. Close it in a `finally` block.

External `ref` parameters accept numbers, Booleans, records and unions.
`GetLastError` is declared, but the interpreter may call Windows between your
call and it, so the value is not reliable. Tests exercise a sample of the
declarations on x64; ARM64 is not validated.
