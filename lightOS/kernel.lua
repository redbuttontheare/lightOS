local gelaxy_desktop = dofile("/lib/gelaxy/desktop.lua")
local driverManager = dofile("/lib/drvmgr.lua")
local logger = dofile("/lib/logger.lua")

local LOG_FILE = "/.var/log/system.log"
local ok, err = logger.create_logfile(LOG_FILE)
_G.gelaxy_w = gelaxy_desktop
_G.gelaxy = gelaxy_desktop
_G.drvmgr = driverManager

logger.write_title(LOG_FILE, "lightOS Kernel")

logger.write_info(LOG_FILE, "Initilizating Drivers...")
local driverLoaded, driverOrError = driverManager.loadDriver("computer")
if not driverLoaded then
    logger.write_err(LOG_FILE, "Could not load computer driver: " .. tostring(driverOrError))
    error("Could not load computer driver: " .. tostring(driverOrError))
end

logger.write_ok(LOG_FILE, "Drivers Loaded")

local nodeAttached, nodeOrError = driverManager.attach("computer", "root")
if not nodeAttached then
    logger.write_err(LOG_FILE, "Could not initialize root computer node: " .. tostring(nodeOrError))
    error("Could not initialize root computer node: " .. tostring(nodeOrError))
end

logger.write_info(LOG_FILE, "Loading gelaxy windows meneger...")
gelaxy_desktop.createWindow("Shell", _G.lightos_shell)


gelaxy_desktop.run()