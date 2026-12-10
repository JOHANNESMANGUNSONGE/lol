--!nocheck
-- RemoteSpy Core untuk Delta Executor (remake)
-- Mode: single-user / diagnostik pribadi
-- Tidak ada backend, tidak ada sinkronisasi, tidak ada autentikasi.
-- =====================================================================

-- =====================================================================
-- TAHAP 0: GUARD API (pola langsung, tanpa _G[name])
-- =====================================================================
if typeof(getgenv) ~= "function" then warn("[RS] no getgenv"); return end
if typeof(getrawmetatable) ~= "function" then warn("[RS] no getrawmetatable"); return end
if typeof(getnamecallmethod) ~= "function" then warn("[RS] no getnamecallmethod"); return end
if typeof(newcclosure) ~= "function" then warn("[RS] no newcclosure"); return end
if typeof(setreadonly) ~= "function" then warn("[RS] no setreadonly"); return end
if typeof(checkcaller) ~= "function" then warn("[RS] no checkcaller"); return end

local HOOK_METAMETHOD_AVAILABLE = (typeof(hookmetamethod) == "function")
local GETCONNECTIONS_AVAILABLE = (typeof(getconnections) == "function")
local LOADSTRING_AVAILABLE = (typeof(loadstring) == "function")

print("[RS] Guard OK")
print("[RS] hookmetamethod:", HOOK_METAMETHOD_AVAILABLE,
      "| getconnections:", GETCONNECTIONS_AVAILABLE,
      "| loadstring:", LOADSTRING_AVAILABLE)
print("[RS] Catatan: script ini single-user. Jangan dibagikan tanpa review.")

-- =====================================================================
-- TAHAP 1: INISIALISASI STATE DI getgenv()
-- =====================================================================
local GEnv = (typeof(getgenv) == "function" and getgenv()) or _G

if typeof(GEnv.__RemoteSpyUnload) == "function" then
    pcall(GEnv.__RemoteSpyUnload)
end

local MAX_HISTORY = 300
local MAX_PER_REMOTE = 100
local MAX_REMOTE_KEYS = 200
local MAX_TABLE_DEPTH = 4
local MAX_TABLE_KEYS = 40

GEnv.__blocklist = GEnv.__blocklist or {}
GEnv.__ignorelist = GEnv.__ignorelist or {}
GEnv.__filters = GEnv.__filters or {}
GEnv.__remoteHistory = GEnv.__remoteHistory or {}
GEnv.__remoteByName = GEnv.__remoteByName or {}
GEnv.__spyEnabled = (GEnv.__spyEnabled == nil) and true or GEnv.__spyEnabled
GEnv.__logClientEvents = (GEnv.__logClientEvents == nil) and true or GEnv.__logClientEvents
GEnv.__replaying = false

local RateBuckets = {}

local function allowRate(key, maxPerSec)
    local now = os.clock()
    local bucket = RateBuckets[key]
    if not bucket or now >= bucket.resetAt then
        RateBuckets[key] = { count = 1, resetAt = now + 1 }
        return true
    end
    if bucket.count < maxPerSec then
        bucket.count = bucket.count + 1
        return true
    end
    return false
end

-- =====================================================================
-- TAHAP 2: SERIALIZER (aman, depth-limited, cycle-safe)
-- =====================================================================
local function escapeLuaString(s)
    local ok, encoded = pcall(string.format, "%q", s)
    if ok and typeof(encoded) == "string" then
        return encoded
    end
    return '"' .. tostring(s):gsub("\\", "\\\\"):gsub('"', '\\"'):gsub("\n", "\\n") .. '"'
end

local function getInstancePath(inst)
    local ok, result = pcall(function()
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
        if #parts == 0 then
            return "game"
        end
        local joined = table.concat(parts)
        if joined:sub(1, 1) == "." then
            joined = joined:sub(2)
        end
        return "game." .. joined
    end)
    if ok and typeof(result) == "string" then
        return result
    end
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
        return string.format("Vector3.new(%s, %s, %s)", tostring(val.X), tostring(val.Y), tostring(val.Z))
    end
    if t == "Vector2" then
        return string.format("Vector2.new(%s, %s)", tostring(val.X), tostring(val.Y))
    end
    if t == "CFrame" then
        local ok, comps = pcall(function() return { val:GetComponents() } end)
        if ok and #comps >= 12 then
            local strComps = {}
            for i = 1, 12 do strComps[i] = tostring(comps[i]) end
            return "CFrame.new(" .. table.concat(strComps, ", ") .. ")"
        end
        return "CFrame.new()"
    end
    if t == "Color3" then
        return string.format("Color3.new(%s, %s, %s)", tostring(val.R), tostring(val.G), tostring(val.B))
    end
    if t == "UDim" then
        return string.format("UDim.new(%s, %s)", tostring(val.Scale), tostring(val.Offset))
    end
    if t == "UDim2" then
        return string.format("UDim2.new(%s, %s, %s, %s)",
            tostring(val.X.Scale), tostring(val.X.Offset),
            tostring(val.Y.Scale), tostring(val.Y.Offset))
    end
    if t == "EnumItem" then return tostring(val) end
    if t == "buffer" then
        local okLen, len = pcall(buffer.len, val)
        if okLen then return string.format("--[[buffer len=%d]]", len) end
        return "--[[buffer]]"
    end
    if t == "function" then
        local okInfo, info = pcall(debug.info, val, "n")
        local fnName = (okInfo and typeof(info) == "string" and info ~= "") and info or "anonymous"
        return string.format("--[[function: %s]]", fnName)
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
    return string.format("--[[%s: %s]]", t, tostring(val))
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
    local argsCode = entry.argsSerialized or ""
    return string.format("%s:%s(%s)", path, method, argsCode)
