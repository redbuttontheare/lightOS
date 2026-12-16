local task = {}

local schedulerRunning = false
local nextPid = 1
local waiting = 0
local activeOwner
local currentTask
local MAILBOX_LIMIT = 256

local function pack(...)
    return { n = select("#", ...), ... }
end

local function unpackValues(values)
    return table.unpack(values, 1, values.n)
end

local function getTasks()
    _G.taskList = _G.taskList or {}
    return _G.taskList
end

local function currentOwner()
    return activeOwner or coroutine.running() or "main"
end

local function isFinished(taskInfo)
    return taskInfo.status == "stopped" or taskInfo.status == "failed"
end

local function createEnv(path, customEnv)
    local env = setmetatable({}, { __index = _ENV })

    if type(customEnv) == "table" then
        for k, v in pairs(customEnv) do
            env[k] = v
        end
    end

    local baseShell = env.shell or shell
    if baseShell then
        env.shell = setmetatable({
            getRunningProgram = function() return path end
        }, { __index = baseShell })
    end

    return env
end

local function finish(taskInfo, status, message)
    taskInfo.status = status
    taskInfo.error = message
    taskInfo.coroutine = nil

    if waiting > 0 then
        os.queueEvent("task_done", taskInfo.pid)
    end
end

local function resumeTask(taskInfo, event)
    if taskInfo.status == "queued" then
        taskInfo.status = "running"
    end

    if taskInfo.status ~= "running" or not taskInfo.coroutine then
        return
    end

    local previousOwner = activeOwner
    local previousTerm
    if taskInfo.term then
        previousTerm = term.redirect(taskInfo.term)
    end
    activeOwner = taskInfo.contextOwner or taskInfo.owner
    local previousTask = currentTask
    currentTask = taskInfo
    local ok, result
    if event then
        ok, result = coroutine.resume(taskInfo.coroutine, unpackValues(event))
    else
        ok, result = coroutine.resume(taskInfo.coroutine)
    end
    currentTask = previousTask
    local taskTerm = term.current()
    activeOwner = previousOwner
    if previousTerm then term.redirect(previousTerm) end
    if taskTerm then taskInfo.term = taskTerm end

    if taskInfo.status == "stopped" then
        return
    end

    if not ok then
        finish(taskInfo, "failed", tostring(result))
    elseif coroutine.status(taskInfo.coroutine) == "dead" then
        if result == false then
            finish(taskInfo, "failed", "program exited with an error")
        else
            finish(taskInfo, "stopped")
        end
    else
        taskInfo.filter = result
    end
end

local function create(name, path, taskType, customEnv, owner, arguments, runner, pid)
    if pid == nil then
        pid = nextPid
        nextPid = nextPid + 1
    end

    local newTask = {
        pid = pid,
        name = name,
        path = path,
        type = taskType,
        status = "queued",
        filter = nil,
        started = false,
        owner = owner,
        term = term.current(),
        env = createEnv(path, customEnv)
    }

    newTask.coroutine = coroutine.create(function()
        local ok, result
        if runner then
            ok, result = pcall(runner, unpackValues(arguments))
        else
            ok, result = pcall(os.run, newTask.env, path, unpackValues(arguments))
        end
        if not ok then
            error(result)
        end
        return result
    end)

    table.insert(getTasks(), newTask)
    return newTask
end

function task.new(name, path, taskType, ...)
    return create(name, path, taskType, nil, nil, pack(...), nil)
end

function task.registerWindow(name, path, programCoroutine, terminal, windowId)
    if type(programCoroutine) ~= "thread" then
        error("Window process requires a coroutine", 2)
    end

    local windowTask = {
        pid = nextPid,
        name = tostring(name or "Window"),
        path = path,
        type = "window",
        status = "queued",
        filter = nil,
        started = false,
        owner = currentOwner(),
        contextOwner = programCoroutine,
        term = terminal or term.current(),
        coroutine = programCoroutine,
        windowed = true,
        directWindow = true,
        windowId = windowId
    }

    nextPid = nextPid + 1
    table.insert(getTasks(), windowTask)
    return windowTask
end

