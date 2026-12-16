local lapi = dofile("/lib/lapi.lua")
-- local vfs = dofile("/lib/vfs.lua")
-- vfs.installGlobal()

local cfg = lapi.loadConfig("/lightOS/config.cfg")
local loaded, bootOptions = pcall(dofile, "/bm.lua")

if not loaded or type(bootOptions) ~= "table" or #bootOptions == 0 then
    printError("No boot entries found.")
    sleep(3)
    os.reboot()
    return
end

local version = tostring(cfg.grub_ver or "unknown")
local menu = bootOptions
local menuTitle = "Boot Menu"
local selected = 1
local menuStack = {}
local choice

local function drawMenu(entries, title)
    local width, height = term.getSize()
    local menuTop = 4
    local menuBottom = math.max(menuTop, height - 2)
    local visibleCount = math.max(1, menuBottom - menuTop + 1)
    local first = math.max(1, math.min(selected - visibleCount + 1, #entries - visibleCount + 1))
    local last = math.min(#entries, first + visibleCount - 1)

    term.setBackgroundColor(colors.blue)
    term.setTextColor(colors.white)
    term.clear()
    term.setCursorPos(2, 1)
    term.write("lightOS GRUB v" .. version)
    term.setCursorPos(2, 2)
    term.write(title)

    for index = first, last do
        local row = menuTop + index - first
        local entry = entries[index]
        local label = tostring(entry.name or ("Entry " .. index))
        if type(entry.submenu) == "table" then label = label .. "  >" end
        label = label:sub(1, math.max(1, width - 7))

        if index == selected then
            term.setBackgroundColor(colors.lightBlue)
            term.setTextColor(colors.black)
        else
            term.setBackgroundColor(colors.blue)
            term.setTextColor(colors.white)
        end

        term.setCursorPos(2, row)
        term.clearLine()
        term.setCursorPos(3, row)
        term.write((index == selected and "> " or "  ") .. label)
    end

    term.setBackgroundColor(colors.blue)
    term.setTextColor(colors.lightGray)
    term.setCursorPos(2, height)
    term.clearLine()
    term.write("Up/Down: select  Enter: open/boot  Esc: back")
    term.setTextColor(colors.white)
end

local function chooseEntry()
    while not choice do
        if #menu == 0 then
            if #menuStack == 0 then
                printError("The boot menu is empty.")
                sleep(3)
                os.reboot()
                return
            end
            local parent = table.remove(menuStack)
            menu = parent.menu
            menuTitle = parent.title
            selected = parent.selected
        end

        drawMenu(menu, menuTitle)
        local _, key = os.pullEvent("key")

        if key == keys.up then
            selected = selected > 1 and selected - 1 or #menu
        elseif key == keys.down then
            selected = selected < #menu and selected + 1 or 1
        elseif key == keys.escape or key == keys.backspace then
            if #menuStack > 0 then
                local parent = table.remove(menuStack)
                menu = parent.menu
                menuTitle = parent.title
                selected = parent.selected
            end
        elseif key == keys.enter then
            local entry = menu[selected]
            if type(entry) ~= "table" then
                printError("Invalid boot entry: " .. tostring(selected))
                sleep(1)
            elseif type(entry.submenu) == "table" then
                menuStack[#menuStack + 1] = {
                    menu = menu,
                    title = menuTitle,
                    selected = selected
                }
                menu = entry.submenu
                menuTitle = entry.name or "Submenu"
                selected = 1
            elseif type(entry.kernel_path) == "string" then
                choice = entry
            else
                printError("Invalid boot entry: " .. tostring(entry.name or selected))
                sleep(1)
            end
        end
    end
    return choice
end

while true do
    choice = chooseEntry()

    term.setBackgroundColor(colors.black)
    term.setTextColor(colors.white)
    term.clear()
    term.setCursorPos(1, 1)
    print("Booting " .. tostring(choice.name or choice.kernel_path) .. "...")
    sleep(0.5)

    local success, err = shell.run(choice.kernel_path)
    if success then return end

    printError("Boot failed: " .. tostring(err or "kernel exited with an error"))
    print("Press any key to return to the boot menu.")
    os.pullEvent("key")

    choice = nil
    menu = bootOptions
    menuTitle = "Boot Menu"
    selected = 1
    menuStack = {}
end
