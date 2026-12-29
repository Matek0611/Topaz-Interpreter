# Unix

POSIX bindings for 64-bit Linux and macOS: `Types`, `Unistd`, `Fcntl`, `Stat`,
`Dirent`, `Signal`, `Wait`, `Socket`, `Poll`, `Pthread`, `Dlfcn`, `Mman`,
`Environ`, `Process`, `Termios`, `Users`, `Syslog`, `Semaphore`.

- `Unix.Process`: `Spawn(Program, Arguments)` and the `posix_spawn` family, which
  are safer here than `fork`.
- `Unix.Termios`: terminal settings, pseudo terminals and `TerminalSize`.
- `Unix.Users`: `LoginName`, `HomeDirectory`, `LoginShell`, `UserId`.
- `Unix.Syslog`: `Log`. `Unix.Semaphore`: named semaphores.
- `Unix.Signal` has signal sets; C `raise` is `RaiseSignal`.

`Unix.Types` includes `timespec`, `timeval`, `pollfd`, `iovec`, `rlimit`,
`sockaddr`, `sockaddr_in` and `addrinfo`. `Unix.Stat` declares `struct stat` as
`stat_t`, and `Unix.Dirent` declares `dirent` with `EntryName` for the pointer
returned by `readdir`. Layouts cover Linux and macOS on x86_64 and ARM64.

A sample is run on Linux x86_64 under WSL by
`release/tests/platform/linux/posix.tpz`; `Pthread` and many single functions are
not called there. Nothing has been run on macOS or on ARM64: the macOS branches
were only compiled (on Linux, with the platform conditions swapped).
Linux assumes glibc 2.34 or newer (`pthread` and `dl` inside `libc.so.6`,
exported `stat`). On macOS x64 the `$INODE64` variants of `stat` and `readdir`
are used.
Starting threads or forking from the interpreter is not known to be safe.