function task.stepWindow(windowTask, event)
    if type(windowTask) ~= "table" or not windowTask.directWindow then return false end
    if windowTask.status == "paused" then return true end

    local eventName = event and event[1]
    if windowTask.filter and event and event.n > 0
        and windowTask.filter ~= eventName and eventName ~= "terminate" then
        return true
    end

    windowTask.started = true
    resumeTask(windowTask, event)
    return windowTask.status == "running" or windowTask.status == "paused"
end

function task.closeWindowProcess(windowTask)
    if type(windowTask) ~= "table" or not windowTask.directWindow or isFinished(windowTask) then
        return false
    end

    windowTask.status = "stopped"
    windowTask.error = "window closed"
    windowTask.coroutine = nil
    if waiting > 0 then
        os.queueEvent("task_done", windowTask.pid)
    end
    return true
end

local function ownedBy(taskInfo, owner)
    return owner == nil or taskInfo.owner == owner
end

local function matchesMode(taskInfo, mode)
    if taskInfo.windowed then return false end
    if mode == "background" then
        return taskInfo.type == "background"
    elseif mode == "foreground" then
        return taskInfo.type ~= "background"
    end
    return true
end

local function startQueued(owner, mode)
    local tasks = getTasks()
    local index = 1
    while index <= #tasks do
        local taskInfo = tasks[index]
        if taskInfo.status == "queued"
            and ownedBy(taskInfo, owner)
            and matchesMode(taskInfo, mode) then
            taskInfo.started = true
            resumeTask(taskInfo)
        end
        index = index + 1
    end
end

local function hasRunnable(owner, mode)
    for _, taskInfo in ipairs(getTasks()) do
        if (taskInfo.status == "queued" or taskInfo.status == "running")
            and ownedBy(taskInfo, owner)
            and matchesMode(taskInfo, mode) then
            return true
        end
    end
    return false
end

local function dispatch(event, owner, mode)
    local snapshot = {}
    for i, taskInfo in ipairs(getTasks()) do
        snapshot[i] = taskInfo
    end

    local name = event[1]
    for _, taskInfo in ipairs(snapshot) do
        if taskInfo.status == "running"
            and taskInfo.started
            and ownedBy(taskInfo, owner)
            and matchesMode(taskInfo, mode)
            and (taskInfo.filter == nil or taskInfo.filter == name or name == "terminate") then
            resumeTask(taskInfo, event)
        end
    end
end

local function schedule(owner, untilTask, mode)
    while true do
        startQueued(owner, mode)

        if untilTask and isFinished(untilTask) then
            return
        end
        if not hasRunnable(owner, mode) then
            return
        end

        local event = pack(os.pullEventRaw())
        dispatch(event, owner, mode)

        if untilTask and isFinished(untilTask) then
            return
        end
    end
end

function task.run(kernelPath, ...)
    if schedulerRunning then
        return false, "Scheduler is already running"
    end

    local kernelTask
    if kernelPath ~= nil then
        if type(kernelPath) ~= "string" then
            return false, "Kernel path must be a string"
        end

        local existingKernel = task.getTaskByPid(0)
        if existingKernel and not isFinished(existingKernel) then
            return false, "Kernel task is already running"
        elseif existingKernel then
            task.reap(existingKernel)
        end

        kernelTask = create(
            "kernel",
            kernelPath,
            "kernel",
            nil,
            nil,
            pack(...),
            nil,
            0
        )
    end

    schedulerRunning = true
    local ok, err = pcall(schedule, nil, kernelTask)
    schedulerRunning = false

    if not ok then
        error(err, 0)
    end

    if kernelTask then
        local remainingTasks = {}
        for index, child in ipairs(getTasks()) do
            remainingTasks[index] = child
        end
        for index = #remainingTasks, 1, -1 do
            local child = remainingTasks[index]
            if child ~= kernelTask and not isFinished(child) then
                task.terminate(child)
            end
        end
        if kernelTask.status == "failed" then
            return false, kernelTask.error
        end
    end

    return true
end

function task.runKernel(path, ...)
    if type(path) ~= "string" then
        return false, "Kernel path must be a string"
    end
    return task.run(path, ...)
end