end

-- =====================================================================
-- TAHAP 3: RIWAYAT
-- =====================================================================
local function pushHistory(entry)
    local history = GEnv.__remoteHistory
    table.insert(history, entry)
    if #history > MAX_HISTORY then
        table.remove(history, 1)
    end

    local key = entry.fullName or entry.name or "Unknown"
    local bucket = GEnv.__remoteByName[key]
    if not bucket then
        -- batasi jumlah key agar memory tidak tumbuh tanpa kendali
        local keyCount = 0
        for _ in pairs(GEnv.__remoteByName) do keyCount = keyCount + 1 end
        if keyCount >= MAX_REMOTE_KEYS then
            return
        end
        bucket = {}
        GEnv.__remoteByName[key] = bucket
    end

    table.insert(bucket, entry)
    if #bucket > MAX_PER_REMOTE then
        table.remove(bucket, 1)
    end
end

-- =====================================================================
-- TAHAP 4: KONTROL (block, ignore, filter, replay)
-- =====================================================================
local function isListed(tbl, name, fullName)
    return tbl[name] == true or tbl[fullName] == true
end

local function evaluateFilters(remoteName, fullName, args)
    local filters = GEnv.__filters
    if typeof(filters) ~= "table" then return nil end
    local n = args.n or #args
    for _, flt in ipairs(filters) do
        if typeof(flt) == "table" then
            local targetMatch = (flt.remote == nil) or (flt.remote == remoteName) or (flt.remote == fullName)
            if targetMatch then
                local idx = flt.argIndex or 1
                if idx >= 1 and idx <= n then
                    local actual = args[idx]
                    local expected = flt.expected
                    local op = flt.op or "=="
                    local matched = (op == "==" and actual == expected)
                        or (op == "~=" and actual ~= expected)
                        or false
                    if matched and (flt.action == "block" or flt.action == "ignore") then
                        return flt.action
                    end
                end
            end
        end
    end
    return nil
end

