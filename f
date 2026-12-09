--═══════════════════════════════════════════════════════════════════════════════
--  SPECTRE-SPY v1.3.3 "SAFE DIAGNOSTIC MONOLITH — FINAL"
--  Perbaikan v1.3.3:
--   [1] getService: pcall cloneref + validasi return + warn eksplisit
--   [2] Exec.islclosure: debug.info diakses lewat variabel lokal dengan pcall
--   [3] BOOT markers di setiap tahap startup
--   [+] Seluruh perbaikan v1.3.2 dipertahankan
--═══════════════════════════════════════════════════════════════════════════════

warn("[BOOT] Script started")

local _ENV_ROOT = getgenv and getgenv() or _G

--═══ 0. SINGLETON GUARD ═══
if _ENV_ROOT.__SPECTRE_SPY_INSTANCE and type(_ENV_ROOT.__SPECTRE_SPY_INSTANCE.Unload) == "function" then
    pcall(_ENV_ROOT.__SPECTRE_SPY_INSTANCE.Unload)
end

local Spectre = {
    Version = "1.3.3-SafeDiagnostic-Final",
    Running = true,
    Modules = {},
    Connections = {},
    Hooks = {},
    Threads = {},
    State = {
        SelectedBackend = "NONE",
        LogClientEvents = true,
        BlockList = {},
        IgnoreList = {},
        RateCounters = {},
        AutoBlockThreshold = 60,
        AutoBlockEnabled = false,
        CallFilters = {},
        DoNotStackArgs = false,
        MaxRemotes = 200,
        PathMode = "WaitForChild",
        SelectedRemote = nil,
        SelectedCall = nil,
        UiVisible = true,
        ActiveTab = "Spy",
    },
    Logs = {},
    LogOrder = {},
}
_ENV_ROOT.__SPECTRE_SPY_INSTANCE = Spectre

--═══ 1. SERVICE RESOLVER — FIX #1 ═══
local ServiceCache = {}
local function getService(name)
    if ServiceCache[name] then
        return ServiceCache[name]
    end

    local ok, srv = pcall(function()
        local service = game:GetService(name)

        if type(cloneref) == "function" then
            local cloneOk, cloned = pcall(cloneref, service)
            if cloneOk and cloned then
                return cloned
            end
        end

        return service
    end)

    if ok and srv then
        ServiceCache[name] = srv
        return srv
    end

    warn("[SPECTRE] Service gagal:", tostring(name), tostring(srv))
    return nil
end

local Players = getService("Players")
local Workspace = getService("Workspace")
local RunService = getService("RunService")
local UserInputService = getService("UserInputService")
local HttpService = getService("HttpService")
local TextService = getService("TextService")
local ContentProvider = getService("ContentProvider")
local CoreGui = getService("CoreGui")

warn("[BOOT] Services initialized")

--═══ 2. DIAGNOSTIC + LP DECLARATION ═══
local LP = Players and Players.LocalPlayer or nil

do
    local taskLib = task
    warn("===== SPECTRE DIAGNOSTIC =====")
    warn("task:", typeof(taskLib))
    for _, name in ipairs({ "wait", "spawn", "defer", "delay", "cancel" }) do
        local result = "nil"
        if taskLib then
            local ok, value = pcall(function() return taskLib[name] end)
            result = ok and typeof(value) or "READ ERROR"
        end
        warn(name .. ":", result)
    end
    warn("Players:", typeof(Players))
    warn("Workspace:", typeof(Workspace))
    warn("RunService:", typeof(RunService))
    warn("CoreGui:", typeof(CoreGui))
    warn("LocalPlayer:", typeof(LP))
    warn("================================")
end

if not LP and Players then
    local t0 = os.clock()
    while not LP and (os.clock() - t0) < 10 do
        local ok, p = pcall(function() return Players.LocalPlayer end)
        if ok then LP = p end
        if not LP then
            if RunService then
                pcall(function() RunService.Heartbeat:Wait() end)
            else
                local spin = os.clock() + 0.05
                while os.clock() < spin do end
            end
        end
    end
end
if not LP then
    warn("[SPECTRE-SPY] LocalPlayer tidak tersedia dalam 10 detik — script berhenti.")
    return
end
warn("[BOOT] LocalPlayer initialized")

