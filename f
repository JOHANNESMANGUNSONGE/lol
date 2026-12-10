--!nocheck
-- =====================================================================
-- RemoteSpy Delta — FINAL (Incoming-safe)
-- Arsitektur: getconnections + hookfunction, TANPA getrawmetatable
-- Outgoing hanya tersedia manual lewat RS_ForceGlobalOutgoing(true)
-- =====================================================================

-- GUARD
if typeof(getgenv) ~= "function" then warn("[RS] no getgenv"); return end
if typeof(getconnections) ~= "function" then warn("[RS] no getconnections"); return end
if typeof(hookfunction) ~= "function" then warn("[RS] no hookfunction"); return end
if typeof(checkcaller) ~= "function" then warn("[RS] no checkcaller"); return end

local HAS_HOOKMETAMETHOD = (typeof(hookmetamethod) == "function")
local HAS_LOADSTRING = (typeof(loadstring) == "function")
local HAS_GETRAWMETATABLE = (typeof(getrawmetatable) == "function")
local HAS_SETREADONLY = (typeof(setreadonly) == "function")
local HAS_NEWCCLOSURE = (typeof(newcclosure) == "function")
local HAS_GETNAMECALL = (typeof(getnamecallmethod) == "function")

print("[RS] Guard OK | hookmetamethod:", HAS_HOOKMETAMETHOD,
      "| loadstring:", HAS_LOADSTRING,
      "| getrawmetatable:", HAS_GETRAWMETATABLE)
print("[RS] Single-user. Jangan dibagikan tanpa review.")

-- STATE
local GEnv = getgenv()
if typeof(GEnv.__RS_Unload) == "function" then pcall(GEnv.__RS_Unload) end

local MAX_HISTORY = 300
local MAX_PER_REMOTE = 100
local MAX_REMOTE_KEYS = 200
local MAX_TABLE_DEPTH = 4
local MAX_TABLE_KEYS = 40
local MAX_HOOKS_PER_SCAN = 20
local HOOK_DELAY = 0.05
local SCAN_INTERVAL = 5

GEnv.__rs_history = GEnv.__rs_history or {}
GEnv.__rs_by_name = GEnv.__rs_by_name or {}
GEnv.__rs_blocklist = GEnv.__rs_blocklist or {}
GEnv.__rs_ignorelist = GEnv.__rs_ignorelist or {}
GEnv.__rs_hooked_fns = GEnv.__rs_hooked_fns or {}
GEnv.__rs_unhookers = GEnv.__rs_unhookers or {}
GEnv.__rs_running = true
GEnv.__rs_replaying = false
GEnv.__rs_stats = { scanned = 0, hooked = 0, logged = 0, errors = 0 }

local RateBuckets = {}
local function allowRate(key, maxPerSec)
    local now = os.clock()
    local b = RateBuckets[key]
    if not b or now >= b.resetAt then
        RateBuckets[key] = { count = 1, resetAt = now + 1 }
        return true
    end
    if b.count < maxPerSec then b.count = b.count + 1; return true end
    return false
end

-- SERIALIZER
local function escapeLuaString(s)
    local ok, enc = pcall(string.format, "%q", s)
    if ok and typeof(enc) == "string" then return enc end
    return '"' .. tostring(s):gsub("\\", "\\\\"):gsub('"', '\\"'):gsub("\n", "\\n") .. '"'
end

local function getInstancePath(inst)
    local ok, res = pcall(function()
        local parts = {}
        local curr = inst
        local guard = 0
        while curr and curr ~= game and guard < 64 do
            guard = guard + 1
            local name = curr.Name
            if name:match("^[%a_][%w_]*$") then
                table.insert(parts, 1, "." .. name)
            else
                table.insert(parts, 1, "[" .. escapeLuaString(name) .. "]")
            end
            curr = curr.Parent
        end
        if #parts == 0 then return "game" end
        local joined = table.concat(parts)
        if joined:sub(1, 1) == "." then joined = joined:sub(2) end
        return "game." .. joined
    end)
    if ok and typeof(res) == "string" then return res end
    return "--[[path gagal]]"
end