local function recordCall(remote, method, rawArgs)
    if not GEnv.__spyEnabled then return end
    if method == "OnClientEvent" and not GEnv.__logClientEvents then return end

    local okMeta, name, fullName, path = pcall(function()
        return remote.Name, remote:GetFullName(), getInstancePath(remote)
    end)
    if not okMeta then return end

    local rateKey = tostring(fullName) .. ":" .. method
    if not allowRate(rateKey, 60) then return end

    local okSer, serialized = pcall(serializeArgs, rawArgs)
    local entry = {
        name = name,
        fullName = fullName,
        path = path,
        className = remote.ClassName,
        method = method,
        time = os.clock(),
        argsSerialized = okSer and serialized or "<?>",
        argCount = (rawArgs.n or #rawArgs),
        isReplay = GEnv.__replaying == true,
    }
    entry.code = buildCallCode(entry)

    pushHistory(entry)
end

GEnv.ReplayEntry = function(entry, times, delaySec)
    if typeof(entry) ~= "table" or typeof(entry.code) ~= "string" then
        return false
    end
    if not LOADSTRING_AVAILABLE then
        warn("[RS] loadstring tidak tersedia; replay dilewati.")
        return false
    end
    local count = math.clamp(tonumber(times) or 1, 1, 25)
    local waitTime = math.max(tonumber(delaySec) or 0.05, 0.01)

    task.spawn(function()
        for _ = 1, count do
            if not allowRate("replay:" .. tostring(entry.path), 20) then
                break
            end
            GEnv.__replaying = true
            pcall(function()
                local fn = loadstring(entry.code)
                if typeof(fn) == "function" then
                    fn()
                end
            end)
            GEnv.__replaying = false
            if count > 1 then
                task.wait(waitTime)
            end
        end
    end)
    return true
end

-- =====================================================================
-- TAHAP 5: SATU HOOK __namecall GLOBAL
-- =====================================================================
local WATCHED_METHODS = {
    FireServer = true,
    InvokeServer = true,
}

local WATCHED_CLASSES = {
    RemoteEvent = true,
    RemoteFunction = true,
    UnreliableRemoteEvent = true,
}

local mt = getrawmetatable(game)
if typeof(mt) ~= "table" then
    warn("[RS] getrawmetatable(game) nil. Hook dibatalkan.")
    return
end
local oldNameCall = mt.__namecall
if typeof(oldNameCall) ~= "function" then
    warn("[RS] __namecall asli tidak ditemukan. Hook dibatalkan.")
    return
end

-- Inti handler. Semua pengecekan & pencatatan dalam satu pcall besar.
-- oldNameCall WAJIB dipanggil di akhir agar script game tidak crash.
local function namecallHandler(self, ...)
    -- Langkah 1: panggilan dari skrip sendiri langsung lolos
    local okCaller, caller = pcall(checkcaller)
    if okCaller and caller then
        return oldNameCall(self, ...)
    end

    -- Langkah 2: replay tidak dicatat, tidak kena filter
    if GEnv.__replaying then
        return oldNameCall(self, ...)
    end

    -- Langkah 3: semua logika dalam pcall — error internal tidak bocor
    pcall(function()
        local method = getnamecallmethod()
        if typeof(method) ~= "string" or not WATCHED_METHODS[method] then
            return
        end
        if typeof(self) ~= "Instance" then
            return
        end
        local className = self.ClassName
        if not WATCHED_CLASSES[className] then
            return
        end

        local remoteName = self.Name
        local fullName = self:GetFullName()

        -- blocklist
        if isListed(GEnv.__blocklist, remoteName, fullName) then
            -- penanda untuk blokir; dipakai di luar pcall
            GEnv.__lastBlocked = true
            return
        end
        -- ignorelist
        if isListed(GEnv.__ignorelist, remoteName, fullName) then
            return
        end

        local varargs = table.pack(...)
        local filterAction = evaluateFilters(remoteName, fullName, varargs)
        if filterAction == "block" then
            GEnv.__lastBlocked = true
            return
        elseif filterAction == "ignore" then
            return
        end

        recordCall(self, method, varargs)
    end)

    -- Langkah 4: blokir hanya jika pcall menandai
    if GEnv.__lastBlocked then
        GEnv.__lastBlocked = nil
        return nil
    end

    -- Langkah 5: selalu kembalikan panggilan asli
    return oldNameCall(self, ...)
end

local wrappedHook = newcclosure(namecallHandler)
local hookInstalled = false

if HOOK_METAMETHOD_AVAILABLE then
    local okHook = pcall(function()
        hookmetamethod(game, "__namecall", wrappedHook)
        hookInstalled = true
    end)
    if not okHook then
        warn("[RS] hookmetamethod gagal, mencoba fallback rawset.")
    end
end

if not hookInstalled then
    pcall(setreadonly, mt, false)
    local okRaw = pcall(function()
        rawset(mt, "__namecall", wrappedHook)
        hookInstalled = true
    end)
    pcall(setreadonly, mt, true)
    if not okRaw then
        warn("[RS] Gagal memasang hook __namecall.")
        return
    end
end

-- =====================================================================
-- TAHAP 6: UNHOOK AMAN
-- =====================================================================
GEnv.__RemoteSpyUnload = function()
    GEnv.__spyEnabled = false
    if HOOK_METAMETHOD_AVAILABLE then
        pcall(hookmetamethod, game, "__namecall", oldNameCall)
    end
    pcall(setreadonly, mt, false)
    pcall(function() rawset(mt, "__namecall", oldNameCall) end)
    pcall(setreadonly, mt, true)
    print("[RS] Hook dilepas. __namecall dikembalikan ke aslinya.")
end

-- =====================================================================
-- TAHAP 7: INFORMASI & CATATAN
-- =====================================================================
print("[RS] Aktif.")
print("[RS] Riwayat: getgenv().__remoteHistory")
print("[RS] Blocklist: getgenv().__blocklist['NamaRemote'] = true")
print("[RS] Ignorelist: getgenv().__ignorelist['NamaRemote'] = true")
print("[RS] Replay: getgenv().ReplayEntry(entry, times, delay)")
print("[RS] Unhook: getgenv().__RemoteSpyUnload()")

if not GETCONNECTIONS_AVAILABLE then
    print("[RS] getconnections tidak tersedia di executor ini.")
    print("[RS] Fitur OnClientEvent (incoming) belum dapat dibangun tanpa getconnections.")
else
    print("[RS] getconnections tersedia — OnClientEvent dapat dibangun terpisah.")
end
