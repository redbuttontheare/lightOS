-- Copyright (C) 2026 redbuttontheare@gmail.com
-- GNU GPL v3.0
local lapi = {}

function lapi.loadConfig(path)
    local config = {}
    if not fs.exists(path) then return config end
    local file = fs.open(path, "r")
    local line = file.readLine()
    while line do
        if line ~= "" and not string.match(line, "^%s*#") then
            local key, value = string.match(line, "([^=]+)=(.*)")
            if key and value then
                config[string.match(key, "^%s*(.-)%s*$")] = string.match(value, "^%s*(.-)%s*$")
            end
        end
        line = file.readLine()
    end
    file.close()
    return config
end

function lapi.saveConfig(path, key, value)
    local lines = {}
    local keyFound = false
    
    if fs.exists(path) then
        local file = fs.open(path, "r")
        local line = file.readLine()
        while line do
            if line ~= "" and not string.match(line, "^%s*#") then
                local currentKey = string.match(line, "^%s*([%w_]+)%s*=")
                if currentKey == key then
                    line = key .. "=" .. tostring(value)
                    keyFound = true
                end
            end
            table.insert(lines, line)
            line = file.readLine()
        end
        file.close()
    end
    
    if not keyFound then 
        table.insert(lines, key .. "=" .. tostring(value)) 
    end
    
    local file = fs.open(path, "w")
    for _, l in ipairs(lines) do 
        file.writeLine(l) 
    end
    file.close()
end

return lapi