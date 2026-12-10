--!nocheck
-- =====================================================================
-- RemoteSpy Delta — Arsitektur getconnections + per-instance hook
-- Mode: single-user / diagnostik pribadi
-- Tidak ada __namecall global yang dipasang otomatis.
-- =====================================================================

-- =====================================================================
-- GUARD API
-- =====================================================================
if typeof(getgenv) ~= "function" then warn("[RS] no getgenv"); return end
if typeof(getrawmetatable) ~= "function" then warn("[RS] no getrawmetatable"); return end
if typeof(setreadonly) ~= "function" then warn("[RS] no setreadonly"); return end
if typeof(newcclosure) ~= "function" then warn("[RS] no newcclosure"); return end
if typeof(checkcaller) ~= "function" then warn("[RS] no checkcaller"); return end
if typeof(getconnections) ~= "function" then warn("[RS] no getconnections"); return end
if typeof(hookfunction) ~= "function" then warn("[RS] no hookfunction"); return end

local HAS_HOOKMETAMETHOD = (typeof(hookmetamethod) == "function")
local HAS_LOADSTRING = (typeof(loadstring) == "function")

print("[RS] Guard OK | hookmetamethod:", HAS_HOOKMETAMETHOD,
      "| loadstring:", HAS_LOADSTRING)
print("[RS] Single-user. Jangan dibagikan tanpa review.")

-- =====================================================================
-- STATE
-- =====================================================================
local GEnv = getgenv()

if typeof(GEnv.__RS_Unload) == "function" then
    pcall(GEnv.__RS_Unload)
end

local MAX_HISTORY = 300
local MAX_PER_REMOTE = 100
local MAX_REMOTE_KEYS = 200
local MAX_TABLE_DEPTH = 4
local MAX_TABLE_KEYS = 40

GEnv.__rs_history = GEnv.__rs_history or {}
GEnv.__rs_by_name = GEnv.__rs_by_name or {}
GEnv.__rs_blocklist = GEnv.__rs_blocklist or {}
GEnv.__rs_ignorelist = GEnv.__rs_ignorelist or {}
GEnv.__rs_incoming_hooked = GEnv.__rs_incoming_hooked or {}
GEnv.__rs_outgoing_hooked = GEnv.__rs_outgoing_hooked or {}
GEnv.__rs_unhookers = GEnv.__rs_unhookers or {}
GEnv.__rs_shared_mt_detected = false
GEnv.__rs_global_outgoing_installed = false
GEnv.__rs_replaying = false
GEnv.__rs_running = true
GEnv.__rs_stats = { scanned = 0, incoming = 0, outgoing = 0, logged = 0 }

local RateBuckets = {}
local function allowRate(key, maxPerSec)
    local now = os.clock()
    local b = RateBuckets[key]
    if not b or now >= b.resetAt then
        RateBuckets[key] = { count = 1, resetAt = now + 1 }
        return true
    end
    if b.count < maxPerSec then
        b.count = b.count + 1
        return true
    end
    return false
end

-- =====================================================================
-- SERIALIZER
-- =====================================================================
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
    return "--[[Instance path gagal]]"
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
                table.insert(parts, "--[[truncated]]")
                break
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
    local method = entry.method or "FireServer"
    return string.format("%s:%s(%s)", path, method, entry.argsSerialized or "")
end

-- =====================================================================
-- HISTORY
-- =====================================================================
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

-- =====================================================================
-- KONTROL
-- =====================================================================
local function isListed(tbl, name, fullName)
    return tbl[name] == true or tbl[fullName] == true
end

local function recordCall(remote, kind, rawArgs, returnValue)
    if not GEnv.__rs_running then return end
    if GEnv.__rs_replaying then return end

    local okMeta, name, fullName, path = pcall(function()
        return remote.Name, remote:GetFullName(), getInstancePath(remote)
    end)
    if not okMeta then return end

    local rateKey = tostring(fullName) .. ":" .. kind
    if not allowRate(rateKey, 60) then return end

    local okSer, ser = pcall(serializeArgs, rawArgs)
    local entry = {
        name = name,
        fullName = fullName,
        path = path,
        className = (function()
            local ok, c = pcall(function() return remote.ClassName end)
            return ok and c or "Unknown"
        end)(),
        method = kind,
        time = os.clock(),
        argsSerialized = okSer and ser or "<?>",
        argCount = rawArgs.n or #rawArgs,
        returnSerialized = returnValue ~= nil and (function()
            local ok, r = pcall(serializeValue, returnValue, 0, {})
            return ok and r or "<?>"
        end)() or nil,
        isReplay = false,
    }
    entry.code = buildCallCode(entry)
    pushHistory(entry)
    GEnv.__rs_stats.logged = GEnv.__rs_stats.logged + 1
end