local function serializeValue(val, depth, visited)
    local d = depth or 0
    local seen = visited or {}
    local t = typeof(val)
    if t == "nil" then return "nil" end
    if t == "boolean" or t == "number" then return tostring(val) end
    if t == "string" then return escapeLuaString(val) end
    if t == "Instance" then return getInstancePath(val) end
    if t == "Vector3" then
        return string.format("Vector3.new(%s,%s,%s)", tostring(val.X), tostring(val.Y), tostring(val.Z))
    end
    if t == "Vector2" then
        return string.format("Vector2.new(%s,%s)", tostring(val.X), tostring(val.Y))
    end
    if t == "CFrame" then
        local ok, comps = pcall(function() return { val:GetComponents() } end)
        if ok and #comps >= 12 then
            local sc = {}
            for i = 1, 12 do sc[i] = tostring(comps[i]) end
            return "CFrame.new(" .. table.concat(sc, ",") .. ")"
        end
        return "CFrame.new()"
    end
    if t == "Color3" then
        return string.format("Color3.new(%s,%s,%s)", tostring(val.R), tostring(val.G), tostring(val.B))
    end
    if t == "UDim" then
        return string.format("UDim.new(%s,%s)", tostring(val.Scale), tostring(val.Offset))
    end
    if t == "UDim2" then
        return string.format("UDim2.new(%s,%s,%s,%s)",
            tostring(val.X.Scale), tostring(val.X.Offset),
            tostring(val.Y.Scale), tostring(val.Y.Offset))
    end
    if t == "EnumItem" then return tostring(val) end
    if t == "buffer" then
        local okLen, len = pcall(buffer.len, val)
        return okLen and string.format("--[[buffer len=%d]]", len) or "--[[buffer]]"
    end
    if t == "function" then
        local okI, info = pcall(debug.info, val, "n")
        local nm = (okI and typeof(info) == "string" and info ~= "") and info or "anonymous"
        return "--[[function: " .. nm .. "]]"
    end
    if t == "table" then
        if d >= MAX_TABLE_DEPTH then return "{--[[max_depth]]}" end
        if seen[val] then return "{--[[cycle]]}" end
        seen[val] = true
        local parts = {}
        local count = 0
        for k, v in pairs(val) do
            count = count + 1
            if count > MAX_TABLE_KEYS then
                table.insert(parts, "--[[truncated]]"); break
            end
            local kStr
            if typeof(k) == "string" and k:match("^[%a_][%w_]*$") then
                kStr = k .. " = "
            else
                kStr = "[" .. serializeValue(k, d + 1, seen) .. "] = "
            end
            table.insert(parts, kStr .. serializeValue(v, d + 1, seen))
        end
        seen[val] = nil
        return "{ " .. table.concat(parts, ", ") .. " }"
    end
    return "--[[" .. t .. ": " .. tostring(val) .. "]]"
end

local function serializeArgs(args)
    local n = args.n or #args
    if n == 0 then return "" end
    local out = {}
    for i = 1, n do
        local ok, res = pcall(serializeValue, args[i], 0, {})
        out[i] = ok and res or "<?>"
    end
    return table.concat(out, ", ")
end

local function buildCallCode(entry)
    local path = entry.path or "game.ReplicatedStorage.Remote"
    local method = entry.method or "OnClientEvent"
    return string.format("-- %s:%s(%s)", path, method, entry.argsSerialized or "")
end

-- HISTORY
local function pushHistory(entry)
    local h = GEnv.__rs_history
    table.insert(h, entry)
    if #h > MAX_HISTORY then table.remove(h, 1) end
    local key = entry.fullName or entry.name or "Unknown"
    local bucket = GEnv.__rs_by_name[key]
    if not bucket then
        local cnt = 0
        for _ in pairs(GEnv.__rs_by_name) do cnt = cnt + 1 end
        if cnt >= MAX_REMOTE_KEYS then return end
        bucket = {}
        GEnv.__rs_by_name[key] = bucket
    end
    table.insert(bucket, entry)
    if #bucket > MAX_PER_REMOTE then table.remove(bucket, 1) end
end

-- RECORD (sangat defensive — tidak boleh error)
local function recordCall(remote, kind, rawArgs, returnValue)
    if not GEnv.__rs_running or GEnv.__rs_replaying then return end
    pcall(function()
        local name, fullName, path, cls
        local okMeta = pcall(function()
            name = remote.Name
            fullName = remote:GetFullName()
            path = getInstancePath(remote)
            cls = remote.ClassName
        end)
        if not okMeta then return end

        local rateKey = tostring(fullName) .. ":" .. kind
        if not allowRate(rateKey, 60) then return end

        local okSer, ser = pcall(serializeArgs, rawArgs)
        local entry = {
            name = name, fullName = fullName, path = path,
            className = cls or "Unknown",
            method = kind, time = os.clock(),
            argsSerialized = okSer and ser or "<?>",
            argCount = rawArgs.n or #rawArgs,
            returnSerialized = nil,
            isReplay = false,
        }
        if returnValue ~= nil then
            local okR, r = pcall(serializeValue, returnValue, 0, {})
            entry.returnSerialized = okR and r or "<?>"
        end
        entry.code = buildCallCode(entry)
        pushHistory(entry)
        GEnv.__rs_stats.logged = GEnv.__rs_stats.logged + 1
    end)
