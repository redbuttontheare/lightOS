-- Virtual Filesystem (VFS) library for lightOS

local filesystem = {}

local ok_util, util = pcall(require, "util")
if not ok_util then
    util = { syscall = {} }
end

local ok_expect, expect = pcall(require, "expect")
if not ok_expect then
    expect = function(idx, val, ...)
        local types = { ... }
        local t = type(val)
        for _, allowed in ipairs(types) do
            if t == allowed then return val end
        end
        error(("bad argument #%d (%s expected, got %s)"):format(idx, table.concat(types, " or "), t), 3)
    end
end

local native_fs = _G.fs
local meta_cache = {}
local mounts = {
    { path = "/", type = "craftfs", source = "/", options = {} }
}
local current_dir = "/"

local function loadMeta()
    if native_fs and native_fs.exists("/.vfs_meta") then
        local f = native_fs.open("/.vfs_meta", "r")
        if f then
            local data = f.readAll()
            f.close()
            local ok, tbl = pcall(textutils.unserialize, data)
            if ok and type(tbl) == "table" then
                meta_cache = tbl
            end
        end
    end
end

local function saveMeta()
    if native_fs then
        local f = native_fs.open("/.vfs_meta", "w")
        if f then
            f.write(textutils.serialize(meta_cache))
            f.close()
        end
    end
end

loadMeta()

local function getCurrentUser()
    if util.syscall and util.syscall.getuser then
        return util.syscall.getuser()
    end
    return _G.currentUser or "root"
end

local function normalizePath(path)
    if path == "" or path == "." then
        return current_dir
    end
    if path:sub(1, 1) ~= "/" then
        path = (current_dir == "/" and "" or current_dir) .. "/" .. path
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

local function checkPermission(path, action)
    local user = getCurrentUser()
    if user == "root" then return true end
    local meta = meta_cache[path]
    if not meta then return true end
    if meta.owner == user then
        local p = meta.permissions[user] or { read = true, write = true, execute = true }
        return p[action] == true
    end
    local p = meta.permissions[user] or meta.worldPermissions or { read = true, write = false, execute = true }
    return p[action] == true
end

--- Combines the specified path components into a single path.
function filesystem.combine(...)
    if util.syscall and util.syscall.combine then
        return util.syscall.combine(...)
    end
    local parts = { ... }
    local joined = table.concat(parts, "/")
    return normalizePath(joined)
end

--- Gets the absolute path from a path string.
function filesystem.absolute(path)
    expect(1, path, "string")
    if path:sub(1, 1) == "/" then
        return normalizePath(path)
    end
    local cwd = (util.syscall and util.syscall.getcwd and util.syscall.getcwd()) or current_dir
    return normalizePath(cwd .. "/" .. path)
end

--- Returns the file name for a path.
function filesystem.basename(path)
    expect(1, path, "string")
    return normalizePath(path):match("[^/]*$")
end

--- Returns the parent directory for a path.
function filesystem.dirname(path)
    expect(1, path, "string")
    local p = normalizePath(path):match("^(.*)/[^/]*$")
    if p == "" or p == nil then
        return "/"
    end
    return p
end

--- Returns a table with information about a file or directory.
function filesystem.stat(path, nolink)
    expect(1, path, "string")
    expect(2, nolink, "nil", "boolean")
    if util.syscall and util.syscall.stat then
        return util.syscall.stat(path, nolink)
    end
    local abs = filesystem.absolute(path)
    if not native_fs or not native_fs.exists(abs) then
        return nil
    end
    local meta = meta_cache[abs] or {}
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
end

--- Opens a file for reading or writing.
function filesystem.open(path, mode)
    expect(1, path, "string")
    expect(2, mode, "string")
    if util.syscall and util.syscall.open then
        return util.syscall.open(path, mode)
    end
    local abs = filesystem.absolute(path)
    local action = (mode:find("w") or mode:find("a")) and "write" or "read"
    if not checkPermission(abs, action) then
        return nil, "Permission denied"
    end
    if not native_fs then
        return nil, "Filesystem backend unavailable"
    end
    local h, err = native_fs.open(abs, mode)
    if h and action == "write" and not meta_cache[abs] then
        meta_cache[abs] = {
            owner = getCurrentUser(),
            permissions = { [getCurrentUser()] = { read = true, write = true, execute = false } },
            worldPermissions = { read = true, write = false, execute = false }
        }
        saveMeta()
    end
    return h, err
