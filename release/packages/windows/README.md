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
- `Windows.Bcrypt`, `Windows.Ntdll`, `Windows.Ole32`, `Windows.Comdlg32`,
  `Windows.Winmm`, `Windows.Dwmapi`, `Windows.Version`: random numbers and
  hashes, the real system version, COM and GUIDs, file dialogs, sound and
  timers, window attributes, file versions.

`Kernel32` also covers process snapshots, priorities and jobs, pipes, file
mappings, change notifications and completion ports. `User32` covers timers,
menus, hot keys, input and monitors; `Advapi32` also services, tokens and the
event log.
- `Windows.SystemApi`: helpers such as `ProcessorCount`, `Environment`,
  `TempDirectory`, `ComputerName`, `UserName`, and `FromWide` for wide
  character fields such as `cFileName`.
- `Windows.Files`: `Exists`, `IsDirectory`, and the `FileStream` component from
  `OpenRead` / `OpenWrite`. Close it in a `finally` block.

External `ref` parameters accept numbers, Booleans, records and unions.
`GetLastError` is declared, but the interpreter may call Windows between your
call and it, so the value is not reliable. Tests exercise a sample of the
declarations on x64; ARM64 is not validated. File dialogs, `SendInput`, hot
keys, sound, named pipes, completion ports, `Ws2_32.getaddrinfo` and most other
additions were only compiled, not called.
