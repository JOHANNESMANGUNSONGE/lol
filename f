--!nocheck
-- Guard: pastikan dijalankan di executor yang mendukung API RemoteSpy
local REQUIRED_FUNCS = {"getgenv", "getrawmetatable", "getnamecallmethod", "newcclosure", "setreadonly", "checkcaller"}
local missing = {}
for _, name in ipairs(REQUIRED_FUNCS) do
    local ok, fn = pcall(function()
        local env = (type(getgenv) == "function" and getgenv()) or nil
        if type(env) == "table" and type(env[name]) == "function" then
            return env[name]
        end
        return _G[name]
    end)
    if not ok or type(fn) ~= "function" then
        table.insert(missing, name)
    end
end
if #missing > 0 then
    warn("[RemoteSpy] Fungsi executor tidak tersedia: " .. table.concat(missing, ", "))
    warn("[RemoteSpy] Jalankan script ini di Delta Executor, bukan Roblox Studio / LocalScript.")
    return
end

local Players = game:GetService("Players")

local GEnv = (type(getgenv) == "function" and getgenv()) or _G

-- Hentikan duplikasi jika script dijalankan ulang
if type(GEnv.__RemoteSpyUnload) == "function" then
	pcall(GEnv.__RemoteSpyUnload)
end

-- =====================================================================
-- TAHAP 1: REFERENSI API (173-178 & fallback)
-- =====================================================================
local getrawmetatable_fn = GEnv.getrawmetatable or getrawmetatable
local setreadonly_fn = GEnv.setreadonly or setreadonly
local getnamecallmethod_fn = GEnv.getnamecallmethod or getnamecallmethod
local checkcaller_fn = GEnv.checkcaller or checkcaller
local newcclosure_fn = GEnv.newcclosure or newcclosure
local hookmetamethod_fn = (type(GEnv.hookmetamethod) == "function" and GEnv.hookmetamethod)
	or (type(hookmetamethod) == "function" and hookmetamethod)
	or nil

-- =====================================================================
-- TAHAP 2: INISIALISASI TABEL KONTROL & RIWAYAT DI getgenv()
-- =====================================================================
local MAX_HISTORY = 300
local MAX_TABLE_DEPTH = 4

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
		bucket.count += 1
		return true
	end
	return false
end

-- =====================================================================
-- LAPISAN 2: SERIALIZER & RIWAYAT (ITEM 41-48, 66-121)
-- =====================================================================
local function escapeLuaString(s)
	local ok, encoded = pcall(function()
		return string.format("%q", s)
	end)
	if ok and type(encoded) == "string" then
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
			guard += 1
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
	return (ok and type(result) == "string") and result or ("game --[[" .. tostring(inst) .. "]]")
end