end

--- Returns a list of files in a directory.
function filesystem.list(path)
    expect(1, path, "string")
    if util.syscall and util.syscall.list then
        return util.syscall.list(path)
    end
    local abs = filesystem.absolute(path)
    if not checkPermission(abs, "read") then
        error("Permission denied", 2)
    end
    if not native_fs or not native_fs.isDir(abs) then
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
end

--- Deletes a file or directory at a path.
function filesystem.remove(path)
    expect(1, path, "string")
    if util.syscall and util.syscall.remove then
        return util.syscall.remove(path)
    end
    local abs = filesystem.absolute(path)
    if not checkPermission(abs, "write") then
        error("Permission denied", 2)
    end
    if native_fs then
        native_fs.delete(abs)
        meta_cache[abs] = nil
        saveMeta()
    end
end

--- Moves a file or directory on the same filesystem.
function filesystem.rename(from, to)
    expect(1, from, "string")
    expect(2, to, "string")
    if util.syscall and util.syscall.rename then
        return util.syscall.rename(from, to)
    end
    local absFrom = filesystem.absolute(from)
    local absTo = filesystem.absolute(to)
    if not checkPermission(absFrom, "write") then
        error("Permission denied", 2)
    end
    if native_fs then
        native_fs.move(absFrom, absTo)
        meta_cache[absTo] = meta_cache[absFrom]
        meta_cache[absFrom] = nil
        saveMeta()
    end
end

--- Creates a directory, making any parent paths that don't exist.
function filesystem.mkdir(path)
    expect(1, path, "string")
    if util.syscall and util.syscall.mkdir then
        return util.syscall.mkdir(path)
    end
    local abs = filesystem.absolute(path)
    if native_fs then
        native_fs.makeDir(abs)
        if not meta_cache[abs] then
            meta_cache[abs] = {
                owner = getCurrentUser(),
                permissions = { [getCurrentUser()] = { read = true, write = true, execute = true } },
                worldPermissions = { read = true, write = false, execute = true }
            }
            saveMeta()
        end
    end
end

--- Creates a (symbolic) link to a file.
function filesystem.link(path, location)
    expect(1, path, "string")
    expect(2, location, "string")
    if util.syscall and util.syscall.link then
        return util.syscall.link(path, location)
    end
    local abs = filesystem.absolute(path)
    meta_cache[abs] = {
        type = "link",
        owner = getCurrentUser(),
        permissions = {},
        worldPermissions = { read = true, write = false, execute = true },
        special = { target = location }
    }
    saveMeta()
end

--- Creates a FIFO.
function filesystem.mkfifo(path)
    expect(1, path, "string")
    if util.syscall and util.syscall.mkfifo then
        return util.syscall.mkfifo(path)
    end
    local abs = filesystem.absolute(path)
    meta_cache[abs] = {
        type = "special",
        owner = getCurrentUser(),
        permissions = {},
        worldPermissions = { read = true, write = true, execute = false },
        special = { fifo = true, buffer = {} }
    }
    saveMeta()
end

