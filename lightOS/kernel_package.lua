local packageManager = {}

local configPath = "/lightOS/config.cfg"
local pkgPath = "/lightOS/pkg.lua"
local installedFilesPath = "/.var/pkgdb/kernel.files"

local function runPkg(...)
    if not fs.exists(pkgPath) then
        return false, "Package manager not found: " .. pkgPath
    end

    local env = setmetatable({}, { __index = _ENV })
    local ok, success, err = pcall(os.run, env, pkgPath, ...)
    if not ok then return false, tostring(success) end
    if not success then return false, tostring(err or "pkg command failed") end
    return true
end

local function packageInstalled()
    return fs.exists(installedFilesPath)
end

local function readInstalledPaths()
    if not packageInstalled() then return {} end

    local file = fs.open(installedFilesPath, "r")
    if not file then return nil, "Could not read " .. installedFilesPath end

    local paths = {}
    local path = file.readLine()
    while path do
        if path ~= "" then paths[#paths + 1] = path end
        path = file.readLine()
    end
    file.close()
    return paths
end

local function removeInstalledPackage()
    local paths, readError = readInstalledPaths()
    if not paths then return false, readError end

    local ok, err = runPkg("uninstall", "kernel", "-y")
    if not ok then return false, err end
    if packageInstalled() then
        return false, "pkg uninstall did not remove the kernel package record"
    end
    for _, path in ipairs(paths) do
        if fs.exists(path) then
            return false, "Kernel package file remains after uninstall: " .. path
        end
    end
    return true
end

function packageManager.install()
    local lapi = dofile("/lib/lapi.lua")
    local cfg = lapi.loadConfig(configPath)
    local version = type(cfg) == "table" and cfg.kver or nil
    if type(version) ~= "string" or not version:match("^[%w%.%-]+$") then
        return false, "Invalid or missing kver in " .. configPath
    end

    local archivePath = "/etc/kernel/lkernel-" .. version .. ".arc"
    if not fs.exists(archivePath) or fs.isDir(archivePath) then
        return false, "Kernel archive not found: " .. archivePath
    end

    if packageInstalled() then
        local ok, err = removeInstalledPackage()
        if not ok then return false, "Previous kernel package cleanup failed: " .. tostring(err) end
    end

    local ok, err = runPkg("local", archivePath, "-y")
    if not ok then return false, err end
    if not packageInstalled() then
        return false, "pkg local did not record the kernel package"
    end
    return true
end

function packageManager.uninstall()
    if not packageInstalled() then return true end

    return removeInstalledPackage()
end

return packageManager
