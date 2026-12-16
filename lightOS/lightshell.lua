-- Copyright (C) 2026 redbuttontheare@gmail.com
-- GNU GPL v3.0
local lapi = dofile("/lib/lapi.lua")
local task = _G.task or dofile("/lib/task.lua")

local bExit = false
local sDir = shell and shell.dir() or ""
local sPath = ".:/lightOS:/bin:/apps:/lib"
local tAliases = { list = "ls", dir = "ls", cls = "clear" }
local tProgramStack = {}
local tHistory = {}
local tVariables = {}
local lastStatus = 0
local originalRead = read
local originalPrint = print
local originalWrite = write
local originalPrintError = printError
local originalTerm = term

_G.task = task

local shellApi = {}

function shellApi.dir()
    return sDir
end

function shellApi.setDir(dir)
    sDir = dir
end

function shellApi.path()
    return sPath
end

function shellApi.setPath(path)
    sPath = path
end

function shellApi.aliases()
    local copy = {}
    for k, v in pairs(tAliases) do copy[k] = v end
    return copy
end

function shellApi.setAlias(word, program)
    tAliases[word] = program
end

function shellApi.getRunningProgram()
    if #tProgramStack > 0 then
        return tProgramStack[#tProgramStack]
    end
    return nil
end

function shellApi.resolve(path)
    if path:sub(1, 1) == "/" then
        return fs.combine("", path)
    end
    return fs.combine(sDir, path)
end

function shellApi.resolveProgram(command)
    if tAliases[command] then
        command = tAliases[command]
    end

    if command:sub(1, 1) == "/" then
        local path = fs.combine("", command)
        if fs.exists(path) and not fs.isDir(path) then return path end
        if fs.exists(path .. ".lua") and not fs.isDir(path .. ".lua") then return path .. ".lua" end
        return nil
    end

    for dir in sPath:gmatch("[^:]+") do
        local path = fs.combine(shellApi.resolve(dir), command)
        if fs.exists(path) and not fs.isDir(path) then return path end
        if fs.exists(path .. ".lua") and not fs.isDir(path .. ".lua") then return path .. ".lua" end
    end
    return nil
end

local function variableValue(name)
    if name == "?" then return tostring(lastStatus) end
    if name == "PWD" then return sDir == "" and "/" or sDir end
    if name == "PATH" then return sPath end
    if name == "HOME" then
        return tVariables.HOME or ("/home/" .. (_G.currentUser or "root"))
    end
    if name == "USER" then return tVariables.USER or (_G.currentUser or "root") end
    return tVariables[name] or ""
end

local function variableReference(input, index)
    if input:sub(index + 1, index + 1) == "?" then
        return "?", index + 2
    end
    if input:sub(index + 1, index + 1) == "{" then
        local closing = input:find("}", index + 2, true)
        if not closing then return nil, nil, "Unclosed variable expansion" end
        return input:sub(index + 2, closing - 1), closing + 1
    end
    local name = input:sub(index + 1):match("^([%a_][%w_]*)")
    if name then return name, index + #name + 1 end
    return nil, index + 1
end

local function expandWord(segments)
    local parts = {}
    for _, segment in ipairs(segments) do
        if segment.variable then
            parts[#parts + 1] = variableValue(segment.variable)
        else
            parts[#parts + 1] = segment.value
        end
    end
    return table.concat(parts)
end

local function lex(input)
    local tokens = {}
    local index = 1

    while index <= #input do
        local char = input:sub(index, index)
        if char:match("%s") then
            index = index + 1
        elseif char == ";" or char == "|" or char == "&" or char == "<" or char == ">" then
            local nextChar = input:sub(index + 1, index + 1)
            local operator = char
            if (char == "&" and nextChar == "&")
                or (char == "|" and nextChar == "|")
                or (char == ">" and nextChar == ">") then
                operator = char .. nextChar
                index = index + 1
            end
            tokens[#tokens + 1] = { operator = operator }
            index = index + 1
        else
            local parts = {}
            local started = false
            local quote

            local function addLiteral(value)
                local previous = parts[#parts]
                if previous and not previous.variable then
                    previous.value = previous.value .. value
                else
                    parts[#parts + 1] = { value = value }
                end
            end

            while index <= #input do
                char = input:sub(index, index)

                if quote == "'" then
                    if char == "'" then
                        quote = nil
                    else
                        addLiteral(char)
                    end
                    index = index + 1
                elseif char == "\\" and quote ~= "'" then
                    if index == #input then return nil, "Trailing escape" end
                    addLiteral(input:sub(index + 1, index + 1))
                    started = true
                    index = index + 2
                elseif quote == '"' then
                    if char == '"' then
                        quote = nil
                        index = index + 1
                    elseif char == "$" then
                        local name, nextIndex, err = variableReference(input, index)
                        if err then return nil, err end
                        if name then
                            parts[#parts + 1] = { variable = name }
                            started = true
                            index = nextIndex
                        else
                            addLiteral(char)
                            index = nextIndex
                        end
                    else
                        addLiteral(char)
                        index = index + 1
                    end
                elseif char == "'" or char == '"' then
                    quote = char
                    started = true
                    index = index + 1
                elseif char:match("%s") or char == ";" or char == "|" or char == "&"
                    or char == "<" or char == ">" then
                    break
                elseif char == "$" then
                    local name, nextIndex, err = variableReference(input, index)
                    if err then return nil, err end
                    if name then
                        parts[#parts + 1] = { variable = name }
                        started = true
                        index = nextIndex
                    else
                        addLiteral(char)
                        started = true
                        index = nextIndex
                    end
                else
                    addLiteral(char)
                    started = true
                    index = index + 1
                end
            end

            if quote then return nil, "Unclosed quote" end
            if started then tokens[#tokens + 1] = { segments = parts } end
        end
    end

    return tokens
end

local function parseCommand(tokens, index)
    local stage = { args = {} }

    while index <= #tokens do
        local token = tokens[index]
        if token.operator then
            local operator = token.operator
            if operator == "|" or operator == ";" or operator == "&&"
                or operator == "||" or operator == "&" then
                break
            end
            if operator ~= "<" and operator ~= ">" and operator ~= ">>" then
                return nil, index, "Unexpected operator: " .. operator
            end

            local target = tokens[index + 1]
            if not target or target.operator then
                return nil, index, "Missing path after " .. operator
            end
            if operator == "<" then
                stage.input = target.segments
            else
                stage.output = { path = target.segments, append = operator == ">>" }
            end
            index = index + 2
        else
            stage.args[#stage.args + 1] = token.segments
            index = index + 1
        end
    end

    if #stage.args == 0 then return nil, index, "Missing command" end
    return stage, index
end

local function parseLine(input)
    local tokens, err = lex(input)
    if not tokens then return nil, err end

    local entries = {}
    local index = 1
    local condition

    while index <= #tokens do
        local pipeline = { stages = {}, background = false }
        local stage
        stage, index, err = parseCommand(tokens, index)
        if not stage then return nil, err end
        pipeline.stages[#pipeline.stages + 1] = stage

        while tokens[index] and tokens[index].operator == "|" do
            index = index + 1
            stage, index, err = parseCommand(tokens, index)
            if not stage then return nil, err end
            pipeline.stages[#pipeline.stages + 1] = stage
        end

        entries[#entries + 1] = { pipeline = pipeline, condition = condition }
        condition = nil

        local separator = tokens[index]
        if not separator then break end
        if not separator.operator then return nil, "Unexpected token" end

        if separator.operator == "&" then
            pipeline.background = true
        elseif separator.operator ~= ";" and separator.operator ~= "&&" and separator.operator ~= "||" then
            return nil, "Unexpected operator: " .. separator.operator
        end

        if separator.operator == "&&" then
            condition = "and"
        elseif separator.operator == "||" then
            condition = "or"
        end

        index = index + 1
        if index > #tokens then
            if condition then return nil, "Expected command after " .. separator.operator end
            break
        end
    end

    return entries
end

local function currentOwner()
    return coroutine.running() or "main"
end

local function ownJobs()
    local result = {}
    for _, job in ipairs(task.getTaskList()) do
        if job.owner == currentOwner() and job.type == "background" then
            result[#result + 1] = job
        end
    end
    return result
end

local function findJob(spec)
    local jobs = ownJobs()
    if spec then
        local pid = tonumber(spec:gsub("^%%", ""))
        for _, job in ipairs(jobs) do
            if job.pid == pid then return job end
        end
        return nil
    end

    for index = #jobs, 1, -1 do
        local job = jobs[index]
        if job.status ~= "stopped" and job.status ~= "failed" then
            return job
        end
    end
    return jobs[#jobs]
end

local function makeWriter(capture)
    local output = {}
    local function writeOutput(text)
        text = tostring(text)
        if capture then
            output[#output + 1] = text
        else
            originalWrite(text)
        end
    end
    local function printOutput(...)
        local values = {}
        for index = 1, select("#", ...) do
            values[index] = tostring(select(index, ...))
        end
        writeOutput(table.concat(values, "\t") .. "\n")
    end
    return writeOutput, printOutput, function() return table.concat(output) end
end

local function runBuiltin(args, writeOutput, printOutput, inChild)
    local command = args[1]

    if command == "true" then return true, 0 end
    if command == "false" then return true, 1 end
    if command == "exit" then
        if not inChild then bExit = true end
        return true, tonumber(args[2]) or 0
    end
    if command == "pwd" then
        printOutput(sDir == "" and "/" or sDir)
        return true, 0
    end
    if command == "cd" then
        if inChild then return true, 0 end
        local target = args[2] or variableValue("HOME")
        local path = shellApi.resolve(target)
        if not fs.exists(path) or not fs.isDir(path) then
            originalPrintError("cd: not a directory: " .. path)
            return true, 1
        end
        shellApi.setDir(path)
        return true, 0
    end
    if command == "export" then
        if inChild then return true, 0 end
        if #args == 1 then
            local names = {}
            for name in pairs(tVariables) do names[#names + 1] = name end
            table.sort(names)
            for _, name in ipairs(names) do
                printOutput(name .. "=" .. tostring(tVariables[name]))
            end
            return true, 0
        end
        for index = 2, #args do
            local name, value = args[index]:match("^([%a_][%w_]*)=(.*)$")
            if name then
                tVariables[name] = value
                if name == "PATH" then sPath = value end
            elseif args[index]:match("^[%a_][%w_]*$") then
                tVariables[args[index]] = tVariables[args[index]] or ""
            else
                originalPrintError("export: invalid name: " .. args[index])
                return true, 1
            end
        end
        return true, 0
    end
    if command == "unset" then
        if inChild then return true, 0 end
        for index = 2, #args do
            tVariables[args[index]] = nil
            if args[index] == "PATH" then sPath = "" end
        end
        return true, 0
    end
    if command == "jobs" then
        local jobs = ownJobs()
        for _, job in ipairs(jobs) do
            local state
            if job.status == "queued" then
                state = "Queued"
            elseif job.status == "running" then
                state = "Running"
            elseif job.status == "paused" then
                state = "Stopped"
            elseif job.status == "failed" then
                state = "Failed"
            else
                state = job.error == "terminated" and "Terminated" or "Done"
            end
            printOutput("[" .. job.pid .. "] " .. state .. "\t" .. job.name)
        end
        for _, job in ipairs(jobs) do
            if job.status == "stopped" or job.status == "failed" then
                task.reap(job)
            end
        end
        return true, 0
    end
    if command == "fg" or command == "bg" or command == "kill" or command == "stop" then
        if inChild then
            originalPrintError(command .. ": unavailable in a pipeline or background task")
            return true, 1
        end
        local job
        if command == "bg" and not args[2] then
            local jobs = ownJobs()
            for index = #jobs, 1, -1 do
                if jobs[index].status == "paused" then
                    job = jobs[index]
                    break
                end
            end
        else
            job = findJob(args[2])
        end
        if not job then
            originalPrintError(command .. ": no such job")
            return true, 1
        end
        if command == "bg" then
            if not task.resume(job) then
                originalPrintError("bg: job is not stopped")
                return true, 1
            end
            printOutput("[" .. job.pid .. "] " .. job.name .. " &")
            return true, 0
        elseif command == "kill" then
            if not task.terminate(job) then
                originalPrintError("kill: job is not running")
                return true, 1
            end
            return true, 0
        elseif command == "stop" then
            if not task.pause(job) then
                originalPrintError("stop: job is not running")
                return true, 1
            end
            return true, 0
        end

        if job.status == "paused" then task.resume(job) end
        if job.status == "stopped" or job.status == "failed" then
            originalPrintError("fg: job has already finished")
            return true, 1
        end
        local ok = task.wait(job)
        return true, ok and 0 or 1
    end

    local name, value = command:match("^([%a_][%w_]*)=(.*)$")
    if name then
        if not inChild then
            tVariables[name] = value
            if name == "PATH" then sPath = value end
        end
        return true, 0
    end
    return false
end

local function readInput(path)
    local file = fs.open(path, "r")
    if not file then
        return nil, "Could not open input: " .. path
    end
    local content = file.readAll()
    file.close()
    return content
end

local function makeCommandEnv(inputText, capture, variables)
    local writeOutput, printOutput, getOutput = makeWriter(capture)
    local env = setmetatable({ shell = shellApi }, { __index = _ENV })

    variables = variables or tVariables
    for name, value in pairs(variables) do env[name] = value end
    env.PWD = variables.PWD or (sDir == "" and "/" or sDir)
    env.PATH = variables.PATH or sPath
    env.HOME = variables.HOME or variableValue("HOME")
    env.USER = variables.USER or variableValue("USER")
    env["?"] = tostring(lastStatus)
    env.write = writeOutput
    env.print = printOutput
    env.read = function(...)
        if inputText == nil then return originalRead(...) end
        if inputText == "" then return nil end
        local newline = inputText:find("\n", 1, true)
        if newline then
            local line = inputText:sub(1, newline - 1)
            inputText = inputText:sub(newline + 1)
            return line
        end
        local line = inputText
        inputText = ""
        return line
    end
    env.term = setmetatable({
        write = writeOutput,
        newLine = function() writeOutput("\n") end
    }, { __index = originalTerm })

    return env, getOutput
end

local function runStage(stage, inputText, capture, inChild, inSubshell, variables)
    local args = stage.args
    local writeOutput, printOutput, getBuiltinOutput = makeWriter(capture)
    local handled, status = runBuiltin(args, writeOutput, printOutput, inChild or inSubshell)
    if handled then return status, getBuiltinOutput() end

    local path = shellApi.resolveProgram(args[1])
    if not path then
        originalPrintError("No such program: " .. args[1])
        return 127, ""
    end

    local file = fs.open(path, "r")
    if not file then
        originalPrintError("Could not open program: " .. path)
        return 126, ""
    end
    local firstLine = file.readLine()
    file.close()

    local taskPath = path
    local taskArgs = {}
    for index = 2, #args do taskArgs[#taskArgs + 1] = args[index] end
    if firstLine and firstLine:sub(1, 2) == "#!" then
        local interpreter = firstLine:sub(3):match("^%s*(.-)%s*$")
        taskPath = shellApi.resolveProgram(interpreter)
        if not taskPath then
            originalPrintError("Interpreter not found: " .. interpreter)
            return 127, ""
        end
        table.insert(taskArgs, 1, path)
    end

    local env, getOutput = makeCommandEnv(inputText, capture, variables)
    if inChild then
        local ok, result = pcall(os.run, env, taskPath, table.unpack(taskArgs))
        if not ok then
            originalPrintError(tostring(result))
            return 1, getOutput()
        end
        return result == false and 1 or 0, getOutput()
    end

    local commandTask = task.fork(
        taskPath,
        { name = path, env = env, window = false },
        table.unpack(taskArgs)
    )
    if commandTask.status == "failed" then
        originalPrintError(tostring(commandTask.error))
        return 1, getOutput()
    end
    return 0, getOutput()
end

local function runPipeline(pipeline, inChild, variables)
    local pipeInput
    local pipelineStatus = 0
    local evaluatedStages = {}

    for index, stage in ipairs(pipeline.stages) do
        local evaluatedStage = { args = {} }
        for argIndex, word in ipairs(stage.args) do
            evaluatedStage.args[argIndex] = type(word) == "table" and expandWord(word) or tostring(word)
        end
        if stage.input then
            evaluatedStage.input = expandWord(stage.input)
        end
        if stage.output then
            evaluatedStage.output = {
                path = expandWord(stage.output.path),
                append = stage.output.append
            }
        end
        evaluatedStages[index] = evaluatedStage
    end

    for index, evaluatedStage in ipairs(evaluatedStages) do
        local inputText = pipeInput
        if evaluatedStage.input then
            local path = shellApi.resolve(evaluatedStage.input)
            local content, err = readInput(path)
            if not content then
                originalPrintError(err)
                if not inChild then lastStatus = 1 end
                return 1
            end
            inputText = content
        end

        local outputFile
        if evaluatedStage.output then
            local path = shellApi.resolve(evaluatedStage.output.path)
            outputFile = fs.open(path, evaluatedStage.output.append and "a" or "w")
            if not outputFile then
                originalPrintError("Could not open output: " .. path)
                if not inChild then lastStatus = 1 end
                return 1
            end
        end

        local capture = outputFile ~= nil or index < #pipeline.stages
        local status, output = runStage(
            evaluatedStage,
            inputText,
            capture,
            inChild,
            #evaluatedStages > 1,
            variables
        )
        if outputFile then
            outputFile.write(output)
            outputFile.close()
            pipeInput = ""
        else
            pipeInput = output
        end
        pipelineStatus = status
        if not inChild then lastStatus = status end
    end

    return pipelineStatus
end

local function startBackground(pipeline)
    for _, oldJob in ipairs(ownJobs()) do
        if oldJob.status == "stopped" or oldJob.status == "failed" then
            task.reap(oldJob)
        end
    end

    local jobPipeline = { stages = {}, background = true }
    for index, stage in ipairs(pipeline.stages) do
        local copy = { args = {} }
        for argIndex, word in ipairs(stage.args) do
            copy.args[argIndex] = type(word) == "table" and expandWord(word) or tostring(word)
        end
        if stage.input then copy.input = expandWord(stage.input) end
        if stage.output then
            copy.output = {
                path = expandWord(stage.output.path),
                append = stage.output.append
            }
        end
        jobPipeline.stages[index] = copy
    end

    local command = jobPipeline.stages[1].args[1]
    local jobVariables = {}
    for name, value in pairs(tVariables) do jobVariables[name] = value end
    jobVariables.PWD = sDir == "" and "/" or sDir
    jobVariables.PATH = sPath
    jobVariables.HOME = variableValue("HOME")
    jobVariables.USER = variableValue("USER")

    local job = task.spawn(command, {
        type = "background",
        path = command,
        owner = currentOwner()
    }, function()
        return runPipeline(jobPipeline, true, jobVariables) == 0
    end)
    originalPrint("[" .. job.pid .. "] " .. command .. " &")
    return 0
end

local function literalWords(words)
    local result = {}
    for index, word in ipairs(words) do
        result[index] = { { value = tostring(word) } }
    end
    return result
end

function shellApi.exit()
    bExit = true
end

function shellApi.run(...)
    local words = { ... }
    if #words == 0 then return false end
    local pipeline = { stages = { { args = literalWords(words) } }, background = false }
    lastStatus = runPipeline(pipeline, false)
    return lastStatus == 0
end

function shellApi.runBackground(...)
    local words = { ... }
    if #words == 0 then return false end
    return startBackground({ stages = { { args = literalWords(words) } }, background = true }) == 0
end


_G.shell = shellApi

local usrn = _G.currentUser or "root"
local lightshl_path = "/home/" .. usrn .. "/.lightshl"
local run_lightshl = loadfile(lightshl_path)

pcall(run_lightshl)

local function printPrompt()
    local burmalda = lapi.loadConfig("/lightOS/config.cfg")
    local pcname = burmalda.pcname or "unknown"
    local usr = _G.currentUser or "root"
    local dir = shellApi.dir()
    if dir == "" then dir = "/" end

    term.setTextColor(colors.orange)
    print(pcname .. "==" .. dir .. ":")


    term.setTextColor(colors.yellow)
    write(usr)
    term.setTextColor(colors.blue)
    write("$ ")

    term.setTextColor(colors.white)
end

while not bExit do
    printPrompt()
    local input = read(nil, tHistory)

    if input and input:match("%S") then
        if tHistory[#tHistory] ~= input then
            tHistory[#tHistory + 1] = input
            if #tHistory > 50 then table.remove(tHistory, 1) end
        end

        local entries, err = parseLine(input)
        if not entries then
            originalPrintError(err)
            lastStatus = 2
        else
            for _, entry in ipairs(entries) do
                local shouldRun = not entry.condition
                    or (entry.condition == "and" and lastStatus == 0)
                    or (entry.condition == "or" and lastStatus ~= 0)
                if shouldRun then
                    if entry.pipeline.background then
                        lastStatus = startBackground(entry.pipeline)
                    else
                        lastStatus = runPipeline(entry.pipeline, false)
                    end
                end
                if bExit then break end
            end
        end
    end
end

for _, job in ipairs(ownJobs()) do
    task.terminate(job)
    task.reap(job)
end
