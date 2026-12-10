--!nocheck
-- =====================================================================
-- RemoteSpy Delta — FIXED (recursion bug patched)
-- =====================================================================

if typeof(getgenv) ~= "function" then warn("[RS] no getgenv"); return end
if typeof(getconnections) ~= "function" then warn("[RS] no getconnections"); return end
if typeof(hookfunction) ~= "function" then warn("[RS] no hookfunction"); return end
if typeof(checkcaller) ~= "function" then warn("[RS] no checkcaller"); return end

local HAS_LOADSTRING = (typeof(loadstring) == "function")
print("[RS] Guard OK | loadstring:", HAS_LOADSTRING)

local GEnv = getgenv()
if typeof(GEnv.__RS_Unload) == "function" then pcall(GEnv.__RS_Unload) end

local MAX_HISTORY = 300
local MAX_PER_REMOTE = 100
local MAX_REMOTE_KEYS = 200
local MAX_TABLE_DEPTH = 4
local MAX_TABLE_KEYS = 40
local MAX_HOOKS_PER_SCAN = 30
local HOOK_DELAY = 0.03
local SCAN_INTERVAL = 5

GEnv.__rs_history = GEnv.__rs_history or {}
GEnv.__rs_by_name = GEnv.__rs_by_name or {}
GEnv.__rs_blocklist = GEnv.__rs_blocklist or {}
GEnv.__rs_ignorelist = GEnv.__rs_ignorelist or {}
GEnv.__rs_hooked = GEnv.__rs_hooked or {}
GEnv.__rs_unhookers = GEnv.__rs_unhookers or {}
GEnv.__rs_running = true
GEnv.__rs_replaying = false          -- dipakai oleh ReplayEntry & outgoing
GEnv.__rs_log_self_fires = false     -- default: tidak log fire dari user sendiri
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

-- =====================================================================
-- SERIALIZER
-- =====================================================================
local function escStr(s)
    local ok, e = pcall(string.format, "%q", s)
    if ok then return e end
    return '"' .. tostring(s):gsub("\\", "\\\\"):gsub('"', '\\"'):gsub("\n", "\\n") .. '"'
end

local function instPath(inst)
    local ok, r = pcall(function()
        local parts, cur, g = {}, inst, 0
        while cur and cur ~= game and g < 64 do
            g = g + 1
            local n = cur.Name
            if n:match("^[%a_][%w_]*$") then
                table.insert(parts, 1, "." .. n)
            else
                table.insert(parts, 1, "[" .. escStr(n) .. "]")
            end
            cur = cur.Parent
        end
        if #parts == 0 then return "game" end
        local j = table.concat(parts)
        if j:sub(1,1) == "." then j = j:sub(2) end
        return "game." .. j
    end)
    if ok and typeof(r) == "string" then return r end
    return "--[[path gagal]]"
end

local function serVal(v, d, seen)
    d = d or 0
    seen = seen or {}
    local t = typeof(v)
    if t == "nil" then return "nil" end
    if t == "boolean" or t == "number" then return tostring(v) end
    if t == "string" then return escStr(v) end
    if t == "Instance" then return instPath(v) end
    if t == "Vector3" then return string.format("Vector3.new(%s,%s,%s)", v.X, v.Y, v.Z) end
    if t == "Vector2" then return string.format("Vector2.new(%s,%s)", v.X, v.Y) end
    if t == "CFrame" then
        local ok, c = pcall(function() return { v:GetComponents() } end)
        if ok and #c >= 12 then
            local sc = {}
            for i = 1, 12 do sc[i] = tostring(c[i]) end
            return "CFrame.new(" .. table.concat(sc, ",") .. ")"
        end
        return "CFrame.new()"
    end
    if t == "Color3" then return string.format("Color3.new(%s,%s,%s)", v.R, v.G, v.B) end
    if t == "UDim" then return string.format("UDim.new(%s,%s)", v.Scale, v.Offset) end
    if t == "UDim2" then
        return string.format("UDim2.new(%s,%s,%s,%s)", v.X.Scale, v.X.Offset, v.Y.Scale, v.Y.Offset)
    end
    if t == "EnumItem" then return tostring(v) end
    if t == "buffer" then
        local okL, l = pcall(buffer.len, v)
        return okL and string.format("--[[buffer %d]]", l) or "--[[buffer]]"
    end
    if t == "function" then
        local okI, i = pcall(debug.info, v, "n")
        return "--[[fn: " .. ((okI and typeof(i) == "string" and i ~= "") and i or "anon") .. "]]"
    end
    if t == "table" then
        if d >= MAX_TABLE_DEPTH then return "{--[[deep]]}" end
        if seen[v] then return "{--[[cyc]]}" end
        seen[v] = true
        local parts, cnt = {}, 0
        for k, val in pairs(v) do
            cnt = cnt + 1
            if cnt > MAX_TABLE_KEYS then table.insert(parts, "--[[trunc]]"); break end
            local ks = (typeof(k) == "string" and k:match("^[%a_][%w_]*$"))
                and (k .. " = ") or ("[" .. serVal(k, d + 1, seen) .. "] = ")
            table.insert(parts, ks .. serVal(val, d + 1, seen))
        end
        seen[v] = nil
        return "{ " .. table.concat(parts, ", ") .. " }"
    end
    return "--[[" .. t .. "]]"