-- =====================================================================
-- INCOMING via getconnections (AMAN, TERBUKTI)
-- =====================================================================
local function wrapIncomingCallback(remote, kind, callback)
    if typeof(callback) ~= "function" then return false end
    if GEnv.__rs_incoming_hooked[callback] then return false end
    GEnv.__rs_incoming_hooked[callback] = true

    local oldFn = callback
    local newFn
    local okHook, err = pcall(function()
        newFn = hookfunction(oldFn, function(...)
            local okCaller, caller = pcall(checkcaller)
            if okCaller and caller then
                return oldFn(...)
            end

            -- block incoming: jangan panggil callback asli
            if isListed(GEnv.__rs_blocklist, remote.Name, remote:GetFullName()) then
                return nil
            end
            if isListed(GEnv.__rs_ignorelist, remote.Name, remote:GetFullName()) then
                return oldFn(...)
            end

            local args = table.pack(...)
            local okRet, ret = pcall(oldFn, ...)
            pcall(recordCall, remote, kind, args, okRet and ret or nil)
            if not okRet then
                return nil
            end
            return ret
        end)
    end)
    if not okHook or typeof(newFn) ~= "function" then
        warn("[RS] hookfunction gagal (" .. remote.Name .. "): " .. tostring(err))
        GEnv.__rs_incoming_hooked[callback] = nil
        return false
    end

    table.insert(GEnv.__rs_unhookers, function()
        pcall(hookfunction, oldFn, newFn)
    end)
    GEnv.__rs_stats.incoming = GEnv.__rs_stats.incoming + 1
    return true
end

local function scanIncoming()
    for _, obj in ipairs(game:GetDescendants()) do
        if obj:IsA("RemoteEvent") then
            local ok, conns = pcall(getconnections, obj.OnClientEvent)
            if ok and typeof(conns) == "table" then
                for _, conn in ipairs(conns) do
                    if conn.Function then
                        pcall(wrapIncomingCallback, obj, "OnClientEvent", conn.Function)
                    end
                end
            end
        elseif obj:IsA("RemoteFunction") then
            local ok, conns = pcall(getconnections, obj.OnClientInvoke)
            if ok and typeof(conns) == "table" then
                for _, conn in ipairs(conns) do
                    if conn.Function then
                        pcall(wrapIncomingCallback, obj, "OnClientInvoke", conn.Function)
                    end
                end
            end
        end
    end
end

-- =====================================================================
-- OUTGOING — deteksi metatable dulu
-- =====================================================================
local gameMt = getrawmetatable(game)
if typeof(gameMt) ~= "table" then
    warn("[RS] getrawmetatable(game) nil. Outgoing hook tidak bisa dianalisis.")
end

local function tryHookOutgoingPerInstance(remote)
    if GEnv.__rs_outgoing_hooked[remote] then return false end
    local ok, mtObj = pcall(getrawmetatable, remote)
    if not ok or typeof(mtObj) ~= "table" then return false end

    if mtObj == gameMt then
        GEnv.__rs_shared_mt_detected = true
        return false  -- shared metatable, per-instance tidak mungkin
    end

    local okOld, oldNC = pcall(function() return mtObj.__namecall end)
    if not okOld or typeof(oldNC) ~= "function" then return false end

    pcall(setreadonly, mtObj, false)
    local okSet = pcall(function()
        rawset(mtObj, "__namecall", newcclosure(function(self, ...)
            local okCaller, caller = pcall(checkcaller)
            if okCaller and caller then return oldNC(self, ...) end
            if GEnv.__rs_replaying then return oldNC(self, ...) end

            pcall(function()
                local method = getnamecallmethod()
                if method ~= "FireServer" and method ~= "InvokeServer" then return end
                if isListed(GEnv.__rs_blocklist, self.Name, self:GetFullName()) then
                    GEnv.__rs_lastBlocked = true
                    return
                end
                if isListed(GEnv.__rs_ignorelist, self.Name, self:GetFullName()) then return end
                local args = table.pack(...)
                recordCall(self, method, args, nil)
            end)

            if GEnv.__rs_lastBlocked then
                GEnv.__rs_lastBlocked = nil
                return nil
            end
            return oldNC(self, ...)
        end))
    end)
    pcall(setreadonly, mtObj, true)

    if okSet then
        GEnv.__rs_outgoing_hooked[remote] = { mt = mtObj, old = oldNC }
        GEnv.__rs_stats.outgoing = GEnv.__rs_stats.outgoing + 1
        return true
    end
    return false
end

local function scanOutgoing()
    for _, obj in ipairs(game:GetDescendants()) do
        if obj:IsA("RemoteEvent") or obj:IsA("RemoteFunction") or obj:IsA("UnreliableRemoteEvent") then
            pcall(tryHookOutgoingPerInstance, obj)
        end
    end
end

