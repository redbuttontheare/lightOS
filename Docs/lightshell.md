# lightshell
## This documentation can help you

### The shell support `#!`
#### let's write simple interpreter:
#### `interpreter.lua`:
```lua
local args = { ... }
local filearg = args[1] -- we file argument


-- main
if filearg then
    print("It works!")
end
```
#### and `test_file.lua`
```lua
#!/home/your_user/interpreter.lua
```
### in shell run `test_file.lua`

The bundled Lua interpreter can also be called directly:

```sh
lua test_file.lua arg1 arg2
```

It skips a leading `#!` line and passes the remaining arguments to the Lua
file as `...`. A Lua script can use `#!/bin/lua` as its first line to select
this interpreter when launched from lightshell.

### Command syntax

The shell supports quoted arguments and escaped characters:

```sh
echo "hello world"
echo '$HOME'
```

Commands can be chained with `;`, `&&`, and `||`. `$?` expands to the previous
command's status, and `$NAME` or `${NAME}` expands shell variables. Use
`export NAME=value` to set a variable and `unset NAME` to remove it. `HOME`,
`USER`, `PATH`, and `PWD` are provided automatically.

Redirect output with `>` or `>>`, read input with `<`, and connect commands
with `|`:

```sh
echo "hello" > message.txt
cat < message.txt | cat
```

Pipelines are executed sequentially with buffered text input/output. They do
not provide streaming or binary-safe pipes.

Append `&` to start a background job. Use `jobs`, `fg [pid]`, `stop [pid]`,
`bg [pid]`, and `kill [pid]` to inspect and control jobs. Job IDs are also
accepted in `%pid` form. Up/Down in the prompt recalls command history.

Foreground external commands run in the current Shell window. Background jobs
stay attached to the shell; commands whose output is piped or redirected remain
in the shell so the captured output is preserved. Programs can still create
their own Gelaxy windows through the desktop API.