-- Copyright (C) 2026 redbuttontheare@gmail.com
-- GNU GPL v3.0
-- lightOS Recovery Mode

local console = dofile("/lib/console.lua")
local lapi = dofile("/lib/lapi.lua")

local base = "https://raw.githubusercontent.com/redbuttontheare/lightOS/main/"
local cfgPath = "/lightOS/config.cfg"

local cfg = lapi.loadConfig(cfgPath)
local sysVer = cfg.ver or "Unknown"
local kernVer = cfg.kver or "Unknown"
local pcName = cfg.pcname or "lightOS-PC"

local BghexValue = 0x0341fc
term.setPaletteColor(colors.purple, BghexValue)
local baseblue = colors.purple

local function get(file, savePath)
    local uniqueId = tostring(os.epoch("utc"))
    local url = base .. file .. "?nocache=" .. uniqueId
    local response = http.get({
        url = url,
        headers = {
            ["Cache-Control"] = "no-cache, no-store, must-revalidate",
            ["Pragma"] = "no-cache",
            ["Expires"] = "0",
            ["User-Agent"] = "ComputerCraft-lightOS-" .. uniqueId
        }
    })
    if not response then return false end
    local code = response.readAll()
    response.close()

    local dir = fs.getDir(savePath)
    if dir ~= "" and not fs.exists(dir) then
        fs.makeDir(dir)
    end

    local f = fs.open(savePath, "w")
    if not f then return false end
    f.write(code)
    f.close()
    return true
end

local options = {
    { label = "Resume normal boot", desc = "Continue booting into lightOS (/lightOS/bs.lua)" },
    { label = "Reinstall lightOS",  desc = "Download and run installer (Requires HTTP)" },
    { label = "Clear /tmp cache",   desc = "Remove temporary files to free up space" },
    { label = "Root recovery shell",desc = "Drop to lightOS terminal for manual repair" },
    { label = "Reboot system",      desc = "Restart the computer immediately" }
}

local selected = 1

local function drawUI()
    local w, h = term.getSize()
    term.setBackgroundColor(baseblue)
    term.clear()

    term.setCursorPos(1, 1)
    term.setBackgroundColor(colors.white)
    term.setTextColor(baseblue)
    term.clearLine()
    local title = " lightOS Recovery Utility "
    term.setCursorPos(math.floor((w - #title) / 2) + 1, 1)
    write(title)

    term.setBackgroundColor(baseblue)
    term.setTextColor(colors.lightGray)
    term.setCursorPos(2, 3)
    write("Host: " .. pcName .. " | OS: v" .. sysVer .. " | Kernel: v" .. kernVer)

    term.setTextColor(colors.yellow)
    term.setCursorPos(2, 5)
    write("Use [Up/Down] arrows to move, [Enter] to select:")

    for i, opt in ipairs(options) do
        term.setCursorPos(3, 6 + i)
        if i == selected then
            term.setBackgroundColor(colors.white)
            term.setTextColor(colors.black)
            write(" > " .. opt.label .. string.rep(" ", math.max(1, w - #opt.label - 8)) .. " ")
        else
            term.setBackgroundColor(baseblue)
            term.setTextColor(colors.white)
            write("   " .. opt.label)
        end
    end

    term.setBackgroundColor(baseblue)
    term.setTextColor(colors.cyan)
    term.setCursorPos(2, h - 2)
    write("Info: " .. options[selected].desc)

   
    term.setCursorPos(1, h)
    term.setBackgroundColor(colors.black)
    term.setTextColor(colors.lightGray)
    term.clearLine()
    write(" [Up/Down] Navigate   [Enter] Execute   [1-5] Quick Select")
end

local function runReinstall()
    term.setBackgroundColor(colors.black)
    term.setTextColor(colors.white)
    term.clear()
    term.setCursorPos(1, 1)

    console.print_info("Checking internet connection...")
    if not http then
        console.print_error("HTTP API is disabled in CC:Tweaked config!")
        sleep(3)
        return
    end

    console.print_info("Downloading installation script...")
    local ok = get("install.lua", "/tmp/reinstall.lua")
    get("lib/gelaxy/button.lua", "/tmp/gl/button.lua")
    get("lib/gelaxy/window.lua", "/tmp/gl/window.lua")
    get("lib/gelaxy/desktop.lua", "/tmp/gl/desktop.lua")
    get("lib/gelaxy/checkbox.lua", "/tmp/gl/checkbox.lua")
    get("lib/gelaxy/textbox.lua", "/tmp/gl/textbox.lua")
    get("lib/gelaxy/listbox.lua", "/tmp/gl/listbox.lua")
    get("lib/gelaxy/textlistbox.lua", "/tmp/gl/textlistbox.lua")
    get("lib/gelaxy/dialog.lua", "/tmp/gl/dialog.lua")
    get("lib/gelaxy/progressbar.lua", "/tmp/gl/progressbar.lua")
    get("lib/gelaxy/menubar.lua", "/tmp/gl/menubar.lua")
    if not ok then
        console.print_error("Failed to download install.lua from GitHub.")
        sleep(3)
        return
    end

    console.print_ok("Installation script saved to /tmp/reinstall.lua")
    print("")
    term.setTextColor(colors.yellow)
    print("WARNING: Reinstalling may overwrite system files.")
    term.setTextColor(colors.white)
    write("Proceed with reinstallation? [y/N]: ")

    local ans = string.lower(read())
    if ans == "y" or ans == "yes" or ans == "1" then
        shell.run("/tmp/reinstall.lua")
    else
        console.print_info("Reinstallation cancelled. Returning to menu...")
        if fs.exists("/tmp/reinstall.lua") then
            fs.delete("/tmp/reinstall.lua")
        end
        sleep(1.5)
    end
end

local function clearTmp()
    term.setBackgroundColor(colors.black)
    term.setTextColor(colors.white)
    term.clear()
    term.setCursorPos(1, 1)

    console.print_info("Cleaning /tmp directory...")
    if fs.exists("/tmp") then
        fs.delete("/tmp")
        fs.makeDir("/tmp")
        console.print_ok("Temporary files cleared successfully.")
    else
        fs.makeDir("/tmp")
        console.print_info("/tmp was already empty.")
    end
    sleep(1.5)
end

while true do
    drawUI()
    local event, key = os.pullEvent("key")

    if key == keys.up or key == keys.w then
        selected = selected - 1
        if selected < 1 then selected = #options end
    elseif key == keys.down or key == keys.s then
        selected = selected + 1
        if selected > #options then selected = 1 end
    elseif key >= keys.one and key <= keys.five then
        selected = key - keys.one + 1
    elseif key == keys.enter or key == keys.numPadEnter then
        if selected == 1 then
            term.setBackgroundColor(colors.black)
            term.setTextColor(colors.white)
            term.clear()
            term.setCursorPos(1, 1)
            shell.run("/lightOS/gb.lua")
            break
        elseif selected == 2 then
            runReinstall()
        elseif selected == 3 then
            clearTmp()
        elseif selected == 4 then
            term.setBackgroundColor(colors.black)
            term.setTextColor(colors.yellow)
            term.clear()
            term.setCursorPos(1, 1)
            print("lightOS Recovery Shell")
            term.setTextColor(colors.white)
            _G.currentUser = "root"
            shell.run("/lightOS/lightshell.lua")
        elseif selected == 5 then
            os.reboot()
        end
    end
end
