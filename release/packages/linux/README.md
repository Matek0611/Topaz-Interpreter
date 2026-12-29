# Linux

64-bit glibc bindings: `Linux.Epoll`, `Linux.Events` (eventfd, timerfd,
signalfd), `Linux.Inotify`, `Linux.Kernel`, `Linux.Files` (fallocate,
copy_file_range, splice, extended attributes, renameat2), `Linux.Process`
(affinity, namespaces, `syscall`, `PidFdOpen`), `Linux.Net` (accept4, sendmmsg,
interface names). Use `Unix` for POSIX calls.

`Linux.Types` has `itimerspec`, `sysinfo_t` and `inotify_event`. `Linux.Epoll`
declares `epoll_event` and `epoll_events` (64 entries). On x86_64 the packed
`data` member is split into `data_low` and `data_high`.

A sample is run on x86_64 under WSL by `release/tests/platform/linux/posix.tpz`.
Extended attributes, `splice`, namespaces, `sendmmsg`/`recvmmsg`, `prlimit` and
`signalfd` were not called, and ARM64 has not been run.