end

-- KONTROL
local function isListed(tbl, name, fullName)
    return tbl[name] == true or tbl[fullName] == true
end

-- INCOMING HOOK (defensive)
local function wrapCallback(remote, kind, callback)
    if typeof(callback) ~= "function" then return false end
    if GEnv.__rs_hooked_fns[callback] then return false end
    GEnv.__rs_hooked_fns[callback] = true

    local oldFn = callback
    local newFn
    local okHook, err = pcall(function()
        newFn = hookfunction(oldFn, function(...)
            -- wrapper ini tidak boleh error dalam kondisi apa pun
            local okCaller, caller = pcall(checkcaller)
            if okCaller and caller then
                return oldFn(...)
            end

            -- block: jangan panggil callback asli
            local blocked = false
            pcall(function()
                if isListed(GEnv.__rs_blocklist, remote.Name, remote:GetFullName()) then
                    blocked = true
                end
            end)
            if blocked then return nil end

            -- ignore: teruskan tanpa log
            local ignored = false
            pcall(function()
                if isListed(GEnv.__rs_ignorelist, remote.Name, remote:GetFullName()) then
                    ignored = true
                end
            end)
            if ignored then return oldFn(...) end

            local args = table.pack(...)
            local okRet, ret = pcall(oldFn, ...)
            pcall(recordCall, remote, kind, args, okRet and ret or nil)
            if not okRet then return nil end
            return ret
        end)
    end)

    if not okHook or typeof(newFn) ~= "function" then
        GEnv.__rs_hooked_fns[callback] = nil
        GEnv.__rs_stats.errors = GEnv.__rs_stats.errors + 1
        return false
    end

    table.insert(GEnv.__rs_unhookers, function()
        pcall(hookfunction, oldFn, newFn)
    end)
    GEnv.__rs_stats.hooked = GEnv.__rs_stats.hooked + 1
    return true
end

-- SCAN INCOMING (dengan batas & jeda)
local function scanIncoming()
    local hookedThisScan = 0
    GEnv.__rs_stats.scanned = 0
    local okDesc, desc = pcall(function() return game:GetDescendants() end)
    if not okDesc then return end
    GEnv.__rs_stats.scanned = #desc

    for _, obj in ipairs(desc) do
        if hookedThisScan >= MAX_HOOKS_PER_SCAN then break end
        if GEnv.__rs_running then
            if obj:IsA("RemoteEvent") then
                local ok, conns = pcall(getconnections, obj.OnClientEvent)
                if ok and typeof(conns) == "table" then
                    for _, c in ipairs(conns) do
                        if hookedThisScan >= MAX_HOOKS_PER_SCAN then break end
                        if c and c.Function then
                            if wrapCallback(obj, "OnClientEvent", c.Function) then
                                hookedThisScan = hookedThisScan + 1
                                task.wait(HOOK_DELAY)
                            end
                        end
                    end
                end
            elseif obj:IsA("RemoteFunction") then
                local ok, conns = pcall(getconnections, obj.OnClientInvoke)
                if ok and typeof(conns) == "table" then
                    for _, c in ipairs(conns) do
                        if hookedThisScan >= MAX_HOOKS_PER_SCAN then break end
                        if c and c.Function then
                            if wrapCallback(obj, "OnClientInvoke", c.Function) then
                                hookedThisScan = hookedThisScan + 1
                                task.wait(HOOK_DELAY)
                            end
                        end
                    end
                end
            end
        end
    end
end

