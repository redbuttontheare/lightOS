local menubar = {}

local barColor = colors.white
local barTextColor = colors.black
local dropColor = colors.lightGray
local dropTextColor = colors.black
local activeColor = colors.blue
local activeTextColor = colors.white

local menus = {}
local openMenu = nil
local barY = 1

function menubar.create(color, text_color, y)
    barColor = color or colors.white
    barTextColor = text_color or colors.black
    barY = y or 1
    menus = {}
    openMenu = nil
end

function menubar.setDropColors(bg, fg, activeBg, activeFg)
    dropColor = bg or dropColor
    dropTextColor = fg or dropTextColor
    activeColor = activeBg or activeColor
    activeTextColor = activeFg or activeTextColor
end

function menubar.addmenu(menuname, tbl)
    local menuObj = tbl or {}
    menuObj.name = menuname
    menuObj.items = menuObj.items or {}
    menuObj.x1 = 0
    menuObj.x2 = 0
    table.insert(menus, menuObj)
    return menuObj
end

function menubar.addcommand(commandname, parent_menu, func)
    if type(parent_menu) ~= "table" then return end
    parent_menu.items = parent_menu.items or {}
    table.insert(parent_menu.items, {
        type = "command",
        name = commandname,
        callback = func
    })
end

function menubar.addseparator(parent_menu)
    if type(parent_menu) ~= "table" then return end
    parent_menu.items = parent_menu.items or {}
    table.insert(parent_menu.items, {
        type = "separator"
    })
end

function menubar.draw()
    local w, h = term.getSize()
    term.setCursorPos(1, barY)
    term.setBackgroundColor(barColor)
    term.setTextColor(barTextColor)
    term.clearLine()

    local x = 1
    for _, menu in ipairs(menus) do
        local label = " " .. menu.name .. " "
        local isOpen = (openMenu == menu)

        term.setBackgroundColor(isOpen and activeColor or barColor)
        term.setTextColor(isOpen and activeTextColor or barTextColor)
        term.setCursorPos(x, barY)
        term.write(label)

        menu.x1 = x
        menu.x2 = x + #label - 1
        x = x + #label
    end

    if openMenu and #openMenu.items > 0 then
        local maxW = 0
        for _, item in ipairs(openMenu.items) do
            if item.type == "command" and #item.name > maxW then
                maxW = #item.name
            end
        end
        maxW = math.max(maxW + 2, 6)

        local dropX = openMenu.x1
        if dropX + maxW - 1 > w then
            dropX = math.max(1, w - maxW + 1)
        end

        openMenu.dropBox = {
            x1 = dropX,
            x2 = dropX + maxW - 1,
            y1 = barY + 1,
            y2 = barY + #openMenu.items
        }

        for i, item in ipairs(openMenu.items) do
            local y = barY + i
            if y > h then break end

            term.setCursorPos(dropX, y)
            term.setBackgroundColor(dropColor)
            term.setTextColor(dropTextColor)

            if item.type == "separator" then
                term.write(("-" ):rep(maxW))
            else
                local text = " " .. item.name
                term.write(text .. (" "):rep(maxW - #text))
            end
        end
    end

    term.setBackgroundColor(colors.black)
    term.setTextColor(colors.white)
end

function menubar.handleEvent(event, p1, p2, p3)
    if event ~= "mouse_click" then return false end
    local btn, mx, my = p1, p2, p3

    if my == barY then
        for _, menu in ipairs(menus) do
            if mx >= menu.x1 and mx <= menu.x2 then
                if openMenu == menu then
                    openMenu = nil
                else
                    openMenu = menu
                end
                return true
            end
        end
        if openMenu then
            openMenu = nil
            return true
        end
        return false
    end

    if openMenu and openMenu.dropBox then
        local b = openMenu.dropBox
        if mx >= b.x1 and mx <= b.x2 and my >= b.y1 and my <= b.y2 then
            local idx = my - b.y1 + 1
            local item = openMenu.items[idx]
            if item and item.type == "command" then
                openMenu = nil
                if type(item.callback) == "function" then
                    item.callback()
                end
            end
            return true
        else
            openMenu = nil
            return true
        end
    end

    return false
end

function menubar.isOpen()
    return openMenu ~= nil
end

return menubar