local function serializeValue(val, depth, visited)
	local d = depth or 0
	local seen = visited or {}
	local t = typeof(val)

	if t == "nil" then
		return "nil"
	elseif t == "boolean" or t == "number" then
		return tostring(val)
	elseif t == "string" then
		return escapeLuaString(val)
	elseif t == "Instance" then
		return getInstancePath(val)
	elseif t == "Vector3" then
		return string.format("Vector3.new(%s, %s, %s)", tostring(val.X), tostring(val.Y), tostring(val.Z))
	elseif t == "Vector2" then
		return string.format("Vector2.new(%s, %s)", tostring(val.X), tostring(val.Y))
	elseif t == "CFrame" then
		local ok, comps = pcall(function()
			return { val:GetComponents() }
		end)
		if ok and #comps >= 12 then
			local strComps = {}
			for i = 1, 12 do
				strComps[i] = tostring(comps[i])
			end
			return "CFrame.new(" .. table.concat(strComps, ", ") .. ")"
		end
		return "CFrame.new()"
	elseif t == "Color3" then
		return string.format("Color3.new(%s, %s, %s)", tostring(val.R), tostring(val.G), tostring(val.B))
	elseif t == "UDim" then
		return string.format("UDim.new(%s, %s)", tostring(val.Scale), tostring(val.Offset))
	elseif t == "UDim2" then
		return string.format("UDim2.new(%s, %s, %s, %s)", tostring(val.X.Scale), tostring(val.X.Offset), tostring(val.Y.Scale), tostring(val.Y.Offset))
	elseif t == "EnumItem" then
		return tostring(val)
	elseif t == "buffer" then
		local okLen, len = pcall(buffer.len, val)
		return okLen and string.format("--[[buffer len=%d]]", len) or "--[[buffer]]"
	elseif t == "function" then
		local okInfo, info = pcall(debug.info, val, "n")
		local fnName = (okInfo and type(info) == "string" and info ~= "") and info or "anonymous"
		return string.format("--[[function: %s]]", fnName)
	elseif t == "table" then
		if d >= MAX_TABLE_DEPTH then
			return "{--[[max_depth]]}"
		end
		if seen[val] then
			return "{--[[cycle]]}"
		end
		seen[val] = true

		local parts = {}
		local count = 0
		for k, v in pairs(val) do
			count += 1
			if count > 40 then
				table.insert(parts, "--[[truncated]]")
				break
			end
			local kStr = (type(k) == "string" and k:match("^[%a_][%w_]*$"))
				and (k .. " = ")
				or ("[" .. serializeValue(k, d + 1, seen) .. "] = ")
			table.insert(parts, kStr .. serializeValue(v, d + 1, seen))
		end

		seen[val] = nil
		return "{ " .. table.concat(parts, ", ") .. " }"
	else
		return string.format("--[[%s: %s]]", t, tostring(val))
	end
end

local function serializeArgs(args)
	if #args == 0 then
		return ""
	end
	local out = {}
	for i = 1, #args do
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

local function pushHistory(entry)
	local history = GEnv.__remoteHistory
	table.insert(history, entry)
	if #history > MAX_HISTORY then
		table.remove(history, 1)
	end

	local key = entry.fullName or entry.name or "Unknown"
	GEnv.__remoteByName[key] = GEnv.__remoteByName[key] or {}
	table.insert(GEnv.__remoteByName[key], entry)
	if #GEnv.__remoteByName[key] > 100 then
		table.remove(GEnv.__remoteByName[key], 1)
	end
end

-- =====================================================================
-- LAPISAN 3: KONTROL (BLOCKLIST, IGNORELIST, FILTER, REPLAY)
-- =====================================================================
local function isListed(tbl, name, fullName)
	return tbl[name] == true or tbl[fullName] == true
end

local function evaluateFilters(remoteName, fullName, args)
	local filters = GEnv.__filters
	if type(filters) ~= "table" then
		return nil
	end
	for _, flt in ipairs(filters) do
		if type(flt) == "table" then
			local targetMatch = (flt.remote == nil) or (flt.remote == remoteName) or (flt.remote == fullName)
			if targetMatch then
				local idx = flt.argIndex or 1
				local actual = args[idx]
				local expected = flt.expected
				local op = flt.op or "=="
				local matched = (op == "==") and (actual == expected)
					or (op == "~=") and (actual ~= expected)
					or false
				if matched and (flt.action == "block" or flt.action == "ignore") then
					return flt.action
				end
			end
		end
	end
	return nil
end

local function recordCall(remote, method, rawArgs)
	if not GEnv.__spyEnabled then
		return
	end
	if method == "OnClientEvent" and not GEnv.__logClientEvents then
		return
	end

	local okMeta, name, fullName, path = pcall(function()
		return remote.Name, remote:GetFullName(), getInstancePath(remote)
	end)
	if not okMeta then
		return
	end

	local rateKey = fullName .. ":" .. method
	if not allowRate(rateKey, 60) then
		return
	end

	local okSer, serialized = pcall(serializeArgs, rawArgs)
	local entry = {
		name = name,
		fullName = fullName,
		path = path,
		className = remote.ClassName,
		method = method,
		time = os.clock(),
		argsSerialized = okSer and serialized or "<?>",
		argCount = #rawArgs,
		isReplay = GEnv.__replaying == true,
	}
	entry.code = buildCallCode(entry)

	pushHistory(entry)
