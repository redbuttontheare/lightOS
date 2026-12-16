-- Copyright (C) 2026 redbuttontheare@gmail.com
--
-- This program is free software: you can redistribute it and/or modify
-- it under the terms of the GNU General Public License as published by
-- the Free Software Foundation, either version 3 of the License, or
-- (at your option) any later version.
--
-- This program is distributed in the hope that it will be useful,
-- but WITHOUT ANY WARRANTY; without even the implied warranty of
-- MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See the
-- GNU General Public License for more details.

local wm = {}

local nativeTerm = term.current()
local termW, termH = nativeTerm.getSize()
local windows = {}
local nextId = 1
local focusedId
local dragWindow
local resizeWindow
local mouseTarget
local resumeWindow
local lastError
local SCROLLBACK_HEIGHT = 512

local function pack(...)
    return { n = select("#", ...), ... }
end

local function unpackValues(values)
    if not values or values.n == 0 then return end
    return table.unpack(values, 1, values.n)
end

local function findIndex(id)
    for i, win in ipairs(windows) do
        if win.id == id then return i end
    end
end

local function findWindow(id)
    local index = findIndex(id)
    return index and windows[index]
end

local function clamp(value, lower, upper)
    return math.max(lower, math.min(value, upper))
end

local function configureContentBuffer(win, width, height)
    if not win.scrollable then return end

    win.contentWidth = width
    win.contentHeight = height
    win.bufferHeight = math.max(SCROLLBACK_HEIGHT, height)
    if win.bufferWidth ~= width or win.bufferAllocatedHeight ~= win.bufferHeight then
        win.buffer.reposition(1, 1, width, win.bufferHeight)
        win.bufferWidth = width
        win.bufferAllocatedHeight = win.bufferHeight
    end
    win.scrollOffset = clamp(win.scrollOffset, 0, win.bufferHeight - height)
end

local DEFAULT_MIN_WIDTH = 12
local DEFAULT_MIN_HEIGHT = 5

-- Returns minW, maxW, minH, maxH for a window (outer size, frame included),
-- always kept inside the terminal.
local function sizeLimits(win)
    local maxTermH = math.max(2, termH - 1)
    local minW = math.min(win.minWidth or DEFAULT_MIN_WIDTH, termW)
    local maxW = math.max(minW, math.min(win.maxWidth or termW, termW))
    local minH = math.min(win.minHeight or DEFAULT_MIN_HEIGHT, maxTermH)
    local maxH = math.max(minH, math.min(win.maxHeight or maxTermH, maxTermH))
    return minW, maxW, minH, maxH
end

local function fitWindow(win)
    local minW, maxW, minH, maxH = sizeLimits(win)
    win.width = clamp(win.width, minW, maxW)
    win.height = clamp(win.height, minH, maxH)
    win.x = clamp(win.x, 1, math.max(1, termW - win.width + 1))
    win.y = clamp(win.y, 2, math.max(2, termH - win.height + 1))
    win.client.reposition(
        win.x + 1,
        win.y + 1,
        math.max(1, win.width - 2),
        math.max(1, win.height - 2)
    )
    configureContentBuffer(
        win,
        math.max(1, win.width - 2),
        math.max(1, win.height - 2)
    )
end