end

local function serArgs(args)
    local n = args.n or #args
    if n == 0 then return "" end
    local out = {}
    for i = 1, n do
        local ok, r = pcall(serVal, args[i], 0, {})
        out[i] = ok and r or "<?>"
    end
    return table.concat(out, ", ")
end

-- =====================================================================
-- HISTORY (fixed consistency for full bucket)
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
        if cnt >= MAX_REMOTE_KEYS then
            -- Bucket penuh: entry tetap ada di history tetapi tidak dikelompokkan.
            -- Konsisten: RS_ViewLog tetap menampilkannya.
            return
        end
        bucket = {}
        GEnv.__rs_by_name[key] = bucket
    end
    table.insert(bucket, entry)
    if #bucket > MAX_PER_REMOTE then table.remove(bucket, 1) end
end

local function recordCall(remote, kind, argsPack)
    pcall(function()
        if not GEnv.__rs_running or GEnv.__rs_replaying then return end
        local name, fullName, path, cls
        local ok = pcall(function()
            name = remote.Name
            fullName = remote:GetFullName()
            path = instPath(remote)
            cls = remote.ClassName
        end)
        if not ok then return end
        if not allowRate(tostring(fullName) .. ":" .. kind, 60) then return end

        local okS, ser = pcall(serArgs, argsPack)
        local entry = {
            name = name, fullName = fullName, path = path,
            className = cls or "?",
            method = kind, time = os.clock(),
            argsSerialized = okS and ser or "<?>",
            argCount = argsPack.n or #argsPack,
        }
        entry.code = string.format("-- %s:%s(%s)", path, kind, entry.argsSerialized)
        pushHistory(entry)
        GEnv.__rs_stats.logged = GEnv.__rs_stats.logged + 1
    end)
end

local function isListed(tbl, name, fullName)
    return tbl[name] == true or tbl[fullName] == true
end

-- =====================================================================
-- INCOMING HOOK — FIXED RECURSION
-- =====================================================================
-- LIMITATION: jika satu callback dipakai oleh beberapa remote, hanya remote
-- pertama yang diatribusikan. Ini limitasi struktural, bukan bug.
local function wrapCallback(remote, kind, cb)
    if typeof(cb) ~= "function" then return false end
    if GEnv.__rs_hooked[cb] then return false end
    GEnv.__rs_hooked[cb] = true

    local target = cb
    local originalCall -- fungsi asli yang dikembalikan hookfunction
    local okHook = pcall(function()
        originalCall = hookfunction(target, function(...)
            -- Guard: jika originalCall belum ter-assign (sangat jarang), lewati
            if typeof(originalCall) ~= "function" then
                return nil
            end

            local okC, caller = pcall(checkcaller)
            if okC and caller then
                return originalCall(...)     -- ✅ FIXED: bukan target(...)
            end

            local blocked = false
            pcall(function()
                if isListed(GEnv.__rs_blocklist, remote.Name, remote:GetFullName()) then
                    blocked = true
                end
            end)
            if blocked then return nil end

            local ignored = false
            pcall(function()
                if isListed(GEnv.__rs_ignorelist, remote.Name, remote:GetFullName()) then
                    ignored = true
                end
            end)
            if ignored then return originalCall(...) end

            local args = table.pack(...)
            task.defer(function()
                recordCall(remote, kind, args)
            end)

            return originalCall(...)         -- ✅ FIXED: bukan target(...)
        end)
    end)

    if not okHook or typeof(originalCall) ~= "function" then
        GEnv.__rs_hooked[cb] = nil
        GEnv.__rs_stats.errors = GEnv.__rs_stats.errors + 1
        return false
    end

    table.insert(GEnv.__rs_unhookers, function()
        pcall(hookfunction, originalCall, target)
    end)
    GEnv.__rs_stats.hooked = GEnv.__rs_stats.hooked + 1
    return true
end

local function scanIncoming()
    local hooked = 0
    local okDesc, desc = pcall(function() return game:GetDescendants() end)
    if not okDesc then return end
    GEnv.__rs_stats.scanned = #desc

    for _, obj in ipairs(desc) do
        if hooked >= MAX_HOOKS_PER_SCAN then break end
        if not GEnv.__rs_running then break end
        if obj:IsA("RemoteEvent") then
            local ok, conns = pcall(getconnections, obj.OnClientEvent)
            if ok and typeof(conns) == "table" then
                for _, c in ipairs(conns) do
                    if hooked >= MAX_HOOKS_PER_SCAN then break end
                    if c and c.Function then
                        if wrapCallback(obj, "OnClientEvent", c.Function) then
                            hooked = hooked + 1
                            task.wait(HOOK_DELAY)
                        end
                    end
                end
            end
        elseif obj:IsA("RemoteFunction") then
            local ok, conns = pcall(getconnections, obj.OnClientInvoke)
            if ok and typeof(conns) == "table" then
                for _, c in ipairs(conns) do
                    if hooked >= MAX_HOOKS_PER_SCAN then break end
                    if c and c.Function then
                        if wrapCallback(obj, "OnClientInvoke", c.Function) then
                            hooked = hooked + 1
                            task.wait(HOOK_DELAY)
                        end
                    end
                end
            end
        end
    end
