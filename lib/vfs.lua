-- /lib/drivers/vfs.lua
-- Virtual Filesystem Driver for lightOS drvmgr
-- Implements VFS operations, permissions, and global _G.fs proxy via driver nodes.

local ok_util, util = pcall(require, "util")
if not ok_util then
    util = { syscall = {} }
end

local native_fs = _G._raw_fs or _G.fs
_G._raw_fs = native_fs

local function getCurrentUser()
    if util.syscall and util.syscall.getuser then
        return util.syscall.getuser()
    end
    return _G.currentUser or "root"
end

local function normalizePath(cwd, path)
    if path == "" or path == "." then
        return cwd
    end
    if path:sub(1, 1) ~= "/" then
        path = (cwd == "/" and "" or cwd) .. "/" .. path
    end
    local parts = {}
    for part in path:gmatch("[^/]+") do
        if part == ".." then
            table.remove(parts)
        elseif part ~= "." then
            table.insert(parts, part)
        end
    end
    return "/" .. table.concat(parts, "/")
end

local function parseMode(modeStr)
    if type(modeStr) == "table" then
        return {
            read = modeStr.read == true,
            write = modeStr.write == true,
            execute = modeStr.execute == true
        }
    elseif type(modeStr) == "string" then
        return {
            read = modeStr:find("r") ~= nil,
            write = modeStr:find("w") ~= nil,
            execute = modeStr:find("x") ~= nil
        }
    end
    return { read = true, write = false, execute = false }
end

local function saveMeta(node)
    if native_fs then
        local f = native_fs.open("/.vfs_meta", "w")
        if f then
            f.write(textutils.serialize(node.state.meta))
            f.close()
        end
    end
end

local function loadMeta(node)
    node.state.meta = {}
    if native_fs and native_fs.exists("/.vfs_meta") then
        local f = native_fs.open("/.vfs_meta", "r")
        if f then
            local data = f.readAll()
            f.close()
            local ok, tbl = pcall(textutils.unserialize, data)
            if ok and type(tbl) == "table" then
                node.state.meta = tbl
            end
        end
    end
end

local function resolveAbs(node, path)
    if path:sub(1, 1) == "/" then
        return normalizePath(node.state.cwd, path)
    end
    local cwd = (util.syscall and util.syscall.getcwd and util.syscall.getcwd())
        or (_G.shell and _G.shell.dir and _G.shell.dir())
        or node.state.cwd
    return normalizePath(node.state.cwd, cwd .. "/" .. path)
end

local function checkPermission(node, absPath, action)
    local user = getCurrentUser()
    if user == "root" then return true end
    local meta = node.state.meta[absPath]
    if not meta then return true end
    if meta.owner == user then
        local p = meta.permissions[user] or { read = true, write = true, execute = true }
        return p[action] == true
    end
    local p = meta.permissions[user] or meta.worldPermissions or { read = true, write = false, execute = true }
    return p[action] == true
end

