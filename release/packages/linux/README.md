# Linux

64-bit glibc bindings: `Linux.Epoll`, `Linux.Events` (eventfd, timerfd,
signalfd), `Linux.Inotify`, `Linux.Kernel`. Use `Unix` for POSIX calls.

`Linux.Types` has `itimerspec`, `sysinfo_t` and `inotify_event`. `Linux.Epoll`
declares `epoll_event` and `epoll_events` (64 entries). On x86_64 the packed
`data` member is split into `data_low` and `data_high`.

These declarations have only been checked to parse; none has been run.