-- =====================================================================
-- OPSI GLOBAL OUTGOING (manual, berisiko)
-- =====================================================================
GEnv.RS_ForceGlobalOutgoing = function(enable)
    if not enable then
        if GEnv.__rs_global_outgoing_installed and GEnv.__rs_global_old_nc then
            pcall(setreadonly, gameMt, false)
            pcall(function() rawset(gameMt, "__namecall", GEnv.__rs_global_old_nc) end)
            pcall(setreadonly, gameMt, true)
            GEnv.__rs_global_outgoing_installed = false
            print("[RS] Global outgoing hook dilepas.")
        end
        return
    end
    if GEnv.__rs_global_outgoing_installed then
        print("[RS] Global outgoing hook sudah aktif.")
        return
    end
    if typeof(gameMt) ~= "table" then
        warn("[RS] Metatable game tidak tersedia.")
        return
    end
    local oldNC = gameMt.__namecall
    if typeof(oldNC) ~= "function" then
        warn("[RS] __namecall asli tidak ditemukan.")
        return
    end
    warn("[RS] Memasang __namecall global. Risiko kick jika game anti-cheat.")
    pcall(setreadonly, gameMt, false)
    local ok = pcall(function()
        rawset(gameMt, "__namecall", newcclosure(function(self, ...)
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
                    GEnv.__rs_lastBlocked = true
                    return
                end
                if isListed(GEnv.__rs_ignorelist, self.Name, self:GetFullName()) then return end
                local args = table.pack(...)
                recordCall(self, method, args, nil)
            end)

            if GEnv.__rs_lastBlocked then
                GEnv.__rs_lastBlocked = nil
                return nil
            end
            return oldNC(self, ...)
        end))
    end)
    pcall(setreadonly, gameMt, true)
    if ok then
        GEnv.__rs_global_old_nc = oldNC
        GEnv.__rs_global_outgoing_installed = true
        print("[RS] Global outgoing hook terpasang. Lepas: RS_ForceGlobalOutgoing(false)")
    else
        warn("[RS] Gagal memasang global hook.")
    end
end

-- =====================================================================
-- REPLAY
-- =====================================================================
GEnv.ReplayEntry = function(entry, times, delaySec)
    if typeof(entry) ~= "table" or typeof(entry.code) ~= "string" then return false end
    if not HAS_LOADSTRING then
        warn("[RS] loadstring tidak tersedia.")
        return false
    end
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

-- =====================================================================
-- SCAN LOOP
-- =====================================================================
local function fullScan()
    GEnv.__rs_stats.scanned = 0
    local n = 0
    for _ in ipairs(game:GetDescendants()) do n = n + 1 end
    GEnv.__rs_stats.scanned = n
    pcall(scanIncoming)
    pcall(scanOutgoing)
end

pcall(fullScan)

task.spawn(function()
    while GEnv.__rs_running do
        task.wait(3)
        if GEnv.__rs_running then
            pcall(fullScan)
        end
    end
end)

-- =====================================================================
-- API PUBLIK
-- =====================================================================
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
    print(string.format("[RS] scanned=%d incoming=%d outgoing=%d logged=%d",
        s.scanned, s.incoming, s.outgoing, s.logged))
    if GEnv.__rs_shared_mt_detected then
        print("[RS] Metatable Instance bersifat SHARED.")
        print("[RS] Outgoing per-instance tidak mungkin. Gunakan RS_ForceGlobalOutgoing(true) jika berani.")
    end
end

GEnv.RS_Rescan = function()
    pcall(fullScan)
    GEnv.RS_Stats()
end

GEnv.__RS_Unload = function()
    GEnv.__rs_running = false
    for _, fn in ipairs(GEnv.__rs_unhookers) do pcall(fn) end
    GEnv.__rs_unhookers = {}
    GEnv.__rs_incoming_hooked = {}
    for remote, info in pairs(GEnv.__rs_outgoing_hooked) do
        pcall(setreadonly, info.mt, false)
        pcall(function() rawset(info.mt, "__namecall", info.old) end)
        pcall(setreadonly, info.mt, true)
    end
    GEnv.__rs_outgoing_hooked = {}
    if GEnv.__rs_global_outgoing_installed then
        GEnv.RS_ForceGlobalOutgoing(false)
    end
    print("[RS] Semua hook dilepas.")
end

-- =====================================================================
-- INFORMASI AKHIR
-- =====================================================================
print("[RS] Aktif. Tidak ada __namecall global otomatis.")
GEnv.RS_Stats()
print("[RS] Perintah: RS_ViewLog(n) | RS_Block(name) | RS_Ignore(name) | RS_Rescan() | RS_Unload()")
if GEnv.__rs_shared_mt_detected then
    print("[RS] Incoming berjalan. Outgoing butuh RS_ForceGlobalOutgoing(true) — berisiko kick.")
else
    print("[RS] Incoming + outgoing per-instance berjalan.")
end
