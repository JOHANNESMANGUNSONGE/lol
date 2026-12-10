--!strict
-- RemoteSpy Core (Lapisan 1 - 3) untuk Delta Executor
-- Mengikuti urutan: Cek API -> Tabel getgenv() -> 1 Hook __namecall -> Serializer & Riwayat -> Kontrol

local Players = game:GetService("Players")

local GEnv: {[string]: any} = (typeof(getgenv) == "function" and getgenv()) or _G

-- Hentikan duplikasi jika script dijalankan ulang
if typeof(GEnv.__RemoteSpyUnload) == "function" then
	pcall(GEnv.__RemoteSpyUnload)
end

-- =====================================================================
-- TAHAP 1: CEK API (173-178 & fallback)
-- =====================================================================
local getrawmetatable_fn = (typeof(getrawmetatable) == "function") and getrawmetatable or nil
local setreadonly_fn = (typeof(setreadonly) == "function") and setreadonly or nil
local getnamecallmethod_fn = (typeof(getnamecallmethod) == "function") and getnamecallmethod or nil
local checkcaller_fn = (typeof(checkcaller) == "function") and checkcaller or function() return false end
local newcclosure_fn = (typeof(newcclosure) == "function") and newcclosure or function(f) return f end
local hookmetamethod_fn = (typeof(hookmetamethod) == "function") and hookmetamethod or nil

if not (getrawmetatable_fn and getnamecallmethod_fn) then
	warn("[RemoteSpy] API metatable dasar tidak tersedia di executor ini.")
	return
end

-- =====================================================================
-- TAHAP 2: INISIALISASI TABEL KONTROL & RIWAYAT DI getgenv()
-- =====================================================================
local MAX_HISTORY = 300
local MAX_TABLE_DEPTH = 4

GEnv.__blocklist = GEnv.__blocklist or {}          -- [remoteName atau fullName] = true
GEnv.__ignorelist = GEnv.__ignorelist or {}        -- [remoteName atau fullName] = true
GEnv.__filters = GEnv.__filters or {}              -- array of { remote: string?, argIndex: number?, expected: any, op: "=="|"~=", action: "block"|"ignore" }
GEnv.__remoteHistory = GEnv.__remoteHistory or {}    -- array of log entries
GEnv.__remoteByName = GEnv.__remoteByName or {}      -- [key] = array of log entries
GEnv.__spyEnabled = (GEnv.__spyEnabled == nil) and true or GEnv.__spyEnabled
GEnv.__logClientEvents = (GEnv.__logClientEvents == nil) and true or GEnv.__logClientEvents
GEnv.__replaying = false

local RateBuckets: {[string]: {count: number, resetAt: number}} = {}

local function allowRate(key: string, maxPerSec: number): boolean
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
local function escapeLuaString(s: string): string
	local ok, encoded = pcall(function()
		return string.format("%q", s)
	end)
	if ok and typeof(encoded) == "string" then
		return encoded
	end
	return '"' .. tostring(s):gsub("\\", "\\\\"):gsub('"', '\\"'):gsub("\n", "\\n") .. '"'
end