local function createContentBuffer(win, width, height)
    local bufferHeight = math.max(SCROLLBACK_HEIGHT, height)
    local buffer = window.create(nativeTerm, 1, 1, width, bufferHeight, false)
    if type(buffer.getLine) ~= "function" then
        win.buffer = win.client
        win.scrollable = false
        lastError = "Scrolling requires CC:Tweaked 1.84 or newer"
        return
    end

    win.buffer = buffer
    win.scrollable = true
    win.bufferWidth = width
    win.bufferHeight = bufferHeight
    win.bufferAllocatedHeight = bufferHeight
    win.contentWidth = width
    win.contentHeight = height
    win.scrollOffset = 0
    win.maxContentY = height
    win.followScroll = true

    win.rawGetCursorPos = buffer.getCursorPos
    win.rawSetCursorPos = buffer.setCursorPos
    local clear = buffer.clear
    local write = buffer.write
    local blit = buffer.blit
    local scroll = buffer.scroll

    local function compactBuffer()
        local x, y = win.rawGetCursorPos()
        local threshold = win.bufferHeight - math.max(4, win.contentHeight)
        if y <= threshold then return end

        local amount = math.min(
            math.max(1, y - win.contentHeight),
            math.floor(win.bufferHeight / 2)
        )
        scroll(amount)
        win.rawSetCursorPos(x, y - amount)
        win.scrollOffset = math.max(0, win.scrollOffset - amount)
        win.maxContentY = math.max(win.contentHeight, win.maxContentY - amount)
    end

    buffer.getSize = function()
        return win.contentWidth, win.contentHeight
    end
    buffer.getCursorPos = function()
        local x, y = win.rawGetCursorPos()
        return x, y - win.scrollOffset
    end
    buffer.setCursorPos = function(x, y)
        compactBuffer()
        local contentY = y + win.scrollOffset
        win.rawSetCursorPos(x, contentY)
        win.maxContentY = math.max(win.maxContentY, contentY)
    end
    buffer.write = function(text)
        compactBuffer()
        write(text)
        local _, y = win.rawGetCursorPos()
        win.maxContentY = math.max(win.maxContentY, y)
    end
    buffer.blit = function(text, textColors, backgroundColors)
        compactBuffer()
        blit(text, textColors, backgroundColors)
        local _, y = win.rawGetCursorPos()
        win.maxContentY = math.max(win.maxContentY, y)
    end
    buffer.scroll = function(amount)
        compactBuffer()
        local _, y = win.rawGetCursorPos()
        local delta = math.floor(amount)
        if delta == 0 then return end

        win.scrollOffset = clamp(
            win.scrollOffset + delta,
            0,
            win.bufferHeight - win.contentHeight
        )
        win.maxContentY = math.max(win.maxContentY, y + delta)
        win.followScroll = true
    end
    buffer.clear = function()
        clear()
        win.scrollOffset = 0
        win.maxContentY = win.contentHeight
        win.followScroll = true
    end
end

local function maxScrollOffset(win)
    return clamp(
        win.maxContentY - win.contentHeight,
        0,
        win.bufferHeight - win.contentHeight
    )
end

local function scrollContent(win, delta)
    if not win or not win.scrollable then return false end

    local offset = clamp(win.scrollOffset + delta, 0, maxScrollOffset(win))
    if offset == win.scrollOffset then return false end

    win.scrollOffset = offset
    win.followScroll = offset == maxScrollOffset(win)
    return true
end

local function renderContent(win)
    if not win.scrollable then return end

    local cursorX, cursorY = win.rawGetCursorPos()
    win.maxContentY = math.max(win.maxContentY, math.min(cursorY, win.bufferHeight))
    if win.followScroll then
        win.scrollOffset = clamp(
            win.maxContentY - win.contentHeight,
            0,
            win.bufferHeight - win.contentHeight
        )
    else
        win.scrollOffset = clamp(win.scrollOffset, 0, maxScrollOffset(win))
    end

    for row = 1, win.contentHeight do
        local text, textColors, backgroundColors = win.buffer.getLine(win.scrollOffset + row)
        win.client.setCursorPos(1, row)
        win.client.blit(text, textColors, backgroundColors)
    end

    local visibleCursorY = cursorY - win.scrollOffset
    win.client.setCursorBlink(win.buffer.getCursorBlink()
        and visibleCursorY >= 1 and visibleCursorY <= win.contentHeight)
    if visibleCursorY >= 1 and visibleCursorY <= win.contentHeight then
        win.client.setCursorPos(cursorX, visibleCursorY)
    end
end

local function createWindowEnv(path, id)
    local env = setmetatable({
        currentWindowId = id,
        wm = wm,
        gelaxy = wm
    }, { __index = _ENV })

    local baseShell = env.shell or shell
    if baseShell then
        env.shell = setmetatable({
            getRunningProgram = function() return path end
        }, { __index = baseShell })
    end

    return env
end