local driver = {
    name = "vfs",
    type = "filesystem",
    protected = true,

    init = function(node)
        if not native_fs then
            return false, "Native CraftOS fs is unavailable"
        end
        node.state.cwd = "/"
        node.state.mounts = {
            { path = "/", type = "craftfs", source = "/", options = {} }
        }
        loadMeta(node)
        return true
    end,

    deinit = function(node)
        saveMeta(node)
        if node.state.globalInstalled and _G._raw_fs then
            _G.fs = _G._raw_fs
            node.state.globalInstalled = false
        end
        return true
    end,

    properties = {
        cwd = {
            get = function(node)
                return node.state.cwd
            end,
            set = function(node, value)
                if type(value) ~= "string" then
                    error("cwd must be a string", 2)
                end
                node.state.cwd = normalizePath(node.state.cwd, value)
            end
        },
        mounts = {
            get = function(node)
                return node.state.mounts
            end
        },
        globalInstalled = {
            get = function(node)
                return node.state.globalInstalled == true
            end
        }
    },

    methods = {
        combine = function(node, ...)
            if util.syscall and util.syscall.combine then
                return util.syscall.combine(...)
            end
            local joined = table.concat({ ... }, "/")
            return normalizePath(node.state.cwd, joined)
        end,

        absolute = function(node, path)
            return resolveAbs(node, path)
        end,

        basename = function(node, path)
            return normalizePath(node.state.cwd, path):match("[^/]*$")
        end,

        dirname = function(node, path)
            local p = normalizePath(node.state.cwd, path):match("^(.*)/[^/]*$")
            return (p == "" or p == nil) and "/" or p
        end,

        stat = function(node, path, nolink)
            if util.syscall and util.syscall.stat then
                return util.syscall.stat(path, nolink)
            end
            local abs = resolveAbs(node, path)
            if not native_fs.exists(abs) then
                return nil
            end
            local meta = node.state.meta[abs] or {}
            local isDir = native_fs.isDir(abs)
            local attr = native_fs.attributes and native_fs.attributes(abs) or {}
            return {
                type = meta.type or (isDir and "directory" or "file"),
                size = isDir and 0 or (attr.size or native_fs.getSize(abs)),
                created = attr.created or 0,
                modified = attr.modified or 0,
                owner = meta.owner or "root",
                permissions = meta.permissions or {},
                worldPermissions = meta.worldPermissions or { read = true, write = false, execute = true },
                mountpoint = "/",
                special = meta.special or {}
            }
        end,

        open = function(node, path, mode)
            if util.syscall and util.syscall.open then
                return util.syscall.open(path, mode)
            end
            local abs = resolveAbs(node, path)
            local action = (mode:find("w") or mode:find("a")) and "write" or "read"
            if not checkPermission(node, abs, action) then
                return nil, "Permission denied"
            end
            local h, err = native_fs.open(abs, mode)
            if h and action == "write" and not node.state.meta[abs] then
                local user = getCurrentUser()
                node.state.meta[abs] = {
                    owner = user,
                    permissions = { [user] = { read = true, write = true, execute = false } },
                    worldPermissions = { read = true, write = false, execute = false }
                }
                saveMeta(node)
            end
            return h, err
        end,

        list = function(node, path)
            if util.syscall and util.syscall.list then
                return util.syscall.list(path)
            end
            local abs = resolveAbs(node, path)
            if not checkPermission(node, abs, "read") then
                error("Permission denied", 2)
            end
            if not native_fs.isDir(abs) then
                error("Not a directory", 2)
            end
            local list = native_fs.list(abs)
            local filtered = {}
            for _, item in ipairs(list) do
                if item ~= ".vfs_meta" then
                    table.insert(filtered, item)
                end
            end
            return filtered
        end,

        remove = function(node, path)
            if util.syscall and util.syscall.remove then
                return util.syscall.remove(path)
            end
            local abs = resolveAbs(node, path)
            if not checkPermission(node, abs, "write") then
                error("Permission denied", 2)
            end
            native_fs.delete(abs)
            node.state.meta[abs] = nil
            saveMeta(node)
        end,

        rename = function(node, from, to)
            if util.syscall and util.syscall.rename then
                return util.syscall.rename(from, to)
            end
            local absFrom = resolveAbs(node, from)
            local absTo = resolveAbs(node, to)
            if not checkPermission(node, absFrom, "write") then
                error("Permission denied", 2)
            end
            native_fs.move(absFrom, absTo)
            node.state.meta[absTo] = node.state.meta[absFrom]
            node.state.meta[absFrom] = nil
            saveMeta(node)
        end,

        mkdir = function(node, path)
            if util.syscall and util.syscall.mkdir then
                return util.syscall.mkdir(path)
            end
            local abs = resolveAbs(node, path)
            native_fs.makeDir(abs)
            if not node.state.meta[abs] then
                local user = getCurrentUser()
                node.state.meta[abs] = {
                    owner = user,
                    permissions = { [user] = { read = true, write = true, execute = true } },
                    worldPermissions = { read = true, write = false, execute = true }
                }
                saveMeta(node)
            end
        end,

        link = function(node, path, location)
            if util.syscall and util.syscall.link then
                return util.syscall.link(path, location)
            end
            local abs = resolveAbs(node, path)
            node.state.meta[abs] = {
                type = "link",
                owner = getCurrentUser(),
                permissions = {},
                worldPermissions = { read = true, write = false, execute = true },
                special = { target = location }
            }
            saveMeta(node)
        end,

        mkfifo = function(node, path)
            if util.syscall and util.syscall.mkfifo then
                return util.syscall.mkfifo(path)
            end
            local abs = resolveAbs(node, path)
            node.state.meta[abs] = {
                type = "special",
                owner = getCurrentUser(),
                permissions = {},
                worldPermissions = { read = true, write = true, execute = false },
                special = { fifo = true, buffer = {} }
            }
            saveMeta(node)
        end,

        chmod = function(node, path, user, mode)
            if util.syscall and util.syscall.chmod then
                return util.syscall.chmod(path, user, mode)
            end
            local abs = resolveAbs(node, path)
            local curUser = getCurrentUser()
            local meta = node.state.meta[abs] or {
                owner = curUser,
                permissions = {},
                worldPermissions = { read = true, write = false, execute = true }
            }
            if curUser ~= "root" and meta.owner ~= curUser then
                error("Operation not permitted", 2)
            end
            local parsed = parseMode(mode)
            if user == nil then
                meta.worldPermissions = parsed
            else
                meta.permissions[user] = parsed
            end
            node.state.meta[abs] = meta
            saveMeta(node)
        end,

        chown = function(node, path, user)
            if util.syscall and util.syscall.chown then
                return util.syscall.chown(path, user)
            end
            if getCurrentUser() ~= "root" then
                error("Operation not permitted (root required)", 2)
            end
            local abs = resolveAbs(node, path)
            local meta = node.state.meta[abs] or {
                owner = user,
                permissions = {},
                worldPermissions = { read = true, write = false, execute = true }
            }
            meta.owner = user
            node.state.meta[abs] = meta
            saveMeta(node)
        end,

        chroot = function(node, path)
            if util.syscall and util.syscall.chroot then
                return util.syscall.chroot(path)
            end
            if getCurrentUser() ~= "root" then
                error("chroot requires root", 2)
            end
            node.state.cwd = resolveAbs(node, path)
        end,

        mount = function(node, fsType, src, dest, options)
            if util.syscall and util.syscall.mount then
                return util.syscall.mount(fsType, src, dest, options)
            end
            table.insert(node.state.mounts, {
                path = resolveAbs(node, dest),
                type = fsType,
                source = src,
                options = options or {}
            })
        end,

        unmount = function(node, path)
            if util.syscall and util.syscall.unmount then
                return util.syscall.unmount(path)
            end
            local abs = resolveAbs(node, path)
            for i = #node.state.mounts, 1, -1 do
                if node.state.mounts[i].path == abs then
                    table.remove(node.state.mounts, i)
                    return true
                end
            end
            return false
        end,

        copy = function(node, from, to, preserve)
            local stat = assert(driver.methods.stat(node, from), from .. ": No such file or directory")
            if stat.type == "directory" then
                local list = driver.methods.list(node, from)
                driver.methods.mkdir(node, to)
                for _, v in ipairs(list) do
                    driver.methods.copy(node, driver.methods.combine(node, from, v), driver.methods.combine(node, to, v), preserve)
                end
            else
                local fromfile, err = driver.methods.open(node, from, "rb")
                if not fromfile then error(err, 2) end
                local tofile, err = driver.methods.open(node, to, "wb")
                if not tofile then fromfile.close() error(err, 2) end
                repeat
                    local buf = fromfile.read(512)
                    if buf then tofile.write(buf) end
                until not buf
                tofile.close()
                fromfile.close()
            end
            if preserve then
                pcall(driver.methods.chmod, node, to, nil, stat.worldPermissions)
                for k, v in pairs(stat.permissions) do
                    pcall(driver.methods.chmod, node, to, k, v)
                end
                if stat.owner then pcall(driver.methods.chown, node, to, stat.owner) end
            end
        end,

        move = function(node, from, to)
            assert(driver.methods.stat(node, from, true), "File not found")
            if driver.methods.stat(node, to) then
                error("File already exists", 2)
            end
            driver.methods.copy(node, from, to, true)
            driver.methods.remove(node, from)
        end,

        find = function(node, wildcard)
            local function aux_find(options, pathc, i)
                if i > #pathc then return {} end
                local pathc_regex = "^" .. pathc[i]:gsub("[%^%$%(%)%%%.%+%-]", "%%%1"):gsub("%*", ".*"):gsub("%?", "."):gsub("%[!", "[^") .. "$"
                local nextOptions = {}
                for _, opt in ipairs(options) do
                    local ok, possible_paths = pcall(driver.methods.list, node, opt)
                    if ok then
                        for _, p in ipairs(possible_paths) do
                            if p:match(pathc_regex) then
                                nextOptions[#nextOptions + 1] = driver.methods.combine(node, opt, p)
                            end
                        end
                    end
                end
                if i + 1 > #pathc then return nextOptions end
                return aux_find(nextOptions, pathc, i + 1)
            end
            local parts = {}
            for p in wildcard:gmatch("[^/]+") do
                parts[#parts + 1] = p
            end
            local retval = aux_find({ wildcard:sub(1, 1) == "/" and "/" or "." }, parts, 1)
            table.sort(retval)
            return retval
        end,

        exists = function(node, path)
            return driver.methods.stat(node, path) ~= nil
        end,

        isDir = function(node, path)
            local s = driver.methods.stat(node, path)
            return s ~= nil and s.type == "directory"
        end,

        effectivePermissions = function(node, file, user)
            user = user or getCurrentUser()
            if type(file) == "string" then
                file = driver.methods.stat(node, file)
                if not file then return nil end
            end
            if user == "root" then
                return { read = true, write = true, execute = true }
            end
            return file.permissions[user] or file.worldPermissions
        end,

        installGlobal = function(node)
            local m = driver.methods
            local fs_proxy = {
                open = function(p, mode) return m.open(node, p, mode) end,
                list = function(p) return m.list(node, p) end,
                exists = function(p) return m.exists(node, p) end,
                isDir = function(p) return m.isDir(node, p) end,
                isReadOnly = function(p)
                    local perms = m.effectivePermissions(node, p)
                    return perms and not perms.write or false
                end,
                getName = function(p) return m.basename(node, p) end,
                getDir = function(p) return m.dirname(node, p) end,
                getSize = function(p)
                    local st = m.stat(node, p)
                    return st and st.size or 0
                end,
                makeDir = function(p) return m.mkdir(node, p) end,
                move = function(f, t) return m.move(node, f, t) end,
                copy = function(f, t, pr) return m.copy(node, f, t, pr) end,
                delete = function(p) return m.remove(node, p) end,
                combine = function(...) return m.combine(node, ...) end,
                find = function(w) return m.find(node, w) end,
                attributes = function(p) return m.stat(node, p) end,

                -- Розширені методи VFS
                chmod = function(p, u, mod) return m.chmod(node, p, u, mod) end,
                chown = function(p, u) return m.chown(node, p, u) end,
                chroot = function(p) return m.chroot(node, p) end,
                mount = function(ft, s, d, o) return m.mount(node, ft, s, d, o) end,
                unmount = function(p) return m.unmount(node, p) end,
                link = function(p, l) return m.link(node, p, l) end,
                mkfifo = function(p) return m.mkfifo(node, p) end,
                stat = function(p, nl) return m.stat(node, p, nl) end,
                effectivePermissions = function(f, u) return m.effectivePermissions(node, f, u) end
            }

            _G.fs = setmetatable(fs_proxy, {
                __index = native_fs
            })
            node.state.globalInstalled = true
            return true
        end
    }
}

return driver