function task.wait(child)
    if isFinished(child) then
        return child.status ~= "failed", child.error
    end

    if child.windowed then
        waiting = waiting + 1
        local ok, err = pcall(function()
            while not isFinished(child) do
                os.pullEvent("task_done")
            end
        end)
        waiting = waiting - 1
        if not ok then error(err, 0) end
        return child.status ~= "failed", child.error
    end

    local originalType = child.type
    if originalType == "background" then
        child.type = "fork"
    end

    local ok, err
    if schedulerRunning then
        waiting = waiting + 1
        ok, err = pcall(function()
            while not isFinished(child) do
                os.pullEvent("task_done")
            end
        end)
        waiting = waiting - 1
    else
        ok, err = pcall(schedule, child.owner, child, "foreground")
    end

    child.type = originalType
    if not ok then error(err, 0) end
    return child.status ~= "failed", child.error
end

function task.reap(child)
    if type(child) ~= "table"
        or (child.pid == 0 and not isFinished(child))
        or (child.directWindow and not isFinished(child)) then
        return false
    end

    local tasks = getTasks()
    for index = #tasks, 1, -1 do
        if tasks[index] == child then
            table.remove(tasks, index)
            return true
        end
    end
    return false
end

function task.fork(path, opts, ...)
    opts = opts or {}
    local background = opts.background == true or opts.type == "background"

    local child = create(
        opts.name or path,
        path,
        opts.type or (background and "background" or "fork"),
        opts.env,
        opts.owner or currentOwner(),
        pack(...),
        nil
    )

    if background then
        return child
    end

    local wm = _G.gelaxy_w
    if opts.window ~= false and wm and wm.createWindow and wm.setWindowCloseHandler then
        child.windowed = true
        child.type = "window"
        local program = function(id)
            child.env.currentWindowId = id
            child.env.wm = wm
            child.env.gelaxy = wm
            local event = pack()
            while not isFinished(child) do
                local eventName = event[1]
                if event.n == 0 or child.filter == nil
                    or child.filter == eventName or eventName == "terminate" then
                    resumeTask(child, event)
                end
                if not isFinished(child) then
                    event = pack(os.pullEventRaw())
                end
            end
            if child.status == "failed" then
                printError(tostring(child.error))
            end
            wm.focusOwner(child.owner)
            while true do os.pullEventRaw() end
        end
        local windowId
        if wm.createWindowForTask then
            windowId = wm.createWindowForTask(child.name, program, child)
        else
            windowId = wm.createWindow(child.name, program)
        end
        child.windowId = windowId
        local closeHandlerSet = wm.setWindowCloseHandler(windowId, function()
            if not isFinished(child) then task.terminate(child) end
            task.reap(child)
        end)
        if not closeHandlerSet then
            if not isFinished(child) then task.terminate(child) end
            task.reap(child)
        end
    end

    task.wait(child)
    if not child.windowed then task.reap(child) end
    return child
end

function task.spawn(name, opts, runner, ...)
    if type(runner) ~= "function" then
        error("task.spawn requires a function", 2)
    end

    opts = opts or {}
    return create(
        name,
        opts.path or name,
        opts.type or "fork",
        opts.env,
        opts.owner or currentOwner(),
        pack(...),
        runner
    )
end

function task.stepBackground(event, owner)
    if schedulerRunning then return end

    startQueued(owner, "background")
    if event and event.n and event.n > 0 then
        dispatch(event, owner, "background")
    end
end

function task.terminate(child)
    if type(child) ~= "table" or child.pid == 0 then
        return false
    end

    if isFinished(child) then
        if child.windowed and child.windowId and _G.gelaxy_w
            and _G.gelaxy_w.closeWindow(child.windowId) then
            task.reap(child)
            return true
        end
        return false
    end

    child.status = "stopped"
    child.error = "terminated"
    child.coroutine = nil
    if waiting > 0 then
        os.queueEvent("task_done", child.pid)
    end
    if child.windowed and child.windowId and _G.gelaxy_w then
        _G.gelaxy_w.closeWindow(child.windowId)
    end
    return true
end

function task.pause(child)
    if type(child) == "table" and child.pid ~= 0
        and (child.status == "running" or child.status == "queued") then
        child.status = "paused"
        return true
    end
    return false
end

function task.resume(child)
    if type(child) == "table" and child.pid ~= 0 and child.status == "paused" then
        child.status = child.started and "running" or "queued"
        return true
    end
    return false
end

function task.getTaskList()
    return getTasks()
end

