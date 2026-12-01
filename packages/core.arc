LARC-RLE
core:
 bin/ldns-server:
  -- Copyright (C) 2026 redbuttontheare@gmail.com
  -- GNU GPL v3.0 or above
  
  local DNS_PROTOCOL = "ldns"
  local DB_PATH = "/dns_records.db"
  local ADMIN_KEY = "3012"
  
  local function openModem()
 for _, name in ipairs(peripheral.getNames()) do

 if peripheral.getType(name) == "modem" then
 rednet.open(name)
 return true

 end
 end
 return false
  end
  
  local function loadRecords()
 if not fs.exists(DB_PATH) then

 return {
 ["lightos.cc"] = "lpage://10.0.0.1",
 ["docs.lightos.cc"] = "lpage://10.0.0.2"

 }
 end
 local f = fs.open(DB_PATH, "r")
 local data = textutils.unserialise(f.readAll())
 f.close()
 return type(data) == "table" and data or {}
  end
  
  local function saveRecords(records)
 local f = fs.open(DB_PATH, "w")
 f.write(textutils.serialise(records))
 f.close()
  end
  
  if not openModem() then
 printError("ldns-server: No modem attached!")
 return
  end
  
  local records = loadRecords()
  saveRecords(records)
  
  rednet.host(DNS_PROTOCOL, "primary-dns")
  print("[ldns] DNS Server started. Loaded " .. tostring(#records) .. " records.")
  
  while true do
 local senderId, req = rednet.receive(DNS_PROTOCOL)
 if type(req) == "table" and req.action then

 if req.action == "resolve" then
 local domain = tostring(req.domain or ""):lower()
 local target = records[domain]
 if target then
 rednet.send(senderId, { ok = true, domain = domain, target = target }, DNS_PROTOCOL)
 else
 rednet.send(senderId, { ok = false, error = "Domain not found" }, DNS_PROTOCOL)
 end
  

 elseif req.action == "register" then
 if req.key ~= ADMIN_KEY then
 rednet.send(senderId, { ok = false, error = "Invalid admin key" }, DNS_PROTOCOL)
 elseif not req.domain or not req.target then
 rednet.send(senderId, { ok = false, error = "Missing domain or target" }, DNS_PROTOCOL)
 else
 local cleanDomain = tostring(req.domain):lower()
 records[cleanDomain] = tostring(req.target)
 saveRecords(records)
 print("[ldns] Registered: " .. cleanDomain .. " -> " .. records[cleanDomain])
 rednet.send(senderId, { ok = true }, DNS_PROTOCOL)
 end

 end
 end
  end
  
 bin/lserver:
  -- Copyright (C) 2026 redbuttontheare@gmail.com
  --
  -- This program is free software: you can redistribute it and/or modify
  -- it under the terms of the GNU General Public License as published by
  -- the Free Software Foundation, either version 3 of the License, or
  -- (at your option) any later version.
  --
  -- This program is distributed in the hope that it will be useful,
  -- but WITHOUT ANY WARRANTY; without even the implied warranty of
  -- MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See the
  -- GNU General Public License for more details.
  
  -- lserver.lua - lightWeb server with DNS support.
  
  local PROTOCOL = "lweb"
  local DEFAULT_IP = "localpage:2525"
  local DNS_ADMIN_KEY = "3012"
  
  local function openModem()
 local sides = peripheral.getNames()
 for _, name in ipairs(sides) do

 if peripheral.getType(name) == "modem" then
 rednet.open(name)
 return true, name

 end
 end
 return false, "No modem found"
  end
  
  write("Site files directory: ")
  local siteDir = read()
  
  if not fs.exists(siteDir) or not fs.isDir(siteDir) then
 printError("Directory not found: " .. tostring(siteDir))
 return
  end
  
  local indexPath = fs.combine(siteDir, "index.lua")
  if not fs.exists(indexPath) then
 printError("index.lua not found in: " .. siteDir)
 return
  end
  
  write("Site address [" .. DEFAULT_IP .. "]: ")
  local customIp = read()
  if not customIp or customIp == "" then
 customIp = DEFAULT_IP
  end
  
  local ip = "lpage://" .. customIp
  
  write("Register domain on DNS: ")
  local domainName = read()
  
  
  local function resolvePagePath(pageName)
 local fileName = (pageName == nil or pageName == "") and "index" or pageName
 local fullPath = fs.combine(siteDir, fileName .. ".lua")
 local normalizedSiteDir = fs.combine(siteDir, "")
  
 if fullPath ~= normalizedSiteDir and not fullPath:match("^" .. normalizedSiteDir:gsub("([^%w])", "%%%1") .. "/") then

 return nil
 end
 return fullPath
  end
  
  local statePath = fs.combine(siteDir, ".state.lua")
  local state = {}
  
  local function loadState()
 if fs.exists(statePath) then

 local f = fs.open(statePath, "r")

 local content = f.readAll()

 f.close()
  

 local ok, loaded = pcall(textutils.unserialize, content)

 if ok and type(loaded) == "table" then
 state = loaded

 end
 end
  end
  
  local function saveState()
 local f = fs.open(statePath, "w")
 f.write(textutils.serialize(state))
 f.close()
  end
  
  loadState()
  
  local ok, modemSide = openModem()
  if not ok then
 printError("lserver: " .. tostring(modemSide))
 return
  end
  
  rednet.host(PROTOCOL, ip)
  
  local registeredDomain = nil
  if domainName and domainName ~= "" and fs.exists("/lib/ldns.lua") then
 local ldns = dofile("/lib/ldns.lua")
 local dnsOk, dnsErr = ldns.register(domainName, ip, DNS_ADMIN_KEY)
 if dnsOk then

 registeredDomain = domainName:lower()
 else

 printError("DNS Warning: " .. tostring(dnsErr))
 end
  end
  
  term.setTextColor(colors.green)
  print("lserver running")
  term.setTextColor(colors.white)
  print("Address: " .. ip)
  if registeredDomain then
 term.setTextColor(colors.cyan)
 print("Domain:  " .. registeredDomain)
 term.setTextColor(colors.white)
  end
  print("Files:   " .. siteDir)
  print("Modem:   " .. modemSide)
  print("")
  print("Press Ctrl+T to stop the server.")
  
  while true do
 local senderId, request, protocol = rednet.receive(PROTOCOL)
  
 if type(request) == "table" then

 local response = { ok = false }
  

 if request.action == "getPage" then
 local pagePath = resolvePagePath(request.page)
  
 if not pagePath then
 response.ok = false
 response.error = "Access denied: invalid page path"
 elseif not fs.exists(pagePath) then
 response.ok = false
 response.error = "Page not found: " .. tostring(request.page or "index")
 else
 local f = fs.open(pagePath, "r")
 local source = f.readAll()
 f.close()
  
 response.ok = true
 response.source = source
 end
  

 elseif request.action == "getState" then
 response.ok = true
 response.value = state[request.key]
  

 elseif request.action == "setState" then
 state[request.key] = request.value
 saveState()
 response.ok = true
  

 else
 response.ok = false
 response.error = "Unknown action: " .. tostring(request.action)

 end
  

 rednet.send(senderId, response, PROTOCOL)
 end
  end
  
 bin/lweb-gui:
  -- Copyright (C) 2026 redbuttontheare@gmail.com
  --
  -- This program is free software: you can redistribute it and/or modify
  -- it under the terms of the GNU General Public License as published by
  -- the Free Software Foundation, either version 3 of the License, or
  -- (at your option) any later version.
  --
  -- This program is distributed in the hope that it will be useful,
  -- but WITHOUT ANY WARRANTY; without even the implied warranty of
  -- MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See the
  -- GNU General Public License for more details.
  
  -- lweb-gui.lua - Graphical browser for lightWeb with DNS and page.navigate support.
  
  local PROTOCOL = "lweb"
  local REQUEST_TIMEOUT = 5
  local PAGE_START_Y = 3
  
  local Button = dofile("/lib/gelaxy/button.lua")
  local Textbox = dofile("/lib/gelaxy/textbox.lua")
  local Listbox = dofile("/lib/gelaxy/listbox.lua")
  
  local ldns = nil
  if fs.exists("/lib/ldns.lua") then
 ldns = dofile("/lib/ldns.lua")
  end
  
  local function openModem()
 for _, name in ipairs(peripheral.getNames()) do

 if peripheral.getType(name) == "modem" then
 rednet.open(name)
 return true, name

 end
 end
 return false, "No modem found"
  end
  
  local modemOk, modemErr = openModem()
  if not modemOk then
 printError("lweb-gui: " .. tostring(modemErr))
 return
  end
  
  local function getBookmarksPath()
 if _G.currentUser and fs.exists("/home/" .. _G.currentUser) then

 return "/home/" .. _G.currentUser .. "/.bookmarks"
 end
 return "/.lweb_bookmarks"
  end
  
  local function loadBookmarks()
 local path = getBookmarksPath()
 if not fs.exists(path) then

 return { "site.cc", "site.cc/guestbook" }
 end
 local f = fs.open(path, "r")
 if not f then return {} end
 local content = f.readAll()
 f.close()
 local ok, data = pcall(textutils.unserialise, content)
 if ok and type(data) == "table" then

 return data
 end
 return {}
  end
  
  local function saveBookmarks(list)
 local f = fs.open(getBookmarksPath(), "w")
 if f then

 f.write(textutils.serialise(list))

 f.close()
 end
  end
  
  local function loadGelaxyWidget(name)
 local path = "/lib/gelaxy/" .. name .. ".lua"
 if fs.exists(path) then

 return dofile(path)
 end
 return nil
  end
  
  local w, h = term.getSize()
  local mainTerm = term.current()
  local pageWin = window.create(mainTerm, 1, PAGE_START_Y, w, h - PAGE_START_Y + 1, true)
  
  local currentUrl = ""
  local history = {}
  local bookmarks = loadBookmarks()
  local showBookmarks = false
  local statusText = "Ready"
  local statusColor = colors.lightGray
  local browserRunning = true
  
  -- Active page state
  local activePage = nil
  local pendingNavigateUrl = nil
  
  local function setStatus(msg, col)
 statusText = tostring(msg)
 statusColor = col or colors.lightGray
  end
  
  local function sendServerRequest(serverId, reqTable, timeout)
 timeout = timeout or REQUEST_TIMEOUT
 rednet.send(serverId, reqTable, PROTOCOL)
  
 local endTime = os.clock() + timeout
 while os.clock() < endTime do

 local senderId, response = rednet.receive(PROTOCOL, endTime - os.clock())

 if senderId == serverId then
 return response

 end
 end
 return nil, "Timeout waiting for server"
  end
  
  local function drawTopBar(urlBox, backBtn, reloadBtn, goBtn, bmBtn, closeBtn)
 term.redirect(mainTerm)
 term.setCursorBlink(false)
  
 -- Row 1: Navigation bar
 term.setBackgroundColor(colors.gray)
 term.setCursorPos(1, 1)
 term.write(string.rep(" ", w))
  
 backBtn:draw()
 reloadBtn:draw()
 urlBox:draw()
 goBtn:draw()
 bmBtn:draw()
 closeBtn:draw()
  
 -- Row 2: Status & Current Host bar
 term.setBackgroundColor(colors.black)
 term.setCursorPos(1, 2)
 term.write(string.rep(" ", w))
 term.setCursorPos(2, 2)
 term.setTextColor(statusColor)
 term.write(statusText:sub(1, w - 2))
  end
  
  local function showPageMessage(title, msg, isErr)
 term.redirect(pageWin)
 pageWin.setBackgroundColor(colors.black)
 pageWin.clear()
 pageWin.setCursorPos(3, 2)
 pageWin.setTextColor(isErr and colors.red or colors.yellow)
 pageWin.write(title)
 pageWin.setCursorPos(3, 4)
 pageWin.setTextColor(colors.white)
 pageWin.write(tostring(msg))
 term.redirect(mainTerm)
  end
  
  local function stopActivePage()
 if activePage then

 activePage.running = false

 activePage = nil
 end
  end
  
  local function loadUrl(rawInput, addToHistory, urlBox)
 if not rawInput or rawInput == "" then

 setStatus("Enter an address first.", colors.red)

 return
 end
  
 local cleanInput = rawInput:match("^%s*(.-)%s*$")
 if urlBox then

 urlBox:setText(cleanInput)
 end
  
 local rest = cleanInput:gsub("^lpage://", "")
 local hostPart, pagePart = rest:match("^([^/]+)/?(.*)$")
  
 if not hostPart or hostPart == "" then

 setStatus("Invalid address: " .. cleanInput, colors.red)

 showPageMessage("Invalid Address", "Could not parse: " .. cleanInput, true)

 return
 end
  
 local ip = "lpage://" .. hostPart
 if ldns then

 local resolved, src = ldns.resolve(hostPart)

 if resolved then
 ip = resolved:match("^lpage://") and resolved or ("lpage://" .. resolved)
 if src == "dns" or src == "hosts" or src == "cache" then
 setStatus("DNS (" .. src .. "): " .. hostPart .. " -> " .. ip, colors.cyan)
 end

 end
 end
  
 local pageName = (pagePart ~= "") and pagePart or nil
 setStatus("Looking up " .. ip .. "...", colors.yellow)
 showPageMessage("Loading...", "Connecting to " .. cleanInput, false)
  
 local serverId = rednet.lookup(PROTOCOL, ip)
 if not serverId then

 setStatus("Host not found: " .. ip, colors.red)

 showPageMessage("404 Host Not Found", "Could not reach " .. ip, true)

 stopActivePage()

 return
 end
  
 local pageResp, pageErr = sendServerRequest(serverId, { action = "getPage", page = pageName })
 if not pageResp or not pageResp.ok then

 local errText = tostring(pageErr or (pageResp and pageResp.error) or "Unknown error")

 setStatus("Error: " .. errText, colors.red)

 showPageMessage("Failed to Load Page", errText, true)

 stopActivePage()

 return
 end
  
 if addToHistory and currentUrl ~= "" and currentUrl ~= cleanInput then

 table.insert(history, currentUrl)
 end
 currentUrl = cleanInput
 setStatus("Connected: " .. cleanInput, colors.green)
  
 stopActivePage()
  
 -- Build page API object
 local pageApi = {}
  
 function pageApi.getState(key)

 local resp, err = sendServerRequest(serverId, { action = "getState", key = key })

 if not resp or not resp.ok then
 setStatus("getState failed: " .. tostring(err or (resp and resp.error)), colors.red)
 return nil

 end

 return resp.value
 end
  
 function pageApi.setState(key, value)

 local resp, err = sendServerRequest(serverId, { action = "setState", key = key, value = value })

 if not resp or not resp.ok then
 setStatus("setState failed: " .. tostring(err or (resp and resp.error)), colors.red)
 return false

 end

 return true
 end
  
 function pageApi.navigate(targetUrl)

 if type(targetUrl) == "string" and targetUrl ~= "" then
 -- Support relative paths like "/guestbook" or "guestbook"
 if not targetUrl:find("%.") and not targetUrl:find(":") and not targetUrl:match("^lpage://") then
 local rel = targetUrl:gsub("^/", "")
 targetUrl = hostPart .. "/" .. rel
 end
 pendingNavigateUrl = targetUrl

 end
 end
  
 function pageApi.getCurrentUrl()

 return currentUrl
 end
  
 -- Wrapped term for the page so it draws inside pageWin
 local pageEnv = setmetatable({

 page = pageApi,

 button = loadGelaxyWidget("button"),

 checkbox = loadGelaxyWidget("checkbox"),

 textbox = loadGelaxyWidget("textbox"),

 listbox = loadGelaxyWidget("listbox"),

 textlistbox = loadGelaxyWidget("textlistbox"),

 window = loadGelaxyWidget("window"),
 }, { __index = _G })
  
 local chunk, loadErr = load(pageResp.source, "=" .. cleanInput, "t", pageEnv)
 if not chunk then

 setStatus("Page syntax error", colors.red)

 showPageMessage("Syntax Error in Page", tostring(loadErr), true)

 return
 end
  
 pageWin.setBackgroundColor(colors.black)
 pageWin.setTextColor(colors.white)
 pageWin.clear()
 pageWin.setCursorPos(1, 1)
  
 local co = coroutine.create(function()

 term.redirect(pageWin)

 local runOk, runErr = pcall(chunk)

 term.redirect(mainTerm)

 if not runOk then
 setStatus("Page crashed", colors.red)
 showPageMessage("Page Runtime Error", tostring(runErr), true)

 end
 end)
  
 activePage = {

 coroutine = co,

 filter = nil,

 running = true
 }
  
 -- Initial resume of the page coroutine
 local ok, filter = coroutine.resume(co)
 if not ok or coroutine.status(co) == "dead" then

 activePage = nil
 else

 activePage.filter = filter
 end
  end
  
  -- === UI Controls ===
  local urlBoxW = math.max(10, w - 18)
  local urlBox
  
  local backBtn = Button.new(1, 1, 3, "<", colors.lightGray, colors.black, function()
 if #history > 0 then

 local prev = table.remove(history)

 loadUrl(prev, false, urlBox)
 end
  end)
  
  local reloadBtn = Button.new(4, 1, 3, "R", colors.lightGray, colors.black, function()
 if currentUrl ~= "" then

 loadUrl(currentUrl, false, urlBox)
 end
  end)
  
  urlBox = Textbox.new(8, 1, urlBoxW, "site.cc", function(newText)
 -- text updated live
  end)
  
  local goBtn = Button.new(8 + urlBoxW, 1, 4, "Go", colors.green, colors.white, function()
 showBookmarks = false
 loadUrl(urlBox:getText(), true, urlBox)
  end)
  
  local bmBtn = Button.new(12 + urlBoxW, 1, 3, "*", colors.orange, colors.white, function()
 showBookmarks = not showBookmarks
  end)
  
  local closeBtn = Button.new(15 + urlBoxW, 1, 3, "X", colors.red, colors.white, function()
 browserRunning = false
  end)
  
  -- Bookmarks overlay controls
  local selectedBookmarkIdx = 1
  local bmList = Listbox.new(3, 5, math.min(32, w - 6), 8, bookmarks, function(item, idx)
 selectedBookmarkIdx = idx
 showBookmarks = false
 loadUrl(item, true, urlBox)
  end)
  
  local bmAddBtn = Button.new(3, 14, 12, "Add Current", colors.green, colors.white, function()
 local u = urlBox:getText()
 if u and u ~= "" then

 table.insert(bookmarks, u)

 saveBookmarks(bookmarks)

 bmList:setItems(bookmarks)

 setStatus("Bookmarked: " .. u, colors.green)
 end
  end)
  
  local bmDelBtn = Button.new(16, 14, 10, "Remove", colors.red, colors.white, function()
 if #bookmarks > 0 and selectedBookmarkIdx >= 1 and selectedBookmarkIdx <= #bookmarks then

 table.remove(bookmarks, selectedBookmarkIdx)

 saveBookmarks(bookmarks)

 bmList:setItems(bookmarks)

 selectedBookmarkIdx = 1
 end
  end)
  
  local function drawBookmarksOverlay()
 term.redirect(mainTerm)
 local boxW = math.min(36, w - 2)
 local boxH = 13
 term.setBackgroundColor(colors.gray)
 for row = 3, 3 + boxH - 1 do

 term.setCursorPos(2, row)

 term.write(string.rep(" ", boxW))
 end
 term.setBackgroundColor(colors.blue)
 term.setCursorPos(2, 3)
 term.write(string.rep(" ", boxW))
 term.setCursorPos(3, 3)
 term.setTextColor(colors.white)
 term.write("Bookmarks (Click to open)")
  
 bmList:draw()
 bmAddBtn:draw()
 bmDelBtn:draw()
  end
  
  -- Initial welcome screen
  showPageMessage("lightWeb Graphical Browser", "Type an address above (e.g. site.cc) and press Go or Enter.", false)
  
  local cliArgs = { ... }
  if cliArgs[1] and cliArgs[1] ~= "" then
 loadUrl(cliArgs[1], true, urlBox)
  end
  
  -- === Main Browser Event Loop ===
  while browserRunning do
 if pendingNavigateUrl then

 local nextUrl = pendingNavigateUrl

 pendingNavigateUrl = nil

 showBookmarks = false

 loadUrl(nextUrl, true, urlBox)
 end
  
 drawTopBar(urlBox, backBtn, reloadBtn, goBtn, bmBtn, closeBtn)
 if showBookmarks then

 drawBookmarksOverlay()
 else

 pageWin.redraw()
 end
  
 local evData = { os.pullEvent() }
 local event = evData[1]
  
 if event == "mouse_click" then

 local btn, cx, cy = evData[2], evData[3], evData[4]
  

 if cy <= 2 then
 -- Click in browser top toolbar
 backBtn:handleClick(cx, cy)
 reloadBtn:handleClick(cx, cy)
 urlBox:handleClick(cx, cy)
 goBtn:handleClick(cx, cy)
 bmBtn:handleClick(cx, cy)
 closeBtn:handleClick(cx, cy)

 elseif showBookmarks then
 bmList:handleClick(cx, cy)
 bmAddBtn:handleClick(cx, cy)
 bmDelBtn:handleClick(cx, cy)

 elseif activePage and activePage.running then
 urlBox.focused = false
 -- Translate Y coordinate relative to pageWin (starts at PAGE_START_Y)
 local pageY = cy - PAGE_START_Y + 1
 if pageY >= 1 and (activePage.filter == nil or activePage.filter == "mouse_click") then
 term.redirect(pageWin)
 local ok, filter = coroutine.resume(activePage.coroutine, "mouse_click", btn, cx, pageY)
 term.redirect(mainTerm)
 if not ok or coroutine.status(activePage.coroutine) == "dead" then
 activePage = nil
 else
 activePage.filter = filter
 end
 end

 end
  
 elseif event == "mouse_scroll" then

 local dir, cx, cy = evData[2], evData[3], evData[4]

 if showBookmarks then
 bmList:handleScroll(dir, cx, cy)

 elseif activePage and activePage.running and cy >= PAGE_START_Y then
 local pageY = cy - PAGE_START_Y + 1
 if activePage.filter == nil or activePage.filter == "mouse_scroll" then
 term.redirect(pageWin)
 local ok, filter = coroutine.resume(activePage.coroutine, "mouse_scroll", dir, cx, pageY)
 term.redirect(mainTerm)
 if not ok or coroutine.status(activePage.coroutine) == "dead" then
 activePage = nil
 else
 activePage.filter = filter
 end
 end

 end
  
 elseif event == "char" then

 if urlBox.focused then
 urlBox:handleChar(evData[2])

 elseif activePage and activePage.running then
 if activePage.filter == nil or activePage.filter == "char" then
 term.redirect(pageWin)
 local ok, filter = coroutine.resume(activePage.coroutine, "char", evData[2])
 term.redirect(mainTerm)
 if not ok or coroutine.status(activePage.coroutine) == "dead" then
 activePage = nil
 else
 activePage.filter = filter
 end
 end

 end
  
 elseif event == "key" then

 local key = evData[2]

 if urlBox.focused then
 if key == keys.enter then
 urlBox.focused = false
 showBookmarks = false
 loadUrl(urlBox:getText(), true, urlBox)
 else
 urlBox:handleKey(key)
 end

 elseif activePage and activePage.running then
 if activePage.filter == nil or activePage.filter == "key" then
 term.redirect(pageWin)
 local ok, filter = coroutine.resume(activePage.coroutine, "key", key, evData[3])
 term.redirect(mainTerm)
 if not ok or coroutine.status(activePage.coroutine) == "dead" then
 activePage = nil
 else
 activePage.filter = filter
 end
 end

 end
  
 else

 -- Forward timers, rednet_message, etc. to active page

 if activePage and activePage.running then
 if activePage.filter == nil or activePage.filter == event then
 term.redirect(pageWin)
 local ok, filter = coroutine.resume(activePage.coroutine, table.unpack(evData))
 term.redirect(mainTerm)
 if not ok or coroutine.status(activePage.coroutine) == "dead" then
 activePage = nil
 else
 activePage.filter = filter
 end
 end

 end
 end
  end
  
  term.redirect(mainTerm)
  term.setCursorBlink(false)
  term.setBackgroundColor(colors.black)
  term.setTextColor(colors.white)
  term.clear()
  term.setCursorPos(1, 1)
  
  if _G.gelaxy and _G.gelaxy.closeTab then
 pcall(_G.gelaxy.closeTab, "lweb-gui")
  end
  
 lib/anet.lua:
  -- Copyright (C) 2026 redbuttontheare@gmail.com
  --
  -- This program is free software: you can redistribute it and/or modify
  -- it under the terms of the GNU General Public License as published by
  -- the Free Software Foundation, either version 3 of the License, or
  -- (at your option) any later version.
  --
  -- This program is distributed in the hope that it will be useful,
  -- but WITHOUT ANY WARRANTY; without even the implied warranty of
  -- MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See the
  -- GNU General Public License for more details.
  
  -- anet: покращена обгортка над стандартним http API CC:Tweaked
  -- дає зручніший інтерфейс поверх http.get/http.post:
  --   - автоматичний anti-cache (unique nocache-параметр + заголовки)
  --   - перевірка HTTP response code замість сліпого читання тіла
  --   - зручне збереження файлу на диск (download)
  --   - опційний retry при невдалому запиті
  --   - базовий JSON encode/decode через textutils (вбудований в CC:Tweaked)
  
  local anet = {}
  
  local DEFAULT_RETRIES = 1
  
  local function noCacheHeaders(uniqueId)
 return {

 ["Cache-Control"] = "no-cache, no-store, must-revalidate",

 ["Pragma"] = "no-cache",

 ["Expires"] = "0",

 ["User-Agent"] = "ComputerCraft-lightOS-" .. uniqueId
 }
  end
  
  local function addNoCache(url, uniqueId)
 local sep = url:find("?") and "&" or "?"
 return url .. sep .. "nocache=" .. uniqueId
  end
  
  -- anet.get(url, options)
  -- options (усі опційні):
  --   noCache = true/false (default true)
  --   headers = {}	 (додаткові заголовки, зливаються з anti-cache)
  --   retries = число спроб при невдачі (default 1, тобто без повторів)
  --
  -- повертає: body (рядок), code (число) при успіху
  -- nil, errMessage при невдачі
  function anet.get(url, options)
 options = options or {}
 local retries = options.retries or DEFAULT_RETRIES
 local useNoCache = options.noCache
 if useNoCache == nil then useNoCache = true end
  
 local lastErr = "unknown error"
  
 for attempt = 1, retries do

 local uniqueId = tostring(os.epoch("utc")) .. "_" .. attempt

 local requestUrl = useNoCache and addNoCache(url, uniqueId) or url
  

 local headers = {}

 for k, v in pairs(options.headers or {}) do headers[k] = v end

 if useNoCache then
 local nc = noCacheHeaders(uniqueId)
 for k, v in pairs(nc) do
 if headers[k] == nil then headers[k] = v end
 end

 end
  

 local response, err = http.get({ url = requestUrl, headers = headers })
  

 if response then
 local code = response.getResponseCode and response.getResponseCode() or 200
 local body = response.readAll()
 response.close()
  
 if code == 200 then
 return body, code
 else
 lastErr = "HTTP " .. tostring(code)
 end

 else
 lastErr = err or "http.get failed"

 end
 end
  
 return nil, lastErr
  end
  
  -- anet.post(url, body, options)
  -- options: headers (опційно)
  -- повертає: body, code   або   nil, errMessage
  function anet.post(url, body, options)
 options = options or {}
 local headers = options.headers or {}
  
 local response, err = http.post({ url = url, body = body, headers = headers })
  
 if not response then

 return nil, err or "http.post failed"
 end
  
 local code = response.getResponseCode and response.getResponseCode() or 200
 local respBody = response.readAll()
 response.close()
  
 if code ~= 200 and code ~= 201 then

 return nil, "HTTP " .. tostring(code)
 end
  
 return respBody, code
  end
  
  -- anet.download(url, savePath, options)
  -- качає url і одразу зберігає у файл на диску
  -- повертає true при успіху, або false, errMessage при невдачі
  function anet.download(url, savePath, options)
 local body, errOrCode = anet.get(url, options)
  
 if not body then

 return false, errOrCode
 end
  
 local f = fs.open(savePath, "w")
 if not f then

 return false, "Could not open file for writing: " .. savePath
 end
  
 f.write(body)
 f.close()
  
 return true
  end
  
  -- anet.getJSON(url, options)
  -- качає і одразу парсить JSON через textutils
  -- повертає: table, code   або   nil, errMessage
  function anet.getJSON(url, options)
 local body, errOrCode = anet.get(url, options)
  
 if not body then

 return nil, errOrCode
 end
  
 local ok, decoded = pcall(textutils.unserializeJSON, body)
 if not ok or decoded == nil then

 return nil, "Failed to parse JSON response"
 end
  
 return decoded, errOrCode
  end
  
  -- anet.postJSON(url, tbl, options)
  -- серіалізує таблицю в JSON, відправляє POST, парсить відповідь назад як JSON
  function anet.postJSON(url, tbl, options)
 options = options or {}
 local headers = {}
 for k, v in pairs(options.headers or {}) do headers[k] = v end
 headers["Content-Type"] = headers["Content-Type"] or "application/json"
  
 local body = textutils.serializeJSON(tbl)
 local respBody, errOrCode = anet.post(url, body, { headers = headers })
  
 if not respBody then

 return nil, errOrCode
 end
  
 local ok, decoded = pcall(textutils.unserializeJSON, respBody)
 if not ok or decoded == nil then

 return nil, "Failed to parse JSON response"
 end
  
 return decoded, errOrCode
  end
  
  return anet
  
 package.cfg:
  name=core
  ver=1.0
  author=lightOS Team