end

GEnv.ReplayEntry = function(entry, times, delaySec)
	if type(entry) ~= "table" or type(entry.path) ~= "string" then
		return false
	end
	local count = math.clamp(tonumber(times) or 1, 1, 25)
	local waitTime = math.max(tonumber(delaySec) or 0.05, 0.01)

	task.spawn(function()
		for _ = 1, count do
			if not allowRate("replay:" .. entry.path, 20) then
				break
			end
			GEnv.__replaying = true
			pcall(function()
				local fn = loadstring(entry.code)
				if type(fn) == "function" then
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
-- TAHAP 3: SATU HOOK __namecall GLOBAL (LAPISAN 1)
-- =====================================================================
local WATCHED_METHODS = {
	FireServer = true,
	InvokeServer = true,
	fireServer = true,
	invokeServer = true,
}

local WATCHED_CLASSES = {
	RemoteEvent = true,
	RemoteFunction = true,
	UnreliableRemoteEvent = true,
}

local mt = getrawmetatable_fn(game)
local oldNameCall = mt.__namecall
local hookInstalled = false

local function namecallHandler(self, ...)
	if checkcaller_fn() then
		return oldNameCall(self, ...)
	end

	local method = getnamecallmethod_fn()
	if type(method) ~= "string" or not WATCHED_METHODS[method] then
		return oldNameCall(self, ...)
	end

	if typeof(self) ~= "Instance" then
		return oldNameCall(self, ...)
	end
	local okClass, className = pcall(function()
		return self.ClassName
	end)
	if not okClass or not WATCHED_CLASSES[className] then
		return oldNameCall(self, ...)
	end

	local okNames, remoteName, fullName = pcall(function()
		return self.Name, self:GetFullName()
	end)
	remoteName = okNames and remoteName or ""
	fullName = okNames and fullName or ""

	if isListed(GEnv.__blocklist, remoteName, fullName) then
		return nil
	end
	if isListed(GEnv.__ignorelist, remoteName, fullName) then
		return oldNameCall(self, ...)
	end

	local varargs = table.pack(...)
	local filterAction = evaluateFilters(remoteName, fullName, varargs)
	if filterAction == "block" then
		return nil
	elseif filterAction == "ignore" then
		return oldNameCall(self, ...)
	end

	pcall(recordCall, self, method, varargs)
	return oldNameCall(self, ...)
end

local wrappedHook = newcclosure_fn(namecallHandler)

if hookmetamethod_fn then
	pcall(function()
		hookmetamethod_fn(game, "__namecall", wrappedHook)
		hookInstalled = true
	end)
end

if not hookInstalled then
	if setreadonly_fn then
		pcall(setreadonly_fn, mt, false)
	end
	local okRaw = pcall(function()
		rawset(mt, "__namecall", wrappedHook)
		hookInstalled = true
	end)
	if setreadonly_fn then
		pcall(setreadonly_fn, mt, true)
	end
	if not okRaw then
		warn("[RemoteSpy] Gagal memasang hook __namecall.")
		return
	end
end

GEnv.__RemoteSpyUnload = function()
	GEnv.__spyEnabled = false
	if setreadonly_fn then
		pcall(setreadonly_fn, mt, false)
	end
	pcall(function()
		rawset(mt, "__namecall", oldNameCall)
	end)
	if setreadonly_fn then
		pcall(setreadonly_fn, mt, true)
	end
end

print("[RemoteSpy] Aktif. Log tersimpan di getgenv().__remoteHistory")
```[cite: 1, 2]

Jika saat diuji di Delta muncul pesan warning atau error tertentu, kirimkan pesan persisnya agar kita perbaiki bagian tersebut.

<FollowUp label="Apakah muncul warning atau error saat dijalankan?" query="Saat dijalankan muncul pesan ini: "/>
