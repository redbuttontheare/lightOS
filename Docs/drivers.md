# lightOS driver manager

The driver manager loads trusted Lua driver modules and creates named device
nodes from them. It is available as `_G.drvmgr` after kernel startup. The
built-in `computer` driver is loaded as the protected `root` node.

## Commands

```text
drvmgr list
drvmgr start hello
drvmgr call hello greet
drvmgr stop hello
drvmgr unload hello
drvmgr get root id
drvmgr get root label
drvmgr set root label Workshop
drvmgr call root reboot
```

`start` loads a driver from `/lib/drivers/<name>.lua` if needed and attaches a
node. The optional node name allows more than one node to use a loaded driver.
`stop` detaches one node and calls the driver's `deinit`; `unload` removes a
driver only after all of its nodes have been detached. The `hello` driver prints
`Hello!` when started, and its `greet` method prints it again.

## Driver module

A driver file returns a table with a unique `name` and a `type`. Properties
declare `get` and/or `set` callbacks; `methods` declare callable operations.
Callbacks receive the device node as their first argument, followed by any
method arguments. Each node has a `state` table for instance-specific data.

```lua
return {
    name = "example",
    type = "demo",

    properties = {
        label = {
            get = function(node)
                return node.state.label
            end,
            set = function(node, value)
                node.state.label = value
            end
        }
    },

    methods = {
        greet = function(node)
            print("Hello!")
        end
    },

    init = function(node)
        node.state.label = "demo"
    end,

    deinit = function(node)
        -- Release resources held by this node.
    end
}
```

`init` and `deinit` are optional. Returning `false, reason` from either
callback reports a lifecycle failure. Exceptions from driver callbacks are
returned as errors by `drvmgr`; driver files execute as Lua code, so only load
drivers from trusted sources.