--- Changes the permissions (mode) of the file at a path.
function filesystem.chmod(path, user, mode)
    expect(1, path, "string")
    expect(2, user, "string", "nil")
    expect(3, mode, "number", "string", "table")
    if util.syscall and util.syscall.chmod then
        return util.syscall.chmod(path, user, mode)
    end
    local abs = filesystem.absolute(path)
    local curUser = getCurrentUser()
    local meta = meta_cache[abs] or {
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
    meta_cache[abs] = meta
    saveMeta()
end

--- Changes the owner of a file or directory.
function filesystem.chown(path, user)
    expect(1, path, "string")
    expect(2, user, "string")
    if util.syscall and util.syscall.chown then
        return util.syscall.chown(path, user)
    end
    if getCurrentUser() ~= "root" then
        error("Operation not permitted (root required)", 2)
    end
    local abs = filesystem.absolute(path)
    local meta = meta_cache[abs] or {
        owner = user,
        permissions = {},
        worldPermissions = { read = true, write = false, execute = true }
    }
    meta.owner = user
    meta_cache[abs] = meta
    saveMeta()
end

--- Changes the root directory of the current process.
function filesystem.chroot(path)
    expect(1, path, "string")
    if util.syscall and util.syscall.chroot then
        return util.syscall.chroot(path)
    end
    if getCurrentUser() ~= "root" then
        error("chroot requires root", 2)
    end
    current_dir = filesystem.absolute(path)
end

--- Mounts a filesystem of the specified type to a directory.
function filesystem.mount(fsType, src, dest, options)
    expect(1, fsType, "string")
    expect(2, src, "string")
    expect(3, dest, "string")
    expect(4, options, "table", "nil")
    if util.syscall and util.syscall.mount then
        return util.syscall.mount(fsType, src, dest, options)
    end
    table.insert(mounts, {
        path = filesystem.absolute(dest),
        type = fsType,
        source = src,
        options = options or {}
    })
end

--- Unmounts a mounted filesystem.
function filesystem.unmount(path)
    expect(1, path, "string")
    if util.syscall and util.syscall.unmount then
        return util.syscall.unmount(path)
    end
    local abs = filesystem.absolute(path)
    for i = #mounts, 1, -1 do
        if mounts[i].path == abs then
            table.remove(mounts, i)
            return true
        end
    end
    return false
end

--- Returns a list of mounts currently available.
function filesystem.mountlist()
    if util.syscall and util.syscall.mountlist then
        return util.syscall.mountlist()
    end
    return mounts
end

--- Copies a file or directory.
function filesystem.copy(from, to, preserve)
    expect(1, from, "string")
    expect(2, to, "string")
    local stat = assert(filesystem.stat(from), from .. ": No such file or directory")
    if stat.type == "directory" then
        local list = filesystem.list(from)
        filesystem.mkdir(to)
        for _, v in ipairs(list) do
            filesystem.copy(filesystem.combine(from, v), filesystem.combine(to, v), preserve)
        end
    else
        local fromfile, err = filesystem.open(from, "rb")
        if not fromfile then error(err, 2) end
        local tofile, err = filesystem.open(to, "wb")
        if not tofile then fromfile.close() error(err, 2) end
        repeat
            local buf = fromfile.read(512)
            if buf then tofile.write(buf) end
        until not buf
        tofile.close()
        fromfile.close()
    end
    if preserve then
        pcall(filesystem.chmod, to, nil, stat.worldPermissions)
        for k, v in pairs(stat.permissions) do
            pcall(filesystem.chmod, to, k, v)
        end
        if stat.owner then pcall(filesystem.chown, to, stat.owner) end
    end
end

--- Moves a file or directory across filesystems.
function filesystem.move(from, to)
    expect(1, from, "string")
    expect(2, to, "string")
    local fromstat = assert(filesystem.stat(from, true), "File not found")
    if filesystem.stat(to) then
        error("File already exists", 2)
    end
    filesystem.copy(from, to, true)
    filesystem.remove(from)
end

--- Searches the filesystem for paths matching a glob-style wildcard.
function filesystem.find(wildcard)
    expect(1, wildcard, "string")
    local function aux_find(options, pathc, i)
        if i > #pathc then return {} end
        local pathc_regex = "^" .. pathc[i]:gsub("[%^%$%(%)%%%.%+%-]", "%%%1"):gsub("%*", ".*"):gsub("%?", "."):gsub("%[!", "[^") .. "$"
        local nextOptions = {}
        for _, opt in ipairs(options) do
            local ok, possible_paths = pcall(filesystem.list, opt)
            if ok then
                for _, p in ipairs(possible_paths) do
                    if p:match(pathc_regex) then
                        nextOptions[#nextOptions + 1] = filesystem.combine(opt, p)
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
end

--- Convenience checks
function filesystem.exists(path)
    expect(1, path, "string")
    return filesystem.stat(path) ~= nil
end

function filesystem.isFile(path)
    expect(1, path, "string")
    local s = filesystem.stat(path)
    return s ~= nil and s.type == "file"
end

function filesystem.isDir(path)
    expect(1, path, "string")
    local s = filesystem.stat(path)
    return s ~= nil and s.type == "directory"
end

function filesystem.isLink(path)
    expect(1, path, "string")
    local s = filesystem.stat(path)
    return s ~= nil and s.type == "link"
end

--- Returns the effective permissions on a file or stat entry for the selected user.
function filesystem.effectivePermissions(file, user)
    expect(1, file, "string", "table")
    user = user or getCurrentUser()
    if type(file) == "string" then
        file = filesystem.stat(file)
        if not file then return nil end
    end
    if user == "root" then
        return { read = true, write = true, execute = true }
    end
    return file.permissions[user] or file.worldPermissions
end

return filesystem
