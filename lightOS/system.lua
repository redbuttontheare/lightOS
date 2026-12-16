local system = {}

function system.run(name, program)
    local gw = _G.gelaxy_w

    if not gw then
        printError("system.run: Gelaxy desktop manager is not running.")
        return nil
    end

    local createWindow = gw.createWindow or gw.createTab
    if not createWindow then
        printError("system.run: Gelaxy manager cannot create windows.")
        return nil
    end

    return createWindow(name, program)
end

return system