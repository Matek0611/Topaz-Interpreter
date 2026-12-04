# Unix

POSIX bindings for 64-bit Linux and macOS: `Types`, `Unistd`, `Fcntl`, `Stat`,
`Dirent`, `Signal`, `Wait`, `Socket`, `Poll`, `Pthread`, `Dlfcn`, `Mman`,
`Environ`.

`Unix.Types` includes `timespec`, `timeval`, `pollfd`, `iovec`, `rlimit`,
`sockaddr`, `sockaddr_in` and `addrinfo`. `Unix.Stat` declares `struct stat` as
`stat_t`, and `Unix.Dirent` declares `dirent` with `EntryName` for the pointer
returned by `readdir`. Layouts cover Linux and macOS on x86_64 and ARM64.

These declarations have only been checked to parse; none has been run.
Linux assumes glibc 2.34 or newer (`pthread` and `dl` inside `libc.so.6`,
exported `stat`). On macOS x64 the `$INODE64` variants of `stat` and `readdir`
are used.
Starting threads or forking from the interpreter is not known to be safe.
