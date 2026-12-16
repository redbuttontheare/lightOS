# lightOS GRUB

Boot entries are defined in `/bm.lua` as a Lua array. A regular entry has a
`name` and `kernel_path`. A menu entry with a `submenu` opens a nested menu:

```lua
return {
    { name = "lightOS", kernel_path = "/lightOS/gb.lua" },
    {
        name = "Advanced options",
        submenu = {
            { name = "Recovery", kernel_path = "/lightOS/rcm.lua" }
        }
    }
}
```

Use Up/Down to select an entry, Enter to open a submenu or boot an entry, and
Esc or Backspace to return to the parent menu. The title version comes from
`grub_ver` in `/lightOS/config.cfg`.

Before login, lightOS installs the local kernel package from
`/etc/kernel/lkernel-<kver>.arc`, where `kver` comes from
`/lightOS/config.cfg`. The package is removed by the `shutdown` and `reboot`
commands so the next boot can unpack a clean copy.