-- GLOBAL OUTGOING (manual, berisiko)
GEnv.RS_ForceGlobalOutgoing = function(enable)
    if not (HAS_GETRAWMETATABLE and HAS_SETREADONLY and HAS_NEWCCLOSURE and HAS_GETNAMECALL) then
        warn("[RS] API untuk global outgoing tidak lengkap.")
        return
    end
    local mt = getrawmetatable(game)
    if typeof(mt) ~= "table" then warn("[RS] mt nil"); return end

    if not enable then
        if GEnv.__rs_global_old_nc then
            pcall(setreadonly, mt, false)
            pcall(function() rawset(mt, "__namecall", GEnv.__rs_global_old_nc) end)
            pcall(setreadonly, mt, true)
            GEnv.__rs_global_old_nc = nil
            print("[RS] Global outgoing dilepas.")
        end
        return
    end
    if GEnv.__rs_global_old_nc then print("[RS] Sudah aktif."); return end

    local oldNC = mt.__namecall
    if typeof(oldNC) ~= "function" then warn("[RS] oldNC nil"); return end
    warn("[RS] Memasang __namecall global. Risiko kick jika game anti-cheat.")
    pcall(setreadonly, mt, false)
    local ok = pcall(function()
        rawset(mt, "__namecall", newcclosure(function(self, ...)
            local okCaller, caller = pcall(checkcaller)
            if okCaller and caller then return oldNC(self, ...) end
            if GEnv.__rs_replaying then return oldNC(self, ...) end
            pcall(function()
                if typeof(self) ~= "Instance" then return end
                local cls = self.ClassName
                if cls ~= "RemoteEvent" and cls ~= "RemoteFunction" and cls ~= "UnreliableRemoteEvent" then return end
                local method = getnamecallmethod()
                if method ~= "FireServer" and method ~= "InvokeServer" then return end
                if isListed(GEnv.__rs_blocklist, self.Name, self:GetFullName()) then
                    GEnv.__rs_lastBlocked = true; return
                end
                if isListed(GEnv.__rs_ignorelist, self.Name, self:GetFullName()) then return end
                recordCall(self, method, table.pack(...), nil)
            end)
            if GEnv.__rs_lastBlocked then GEnv.__rs_lastBlocked = nil; return nil end
            return oldNC(self, ...)
        end))
    end)
    pcall(setreadonly, mt, true)
    if ok then
        GEnv.__rs_global_old_nc = oldNC
        print("[RS] Global outgoing terpasang. Lepas: RS_ForceGlobalOutgoing(false)")
    end
end

-- REPLAY
GEnv.ReplayEntry = function(entry, times, delaySec)
    if typeof(entry) ~= "table" or typeof(entry.code) ~= "string" then return false end
    if not HAS_LOADSTRING then warn("[RS] loadstring tidak tersedia."); return false end
    local count = math.clamp(tonumber(times) or 1, 1, 25)
    local wait = math.max(tonumber(delaySec) or 0.05, 0.01)
    task.spawn(function()
        for _ = 1, count do
            if not allowRate("replay:" .. tostring(entry.path), 20) then break end
            GEnv.__rs_replaying = true
            pcall(function()
                local fn = loadstring(entry.code)
                if typeof(fn) == "function" then fn() end
            end)
            GEnv.__rs_replaying = false
            if count > 1 then task.wait(wait) end
        end
    end)
    return true
end

-- SCAN LOOP
pcall(scanIncoming)

task.spawn(function()
    while GEnv.__rs_running do
        task.wait(SCAN_INTERVAL)
        if GEnv.__rs_running then pcall(scanIncoming) end
    end
end)

-- PUBLIC API
GEnv.RS_ViewLog = function(limit)
    local n = #GEnv.__rs_history
    local start = math.max(1, n - (limit or n) + 1)
    for i = start, n do
        local e = GEnv.__rs_history[i]
        print(string.format("[%d] %s %s (%d) %s",
            i, e.path, e.method, e.argCount, e.argsSerialized))
    end
end

GEnv.RS_Block = function(nameOrPath, on)
    GEnv.__rs_blocklist[nameOrPath] = (on ~= false) and true or nil
end

GEnv.RS_Ignore = function(nameOrPath, on)
    GEnv.__rs_ignorelist[nameOrPath] = (on ~= false) and true or nil
end

GEnv.RS_Stats = function()
    local s = GEnv.__rs_stats
    print(string.format("[RS] scanned=%d hooked=%d logged=%d errors=%d",
        s.scanned, s.hooked, s.logged, s.errors))
end

GEnv.RS_Rescan = function() pcall(scanIncoming); GEnv.RS_Stats() end

GEnv.__RS_Unload = function()
    GEnv.__rs_running = false
    for _, fn in ipairs(GEnv.__rs_unhookers) do pcall(fn) end
    GEnv.__rs_unhookers = {}
    GEnv.__rs_hooked_fns = {}
    if GEnv.__rs_global_old_nc then GEnv.RS_ForceGlobalOutgoing(false) end
    print("[RS] Semua hook dilepas.")
end

-- STARTUP INFO
print("[RS] Aktif. Incoming via getconnections (aman).")
GEnv.RS_Stats()
print("[RS] Perintah: RS_ViewLog(n) | RS_Block(name) | RS_Ignore(name) | RS_Rescan() | RS_Stats() | RS_Unload()")
print("[RS] Outgoing manual: RS_ForceGlobalOutgoing(true) — hanya jika kamu berani risiko kick.")