local function getInstancePath(inst: Instance): string
	local ok, result = pcall(function()
		local parts: {string} = {}
		local curr: Instance? = inst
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
	return (ok and typeof(result) == "string") and result or ("game --[[" .. tostring(inst) .. "]]")
end

local function serializeValue(val: any, depth: number?, visited: {[table]: boolean}?): string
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
		return getInstancePath(val :: Instance)
	elseif t == "Vector3" then
		local v = val :: Vector3
		return string.format("Vector3.new(%s, %s, %s)", tostring(v.X), tostring(v.Y), tostring(v.Z))
	elseif t == "Vector2" then
		local v = val :: Vector2
		return string.format("Vector2.new(%s, %s)", tostring(v.X), tostring(v.Y))
	elseif t == "CFrame" then
		local ok, comps = pcall(function()
			return { (val :: CFrame):GetComponents() }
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
		local c = val :: Color3
		return string.format("Color3.new(%s, %s, %s)", tostring(c.R), tostring(c.G), tostring(c.B))
	elseif t == "UDim" then
		local u = val :: UDim
		return string.format("UDim.new(%s, %s)", tostring(u.Scale), tostring(u.Offset))
	elseif t == "UDim2" then
		local u = val :: UDim2
		return string.format("UDim2.new(%s, %s, %s, %s)", tostring(u.X.Scale), tostring(u.X.Offset), tostring(u.Y.Scale), tostring(u.Y.Offset))
	elseif t == "EnumItem" then
		return tostring(val)
	elseif t == "buffer" then
		local okLen, len = pcall(buffer.len, val)
		return okLen and string.format("--[[buffer len=%d]]", len) or "--[[buffer]]"
	elseif t == "function" then
		local okInfo, info = pcall(debug.info, val, "n")
		local fnName = (okInfo and typeof(info) == "string" and info ~= "") and info or "anonymous"
		return string.format("--[[function: %s]]", fnName)
	elseif t == "table" then
		if d >= MAX_TABLE_DEPTH then
			return "{--[[max_depth]]}"
		end
		if seen[val] then
			return "{--[[cycle]]}"
		end
		seen[val] = true

		local parts: {string} = {}
		local count = 0
		for k, v in pairs(val) do
			count += 1
			if count > 40 then
				table.insert(parts, "--[[truncated]]")
				break
			end
			local kStr = (typeof(k) == "string" and k:match("^[%a_][%w_]*$"))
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

local function serializeArgs(args: {any}): string
	if #args == 0 then
		return ""
	end
	local out: {string} = {}
	for i = 1, #args do
		local ok, res = pcall(serializeValue, args[i], 0, {})
		out[i] = ok and res or "<?>"
	end
	return table.concat(out, ", ")
end

local function buildCallCode(entry: {[string]: any}): string
	local path = entry.path or "game.ReplicatedStorage.Remote"
	local method = entry.method or "FireServer"
	local argsCode = entry.argsSerialized or ""
	return string.format("%s:%s(%s)", path, method, argsCode)
end

local function pushHistory(entry: {[string]: any})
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
local function isListed(tbl: {[string]: boolean}, name: string, fullName: string): boolean
	return tbl[name] == true or tbl[fullName] == true
end

local function evaluateFilters(remoteName: string, fullName: string, args: {any}): string?
	local filters = GEnv.__filters
	if typeof(filters) ~= "table" then
		return nil
	end
	for _, flt in ipairs(filters) do
		if typeof(flt) == "table" then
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

local function recordCall(remote: Instance, method: string, rawArgs: {any})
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

-- Helper replay aman (menghindari loop via flag __replaying)
GEnv.ReplayEntry = function(entry: {[string]: any}, times: number?, delaySec: number?): boolean
	if typeof(entry) ~= "table" or typeof(entry.path) ~= "string" then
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
-- TAHAP 3: SATU HOOK __namecall GLOBAL (LAPISAN 1)
-- =====================================================================
local WATCHED_METHODS: {[string]: boolean} = {
	FireServer = true,
	InvokeServer = true,
	fireServer = true,
	invokeServer = true,
}

local WATCHED_CLASSES: {[string]: boolean} = {
	RemoteEvent = true,
	RemoteFunction = true,
	UnreliableRemoteEvent = true,
}

local mt = getrawmetatable_fn(game)
local oldNameCall = mt.__namecall
local hookInstalled = false

local function namecallHandler(self: any, ...: any): any
	-- LANGKAH 1: lewati panggilan dari skrip sendiri agar tidak loop
	if checkcaller_fn() then
		return oldNameCall(self, ...)
	end

	-- LANGKAH 2: cek nama method
	local method = getnamecallmethod_fn()
	if typeof(method) ~= "string" or not WATCHED_METHODS[method] then
		return oldNameCall(self, ...)
	end

	-- LANGKAH 3: verifikasi Instance & ClassName secara aman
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

	-- LANGKAH 4: cek blocklist & ignorelist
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

	-- LANGKAH 5: catat ke Lapisan 2 dalam pcall
	pcall(recordCall, self, method, varargs)

	-- LANGKAH 6: selalu kembalikan panggilan asli di akhir
	return oldNameCall(self, ...)
end

local wrappedHook = newcclosure_fn(namecallHandler)

if hookmetamethod_fn then
	local okHook = pcall(function()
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

---

### Cara Memakai & Langkah Berikutnya
* **Melihat hasil tangkapan sebelum GUI dibuat:** Setelah script jalan dan remote di game terpicu, log masuk ke `getgenv().__remoteHistory` (tiap entri punya `name`, `fullName`, `path`, `method`, `argsSerialized`, dan `code` siap replay)[cite: 1, 2].
* **Memblokir / mengabaikan remote:** Tambahkan nama atau path remote ke `getgenv().__blocklist["NamaRemote"] = true` atau `getgenv().__ignorelist["NamaRemote"] = true`[cite: 1, 2].
* **Melepas hook:** Panggil `getgenv().__RemoteSpyUnload()` untuk mengembalikan `__namecall` ke fungsi aslinya[cite: 1].

Kalau kamu ingin lanjutkan ke **TAHAP 7–8** pada panduan (misalnya menambahkan **GUI ringan** pembaca `__remoteHistory`, fitur **copy clipboard**, atau **hook tambahan tertentu** dari daftar), beri tahu saja bagian mana yang mau ditambahkan berikutnya[cite: 1, 2].

<FollowUp label="Lanjut tambah GUI ringan atau fitur tertentu dari daftar?" query="Tambahkan GUI ringan yang membaca getgenv().__remoteHistory serta tombol block, ignore, dan replay."/>