end

task.spawn(function() pcall(scanIncoming) end)

task.spawn(function()
    while GEnv.__rs_running do
        task.wait(SCAN_INTERVAL)
        if GEnv.__rs_running then pcall(scanIncoming) end
    end
end)

-- =====================================================================
-- GLOBAL OUTGOING (rawset — oldNC tidak di-hook, aman dari rekursi)
-- =====================================================================
GEnv.RS_ForceGlobalOutgoing = function(enable)
    if not (typeof(getrawmetatable) == "function"
            and typeof(setreadonly) == "function"
            and typeof(newcclosure) == "function"
            and typeof(getnamecallmethod) == "function") then
        warn("[RS] API outgoing tidak lengkap.")
        return
    end
    local mt = getrawmetatable(game)
    if typeof(mt) ~= "table" then warn("[RS] mt nil"); return end

    if not enable then
        if GEnv.__rs_global_old then
            pcall(setreadonly, mt, false)
            pcall(function() rawset(mt, "__namecall", GEnv.__rs_global_old) end)
            pcall(setreadonly, mt, true)
            GEnv.__rs_global_old = nil
            print("[RS] Global outgoing dilepas.")
        end
        return
    end
    if GEnv.__rs_global_old then print("[RS] Sudah aktif."); return end

    local oldNC = mt.__namecall
    if typeof(oldNC) ~= "function" then warn("[RS] oldNC nil"); return end

    warn("[RS] Memasang __namecall global. Risiko kick jika game anti-cheat.")
    pcall(setreadonly, mt, false)
    local ok = pcall(function()
        rawset(mt, "__namecall", newcclosure(function(self, ...)
            local okC, caller = pcall(checkcaller)
            if okC and caller and not GEnv.__rs_log_self_fires then
                return oldNC(self, ...)
            end
            if GEnv.__rs_replaying then return oldNC(self, ...) end

            local blocked = false              -- ✅ FIXED: local, bukan global
            pcall(function()
                if typeof(self) ~= "Instance" then return end
                local cls = self.ClassName
                if cls ~= "RemoteEvent" and cls ~= "RemoteFunction"
                   and cls ~= "UnreliableRemoteEvent" then return end
                local method = getnamecallmethod()
                if method ~= "FireServer" and method ~= "InvokeServer" then return end
                if isListed(GEnv.__rs_blocklist, self.Name, self:GetFullName()) then
                    blocked = true; return
                end
                if isListed(GEnv.__rs_ignorelist, self.Name, self:GetFullName()) then return end
                local args = table.pack(...)
                task.defer(function() recordCall(self, method, args) end)
            end)
            if blocked then return nil end
            return oldNC(self, ...)
        end))
    end)
    pcall(setreadonly, mt, true)
    if ok then
        GEnv.__rs_global_old = oldNC
        print("[RS] Global outgoing terpasang.")
    end
end

-- =====================================================================
-- REPLAY (pakai HAS_LOADSTRING yang sebelumnya dead)
-- =====================================================================
GEnv.ReplayEntry = function(entry, times, delaySec)
    if not HAS_LOADSTRING then warn("[RS] loadstring tidak tersedia."); return false end
    if typeof(entry) ~= "table" or typeof(entry.code) ~= "string" then return false end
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
-- PUBLIC API
-- =====================================================================
GEnv.RS_ViewLog = function(limit)
    local n = #GEnv.__rs_history
    local s = math.max(1, n - (limit or n) + 1)
    for i = s, n do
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

GEnv.RS_Rescan = function()
    -- ✅ FIXED: seluruh body di task.spawn agar task.wait aman
    task.spawn(function()
        pcall(scanIncoming)
        task.wait(0.2)
        GEnv.RS_Stats()
    end)
end

GEnv.__RS_Unload = function()
    GEnv.__rs_running = false
    for _, fn in ipairs(GEnv.__rs_unhookers) do pcall(fn) end
    GEnv.__rs_unhookers = {}
    GEnv.__rs_hooked = {}
    if GEnv.__rs_global_old then GEnv.RS_ForceGlobalOutgoing(false) end
    print("[RS] Semua hook dilepas.")
end

print("[RS] Aktif.")
GEnv.RS_Stats()
print("[RS] RS_ViewLog(n) | RS_Block(name) | RS_Ignore(name) | RS_Stats() | RS_Rescan() | RS_Unload()")
print("[RS] RS_ForceGlobalOutgoing(true) — outgoing manual, berisiko kick")