--═══ 3. SAFE UTILS ═══
local function SafePack(...) return { n = select("#", ...), ... } end
local function SafeUnpack(packed, i, j)
    if type(packed) ~= "table" then return end
    return table.unpack(packed, i or 1, j or packed.n or #packed)
end

--═══ 4. TASK WRAPPER ═══
local Task = {}
do
    local realTask = type(task) == "table" and task or {}

    local function fallbackSpawn(fn, ...)
        local co = coroutine.create(fn)
        local ok, err = coroutine.resume(co, ...)
        if not ok then warn("[SPECTRE] spawn error:", tostring(err)) end
        return co
    end

    local function fallbackDefer(fn, ...)
        local packed = { n = select("#", ...), ... }
        local function callFn()
            local ok, err = pcall(fn, table.unpack(packed, 1, packed.n))
            if not ok then warn("[SPECTRE] defer error:", tostring(err)) end
        end
        if RunService and RunService.Heartbeat then
            local conn
            conn = RunService.Heartbeat:Connect(function()
                pcall(function() conn:Disconnect() end)
                callFn()
            end)
            return conn
        end
        local co = coroutine.create(callFn)
        coroutine.resume(co)
        return co
    end

    local function fallbackDelay(sec, fn, ...)
        sec = tonumber(sec) or 0
        local packed = { n = select("#", ...), ... }
        if RunService and RunService.Heartbeat then
            local start = os.clock()
            local conn
            conn = RunService.Heartbeat:Connect(function()
                if os.clock() - start >= sec then
                    pcall(function() conn:Disconnect() end)
                    local ok, err = pcall(fn, table.unpack(packed, 1, packed.n))
                    if not ok then warn("[SPECTRE] delay error:", tostring(err)) end
                end
            end)
            return conn
        end
        local t = os.clock() + sec
        while os.clock() < t do end
        local ok, err = pcall(fn, table.unpack(packed, 1, packed.n))
        if not ok then warn("[SPECTRE] delay error:", tostring(err)) end
        return nil
    end

    local function fallbackWait(sec)
        sec = tonumber(sec) or 0
        if RunService and RunService.Heartbeat then
            local start = os.clock()
            while os.clock() - start < sec do
                pcall(function() RunService.Heartbeat:Wait() end)
            end
            return sec
        end
        local t = os.clock() + sec
        while os.clock() < t do end
        return sec
    end

    local function fallbackCancel(th)
        if type(th) == "thread" then
            pcall(function() coroutine.close(th) end)
        elseif type(th) == "RBXScriptConnection" then
            pcall(function() th:Disconnect() end)
        end
    end

    Task.spawn  = type(realTask.spawn)  == "function" and realTask.spawn  or fallbackSpawn
    Task.defer  = type(realTask.defer)  == "function" and realTask.defer  or fallbackDefer
    Task.delay  = type(realTask.delay)  == "function" and realTask.delay  or fallbackDelay
    Task.wait   = type(realTask.wait)   == "function" and realTask.wait   or fallbackWait
    Task.cancel = type(realTask.cancel) == "function" and realTask.cancel or fallbackCancel
end
Spectre.Modules.Task = Task
warn("[BOOT] Task wrapper initialized")

local function trampoline_call(fn, ...)
    if type(fn) ~= "function" then return false, "not a function" end
    local args = SafePack(...)
    local co = coroutine.create(function()
        return SafePack(pcall(fn, SafeUnpack(args)))
    end)
    local ok, res = coroutine.resume(co)
    if not ok then return false, res end
    if coroutine.status(co) ~= "dead" then
        return false, string.format(
            "function yielded (status=%s); trampoline hanya mendukung sinkron.",
            coroutine.status(co))
    end
    return SafeUnpack(res)
end

local function GetDebugId(inst)
    if typeof(inst) ~= "Instance" then return tostring(inst) end
    local ok, id = pcall(function() return inst:GetDebugId() end)
    return ok and id or tostring(inst)
end

local function makeFont(enumFont)
    if typeof(enumFont) == "Font" then return enumFont end
    if typeof(enumFont) == "EnumItem" then
        local ok, f = pcall(function() return Font.fromEnum(enumFont) end)
        if ok and f then return f end
    end
    local ok, f = pcall(function() return Font.fromEnum(Enum.Font.Code) end)
    if ok and f then return f end
    return nil
end

local function GetTextBounds(text, fontSize, font, maxWidth)
    local ok, bounds = pcall(function()
        local params = Instance.new("GetTextBoundsParams")
        params.Text = tostring(text)
        local f = makeFont(font or Enum.Font.Code)
        if f then params.Font = f end
        params.Size = fontSize or 14
        params.Width = maxWidth or 1000
        return TextService:GetTextBoundsAsync(params)
    end)
    if ok and bounds then return bounds end
    local fbEnum = (typeof(font) == "EnumItem") and font or Enum.Font.Code
    local ok2, v2 = pcall(function()
        return TextService:GetTextSize(
            tostring(text), fontSize or 14, fbEnum,
            Vector2.new(maxWidth or 1000, 1000))
    end)
    return ok2 and v2 or Vector2.new(#tostring(text) * 7, fontSize or 14)
end

--═══ 5. EXECUTOR PROBE — FIX #2 (debug.info safety) ═══
local Exec = {}
do
    local function probe(names)
        for _, n in ipairs(names) do
            local fn = _ENV_ROOT[n] or (syn and syn[n]) or (debug and debug[n])
            if type(fn) == "function" then return fn end
        end
        return nil
    end

    local debugInfo = debug and debug.info

    Exec.getgenv = probe({"getgenv"}) or function() return _G end
    Exec.getrenv = probe({"getrenv"}) or function() return _G end
    Exec.getmenv = probe({"getmenv"})
    Exec.getgc = probe({"getgc"})
    Exec.getloadedmodules = probe({"getloadedmodules"})
    Exec.getcallingscript = probe({"getcallingscript"})
    Exec.hookfunction = probe({"hookfunction", "replaceclosure"})
    Exec.hookmetamethod = probe({"hookmetamethod"})
    Exec.newcclosure = probe({"newcclosure"}) or function(f) return f end

    -- [FIX #2] islclosure dengan debug.info yang aman
    Exec.islclosure = probe({"islclosure"}) or function(f)
        if type(f) ~= "function" then return false end
        if type(debugInfo) ~= "function" then return false end
        local ok, source = pcall(debugInfo, f, "s")
        return ok and type(source) == "string" and source ~= "[C]"
    end

    Exec.isourclosure = probe({"isourclosure", "checkclosure", "isexecutorclosure"})
        or function() return false end
    Exec.getconstants = probe({"getconstants"}) or (debug and debug.getconstants)
    Exec.getupvalues = probe({"getupvalues"}) or (debug and debug.getupvalues)
    Exec.setclipboard = probe({"setclipboard", "toclipboard"})
    Exec.decompile = probe({"decompile"})
    Exec.gethui = probe({"gethui"})
    Exec.queue_on_teleport = probe({"queue_on_teleport"}) or (syn and syn.queue_on_teleport)
    Exec.writefile = probe({"writefile"})
    Exec.readfile = probe({"readfile"})
    Exec.isfile = probe({"isfile"})
    Exec.isfolder = probe({"isfolder"})
    Exec.makefolder = probe({"makefolder"})
    Exec.appendfile = probe({"appendfile"})
    Exec.getcallbackvalue = probe({"getcallbackvalue"})
    Exec.setcallbackvalue = probe({"setcallbackvalue"})

    Exec.Capabilities = {}
    for k, v in pairs(Exec) do
        if k ~= "Capabilities" then Exec.Capabilities[k] = (v ~= nil) end
    end
end
Spectre.Modules.ExecutorSupport = Exec

local function safeGetCallingScript()
    if not Exec.getcallingscript then return nil end
    local ok, c = pcall(Exec.getcallingscript)
    return (ok and c) or nil
end

--═══ 6. SCHEDULER ═══
local Scheduler = { Active = true }

local function cleanupThreads()
    Scheduler.Active = false
    for i = #Spectre.Threads, 1, -1 do
        local th = Spectre.Threads[i]
        if type(th) == "thread" and coroutine.status(th) ~= "dead" then
            pcall(Task.cancel, th)
        end
        Spectre.Threads[i] = nil
    end
end

local function maybeRemoveThread(th)
    local idx = table.find(Spectre.Threads, th)
    if idx then table.remove(Spectre.Threads, idx) end
end

function Scheduler.Spawn(fn, ...)
    if not Spectre.Running or not Scheduler.Active then return nil end
    local args = SafePack(...)
    local th
    local okSpawn, spawnResult = pcall(function()
        return Task.spawn(function()
            if Spectre.Running and Scheduler.Active then
                pcall(fn, SafeUnpack(args))
            end
            if th then maybeRemoveThread(th) end
        end)
    end)
    if not okSpawn then
        warn("[SPECTRE] Scheduler.Spawn gagal:", tostring(spawnResult))
        return nil
    end
    th = spawnResult
    if type(th) == "thread" then table.insert(Spectre.Threads, th) end
    pcall(Task.defer, function()
        if type(th) == "thread" and coroutine.status(th) == "dead" then
            maybeRemoveThread(th)
        end
    end)
    return th
end

function Scheduler.Delay(sec, fn, ...)
    if not Spectre.Running or not Scheduler.Active then return nil end
    local args = SafePack(...)
    local th
    local okDelay, delayResult = pcall(function()
        return Task.delay(sec, function()
            if Spectre.Running and Scheduler.Active then
                pcall(fn, SafeUnpack(args))
            end
            if th then maybeRemoveThread(th) end
        end)
    end)
    if not okDelay then
        warn("[SPECTRE] Scheduler.Delay gagal:", tostring(delayResult))
        return nil
    end
    th = delayResult
    if type(th) == "thread" then table.insert(Spectre.Threads, th) end
    return th
end
warn("[BOOT] Scheduler initialized")

--═══ 7. COMMUNICATOR ═══
local Communicator = {}
do
    local bus = Instance.new("BindableEvent")
    table.insert(Spectre.Connections, {
        Disconnect = function() pcall(function() bus:Destroy() end) end
    })
    function Communicator.Fire(event, ...)
        if not Spectre.Running then return end
        pcall(function() bus:Fire(event, SafePack(...)) end)
    end
    function Communicator.Connect(event, cb)
        local conn = bus.Event:Connect(function(evName, packed)
            if Spectre.Running and evName == event then
                pcall(cb, SafeUnpack(packed))
            end
        end)
        table.insert(Spectre.Connections, conn)
        return conn
    end
end

--═══ 8. PERSISTENCE ═══
local MAX_LOG_BUFFER = 500
local ALLOWED_PATH_MODES = { WaitForChild = true, Dot = true, FindFirstChild = true }

local Storage = {
    Folder = "Cobalt", LogFolder = "Cobalt/Logs",
    ConfigFile = "Cobalt/spectre_settings.json",
    Buffer = {}, StorageAvailable = true,
}

local function ensureFolders()
    if not (Exec.isfolder and Exec.makefolder) then
        Storage.StorageAvailable = false
        return false
    end
    local ok1 = true
    if not Exec.isfolder(Storage.Folder) then ok1 = pcall(Exec.makefolder, Storage.Folder) end
    local ok2 = true
    if ok1 and not Exec.isfolder(Storage.LogFolder) then ok2 = pcall(Exec.makefolder, Storage.LogFolder) end
    Storage.StorageAvailable = (ok1 and ok2)
    return Storage.StorageAvailable
end

function Storage.SaveSettings()
    if not (Exec.writefile and ensureFolders()) then return false end
    local data = {
        PathMode = Spectre.State.PathMode,
        LogClientEvents = Spectre.State.LogClientEvents,
        AutoBlockEnabled = Spectre.State.AutoBlockEnabled,
        AutoBlockThreshold = Spectre.State.AutoBlockThreshold,
        DoNotStackArgs = Spectre.State.DoNotStackArgs,
        MaxRemotes = Spectre.State.MaxRemotes,
        BlockList = Spectre.State.BlockList,
        IgnoreList = Spectre.State.IgnoreList,
    }
    local ok, encoded = pcall(HttpService.JSONEncode, HttpService, data)
    if not ok or type(encoded) ~= "string" then return false end
    return pcall(Exec.writefile, Storage.ConfigFile, encoded) == true
end

local function clampNumber(v, d, mn, mx)
    if type(v) ~= "number" or v ~= v or v == math.huge or v == -math.huge then return d end
    return math.clamp(v, mn, mx)
end

local function sanitizeStringMap(t)
    if type(t) ~= "table" then return nil end
    local c = {}
    for k, v in pairs(t) do
        if type(k) == "string" and v == true then c[k] = true end
    end
    return c
end

function Storage.LoadSettings()
    if not (Exec.isfile and Exec.readfile and Exec.isfile(Storage.ConfigFile)) then return false end
    local ok, raw = pcall(Exec.readfile, Storage.ConfigFile)
    if not ok or type(raw) ~= "string" then return false end
    local ok2, dec = pcall(HttpService.JSONDecode, HttpService, raw)
    if not ok2 or type(dec) ~= "table" then return false end
    if type(dec.PathMode) == "string" and ALLOWED_PATH_MODES[dec.PathMode] then
        Spectre.State.PathMode = dec.PathMode
    end
    if type(dec.LogClientEvents) == "boolean" then Spectre.State.LogClientEvents = dec.LogClientEvents end
    if type(dec.AutoBlockEnabled) == "boolean" then Spectre.State.AutoBlockEnabled = dec.AutoBlockEnabled end
    if type(dec.DoNotStackArgs) == "boolean" then Spectre.State.DoNotStackArgs = dec.DoNotStackArgs end
    if dec.MaxRemotes ~= nil then
        Spectre.State.MaxRemotes = math.floor(clampNumber(dec.MaxRemotes, Spectre.State.MaxRemotes, 10, 2000))
    end
    if dec.AutoBlockThreshold ~= nil then
        Spectre.State.AutoBlockThreshold = clampNumber(dec.AutoBlockThreshold, Spectre.State.AutoBlockThreshold, 1, 1000)
    end
    local cb = sanitizeStringMap(dec.BlockList); if cb then Spectre.State.BlockList = cb end
    local ci = sanitizeStringMap(dec.IgnoreList); if ci then Spectre.State.IgnoreList = ci end
    return true
end

function Storage.QueueLog(line)
    if not Spectre.Running then return end
    if not Exec.writefile then Storage.StorageAvailable = false; return end
    if #Storage.Buffer >= MAX_LOG_BUFFER then table.remove(Storage.Buffer, 1) end
    table.insert(Storage.Buffer, os.date("[%H:%M:%S] ") .. tostring(line))
end

Scheduler.Spawn(function()
    local sessionFile = Storage.LogFolder .. "/session_" .. os.date("%Y%m%d_%H%M%S") .. ".log"
    while Spectre.Running and Scheduler.Active do
        Task.wait(2.5)
        for i = #Spectre.Threads, 1, -1 do
            local t = Spectre.Threads[i]
            if type(t) ~= "thread" or coroutine.status(t) == "dead" then
                table.remove(Spectre.Threads, i)
            end
        end
        local nowClock = os.clock()
        for k, rc in pairs(Spectre.State.RateCounters) do
            if type(rc) == "table" and (nowClock - (rc.windowStart or 0)) > 10 then
                Spectre.State.RateCounters[k] = nil
            end
        end
        if #Storage.Buffer > 0 and Exec.writefile and ensureFolders() then
            local chunk = table.concat(Storage.Buffer, "\n") .. "\n"
            local wrote = false
            if Exec.appendfile then
                wrote = pcall(Exec.appendfile, sessionFile, chunk)
            elseif Exec.isfile and Exec.readfile then
                local prev = ""
                if Exec.isfile(sessionFile) then
                    local rOk, rData = pcall(Exec.readfile, sessionFile)
                    if rOk and type(rData) == "string" then prev = rData end
                end
                wrote = pcall(Exec.writefile, sessionFile, prev .. chunk)
            end
            if wrote then
                table.clear(Storage.Buffer)
            elseif #Storage.Buffer > MAX_LOG_BUFFER then
                while #Storage.Buffer > MAX_LOG_BUFFER do table.remove(Storage.Buffer, 1) end
            end
        end
    end
end)

--═══ 9. DATA-TO-CODE ═══
local DataToCode = {}
do
    local function getNilCode(name, cn)
        return string.format("getNil(%q, %q)", tostring(name), tostring(cn))
    end
    local function getInstancePath(inst, mode)
        if typeof(inst) ~= "Instance" then return "nil" end
        if inst == game then return "game" end
        if inst == Workspace then return "workspace" end
        mode = ALLOWED_PATH_MODES[mode] and mode or Spectre.State.PathMode
        local chain, curr, isNil = {}, inst, true
        while curr and curr ~= game do
            table.insert(chain, 1, curr)
            if curr.Parent == game then isNil = false; break end
            curr = curr.Parent
        end
        if isNil then return getNilCode(inst.Name, inst.ClassName) end
        local path = "game"
        for i, obj in ipairs(chain) do
            if i == 1 then
                local ok, srv = pcall(game.GetService, game, obj.ClassName)
                if ok and srv == obj then path = string.format("game:GetService(%q)", obj.ClassName); continue end
            end
            local name = obj.Name
            local valid = name:match("^[%a_][%w_]*$") ~= nil
            if mode == "WaitForChild" then path = path .. string.format(":WaitForChild(%q)", name)
            elseif mode == "FindFirstChild" then path = path .. string.format(":FindFirstChild(%q)", name)
            else
                if valid then path = path .. "." .. name
                else path = path .. string.format("[%q]", name) end
            end
        end
        return path
    end
    DataToCode.GetInstancePath = getInstancePath

    local function escapeString(s)
        local o = {}
        for i = 1, #s do
            local b = string.byte(s, i)
            if b == 34 then table.insert(o, '\"')
            elseif b == 92 then table.insert(o, '\\\\')
            elseif b == 10 then table.insert(o, '\\n')
            elseif b == 13 then table.insert(o, '\\r')
            elseif b == 9 then table.insert(o, '\\t')
            elseif b < 32 or b > 126 then table.insert(o, string.format("\\%03d", b))
            else table.insert(o, string.char(b)) end
        end
        return '"' .. table.concat(o) .. '"'
    end

    local function fmtNum(n)
        if n ~= n then return "0/0" end
        if n == math.huge then return "math.huge" end
        if n == -math.huge then return "-math.huge" end
        return tostring(n)
    end

    local Convert
    local function serializeKeypoints(kps, ctor)
        local p = {}
        for _, kp in ipairs(kps) do table.insert(p, Convert(kp)) end
        return string.format("%s.new({%s})", ctor, table.concat(p, ", "))
    end

    local Serializers = {
        ["nil"] = function() return "nil" end,
        ["boolean"] = function(v) return v and "true" or "false" end,
        ["number"] = fmtNum,
        ["string"] = escapeString,
        ["buffer"] = function(buf)
            if typeof(buf) ~= "buffer" then return "buffer.create(0)" end
            local len = buffer.len(buf)
            if len == 0 then return "buffer.create(0)" end
            local lim = math.min(len, 64)
            local bytes = {}
            for i = 0, lim - 1 do table.insert(bytes, tostring(buffer.readu8(buf, i))) end
            return string.format(
                "(function() local b=buffer.create(%d); local d={%s}; for i,v in ipairs(d) do buffer.writeu8(b,i-1,v) end; return b end)()",
                lim, table.concat(bytes, ","))
        end,
        ["thread"] = function(v) return string.format("nil --[[ %s ]]", tostring(v)) end,
        ["userdata"] = function(v) return string.format("newproxy(true) --[[ %s ]]", tostring(v)) end,
        ["function"] = function(v)
            local n = (debug and debug.info and debug.info(v, "n")) or ""
            return string.format("function() end --[[ %s ]]", n ~= "" and n or "anon")
        end,
        ["BrickColor"] = function(v) return string.format("BrickColor.new(%q)", v.Name) end,
        ["CFrame"] = function(v)
            local c = {v:GetComponents()}
            local s = {}
            for i = 1, 12 do s[i] = fmtNum(c[i]) end
            return string.format("CFrame.new(%s)", table.concat(s, ", "))
        end,
        ["Color3"] = function(v)
            return string.format("Color3.fromRGB(%d,%d,%d)",
                math.round(v.R * 255), math.round(v.G * 255), math.round(v.B * 255))
        end,
        ["ColorSequence"] = function(v) return serializeKeypoints(v.Keypoints, "ColorSequence") end,
        ["ColorSequenceKeypoint"] = function(v)
            return string.format("ColorSequenceKeypoint.new(%s,%s)", fmtNum(v.Time), Convert(v.Value))
        end,
        ["EnumItem"] = function(v) return string.format("Enum.%s.%s", tostring(v.EnumType), v.Name) end,
        ["Instance"] = function(v) return getInstancePath(v) end,
        ["NumberRange"] = function(v) return string.format("NumberRange.new(%s,%s)", fmtNum(v.Min), fmtNum(v.Max)) end,
        ["NumberSequence"] = function(v) return serializeKeypoints(v.Keypoints, "NumberSequence") end,
        ["NumberSequenceKeypoint"] = function(v)
            return string.format("NumberSequenceKeypoint.new(%s,%s,%s)", fmtNum(v.Time), fmtNum(v.Value), fmtNum(v.Envelope))
        end,
        ["Ray"] = function(v) return string.format("Ray.new(%s,%s)", Convert(v.Origin), Convert(v.Direction)) end,
        ["Rect"] = function(v)
            return string.format("Rect.new(%s,%s,%s,%s)",
                fmtNum(v.Min.X), fmtNum(v.Min.Y), fmtNum(v.Max.X), fmtNum(v.Max.Y))
        end,
        ["TweenInfo"] = function(v)
            return string.format("TweenInfo.new(%s,%s,%s,%d,%s,%s)",
                fmtNum(v.Time), Convert(v.EasingStyle), Convert(v.EasingDirection),
                v.RepeatCount, tostring(v.Reverses), fmtNum(v.DelayTime))
        end,
        ["UDim"] = function(v) return string.format("UDim.new(%s,%d)", fmtNum(v.Scale), v.Offset) end,
        ["UDim2"] = function(v)
            return string.format("UDim2.new(%s,%d,%s,%d)",
                fmtNum(v.X.Scale), v.X.Offset, fmtNum(v.Y.Scale), v.Y.Offset)
        end,
        ["Vector2"] = function(v) return string.format("Vector2.new(%s,%s)", fmtNum(v.X), fmtNum(v.Y)) end,
        ["Vector3"] = function(v) return string.format("Vector3.new(%s,%s,%s)", fmtNum(v.X), fmtNum(v.Y), fmtNum(v.Z)) end,
    }

    Convert = function(val, depth, seen)
        depth = depth or 0; seen = seen or {}
        local t = typeof(val)
        if t == "table" then
            if seen[val] then return "nil --[[ cyclic ]]" end
            if depth > 8 then return "{ --[[ max depth ]] }" end
            seen[val] = true
            local pad = string.rep("    ", depth + 1)
            local closePad = string.rep("    ", depth)
            local n = #val
            local isArr = n > 0
            if isArr then
                for k in pairs(val) do
                    if type(k) ~= "number" or k < 1 or k > n or k % 1 ~= 0 then isArr = false; break end
                end
            end
            local lines = {}
            if isArr then
                for i = 1, n do table.insert(lines, pad .. Convert(val[i], depth + 1, seen)) end
            else
                for k, v in pairs(val) do
                    local ks
                    if type(k) == "string" and k:match("^[%a_][%w_]*$") then ks = k .. " = "
                    else ks = "[" .. Convert(k, depth + 1, seen) .. "] = " end
                    table.insert(lines, pad .. ks .. Convert(v, depth + 1, seen))
                end
            end
            seen[val] = nil
            if #lines == 0 then return "{}" end
            return "{\n" .. table.concat(lines, ",\n") .. "\n" .. closePad .. "}"
        end
        local h = Serializers[t]
        if h then
            local ok, r = pcall(h, val)
            if ok then return r end
        end
        return string.format("nil --[[ unsupported %s ]]", t)
    end

    DataToCode.Convert = Convert
    DataToCode.i2p = getInstancePath
end
Spectre.Modules.DataToCode = DataToCode

--═══ 10. CODEGEN ═══
local CodeGen = {}
function CodeGen:BuildCallCode(remote, method, argsPacked, opts)
    opts = opts or {}
    local path = DataToCode.GetInstancePath(remote, opts.pathMode)
    local argList = {}
    local count = argsPacked and (argsPacked.n or #argsPacked) or 0
    for i = 1, count do table.insert(argList, DataToCode.Convert(argsPacked[i])) end
    local needsNilHelper = path:find("getNil%(") ~= nil
    for _, a in ipairs(argList) do
        if a:find("getNil%(") then needsNilHelper = true; break end
    end
    local header = ""
    if needsNilHelper then
        header = "local function getNil(name, class)\n    for _, v in next, getnilinstances and getnilinstances() or {} do\n        if v.ClassName == class and v.Name == name then return v end\n    end\nend\n\n"
    end
    local isIncoming = opts.isIncoming == true or method == "OnClientEvent" or method == "OnClientInvoke"
    if isIncoming then
        local sig = (count > 0) and table.concat(argList, ", ") or "..."
        return header .. string.format(
            "-- [INCOMING %s] %s:%s (tidak dapat dipanggil ulang dari klien)\n%s.OnClientEvent:Connect(function(%s)\n    print(%q, ...)\nend)",
            tostring(method), path, tostring(method), path, sig, tostring(method))
    end
    local callLine
    if count == 0 then
        callLine = string.format("%s:%s()", path, method or "FireServer")
    elseif count == 1 and not argList[1]:find("\n") then
        callLine = string.format("%s:%s(%s)", path, method or "FireServer", argList[1])
    else
        callLine = string.format(
            "local args = table.pack(\n    %s\n)\n%s:%s(table.unpack(args, 1, args.n))",
            table.concat(argList, ",\n    "), path, method or "FireServer")
    end
    return header .. callLine
end
Spectre.Modules.CodeGen = CodeGen

--═══ 11. SPY ENGINE ═══
local SpyEngine = {
    ClientConns = {}, InstalledBackendHooks = {},
    NamecallHooked = false, OldNamecall = nil, CallbackHooks = {},
}

local function evaluateCallFilters(remote, method, argsPacked)
    for _, f in ipairs(Spectre.State.CallFilters) do
        local targetVal = ""
        if f.field == "Name" then targetVal = remote.Name
        elseif f.field == "Method" then targetVal = method
        elseif f.field == "Arg1" and argsPacked.n >= 1 then targetVal = tostring(argsPacked[1]) end
        local matched = false
        if f.op == "eq" then matched = (targetVal == f.val)
        elseif f.op == "contains" then matched = (targetVal:lower():find(tostring(f.val):lower(), 1, true) ~= nil) end
        if matched then return f.action end
    end
    return nil
end

local function checkAutoBlock(key)
    if not Spectre.State.AutoBlockEnabled then return false end
    local now = os.clock()
    local rc = Spectre.State.RateCounters[key]
    if not rc or now - rc.windowStart > 1.0 then
        Spectre.State.RateCounters[key] = { windowStart = now, count = 1 }
        return false
    end
    rc.count += 1
    if rc.count >= Spectre.State.AutoBlockThreshold then
        Spectre.State.BlockList[key] = true
        return true
    end
    return false
end

local function recordRemoteCall(remote, method, argsPacked, callingScript, returnPacked, isIncoming)
    if not Spectre.Running or typeof(remote) ~= "Instance" then return end
    local key = GetDebugId(remote)
    if Spectre.State.IgnoreList[key] then return end
    if evaluateCallFilters(remote, method, argsPacked) == "ignore" then return end
    if not Spectre.Logs[key] and #Spectre.LogOrder >= Spectre.State.MaxRemotes then
        local oldest = table.remove(Spectre.LogOrder, 1)
        if oldest then
            Spectre.Logs[oldest] = nil
            Communicator.Fire("RemoteEvicted", oldest)
        end
    end
    local entry = Spectre.Logs[key]
    if not entry then
        entry = {
            Key = key, Remote = remote, Name = remote.Name, ClassName = remote.ClassName,
            Method = method, Calls = {}, Count = 0,
            Blocked = Spectre.State.BlockList[key] == true, Ignored = false,
        }
        Spectre.Logs[key] = entry
        table.insert(Spectre.LogOrder, key)
    end
    entry.Count += 1
    if Spectre.State.DoNotStackArgs and #entry.Calls > 0 then
        local last = entry.Calls[#entry.Calls]
        local sameMeta = (last.Method == method) and (last.IsIncoming == (isIncoming == true))
        local sameArgs = (last.Args.n == argsPacked.n)
        if sameMeta and sameArgs then
            for i = 1, argsPacked.n do
                if last.Args[i] ~= argsPacked[i] then sameArgs = false; break end
            end
        end
        if sameMeta and sameArgs then
            last.Count = (last.Count or 1) + 1
            last.Timestamp = os.clock()
            Communicator.Fire("RemoteLogged", entry, last)
            return
        end
    end
    local rec = {
        Index = entry.Count, Method = method, Args = argsPacked, Return = returnPacked,
        CallingScript = callingScript, IsIncoming = isIncoming == true,
        Timestamp = os.clock(), Count = 1,
    }
    table.insert(entry.Calls, rec)
    if #entry.Calls > 100 then table.remove(entry.Calls, 1) end
    Storage.QueueLog(string.format("[%s] %s (%s) args=%d",
        method, remote:GetFullName(), isIncoming and "IN" or "OUT", argsPacked.n))
    Communicator.Fire("RemoteLogged", entry, rec)
end

local function attachClientListeners(remote)
    if typeof(remote) ~= "Instance" or SpyEngine.ClientConns[remote] then return end
    if remote:IsA("RemoteEvent") or remote:IsA("UnreliableRemoteEvent") then
        local conn = remote.OnClientEvent:Connect(function(...)
            if not Spectre.Running or not Spectre.State.LogClientEvents then return end
            recordRemoteCall(remote, "OnClientEvent", SafePack(...), nil, nil, true)
        end)
        SpyEngine.ClientConns[remote] = conn
        table.insert(Spectre.Connections, conn)
    end
end

local function attachClientInvokeAdvisory(remote)
    if not remote:IsA("RemoteFunction") then return end
    if SpyEngine.ClientConns[remote] then return end
    if Exec.getcallbackvalue and Exec.setcallbackvalue then
        local ok, orig = pcall(Exec.getcallbackvalue, remote, "OnClientInvoke")
        if ok and type(orig) == "function" then
            local okSet = pcall(Exec.setcallbackvalue, remote, "OnClientInvoke", Exec.newcclosure(function(...)
                if Spectre.Running then
                    pcall(recordRemoteCall, remote, "OnClientInvoke", SafePack(...), nil, nil, true)
                end
                return orig(...)
            end))
            if okSet then
                table.insert(SpyEngine.CallbackHooks, { target = remote, orig = orig })
                SpyEngine.ClientConns[remote] = true
                return
            end
        end
    end
    local ok, cb = pcall(function() return remote.OnClientInvoke end)
    if ok and cb ~= nil then
        SpyEngine.ClientConns[remote] = true
        Storage.QueueLog(string.format("[ADVISORY] %s memiliki OnClientInvoke.", remote:GetFullName()))
    end
end

function SpyEngine.InstallHooks()
    local function shouldBlock(remote, method, argsPacked)
        local key = GetDebugId(remote)
        if Spectre.State.BlockList[key] then return true end
        if checkAutoBlock(key) then return true end
        return evaluateCallFilters(remote, method, argsPacked) == "block"
    end
    local verifiedBackend = "ClientEvent-Only"
    local installed = false
    if type(Exec.hookfunction) == "function" then
        local okProbe, RE, URE, RF = pcall(function()
            return Instance.new("RemoteEvent"), Instance.new("UnreliableRemoteEvent"), Instance.new("RemoteFunction")
        end)
        if okProbe and RE and URE and RF then
            local origFire, origUFire, origInvoke = RE.FireServer, URE.FireServer, RF.InvokeServer
            local installedCount = 0
            local function wrapMethod(targetFn, methodName, className, isFunc)
                local activeGuard = false
                local oldFn
                local ok = pcall(function()
                    oldFn = Exec.hookfunction(targetFn, Exec.newcclosure(function(self, ...)
                        if not Spectre.Running or activeGuard or typeof(self) ~= "Instance" or not self:IsA(className) then
                            return oldFn(self, ...)
                        end
                        activeGuard = true
                        local args = SafePack(...)
                        local caller = safeGetCallingScript()
                        local blocked = shouldBlock(self, methodName, args)
                        if not isFunc then
                            pcall(recordRemoteCall, self, methodName, args, caller, nil, false)
                            activeGuard = false
                            if blocked then return nil end
                            return oldFn(self, ...)
                        else
                            activeGuard = false
                            if blocked then
                                pcall(recordRemoteCall, self, methodName, args, caller, SafePack("--[[ BLOCKED ]]"), false)
                                return nil
                            end
                            local ret = SafePack(oldFn(self, ...))
                            activeGuard = true
                            pcall(recordRemoteCall, self, methodName, args, caller, ret, false)
                            activeGuard = false
                            return SafeUnpack(ret)
                        end
                    end))
                end)
                if ok and type(oldFn) == "function" then
                    table.insert(SpyEngine.InstalledBackendHooks, { target = targetFn, orig = oldFn })
                    installedCount += 1
                end
            end
            wrapMethod(origFire, "FireServer", "RemoteEvent", false)
            wrapMethod(origUFire, "FireServer", "UnreliableRemoteEvent", false)
            wrapMethod(origInvoke, "InvokeServer", "RemoteFunction", true)
            pcall(function() RE:Destroy(); URE:Destroy(); RF:Destroy() end)
            if installedCount > 0 then verifiedBackend = "HookFunction"; installed = true end
        end
    end
    if not installed and type(Exec.hookmetamethod) == "function" then
        local activeGuard = false
        local okNc, oldNc = pcall(function()
            local prev
            prev = Exec.hookmetamethod(game, "__namecall", Exec.newcclosure(function(self, ...)
                if not Spectre.Running or activeGuard then return prev(self, ...) end
                local method = getnamecallmethod and getnamecallmethod() or ""
                if (method == "FireServer" or method == "InvokeServer") and typeof(self) == "Instance" then
                    if self:IsA("RemoteEvent") or self:IsA("UnreliableRemoteEvent") or self:IsA("RemoteFunction") then
                        activeGuard = true
                        local args = SafePack(...)
                        local caller = safeGetCallingScript()
                        local blocked = shouldBlock(self, method, args)
                        pcall(recordRemoteCall, self, method, args, caller, nil, false)
                        activeGuard = false
                        if blocked then return nil end
                    end
                end
                return prev(self, ...)
            end))
            return prev
        end)
        if okNc and type(oldNc) == "function" then
            SpyEngine.OldNamecall = oldNc
            SpyEngine.NamecallHooked = true
            verifiedBackend = "Namecall"; installed = true
        end
    end
    Spectre.State.SelectedBackend = verifiedBackend
    Communicator.Fire("BackendChanged", verifiedBackend)
    for _, inst in ipairs(game:GetDescendants()) do
        if inst:IsA("RemoteEvent") or inst:IsA("UnreliableRemoteEvent") or inst:IsA("RemoteFunction") then
            attachClientListeners(inst)
            attachClientInvokeAdvisory(inst)
        end
    end
    local descConn = game.DescendantAdded:Connect(function(inst)
        if inst:IsA("RemoteEvent") or inst:IsA("UnreliableRemoteEvent") or inst:IsA("RemoteFunction") then
            attachClientListeners(inst)
            attachClientInvokeAdvisory(inst)
        end
    end)
    table.insert(Spectre.Connections, descConn)
end

function SpyEngine.CleanupHooks()
    if type(Exec.hookfunction) == "function" then
        for i = #SpyEngine.InstalledBackendHooks, 1, -1 do
            local h = SpyEngine.InstalledBackendHooks[i]
            if h and h.target and type(h.orig) == "function" then
                pcall(Exec.hookfunction, h.target, h.orig)
            end
            SpyEngine.InstalledBackendHooks[i] = nil
        end
    end
    if SpyEngine.NamecallHooked and type(Exec.hookmetamethod) == "function" and type(SpyEngine.OldNamecall) == "function" then
        pcall(Exec.hookmetamethod, game, "__namecall", SpyEngine.OldNamecall)
        SpyEngine.NamecallHooked = false; SpyEngine.OldNamecall = nil
    end
    if Exec.setcallbackvalue then
        for i = #SpyEngine.CallbackHooks, 1, -1 do
            local h = SpyEngine.CallbackHooks[i]
            if h and h.target and type(h.orig) == "function" then
                pcall(Exec.setcallbackvalue, h.target, "OnClientInvoke", h.orig)
            end
            SpyEngine.CallbackHooks[i] = nil
        end
    end
end

function Spectre.ExecuteCodeString(codeStr)
    local fn, err = loadstring(codeStr)
    if not fn then return false, err end
    return trampoline_call(fn)
end

--═══ 12. SECURITY AUDIT ═══
local SecurityAudit = { Report = {} }
local SUSPICIOUS_REMOTE_PATTERNS = {
    { pattern = "admin", risk = "CRITICAL" }, { pattern = "give", risk = "HIGH" },
    { pattern = "addcash", risk = "HIGH" }, { pattern = "addmoney", risk = "HIGH" },
    { pattern = "setstat", risk = "HIGH" }, { pattern = "damage", risk = "MEDIUM" },
    { pattern = "kill", risk = "CRITICAL" }, { pattern = "kick", risk = "CRITICAL" },
    { pattern = "ban", risk = "CRITICAL" }, { pattern = "execute", risk = "CRITICAL" },
    { pattern = "loadstring", risk = "CRITICAL" }, { pattern = "cmd", risk = "HIGH" },
    { pattern = "rank", risk = "HIGH" }, { pattern = "teleport", risk = "MEDIUM" },
    { pattern = "bypass", risk = "HIGH" },
}
local SUSPICIOUS_INSTANCE_NAMES = {
    "vaccine", "virus", "infect", "backdoor", "ro-sync", "rosync",
    "guest_talking", "anti-lag", "antilag", "d00m", "c00lkidd",
    "hax", "exploit", "serverside", "ss_exec",
}

function SecurityAudit.RunFullScan()
    local vulns, backdoors, affectedSet = {}, {}, {}
    local totalRemotes, exposedRemotes, suspiciousCount = 0, 0, 0
    local function addAffected(p, cat, det)
        if not affectedSet[p] then affectedSet[p] = { Path = p, Category = cat, Details = det }
        else affectedSet[p].Details = affectedSet[p].Details .. " | " .. det end
    end
    for _, inst in ipairs(game:GetDescendants()) do
        if inst:IsA("RemoteEvent") or inst:IsA("RemoteFunction") or inst:IsA("UnreliableRemoteEvent") then
            totalRemotes += 1
            local fn = inst:GetFullName()
            local ln = inst.Name:lower()
            local exposed, reason, risk = false, nil, "LOW"
            if inst:IsDescendantOf(game:GetService("ReplicatedStorage")) or inst:IsDescendantOf(Workspace) then
                exposed = true
            end
            for _, pat in ipairs(SUSPICIOUS_REMOTE_PATTERNS) do
                if ln:find(pat.pattern, 1, true) then
                    suspiciousCount += 1
                    exposed = true; risk = pat.risk
                    reason = "Nama cocok pola: " .. pat.pattern
                    break
                end
            end
            local lg = Spectre.Logs[GetDebugId(inst)]
            if lg and lg.Count > 0 then
                exposed = true
                if not reason then reason = string.format("%d panggilan tercatat", lg.Count); risk = "MEDIUM" end
            end
            if exposed then
                exposedRemotes += 1
                if reason then
                    table.insert(vulns, { Risk = risk, Name = inst.Name, ClassName = inst.ClassName, Path = fn, Reason = reason })
                    addAffected(fn, "Remote Surface (" .. risk .. ")", reason)
                else
                    addAffected(fn, "Exposed Remote Surface", "Terlihat dari klien")
                end
            end
        end
    end
    for _, inst in ipairs(game:GetDescendants()) do
        local nl = inst.Name:lower()
        for _, bad in ipairs(SUSPICIOUS_INSTANCE_NAMES) do
            if nl:find(bad, 1, true) then
                local fp = inst:GetFullName()
                table.insert(backdoors, {
                    Severity = "HIGH", Type = "Suspicious Instance", Name = inst.Name,
                    ClassName = inst.ClassName, Path = fp, Detail = "Cocok: " .. bad,
                })
                addAffected(fp, "Suspicious File", bad)
                break
            end
        end
    end
    local affectedList = {}
    for _, v in pairs(affectedSet) do table.insert(affectedList, v) end
    table.sort(affectedList, function(a, b) return a.Path < b.Path end)
    local pctE, pctS = 0, 0
    if totalRemotes > 0 then
        pctE = math.clamp(math.floor((exposedRemotes / totalRemotes) * 100 + 0.5), 0, 100)
        pctS = math.clamp(math.floor((suspiciousCount / totalRemotes) * 100 + 0.5), 0, 100)
    end
    SecurityAudit.Report = {
        ManipulablePercent = pctE, ExposurePercent = pctE, SuspiciousPercent = pctS,
        TotalSurface = totalRemotes, ExposedSurface = exposedRemotes, SuspiciousSurface = suspiciousCount,
        Vulnerabilities = vulns, BackdoorFindings = backdoors, AffectedPaths = affectedList,
        LastScanTime = os.date("%H:%M:%S"),
        Disclaimer = "Persentase = keterpaparan permukaan remote ke klien, BUKAN jaminan kerentanan.",
    }
    return SecurityAudit.Report
end
Spectre.Modules.SecurityAudit = SecurityAudit

--═══ 13. FORWARD DECL UI ═══
local ScreenGui, ActiveHighlight

--═══ 14. UNLOAD ═══
function Spectre.Unload()
    if not Spectre.Running then return end
    Spectre.Running = false
    Scheduler.Active = false
    pcall(SpyEngine.CleanupHooks)
    for _, conn in ipairs(Spectre.Connections) do
        pcall(function() conn:Disconnect() end)
    end
    table.clear(Spectre.Connections)
    pcall(cleanupThreads)
    pcall(Storage.SaveSettings)
    if ScreenGui and ScreenGui.Parent then pcall(function() ScreenGui:Destroy() end) end
    if ActiveHighlight and ActiveHighlight.Parent then pcall(function() ActiveHighlight:Destroy() end) end
    table.clear(Spectre.Threads)
    table.clear(Spectre.Logs)
    table.clear(Spectre.LogOrder)
    table.clear(Spectre.State.RateCounters)
    if _ENV_ROOT.__SPECTRE_SPY_INSTANCE == Spectre then
        _ENV_ROOT.__SPECTRE_SPY_INSTANCE = nil
    end
    warn("[SPECTRE-SPY] Unloaded bersih.")
end

--═══ 15. GUI PARENT ═══
local function getGuiCandidates()
    local list, seen = {}, {}
    local function add(inst)
        if typeof(inst) == "Instance" and not seen[inst] then
            seen[inst] = true
            table.insert(list, inst)
        end
    end
    if Exec.gethui then
        local ok, hui = pcall(Exec.gethui)
        if ok and typeof(hui) == "Instance" then
            if hui:IsA("ScreenGui") then
                if hui.Parent then add(hui.Parent) end
                add(hui)
            else
                add(hui)
            end
        end
    end
    if typeof(CoreGui) == "Instance" then add(CoreGui) end
    if LP then
        local pg = LP:FindFirstChildOfClass("PlayerGui")
        if not pg then
            local ok, p = pcall(function() return LP:WaitForChild("PlayerGui", 5) end)
            if ok then pg = p end
        end
        if pg then add(pg) end
    end
    return list
end

local candidates = getGuiCandidates()
warn("[BOOT] GUI candidates checked: " .. tostring(#candidates))
if #candidates == 0 then
    warn("[SPECTRE-SPY] Tidak ada GUI parent yang tersedia. Unload.")
    Spectre.Unload()
    return Spectre
end

local guiFailures = {}
for _, parent in ipairs(candidates) do
    local label = "?"
    pcall(function() label = parent:GetFullName() end)

    local existing = parent:FindFirstChild("SpectreSpy_UI")
    if existing then pcall(function() existing:Destroy() end) end

    local gui = Instance.new("ScreenGui")
    gui.Name = "SpectreSpy_UI"
    gui.ResetOnSpawn = false
    gui.IgnoreGuiInset = true
    gui.DisplayOrder = 999999
    gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

    local ok, err = pcall(function() gui.Parent = parent end)
    if ok and gui.Parent == parent then
        ScreenGui = gui
        warn("[SPECTRE-SPY] GUI dipasang di: " .. label)
        break
    else
        local reason = (ok and "silent-fail (Parent ~= target)") or tostring(err)
        table.insert(guiFailures, string.format("  - %s: %s", label, reason))
        pcall(function() gui:Destroy() end)
    end
end

if not ScreenGui then
    warn("[SPECTRE-SPY] Gagal memasang GUI di semua kandidat:")
    for _, f in ipairs(guiFailures) do warn(f) end
    warn("[SPECTRE-SPY] Kandidat dicoba:", tostring(#candidates))
    warn("[SPECTRE-SPY] gethui didukung:", tostring(type(Exec.gethui) == "function"))
    warn("[SPECTRE-SPY] CoreGui tipe:", typeof(CoreGui))
    warn("[SPECTRE-SPY] LocalPlayer tipe:", typeof(LP))
    Spectre.Unload()
    return Spectre
end
warn("[BOOT] ScreenGui created")

--═══ 16. UI BUILD ═══
local ToastHolder = Instance.new("Frame")
ToastHolder.Size = UDim2.new(0, 260, 0, 220)
ToastHolder.Position = UDim2.new(1, -276, 1, -236)
ToastHolder.BackgroundTransparency = 1
ToastHolder.ZIndex = 100
ToastHolder.Parent = ScreenGui
local TL = Instance.new("UIListLayout", ToastHolder)
TL.VerticalAlignment = Enum.VerticalAlignment.Bottom
TL.Padding = UDim.new(0, 6)

local function SonnerNotify(t1, t2)
    if not Spectre.Running or not ScreenGui or not ScreenGui.Parent then return end
    local c = Instance.new("Frame")
    c.Size = UDim2.new(1, 0, 0, 48)
    c.BackgroundColor3 = Color3.fromRGB(24, 22, 34)
    c.BorderSizePixel = 0; c.ZIndex = 101; c.Parent = ToastHolder
    Instance.new("UICorner", c).CornerRadius = UDim.new(0, 8)
    local st = Instance.new("UIStroke", c)
    st.Color = Color3.fromRGB(115, 85, 190); st.Thickness = 1
    local a = Instance.new("TextLabel")
    a.Size = UDim2.new(1, -16, 0, 18); a.Position = UDim2.new(0, 8, 0, 4)
    a.BackgroundTransparency = 1; a.Text = tostring(t1)
    a.TextColor3 = Color3.fromRGB(215, 190, 255)
    a.Font = Enum.Font.GothamBold; a.TextSize = 12
    a.TextXAlignment = Enum.TextXAlignment.Left
    a.ZIndex = 102; a.Parent = c
    local b = Instance.new("TextLabel")
    b.Size = UDim2.new(1, -16, 0, 18); b.Position = UDim2.new(0, 8, 0, 23)
    b.BackgroundTransparency = 1; b.Text = tostring(t2)
    b.TextColor3 = Color3.fromRGB(185, 180, 200)
    b.Font = Enum.Font.Gotham; b.TextSize = 11
    b.TextXAlignment = Enum.TextXAlignment.Left
    b.TextTruncate = Enum.TextTruncate.AtEnd
    b.ZIndex = 102; b.Parent = c
    Scheduler.Delay(3.0, function()
        if c and c.Parent then pcall(function() c:Destroy() end) end
    end)
end

ActiveHighlight = Instance.new("Highlight")
ActiveHighlight.FillColor = Color3.fromRGB(160, 100, 255)
ActiveHighlight.OutlineColor = Color3.fromRGB(255, 255, 255)
ActiveHighlight.FillTransparency = 0.5
ActiveHighlight.Parent = Workspace

local Pages, TabButtons = {}, {}

local vp = (Workspace.CurrentCamera and Workspace.CurrentCamera.ViewportSize) or Vector2.new(1024, 768)
local initW = math.clamp(math.floor(vp.X * 0.62), 480, 680)
local initH = math.clamp(math.floor(vp.Y * 0.64), 340, 440)

local MainFrame = Instance.new("Frame")
MainFrame.Size = UDim2.new(0, initW, 0, initH)
MainFrame.Position = UDim2.new(0.5, -math.floor(initW / 2), 0.5, -math.floor(initH / 2))
MainFrame.BackgroundColor3 = Color3.fromRGB(18, 17, 26)
MainFrame.BorderSizePixel = 0; MainFrame.Active = true; MainFrame.ZIndex = 10
MainFrame.Parent = ScreenGui
Instance.new("UICorner", MainFrame).CornerRadius = UDim.new(0, 10)
local ms = Instance.new("UIStroke", MainFrame)
ms.Color = Color3.fromRGB(95, 70, 160); ms.Thickness = 1.5

local TopBar = Instance.new("Frame")
TopBar.Size = UDim2.new(1, 0, 0, 36)
TopBar.BackgroundColor3 = Color3.fromRGB(28, 25, 42)
TopBar.BorderSizePixel = 0; TopBar.Active = true; TopBar.ZIndex = 11
TopBar.Parent = MainFrame
Instance.new("UICorner", TopBar).CornerRadius = UDim.new(0, 10)

local BrandLbl = Instance.new("TextLabel")
BrandLbl.Size = UDim2.new(0, 235, 1, 0); BrandLbl.Position = UDim2.new(0, 12, 0, 0)
BrandLbl.BackgroundTransparency = 1
BrandLbl.Text = "SPECTRE-SPY  |  Backend: " .. Spectre.State.SelectedBackend
BrandLbl.TextColor3 = Color3.fromRGB(220, 195, 255)
BrandLbl.Font = Enum.Font.GothamBold; BrandLbl.TextSize = 13
BrandLbl.TextXAlignment = Enum.TextXAlignment.Left
BrandLbl.ZIndex = 12; BrandLbl.Parent = TopBar

local PctBadge = Instance.new("TextButton")
PctBadge.Size = UDim2.new(0, 130, 0, 22); PctBadge.Position = UDim2.new(0, 240, 0, 7)
PctBadge.BackgroundColor3 = Color3.fromRGB(58, 36, 92)
PctBadge.Text = "Terekspos: 0%"
PctBadge.TextColor3 = Color3.fromRGB(255, 210, 130)
PctBadge.Font = Enum.Font.GothamBold; PctBadge.TextSize = 11
PctBadge.BorderSizePixel = 0; PctBadge.ZIndex = 13; PctBadge.Parent = TopBar
Instance.new("UICorner", PctBadge).CornerRadius = UDim.new(0, 6)
PctBadge.Activated:Connect(function()
    for k, p in pairs(Pages) do p.Visible = (k == "Vuln & Audit %") end
    for k, b in pairs(TabButtons) do
        b.BackgroundColor3 = (k == "Vuln & Audit %") and Color3.fromRGB(95, 65, 165) or Color3.fromRGB(32, 28, 46)
    end
end)

local function makeTopBtn(txt, off, bg)
    local b = Instance.new("TextButton")
    b.Size = UDim2.new(0, 26, 0, 24); b.Position = UDim2.new(1, off, 0, 6)
    b.BackgroundColor3 = bg; b.Text = txt; b.TextColor3 = Color3.new(1, 1, 1)
    b.Font = Enum.Font.GothamBold; b.TextSize = 13; b.BorderSizePixel = 0
    b.ZIndex = 13; b.Parent = TopBar
    Instance.new("UICorner", b).CornerRadius = UDim.new(0, 6)
    return b
end
local CloseBtn = makeTopBtn("×", -32, Color3.fromRGB(170, 50, 70))
local MaxBtn = makeTopBtn("□", -62, Color3.fromRGB(65, 55, 95))
local MinBtn = makeTopBtn("−", -92, Color3.fromRGB(65, 55, 95))

local ResizeHandle = Instance.new("TextButton")
ResizeHandle.Size = UDim2.new(0, 18, 0, 18); ResizeHandle.Position = UDim2.new(1, -18, 1, -18)
ResizeHandle.BackgroundColor3 = Color3.fromRGB(85, 65, 140)
ResizeHandle.Text = "◢"; ResizeHandle.TextColor3 = Color3.fromRGB(220, 200, 255)
ResizeHandle.TextSize = 10; ResizeHandle.BorderSizePixel = 0; ResizeHandle.ZIndex = 20
ResizeHandle.Parent = MainFrame
Instance.new("UICorner", ResizeHandle).CornerRadius = UDim.new(0, 4)

do
    local dragging, dragStart, startPos
    TopBar.InputBegan:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
            dragging = true; dragStart = inp.Position; startPos = MainFrame.Position
        end
    end)
    local resizing, resStart, startSize
    ResizeHandle.InputBegan:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
            resizing = true; resStart = inp.Position; startSize = MainFrame.Size
        end
    end)
    local c1 = UserInputService.InputChanged:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseMovement or inp.UserInputType == Enum.UserInputType.Touch then
            if dragging and dragStart then
                local d = inp.Position - dragStart
                MainFrame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X,
                    startPos.Y.Scale, startPos.Y.Offset + d.Y)
            elseif resizing and resStart then
                local d = inp.Position - resStart
                MainFrame.Size = UDim2.new(0, math.max(420, startSize.X.Offset + d.X),
                    0, math.max(280, startSize.Y.Offset + d.Y))
            end
        end
    end)
    local c2 = UserInputService.InputEnded:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
            dragging = false; resizing = false
        end
    end)
    table.insert(Spectre.Connections, c1)
    table.insert(Spectre.Connections, c2)
end

local TabBar = Instance.new("Frame")
TabBar.Size = UDim2.new(1, -16, 0, 28); TabBar.Position = UDim2.new(0, 8, 0, 40)
TabBar.BackgroundTransparency = 1; TabBar.ZIndex = 11; TabBar.Parent = MainFrame
local TBL = Instance.new("UIListLayout", TabBar)
TBL.FillDirection = Enum.FillDirection.Horizontal; TBL.Padding = UDim.new(0, 6)

local ContentArea = Instance.new("Frame")
ContentArea.Size = UDim2.new(1, -16, 1, -76); ContentArea.Position = UDim2.new(0, 8, 0, 72)
ContentArea.BackgroundTransparency = 1; ContentArea.ZIndex = 11; ContentArea.Parent = MainFrame

local function createTab(name)
    local b = Instance.new("TextButton")
    b.Size = UDim2.new(0, 88, 1, 0)
    b.BackgroundColor3 = Color3.fromRGB(32, 28, 46)
    b.Text = name; b.TextColor3 = Color3.fromRGB(210, 200, 230)
    b.Font = Enum.Font.GothamBold; b.TextSize = 11
    b.BorderSizePixel = 0; b.ZIndex = 12; b.Parent = TabBar
    Instance.new("UICorner", b).CornerRadius = UDim.new(0, 6)
    local p = Instance.new("Frame")
    p.Size = UDim2.new(1, 0, 1, 0); p.BackgroundTransparency = 1
    p.Visible = false; p.ZIndex = 11; p.Parent = ContentArea
    Pages[name] = p; TabButtons[name] = b
    b.Activated:Connect(function()
        for k, pg in pairs(Pages) do pg.Visible = (k == name) end
        for k, bt in pairs(TabButtons) do
            bt.BackgroundColor3 = (k == name) and Color3.fromRGB(95, 65, 165) or Color3.fromRGB(32, 28, 46)
        end
    end)
    return p
end

local SpyPage = createTab("Remote Spy")
local AuditPage = createTab("Vuln & Audit %")
local BrowserPage = createTab("Browser & Scan")
local HydroxidePage = createTab("Hydroxide")
local SettingsPage = createTab("Settings")
Pages["Remote Spy"].Visible = true
TabButtons["Remote Spy"].BackgroundColor3 = Color3.fromRGB(95, 65, 165)

--═══ PAGE 1: REMOTE SPY ═══
local RemoteList = Instance.new("ScrollingFrame")
RemoteList.Size = UDim2.new(0.36, -4, 1, 0)
RemoteList.BackgroundColor3 = Color3.fromRGB(24, 22, 34)
RemoteList.BorderSizePixel = 0; RemoteList.ScrollBarThickness = 4
RemoteList.AutomaticCanvasSize = Enum.AutomaticSize.Y
RemoteList.CanvasSize = UDim2.new(0, 0, 0, 0); RemoteList.ZIndex = 12
RemoteList.Parent = SpyPage
Instance.new("UICorner", RemoteList).CornerRadius = UDim.new(0, 8)
local RLL = Instance.new("UIListLayout", RemoteList); RLL.Padding = UDim.new(0, 4)

local RightPane = Instance.new("Frame")
RightPane.Size = UDim2.new(0.64, -4, 1, 0); RightPane.Position = UDim2.new(0.36, 4, 0, 0)
RightPane.BackgroundColor3 = Color3.fromRGB(24, 22, 34)
RightPane.BorderSizePixel = 0; RightPane.ZIndex = 12; RightPane.Parent = SpyPage
Instance.new("UICorner", RightPane).CornerRadius = UDim.new(0, 8)

local CodeScroll = Instance.new("ScrollingFrame")
CodeScroll.Size = UDim2.new(1, -12, 1, -86); CodeScroll.Position = UDim2.new(0, 6, 0, 6)
CodeScroll.BackgroundColor3 = Color3.fromRGB(14, 13, 20)
CodeScroll.BorderSizePixel = 0; CodeScroll.ScrollBarThickness = 4
CodeScroll.AutomaticCanvasSize = Enum.AutomaticSize.XY
CodeScroll.CanvasSize = UDim2.new(0, 0, 0, 0); CodeScroll.ZIndex = 13
CodeScroll.Parent = RightPane
Instance.new("UICorner", CodeScroll).CornerRadius = UDim.new(0, 6)

local CodeBox = Instance.new("TextBox")
CodeBox.Size = UDim2.new(1, -10, 1, -10); CodeBox.Position = UDim2.new(0, 5, 0, 5)
CodeBox.BackgroundTransparency = 1
CodeBox.Text = "-- Pilih remote di sebelah kiri..."
CodeBox.TextColor3 = Color3.fromRGB(190, 235, 195)
CodeBox.Font = Enum.Font.Code; CodeBox.TextSize = 11
CodeBox.TextXAlignment = Enum.TextXAlignment.Left
CodeBox.TextYAlignment = Enum.TextYAlignment.Top
CodeBox.MultiLine = true; CodeBox.ClearTextOnFocus = false
CodeBox.TextEditable = true; CodeBox.ZIndex = 14; CodeBox.Parent = CodeScroll

local ActionGrid = Instance.new("Frame")
ActionGrid.Size = UDim2.new(1, -12, 0, 72); ActionGrid.Position = UDim2.new(0, 6, 1, -76)
ActionGrid.BackgroundTransparency = 1; ActionGrid.ZIndex = 13; ActionGrid.Parent = RightPane
local AGL = Instance.new("UIGridLayout", ActionGrid)
AGL.CellSize = UDim2.new(0.24, 0, 0, 21); AGL.CellPadding = UDim2.new(0.013, 0, 0, 4)

local RemoteButtons = {}

local function addActionBtn(label, cb)
    local b = Instance.new("TextButton")
    b.BackgroundColor3 = Color3.fromRGB(45, 38, 68)
    b.Text = label; b.TextColor3 = Color3.fromRGB(235, 230, 250)
    b.Font = Enum.Font.GothamBold; b.TextSize = 10
    b.BorderSizePixel = 0; b.ZIndex = 14; b.Parent = ActionGrid
    Instance.new("UICorner", b).CornerRadius = UDim.new(0, 5)
    if type(cb) == "function" then
        b.Activated:Connect(function() pcall(cb, b) end)
    end
    return b
end

addActionBtn("Copy Code", function()
    if Exec.setclipboard then Exec.setclipboard(CodeBox.Text); SonnerNotify("Clipboard", "Kode disalin!") end
end)
addActionBtn("Copy Path", function()
    local e = Spectre.State.SelectedRemote
    if e and Exec.setclipboard then
        Exec.setclipboard(DataToCode.GetInstancePath(e.Remote))
        SonnerNotify("Clipboard", "Path disalin!")
    end
end)
addActionBtn("Run Code", function()
    local ok, err = Spectre.ExecuteCodeString(CodeBox.Text)
    SonnerNotify(ok and "Executed" or "Error", ok and "Berhasil" or tostring(err))
end)
addActionBtn("Decompile", function()
    local c = Spectre.State.SelectedCall
    if c and c.CallingScript and Exec.decompile then
        local ok, src = pcall(Exec.decompile, c.CallingScript)
        if ok and src then CodeBox.Text = src; SonnerNotify("Decompile", "Selesai") end
    else SonnerNotify("Decompile", "Tidak tersedia") end
end)
addActionBtn("Copy Return", function()
    local c = Spectre.State.SelectedCall
    if c and c.Return and Exec.setclipboard then
        Exec.setclipboard(DataToCode.Convert(c.Return))
        SonnerNotify("Clipboard", "Return disalin!")
    end
end)
addActionBtn("Block/Unblock", function()
    local e = Spectre.State.SelectedRemote
    if e then
        e.Blocked = not e.Blocked
        Spectre.State.BlockList[e.Key] = e.Blocked or nil
        SonnerNotify("Blocklist", e.Name .. (e.Blocked and " DIBLOKIR" or " DIBUKA"))
    end
end)
addActionBtn("Ignore", function()
    local e = Spectre.State.SelectedRemote
    if e then
        Spectre.State.IgnoreList[e.Key] = true
        SonnerNotify("Ignorelist", e.Name .. " diabaikan")
    end
end)
addActionBtn(Spectre.State.LogClientEvents and "Client: ON" or "Client: OFF", function(b)
    Spectre.State.LogClientEvents = not Spectre.State.LogClientEvents
    b.Text = Spectre.State.LogClientEvents and "Client: ON" or "Client: OFF"
end)

local clearLogsBtn = addActionBtn("Clear Logs", nil)
clearLogsBtn.Activated:Connect(function()
    table.clear(Spectre.Logs); table.clear(Spectre.LogOrder)
    for _, ch in ipairs(RemoteList:GetChildren()) do
        if ch:IsA("TextButton") then ch:Destroy() end
    end
    table.clear(RemoteButtons)
    Spectre.State.SelectedRemote = nil
    Spectre.State.SelectedCall = nil
    CodeBox.Text = "-- Logs dibersihkan."
end)

addActionBtn("Highlight", function()
    local e = Spectre.State.SelectedRemote
    if e and e.Remote then
        local p = e.Remote.Parent
        if typeof(p) == "Instance" and (p:IsA("BasePart") or p:IsA("Model")) then
            ActiveHighlight.Adornee = p
            SonnerNotify("Highlight", "Adornee: " .. p.Name)
        else
            ActiveHighlight.Adornee = nil
        end
    end
end)

local function updateRemoteSidebar(entry, latestCall)
    if not Spectre.Running then return end
    local btn = RemoteButtons[entry.Key]
    if not btn or not btn.Parent then
        btn = Instance.new("TextButton")
        btn.Size = UDim2.new(1, -6, 0, 32)
        btn.BackgroundColor3 = entry.ClassName == "RemoteFunction"
            and Color3.fromRGB(55, 42, 85) or Color3.fromRGB(36, 46, 72)
        btn.TextColor3 = Color3.fromRGB(240, 240, 255)
        btn.Font = Enum.Font.Gotham; btn.TextSize = 11
        btn.TextXAlignment = Enum.TextXAlignment.Left
        btn.BorderSizePixel = 0; btn.ZIndex = 13; btn.Parent = RemoteList
        Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 6)
        local pad = Instance.new("UIPadding", btn); pad.PaddingLeft = UDim.new(0, 8)
        btn.Activated:Connect(function()
            Spectre.State.SelectedRemote = entry
            local call = entry.Calls[#entry.Calls]
            Spectre.State.SelectedCall = call
            if call then
                CodeBox.Text = CodeGen:BuildCallCode(entry.Remote, call.Method, call.Args,
                    { isIncoming = call.IsIncoming })
            end
        end)
        RemoteButtons[entry.Key] = btn
    end
    btn.Text = string.format("[%d] %s", entry.Count, entry.Name)
    if Spectre.State.SelectedRemote == entry and latestCall then
        Spectre.State.SelectedCall = latestCall
        CodeBox.Text = CodeGen:BuildCallCode(entry.Remote, latestCall.Method, latestCall.Args,
            { isIncoming = latestCall.IsIncoming })
    end
end

Communicator.Connect("RemoteLogged", function(entry, rec) updateRemoteSidebar(entry, rec) end)
Communicator.Connect("RemoteEvicted", function(k)
    local b = RemoteButtons[k]
    if b and b.Parent then b:Destroy() end
    RemoteButtons[k] = nil
end)
Communicator.Connect("BackendChanged", function(backend)
    if BrandLbl and BrandLbl.Parent then
        BrandLbl.Text = "SPECTRE-SPY  |  Backend: " .. tostring(backend)
    end
end)

--═══ PAGE 2: AUDIT ═══
do
    local SC = Instance.new("Frame")
    SC.Size = UDim2.new(1, 0, 0, 72); SC.BackgroundColor3 = Color3.fromRGB(26, 23, 38)
    SC.BorderSizePixel = 0; SC.ZIndex = 12; SC.Parent = AuditPage
    Instance.new("UICorner", SC).CornerRadius = UDim.new(0, 8)
    local ss = Instance.new("UIStroke", SC)
    ss.Color = Color3.fromRGB(110, 75, 175); ss.Thickness = 1

    local PT = Instance.new("TextLabel")
    PT.Size = UDim2.new(0.68, -12, 0, 22); PT.Position = UDim2.new(0, 10, 0, 6)
    PT.BackgroundTransparency = 1
    PT.Text = "Permukaan Remote Terekspos: 0% (BUKAN ukuran keamanan)"
    PT.TextColor3 = Color3.fromRGB(245, 215, 135)
    PT.Font = Enum.Font.GothamBold; PT.TextSize = 11
    PT.TextXAlignment = Enum.TextXAlignment.Left
    PT.ZIndex = 13; PT.Parent = SC

    local Sub = Instance.new("TextLabel")
    Sub.Size = UDim2.new(0.68, -12, 0, 16); Sub.Position = UDim2.new(0, 10, 0, 28)
    Sub.BackgroundTransparency = 1
    Sub.Text = "Vuln: 0 | Mencurigakan: 0% | Terdampak: 0"
    Sub.TextColor3 = Color3.fromRGB(190, 185, 215)
    Sub.Font = Enum.Font.Gotham; Sub.TextSize = 10
    Sub.TextXAlignment = Enum.TextXAlignment.Left
    Sub.ZIndex = 13; Sub.Parent = SC

    local BG = Instance.new("Frame")
    BG.Size = UDim2.new(0.68, -12, 0, 10); BG.Position = UDim2.new(0, 10, 0, 48)
    BG.BackgroundColor3 = Color3.fromRGB(16, 15, 24)
    BG.BorderSizePixel = 0; BG.ZIndex = 13; BG.Parent = SC
    Instance.new("UICorner", BG).CornerRadius = UDim.new(0, 5)
    local Fill = Instance.new("Frame")
    Fill.Size = UDim2.new(0, 0, 1, 0); Fill.BackgroundColor3 = Color3.fromRGB(235, 95, 95)
    Fill.BorderSizePixel = 0; Fill.ZIndex = 14; Fill.Parent = BG
    Instance.new("UICorner", Fill).CornerRadius = UDim.new(0, 5)

    local RB = Instance.new("TextButton")
    RB.Size = UDim2.new(0.30, -10, 0, 24); RB.Position = UDim2.new(0.70, 0, 0, 8)
    RB.BackgroundColor3 = Color3.fromRGB(95, 65, 165); RB.Text = "Scan Ulang"
    RB.TextColor3 = Color3.new(1, 1, 1); RB.Font = Enum.Font.GothamBold
    RB.TextSize = 10; RB.BorderSizePixel = 0; RB.ZIndex = 13; RB.Parent = SC
    Instance.new("UICorner", RB).CornerRadius = UDim.new(0, 6)

    local CB = Instance.new("TextButton")
    CB.Size = UDim2.new(0.30, -10, 0, 24); CB.Position = UDim2.new(0.70, 0, 0, 40)
    CB.BackgroundColor3 = Color3.fromRGB(45, 40, 68); CB.Text = "Copy Laporan"
    CB.TextColor3 = Color3.fromRGB(230, 225, 250); CB.Font = Enum.Font.GothamBold
    CB.TextSize = 10; CB.BorderSizePixel = 0; CB.ZIndex = 13; CB.Parent = SC
    Instance.new("UICorner", CB).CornerRadius = UDim.new(0, 6)

    local SubRow = Instance.new("Frame")
    SubRow.Size = UDim2.new(1, 0, 0, 24); SubRow.Position = UDim2.new(0, 0, 0, 78)
    SubRow.BackgroundTransparency = 1; SubRow.ZIndex = 12; SubRow.Parent = AuditPage
    local SRL = Instance.new("UIListLayout", SubRow)
    SRL.FillDirection = Enum.FillDirection.Horizontal; SRL.Padding = UDim.new(0, 6)

    local AList = Instance.new("ScrollingFrame")
    AList.Size = UDim2.new(1, 0, 1, -108); AList.Position = UDim2.new(0, 0, 0, 108)
    AList.BackgroundColor3 = Color3.fromRGB(20, 18, 30); AList.BorderSizePixel = 0
    AList.ScrollBarThickness = 4
    AList.AutomaticCanvasSize = Enum.AutomaticSize.Y
    AList.CanvasSize = UDim2.new(0, 0, 0, 0); AList.ZIndex = 12; AList.Parent = AuditPage
    Instance.new("UICorner", AList).CornerRadius = UDim.new(0, 8)
    local ALL = Instance.new("UIListLayout", AList); ALL.Padding = UDim.new(0, 5)

    local currentView = "Vulns"
    local subBtns = {}

    local function renderItems()
        for _, ch in ipairs(AList:GetChildren()) do
            if ch:IsA("Frame") or ch:IsA("TextButton") then ch:Destroy() end
        end
        local rep = SecurityAudit.Report
        local rows = {}
        if currentView == "Vulns" then
            for _, v in ipairs(rep.Vulnerabilities or {}) do
                table.insert(rows, {
                    badge = "[" .. v.Risk .. "]",
                    color = v.Risk == "CRITICAL" and Color3.fromRGB(165, 45, 65)
                        or (v.Risk == "HIGH" and Color3.fromRGB(175, 95, 40)
                        or Color3.fromRGB(65, 85, 145)),
                    title = string.format("%s (%s) — %s", v.Name, v.ClassName, v.Path),
                    desc = v.Reason, copy = v.Path,
                })
            end
        elseif currentView == "Affected" then
            for _, a in ipairs(rep.AffectedPaths or {}) do
                table.insert(rows, {
                    badge = "[TERDAMPAK]", color = Color3.fromRGB(90, 65, 155),
                    title = string.format("%s  |  %s", a.Category, a.Path),
                    desc = a.Details, copy = a.Path,
                })
            end
        end
        if #rows == 0 then
            local empty = Instance.new("TextButton")
            empty.Size = UDim2.new(1, -8, 0, 34)
            empty.BackgroundColor3 = Color3.fromRGB(30, 28, 44)
            empty.Text = "  Tidak ada temuan (" .. (rep.LastScanTime or "belum scan") .. ")"
            empty.TextColor3 = Color3.fromRGB(170, 170, 195)
            empty.Font = Enum.Font.Gotham; empty.TextSize = 11
            empty.TextXAlignment = Enum.TextXAlignment.Left
            empty.BorderSizePixel = 0; empty.ZIndex = 13; empty.Parent = AList
            Instance.new("UICorner", empty).CornerRadius = UDim.new(0, 6)
            return
        end
        for _, r in ipairs(rows) do
            local it = Instance.new("TextButton")
            it.Size = UDim2.new(1, -8, 0, 44)
            it.BackgroundColor3 = Color3.fromRGB(30, 27, 44)
            it.Text = ""; it.BorderSizePixel = 0; it.ZIndex = 13; it.Parent = AList
            Instance.new("UICorner", it).CornerRadius = UDim.new(0, 6)
            local tag = Instance.new("TextLabel")
            tag.Size = UDim2.new(0, 125, 0, 18); tag.Position = UDim2.new(0, 8, 0, 4)
            tag.BackgroundColor3 = r.color; tag.Text = r.badge
            tag.TextColor3 = Color3.new(1, 1, 1); tag.Font = Enum.Font.GothamBold
            tag.TextSize = 9; tag.BorderSizePixel = 0; tag.ZIndex = 14; tag.Parent = it
            Instance.new("UICorner", tag).CornerRadius = UDim.new(0, 4)
            local tl = Instance.new("TextLabel")
            tl.Size = UDim2.new(1, -145, 0, 18); tl.Position = UDim2.new(0, 138, 0, 4)
            tl.BackgroundTransparency = 1; tl.Text = r.title
            tl.TextColor3 = Color3.fromRGB(235, 230, 255); tl.Font = Enum.Font.GothamBold
            tl.TextSize = 10; tl.TextXAlignment = Enum.TextXAlignment.Left
            tl.TextTruncate = Enum.TextTruncate.AtEnd; tl.ZIndex = 14; tl.Parent = it
            local dl = Instance.new("TextLabel")
            dl.Size = UDim2.new(1, -16, 0, 16); dl.Position = UDim2.new(0, 8, 0, 24)
            dl.BackgroundTransparency = 1; dl.Text = r.desc
            dl.TextColor3 = Color3.fromRGB(185, 180, 210); dl.Font = Enum.Font.Gotham
            dl.TextSize = 10; dl.TextXAlignment = Enum.TextXAlignment.Left
            dl.TextTruncate = Enum.TextTruncate.AtEnd; dl.ZIndex = 14; dl.Parent = it
            it.Activated:Connect(function()
                if Exec.setclipboard then
                    Exec.setclipboard(r.copy); SonnerNotify("Path Disalin", r.copy)
                end
            end)
        end
    end

    local function makeSub(key, lbl)
        local b = Instance.new("TextButton")
        b.Size = UDim2.new(0.5, -3, 1, 0)
        b.BackgroundColor3 = (currentView == key)
            and Color3.fromRGB(85, 60, 150) or Color3.fromRGB(32, 28, 46)
        b.Text = lbl; b.TextColor3 = Color3.new(1, 1, 1)
        b.Font = Enum.Font.GothamBold; b.TextSize = 10
        b.BorderSizePixel = 0; b.ZIndex = 13; b.Parent = SubRow
        Instance.new("UICorner", b).CornerRadius = UDim.new(0, 5)
        subBtns[key] = b
        b.Activated:Connect(function()
            currentView = key
            for k, bt in pairs(subBtns) do
                bt.BackgroundColor3 = (k == key)
                    and Color3.fromRGB(85, 60, 150) or Color3.fromRGB(32, 28, 46)
            end
            renderItems()
        end)
        return b
    end
    local bV = makeSub("Vulns", "1. Pola Mencurigakan (0)")
    local bA = makeSub("Affected", "2. Bagian Terdampak (0)")

    RB.Activated:Connect(function()
        local rep = SecurityAudit.RunFullScan()
        PctBadge.Text = string.format("Terekspos: %d%%", rep.ExposurePercent or 0)
        PT.Text = string.format("Permukaan Remote Terekspos: %d%% (%d/%d) — BUKAN ukuran keamanan",
            rep.ExposurePercent or 0, rep.ExposedSurface or 0, rep.TotalSurface or 0)
        Sub.Text = string.format("Vuln pola: %d | Mencurigakan: %d%% | Terdampak: %d | Scan: %s",
            #(rep.Vulnerabilities or {}), rep.SuspiciousPercent or 0,
            #(rep.AffectedPaths or {}), rep.LastScanTime or "-")
        local pct = rep.ExposurePercent or 0
        Fill.Size = UDim2.new(pct / 100, 0, 1, 0)
        if pct >= 60 then Fill.BackgroundColor3 = Color3.fromRGB(235, 75, 85)
        elseif pct >= 30 then Fill.BackgroundColor3 = Color3.fromRGB(240, 175, 65)
        else Fill.BackgroundColor3 = Color3.fromRGB(85, 205, 135) end
        bV.Text = string.format("1. Pola Mencurigakan (%d)", #(rep.Vulnerabilities or {}))
        bA.Text = string.format("2. Bagian Terdampak (%d)", #(rep.AffectedPaths or {}))
        renderItems()
        SonnerNotify("Audit", "Scan selesai: " .. pct .. "% terekspos")
    end)
    CB.Activated:Connect(function()
        local rep = SecurityAudit.Report
        local out = {
            "=== SPECTRE-SPY AUDIT REPORT ===",
            "Disclaimer: " .. (rep.Disclaimer or ""),
            string.format("Exposure: %d%% (%d/%d)",
                rep.ExposurePercent or 0, rep.ExposedSurface or 0, rep.TotalSurface or 0),
            string.format("Suspicious: %d%%", rep.SuspiciousPercent or 0),
            string.format("Waktu: %s", rep.LastScanTime or "-"),
            "", "--- VULNS ---"
        }
        for _, v in ipairs(rep.Vulnerabilities or {}) do
            table.insert(out, string.format("[%s] %s -> %s", v.Risk, v.Name, v.Path))
        end
        if Exec.setclipboard then
            Exec.setclipboard(table.concat(out, "\n"))
            SonnerNotify("Audit Report", "Disalin ke clipboard!")
        end
    end)
end

--═══ PAGE 3: BROWSER ═══
do
    local SB = Instance.new("TextBox")
    SB.Size = UDim2.new(0.65, -6, 0, 28)
    SB.BackgroundColor3 = Color3.fromRGB(28, 26, 40)
    SB.PlaceholderText = "Cari Remote..."
    SB.Text = ""; SB.TextColor3 = Color3.new(1, 1, 1)
    SB.Font = Enum.Font.Gotham; SB.TextSize = 11
    SB.BorderSizePixel = 0; SB.ZIndex = 12; SB.Parent = BrowserPage
    Instance.new("UICorner", SB).CornerRadius = UDim.new(0, 6)

    local SMB = Instance.new("TextButton")
    SMB.Size = UDim2.new(0.35, 0, 0, 28); SMB.Position = UDim2.new(0.65, 0, 0, 0)
    SMB.BackgroundColor3 = Color3.fromRGB(80, 58, 145); SMB.Text = "Scan: Remotes"
    SMB.TextColor3 = Color3.new(1, 1, 1); SMB.Font = Enum.Font.GothamBold
    SMB.TextSize = 11; SMB.BorderSizePixel = 0; SMB.ZIndex = 12; SMB.Parent = BrowserPage
    Instance.new("UICorner", SMB).CornerRadius = UDim.new(0, 6)

    local modes = { "Remotes", "Scripts", "Modules" }
    local modeIdx = 1

    local RS = Instance.new("ScrollingFrame")
    RS.Size = UDim2.new(1, 0, 1, -34); RS.Position = UDim2.new(0, 0, 0, 34)
    RS.BackgroundColor3 = Color3.fromRGB(22, 20, 32); RS.BorderSizePixel = 0
    RS.AutomaticCanvasSize = Enum.AutomaticSize.Y
    RS.CanvasSize = UDim2.new(0, 0, 0, 0); RS.ZIndex = 12; RS.Parent = BrowserPage
    Instance.new("UICorner", RS).CornerRadius = UDim.new(0, 8)
    Instance.new("UIListLayout", RS).Padding = UDim.new(0, 4)

    local function run()
        for _, ch in ipairs(RS:GetChildren()) do
            if ch:IsA("TextButton") then ch:Destroy() end
        end
        local q = SB.Text; local m = modes[modeIdx]; local items = {}
        if m == "Remotes" then
            for _, inst in ipairs(game:GetDescendants()) do
                if inst:IsA("RemoteEvent") or inst:IsA("RemoteFunction") or inst:IsA("UnreliableRemoteEvent") then
                    if q == "" or inst.Name:lower():find(q:lower(), 1, true) then
                        table.insert(items, {
                            label = "[Remote] " .. inst:GetFullName(),
                            copy = DataToCode.GetInstancePath(inst),
                        })
                    end
                end
                if #items >= 80 then break end
            end
        elseif m == "Scripts" then
            for _, inst in ipairs(game:GetDescendants()) do
                if (inst:IsA("LocalScript") or inst:IsA("ModuleScript"))
                    and inst.Name:lower():find((q or ""):lower(), 1, true) then
                    table.insert(items, {
                        label = "[Script] " .. inst:GetFullName(),
                        copy = DataToCode.GetInstancePath(inst),
                    })
                end
                if #items >= 80 then break end
            end
        elseif m == "Modules" then
            local list = Exec.getloadedmodules and Exec.getloadedmodules() or {}
            for _, md in ipairs(list) do
                if typeof(md) == "Instance" and md.Name:lower():find((q or ""):lower(), 1, true) then
                    table.insert(items, { label = "[Module] " .. md.Name, copy = DataToCode.GetInstancePath(md) })
                end
                if #items >= 80 then break end
            end
        end
        for _, it in ipairs(items) do
            local row = Instance.new("TextButton")
            row.Size = UDim2.new(1, -6, 0, 26)
            row.BackgroundColor3 = Color3.fromRGB(34, 31, 48)
            row.Text = "  " .. it.label; row.TextColor3 = Color3.fromRGB(225, 220, 245)
            row.Font = Enum.Font.Code; row.TextSize = 10
            row.TextXAlignment = Enum.TextXAlignment.Left
            row.BorderSizePixel = 0; row.ZIndex = 13; row.Parent = RS
            row.Activated:Connect(function()
                if Exec.setclipboard then
                    Exec.setclipboard(it.copy); SonnerNotify("Copied", it.copy)
                end
            end)
        end
    end
    SMB.Activated:Connect(function()
        modeIdx = (modeIdx % #modes) + 1
        SMB.Text = "Scan: " .. modes[modeIdx]
        run()
    end)
    SB.FocusLost:Connect(run)
end

--═══ PAGE 4: HYDROXIDE ═══
do
    local DB = Instance.new("TextBox")
    DB.Size = UDim2.new(1, 0, 1, 0); DB.BackgroundColor3 = Color3.fromRGB(20, 18, 30)
    DB.TextColor3 = Color3.fromRGB(185, 225, 255); DB.Font = Enum.Font.Code
    DB.TextSize = 11; DB.TextXAlignment = Enum.TextXAlignment.Left
    DB.TextYAlignment = Enum.TextYAlignment.Top; DB.MultiLine = true
    DB.TextEditable = false; DB.ClearTextOnFocus = false
    DB.ZIndex = 12; DB.Parent = HydroxidePage
    Instance.new("UICorner", DB).CornerRadius = UDim.new(0, 8)
    local lines = { "=== EXECUTOR CAPABILITY MATRIX ===" }
    for k, ok in pairs(Exec.Capabilities) do
        table.insert(lines, string.format("%-24s : %s", k, ok and "SUPPORTED" or "MISSING"))
    end
    table.insert(lines, ""); table.insert(lines, "=== TASK FALLBACK ===")
    table.insert(lines, "spawn : " .. (type(task) == "table" and type(task.spawn) == "function" and "native" or "fallback"))
    table.insert(lines, "defer : " .. (type(task) == "table" and type(task.defer) == "function" and "native" or "fallback"))
    table.insert(lines, "delay : " .. (type(task) == "table" and type(task.delay) == "function" and "native" or "fallback"))
    table.insert(lines, "wait  : " .. (type(task) == "table" and type(task.wait) == "function" and "native" or "fallback"))
    table.sort(lines)
    DB.Text = table.concat(lines, "\n")
end

--═══ PAGE 5: SETTINGS ═══
do
    local L = Instance.new("UIListLayout", SettingsPage); L.Padding = UDim.new(0, 8)
    local function mk(text, cb)
        local b = Instance.new("TextButton")
        b.Size = UDim2.new(1, 0, 0, 32)
        b.BackgroundColor3 = Color3.fromRGB(38, 34, 56)
        b.Text = text; b.TextColor3 = Color3.new(1, 1, 1)
        b.Font = Enum.Font.GothamBold; b.TextSize = 12
        b.BorderSizePixel = 0; b.ZIndex = 12; b.Parent = SettingsPage
        Instance.new("UICorner", b).CornerRadius = UDim.new(0, 6)
        b.Activated:Connect(function() cb(b) end)
        return b
    end
    mk("Path Mode: " .. Spectre.State.PathMode, function(b)
        local o = { "WaitForChild", "Dot", "FindFirstChild" }
        local i = table.find(o, Spectre.State.PathMode) or 1
        Spectre.State.PathMode = o[(i % #o) + 1]
        b.Text = "Path Mode: " .. Spectre.State.PathMode
    end)
    mk("AutoBlock: " .. (Spectre.State.AutoBlockEnabled and "ON" or "OFF"), function(b)
        Spectre.State.AutoBlockEnabled = not Spectre.State.AutoBlockEnabled
        b.Text = "AutoBlock: " .. (Spectre.State.AutoBlockEnabled and "ON" or "OFF")
    end)
    mk("AutoBlock Threshold: " .. Spectre.State.AutoBlockThreshold, function(b)
        local p = { 30, 60, 120, 240, 500 }
        local i = table.find(p, Spectre.State.AutoBlockThreshold) or 2
        Spectre.State.AutoBlockThreshold = p[(i % #p) + 1]
        b.Text = "AutoBlock Threshold: " .. Spectre.State.AutoBlockThreshold
    end)
    mk("DoNotStackArgs: " .. (Spectre.State.DoNotStackArgs and "ON" or "OFF"), function(b)
        Spectre.State.DoNotStackArgs = not Spectre.State.DoNotStackArgs
        b.Text = "DoNotStackArgs: " .. (Spectre.State.DoNotStackArgs and "ON" or "OFF")
    end)
    mk("Max Remotes: " .. Spectre.State.MaxRemotes, function(b)
        local p = { 100, 200, 400, 800, 1600 }
        local i = table.find(p, Spectre.State.MaxRemotes) or 2
        Spectre.State.MaxRemotes = p[(i % #p) + 1]
        b.Text = "Max Remotes: " .. Spectre.State.MaxRemotes
    end)
    mk("Save Settings", function()
        SonnerNotify("Settings", Storage.SaveSettings() and "Tersimpan" or "Gagal")
    end)
    mk("Load Settings", function()
        SonnerNotify("Settings", Storage.LoadSettings() and "Dimuat" or "Gagal/tidak ada")
    end)
    local TpInput = Instance.new("TextBox")
    TpInput.Size = UDim2.new(1, 0, 0, 32)
    TpInput.BackgroundColor3 = Color3.fromRGB(28, 26, 40)
    TpInput.PlaceholderText = "URL/source script untuk queue_on_teleport..."
    TpInput.Text = ""; TpInput.TextColor3 = Color3.new(1, 1, 1)
    TpInput.Font = Enum.Font.Code; TpInput.TextSize = 10
    TpInput.BorderSizePixel = 0; TpInput.ZIndex = 12; TpInput.Parent = SettingsPage
    Instance.new("UICorner", TpInput).CornerRadius = UDim.new(0, 6)
    mk("Queue Script untuk Teleport", function()
        local url = TpInput.Text
        if not url or url == "" then
            SonnerNotify("Persistence", "Isi URL/script terlebih dahulu.")
            return
        end
        if Exec.queue_on_teleport then
            local ok = pcall(Exec.queue_on_teleport, url)
            SonnerNotify("Persistence", ok and "Dijadwalkan" or "Gagal mengantrekan")
        else
            SonnerNotify("Persistence", "Executor tidak mendukung queue_on_teleport")
        end
    end)
end

warn("[BOOT] UI construction completed")

--═══ WINDOW BUTTON HANDLERS ═══
local minimized = false
MinBtn.Activated:Connect(function()
    minimized = not minimized
    ContentArea.Visible = not minimized
    ResizeHandle.Visible = not minimized
    MainFrame.Size = minimized and UDim2.new(0, initW, 0, 36) or UDim2.new(0, initW, 0, initH)
end)
MaxBtn.Activated:Connect(function()
    local v = (Workspace.CurrentCamera and Workspace.CurrentCamera.ViewportSize) or Vector2.new(1024, 768)
    MainFrame.Size = UDim2.new(0, math.floor(v.X * 0.9), 0, math.floor(v.Y * 0.85))
    MainFrame.Position = UDim2.new(0.05, 0, 0.075, 0)
end)
CloseBtn.Activated:Connect(function()
    if type(Spectre.Unload) == "function" then Spectre.Unload() end
end)

--═══ AUTO-INSTALL HOOKS ═══
Scheduler.Spawn(function()
    Task.wait(0.75)
    if not Spectre.Running then return end
    local ok, err = pcall(SpyEngine.InstallHooks)
    if ok then
        BrandLbl.Text = "SPECTRE-SPY  |  Backend: " .. Spectre.State.SelectedBackend
        SonnerNotify("Spy Engine", "Backend: " .. Spectre.State.SelectedBackend)
    else
        SonnerNotify("Spy Engine", "Gagal: " .. tostring(err))
    end
end)

warn(string.format("[SPECTRE-SPY] v%s loaded — GUI aktif.", Spectre.Version))
return Spectre
