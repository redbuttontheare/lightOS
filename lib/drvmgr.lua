local manager = {}
local drivers = {}
local nodes = {}

local function validName(name)
    return type(name) == "string"
        and name ~= ""
        and name ~= "."
        and name ~= ".."
        and name:match("^[%w_.%-]+$") ~= nil
end

local function invoke(callback, ...)
    local results = table.pack(pcall(callback, ...))
    if not results[1] then
        return false, tostring(results[2])
    end
    return true, table.unpack(results, 2, results.n)
end

function manager.loadDriver(name, path)
    if not validName(name) then
        return false, "Invalid driver name."
    end
    if drivers[name] then
        return false, "Driver is already loaded: " .. name
    end

    path = path or ("/lib/drivers/" .. name .. ".lua")
    local ok, driver = pcall(dofile, path)
    if not ok then
        return false, "Could not load driver '" .. name .. "': " .. tostring(driver)
    end
    if type(driver) ~= "table" then
        return false, "Driver must return a table: " .. path
    end
    if driver.name ~= name then
        return false, "Driver name does not match requested name '" .. name .. "'."
    end
    if type(driver.type) ~= "string" or driver.type == "" then
        return false, "Driver '" .. name .. "' must declare a type."
    end
    if driver.protected ~= nil and type(driver.protected) ~= "boolean" then
        return false, "Driver '" .. name .. "' protected flag must be a boolean."
    end
    if driver.properties ~= nil and type(driver.properties) ~= "table" then
        return false, "Driver '" .. name .. "' properties must be a table."
    end
    if driver.methods ~= nil and type(driver.methods) ~= "table" then
        return false, "Driver '" .. name .. "' methods must be a table."
    end
    if driver.init ~= nil and type(driver.init) ~= "function" then
        return false, "Driver '" .. name .. "' init must be a function."
    end
    if driver.deinit ~= nil and type(driver.deinit) ~= "function" then
        return false, "Driver '" .. name .. "' deinit must be a function."
    end

    for propertyName, property in pairs(driver.properties or {}) do
        if not validName(propertyName) or type(property) ~= "table"
            or (property.get ~= nil and type(property.get) ~= "function")
            or (property.set ~= nil and type(property.set) ~= "function")
            or (property.get == nil and property.set == nil) then
            return false, "Invalid property definition in driver '" .. name .. "'."
        end
    end
    for methodName, method in pairs(driver.methods or {}) do
        if not validName(methodName) or type(method) ~= "function" then
            return false, "Invalid method definition in driver '" .. name .. "'."
        end
    end

    drivers[name] = driver
    return true, driver
end

function manager.attach(driverName, nodeName)
    local driver = drivers[driverName]
    if not driver then
        return false, "Driver is not loaded: " .. tostring(driverName)
    end

    nodeName = nodeName or driverName
    if not validName(nodeName) then
        return false, "Invalid node name."
    end
    if nodes[nodeName] then
        return false, "Node already exists: " .. nodeName
    end

    local node = {
        name = nodeName,
        type = driver.type,
        driver = driver,
        state = {}
    }

    if driver.init then
        local ok, result, detail = invoke(driver.init, node)
        local initError
        if not ok then
            initError = tostring(result)
        elseif result == false then
            initError = tostring(detail or "initialization rejected")
        end
        if initError then
            local message = "Driver init failed for '" .. nodeName .. "': " .. initError
            if driver.deinit then
                local cleanupOk, cleanupResult, cleanupDetail = invoke(driver.deinit, node)
                if not cleanupOk then
                    message = message .. "; cleanup failed: " .. tostring(cleanupResult)
                elseif cleanupResult == false then
                    message = message .. "; cleanup failed: "
                        .. tostring(cleanupDetail or "deinitialization rejected")
                end
            end
            return false, message
        end
    end

    nodes[nodeName] = node
    return true, node
end

function manager.detach(nodeName)
    local node = nodes[nodeName]
    if not node then
        return false, "Node not found: " .. tostring(nodeName)
    end
    if node.driver.protected then
        return false, "Node is protected and cannot be detached: " .. nodeName
    end

    if node.driver.deinit then
        local ok, result, detail = invoke(node.driver.deinit, node)
        if not ok then
            return false, "Driver deinit failed for '" .. nodeName .. "': " .. result
        end
        if result == false then
            return false, "Driver deinit failed for '" .. nodeName .. "': "
                .. tostring(detail or "deinitialization rejected")
        end
    end
    nodes[nodeName] = nil
    return true
end

function manager.unloadDriver(name)
    local driver = drivers[name]
    if not driver then
        return false, "Driver is not loaded: " .. tostring(name)
    end
    if driver.protected then
        return false, "Driver is protected and cannot be unloaded: " .. name
    end
    for _, node in pairs(nodes) do
        if node.driver.name == name then
            return false, "Detach node '" .. node.name .. "' before unloading driver."
        end
    end
    drivers[name] = nil
    return true
end

function manager.getNode(name)
    return nodes[name]
end

function manager.getProperty(nodeName, propertyName)
    local node = nodes[nodeName]
    if not node then return false, "Node not found: " .. tostring(nodeName) end

    local property = (node.driver.properties or {})[propertyName]
    if not property or not property.get then
        return false, "Property is not readable: " .. tostring(propertyName)
    end
    return invoke(property.get, node)
end

function manager.setProperty(nodeName, propertyName, value)
    local node = nodes[nodeName]
    if not node then return false, "Node not found: " .. tostring(nodeName) end

    local property = (node.driver.properties or {})[propertyName]
    if not property or not property.set then
        return false, "Property is not writable: " .. tostring(propertyName)
    end
    return invoke(property.set, node, value)
end

function manager.callMethod(nodeName, methodName, ...)
    local node = nodes[nodeName]
    if not node then return false, "Node not found: " .. tostring(nodeName) end

    local method = (node.driver.methods or {})[methodName]
    if not method then
        return false, "Method not found: " .. tostring(methodName)
    end
    return invoke(method, node, ...)
end

function manager.listDrivers()
    local result = {}
    for name, driver in pairs(drivers) do
        result[#result + 1] = { name = name, type = driver.type }
    end
    table.sort(result, function(a, b) return a.name < b.name end)
    return result
end

function manager.listNodes()
    local result = {}
    for name, node in pairs(nodes) do
        result[#result + 1] = {
            name = name,
            type = node.type,
            driver = node.driver.name
        }
    end
    table.sort(result, function(a, b) return a.name < b.name end)
    return result
end

return manager
