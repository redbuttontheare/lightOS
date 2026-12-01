-- Copyright (C) 2026 redbuttontheare@gmail.com
-- GNU GPL v3.0
local console = {}

local function setColorSafe(color)
    if term.isColor() then
        term.setTextColor(color)
    end
end

local function printTag(tag, color, msg)
    local prevColor = term.getTextColor()
    setColorSafe(colors.white)
    write("[ ")
    setColorSafe(color)
    write(tag)
    setColorSafe(colors.white)
    write(" ]: ")
    print(tostring(msg))
    setColorSafe(prevColor)
end

function console.print_info(msg)
    printTag("INFO", colors.yellow, msg)
end

function console.print_ok(msg)
    printTag("OK", colors.green, msg)
end

function console.print_error(msg)
    printTag("ERROR", colors.red, msg)
end

function console.print_warn(msg)
    printTag("WARN", colors.orange, msg)
end

function console.print_red(msg)
    local prevColor = term.getTextColor()
    setColorSafe(colors.red)
    print(tostring(msg))
    setColorSafe(prevColor)
end

function console.print_green(msg)
    local prevColor = term.getTextColor()
    setColorSafe(colors.green)
    print(tostring(msg))
    setColorSafe(prevColor)
end

function console.print_yellow(msg)
    local prevColor = term.getTextColor()
    setColorSafe(colors.yellow)
    print(tostring(msg))
    setColorSafe(prevColor)
end

return console