function task.getTaskByName(name)
    local tasks = getTasks()
    for index = #tasks, 1, -1 do
        if tasks[index].name == name then
            return tasks[index]
        end
    end
    return nil
end

function task.getTaskByPid(pid)
    for _, taskInfo in ipairs(getTasks()) do
        if taskInfo.pid == pid then return taskInfo end
    end
    return nil
end

function task.killTask(name)
    local tasks = getTasks()
    for index = #tasks, 1, -1 do
        local taskInfo = tasks[index]
        if taskInfo.name == name then
            if taskInfo.pid == 0 then return false end
            task.terminate(taskInfo)
            task.reap(taskInfo)
            return true
        end
    end
    return false
end

function task.updateTaskStatus(name, status)
    local taskInfo = task.getTaskByName(name)
    if taskInfo and taskInfo.pid ~= 0 then
        taskInfo.status = status
        return true
    end
    return false
end

function task.isTaskRunning(name)
    local taskInfo = task.getTaskByName(name)
    return taskInfo ~= nil and taskInfo.status == "running"
end

function task.isTaskStopped(name)
    local taskInfo = task.getTaskByName(name)
    return taskInfo ~= nil and taskInfo.status == "stopped"
end

function task.isTaskPaused(name)
    local taskInfo = task.getTaskByName(name)
    return taskInfo ~= nil and taskInfo.status == "paused"
end

function task.pauseTask(name)
    local taskInfo = task.getTaskByName(name)
    if taskInfo and taskInfo.pid ~= 0
        and (taskInfo.status == "running" or taskInfo.status == "queued") then
        taskInfo.status = "paused"
        return true
    end
    return false
end

function task.resumeTask(name)
    local taskInfo = task.getTaskByName(name)
    if taskInfo and taskInfo.pid ~= 0 and taskInfo.status == "paused" then
        taskInfo.status = taskInfo.started and "running" or "queued"
        return true
    end
    return false
end

-- IPC: message passing between tasks ---------------------------------------

local function resolveTask(target)
    local kind = type(target)
    if kind == "table" and target.pid ~= nil then
        return target
    elseif kind == "number" then
        return task.getTaskByPid(target)
    elseif kind == "string" then
        return task.getTaskByName(target)
    end
    return nil
end

-- Sends a message to a task. `target` is a task table, a PID or a task name.
-- Never blocks. Returns true, or false + error message.
function task.send(target, ...)
    local receiver = resolveTask(target)
    if not receiver then
        return false, "no such task"
    end
    if isFinished(receiver) then
        return false, "task is not running"
    end

    local mailbox = receiver.mailbox
    if not mailbox then
        mailbox = {}
        receiver.mailbox = mailbox
    end
    if #mailbox >= MAILBOX_LIMIT then
        return false, "mailbox is full"
    end

    mailbox[#mailbox + 1] = {
        from = currentTask and currentTask.pid or nil,
        data = pack(...)
    }
    -- wakes the receiver if it is blocked in task.receive
    os.queueEvent("task_message", receiver.pid)
    return true
end

-- Receives the next message addressed to the current task.
-- timeout: nil = wait forever, 0 = don't wait, N = wait up to N seconds.
-- Returns senderPid, ... (senderPid is nil if the sender was not a task),
-- or nil, "timeout" if nothing arrived in time.
function task.receive(timeout)
    local me = currentTask
    if not me then
        error("task.receive must be called from inside a task", 2)
    end

    local function pop()
        local mailbox = me.mailbox
        if mailbox and #mailbox > 0 then
            return table.remove(mailbox, 1)
        end
    end

    local message = pop()
    if message then
        return message.from, unpackValues(message.data)
    end
    if timeout == 0 then
        return nil, "timeout"
    end

    local timer = timeout and os.startTimer(timeout) or nil
    while true do
        local name, id
        if timer then
            name, id = os.pullEvent()
        else
            name = os.pullEvent("task_message")
        end

        message = pop()
        if message then
            if timer then os.cancelTimer(timer) end
            return message.from, unpackValues(message.data)
        end
        if timer and name == "timer" and id == timer then
            return nil, "timeout"
        end
    end
end

-- Number of messages waiting for the current task.
function task.pending()
    local mailbox = currentTask and currentTask.mailbox
    return mailbox and #mailbox or 0
end

return task