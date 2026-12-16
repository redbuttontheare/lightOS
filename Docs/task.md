# lightOS task scheduler

`/lib/task.lua` provides cooperative tasks. A task runs until it returns or
yields while waiting for an event; tasks do not run on separate CPUs.

After login, `usermgr` starts `/lightOS/kernel.lua` with
`task.runKernel(path)`. The scheduler registers it as PID `0`, dispatches
ComputerCraft events to it and other tasks, and keeps PID `0` reserved while
the kernel is active. The kernel cannot be paused, terminated, or reaped while
running. If it exits, the scheduler stops remaining tasks.

Regular PIDs start at `1`. `task.new(name, path, type, ...)` creates a queued
task; it runs when the scheduler steps it. `task.fork(path, opts, ...)` starts
a foreground task or returns a background task when `opts.background` is true.
Windowed foreground tasks are managed by Gelaxy. A task's terminal redirect is
restored whenever it runs, so its output continues to appear in its owning
window. Each Gelaxy window has a PID and appears as type `window` in
`systemd list`. A window opened for a foreground `task.fork` uses that task's
PID rather than creating a duplicate process. Closing a window stops its
process and its child tasks.

`systemd list` displays each task's PID, name, type, and state.
