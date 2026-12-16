_G.currentUser = "root"
shell.run("/lightOS/init.lua")

shell.setDir("/")
local task = _G.task or dofile("/lib/task.lua")
_G.task = task

local ok, err = task.runKernel("/lightOS/kernel.lua")
if not ok then
    error("Kernel task failed: " .. tostring(err))
end