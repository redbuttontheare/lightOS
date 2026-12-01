-- Copyright (C) 2026 redbuttontheare@gmail.com
-- GNU GPL v3.0 or above

local ldns = {}

local DNS_PROTOCOL = "ldns"
local DNS_TIMEOUT = 2
local HOSTS_PATH = "/lightOS/hosts.cfg"

_G.ldnsCache = _G.ldnsCache or {}

local function loadHosts()
    local hosts = {}
    if not fs.exists(HOSTS_PATH) then
        return hosts
    end
    local f = fs.open(HOSTS_PATH, "r")
    if not f then
        return hosts
    end
    while true do
        local line = f.readLine()
        if not line then break end
        line = line:match("^%s*(.-)%s*$")
        if line ~= "" and not line:match("^#") then
            local domain, target = line:match("^([^=]+)=(.+)$")
            if domain and target then
                hosts[domain:lower()] = target
            end
        end
    end
    f.close()
    return hosts
end

function ldns.clearCache()
    _G.ldnsCache = {}
end

function ldns.resolve(domain)
    if not domain or domain == "" then
        return nil, "Empty domain"
    end

    local cleanDomain = domain:gsub("^lpage://", ""):lower()


    local localHosts = loadHosts()
    if localHosts[cleanDomain] then
        return localHosts[cleanDomain], "hosts"
    end


    if _G.ldnsCache[cleanDomain] then
        return _G.ldnsCache[cleanDomain], "cache"
    end

    local dnsServers = { rednet.lookup(DNS_PROTOCOL) }
    if #dnsServers > 0 then
        local dnsId = dnsServers[1]
        rednet.send(dnsId, { action = "resolve", domain = cleanDomain }, DNS_PROTOCOL)

        local endTime = os.clock() + DNS_TIMEOUT
        while os.clock() < endTime do
            local senderId, resp = rednet.receive(DNS_PROTOCOL, endTime - os.clock())
            if senderId == dnsId and type(resp) == "table" then
                if resp.ok and resp.target then
                    _G.ldnsCache[cleanDomain] = resp.target
                    return resp.target, "dns"
                end
                break
            end
        end
    end

    if cleanDomain:match("^lpage://") then
        return cleanDomain, "direct"
    end
    return "lpage://" .. cleanDomain, "direct"
end

function ldns.register(domain, targetIp, secretKey)
    local dnsId = rednet.lookup(DNS_PROTOCOL)
    if not dnsId then
        return false, "No DNS server found on network"
    end

    rednet.send(dnsId, {
        action = "register",
        domain = domain:lower(),
        target = targetIp,
        key = secretKey
    }, DNS_PROTOCOL)

    local senderId, resp = rednet.receive(DNS_PROTOCOL, DNS_TIMEOUT)
    if senderId == dnsId and type(resp) == "table" then
        if resp.ok then
            _G.ldnsCache[domain:lower()] = targetIp
            return true
        end
        return false, resp.error or "Registration rejected"
    end
    return false, "DNS server timeout"
end

return ldns
