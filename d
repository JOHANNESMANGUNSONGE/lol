--═══════════════════════════════════════════════════════════════════════════════
--  SPECTRE-SPY v1.2 "SAFE DIAGNOSTIC MONOLITH — PATCHED"
--  Perbaikan v1.2:
--   [#1] Forward-declare Pages/TabButtons (fix error PctBadge.Activated)
--   [#2] Auto-invoke SpyEngine.InstallHooks() setelah UI siap
--   [#3] Definisi Spectre.Unload() + handler CloseBtn
--   [#4] Scheduler.Spawn/Delay race-safe (cleanup via task.defer)
--   [#5] GetTextBoundsParams disetel properti wajib
--   [#6] safeGetCallingScript() mencegah string error masuk log
--   [#7] serializeBuffer memakai typeof(buf) == "buffer"
--   [#8] BrandLbl di-update saat BackendChanged
--   [#9] Deteksi array murni di DataToCode.Convert
--  [#10] Highlight di-parent ke Workspace
--  [#11] RemoteButtons stale dibersihkan via RemoteEvicted
--  [#12] RateCounters dipangkas periodik
--  [#13] Client Log label mencerminkan state awal
--═══════════════════════════════════════════════════════════════════════════════

local _ENV_ROOT = getgenv and getgenv() or _G

--══════════════ 0. ANTI-CONFLICT & SINGLETON GUARD ══════════════
if _ENV_ROOT.__SPECTRE_SPY_INSTANCE and type(_ENV_ROOT.__SPECTRE_SPY_INSTANCE.Unload) == "function" then
    pcall(_ENV_ROOT.__SPECTRE_SPY_INSTANCE.Unload)
end

local Spectre = {
    Version = "1.2.0-SafeDiagnostic-Patched",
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

--══════════════ 1. SERVICE RESOLVER & SAFE WRAPPERS ══════════════
local ServiceCache = {}
local __lt = {
    gs = function(name)
        if ServiceCache[name] then return ServiceCache[name] end
        local ok, srv = pcall(function()
            return cloneref and cloneref(game:GetService(name)) or game:GetService(name)
        end)
        if ok and srv then ServiceCache[name] = srv end
        return srv
    end,
    cs = function(name)
        local ok, srv = pcall(game.GetService, game, name)
        return ok and srv or nil
    end,
    cm = function(obj, method, ...)
        if not obj or type(obj[method]) ~= "function" then return nil end
        return obj[method](obj, ...)
    end
}

local Players = __lt.gs("Players")
local Workspace = __lt.gs("Workspace")
local RunService = __lt.gs("RunService")
local UserInputService = __lt.gs("UserInputService")
local HttpService = __lt.gs("HttpService")
local TweenService = __lt.gs("TweenService")
local TextService = __lt.gs("TextService")
local ContentProvider = __lt.gs("ContentProvider")
local CoreGui = __lt.gs("CoreGui")

local LP = Players.LocalPlayer
if not LP then
    Players:GetPropertyChangedSignal("LocalPlayer"):Wait()
    LP = Players.LocalPlayer
end

local function SafePack(...)
    return { n = select("#", ...), ... }
end

local function SafeUnpack(packed, i, j)
    if type(packed) ~= "table" then return end
    return table.unpack(packed, i or 1, j or packed.n or #packed)
end

local function trampoline_call(fn, ...)
    if type(fn) ~= "function" then return false, "not a function" end
    local args = SafePack(...)
    local co = coroutine.create(function()
        return SafePack(pcall(fn, SafeUnpack(args)))
    end)
    local ok, res = coroutine.resume(co)
    if not ok then return false, res end
    return SafeUnpack(res)
end

local function GetDebugId(inst)
    if typeof(inst) ~= "Instance" then return tostring(inst) end
    local ok, id = pcall(function() return inst:GetDebugId() end)
    return ok and id or tostring(inst)
end

-- [FIX #5] GetTextBoundsParams kini menyetel properti wajib
local function GetTextBounds(text, fontSize, font, maxWidth)
    local ok, bounds = pcall(function()
        local params = Instance.new("GetTextBoundsParams")
        params.Text = tostring(text)
        params.Font = font or Enum.Font.Code
        params.Size = fontSize or 14
        params.Width = maxWidth or 1000
        return TextService:GetTextBoundsAsync(params)
    end)
    if ok and bounds then return bounds end
    local ok2, v2 = pcall(function()
        return TextService:GetTextSize(
            tostring(text), fontSize or 14, font or Enum.Font.Code,
            Vector2.new(maxWidth or 1000, 1000))
    end)
    return ok2 and v2 or Vector2.new(#tostring(text) * 7, fontSize or 14)
end

--══════════════ 2. EXECUTOR SUPPORT & COMPATIBILITY LAYER ══════════════
local Exec = {}
do
    local function probe(names)
        for _, n in ipairs(names) do
            local fn = _ENV_ROOT[n] or (syn and syn[n]) or (debug and debug[n])
            if type(fn) == "function" then return fn end
        end
        return nil
    end

    Exec.getgenv = probe({"getgenv"}) or function() return _G end
    Exec.getrenv = probe({"getrenv"}) or function() return _G end
    Exec.getfenv = probe({"getfenv"}) or getfenv
    Exec.setfenv = probe({"setfenv"}) or setfenv
    Exec.getsenv = probe({"getsenv"})
    Exec.getmenv = probe({"getmenv"})
    Exec.getgc = probe({"getgc"})
    Exec.getloadedmodules = probe({"getloadedmodules"})
    Exec.getscriptclosure = probe({"getscriptclosure", "getscriptfunction"})
    Exec.getcallingscript = probe({"getcallingscript"})
    Exec.hookfunction = probe({"hookfunction", "replaceclosure"})
    Exec.hookmetamethod = probe({"hookmetamethod"})
    Exec.getrawmetatable = probe({"getrawmetatable"}) or debug.getmetatable
    Exec.setreadonly = probe({"setreadonly"})
    Exec.newcclosure = probe({"newcclosure"}) or function(f) return f end
    Exec.islclosure = probe({"islclosure"}) or function(f) return type(f) == "function" and debug.info(f, "s") ~= "[C]" end
    Exec.iscclosure = probe({"iscclosure"}) or function(f) return type(f) == "function" and debug.info(f, "s") == "[C]" end
    Exec.isourclosure = probe({"isourclosure", "checkclosure", "isexecutorclosure"}) or function() return false end
    Exec.getprotos = probe({"getprotos"}) or (debug and debug.getprotos)
    Exec.getupvalues = probe({"getupvalues"}) or (debug and debug.getupvalues)
    Exec.getupvalue = probe({"getupvalue"}) or (debug and debug.getupvalue)
    Exec.setupvalue = probe({"setupvalue"}) or (debug and debug.setupvalue)
    Exec.getconstants = probe({"getconstants"}) or (debug and debug.getconstants)
    Exec.getconstant = probe({"getconstant"}) or (debug and debug.getconstant)
    Exec.setconstant = probe({"setconstant"}) or (debug and debug.setconstant)
    Exec.getinfo = probe({"getinfo"}) or (debug and debug.getinfo)
    Exec.getcontext = probe({"getthreadcontext", "get_thread_context"})
    Exec.setcontext = probe({"setthreadcontext", "set_thread_context"})
    Exec.setclipboard = probe({"setclipboard", "toclipboard"})
    Exec.decompile = probe({"decompile"})
    Exec.gethui = probe({"gethui"})
    Exec.cloneref = probe({"cloneref"})
    Exec.queue_on_teleport = probe({"queue_on_teleport"}) or (syn and syn.queue_on_teleport)
    Exec.run_on_actor = probe({"run_on_actor"})
    Exec.create_comm_channel = probe({"create_comm_channel"})
    Exec.writefile = probe({"writefile"})
    Exec.readfile = probe({"readfile"})
    Exec.isfile = probe({"isfile"})
    Exec.isfolder = probe({"isfolder"})
    Exec.makefolder = probe({"makefolder"})
    Exec.appendfile = probe({"appendfile"})
    Exec.oth = _ENV_ROOT.oth or (syn and syn.oth)
    Exec.raknet = _ENV_ROOT.raknet or (syn and syn.raknet)
    Exec.secure_call = (syn and syn.secure_call) or _ENV_ROOT.secure_call

    Exec.Capabilities = {}
    for k, v in pairs(Exec) do
        if k ~= "Capabilities" then
            Exec.Capabilities[k] = (v ~= nil)
        end
    end
end
Spectre.Modules.ExecutorSupport = Exec

local function secureCall(fn, scriptCtx, ...)
    if Exec.secure_call and typeof(scriptCtx) == "Instance" then
        return pcall(Exec.secure_call, fn, scriptCtx, ...)
    end
    return trampoline_call(fn, ...)
end

-- [FIX #6] Helper baru: caller hanya Instance atau nil
local function safeGetCallingScript()
    if not Exec.getcallingscript then return nil end
    local ok, c = pcall(Exec.getcallingscript)
    return (ok and c) or nil
end

local Wax = {
    ImportGlobals = function(env)
        return setmetatable(env or {}, { __index = Exec.getrenv() })
    end,
    ClosureBindings = function(fn, upvals)
        if Exec.setupvalue and type(upvals) == "table" then
            for idx, val in pairs(upvals) do
                pcall(Exec.setupvalue, fn, idx, val)
            end
        end
        return fn
    end
}
Spectre.Modules.Wax = Wax

--══════════════ 3. TASK SCHEDULER (FIXED) ══════════════
local Scheduler = { Active = true }

local function cleanupThreads()
    Scheduler.Active = false
    for i = #Spectre.Threads, 1, -1 do
        local th = Spectre.Threads[i]
        if type(th) == "thread" and coroutine.status(th) ~= "dead" then
            pcall(task.cancel, th)
        end
        Spectre.Threads[i] = nil
    end
end

local function maybeRemoveThread(th)
    local idx = table.find(Spectre.Threads, th)
    if idx then table.remove(Spectre.Threads, idx) end
end

-- [FIX #4] race-safe Spawn
function Scheduler.Spawn(fn, ...)
    if not Spectre.Running or not Scheduler.Active then return nil end
    local args = SafePack(...)
    local th = task.spawn(function()
        if Spectre.Running and Scheduler.Active then
            pcall(fn, SafeUnpack(args))
        end
    end)
    table.insert(Spectre.Threads, th)
    task.defer(function()
        if coroutine.status(th) == "dead" then maybeRemoveThread(th) end
    end)
    return th
end

-- [FIX #4] race-safe Delay
function Scheduler.Delay(sec, fn, ...)
    if not Spectre.Running or not Scheduler.Active then return nil end
    local args = SafePack(...)
    local th = task.delay(sec, function()
        if Spectre.Running and Scheduler.Active then
            pcall(fn, SafeUnpack(args))
        end
    end)
    table.insert(Spectre.Threads, th)
    task.defer(function()
        if coroutine.status(th) == "dead" then maybeRemoveThread(th) end
    end)
    return th
end

local Ratelimiter = {}
function Ratelimiter.New(maxPerSec)
    local bucket = { tokens = maxPerSec, max = maxPerSec, last = os.clock() }
    return function()
        local now = os.clock()
        local elapsed = now - bucket.last
        bucket.last = now
        bucket.tokens = math.min(bucket.max, bucket.tokens + elapsed * bucket.max)
        if bucket.tokens >= 1 then
            bucket.tokens -= 1
            return true
        end
        return false
    end
end

local AssetManager = { Validated = {} }
function AssetManager.Preload(ids)
    if type(ids) ~= "table" then ids = { ids } end
    Scheduler.Spawn(function()
        local ok = pcall(function() ContentProvider:PreloadAsync(ids) end)
        if ok then
            for _, id in ipairs(ids) do
                AssetManager.Validated[tostring(id)] = true
            end
        end
    end)
end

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

--══════════════ 4. PERSISTENCE ══════════════
local MAX_LOG_BUFFER = 500
local ALLOWED_PATH_MODES = {
    WaitForChild = true,
    Dot = true,
    FindFirstChild = true,
}

local Storage = {
    Folder = "Cobalt",
    LogFolder = "Cobalt/Logs",
    ConfigFile = "Cobalt/spectre_settings.json",
    Buffer = {},
    StorageAvailable = true,
}

local function ensureFolders()
    if not (Exec.isfolder and Exec.makefolder) then
        Storage.StorageAvailable = false
        return false
    end
    local ok1 = true
    if not Exec.isfolder(Storage.Folder) then
        ok1 = pcall(Exec.makefolder, Storage.Folder)
    end
    local ok2 = true
    if ok1 and not Exec.isfolder(Storage.LogFolder) then
        ok2 = pcall(Exec.makefolder, Storage.LogFolder)
    end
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
    local writeOk = pcall(Exec.writefile, Storage.ConfigFile, encoded)
    return writeOk == true
end

local function clampNumber(val, defaultVal, minVal, maxVal)
    if type(val) ~= "number" or val ~= val or val == math.huge or val == -math.huge then
        return defaultVal
    end
    return math.clamp(val, minVal, maxVal)
end

local function sanitizeStringMap(tbl)
    if type(tbl) ~= "table" then return nil end
    local clean = {}
    for k, v in pairs(tbl) do
        if type(k) == "string" and v == true then clean[k] = true end
    end
    return clean
end

function Storage.LoadSettings()
    if not (Exec.isfile and Exec.readfile and Exec.isfile(Storage.ConfigFile)) then
        return false
    end
    local ok, raw = pcall(Exec.readfile, Storage.ConfigFile)
    if not ok or type(raw) ~= "string" then return false end
    local ok2, decoded = pcall(HttpService.JSONDecode, HttpService, raw)
    if not ok2 or type(decoded) ~= "table" then return false end

    if type(decoded.PathMode) == "string" and ALLOWED_PATH_MODES[decoded.PathMode] then
        Spectre.State.PathMode = decoded.PathMode
    end
    if type(decoded.LogClientEvents) == "boolean" then
        Spectre.State.LogClientEvents = decoded.LogClientEvents
    end
    if type(decoded.AutoBlockEnabled) == "boolean" then
        Spectre.State.AutoBlockEnabled = decoded.AutoBlockEnabled
    end
    if type(decoded.DoNotStackArgs) == "boolean" then
        Spectre.State.DoNotStackArgs = decoded.DoNotStackArgs
    end
    if decoded.MaxRemotes ~= nil then
        Spectre.State.MaxRemotes = math.floor(clampNumber(decoded.MaxRemotes, Spectre.State.MaxRemotes, 10, 2000))
    end
    if decoded.AutoBlockThreshold ~= nil then
        Spectre.State.AutoBlockThreshold = clampNumber(decoded.AutoBlockThreshold, Spectre.State.AutoBlockThreshold, 1, 1000)
    end
    local cleanBlock = sanitizeStringMap(decoded.BlockList)
    if cleanBlock then Spectre.State.BlockList = cleanBlock end
    local cleanIgnore = sanitizeStringMap(decoded.IgnoreList)
    if cleanIgnore then Spectre.State.IgnoreList = cleanIgnore end
    return true
end

function Storage.QueueLog(line)
    if not Spectre.Running then return end
    if not Exec.writefile then
        Storage.StorageAvailable = false
        return
    end
    if #Storage.Buffer >= MAX_LOG_BUFFER then table.remove(Storage.Buffer, 1) end
    table.insert(Storage.Buffer, os.date("[%H:%M:%S] ") .. tostring(line))
end

Scheduler.Spawn(function()
    local sessionFile = Storage.LogFolder .. "/session_" .. os.date("%Y%m%d_%H%M%S") .. ".log"
    while Spectre.Running and Scheduler.Active do
        task.wait(2.5)

        -- [FIX #12] Prune RateCounters lama
        do
            local nowClock = os.clock()
            for k, rc in pairs(Spectre.State.RateCounters) do
                if type(rc) == "table" and (nowClock - (rc.windowStart or 0)) > 10 then
                    Spectre.State.RateCounters[k] = nil
                end
            end
        end

        if #Storage.Buffer > 0 then
            if Exec.writefile and ensureFolders() then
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
            else
                while #Storage.Buffer > 50 do table.remove(Storage.Buffer, 1) end
            end
        end
    end
end)

function Spectre.EnableTeleportPersistence(scriptUrlOrSource)
    if Exec.queue_on_teleport and type(scriptUrlOrSource) == "string" then
        pcall(Exec.queue_on_teleport, scriptUrlOrSource)
        return true
    end
    return false
end

--══════════════ 5. DATA-TO-CODE ══════════════
local DataToCode = {}
do
    local GlobalFunctionMap = {}
    pcall(function()
        local renv = Exec.getrenv()
        for k, v in pairs(renv) do
            if type(v) == "function" then
                GlobalFunctionMap[v] = tostring(k)
            elseif type(v) == "table" and k ~= "_G" and k ~= "shared" then
                for k2, v2 in pairs(v) do
                    if type(v2) == "function" then
                        GlobalFunctionMap[v2] = tostring(k) .. "." .. tostring(k2)
                    end
                end
            end
        end
    end)

    local function getNilCode(name, className)
        return string.format("getNil(%q, %q)", tostring(name), tostring(className))
    end

    local function getInstancePath(inst, mode)
        if typeof(inst) ~= "Instance" then return "nil" end
        if inst == game then return "game" end
        if inst == Workspace then return "workspace" end

        mode = ALLOWED_PATH_MODES[mode] and mode or Spectre.State.PathMode
        local chain = {}
        local curr = inst
        local isNilParented = true

        while curr and curr ~= game do
            table.insert(chain, 1, curr)
            if curr.Parent == game then
                isNilParented = false
                break
            end
            curr = curr.Parent
        end

        if isNilParented then
            return getNilCode(inst.Name, inst.ClassName)
        end

        local path = "game"
        for i, obj in ipairs(chain) do
            if i == 1 then
                local ok, srv = pcall(game.GetService, game, obj.ClassName)
                if ok and srv == obj then
                    path = string.format("game:GetService(%q)", obj.ClassName)
                    continue
                end
            end
            local name = obj.Name
            local validIdent = name:match("^[%a_][%w_]*$") ~= nil
            if mode == "WaitForChild" then
                path = path .. string.format(":WaitForChild(%q)", name)
            elseif mode == "FindFirstChild" then
                path = path .. string.format(":FindFirstChild(%q)", name)
            else
                if validIdent then
                    path = path .. "." .. name
                else
                    path = path .. string.format("[%q]", name)
                end
            end
        end
        return path
    end
    DataToCode.GetInstancePath = getInstancePath

    local function escapeString(str)
        local out = {}
        for i = 1, #str do
            local b = string.byte(str, i)
            if b == 34 then table.insert(out, '\"')
            elseif b == 92 then table.insert(out, '\\\\')
            elseif b == 10 then table.insert(out, '\\n')
            elseif b == 13 then table.insert(out, '\\r')
            elseif b == 9 then table.insert(out, '\\t')
            elseif b < 32 or b > 126 then
                table.insert(out, string.format("\\%03d", b))
            else
                table.insert(out, string.char(b))
            end
        end
        return '"' .. table.concat(out) .. '"'
    end
    DataToCode.ToUnicode = escapeString

    -- [FIX #7] cek typeof(buf) saja
    local function serializeBuffer(buf)
        if typeof(buf) ~= "buffer" then return "buffer.create(0)" end
        local len = buffer.len(buf)
        if len == 0 then return "buffer.create(0)" end
        local sampleLimit = math.min(len, 64)
        local bytes = {}
        for i = 0, sampleLimit - 1 do
            table.insert(bytes, tostring(buffer.readu8(buf, i)))
        end
        if len <= 64 then
            return string.format("(function() local b = buffer.create(%d); local d = {%s}; for i,v in ipairs(d) do buffer.writeu8(b, i-1, v) end; return b end)()", len, table.concat(bytes, ","))
        end
        return string.format("--[[ TRUNCATED BUFFER: total %d bytes, first %d bytes shown ]] (function() local b = buffer.create(%d); local d = {%s}; for i,v in ipairs(d) do buffer.writeu8(b, i-1, v) end; return b end)()", len, sampleLimit, sampleLimit, table.concat(bytes, ","))
    end

    local function fmtNum(n)
        if n ~= n then return "0/0" end
        if n == math.huge then return "math.huge" end
        if n == -math.huge then return "-math.huge" end
        return tostring(n)
    end

    local Convert

    local function serializeKeypoints(kps, ctor)
        local parts = {}
        for _, kp in ipairs(kps) do table.insert(parts, Convert(kp)) end
        return string.format("%s.new({%s})", ctor, table.concat(parts, ", "))
    end

    local Serializers = {
        ["nil"] = function() return "nil" end,
        ["boolean"] = function(v) return v and "true" or "false" end,
        ["number"] = fmtNum,
        ["string"] = escapeString,
        ["buffer"] = serializeBuffer,
        ["thread"] = function(v) return string.format("nil --[[ %s ]]", tostring(v)) end,
        ["userdata"] = function(v) return string.format("newproxy(true) --[[ %s ]]", tostring(v)) end,
        ["function"] = function(v)
            if GlobalFunctionMap[v] then return GlobalFunctionMap[v] end
            local infoName = debug.info and debug.info(v, "n") or ""
            return string.format("function() end --[[ %s ]]", infoName ~= "" and infoName or tostring(v))
        end,
        ["Axes"] = function(v)
            local a = {}
            for _, axis in ipairs({Enum.Axis.X, Enum.Axis.Y, Enum.Axis.Z}) do
                if v[axis.Name] then table.insert(a, "Enum.Axis." .. axis.Name) end
            end
            return string.format("Axes.new(%s)", table.concat(a, ", "))
        end,
        ["BrickColor"] = function(v) return string.format("BrickColor.new(%q)", v.Name) end,
        ["CFrame"] = function(v)
            local c = {v:GetComponents()}
            local s = {}
            for i = 1, 12 do s[i] = fmtNum(c[i]) end
            return string.format("CFrame.new(%s)", table.concat(s, ", "))
        end,
        ["CatalogSearchParams"] = function() return "CatalogSearchParams.new()" end,
        ["Color3"] = function(v) return string.format("Color3.fromRGB(%d, %d, %d)", math.round(v.R*255), math.round(v.G*255), math.round(v.B*255)) end,
        ["ColorSequence"] = function(v) return serializeKeypoints(v.Keypoints, "ColorSequence") end,
        ["ColorSequenceKeypoint"] = function(v) return string.format("ColorSequenceKeypoint.new(%s, %s)", fmtNum(v.Time), Convert(v.Value)) end,
        ["Content"] = function(v) return string.format("Content.fromUri(%q)", tostring(v.Uri or "")) end,
        ["DateTime"] = function(v) return string.format("DateTime.fromUnixTimestampMillis(%d)", v.UnixTimestampMillis) end,
        ["DockWidgetPluginGuiInfo"] = function(v)
            return string.format("DockWidgetPluginGuiInfo.new(%s, %s, %s, %s, %s, %s, %s)",
                Convert(v.InitialDockState), tostring(v.InitialEnabled), tostring(v.InitialEnabledShouldOverrideRestore),
                fmtNum(v.FloatingXSize), fmtNum(v.FloatingYSize), fmtNum(v.MinWidth), fmtNum(v.MinHeight))
        end,
        ["Enum"] = function(v) return "Enum." .. tostring(v) end,
        ["EnumItem"] = function(v) return string.format("Enum.%s.%s", tostring(v.EnumType), v.Name) end,
        ["Enums"] = function() return "Enum" end,
        ["Faces"] = function(v)
            local f = {}
            for _, face in ipairs(Enum.NormalId:GetEnumItems()) do
                if v[face.Name] then table.insert(f, "Enum.NormalId." .. face.Name) end
            end
            return string.format("Faces.new(%s)", table.concat(f, ", "))
        end,
        ["FloatCurveKey"] = function(v) return string.format("FloatCurveKey.new(%s, %s, %s)", fmtNum(v.Time), fmtNum(v.Value), Convert(v.Interpolation)) end,
        ["Font"] = function(v) return string.format("Font.new(%q, %s, %s)", v.Family, Convert(v.Weight), Convert(v.Style)) end,
        ["Instance"] = function(v) return getInstancePath(v) end,
        ["NumberRange"] = function(v) return string.format("NumberRange.new(%s, %s)", fmtNum(v.Min), fmtNum(v.Max)) end,
        ["NumberSequence"] = function(v) return serializeKeypoints(v.Keypoints, "NumberSequence") end,
        ["NumberSequenceKeypoint"] = function(v) return string.format("NumberSequenceKeypoint.new(%s, %s, %s)", fmtNum(v.Time), fmtNum(v.Value), fmtNum(v.Envelope)) end,
        ["OverlapParams"] = function(v)
            return string.format("(function() local p = OverlapParams.new(); p.FilterType = %s; p.MaxParts = %d; return p end)()", Convert(v.FilterType), v.MaxParts)
        end,
        ["PathWaypoint"] = function(v) return string.format("PathWaypoint.new(%s, %s, %q)", Convert(v.Position), Convert(v.Action), v.Label) end,
        ["PhysicalProperties"] = function(v) return string.format("PhysicalProperties.new(%s, %s, %s, %s, %s)", fmtNum(v.Density), fmtNum(v.Friction), fmtNum(v.Elasticity), fmtNum(v.FrictionWeight), fmtNum(v.ElasticityWeight)) end,
        ["RBXScriptConnection"] = function(v) return string.format("nil --[[ RBXScriptConnection (Connected=%s) ]]", tostring(v.Connected)) end,
        ["RBXScriptSignal"] = function(v) return string.format("nil --[[ %s ]]", tostring(v)) end,
        ["Random"] = function() return "Random.new()" end,
        ["Ray"] = function(v) return string.format("Ray.new(%s, %s)", Convert(v.Origin), Convert(v.Direction)) end,
        ["RaycastParams"] = function(v)
            return string.format("(function() local p = RaycastParams.new(); p.FilterType = %s; p.IgnoreWater = %s; return p end)()", Convert(v.FilterType), tostring(v.IgnoreWater))
        end,
        ["Rect"] = function(v) return string.format("Rect.new(%s, %s, %s, %s)", fmtNum(v.Min.X), fmtNum(v.Min.Y), fmtNum(v.Max.X), fmtNum(v.Max.Y)) end,
        ["Region3"] = function(v)
            local half = v.Size * 0.5
            return string.format("Region3.new(%s, %s)", Convert(v.CFrame.Position - half), Convert(v.CFrame.Position + half))
        end,
        ["Region3int16"] = function(v) return string.format("Region3int16.new(%s, %s)", Convert(v.Min), Convert(v.Max)) end,
        ["RotationCurveKey"] = function(v) return string.format("RotationCurveKey.new(%s, %s, %s)", fmtNum(v.Time), Convert(v.Value), Convert(v.Interpolation)) end,
        ["SharedTable"] = function(v)
            local items = {}
            pcall(function()
                for k, val in v do table.insert(items, string.format("[%s] = %s", Convert(k), Convert(val))) end
            end)
            return string.format("SharedTable.new({%s})", table.concat(items, ", "))
        end,
        ["TweenInfo"] = function(v)
            return string.format("TweenInfo.new(%s, %s, %s, %d, %s, %s)", fmtNum(v.Time), Convert(v.EasingStyle), Convert(v.EasingDirection), v.RepeatCount, tostring(v.Reverses), fmtNum(v.DelayTime))
        end,
        ["UDim"] = function(v) return string.format("UDim.new(%s, %d)", fmtNum(v.Scale), v.Offset) end,
        ["UDim2"] = function(v) return string.format("UDim2.new(%s, %d, %s, %d)", fmtNum(v.X.Scale), v.X.Offset, fmtNum(v.Y.Scale), v.Y.Offset) end,
        ["Vector2"] = function(v) return string.format("Vector2.new(%s, %s)", fmtNum(v.X), fmtNum(v.Y)) end,
        ["Vector2int16"] = function(v) return string.format("Vector2int16.new(%d, %d)", v.X, v.Y) end,
        ["Vector3"] = function(v) return string.format("Vector3.new(%s, %s, %s)", fmtNum(v.X), fmtNum(v.Y), fmtNum(v.Z)) end,
        ["Vector3int16"] = function(v) return string.format("Vector3int16.new(%d, %d, %d)", v.X, v.Y, v.Z) end,
        ["SecurityCapabilities"] = function() return "SecurityCapabilities.new()" end,
        ["PluginDrag"] = function(v) return string.format("PluginDrag.new(%q, %q, %q, %q)", v.Sender or "", v.MimeType or "", v.Data or "", v.MouseIcon or "") end,
        ["CellId"] = function(v) return string.format("nil --[[ CellId: %s ]]", tostring(v)) end,
    }

    -- [FIX #9] deteksi array murni
    Convert = function(val, depth, seen)
        depth = depth or 0
        seen = seen or {}
        local t = typeof(val)

        if t == "table" then
            if seen[val] then return "nil --[[ cyclic table ]]" end
            if depth > 8 then return "{ --[[ max depth ]] }" end
            seen[val] = true

            local pad = string.rep("    ", depth + 1)
            local closePad = string.rep("    ", depth)

            local n = #val
            local isArray = n > 0
            if isArray then
                for k in pairs(val) do
                    if type(k) ~= "number" or k < 1 or k > n or k % 1 ~= 0 then
                        isArray = false
                        break
                    end
                end
            end

            local lines = {}
            if isArray then
                for i = 1, n do
                    table.insert(lines, pad .. Convert(val[i], depth + 1, seen))
                end
            else
                for k, v in pairs(val) do
                    local keyStr
                    if type(k) == "string" and k:match("^[%a_][%w_]*$") then
                        keyStr = k .. " = "
                    else
                        keyStr = "[" .. Convert(k, depth + 1, seen) .. "] = "
                    end
                    table.insert(lines, pad .. keyStr .. Convert(v, depth + 1, seen))
                end
            end

            seen[val] = nil
            if #lines == 0 then return "{}" end
            return "{\n" .. table.concat(lines, ",\n") .. "\n" .. closePad .. "}"
        end

        local handler = Serializers[t]
        if handler then
            local ok, res = pcall(handler, val)
            if ok then return res end
        end
        return string.format("nil --[[ unsupported %s: %s ]]", t, tostring(val))
    end

    DataToCode.Convert = Convert
    DataToCode.ConvertKnown = function(typeName, val)
        local h = Serializers[typeName]
        return h and h(val) or Convert(val)
    end
    DataToCode.v2s = Convert
    DataToCode.t2s = Convert
    DataToCode.f2s = Serializers["function"]
    DataToCode.i2p = getInstancePath
    DataToCode.LuaEncode = Convert
    DataToCode.InstanceSerializer = Serializers["Instance"]
    DataToCode.DataToString = function(v) return Convert(v, 0) end

    DataToCode.Print = function(...)
        local out = {}
        for i = 1, select("#", ...) do out[i] = Convert(select(i, ...)) end
        print("[SPECTRE-DUMP]", table.concat(out, ", "))
    end
    DataToCode.Warn = function(...)
        local out = {}
        for i = 1, select("#", ...) do out[i] = Convert(select(i, ...)) end
        warn("[SPECTRE-DUMP]", table.concat(out, ", "))
    end
end
Spectre.Modules.DataToCode = DataToCode

local CodeGen = {}
function CodeGen:BuildCallCode(remote, method, argsPacked, opts)
    opts = opts or {}
    local path = DataToCode.GetInstancePath(remote, opts.pathMode)
    local argList = {}
    local count = argsPacked and (argsPacked.n or #argsPacked) or 0
    for i = 1, count do
        table.insert(argList, DataToCode.Convert(argsPacked[i]))
    end

    local needsNilHelper = path:find("getNil%(") ~= nil
    for _, a in ipairs(argList) do
        if a:find("getNil%(") then needsNilHelper = true; break end
    end

    local header = ""
    if needsNilHelper then
        header = "local function getNil(name, class)\n    for _, v in next, getnilinstances and getnilinstances() or {} do\n        if v.ClassName == class and v.Name == name then return v end\n    end\nend\n\n"
    end

    local callLine
    if count == 0 then
        callLine = string.format("%s:%s()", path, method or "FireServer")
    elseif count == 1 and not argList[1]:find("\n") then
        callLine = string.format("%s:%s(%s)", path, method or "FireServer", argList[1])
    else
        callLine = string.format("local args = {\n    %s\n}\n%s:%s(unpack(args))", table.concat(argList, ",\n    "), path, method or "FireServer")
    end

    return header .. callLine
end
Spectre.Modules.CodeGen = CodeGen

--══════════════ 6. HYDROXIDE INSPECTOR ══════════════
local Hydroxide = {
    ManagedHooks = {},
    BlockedClosures = {},
    IgnoredClosures = {},
    BlockedArgs = {},
    IgnoredArgs = {},
    CallCounts = {},
}
do
    Hydroxide.Constant = {
        new = function(closure, index, value)
            return { Closure = closure, Index = index, Value = value, Type = typeof(value) }
        end
    }
    Hydroxide.Closure = {
        new = function(fn)
            return {
                Data = fn,
                Name = (debug.info and debug.info(fn, "n")) or "anonymous",
                IsLClosure = Exec.islclosure(fn),
                IsXClosure = Exec.isourclosure(fn),
                Constants = Exec.getconstants and select(2, pcall(Exec.getconstants, fn)) or {},
                Upvalues = Exec.getupvalues and select(2, pcall(Exec.getupvalues, fn)) or {},
                Protos = Exec.getprotos and select(2, pcall(Exec.getprotos, fn)) or {},
            }
        end
    }
    Hydroxide.Module = {
        new = function(inst)
            local env = Exec.getmenv and select(2, pcall(Exec.getmenv, inst)) or nil
            return { Instance = inst, Path = DataToCode.GetInstancePath(inst), Environment = env }
        end
    }
    Hydroxide.Upvalue = {
        new = function(closure, index, value)
            return { Closure = closure, Index = index, Value = value, Type = typeof(value) }
        end
    }

    Hydroxide.Hook = {
        new = function(targetFn, detourFn)
            if not Exec.hookfunction or type(targetFn) ~= "function" then return nil end
            if Hydroxide.ManagedHooks[targetFn] then return Hydroxide.ManagedHooks[targetFn] end
            local orig
            local ok = pcall(function()
                orig = Exec.hookfunction(targetFn, Exec.newcclosure(function(...)
                    if Hydroxide.BlockedClosures[targetFn] then return nil end
                    if Hydroxide.AreArgsBlocked(targetFn, ...) then return nil end
                    Hydroxide.IncrementCalls(targetFn)
                    if not Hydroxide.IgnoredClosures[targetFn] and not Hydroxide.AreArgsIgnored(targetFn, ...) then
                        return detourFn(orig, ...)
                    end
                    return orig(...)
                end))
            end)
            if ok and type(orig) == "function" then
                Hydroxide.ManagedHooks[targetFn] = orig
                return orig
            end
            return nil
        end,
        remove = function(targetFn)
            local orig = Hydroxide.ManagedHooks[targetFn]
            if type(orig) == "function" and Exec.hookfunction then
                local ok = pcall(Exec.hookfunction, targetFn, orig)
                if ok then
                    Hydroxide.ManagedHooks[targetFn] = nil
                    return true
                end
            end
            return false
        end,
        clear = function()
            for fn, orig in pairs(Hydroxide.ManagedHooks) do
                if type(orig) == "function" and Exec.hookfunction then
                    pcall(Exec.hookfunction, fn, orig)
                end
                Hydroxide.ManagedHooks[fn] = nil
            end
        end,
        block = function(fn, state) Hydroxide.BlockedClosures[fn] = (state ~= false) end,
        ignore = function(fn, state) Hydroxide.IgnoredClosures[fn] = (state ~= false) end,
        blockArg = function(fn, idx, val)
            Hydroxide.BlockedArgs[fn] = Hydroxide.BlockedArgs[fn] or {}
            Hydroxide.BlockedArgs[fn][idx] = val
        end,
        ignoreArg = function(fn, idx, val)
            Hydroxide.IgnoredArgs[fn] = Hydroxide.IgnoredArgs[fn] or {}
            Hydroxide.IgnoredArgs[fn][idx] = val
        end,
    }

    function Hydroxide.AreArgsBlocked(fn, ...)
        local rules = Hydroxide.BlockedArgs[fn]
        if not rules then return false end
        local args = SafePack(...)
        for idx, val in pairs(rules) do
            if args[idx] == val then return true end
        end
        return false
    end

    function Hydroxide.AreArgsIgnored(fn, ...)
        local rules = Hydroxide.IgnoredArgs[fn]
        if not rules then return false end
        local args = SafePack(...)
        for idx, val in pairs(rules) do
            if args[idx] == val then return true end
        end
        return false
    end

    function Hydroxide.IncrementCalls(fn)
        Hydroxide.CallCounts[fn] = (Hydroxide.CallCounts[fn] or 0) + 1
    end
    function Hydroxide.DecrementCalls(fn)
        Hydroxide.CallCounts[fn] = math.max(0, (Hydroxide.CallCounts[fn] or 0) - 1)
    end

    function Hydroxide.CompareConstant(a, b)
        if typeof(a) ~= typeof(b) then return false end
        if type(a) == "string" and type(b) == "string" then
            return a:lower():find(b:lower(), 1, true) ~= nil
        end
        return a == b
    end
    function Hydroxide.CompareUpvalue(a, b) return Hydroxide.CompareConstant(a, b) end
    function Hydroxide.CompareTables(t1, t2)
        if t1 == t2 then return true end
        if type(t1) ~= "table" or type(t2) ~= "table" then return false end
        for k, v in pairs(t1) do if t2[k] ~= v then return false end end
        for k, v in pairs(t2) do if t1[k] ~= v then return false end end
        return true
    end

    function Hydroxide.ScanClosures(query)
        local results = {}
        if not Exec.getgc then return results end
        local q = tostring(query):lower()
        for _, obj in ipairs(Exec.getgc(false)) do
            if type(obj) == "function" and Exec.islclosure(obj) and not Exec.isourclosure(obj) then
                local name = (debug.info and debug.info(obj, "n")) or ""
                if name:lower():find(q, 1, true) then
                    table.insert(results, Hydroxide.Closure.new(obj))
                end
            end
        end
        return results
    end

    function Hydroxide.ScanConstants(query)
        local results = {}
        if not (Exec.getgc and Exec.getconstants) then return results end
        for _, obj in ipairs(Exec.getgc(false)) do
            if type(obj) == "function" and Exec.islclosure(obj) and not Exec.isourclosure(obj) then
                local ok, consts = pcall(Exec.getconstants, obj)
                if ok and type(consts) == "table" then
                    for idx, c in pairs(consts) do
                        if Hydroxide.CompareConstant(c, query) then
                            table.insert(results, Hydroxide.Constant.new(obj, idx, c))
                        end
                    end
                end
            end
        end
        return results
    end

    function Hydroxide.ScanUpvalues(query, deepSearch)
        local results = {}
        if not (Exec.getgc and Exec.getupvalues) then return results end
        local function checkTable(tbl, closure, idx, depth)
            if depth > 3 then return end
            for k, v in pairs(tbl) do
                if Hydroxide.CompareUpvalue(k, query) or Hydroxide.CompareUpvalue(v, query) then
                    table.insert(results, Hydroxide.Upvalue.new(closure, idx, tbl))
                    return
                elseif deepSearch and type(v) == "table" then
                    checkTable(v, closure, idx, depth + 1)
                end
            end
        end
        for _, obj in ipairs(Exec.getgc(false)) do
            if type(obj) == "function" and Exec.islclosure(obj) and not Exec.isourclosure(obj) then
                local ok, upvals = pcall(Exec.getupvalues, obj)
                if ok and type(upvals) == "table" then
                    for idx, u in pairs(upvals) do
                        if Hydroxide.CompareUpvalue(u, query) then
                            table.insert(results, Hydroxide.Upvalue.new(obj, idx, u))
                        elseif deepSearch and type(u) == "table" then
                            checkTable(u, obj, idx, 1)
                        end
                    end
                end
            end
        end
        return results
    end

    function Hydroxide.ScanScripts(query)
        local results = {}
        local q = tostring(query):lower()
        for _, inst in ipairs(game:GetDescendants()) do
            if (inst:IsA("LocalScript") or inst:IsA("ModuleScript")) and inst.Name:lower():find(q, 1, true) then
                table.insert(results, inst)
            end
        end
        return results
    end

    function Hydroxide.ScanModules(query)
        local results = {}
        local q = tostring(query):lower()
        local list = Exec.getloadedmodules and Exec.getloadedmodules() or {}
        for _, mod in ipairs(list) do
            if typeof(mod) == "Instance" and mod.Name:lower():find(q, 1, true) then
                table.insert(results, Hydroxide.Module.new(mod))
            end
        end
        return results
    end
end
Spectre.Modules.Hydroxide = Hydroxide

function Spectre.RunOnActors(sourceCode)
    if not Exec.run_on_actor then return 0 end
    local count = 0
    for _, inst in ipairs(game:GetDescendants()) do
        if inst:IsA("Actor") then
            local ok = pcall(Exec.run_on_actor, inst, sourceCode)
            if ok then count += 1 end
        end
    end
    return count
end

--══════════════ 7. DIAGNOSTIC REMOTE MONITOR ══════════════
local SpyEngine = {
    ClientConns = {},
    InstalledBackendHooks = {},
    NamecallHooked = false,
    OldNamecall = nil,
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

    local filterAction = evaluateCallFilters(remote, method, argsPacked)
    if filterAction == "ignore" then return end

    -- [FIX #11] broadcast eviction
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
            Key = key,
            Remote = remote,
            Name = remote.Name,
            ClassName = remote.ClassName,
            Method = method,
            Calls = {},
            Count = 0,
            Blocked = Spectre.State.BlockList[key] == true,
            Ignored = false,
        }
        Spectre.Logs[key] = entry
        table.insert(Spectre.LogOrder, key)
    end

    entry.Count += 1

    if Spectre.State.DoNotStackArgs and #entry.Calls > 0 then
        local last = entry.Calls[#entry.Calls]
        if last.Args.n == argsPacked.n then
            local same = true
            for i = 1, argsPacked.n do
                if last.Args[i] ~= argsPacked[i] then same = false; break end
            end
            if same then
                last.Count = (last.Count or 1) + 1
                last.Timestamp = os.clock()
                Communicator.Fire("RemoteLogged", entry, last)
                return
            end
        end
    end

    local callRecord = {
        Index = entry.Count,
        Method = method,
        Args = argsPacked,
        Return = returnPacked,
        CallingScript = callingScript,
        IsIncoming = isIncoming == true,
        Timestamp = os.clock(),
        Count = 1,
    }
    table.insert(entry.Calls, callRecord)
    if #entry.Calls > 100 then table.remove(entry.Calls, 1) end

    Storage.QueueLog(string.format("[%s] %s (%s) args=%d", method, remote:GetFullName(), isIncoming and "IN" or "OUT", argsPacked.n))
    Communicator.Fire("RemoteLogged", entry, callRecord)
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

function SpyEngine.InstallHooks()
    local function shouldBlock(remote, method, argsPacked)
        local key = GetDebugId(remote)
        if Spectre.State.BlockList[key] then return true end
        if checkAutoBlock(key) then return true end
        local fAct = evaluateCallFilters(remote, method, argsPacked)
        return fAct == "block"
    end

    local verifiedBackend = "ClientEvent-Only"

    if type(Exec.hookfunction) == "function" then
        local okProbe, RE, URE, RF = pcall(function()
            return Instance.new("RemoteEvent"), Instance.new("UnreliableRemoteEvent"), Instance.new("RemoteFunction")
        end)
        if okProbe and RE and URE and RF then
            local origFire = RE.FireServer
            local origUFire = URE.FireServer
            local origInvoke = RF.InvokeServer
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
                        local caller = safeGetCallingScript()   -- [FIX #6]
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
            if installedCount > 0 then verifiedBackend = "HookFunction" end
        end
    elseif type(Exec.hookmetamethod) == "function" then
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
                        local caller = safeGetCallingScript()   -- [FIX #6]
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
            verifiedBackend = "Namecall"
        end
    end

    Spectre.State.SelectedBackend = verifiedBackend
    Communicator.Fire("BackendChanged", verifiedBackend)   -- [FIX #8]

    for _, inst in ipairs(game:GetDescendants()) do
        if inst:IsA("RemoteEvent") or inst:IsA("UnreliableRemoteEvent") or inst:IsA("RemoteFunction") then
            attachClientListeners(inst)
        end
    end
    local descConn = game.DescendantAdded:Connect(function(inst)
        if inst:IsA("RemoteEvent") or inst:IsA("UnreliableRemoteEvent") or inst:IsA("RemoteFunction") then
            attachClientListeners(inst)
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
        SpyEngine.NamecallHooked = false
        SpyEngine.OldNamecall = nil
    end
end

function Spectre.ExecuteCodeString(codeStr)
    local fn, err = loadstring(codeStr)
    if not fn then return false, err end
    return trampoline_call(fn)
end

--══════════════ 7.5. SECURITY AUDIT ══════════════
local SecurityAudit = {
    Report = {
        ManipulablePercent = 0,
        TotalSurface = 0,
        ExposedSurface = 0,
        Vulnerabilities = {},
        BackdoorFindings = {},
        AffectedPaths = {},
        LastScanTime = "Belum dipindai",
    }
}

local SUSPICIOUS_REMOTE_PATTERNS = {
    { pattern = "admin", risk = "CRITICAL", desc = "Remote mengandung kata kunci hak akses Admin" },
    { pattern = "give", risk = "HIGH", desc = "Remote pemberian item/mata uang" },
    { pattern = "addcash", risk = "HIGH", desc = "Remote penambahan mata uang" },
    { pattern = "addmoney", risk = "HIGH", desc = "Remote penambahan saldo" },
    { pattern = "setstat", risk = "HIGH", desc = "Remote pengubah statistik" },
    { pattern = "damage", risk = "MEDIUM", desc = "Remote damage dari klien" },
    { pattern = "kill", risk = "CRITICAL", desc = "Remote eliminasi target" },
    { pattern = "kick", risk = "CRITICAL", desc = "Remote kick pemain" },
    { pattern = "ban", risk = "CRITICAL", desc = "Remote ban pemain" },
    { pattern = "execute", risk = "CRITICAL", desc = "Remote eksekusi perintah/kode" },
    { pattern = "loadstring", risk = "CRITICAL", desc = "Remote terkait loadstring" },
    { pattern = "cmd", risk = "HIGH", desc = "Remote command handler" },
    { pattern = "rank", risk = "HIGH", desc = "Remote pengubah rank/role" },
    { pattern = "teleport", risk = "MEDIUM", desc = "Remote teleportasi" },
    { pattern = "bypass", risk = "HIGH", desc = "Remote penamaan bypass" },
}

local BACKDOOR_SIGNATURE_PATTERNS = {
    { sig = "getfenv", severity = "CRITICAL", reason = "Manipulasi environment dinamis" },
    { sig = "loadstring", severity = "CRITICAL", reason = "Eksekusi kode dinamis" },
    { sig = "require(", severity = "HIGH", reason = "Memuat modul eksternal" },
    { sig = "setfenv", severity = "CRITICAL", reason = "Pengubahan environment fungsi" },
    { sig = "MarketPlaceService", severity = "MEDIUM", reason = "Transaksi tersembunyi" },
    { sig = "PromptPurchase", severity = "HIGH", reason = "Pemicu pembelian aset" },
    { sig = "HttpService", severity = "HIGH", reason = "Potensi eksfiltrasi" },
    { sig = "TeleportService", severity = "MEDIUM", reason = "Place redirect" },
    { sig = "IsStudio", severity = "LOW", reason = "Pengecekan Studio" },
    { sig = "backdoor", severity = "CRITICAL", reason = "Kata kunci backdoor" },
    { sig = "virus", severity = "HIGH", reason = "Kata kunci virus" },
    { sig = "infect", severity = "HIGH", reason = "Kata kunci infeksi" },
    { sig = "lag", severity = "MEDIUM", reason = "Potensi skrip lag" },
    { sig = "ro-sync", severity = "HIGH", reason = "Signature umum injeksi" },
    { sig = "anti-ban", severity = "HIGH", reason = "Penamaan mencurigakan" },
}

local SUSPICIOUS_INSTANCE_NAMES = {
    "vaccine", "virus", "infect", "backdoor", "ro-sync", "rosync", "guest_talking",
    "welder", "anti-lag", "antilag", "spread", "fire", "snap", "d00m", "c00lkidd",
    "hax", "exploit", "admin_panel_hidden", "serverside", "ss_exec"
}

function SecurityAudit.RunFullScan()
    local vulns = {}
    local backdoors = {}
    local affectedSet = {}
    local totalRemotes = 0
    local exposedRemotes = 0

    local function addAffected(pathStr, category, detail)
        if not affectedSet[pathStr] then
            affectedSet[pathStr] = { Path = pathStr, Category = category, Details = detail }
        else
            affectedSet[pathStr].Details = affectedSet[pathStr].Details .. " | " .. detail
        end
    end

    for _, inst in ipairs(game:GetDescendants()) do
        if inst:IsA("RemoteEvent") or inst:IsA("RemoteFunction") or inst:IsA("UnreliableRemoteEvent") then
            totalRemotes += 1
            local fullName = inst:GetFullName()
            local lowerName = inst.Name:lower()
            local isExposed = false
            local matchedReason = nil
            local matchedRisk = "LOW"

            if inst:IsDescendantOf(game:GetService("ReplicatedStorage")) or inst:IsDescendantOf(Workspace) then
                isExposed = true
            end

            for _, pat in ipairs(SUSPICIOUS_REMOTE_PATTERNS) do
                if lowerName:find(pat.pattern, 1, true) then
                    isExposed = true
                    matchedRisk = pat.risk
                    matchedReason = pat.desc
                    break
                end
            end

            local dbgKey = GetDebugId(inst)
            local logEntry = Spectre.Logs[dbgKey]
            if logEntry and logEntry.Count > 0 then
                isExposed = true
                if not matchedReason then
                    matchedReason = string.format("Aktif menerima %d panggilan dari klien", logEntry.Count)
                    matchedRisk = "MEDIUM"
                end
            end

            if isExposed then
                exposedRemotes += 1
                if matchedReason then
                    table.insert(vulns, {
                        Risk = matchedRisk, Name = inst.Name, ClassName = inst.ClassName,
                        Path = fullName, Reason = matchedReason,
                    })
                    addAffected(fullName, "Remote Vulnerability (" .. matchedRisk .. ")", matchedReason)
                else
                    addAffected(fullName, "Exposed Remote Surface", "Dapat diakses langsung oleh klien")
                end
            end
        end
    end

    for _, inst in ipairs(game:GetDescendants()) do
        local nameLower = inst.Name:lower()
        for _, badName in ipairs(SUSPICIOUS_INSTANCE_NAMES) do
            if nameLower:find(badName, 1, true) then
                local fullPath = inst:GetFullName()
                table.insert(backdoors, {
                    Severity = "HIGH", Type = "Suspicious Instance", Name = inst.Name,
                    ClassName = inst.ClassName, Path = fullPath,
                    Detail = "Nama objek cocok pola: '" .. badName .. "'",
                })
                addAffected(fullPath, "Backdoor / Suspicious File", "Nama mencurigakan: " .. badName)
                break
            end
        end

        if inst:IsA("LuaSourceContainer") then
            local fullPath = inst:GetFullName()
            if inst.Parent and (inst.Parent:IsA("BasePart") or inst.Parent:IsA("Sound") or inst.Parent:IsA("Terrain")) then
                table.insert(backdoors, {
                    Severity = "MEDIUM", Type = "Misplaced Script", Name = inst.Name,
                    ClassName = inst.ClassName, Path = fullPath,
                    Detail = "File script berada di lokasi tidak lazim (" .. inst.Parent.ClassName .. ")",
                })
                addAffected(fullPath, "Misplaced Script File", "Lokasi tidak standar")
            end

            if Exec.decompile and (inst:IsA("LocalScript") or inst:IsA("ModuleScript")) then
                local okSrc, srcCode = pcall(Exec.decompile, inst)
                if okSrc and type(srcCode) == "string" and #srcCode > 0 then
                    local srcLower = srcCode:lower()
                    for _, sigObj in ipairs(BACKDOOR_SIGNATURE_PATTERNS) do
                        if srcLower:find(sigObj.sig:lower(), 1, true) then
                            table.insert(backdoors, {
                                Severity = sigObj.severity, Type = "Code Signature", Name = inst.Name,
                                ClassName = inst.ClassName, Path = fullPath,
                                Detail = string.format("Pola '%s': %s", sigObj.sig, sigObj.reason),
                            })
                            addAffected(fullPath, "Backdoor Signature (" .. sigObj.severity .. ")", sigObj.reason)
                            break
                        end
                    end
                end
            end
        end
    end

    if Exec.getgc and Exec.getconstants then
        local scannedClosures = 0
        for _, fn in ipairs(Exec.getgc(false)) do
            if type(fn) == "function" and Exec.islclosure(fn) and not Exec.isourclosure(fn) then
                scannedClosures += 1
                if scannedClosures > 1500 then break end
                local okC, consts = pcall(Exec.getconstants, fn)
                if okC and type(consts) == "table" then
                    for _, c in pairs(consts) do
                        if type(c) == "string" then
                            local cl = c:lower()
                            if cl == "loadstring" or cl == "getfenv" or cl == "setfenv" or cl:find("rbxassetid://", 1, true) then
                                local srcInfo = (debug.info and debug.info(fn, "s")) or "unknown_closure"
                                local fnName = (debug.info and debug.info(fn, "n")) or "anonymous"
                                local loc = string.format("%s (%s)", tostring(srcInfo), fnName ~= "" and fnName or "anon")
                                table.insert(backdoors, {
                                    Severity = (cl == "loadstring" or cl == "getfenv") and "CRITICAL" or "MEDIUM",
                                    Type = "GC Constant Trace", Name = fnName ~= "" and fnName or "anonymous",
                                    ClassName = "Closure", Path = loc,
                                    Detail = "Konstanta mencurigakan: " .. tostring(c),
                                })
                                addAffected(loc, "Runtime Closure Anomaly", "Konstanta: " .. tostring(c))
                                break
                            end
                        end
                    end
                end
            end
        end
    end

    local affectedList = {}
    for _, item in pairs(affectedSet) do table.insert(affectedList, item) end
    table.sort(affectedList, function(a, b) return a.Path < b.Path end)

    local pct = 0
    if totalRemotes > 0 then
        pct = math.clamp(math.floor(((exposedRemotes / totalRemotes) * 100) + 0.5), 0, 100)
    end

    SecurityAudit.Report = {
        ManipulablePercent = pct,
        TotalSurface = totalRemotes,
        ExposedSurface = exposedRemotes,
        Vulnerabilities = vulns,
        BackdoorFindings = backdoors,
        AffectedPaths = affectedList,
        LastScanTime = os.date("%H:%M:%S"),
    }
    return SecurityAudit.Report
end
Spectre.Modules.SecurityAudit = SecurityAudit

--══════════════ 8. UI LAYER ══════════════
local function getProtectedGuiParent()
    if Exec.gethui then
        local ok, hui = pcall(Exec.gethui)
        if ok and typeof(hui) == "Instance" then return hui end
    end
    local okCG, cg = pcall(function() return CoreGui end)
    if okCG and typeof(cg) == "Instance" then return cg end
    if LP then
        return LP:FindFirstChildOfClass("PlayerGui") or LP:WaitForChild("PlayerGui", 5)
    end
    return nil
end

local guiParent = getProtectedGuiParent()
if not guiParent then
    warn("[SPECTRE-SPY] Tidak dapat menemukan parent GUI yang valid; berjalan dalam mode non-UI.")
    return
end

local existingGui = guiParent:FindFirstChild("SpectreSpy_UI")
if existingGui then pcall(function() existingGui:Destroy() end) end

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "SpectreSpy_UI"
ScreenGui.ResetOnSpawn = false
ScreenGui.IgnoreGuiInset = true
ScreenGui.DisplayOrder = 999999
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

local parentOk = pcall(function() ScreenGui.Parent = guiParent end)
if not parentOk or not ScreenGui.Parent then
    pcall(function() ScreenGui:Destroy() end)
    warn("[SPECTRE-SPY] Gagal memasang ScreenGui ke parent.")
    return
end

local ToastHolder = Instance.new("Frame")
ToastHolder.Size = UDim2.new(0, 260, 0, 220)
ToastHolder.Position = UDim2.new(1, -276, 1, -236)
ToastHolder.BackgroundTransparency = 1
ToastHolder.ZIndex = 100
ToastHolder.Parent = ScreenGui

local ToastLayout = Instance.new("UIListLayout")
ToastLayout.VerticalAlignment = Enum.VerticalAlignment.Bottom
ToastLayout.Padding = UDim.new(0, 6)
ToastLayout.Parent = ToastHolder

local function SonnerNotify(titleText, msgText)
    if not Spectre.Running or not ScreenGui or not ScreenGui.Parent then return end
    local card = Instance.new("Frame")
    card.Size = UDim2.new(1, 0, 0, 48)
    card.BackgroundColor3 = Color3.fromRGB(24, 22, 34)
    card.BorderSizePixel = 0
    card.ZIndex = 101
    card.Parent = ToastHolder
    Instance.new("UICorner", card).CornerRadius = UDim.new(0, 8)
    local st = Instance.new("UIStroke", card)
    st.Color = Color3.fromRGB(115, 85, 190)
    st.Thickness = 1

    local t1 = Instance.new("TextLabel")
    t1.Size = UDim2.new(1, -16, 0, 18)
    t1.Position = UDim2.new(0, 8, 0, 4)
    t1.BackgroundTransparency = 1
    t1.Text = tostring(titleText)
    t1.TextColor3 = Color3.fromRGB(215, 190, 255)
    t1.Font = Enum.Font.GothamBold
    t1.TextSize = 12
    t1.TextXAlignment = Enum.TextXAlignment.Left
    t1.ZIndex = 102
    t1.Parent = card

    local t2 = Instance.new("TextLabel")
    t2.Size = UDim2.new(1, -16, 0, 18)
    t2.Position = UDim2.new(0, 8, 0, 23)
    t2.BackgroundTransparency = 1
    t2.Text = tostring(msgText)
    t2.TextColor3 = Color3.fromRGB(185, 180, 200)
    t2.Font = Enum.Font.Gotham
    t2.TextSize = 11
    t2.TextXAlignment = Enum.TextXAlignment.Left
    t2.TextTruncate = Enum.TextTruncate.AtEnd
    t2.ZIndex = 102
    t2.Parent = card

    Scheduler.Delay(3.0, function()
        if card and card.Parent then pcall(function() card:Destroy() end) end
    end)
end

-- [FIX #10] Highlight di-parent ke Workspace
local ActiveHighlight = Instance.new("Highlight")
ActiveHighlight.FillColor = Color3.fromRGB(160, 100, 255)
ActiveHighlight.OutlineColor = Color3.fromRGB(255, 255, 255)
ActiveHighlight.FillTransparency = 0.5
ActiveHighlight.Parent = Workspace

local function HighlightTarget(inst)
    if typeof(inst) == "Instance" and (inst:IsA("BasePart") or inst:IsA("Model")) then
        ActiveHighlight.Adornee = inst
        SonnerNotify("Highlight", "Adornee: " .. inst.Name)
    else
        ActiveHighlight.Adornee = nil
    end
end

local vp = (Workspace.CurrentCamera and Workspace.CurrentCamera.ViewportSize) or Vector2.new(1024, 768)
local initW = math.clamp(math.floor(vp.X * 0.62), 480, 680)
local initH = math.clamp(math.floor(vp.Y * 0.64), 340, 440)

-- [FIX #1] Forward declaration sebelum PctBadge
local Pages = {}
local TabButtons = {}

local MainFrame = Instance.new("Frame")
MainFrame.Name = "MainWindow"
MainFrame.Size = UDim2.new(0, initW, 0, initH)
MainFrame.Position = UDim2.new(0.5, -math.floor(initW / 2), 0.5, -math.floor(initH / 2))
MainFrame.BackgroundColor3 = Color3.fromRGB(18, 17, 26)
MainFrame.BorderSizePixel = 0
MainFrame.Active = true
MainFrame.ZIndex = 10
MainFrame.Parent = ScreenGui
Instance.new("UICorner", MainFrame).CornerRadius = UDim.new(0, 10)
local mainStroke = Instance.new("UIStroke", MainFrame)
mainStroke.Color = Color3.fromRGB(95, 70, 160)
mainStroke.Thickness = 1.5

local TopBar = Instance.new("Frame")
TopBar.Size = UDim2.new(1, 0, 0, 36)
TopBar.BackgroundColor3 = Color3.fromRGB(28, 25, 42)
TopBar.BorderSizePixel = 0
TopBar.Active = true
TopBar.ZIndex = 11
TopBar.Parent = MainFrame
Instance.new("UICorner", TopBar).CornerRadius = UDim.new(0, 10)

local BrandLbl = Instance.new("TextLabel")
BrandLbl.Size = UDim2.new(0, 235, 1, 0)
BrandLbl.Position = UDim2.new(0, 12, 0, 0)
BrandLbl.BackgroundTransparency = 1
BrandLbl.Text = "SPECTRE-SPY  |  Backend: " .. Spectre.State.SelectedBackend
BrandLbl.TextColor3 = Color3.fromRGB(220, 195, 255)
BrandLbl.Font = Enum.Font.GothamBold
BrandLbl.TextSize = 13
BrandLbl.TextXAlignment = Enum.TextXAlignment.Left
BrandLbl.ZIndex = 12
BrandLbl.Parent = TopBar

local PctBadge = Instance.new("TextButton")
PctBadge.Size = UDim2.new(0, 130, 0, 22)
PctBadge.Position = UDim2.new(0, 240, 0, 7)
PctBadge.BackgroundColor3 = Color3.fromRGB(58, 36, 92)
PctBadge.Text = "Manipulable: 0%"
PctBadge.TextColor3 = Color3.fromRGB(255, 210, 130)
PctBadge.Font = Enum.Font.GothamBold
PctBadge.TextSize = 11
PctBadge.BorderSizePixel = 0
PctBadge.ZIndex = 13
PctBadge.Parent = TopBar
Instance.new("UICorner", PctBadge).CornerRadius = UDim.new(0, 6)

-- [FIX #1] PctBadge kini aman karena Pages/TabButtons sudah forward-declared.
-- Gunakan function late-binding agar referensi ke tabel yang sudah terisi.
PctBadge.Activated:Connect(function()
    for k, p in pairs(Pages) do p.Visible = (k == "Vuln & Audit %") end
    for k, b in pairs(TabButtons) do
        b.BackgroundColor3 = (k == "Vuln & Audit %") and Color3.fromRGB(95, 65, 165) or Color3.fromRGB(32, 28, 46)
    end
end)

local function makeTopBtn(txt, offsetFromRight, bg)
    local b = Instance.new("TextButton")
    b.Size = UDim2.new(0, 26, 0, 24)
    b.Position = UDim2.new(1, offsetFromRight, 0, 6)
    b.BackgroundColor3 = bg
    b.Text = txt
    b.TextColor3 = Color3.new(1, 1, 1)
    b.Font = Enum.Font.GothamBold
    b.TextSize = 13
    b.BorderSizePixel = 0
    b.ZIndex = 13
    b.Parent = TopBar
    Instance.new("UICorner", b).CornerRadius = UDim.new(0, 6)
    return b
end

local CloseBtn = makeTopBtn("×", -32, Color3.fromRGB(170, 50, 70))
local MaxBtn   = makeTopBtn("□", -62, Color3.fromRGB(65, 55, 95))
local MinBtn   = makeTopBtn("−", -92, Color3.fromRGB(65, 55, 95))

local ResizeHandle = Instance.new("TextButton")
ResizeHandle.Size = UDim2.new(0, 18, 0, 18)
ResizeHandle.Position = UDim2.new(1, -18, 1, -18)
ResizeHandle.BackgroundColor3 = Color3.fromRGB(85, 65, 140)
ResizeHandle.Text = "◢"
ResizeHandle.TextColor3 = Color3.fromRGB(220, 200, 255)
ResizeHandle.TextSize = 10
ResizeHandle.BorderSizePixel = 0
ResizeHandle.ZIndex = 20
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
                MainFrame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
            elseif resizing and resStart then
                local d = inp.Position - resStart
                MainFrame.Size = UDim2.new(0, math.max(420, startSize.X.Offset + d.X), 0, math.max(280, startSize.Y.Offset + d.Y))
            end
        end
    end)
    local c2 = UserInputService.InputEnded:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
            dragging = false; resizing = false
        end
    end)
    table.insert(Spectre.Connections, c1); table.insert(Spectre.Connections, c2)
end

local TabBar = Instance.new("Frame")
TabBar.Size = UDim2.new(1, -16, 0, 28)
TabBar.Position = UDim2.new(0, 8, 0, 40)
TabBar.BackgroundTransparency = 1
TabBar.ZIndex = 11
TabBar.Parent = MainFrame

local TabLayout = Instance.new("UIListLayout")
TabLayout.FillDirection = Enum.FillDirection.Horizontal
TabLayout.Padding = UDim.new(0, 6)
TabLayout.Parent = TabBar

-- [FIX #1] (tidak redeclare — memakai forward decl)

local ContentArea = Instance.new("Frame")
ContentArea.Size = UDim2.new(1, -16, 1, -76)
ContentArea.Position = UDim2.new(0, 8, 0, 72)
ContentArea.BackgroundTransparency = 1
ContentArea.ZIndex = 11
ContentArea.Parent = MainFrame

local function createTab(name)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(0, 88, 1, 0)
    btn.BackgroundColor3 = Color3.fromRGB(32, 28, 46)
    btn.Text = name
    btn.TextColor3 = Color3.fromRGB(210, 200, 230)
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 11
    btn.BorderSizePixel = 0
    btn.ZIndex = 12
    btn.Parent = TabBar
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 6)

    local page = Instance.new("Frame")
    page.Size = UDim2.new(1, 0, 1, 0)
    page.BackgroundTransparency = 1
    page.Visible = false
    page.ZIndex = 11
    page.Parent = ContentArea

    Pages[name] = page
    TabButtons[name] = btn

    btn.Activated:Connect(function()
        for k, p in pairs(Pages) do p.Visible = (k == name) end
        for k, b in pairs(TabButtons) do
            b.BackgroundColor3 = (k == name) and Color3.fromRGB(95, 65, 165) or Color3.fromRGB(32, 28, 46)
        end
    end)
    return page
end

local SpyPage       = createTab("Remote Spy")
local AuditPage     = createTab("Vuln & Audit %")
local BrowserPage   = createTab("Browser & Scan")
local HydroxidePage = createTab("Hydroxide")
local SettingsPage  = createTab("Settings")
Pages["Remote Spy"].Visible = true
TabButtons["Remote Spy"].BackgroundColor3 = Color3.fromRGB(95, 65, 165)

--══════════════ PAGE 1: REMOTE SPY ══════════════
local RemoteList = Instance.new("ScrollingFrame")
RemoteList.Size = UDim2.new(0.36, -4, 1, 0)
RemoteList.BackgroundColor3 = Color3.fromRGB(24, 22, 34)
RemoteList.BorderSizePixel = 0
RemoteList.ScrollBarThickness = 4
RemoteList.AutomaticCanvasSize = Enum.AutomaticSize.Y
RemoteList.CanvasSize = UDim2.new(0, 0, 0, 0)
RemoteList.ZIndex = 12
RemoteList.Parent = SpyPage
Instance.new("UICorner", RemoteList).CornerRadius = UDim.new(0, 8)
local rListLayout = Instance.new("UIListLayout", RemoteList)
rListLayout.Padding = UDim.new(0, 4)

local RightPane = Instance.new("Frame")
RightPane.Size = UDim2.new(0.64, -4, 1, 0)
RightPane.Position = UDim2.new(0.36, 4, 0, 0)
RightPane.BackgroundColor3 = Color3.fromRGB(24, 22, 34)
RightPane.BorderSizePixel = 0
RightPane.ZIndex = 12
RightPane.Parent = SpyPage
Instance.new("UICorner", RightPane).CornerRadius = UDim.new(0, 8)

local CodeScroll = Instance.new("ScrollingFrame")
CodeScroll.Size = UDim2.new(1, -12, 1, -86)
CodeScroll.Position = UDim2.new(0, 6, 0, 6)
CodeScroll.BackgroundColor3 = Color3.fromRGB(14, 13, 20)
CodeScroll.BorderSizePixel = 0
CodeScroll.ScrollBarThickness = 4
CodeScroll.AutomaticCanvasSize = Enum.AutomaticSize.XY
CodeScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
CodeScroll.ZIndex = 13
CodeScroll.Parent = RightPane
Instance.new("UICorner", CodeScroll).CornerRadius = UDim.new(0, 6)

local CodeBox = Instance.new("TextBox")
CodeBox.Size = UDim2.new(1, -10, 1, -10)
CodeBox.Position = UDim2.new(0, 5, 0, 5)
CodeBox.BackgroundTransparency = 1
CodeBox.Text = "-- Pilih remote di sebelah kiri untuk melihat kode panggilan..."
CodeBox.TextColor3 = Color3.fromRGB(190, 235, 195)
CodeBox.Font = Enum.Font.Code
CodeBox.TextSize = 11
CodeBox.TextXAlignment = Enum.TextXAlignment.Left
CodeBox.TextYAlignment = Enum.TextYAlignment.Top
CodeBox.MultiLine = true
CodeBox.ClearTextOnFocus = false
CodeBox.TextEditable = true
CodeBox.ZIndex = 14
CodeBox.Parent = CodeScroll

local ActionGrid = Instance.new("Frame")
ActionGrid.Size = UDim2.new(1, -12, 0, 72)
ActionGrid.Position = UDim2.new(0, 6, 1, -76)
ActionGrid.BackgroundTransparency = 1
ActionGrid.ZIndex = 13
ActionGrid.Parent = RightPane
local gridLayout = Instance.new("UIGridLayout", ActionGrid)
gridLayout.CellSize = UDim2.new(0.24, 0, 0, 21)
gridLayout.CellPadding = UDim2.new(0.013, 0, 0, 4)

local function addActionBtn(label, cb)
    local b = Instance.new("TextButton")
    b.BackgroundColor3 = Color3.fromRGB(45, 38, 68)
    b.Text = label
    b.TextColor3 = Color3.fromRGB(235, 230, 250)
    b.Font = Enum.Font.GothamBold
    b.TextSize = 10
    b.BorderSizePixel = 0
    b.ZIndex = 14
    b.Parent = ActionGrid
    Instance.new("UICorner", b).CornerRadius = UDim.new(0, 5)
    b.Activated:Connect(function() pcall(cb, b) end)
    return b
end

addActionBtn("Copy Code", function()
    if Exec.setclipboard then Exec.setclipboard(CodeBox.Text); SonnerNotify("Clipboard", "Kode disalin!") end
end)
addActionBtn("Copy Path", function()
    local e = Spectre.State.SelectedRemote
    if e and Exec.setclipboard then Exec.setclipboard(DataToCode.GetInstancePath(e.Remote)); SonnerNotify("Clipboard", "Path disalin!") end
end)
addActionBtn("Run Code", function()
    local ok, err = Spectre.ExecuteCodeString(CodeBox.Text)
    SonnerNotify(ok and "Executed" or "Error", ok and "Berhasil dijalankan" or tostring(err))
end)
addActionBtn("Decompile", function()
    local c = Spectre.State.SelectedCall
    if c and c.CallingScript and Exec.decompile then
        local ok, src = pcall(Exec.decompile, c.CallingScript)
        if ok and src then CodeBox.Text = src; SonnerNotify("Decompile", "Selesai") end
    else
        SonnerNotify("Decompile", "CallingScript / decompile tidak tersedia")
    end
end)
addActionBtn("Copy Return", function()
    local c = Spectre.State.SelectedCall
    if c and c.Return and Exec.setclipboard then
        Exec.setclipboard(DataToCode.Convert(c.Return))
        SonnerNotify("Clipboard", "Return value disalin!")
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
-- [FIX #13] initial label dari state
addActionBtn(Spectre.State.LogClientEvents and "Client: ON" or "Client: OFF", function(btn)
    Spectre.State.LogClientEvents = not Spectre.State.LogClientEvents
    btn.Text = Spectre.State.LogClientEvents and "Client: ON" or "Client: OFF"
end)
addActionBtn("Clear Logs", function()
    table.clear(Spectre.Logs); table.clear(Spectre.LogOrder)
    for _, ch in ipairs(RemoteList:GetChildren()) do if ch:IsA("TextButton") then ch:Destroy() end end
    CodeBox.Text = "-- Logs dibersihkan."
end)
addActionBtn("Highlight", function()
    local e = Spectre.State.SelectedRemote
    if e and e.Remote then HighlightTarget(e.Remote.Parent) end
end)

local RemoteButtons = {}
local function updateRemoteSidebar(entry, latestCall)
    if not Spectre.Running then return end
    local btn = RemoteButtons[entry.Key]
    if not btn or not btn.Parent then
        btn = Instance.new("TextButton")
        btn.Size = UDim2.new(1, -6, 0, 32)
        btn.BackgroundColor3 = entry.ClassName == "RemoteFunction" and Color3.fromRGB(55, 42, 85) or Color3.fromRGB(36, 46, 72)
        btn.TextColor3 = Color3.fromRGB(240, 240, 255)
        btn.Font = Enum.Font.Gotham
        btn.TextSize = 11
        btn.TextXAlignment = Enum.TextXAlignment.Left
        btn.BorderSizePixel = 0
        btn.ZIndex = 13
        btn.Parent = RemoteList
        Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 6)
        local pad = Instance.new("UIPadding", btn)
        pad.PaddingLeft = UDim.new(0, 8)

        btn.Activated:Connect(function()
            Spectre.State.SelectedRemote = entry
            local call = entry.Calls[#entry.Calls]
            Spectre.State.SelectedCall = call
            if call then
                CodeBox.Text = CodeGen:BuildCallCode(entry.Remote, call.Method, call.Args)
            end
        end)
        RemoteButtons[entry.Key] = btn
    end
    btn.Text = string.format("[%d] %s", entry.Count, entry.Name)
    if Spectre.State.SelectedRemote == entry and latestCall then
        Spectre.State.SelectedCall = latestCall
        CodeBox.Text = CodeGen:BuildCallCode(entry.Remote, latestCall.Method, latestCall.Args)
    end
end

Communicator.Connect("RemoteLogged", function(entry, callRecord)
    updateRemoteSidebar(entry, callRecord)
end)

-- [FIX #11] bersihkan RemoteButtons stale saat eviction
Communicator.Connect("RemoteEvicted", function(oldestKey)
    local b = RemoteButtons[oldestKey]
    if b and b.Parent then b:Destroy() end
    RemoteButtons[oldestKey] = nil
end)

-- [FIX #8] update label saat backend berubah
Communicator.Connect("BackendChanged", function(backend)
    if BrandLbl and BrandLbl.Parent then
        BrandLbl.Text = "SPECTRE-SPY  |  Backend: " .. tostring(backend)
    end
end)

--══════════════ PAGE 1.5: AUDIT ══════════════
local RefreshAuditUI
do
    local SummaryCard = Instance.new("Frame")
    SummaryCard.Size = UDim2.new(1, 0, 0, 66)
    SummaryCard.BackgroundColor3 = Color3.fromRGB(26, 23, 38)
    SummaryCard.BorderSizePixel = 0
    SummaryCard.ZIndex = 12
    SummaryCard.Parent = AuditPage
    Instance.new("UICorner", SummaryCard).CornerRadius = UDim.new(0, 8)
    local scStroke = Instance.new("UIStroke", SummaryCard)
    scStroke.Color = Color3.fromRGB(110, 75, 175)
    scStroke.Thickness = 1

    local PctTitle = Instance.new("TextLabel")
    PctTitle.Size = UDim2.new(0.68, -12, 0, 22)
    PctTitle.Position = UDim2.new(0, 10, 0, 6)
    PctTitle.BackgroundTransparency = 1
    PctTitle.Text = "Permukaan Manipulasi MONOLITH: 0% (0 / 0 Remote)"
    PctTitle.TextColor3 = Color3.fromRGB(245, 215, 135)
    PctTitle.Font = Enum.Font.GothamBold
    PctTitle.TextSize = 12
    PctTitle.TextXAlignment = Enum.TextXAlignment.Left
    PctTitle.ZIndex = 13
    PctTitle.Parent = SummaryCard

    local SubStats = Instance.new("TextLabel")
    SubStats.Size = UDim2.new(0.68, -12, 0, 16)
    SubStats.Position = UDim2.new(0, 10, 0, 28)
    SubStats.BackgroundTransparency = 1
    SubStats.Text = "Vuln: 0  |  Bagian Terdampak: 0  |  File/Backdoor Mencurigakan: 0"
    SubStats.TextColor3 = Color3.fromRGB(190, 185, 215)
    SubStats.Font = Enum.Font.Gotham
    SubStats.TextSize = 10
    SubStats.TextXAlignment = Enum.TextXAlignment.Left
    SubStats.ZIndex = 13
    SubStats.Parent = SummaryCard

    local BarBg = Instance.new("Frame")
    BarBg.Size = UDim2.new(0.68, -12, 0, 10)
    BarBg.Position = UDim2.new(0, 10, 0, 48)
    BarBg.BackgroundColor3 = Color3.fromRGB(16, 15, 24)
    BarBg.BorderSizePixel = 0
    BarBg.ZIndex = 13
    BarBg.Parent = SummaryCard
    Instance.new("UICorner", BarBg).CornerRadius = UDim.new(0, 5)

    local BarFill = Instance.new("Frame")
    BarFill.Size = UDim2.new(0, 0, 1, 0)
    BarFill.BackgroundColor3 = Color3.fromRGB(235, 95, 95)
    BarFill.BorderSizePixel = 0
    BarFill.ZIndex = 14
    BarFill.Parent = BarBg
    Instance.new("UICorner", BarFill).CornerRadius = UDim.new(0, 5)

    local RescanBtn = Instance.new("TextButton")
    RescanBtn.Size = UDim2.new(0.30, -10, 0, 24)
    RescanBtn.Position = UDim2.new(0.70, 0, 0, 8)
    RescanBtn.BackgroundColor3 = Color3.fromRGB(95, 65, 165)
    RescanBtn.Text = "Scan Ulang Game"
    RescanBtn.TextColor3 = Color3.new(1, 1, 1)
    RescanBtn.Font = Enum.Font.GothamBold
    RescanBtn.TextSize = 10
    RescanBtn.BorderSizePixel = 0
    RescanBtn.ZIndex = 13
    RescanBtn.Parent = SummaryCard
    Instance.new("UICorner", RescanBtn).CornerRadius = UDim.new(0, 6)

    local CopyAuditBtn = Instance.new("TextButton")
    CopyAuditBtn.Size = UDim2.new(0.30, -10, 0, 24)
    CopyAuditBtn.Position = UDim2.new(0.70, 0, 0, 36)
    CopyAuditBtn.BackgroundColor3 = Color3.fromRGB(45, 40, 68)
    CopyAuditBtn.Text = "Copy Laporan Audit"
    CopyAuditBtn.TextColor3 = Color3.fromRGB(230, 225, 250)
    CopyAuditBtn.Font = Enum.Font.GothamBold
    CopyAuditBtn.TextSize = 10
    CopyAuditBtn.BorderSizePixel = 0
    CopyAuditBtn.ZIndex = 13
    CopyAuditBtn.Parent = SummaryCard
    Instance.new("UICorner", CopyAuditBtn).CornerRadius = UDim.new(0, 6)

    local SubTabRow = Instance.new("Frame")
    SubTabRow.Size = UDim2.new(1, 0, 0, 24)
    SubTabRow.Position = UDim2.new(0, 0, 0, 72)
    SubTabRow.BackgroundTransparency = 1
    SubTabRow.ZIndex = 12
    SubTabRow.Parent = AuditPage
    local stLayout = Instance.new("UIListLayout", SubTabRow)
    stLayout.FillDirection = Enum.FillDirection.Horizontal
    stLayout.Padding = UDim.new(0, 6)

    local AuditList = Instance.new("ScrollingFrame")
    AuditList.Size = UDim2.new(1, 0, 1, -102)
    AuditList.Position = UDim2.new(0, 0, 0, 102)
    AuditList.BackgroundColor3 = Color3.fromRGB(20, 18, 30)
    AuditList.BorderSizePixel = 0
    AuditList.ScrollBarThickness = 4
    AuditList.AutomaticCanvasSize = Enum.AutomaticSize.Y
    AuditList.CanvasSize = UDim2.new(0, 0, 0, 0)
    AuditList.ZIndex = 12
    AuditList.Parent = AuditPage
    Instance.new("UICorner", AuditList).CornerRadius = UDim.new(0, 8)
    local alLayout = Instance.new("UIListLayout", AuditList)
    alLayout.Padding = UDim.new(0, 5)

    local currentSubView = "Vulns"
    local subBtns = {}

    local function renderAuditItems()
        for _, ch in ipairs(AuditList:GetChildren()) do
            if ch:IsA("Frame") or ch:IsA("TextButton") then ch:Destroy() end
        end
        local rep = SecurityAudit.Report
        local rows = {}

        if currentSubView == "Vulns" then
            for _, v in ipairs(rep.Vulnerabilities) do
                table.insert(rows, {
                    badge = "[" .. v.Risk .. "]",
                    color = v.Risk == "CRITICAL" and Color3.fromRGB(165, 45, 65) or (v.Risk == "HIGH" and Color3.fromRGB(175, 95, 40) or Color3.fromRGB(65, 85, 145)),
                    title = string.format("%s (%s) — %s", v.Name, v.ClassName, v.Path),
                    desc = v.Reason, copy = v.Path,
                })
            end
        elseif currentSubView == "Affected" then
            for _, a in ipairs(rep.AffectedPaths) do
                table.insert(rows, {
                    badge = "[TERDAMPAK]", color = Color3.fromRGB(90, 65, 155),
                    title = string.format("%s  |  %s", a.Category, a.Path),
                    desc = a.Details, copy = a.Path,
                })
            end
        elseif currentSubView == "Backdoors" then
            for _, b in ipairs(rep.BackdoorFindings) do
                table.insert(rows, {
                    badge = "[" .. b.Severity .. " / " .. b.Type .. "]",
                    color = b.Severity == "CRITICAL" and Color3.fromRGB(180, 40, 60) or Color3.fromRGB(145, 85, 45),
                    title = string.format("%s (%s) — %s", b.Name, b.ClassName, b.Path),
                    desc = b.Detail, copy = b.Path,
                })
            end
        end

        if #rows == 0 then
            local empty = Instance.new("TextButton")
            empty.Size = UDim2.new(1, -8, 0, 34)
            empty.BackgroundColor3 = Color3.fromRGB(30, 28, 44)
            empty.Text = "  Tidak ada temuan pada kategori ini (Waktu scan: " .. rep.LastScanTime .. ")"
            empty.TextColor3 = Color3.fromRGB(170, 170, 195)
            empty.Font = Enum.Font.Gotham
            empty.TextSize = 11
            empty.TextXAlignment = Enum.TextXAlignment.Left
            empty.BorderSizePixel = 0
            empty.ZIndex = 13
            empty.Parent = AuditList
            Instance.new("UICorner", empty).CornerRadius = UDim.new(0, 6)
            return
        end

        for _, r in ipairs(rows) do
            local item = Instance.new("TextButton")
            item.Size = UDim2.new(1, -8, 0, 44)
            item.BackgroundColor3 = Color3.fromRGB(30, 27, 44)
            item.Text = ""
            item.BorderSizePixel = 0
            item.ZIndex = 13
            item.Parent = AuditList
            Instance.new("UICorner", item).CornerRadius = UDim.new(0, 6)

            local tag = Instance.new("TextLabel")
            tag.Size = UDim2.new(0, 125, 0, 18)
            tag.Position = UDim2.new(0, 8, 0, 4)
            tag.BackgroundColor3 = r.color
            tag.Text = r.badge
            tag.TextColor3 = Color3.new(1, 1, 1)
            tag.Font = Enum.Font.GothamBold
            tag.TextSize = 9
            tag.BorderSizePixel = 0
            tag.ZIndex = 14
            tag.Parent = item
            Instance.new("UICorner", tag).CornerRadius = UDim.new(0, 4)

            local tLbl = Instance.new("TextLabel")
            tLbl.Size = UDim2.new(1, -145, 0, 18)
            tLbl.Position = UDim2.new(0, 138, 0, 4)
            tLbl.BackgroundTransparency = 1
            tLbl.Text = r.title
            tLbl.TextColor3 = Color3.fromRGB(235, 230, 255)
            tLbl.Font = Enum.Font.GothamBold
            tLbl.TextSize = 10
            tLbl.TextXAlignment = Enum.TextXAlignment.Left
            tLbl.TextTruncate = Enum.TextTruncate.AtEnd
            tLbl.ZIndex = 14
            tLbl.Parent = item

            local dLbl = Instance.new("TextLabel")
            dLbl.Size = UDim2.new(1, -16, 0, 16)
            dLbl.Position = UDim2.new(0, 8, 0, 24)
            dLbl.BackgroundTransparency = 1
            dLbl.Text = r.desc
            dLbl.TextColor3 = Color3.fromRGB(185, 180, 210)
            dLbl.Font = Enum.Font.Gotham
            dLbl.TextSize = 10
            dLbl.TextXAlignment = Enum.TextXAlignment.Left
            dLbl.TextTruncate = Enum.TextTruncate.AtEnd
            dLbl.ZIndex = 14
            dLbl.Parent = item

            item.Activated:Connect(function()
                if Exec.setclipboard then
                    Exec.setclipboard(r.copy)
                    SonnerNotify("Path Disalin", r.copy)
                end
            end)
        end
    end

    local function makeSubTab(key, label)
        local b = Instance.new("TextButton")
        b.Size = UDim2.new(0.333, -4, 1, 0)
        b.BackgroundColor3 = (currentSubView == key) and Color3.fromRGB(85, 60, 150) or Color3.fromRGB(32, 28, 46)
        b.Text = label
        b.TextColor3 = Color3.new(1, 1, 1)
        b.Font = Enum.Font.GothamBold
        b.TextSize = 10
        b.BorderSizePixel = 0
        b.ZIndex = 13
        b.Parent = SubTabRow
        Instance.new("UICorner", b).CornerRadius = UDim.new(0, 5)
        subBtns[key] = b
        b.Activated:Connect(function()
            currentSubView = key
            for k, btn in pairs(subBtns) do
                btn.BackgroundColor3 = (k == key) and Color3.fromRGB(85, 60, 150) or Color3.fromRGB(32, 28, 46)
            end
            renderAuditItems()
        end)
        return b
    end

    local btnVuln = makeSubTab("Vulns", "1. Temuan Vuln (0)")
    local btnAff  = makeSubTab("Affected", "2. Bagian Terdampak (0)")
    local btnBack = makeSubTab("Backdoors", "3. File Salah / Backdoor (0)")

    RefreshAuditUI = function()
        local rep = SecurityAudit.RunFullScan()
        local pct = rep.ManipulablePercent
        PctBadge.Text = string.format("Manipulable: %d%%", pct)
        PctTitle.Text = string.format("Permukaan Manipulasi MONOLITH: %d%% (%d / %d Remote Terekspos)", pct, rep.ExposedSurface, rep.TotalSurface)
        SubStats.Text = string.format("Vuln: %d  |  Bagian Terdampak: %d  |  File/Backdoor Mencurigakan: %d  |  Scan: %s",
            #rep.Vulnerabilities, #rep.AffectedPaths, #rep.BackdoorFindings, rep.LastScanTime)
        BarFill.Size = UDim2.new(pct / 100, 0, 1, 0)
        if pct >= 60 then
            BarFill.BackgroundColor3 = Color3.fromRGB(235, 75, 85)
            PctBadge.TextColor3 = Color3.fromRGB(255, 130, 130)
        elseif pct >= 30 then
            BarFill.BackgroundColor3 = Color3.fromRGB(240, 175, 65)
            PctBadge.TextColor3 = Color3.fromRGB(255, 215, 120)
        else
            BarFill.BackgroundColor3 = Color3.fromRGB(85, 205, 135)
            PctBadge.TextColor3 = Color3.fromRGB(150, 245, 185)
        end
        btnVuln.Text = string.format("1. Temuan Vuln (%d)", #rep.Vulnerabilities)
        btnAff.Text  = string.format("2. Bagian Terdampak (%d)", #rep.AffectedPaths)
        btnBack.Text = string.format("3. File Salah / Backdoor (%d)", #rep.BackdoorFindings)
        renderAuditItems()
    end

    RescanBtn.Activated:Connect(function()
        RefreshAuditUI()
        SonnerNotify("Security Audit", "Pemindaian selesai: " .. SecurityAudit.Report.ManipulablePercent .. "%")
    end)

    CopyAuditBtn.Activated:Connect(function()
        local rep = SecurityAudit.Report
        local out = {
            "=== SPECTRE-SPY MONOLITH SECURITY AUDIT REPORT ===",
            string.format("Permukaan Manipulasi: %d%% (%d/%d Remote)", rep.ManipulablePercent, rep.ExposedSurface, rep.TotalSurface),
            string.format("Waktu Scan: %s", rep.LastScanTime),
            "", "--- [1] TEMUAN VULNERABILITY ---"
        }
        for _, v in ipairs(rep.Vulnerabilities) do
            table.insert(out, string.format("[%s] %s (%s) -> %s | %s", v.Risk, v.Name, v.ClassName, v.Path, v.Reason))
        end
        table.insert(out, ""); table.insert(out, "--- [2] BAGIAN YANG MENGALAMI VULNERABILITY ---")
        for _, a in ipairs(rep.AffectedPaths) do
            table.insert(out, string.format("[%s] %s -> %s", a.Category, a.Path, a.Details))
        end
        table.insert(out, ""); table.insert(out, "--- [3] TEMUAN FILE SALAH / BACKDOOR ---")
        for _, b in ipairs(rep.BackdoorFindings) do
            table.insert(out, string.format("[%s/%s] %s (%s) -> %s | %s", b.Severity, b.Type, b.Name, b.ClassName, b.Path, b.Detail))
        end
        if Exec.setclipboard then
            Exec.setclipboard(table.concat(out, "\n"))
            SonnerNotify("Audit Report", "Laporan disalin ke clipboard!")
        end
    end)
end

--══════════════ PAGE 2: BROWSER ══════════════
do
    local SearchBox = Instance.new("TextBox")
    SearchBox.Size = UDim2.new(0.65, -6, 0, 28)
    SearchBox.BackgroundColor3 = Color3.fromRGB(28, 26, 40)
    SearchBox.PlaceholderText = "Cari Remote / Constant / Upvalue / Closure..."
    SearchBox.Text = ""
    SearchBox.TextColor3 = Color3.new(1, 1, 1)
    SearchBox.Font = Enum.Font.Gotham
    SearchBox.TextSize = 11
    SearchBox.BorderSizePixel = 0
    SearchBox.ZIndex = 12
    SearchBox.Parent = BrowserPage
    Instance.new("UICorner", SearchBox).CornerRadius = UDim.new(0, 6)

    local ScanModeBtn = Instance.new("TextButton")
    ScanModeBtn.Size = UDim2.new(0.35, 0, 0, 28)
    ScanModeBtn.Position = UDim2.new(0.65, 0, 0, 0)
    ScanModeBtn.BackgroundColor3 = Color3.fromRGB(80, 58, 145)
    ScanModeBtn.Text = "Scan: Remotes"
    ScanModeBtn.TextColor3 = Color3.new(1, 1, 1)
    ScanModeBtn.Font = Enum.Font.GothamBold
    ScanModeBtn.TextSize = 11
    ScanModeBtn.BorderSizePixel = 0
    ScanModeBtn.ZIndex = 12
    ScanModeBtn.Parent = BrowserPage
    Instance.new("UICorner", ScanModeBtn).CornerRadius = UDim.new(0, 6)

    local modes = { "Remotes", "Constants", "Upvalues", "Closures", "Scripts", "Modules" }
    local modeIdx = 1

    local ResultScroll = Instance.new("ScrollingFrame")
    ResultScroll.Size = UDim2.new(1, 0, 1, -34)
    ResultScroll.Position = UDim2.new(0, 0, 0, 34)
    ResultScroll.BackgroundColor3 = Color3.fromRGB(22, 20, 32)
    ResultScroll.BorderSizePixel = 0
    ResultScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
    ResultScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
    ResultScroll.ZIndex = 12
    ResultScroll.Parent = BrowserPage
    Instance.new("UICorner", ResultScroll).CornerRadius = UDim.new(0, 8)
    Instance.new("UIListLayout", ResultScroll).Padding = UDim.new(0, 4)

    local function runBrowserSearch()
        for _, ch in ipairs(ResultScroll:GetChildren()) do if ch:IsA("TextButton") then ch:Destroy() end end
        local q = SearchBox.Text
        local m = modes[modeIdx]
        local items = {}
        if m == "Remotes" then
            for _, inst in ipairs(game:GetDescendants()) do
                if (inst:IsA("RemoteEvent") or inst:IsA("RemoteFunction") or inst:IsA("UnreliableRemoteEvent")) then
                    if q == "" or inst.Name:lower():find(q:lower(), 1, true) then
                        table.insert(items, { label = "[Remote] " .. inst:GetFullName(), copy = DataToCode.GetInstancePath(inst) })
                    end
                end
                if #items >= 80 then break end
            end
        elseif m == "Constants" and q ~= "" then
            for _, c in ipairs(Hydroxide.ScanConstants(q)) do
                table.insert(items, { label = string.format("[Const #%d] %s", c.Index, tostring(c.Value)), copy = DataToCode.Convert(c.Value) })
                if #items >= 80 then break end
            end
        elseif m == "Upvalues" and q ~= "" then
            for _, u in ipairs(Hydroxide.ScanUpvalues(q, true)) do
                table.insert(items, { label = string.format("[Upval #%d] %s", u.Index, tostring(u.Value)), copy = DataToCode.Convert(u.Value) })
                if #items >= 80 then break end
            end
        elseif m == "Closures" and q ~= "" then
            for _, cl in ipairs(Hydroxide.ScanClosures(q)) do
                table.insert(items, { label = "[Closure] " .. cl.Name, copy = cl.Name })
                if #items >= 80 then break end
            end
        elseif m == "Scripts" then
            for _, sc in ipairs(Hydroxide.ScanScripts(q)) do
                table.insert(items, { label = "[Script] " .. sc:GetFullName(), copy = DataToCode.GetInstancePath(sc) })
                if #items >= 80 then break end
            end
        elseif m == "Modules" then
            for _, md in ipairs(Hydroxide.ScanModules(q)) do
                table.insert(items, { label = "[Module] " .. md.Path, copy = md.Path })
                if #items >= 80 then break end
            end
        end

        for _, it in ipairs(items) do
            local row = Instance.new("TextButton")
            row.Size = UDim2.new(1, -6, 0, 26)
            row.BackgroundColor3 = Color3.fromRGB(34, 31, 48)
            row.Text = "  " .. it.label
            row.TextColor3 = Color3.fromRGB(225, 220, 245)
            row.Font = Enum.Font.Code
            row.TextSize = 10
            row.TextXAlignment = Enum.TextXAlignment.Left
            row.BorderSizePixel = 0
            row.ZIndex = 13
            row.Parent = ResultScroll
            row.Activated:Connect(function()
                if Exec.setclipboard then Exec.setclipboard(it.copy); SonnerNotify("Copied", it.copy) end
            end)
        end
    end

    ScanModeBtn.Activated:Connect(function()
        modeIdx = (modeIdx % #modes) + 1
        ScanModeBtn.Text = "Scan: " .. modes[modeIdx]
        runBrowserSearch()
    end)
    SearchBox.FocusLost:Connect(runBrowserSearch)
end

--══════════════ PAGE 3: HYDROXIDE ══════════════
do
    local DiagBox = Instance.new("TextBox")
    DiagBox.Size = UDim2.new(1, 0, 1, 0)
    DiagBox.BackgroundColor3 = Color3.fromRGB(20, 18, 30)
    DiagBox.TextColor3 = Color3.fromRGB(185, 225, 255)
    DiagBox.Font = Enum.Font.Code
    DiagBox.TextSize = 11
    DiagBox.TextXAlignment = Enum.TextXAlignment.Left
    DiagBox.TextYAlignment = Enum.TextYAlignment.Top
    DiagBox.MultiLine = true
    DiagBox.TextEditable = false
    DiagBox.ClearTextOnFocus = false
    DiagBox.ZIndex = 12
    DiagBox.Parent = HydroxidePage
    Instance.new("UICorner", DiagBox).CornerRadius = UDim.new(0, 8)

    local lines = { "=== EXECUTOR CAPABILITY MATRIX ===" }
    for k, ok in pairs(Exec.Capabilities) do
        table.insert(lines, string.format("%-22s : %s", k, ok and "SUPPORTED" or "MISSING"))
    end
    table.sort(lines)
    DiagBox.Text = table.concat(lines, "\n")
end

--══════════════ PAGE 4: SETTINGS ══════════════
do
    local layout = Instance.new("UIListLayout", SettingsPage)
    layout.Padding = UDim.new(0, 8)

    local function makeSettingBtn(text, cb)
        local b = Instance.new("TextButton")
        b.Size = UDim2.new(1, 0, 0, 32)
        b.BackgroundColor3 = Color3.fromRGB(38, 34, 56)
        b.Text = text
        b.TextColor3 = Color3.new(1, 1, 1)
        b.Font = Enum.Font.GothamBold
        b.TextSize = 12
        b.BorderSizePixel = 0
        b.ZIndex = 12
        b.Parent = SettingsPage
        Instance.new("UICorner", b).CornerRadius = UDim.new(0, 6)
        b.Activated:Connect(function() cb(b) end)
        return b
    end

    makeSettingBtn("Path Mode: " .. Spectre.State.PathMode, function(b)
        local order = { "WaitForChild", "Dot", "FindFirstChild" }
        local idx = table.find(order, Spectre.State.PathMode) or 1
        Spectre.State.PathMode = order[(idx % #order) + 1]
        b.Text = "Path Mode: " .. Spectre.State.PathMode
    end)

    makeSettingBtn("AutoBlock: " .. (Spectre.State.AutoBlockEnabled and "ON" or "OFF"), function(b)
        Spectre.State.AutoBlockEnabled = not Spectre.State.AutoBlockEnabled
        b.Text = "AutoBlock: " .. (Spectre.State.AutoBlockEnabled and "ON" or "OFF")
    end)

    makeSettingBtn("AutoBlock Threshold: " .. tostring(Spectre.State.AutoBlockThreshold), function(b)
        local presets = { 30, 60, 120, 240, 500 }
        local idx = table.find(presets, Spectre.State.AutoBlockThreshold) or 2
        Spectre.State.AutoBlockThreshold = presets[(idx % #presets) + 1]
        b.Text = "AutoBlock Threshold: " .. tostring(Spectre.State.AutoBlockThreshold)
    end)

    makeSettingBtn("DoNotStackArgs: " .. (Spectre.State.DoNotStackArgs and "ON" or "OFF"), function(b)
        Spectre.State.DoNotStackArgs = not Spectre.State.DoNotStackArgs
        b.Text = "DoNotStackArgs: " .. (Spectre.State.DoNotStackArgs and "ON" or "OFF")
    end)

    makeSettingBtn("Max Remotes: " .. tostring(Spectre.State.MaxRemotes), function(b)
        local presets = { 100, 200, 400, 800, 1600 }
        local idx = table.find(presets, Spectre.State.MaxRemotes) or 2
        Spectre.State.MaxRemotes = presets[(idx % #presets) + 1]
        b.Text = "Max Remotes: " .. tostring(Spectre.State.MaxRemotes)
    end)

    makeSettingBtn("Save Settings", function()
        local ok = Storage.SaveSettings()
        SonnerNotify("Settings", ok and "Tersimpan" or "Gagal menyimpan (storage tidak tersedia)")
    end)

    makeSettingBtn("Load Settings", function()
        local ok = Storage.LoadSettings()
        SonnerNotify("Settings", ok and "Dimuat" or "Gagal memuat / file tidak ada")
    end)

    makeSettingBtn("Enable Teleport Persistence", function()
        local ok = Spectre.EnableTeleportPersistence("--[[ tempel script di sini ]]")
        SonnerNotify("Persistence", ok and "queue_on_teleport diaktifkan" or "Tidak didukung executor")
    end)
end

--══════════════ 9. AUTO-INSTALL HOOKS + HANDLER TOMBOL ══════════════
-- [FIX #2] Spy engine dijalankan otomatis setelah UI siap
Scheduler.Spawn(function()
    task.wait(0.75)
    if not Spectre.Running then return end
    local ok, err = pcall(SpyEngine.InstallHooks)
    if ok then
        BrandLbl.Text = "SPECTRE-SPY  |  Backend: " .. Spectre.State.SelectedBackend
        SonnerNotify("Spy Engine", "Backend aktif: " .. Spectre.State.SelectedBackend)
    else
        SonnerNotify("Spy Engine", "Gagal: " .. tostring(err))
    end
end)

-- [FIX #3 / #13] Close/Minimize/Maximize handlers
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

--══════════════ 10. UNLOAD (FIX #3) ══════════════
function Spectre.Unload()
    if not Spectre.Running then return end
    Spectre.Running = false
    Scheduler.Active = false

    pcall(SpyEngine.CleanupHooks)
    pcall(Hydroxide.Hook.clear)

    for _, conn in ipairs(Spectre.Connections) do
        pcall(function() conn:Disconnect() end)
    end
    table.clear(Spectre.Connections)

    pcall(cleanupThreads)

    pcall(Storage.SaveSettings)

    -- GUI & highlight
    pcall(function()
        if ScreenGui and ScreenGui.Parent then ScreenGui:Destroy() end
    end)
    pcall(function()
        if ActiveHighlight and ActiveHighlight.Parent then ActiveHighlight:Destroy() end
    end)

    table.clear(Spectre.Threads)
    table.clear(Spectre.Logs)
    table.clear(Spectre.LogOrder)
    table.clear(Spectre.State.RateCounters)

    if _ENV_ROOT.__SPECTRE_SPY_INSTANCE == Spectre then
        _ENV_ROOT.__SPECTRE_SPY_INSTANCE = nil
    end

    print("[SPECTRE-SPY] Unloaded bersih.")
end

--══════════════ 11. EKSPOR API ══════════════
print(string.format("[SPECTRE-SPY] v%s loaded. Backend akan diinisialisasi otomatis.", Spectre.Version))
return Spectre
