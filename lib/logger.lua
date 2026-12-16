-- logger.lua
local logger = {}

local function getTimestamp()
    local day = os.day()
    local time = textutils.formatTime(os.time(), true)
    return string.format("[Day %d %s]", day, time)
end

local function appendLine(logfile, line)
    if type(logfile) ~= "string" or logfile == "" then
        return false, "Invalid log file path"
    end

    local dir = fs.getDir(logfile)
    if dir ~= "" and not fs.exists(dir) then
        fs.makeDir(dir)
    end

    local lf, err = fs.open(logfile, "a")
    if not lf then
        return false, err or "Cannot open log file"
    end

    lf.writeLine(line)
    lf.close()
    return true
end

function logger.create_logfile(name)
    local dir = fs.getDir(name)
    if dir ~= "" and not fs.exists(dir) then
        fs.makeDir(dir)
    end

    local lf, err = fs.open(name, "w")
    if not lf then
        return false, err or "Cannot create log file"
    end

    lf.close()
    return true
end

function logger.write_title(logfile, title)
    local header = string.format("=== %s %s ===", tostring(title), getTimestamp())
    return appendLine(logfile, header)
end

function logger.write_ok(logfile, log)
    return appendLine(logfile, getTimestamp() .. " [ OK ]: " .. tostring(log))
end

function logger.write_err(logfile, log)
    return appendLine(logfile, getTimestamp() .. " [ ERROR ]: " .. tostring(log))
end

function logger.write_warn(logfile, log)
    return appendLine(logfile, getTimestamp() .. " [ WARN ]: " .. tostring(log))
end

function logger.write_info(logfile, log)
    return appendLine(logfile, getTimestamp() .. " [ INFO ]: " .. tostring(log))
end

return logger
