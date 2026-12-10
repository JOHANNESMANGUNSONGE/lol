--!nocheck
-- RemoteSpy minimalis — pola SimpleSpy
-- Outgoing: hookmetamethod __namecall
-- Incoming: getconnections + hookfunction

-- Guard (akses langsung, bukan _G[name])
if typeof(getgenv) ~= "function" then warn("[SPY] no getgenv"); return end
if typeof(getconnections) ~= "function" then warn("[SPY] no getconnections"); return end
if typeof(hookfunction) ~= "function" then warn("[SPY] no hookfunction"); return end
if typeof(hookmetamethod) ~= "function" then warn("[SPY] no hookmetamethod"); return end
if typeof(newcclosure) ~= "function" then warn("[SPY] no newcclosure"); return end
if typeof(getnamecallmethod) ~= "function" then warn("[SPY] no getnamecallmethod"); return end
if typeof(checkcaller) ~= "function" then warn("[SPY] no checkcaller"); return end

local GEnv = getgenv()
GEnv.SPY_LOG = GEnv.SPY_LOG or {}
local MAX_LOG = 200

local function simpleStr(v)
    local t = typeof(v)
    if t == "string" then return string.format("%q", v)
    elseif t == "number" or t == "boolean" or t == "nil" then return tostring(v)
    elseif t == "Instance" then
        local ok, p = pcall(function() return v:GetFullName() end)
        return ok and p or "<Instance>"
    elseif t == "Vector3" then
        return string.format("Vector3(%s,%s,%s)", v.X, v.Y, v.Z)
    elseif t == "CFrame" then
        local p = v.Position
        return string.format("CFrame(%s,%s,%s)", p.X, p.Y, p.Z)
    elseif t == "Color3" then
        return string.format("Color3(%s,%s,%s)", v.R, v.G, v.B)
    elseif t == "EnumItem" then
        return tostring(v)
    else
        return "<" .. t .. ">"
    end
end

local function log(remote, method, args)
    local okName, name = pcall(function() return remote:GetFullName() end)
    name = okName and name or "<remote>"
    local n = args.n or #args
    local parts = {}
    for i = 1, n do
        parts[i] = simpleStr(args[i])
    end
    local entry = {
        name = name,
        method = method,
        args = table.concat(parts, ", "),
        time = os.clock(),
    }
    table.insert(GEnv.SPY_LOG, entry)
    if #GEnv.SPY_LOG > MAX_LOG then table.remove(GEnv.SPY_LOG, 1) end
    print(string.format("[SPY] %s %s | %s", name, method, entry.args))
end

-- ============ 1. OUTGOING (SimpleSpy pattern) ============
local OldNamecall
local okHook = pcall(function()
    OldNamecall = hookmetamethod(game, "__namecall", newcclosure(function(self, ...)
        local args = table.pack(...)
        pcall(function()
            if checkcaller() then return end
            local method = getnamecallmethod()
            if method == "FireServer" or method == "InvokeServer" then
                log(self, method, args)
            end
        end)
        return OldNamecall(self, ...)
    end))
end)

if not okHook or typeof(OldNamecall) ~= "function" then
    warn("[SPY] outgoing hook gagal — incoming tetap jalan")
end

-- ============ 2. INCOMING (getconnections) ============
local hooked = {}
local function hookCallback(remote, method, cb)
    if typeof(cb) ~= "function" then return end
    if hooked[cb] then return end
    hooked[cb] = true
    local original
    original = hookfunction(cb, function(...)
        local args = table.pack(...)
        pcall(function() log(remote, method, args) end)
        return original(...)
    end)
end

local function scanIncoming()
    for _, obj in ipairs(game:GetDescendants()) do
        if obj:IsA("RemoteEvent") then
            local ok, conns = pcall(getconnections, obj.OnClientEvent)
            if ok and type(conns) == "table" then
                for _, c in ipairs(conns) do
                    if c.Function then
                        pcall(hookCallback, obj, "OnClientEvent", c.Function)
                    end
                end
            end
        elseif obj:IsA("RemoteFunction") then
            local ok, conns = pcall(getconnections, obj.OnClientInvoke)
            if ok and type(conns) == "table" then
                for _, c in ipairs(conns) do
                    if c.Function then
                        pcall(hookCallback, obj, "OnClientInvoke", c.Function)
                    end
                end
            end
        end
    end
end

task.spawn(function()
    pcall(scanIncoming)
    while true do
        task.wait(5)
        pcall(scanIncoming)
    end
end)

-- ============ 3. API publik ============
GEnv.SPY_View = function(limit)
    local n = #GEnv.SPY_LOG
    local s = math.max(1, n - (limit or n) + 1)
    for i = s, n do
        local e = GEnv.SPY_LOG[i]
        print(string.format("[%d] %s %s | %s", i, e.name, e.method, e.args))
    end
end

GEnv.SPY_Clear = function()
    GEnv.SPY_LOG = {}
    print("[SPY] log dibersihkan")
end

print("[SPY] aktif")
print("[SPY] SPY_View(n) | SPY_Clear()")
