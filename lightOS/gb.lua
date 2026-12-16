local bs = paintutils.loadImage("/lightOS/bs.nfp")
local lapi = dofile("/lib/lapi.lua")
local cfg = lapi.loadConfig("/lightOS/config.cfg")
local gver = cfg.gelaxy_ver
local lver = cfg.ver

local function drawBootMenu()
    term.clear()
    term.setCursorPos(1,1)
    paintutils.drawImage(bs, 1, 1)

    term.setCursorPos(20,14)
    term.clearLine()
    term.setCursorPos(20,14)
    print(" lightOS")
    term.setCursorPos(1,20)
    term.clearLine()
    term.setCursorPos(1,20)
    print("gelaxy " .. gver)

    sleep(3)

    local freeSpace = fs.getFreeSpace("/")
    if freeSpace < 512000 then
        local console = dofile("/lib/console.lua")
        term.clear()
        term.setCursorPos(1,1)
        console.print_info("lightOS " .. lver)
        console.print_error("Low disk space...")
    else
        shell.run("/lightOS/init.lua")
        --local kernelPackage = dofile("/lightOS/kernel_package.lua")
        --local ok, err = kernelPackage.install()
        --if not ok then
        --    printError("Kernel package setup failed: " .. tostring(err))
        --    return
        --end
        shell.run("/bin/usermgr", "login")
    end
end

_G.gelaxy_ver = gver
drawBootMenu()