local function wrapProgram(program, id, args)
    return coroutine.create(function()
        if type(program) == "string" then
            local env = createWindowEnv(program, id)
            local ok, err = os.run(env, program, unpackValues(args))
            if not ok then error(err or ("Could not run " .. program), 0) end
        elseif type(program) == "function" then
            program(id, unpackValues(args))
        else
            error("Window program must be a path or function", 0)
        end
    end)
end

local function raiseWindow(win)
    local index = findIndex(win.id)
    if index and index ~= #windows then
        table.remove(windows, index)
        table.insert(windows, win)
    end
    focusedId = win.id
end

local function cleanupTasks(win)
    if not (_G.task and _G.task.getTaskList) then return end

    local tasks = {}
    for i, taskInfo in ipairs(_G.task.getTaskList()) do
        tasks[i] = taskInfo
    end
    for i = #tasks, 1, -1 do
        local taskInfo = tasks[i]
        if taskInfo.owner == win.co then
            _G.task.terminate(taskInfo)
            _G.task.reap(taskInfo)
        end
    end
end

local function createWindow(name, program, processInfo, args, opts)
    opts = opts or {}
    local availableW = math.max(1, termW - 4)
    local availableH = math.max(2, termH - 5)
    local width = math.min(termW, math.max(math.min(3, termW), math.min(48, availableW)))
    local height = math.min(math.max(2, termH - 1), math.max(math.min(3, termH - 1), math.min(15, availableH)))
    -- Custom initial size (outer size, frame included). Final clamping to
    -- min/max limits and to the terminal is done by fitWindow below.
    if tonumber(opts.width) then width = math.max(1, math.floor(opts.width)) end
    if tonumber(opts.height) then height = math.max(1, math.floor(opts.height)) end
    width = math.min(width, termW)
    height = math.min(height, math.max(2, termH - 1))
    local offsetX = math.max(0, termW - width)
    local offsetY = math.max(0, termH - height - 1)
    local position = #windows

    local id = nextId
    nextId = nextId + 1

    local win = {
        id = id,
        name = tostring(name or "Window"),
        x = tonumber(opts.x) and math.floor(opts.x) or (2 + (position * 3) % math.max(1, offsetX + 1)),
        y = tonumber(opts.y) and math.floor(opts.y) or (2 + (position * 2) % math.max(1, offsetY + 1)),
        width = width,
        height = height,
        minWidth = tonumber(opts.minWidth) and math.floor(opts.minWidth) or DEFAULT_MIN_WIDTH,
        minHeight = tonumber(opts.minHeight) and math.floor(opts.minHeight) or DEFAULT_MIN_HEIGHT,
        maxWidth = tonumber(opts.maxWidth) and math.floor(opts.maxWidth) or nil,
        maxHeight = tonumber(opts.maxHeight) and math.floor(opts.maxHeight) or nil,
        resizable = opts.resizable ~= false,
        filter = nil,
        dead = false,
        process = processInfo
    }

    win.client = window.create(
        nativeTerm,
        win.x + 1,
        win.y + 1,
        math.max(1, width - 2),
        math.max(1, height - 2),
        false
    )
    createContentBuffer(
        win,
        math.max(1, width - 2),
        math.max(1, height - 2)
    )
    win.co = wrapProgram(program, id, args)
    if processInfo then
        processInfo.windowId = id
        processInfo.windowed = true
        processInfo.term = win.buffer
    elseif _G.task and _G.task.registerWindow then
        local path = type(program) == "string" and program or win.name
        win.process = _G.task.registerWindow(win.name, path, win.co, win.buffer, id)
    end
    table.insert(windows, win)
    fitWindow(win)
    raiseWindow(win)
    resumeWindow(win, { n = 0 })
    if win.dead then
        table.remove(windows)
        cleanupTasks(win)
        if win.process and win.process.directWindow and _G.task and _G.task.reap then
            _G.task.reap(win.process)
        end
        focusedId = windows[#windows] and windows[#windows].id or nil
    end

    return id
end

function wm.createWindow(name, program, ...)
    return createWindow(name, program, nil, pack(...))
end

function wm.createWindowForTask(name, program, taskInfo, ...)
    return createWindow(name, program, taskInfo, pack(...))
end

-- Same as createWindow, but with an options table:
--   width, height          initial outer size (frame included)
--   x, y                   initial position
--   minWidth, minHeight    lower resize limits (default 12 x 5)
--   maxWidth, maxHeight    upper resize limits (default: whole screen)
--   resizable              false = no resize grip, fixed size
function wm.createWindowEx(name, program, opts, ...)
    return createWindow(name, program, nil, pack(...), opts)
end

function wm.createWindowForTaskEx(name, program, taskInfo, opts, ...)
    return createWindow(name, program, taskInfo, pack(...), opts)
end

-- Programmatic resize. Respects min/max limits and the screen size.
-- Returns true, newWidth, newHeight (outer size) or false if no such window.
function wm.resizeWindow(id, width, height)
    local win = findWindow(id)
    if not win then return false end

    local oldWidth, oldHeight = win.width, win.height
    if tonumber(width) then win.width = math.floor(width) end
    if tonumber(height) then win.height = math.floor(height) end
    fitWindow(win)
    if win.width ~= oldWidth or win.height ~= oldHeight then
        resumeWindow(win, { n = 1, "term_resize" })
    end
    return true, win.width, win.height
end

function wm.moveWindow(id, x, y)
    local win = findWindow(id)
    if not win then return false end
    if tonumber(x) then win.x = math.floor(x) end
    if tonumber(y) then win.y = math.floor(y) end
    fitWindow(win)
    return true, win.x, win.y
end

function wm.setWindowResizable(id, resizable)
    local win = findWindow(id)
    if not win then return false end
    win.resizable = resizable ~= false
    if not win.resizable and resizeWindow and resizeWindow.win == win then
        resizeWindow = nil
    end
    return true
end

function wm.setWindowSizeLimits(id, minWidth, minHeight, maxWidth, maxHeight)
    local win = findWindow(id)
    if not win then return false end
    win.minWidth = tonumber(minWidth) and math.floor(minWidth) or win.minWidth
    win.minHeight = tonumber(minHeight) and math.floor(minHeight) or win.minHeight
    win.maxWidth = tonumber(maxWidth) and math.floor(maxWidth) or win.maxWidth
    win.maxHeight = tonumber(maxHeight) and math.floor(maxHeight) or win.maxHeight
    return wm.resizeWindow(id)
end

wm.createTab = wm.createWindow

function wm.focusWindow(id)
    local win = findWindow(id)
    if not win or win.dead then return false end
    win.minimized = false
    raiseWindow(win)
    return true
end

wm.focusTab = wm.focusWindow

function wm.focusOwner(owner)
    for _, win in ipairs(windows) do
        if win.co == owner then return wm.focusWindow(win.id) end
    end
    return false
end

local function focusMostRecentVisible()
    for i = #windows, 1, -1 do
        if not windows[i].minimized then
            focusedId = windows[i].id
            return
        end
    end
    focusedId = nil
end

function wm.minimizeWindow(id)
    local win = findWindow(id)
    if not win or win.minimized then return false end

    win.minimized = true
    win.client.setVisible(false)
    if mouseTarget == win then mouseTarget = nil end
    if dragWindow and dragWindow.win == win then dragWindow = nil end
    if resizeWindow and resizeWindow.win == win then resizeWindow = nil end
    if focusedId == id then focusMostRecentVisible() end
    return true
end

function wm.closeWindow(id)
    local index = findIndex(id)
    if not index then return false end

    local win = table.remove(windows, index)
    win.client.setVisible(false)
    win.dead = true
    cleanupTasks(win)
    if win.process and win.process.directWindow and _G.task then
        local wasActive = win.process.status ~= "stopped" and win.process.status ~= "failed"
        if _G.task.closeWindowProcess then
            _G.task.closeWindowProcess(win.process)
        end
        if wasActive and _G.task.reap then _G.task.reap(win.process) end
    end
    if mouseTarget == win then mouseTarget = nil end
    if dragWindow == win then dragWindow = nil end
    if resizeWindow and resizeWindow.win == win then resizeWindow = nil end

    if focusedId == id then
        focusMostRecentVisible()
    end

    if win.onClose then win.onClose(id) end
    return true
end

wm.closeTab = wm.closeWindow

function wm.setWindowCloseHandler(id, handler)
    local win = findWindow(id)
    if not win or type(handler) ~= "function" then return false end
    win.onClose = handler
    return true
end

function wm.getWindows()
    local result = {}
    for i, win in ipairs(windows) do
        result[i] = {
            id = win.id,
            name = win.name,
            x = win.x,
            y = win.y,
            width = win.width,
            height = win.height,
            pid = win.process and win.process.pid,
            focused = win.id == focusedId,
            minimized = win.minimized == true,
            resizable = win.resizable ~= false
        }
    end
    return result
end

-- System menu (dropdown under the "lightOS" label in the top bar)
local LOGO_WIDTH = 9 -- #" lightOS "

local systemMenu = { open = false, items = {}, box = nil }

local function runSystemProgram(path)
    local ok, err = os.run(createWindowEnv(path, nil), path)
    if not ok then
        lastError = err and tostring(err) or ("Could not run " .. path)
    end
end

local function openAbout()
    for _, win in ipairs(windows) do
        if win.name == "About lightOS" then
            wm.focusWindow(win.id)
            return
        end
    end
    wm.createWindowEx("About lightOS", "/bin/about", {
        width = 25,
        height = 10,
        resizable = false,
    })
end

local function runOtherOpen()
    for _, win in ipairs(windows) do
        if win.name == "Run" then
            wm.focusTab(win.id)
            return
        end
    end
    wm.createWindowEx("Run", "/lightOS/run.lua", {
        width = 25,
        height = 10,
        resizable = false,
    })
end

local function runMenuItem(item)
    local ok, err = pcall(item.callback)
    if not ok then lastError = tostring(err) end
end

-- Public API: extend the lightOS menu from other programs.
function wm.addSystemMenuItem(name, callback, index)
    if type(callback) ~= "function" then return false end
    local item = { name = tostring(name), callback = callback }
    table.insert(systemMenu.items, index or (#systemMenu.items + 1), item)
    return true
end

function wm.addSystemMenuSeparator(index)
    table.insert(systemMenu.items, index or (#systemMenu.items + 1), { separator = true })
    return true
end

wm.addSystemMenuItem("About", openAbout)
wm.addSystemMenuItem("Run", runOtherOpen)
wm.addSystemMenuSeparator()
wm.addSystemMenuItem("Reboot", function() runSystemProgram("/bin/reboot") end)
wm.addSystemMenuItem("Shutdown", function() runSystemProgram("/bin/shutdown") end)
wm.addSystemMenuSeparator()
wm.addSystemMenuItem("Console", function() error("Press to open console") end)

local function drawSystemMenu()
    systemMenu.box = nil
    if not systemMenu.open or #systemMenu.items == 0 then return end

    local width = 8
    for _, item in ipairs(systemMenu.items) do
        if not item.separator then width = math.max(width, #item.name + 2) end
    end
    width = math.min(width, termW)

    local rows = math.min(#systemMenu.items, termH - 1)
    systemMenu.box = { x1 = 1, x2 = width, y1 = 2, y2 = 1 + rows }

    for i = 1, rows do
        local item = systemMenu.items[i]
        nativeTerm.setCursorPos(1, 1 + i)
        nativeTerm.setBackgroundColor(colors.lightGray)
        nativeTerm.setTextColor(colors.black)
        if item.separator then
            nativeTerm.write(string.rep("-", width))
        else
            local text = (" " .. item.name):sub(1, width)
            nativeTerm.write(text .. string.rep(" ", width - #text))
        end
    end

    nativeTerm.setBackgroundColor(colors.black)
    nativeTerm.setTextColor(colors.white)
end

local function drawTopBar()
    nativeTerm.setCursorPos(1, 1)
    nativeTerm.setBackgroundColor(colors.gray)
    nativeTerm.setTextColor(colors.white)
    nativeTerm.write(string.rep(" ", termW))

    for _, win in ipairs(windows) do
        win.menuStart = nil
        win.menuEnd = nil
    end

    local function drawLabel(x, text, bg, fg)
        if x > termW then return x end
        text = text:sub(1, termW - x + 1)
        nativeTerm.setCursorPos(x, 1)
        nativeTerm.setBackgroundColor(bg)
        nativeTerm.setTextColor(fg)
        nativeTerm.write(text)
        return x + #text
    end

    drawLabel(1, " lightOS ", systemMenu.open and colors.lightBlue or colors.blue, colors.white)
    drawLabel(10, "[+]", colors.gray, colors.white)

    local x = 14
    for _, win in ipairs(windows) do
        local label = win.minimized and (" [" .. win.name .. "] ") or (" " .. win.name .. " ")
        local first = x
        local background = win.id == focusedId and colors.white
            or win.minimized and colors.black
            or colors.gray
        x = drawLabel(x, label, background,
            win.id == focusedId and colors.black or colors.lightGray)
        win.menuStart = first
        win.menuEnd = x - 1
        if x > termW then break end
    end

    if lastError then
        local message = ("! " .. lastError):match("^[^\n]*")
        message = message:sub(1, termW)
        nativeTerm.setCursorPos(math.max(1, termW - #message + 1), 1)
        nativeTerm.setBackgroundColor(colors.red)
        nativeTerm.setTextColor(colors.white)
        nativeTerm.write(message)
    end

    nativeTerm.setBackgroundColor(colors.black)
    nativeTerm.setTextColor(colors.white)
end

local function drawFrame(win)
    local focused = win.id == focusedId
    local border = focused and colors.lightBlue or colors.gray
    local titleBg = focused and colors.blue or colors.gray
    local titleFg = colors.white

    nativeTerm.setBackgroundColor(border)
    nativeTerm.setTextColor(colors.white)
    nativeTerm.setCursorPos(win.x, win.y)
    nativeTerm.write("+" .. string.rep("-", math.max(0, win.width - 2)) .. "+")

    for y = win.y + 1, win.y + win.height - 2 do
        nativeTerm.setCursorPos(win.x, y)
        nativeTerm.write("|")
        nativeTerm.setCursorPos(win.x + win.width - 1, y)
        nativeTerm.write("|")
    end

    nativeTerm.setCursorPos(win.x, win.y + win.height - 1)
    nativeTerm.write("+" .. string.rep("-", math.max(0, win.width - 2)) .. "+")
    if win.resizable ~= false then
        nativeTerm.setCursorPos(win.x + win.width - 1, win.y + win.height - 1)
        nativeTerm.setBackgroundColor(colors.green)
        nativeTerm.setTextColor(colors.black)
        nativeTerm.write("#")
    end

    if win.width >= 9 then
        local fieldWidth = win.width - 8
        local title = (" " .. win.name):sub(1, fieldWidth)
        title = title .. string.rep(" ", fieldWidth - #title)
        nativeTerm.setCursorPos(win.x, win.y)
        nativeTerm.setBackgroundColor(titleBg)
        nativeTerm.setTextColor(titleFg)
        nativeTerm.write("+" .. title)
        nativeTerm.setBackgroundColor(colors.yellow)
        nativeTerm.setTextColor(colors.black)
        nativeTerm.write("[-]")
        nativeTerm.setBackgroundColor(colors.red)
        nativeTerm.write("[x]")
        nativeTerm.setBackgroundColor(titleBg)
        nativeTerm.setTextColor(titleFg)
        nativeTerm.write("+")
    elseif win.width >= 6 then
        local fieldWidth = win.width - 5
        local title = (" " .. win.name):sub(1, fieldWidth)
        title = title .. string.rep(" ", fieldWidth - #title)
        nativeTerm.setCursorPos(win.x, win.y)
        nativeTerm.setBackgroundColor(titleBg)
        nativeTerm.setTextColor(titleFg)
        nativeTerm.write("+" .. title)
        nativeTerm.setBackgroundColor(colors.red)
        nativeTerm.setTextColor(colors.black)
        nativeTerm.write("[x]")
        nativeTerm.setBackgroundColor(titleBg)
        nativeTerm.setTextColor(titleFg)
        nativeTerm.write("+")
    end
end

local function drawDesktop()
    for _, win in ipairs(windows) do
        win.client.setVisible(false)
    end

    nativeTerm.setCursorBlink(false)
    nativeTerm.setBackgroundColor(colors.black)
    nativeTerm.setTextColor(colors.white)
    nativeTerm.clear()
    drawTopBar()

    for _, win in ipairs(windows) do
        if not win.minimized then
            renderContent(win)
            drawFrame(win)
            win.client.setVisible(true)
        end
    end

    drawSystemMenu()

    local focused = findWindow(focusedId)
    if focused and not systemMenu.open and focused.client.getCursorBlink() then
        local x, y = focused.client.getCursorPos()
        nativeTerm.setCursorPos(focused.x + x, focused.y + y)
        nativeTerm.setCursorBlink(true)
    end
end

local function hitTest(x, y)
    for i = #windows, 1, -1 do
        local win = windows[i]
        if not win.minimized
            and x >= win.x and x < win.x + win.width
            and y >= win.y and y < win.y + win.height then
            return win
        end
    end
end

local function translateMouseEvent(event, win)
    local translated = pack(unpackValues(event))
    translated[3] = event[3] - win.x
    translated[4] = event[4] - win.y
    return translated
end

resumeWindow = function(win, event)
    if win.dead then return end

    local oldTerm = term.redirect(win.buffer)
    if _G.task and _G.task.stepBackground then
        _G.task.stepBackground(event, win.co)
    end

    local eventName = event and event[1]
    local failure
    if win.process and win.process.directWindow and _G.task and _G.task.stepWindow then
        _G.task.stepWindow(win.process, event)
        if win.process.status == "failed" then
            win.dead = true
            failure = "Window '" .. win.name .. "' crashed: " .. tostring(win.process.error)
        elseif win.process.status == "stopped" then
            win.dead = true
        else
            win.filter = win.process.filter
        end
    elseif coroutine.status(win.co) == "dead" then
        win.dead = true
    elseif not win.filter or not eventName or eventName == win.filter or eventName == "terminate" then
        local results = pack(coroutine.resume(win.co, unpackValues(event)))
        if not results[1] then
            win.dead = true
            failure = "Window '" .. win.name .. "' crashed: " .. tostring(results[2])
        elseif coroutine.status(win.co) == "dead" then
            win.dead = true
        else
            win.filter = results[2]
        end
    end

    term.redirect(oldTerm)
    if failure then lastError = failure end
end

local function reapClosedWindows()
    for i = #windows, 1, -1 do
        local win = windows[i]
        if win.dead then
            win.client.setVisible(false)
            cleanupTasks(win)
            if win.process and win.process.directWindow and _G.task and _G.task.reap then
                _G.task.reap(win.process)
            end
            table.remove(windows, i)
            if focusedId == win.id then
                focusMostRecentVisible()
            end
            if win.onClose then win.onClose(win.id) end
        end
    end
end

local function dispatchToWindow(win, event)
    if win then resumeWindow(win, event) end
end

local function handleTopBarClick(x)
    if x >= 1 and x <= LOGO_WIDTH then
        systemMenu.open = not systemMenu.open
        return true
    end
    systemMenu.open = false

    if x >= 10 and x <= 12 then
        if type(_G.lightos_shell) == "string" then
            wm.createWindow("Shell", _G.lightos_shell)
        else
            lastError = "Gelaxy: shell program is not configured"
        end
        return true
    end

    for _, win in ipairs(windows) do
        if win.menuStart and x >= win.menuStart and x <= win.menuEnd then
            wm.focusWindow(win.id)
            return true
        end
    end
    return true
end

local function handleEvent(event)
    local name = event[1]

    if name == "term_resize" then
        termW, termH = nativeTerm.getSize()
        systemMenu.open = false
        dragWindow = nil
        resizeWindow = nil
        for _, win in ipairs(windows) do fitWindow(win) end
        for _, win in ipairs(windows) do resumeWindow(win, event) end
        return
    end

    if name == "mouse_click" then
        local button, x, y = event[2], event[3], event[4]
        if systemMenu.open and y ~= 1 then
            systemMenu.open = false
            local box = systemMenu.box
            if box and button == 1 and x >= box.x1 and x <= box.x2
                and y >= box.y1 and y <= box.y2 then
                local item = systemMenu.items[y - box.y1 + 1]
                if item and not item.separator then runMenuItem(item) end
            end
            return
        end

        if y == 1 then
            handleTopBarClick(x)
            return
        end

        local win = hitTest(x, y)
        if not win then
            focusedId = nil
            dragWindow = nil
            mouseTarget = nil
            return
        end

        raiseWindow(win)
        if y == win.y then
            mouseTarget = nil
            if win.width >= 6 and x >= win.x + win.width - 4 and x <= win.x + win.width - 2 then
                wm.closeWindow(win.id)
            elseif win.width >= 9 and x >= win.x + win.width - 7 and x <= win.x + win.width - 5 then
                wm.minimizeWindow(win.id)
            elseif button == 1 then
                dragWindow = { win = win, offsetX = x - win.x, offsetY = y - win.y }
            end
            return
        end

        if button == 1 and win.resizable ~= false and win.width >= 4
            and x == win.x + win.width - 1
            and y == win.y + win.height - 1 then
            mouseTarget = nil
            resizeWindow = {
                win = win,
                startX = x,
                startY = y,
                width = win.width,
                height = win.height
            }
            return
        end

        if x > win.x and x < win.x + win.width - 1
            and y < win.y + win.height - 1 then
            mouseTarget = win
            dispatchToWindow(win, translateMouseEvent(event, win))
        else
            mouseTarget = nil
        end
        return
    end

    if name == "mouse_drag" then
        local x, y = event[3], event[4]
        if resizeWindow then
            local state = resizeWindow
            local win = state.win
            local oldWidth, oldHeight = win.width, win.height
            local limMinW, limMaxW, limMinH, limMaxH = sizeLimits(win)
            local maxWidth = math.max(1, math.min(limMaxW, termW - win.x + 1))
            local maxHeight = math.max(2, math.min(limMaxH, termH - win.y + 1))
            win.width = clamp(
                state.width + x - state.startX,
                math.min(limMinW, maxWidth),
                maxWidth
            )
            win.height = clamp(
                state.height + y - state.startY,
                math.min(limMinH, maxHeight),
                maxHeight
            )
            fitWindow(win)
            if win.width ~= oldWidth or win.height ~= oldHeight then
                resumeWindow(win, { n = 1, "term_resize" })
            end
            return
        end

        if dragWindow then
            local win = dragWindow.win
            win.x = x - dragWindow.offsetX
            win.y = y - dragWindow.offsetY
            fitWindow(win)
            return
        end

        if mouseTarget and findWindow(mouseTarget.id) then
            dispatchToWindow(mouseTarget, translateMouseEvent(event, mouseTarget))
        end
        return
    end

    if name == "mouse_up" then
        if mouseTarget and findWindow(mouseTarget.id) then
            dispatchToWindow(mouseTarget, translateMouseEvent(event, mouseTarget))
        end
        dragWindow = nil
        resizeWindow = nil
        mouseTarget = nil
        return
    end

    if name == "mouse_scroll" then
        local win = hitTest(event[3], event[4])
        if win then
            raiseWindow(win)
            if event[3] > win.x and event[3] < win.x + win.width - 1
                and event[4] > win.y and event[4] < win.y + win.height - 1 then
                scrollContent(win, -event[2] * 3)
            end
            dispatchToWindow(win, translateMouseEvent(event, win))
        end
        return
    end

    if systemMenu.open and name == "key" and event[2] == keys.escape then
        systemMenu.open = false
        return
    end

    local focused = findWindow(focusedId)
    if name == "key" and focused and focused.scrollable then
        if event[2] == keys.pageUp
            and scrollContent(focused, -math.max(1, focused.contentHeight - 1)) then
            return
        elseif event[2] == keys.pageDown
            and scrollContent(focused, math.max(1, focused.contentHeight - 1)) then
            return
        end
    end

    if name == "char" or name == "key" or name == "key_up" or name == "paste" or name == "terminate" then
        dispatchToWindow(focused, event)
    else
        for _, win in ipairs(windows) do
            resumeWindow(win, event)
        end
    end
end

function wm.run()
    if #windows == 0 then
        printError("gelaxy: no windows to run")
        return
    end

    drawDesktop()
    while #windows > 0 do
        local event = pack(os.pullEventRaw())
        handleEvent(event)
        reapClosedWindows()
        drawDesktop()
    end
end

return wm