local __lt = (function()
	local globalEnv = (getgenv and getgenv()) or _G or {};
	local sharedEnv = rawget(_G, "shared");
	local cacheHost = type(sharedEnv) == "table" and sharedEnv or (type(globalEnv) == "table" and globalEnv or nil);
	if cacheHost then
		local cached = rawget(cacheHost, "__lt_service_resolver");
		if type(cached) == "table" then
			return cached;
		end;
	end;
	local loader = loadstring or load;
	if type(loader) ~= "function" then
		error("Service resolver loader unavailable");
	end;
	local resolver = loader(game:HttpGet("https://ltseverydayyou.gitlab.io/ServiceResolver.luau"), "@ServiceResolver.luau");
	if type(resolver) ~= "function" then
		error("Service resolver failed to compile");
	end;
	local loaded = resolver();
	if type(loaded) ~= "table" then
		error("Service resolver failed to load");
	end;
	if cacheHost then
		cacheHost.__lt_service_resolver = loaded;
	end;
	return loaded;
end)();
local __NAUIProtector = (function()
	local globalEnv = (getgenv and getgenv()) or _G or {};
	local sharedEnv = rawget(_G, "shared");
	local cacheHost = type(sharedEnv) == "table" and sharedEnv or (type(globalEnv) == "table" and globalEnv or nil);
	if cacheHost then
		local cached = rawget(cacheHost, "__lt_ui_protector");
		if type(cached) == "table" then
			return cached;
		end;
	end;
	local loader = loadstring or load;
	if type(loader) ~= "function" then
		return nil;
	end;
	local okSource, source = pcall(function()
		return game:HttpGet("https://ltseverydayyou.gitlab.io/UIprotector.luau");
	end);
	if not okSource or type(source) ~= "string" or source == "" then
		return nil;
	end;
	local chunk = loader(source, "@UIprotector.luau");
	if type(chunk) ~= "function" then
		return nil;
	end;
	local okLoaded, loaded = pcall(chunk);
	if okLoaded and type(loaded) == "table" then
		if cacheHost then
			cacheHost.__lt_ui_protector = loaded;
		end;
		return loaded;
	end;
	return nil;
end)();
local __NAOriginalGetHui = gethui;
local gethui = function()
	if __NAUIProtector and type(__NAUIProtector.huiGrabber) == "function" then
		local ok, ui = pcall(__NAUIProtector.huiGrabber);
		if ok and typeof(ui) == "Instance" then
			return ui;
		end;
	end;
	if type(__NAOriginalGetHui) == "function" then
		local ok, ui = pcall(__NAOriginalGetHui);
		if ok then
			return ui;
		end;
	end;
	return nil;
end;
local function __NAProtectUI(gui, options)
	if __NAUIProtector and type(__NAUIProtector.protectUI) == "function" then
		local ok, protected = pcall(__NAUIProtector.protectUI, gui, options);
		if ok and protected then
			return protected;
		end;
	end;
	return nil;
end;

local colorSettings = {
	Main = {
		HeaderColor = Color3.fromRGB(0, 168, 255),
		HeaderShadingColor = Color3.fromRGB(0, 151, 230),
		HeaderTextColor = Color3.fromRGB(47, 54, 64),
		MainBackgroundColor = Color3.fromRGB(47, 54, 64),
		InfoScrollingFrameBgColor = Color3.fromRGB(47, 54, 64),
		ScrollBarImageColor = Color3.fromRGB(127, 143, 166)
	},
	RemoteButtons = {
		BorderColor = Color3.fromRGB(113, 128, 147),
		BackgroundColor = Color3.fromRGB(53, 59, 72),
		TextColor = Color3.fromRGB(220, 221, 225),
		NumberTextColor = Color3.fromRGB(203, 204, 207)
	},
	MainButtons = {
		BorderColor = Color3.fromRGB(113, 128, 147),
		BackgroundColor = Color3.fromRGB(53, 59, 72),
		TextColor = Color3.fromRGB(220, 221, 225)
	},
	Code = {
		BackgroundColor = Color3.fromRGB(35, 40, 48),
		TextColor = Color3.fromRGB(220, 221, 225),
		CreditsColor = Color3.fromRGB(108, 108, 108)
	}
};
local settings = {
	Keybind = "P"
};
if PROTOSMASHER_LOADED then
	(getgenv()).isfile = newcclosure(function(File)
		local Suc = pcall(readfile, File);
		if not Suc then
			return false;
		end;
		return true;
	end);
end;
local function ClonedService(name)
	-- [FIX TS-MIN-SVC] dead `local Service` removed
	local Reference = cloneref or function(reference)
		return reference;
	end;
	return __lt.cs(name, Reference);
end;
local HttpService = ClonedService("HttpService");
-- [PATCH TS-1] settings loader: bungkus pcall + validasi Keybind.
-- Sebelumnya JSONDecode tanpa guard bisa crash script saat load jika file
-- corrupt, dan cek `.Main` tidak masuk akal (settings cuma punya Keybind).
pcall(function()
	if type(isfile) == "function" and type(readfile) == "function" and type(writefile) == "function" then
		if not isfile("ArchelonSpySettings.json") then
			writefile("ArchelonSpySettings.json", __lt.cm("HttpService", "JSONEncode", settings));
		else
			local decoded = __lt.cm("HttpService", "JSONDecode", readfile("ArchelonSpySettings.json"));
			if type(decoded) == "table" and type(decoded.Keybind) == "string" then
				settings = decoded;
			else
				writefile("ArchelonSpySettings.json", __lt.cm("HttpService", "JSONEncode", settings));
			end;
		end;
	end;
end);

-- [PATCH 1] isSynapse sekarang benar-benar cek keberadaan decompile
local function isSynapse()
	return type(decompile) == "function"
end;

local client = (ClonedService("Players")).LocalPlayer;
local G = getgenv and getgenv() or _G;
G.__aspy = G.__aspy or {};
local tstate = G.__aspy;
tstate.RunService = ClonedService("RunService");
-- [FIX U2-CAPS #6] Kapabilitas executor DIPISAH (jangan asumsikan satu API
-- ada -> lainnya ada). Didefinisikan SETELAH tstate dan disimpan sebagai field
-- tstate (zero local main-chunk).
tstate.capabilities = tstate.capabilities or {}
tstate.refreshCapabilities = function()
	local dbg = debug
	tstate.capabilities.decompile = type(decompile) == "function"
	tstate.capabilities.callingScript = type(getcallingscript) == "function"
	tstate.capabilities.debugInfo = type((dbg and (dbg.info or dbg.getinfo)) or getinfo) == "function"
	tstate.capabilities.upvalue = type((dbg and dbg.getupvalue) or getupvalue) == "function" or type(getupvalues) == "function"
	tstate.capabilities.constant = type(getconstants) == "function"
	tstate.capabilities.proto = type(getprotos) == "function"
	return tstate.capabilities
end
tstate.refreshCapabilities()
if tstate.cleanup then
	pcall(tstate.cleanup);
end;
tstate.enabled = true;
-- [INTEGRATION] per-arg conditions (diadaptasi dari Hydroxide RemoteSpy).
-- Keyed by Instance supaya hook bisa lookup O(1) tanpa FindRemote.
tstate.argBlockRules = tstate.argBlockRules or {}
tstate.argIgnoreRules = tstate.argIgnoreRules or {}
local argBlockRules = tstate.argBlockRules
local argIgnoreRules = tstate.argIgnoreRules
-- [INTEGRATION] hex string view (display-only, lihat quoteString)
local hexStringView = false
-- [DEPTH] toggles & storage untuk deep capture
tstate.deepCapture = tstate.deepCapture == nil and true or tstate.deepCapture
local deepCapture = tstate.deepCapture
-- [DEPTH] deep context capture: stack + upvalues + constants dari fungsi
-- pemanggil remote. Inti ClosureSpy/Upvalue/Constant Scanner, pcall-aman,
-- executor API optional (degrade graceful ke ctx.ok=false).
-- FIX: dibungkus function scope — local utk capture TIDAK makan budget
-- local-variable main chunk (limit 200 di Luau/Roblox = penyebab GUI gagal load).
local function buildDeepCapture()
local function getUpvSafe(f, i)
	local dbg = debug
	local getUpv = (dbg and dbg.getupvalue) or getupvalue
	if type(getUpv) ~= "function" then
		return nil
	end
	local ok, n, v = pcall(getUpv, f, i)
	if ok then
		return n, v
	end
	return nil
end
local function captureDeepContext()
	-- [PATCH KRITIK A] Deep Trace jujur:
	-- * debug.info() Luau mengembalikan TUPLE dan format "fSlun" tidak valid
	--   (resmi: s l n a f). Tangani kedua bentuk (tuple Luau / table Lua).
	-- * caller harus punya env terbaca (fe ~= nil) — frame tanpa env DITOLAK.
	-- * ctx.status jujur: OK/PARTIAL/FAIL sesuai kelengkapan hasil.
	local ctx = { ok = false, status = "FAIL" }
	local dbg = debug
	local getInfo = (dbg and (dbg.info or dbg.getinfo)) or getinfo
	if type(getInfo) ~= "function" then
		ctx.status = "FAIL (no debug.info)"
		return ctx
	end
	-- normalisasi hasil: tuple Luau -> {func, source, line, name}
	local function callInfo(level)
		local ok, a, b, c, d = pcall(getInfo, level, "fnsl") -- [FIX TS-DEEP-1] was uppercase S (Luau lowercase only)
		if not ok then
			return nil
		end
		if type(a) == "table" then
			return a
		end
		-- tuple: f=func, n=name, s=source, l=line
		return { func = a, name = b, source = c, short_src = c, currentline = d }
	end
	-- cari fungsi pemanggil: level 2..10, pilih frame TERDALAM yang valid;
	-- frame WAJIB punya env terbaca & bukan script ArchelonSpy sendiri.
	local selfScript = rawget(getfenv and getfenv(2) or {}, "script")
	local caller, cinfo
	for level = 2, 10 do
		local info = callInfo(level)
		if not info then
			break
		end
		local f = info.func
		if type(f) == "function" then
			local okFe, eFe = pcall(getfenv, f)
			local feCand = (okFe and eFe) or nil
			if feCand ~= nil then
				local fScript = rawget(feCand, "script") or nil
				if fScript ~= selfScript then
					caller = f
					cinfo = info
				end
			end
		end
	end
	if type(caller) ~= "function" then
		ctx.status = "FAIL (caller not identified)"
		return ctx
	end
	-- [PATCH KRITIK D2h] simpan fungsi caller utk CLOSURE view (getprotos)
	ctx.caller = caller
	-- [KRITIK A3] ok hanya jika identitas caller + source didapat
	ctx.ok = (cinfo.source or cinfo.short_src) ~= nil
	ctx.source = cinfo.short_src or cinfo.source or "?"
	ctx.line = cinfo.currentline or -1
	ctx.name = (cinfo.name and cinfo.name ~= "") and cinfo.name or cinfo.what or "anonymous"
	-- upvalues: executor bulk API (getupvalues) atau debug.getupvalue loop.
	-- getupvalues(f) return map { [name]=value }; getupvalue(f,i) return n, v.
	-- [FIX U3-DEEPSTATE A] state per-bagian: "ok"|"empty"|"unavailable"|"failed"
	-- — tabel kosong TIDAK lagi dibaca sbg bukti keberhasilan.
	local ups = {}
	local upvState = "unavailable"
	local bulk = getupvalues
	local getUpvOne = (dbg and dbg.getupvalue) or getupvalue
	if type(bulk) == "function" then
		local ok, map = pcall(bulk, caller)
		if ok and type(map) == "table" then
			upvState = "ok"
			for k, v in pairs(map) do -- [FIX TS-DEEP-2] was: for k, v in map do
				if k ~= "env" and k ~= "_ENV" then
					ups[#ups + 1] = { name = tostring(k), value = v }
				end
				if #ups >= 60 then
					break
				end
			end
		else
			upvState = "failed"
		end
	elseif type(getUpvOne) == "function" then
		upvState = "ok"
		for i = 1, 60 do
			local n, v = getUpvSafe(caller, i)
			if not n then
				break
			end
			if n ~= "env" and n ~= "_ENV" then
				ups[#ups + 1] = { name = n, value = v }
			end
		end
	end
	if upvState == "ok" and #ups == 0 then
		upvState = "empty"
	end
	ctx.upvalues = ups
	ctx.upvState = upvState
	-- constants: executor API getconstants(f) return array literal
	-- [FIX U3-DEEPSTATE A] state nyata: tabel di-set HANYA saat panggilan
	-- berhasil; keberadaan tabel = bukti sukses, bukan asumsi.
	local consState = "unavailable"
	if type(getconstants) == "function" then
		local ok, cons = pcall(getconstants, caller)
		if ok and type(cons) == "table" then
			local cl = {}
			for i = 1, math.min(#cons, 96) do
				local c = cons[i]
				local tc = type(c)
				if tc == "string" or tc == "number" or tc == "boolean" then
					cl[#cl + 1] = c
				elseif tc == "userdata" or tc == "table" then
					cl[#cl + 1] = tostring(c)
				end
			end
			ctx.constants = cl
			consState = (#cl == 0) and "empty" or "ok"
		else
			consState = "failed"
		end
	end
	ctx.consState = consState
	-- stack: debug.traceback mulai level 2 (skip frame internal)
	-- [FIX U3-DEEPSTATE A] state nyata utk stack juga.
	local stackState = "unavailable"
	local tb = (dbg and dbg.traceback) or traceback
	if type(tb) == "function" then
		local ok, text = pcall(tb, "", 2)
		if ok and type(text) == "string" then
			ctx.stack = text:sub(1, 4000)
			stackState = (#text > 0) and "ok" or "empty"
		else
			stackState = "failed"
		end
	end
	ctx.stackState = stackState
	-- [KRITIK A3] status jujur berdasarkan kelengkapan hasil, bukan sekadar
	-- caller ditemukan: PARTIAL bila ada bagian yang gagal/terbatas.
	-- [FIX U3-DEEPSTATE A] status FINAL hanya dari state per-bagian nyata:
	-- OK / OK (empty) / PARTIAL / FAIL — tidak ada lagi kesimpulan dari
	-- sekadar "tabel terinisialisasi".
	local sUp, sCons, sStack = ctx.upvState, ctx.consState, ctx.stackState
	if ctx.ok then
		if sUp == "ok" and sCons == "ok" and sStack == "ok" then
			ctx.status = "OK"
		elseif (sUp == "ok" or sUp == "empty") and (sCons == "ok" or sCons == "empty") and (sStack == "ok" or sStack == "empty") then
			-- semua sub-capture BERHASIL dijalankan; hasil memang bisa kosong
			ctx.status = "OK (empty: upv=" .. sUp .. " cons=" .. sCons .. " stack=" .. sStack .. ")"
		else
			-- ada sub-capture yang tidak berjalan (unavailable/failed)
			ctx.status = "PARTIAL (upv=" .. sUp .. " cons=" .. sCons .. " stack=" .. sStack .. ")"
		end
	end
	return ctx
end
return captureDeepContext
end
local captureDeepContext = buildDeepCapture()
local pathMode = "dot";
-- [PATCH TS-2] toUnicode dihapus: dead code (tidak pernah dipanggil).
-- utf8.codes juga bisa throw pada string non-UTF8; quoteString sudah aman
-- handle byte non-ASCII via escape \%03d.
local isA = game.IsA;
-- [PATCH KRITIK C5] referensi native :Fire/:Invoke Bindable utk hooking.
-- Diambil dari instance dummy; gagal -> hook Bindable dinonaktifkan aman.
-- Disimpan di tstate (zero local main-chunk).
tstate.visBindables = tstate.visBindables or {}
tstate.visBindables.baseFire = (function()
	local ok, r = pcall(function()
		return Instance.new("BindableEvent").Fire
	end)
	return ok and r or nil
end)()
tstate.visBindables.baseInvoke = (function()
	local ok, r = pcall(function()
		return Instance.new("BindableFunction").Invoke
	end)
	return ok and r or nil
end)()
local clone = game.Clone;
local hookClone = clonefunction or function(fn)
	return fn
end;
local function setMetatableReadonly(mt, readonly)
	if type(setreadonly) == "function" then
		setreadonly(mt, readonly)
		return true
	end
	if readonly then
		if type(make_readonly) == "function" then
			make_readonly(mt)
			return true
		elseif type(makereadonly) == "function" then
			makereadonly(mt)
			return true
		end
	else
		if type(make_writeable) == "function" then
			make_writeable(mt)
			return true
		elseif type(makewritable) == "function" then
			makewritable(mt)
			return true
		elseif type(makewriteable) == "function" then
			makewriteable(mt)
			return true
		end
	end
	return false
end

local function safeCheckCaller()
	if type(checkcaller) ~= "function" then
		return false
	end
	local ok, result = pcall(checkcaller)
	return ok and result or false
end

local function buildHookMetaMethodFallback()
	if type(getrawmetatable) ~= "function" then
		return nil
	end
	if type(hookfunction) ~= "function" and type(setreadonly) ~= "function" and type(make_writeable) ~= "function" and type(makewritable) ~= "function" and type(makewriteable) ~= "function" then
		return nil
	end
	return function(obj, metamethod, func)
		local mt = getrawmetatable(obj)
		if type(mt) ~= "table" then
			return nil
		end
		local old = mt[metamethod]
		if type(hookfunction) == "function" and type(old) == "function" then
			return hookfunction(old, func)
		end
		setMetatableReadonly(mt, false)
		mt[metamethod] = func
		setMetatableReadonly(mt, true)
		return old
	end
end

local function MeasureText(text, size, font, bounds)
	-- [FIX TS-MIN-TS] unused `ts` removed
	local ok, v = pcall(function()
		return __lt.cm("TextService", "GetTextSize", text, size, font, bounds or Vector2.new(math.huge, math.huge));
	end);
	if ok then
		return v;
	end;
	return Vector2.new(0, 0);
end;

-- [PATCH 6] ResetPlayerGuiOnSpawn deprecated — bungkus pcall
pcall(function()
	(ClonedService("StarterGui")).ResetPlayerGuiOnSpawn = false;
end);

local mouse = (ClonedService("Players")).LocalPlayer:GetMouse();
local function formatChild(parentPath, inst)
	local name = inst.Name;
	local safe = name:match("^[%a_][%w_]*$");
	if pathMode == "dot" and safe then
		return parentPath .. "." .. name;
	end;
	local method = pathMode == "wait" and ":WaitForChild(" or ":FindFirstChild(";
	return parentPath .. method .. string.format("%q", name) .. ")";
end;
local getNilSource = "local function getNil(name, class)\n\tif type(getnilinstances) ~= \"function\" then\n\t\treturn nil\n\tend\n\tfor _, v in next, getnilinstances() do\n\t\tif typeof(v) == \"Instance\" and v.Parent == nil and v.ClassName == class and v.Name == name then\n\t\t\treturn v\n\t\tend\n\tend\nend\n\n";
local function getNilInstance(name, class)
	if type(getnilinstances) ~= "function" then
		return nil
	end
	local ok, list = pcall(getnilinstances)
	if not ok or type(list) ~= "table" then
		return nil
	end
	for _, v in next, list do
		if typeof(v) == "Instance" and v.Parent == nil and v.ClassName == class and v.Name == name then
			return v
		end
	end
	return nil
end
if type(G) == "table" and type(rawget(G, "getNil")) ~= "function" then
	G.getNil = getNilInstance
end
local function getNilInstancesSafe()
	if type(getnilinstances) ~= "function" then
		return {}
	end
	local ok, list = pcall(getnilinstances)
	if ok and type(list) == "table" then
		return list
	end
	return {}
end
local function nilPathForInstance(instance)
	return ("getNil(%q, %q)"):format(tostring(instance.Name or ""), tostring(instance.ClassName or "Instance"))
end
local function GetFullPathOfAnInstance(instance)
	if instance == game then
		return "game";
	end;
	if instance == workspace then
		return "workspace";
	end;
	local parent = instance.Parent;
	if not parent then
		return nilPathForInstance(instance);
	end;
	local parentPath = GetFullPathOfAnInstance(parent);
	if parent == game then
		local svcName = instance.ClassName;
		local ok, svc = pcall(function()
			return __lt.gs(svcName);
		end);
		if not ok or svc ~= instance then
			svcName = instance.Name;
			ok, svc = pcall(function()
				return __lt.gs(svcName);
			end);
		end;
		if ok and svc == instance then
			return string.format("game:GetService(%q)", svcName);
		end;
	end;
	local siblings = parent:GetChildren();
	local sameCount = 0;
	local sameIndex = 0;
	for i, child in ipairs(siblings) do -- [FIX TS-PATH] was: for i, child in siblings do
		if child.Name == instance.Name and child.ClassName == instance.ClassName then
			sameCount = sameCount + 1;
			sameIndex = i;
		end;
	end;
	if sameCount > 1 then
		return parentPath .. ":GetChildren()[" .. sameIndex .. "]";
	end;
	if instance == client and parent == ClonedService("Players") then
		return "game:GetService(\"Players\").LocalPlayer";
	end;
	return formatChild(parentPath, instance);
end;
local __NAArchelonParent = gethui() or ClonedService("CoreGui");
if __NAArchelonParent and __NAArchelonParent:FindFirstChild("ArchelonSpyGUI") then
	__NAArchelonParent.ArchelonSpyGUI:Destroy();
end;
local buttonOffset = -25;
local scrollSizeOffset = 287;
local functionImage = "http://www.roblox.com/asset/?id=413369623";
local eventImage = "http://www.roblox.com/asset/?id=413369506";
local remotes = {}
tstate.remotes = remotes

local remoteArgs = {}
tstate.remoteArgs = remoteArgs

local remoteButtons = {}
tstate.remoteButtons = remoteButtons

local remoteScripts = {}
tstate.remoteScripts = remoteScripts

local remoteLogs = {}
tstate.remoteLogs = remoteLogs

local IgnoreList = {}
tstate.IgnoreList = IgnoreList

local BlockList = {}
tstate.BlockList = BlockList

local connections = {}
tstate.connections = connections

local unstacked = {}
tstate.unstacked = unstacked

local function syncArchelonStateCollections()
	tstate.remotes = remotes
	tstate.remoteArgs = remoteArgs
	tstate.remoteButtons = remoteButtons
	tstate.remoteScripts = remoteScripts
	tstate.remoteLogs = remoteLogs
	tstate.IgnoreList = IgnoreList
	tstate.BlockList = BlockList
	tstate.connections = connections
	tstate.unstacked = unstacked
	tstate.argBlockRules = argBlockRules
	tstate.argIgnoreRules = argIgnoreRules
	tstate.deepCapture = deepCapture
end

local clientEventConns = {}
tstate.clientEventConns = clientEventConns

local wrappedClientInvoke = {}
local wrappedInvokeCallbacks = {}
local _origClientInvoke = {}
tstate.wrappedClientInvoke = wrappedClientInvoke

local logClientEvents = false
tstate.logClientEvents = logClientEvents

local descAddedConn = nil
tstate.descAddedConn = descAddedConn
local descAddedInvokeConn = nil
tstate.descAddedInvokeConn = descAddedInvokeConn
tstate.adonisBypassed = tstate.adonisBypassed or false
local restoreFunction = restorefunction
local hookFunction = hookfunction
local hookMetaMethod = hookmetamethod or buildHookMetaMethodFallback()
local directHookState = {
	fireServer = false,
	unreliableFireServer = false,
	invokeServer = false
}
tstate.directHookState = directHookState

local function findLiveMethodInstance(className)
	local roots = {
		ClonedService("ReplicatedStorage"),
		workspace,
		ClonedService("Players"),
	}
	for _, root in ipairs(roots) do
		if root then
			local ok, found = pcall(root.FindFirstChildWhichIsA, root, className, true)
			if ok and found then
				return found
			end
		end
	end
end

local _tmpRemoteEvent = Instance.new("RemoteEvent")
local _tmpRemoteFunction = Instance.new("RemoteFunction")
local _tmpUnreliableRemoteEvent
pcall(function()
	_tmpUnreliableRemoteEvent = Instance.new("UnreliableRemoteEvent")
end)
local liveRemoteEvent = findLiveMethodInstance("RemoteEvent") or _tmpRemoteEvent
local liveRemoteFunction = findLiveMethodInstance("RemoteFunction") or _tmpRemoteFunction
local liveUnreliableRemoteEvent = findLiveMethodInstance("UnreliableRemoteEvent") or _tmpUnreliableRemoteEvent
local baseFireServer = liveRemoteEvent.FireServer
local baseInvokeServer = liveRemoteFunction.InvokeServer
local baseUnreliableFireServer = liveUnreliableRemoteEvent and liveUnreliableRemoteEvent.FireServer or nil
if baseUnreliableFireServer == baseFireServer then
	baseUnreliableFireServer = nil
end
_tmpRemoteEvent:Destroy()
_tmpRemoteFunction:Destroy()
if _tmpUnreliableRemoteEvent then
	_tmpUnreliableRemoteEvent:Destroy()
end

tstate.namecallHooked = false
tstate.oldNamecall = nil
tstate.namecallMode = nil
tstate.namecallTarget = nil
tstate.namecallLoggingRequired = false
tstate.directColonSupported = nil

local function probeDirectNamecall()
	if type(hookFunction) ~= "function" or type(baseFireServer) ~= "function" then
		return false
	end
	local probe = Instance.new("RemoteEvent")
	probe.Name = "__ArchelonSpyDirectHookProbe"
	probe.Parent = ClonedService("ReplicatedStorage")
	local hit = false
	local old
	local replacement = hookClone(function(self, ...)
		if self == probe then
			hit = true
			return nil
		end
		return old(self, ...)
	end)
	local ok, previous = pcall(hookFunction, baseFireServer, replacement)
	if ok and type(previous) == "function" then
		old = previous
		pcall(function()
			probe:FireServer("__probe__")
		end)
		pcall(hookFunction, baseFireServer, previous)
	end
	probe:Destroy()
	return hit
end

local function installNamecall(allowMetaFallback)
	if tstate.namecallHooked then
		return true
	end
	if type(getnamecallmethod) ~= "function" then
		return false
	end

	local old
	local target
	local mode
	local replacement = hookClone(function(self, ...)
		local method = ((getnamecallmethod and getnamecallmethod()) or ""):lower()
		if tstate.enabled and not safeCheckCaller() and typeof(self) == "Instance" then
			local className = self.ClassName
			local outbound = (method == "fireserver" and (className == "RemoteEvent" or className == "UnreliableRemoteEvent"))
				or (method == "invokeserver" and className == "RemoteFunction")
			if outbound then
				if table.find(BlockList, self) then
					return nil
				end
				-- [FIX TS-HOOK] namecallLoggingRequired OR (deep+handler) -> capture.
				-- Tanpa ini, flag tak pernah di-set -> DeepTrace selalu kosong.
				local shouldLog = tstate.namecallLoggingRequired
						or (deepCapture and tstate.handler ~= nil)
				if shouldLog then
					local args = table.pack(...)
					local deep
					if deepCapture then
						local okD, d = pcall(captureDeepContext)
						if okD and type(d) == "table" then
							deep = d
							args.deep = d
						end
					end
					local results = table.pack(old(self, ...))
					if tstate.handler then
						task.spawn(function()
							pcall(tstate.handler, self, method, args, results)
						end)
					end
					return table.unpack(results, 1, results.n)
				end
			end
		end
		return old(self, ...)
	end)

	if type(hookFunction) == "function" and type(getrawmetatable) == "function" then
		local mt = getrawmetatable(game)
		target = mt and mt.__namecall or nil
		if type(target) == "function" then
			local ok, previous = pcall(hookFunction, target, replacement)
			if ok and type(previous) == "function" then
				old = previous
				mode = "hookfunction"
			end
		end
	end

	if type(old) ~= "function" and allowMetaFallback and type(hookMetaMethod) == "function" then
		local ok, previous = pcall(hookMetaMethod, game, "__namecall", replacement)
		if ok and type(previous) == "function" then
			old = previous
			mode = "hookmetamethod"
		end
	end

	if type(old) ~= "function" then
		return false
	end
	tstate.oldNamecall = old
	tstate.namecallTarget = target
	tstate.namecallMode = mode
	tstate.namecallHooked = true
	return true
end

local function uninstallNamecall(force)
	if not tstate.namecallHooked then
		return true
	end
	-- [FIX TS-HOOK-3] jangan uninstall bila deep+handler masih aktif
	if not force and (tstate.namecallLoggingRequired or #BlockList > 0
		or (deepCapture and tstate.handler ~= nil)) then
		return true
	end
	local old = tstate.oldNamecall
	if type(old) ~= "function" then
		return false
	end
	local restored = false
	if tstate.namecallMode == "hookfunction" and type(hookFunction) == "function" and type(tstate.namecallTarget) == "function" then
		restored = pcall(hookFunction, tstate.namecallTarget, old)
	elseif tstate.namecallMode == "hookmetamethod" and type(hookMetaMethod) == "function" then
		restored = pcall(hookMetaMethod, game, "__namecall", old)
	end
	if restored then
		tstate.namecallHooked = false
		tstate.oldNamecall = nil
		tstate.namecallTarget = nil
		tstate.namecallMode = nil
	end
	return restored
end

local function refreshBlockNamecall()
	local blocking = #BlockList > 0
	-- [FIX TS-HOOK-2] install hook bila deep+handler aktif walau tanpa blocklist
	if tstate.namecallLoggingRequired or blocking
		or (deepCapture and tstate.handler ~= nil) then
		return installNamecall(blocking)
	end
	return uninstallNamecall(false)
end

local function resolveAdonisEnv()
	local gc = getgc or (debug and debug.getgc)
	local hookf = hookfunction
	local env = getrenv
	local dbgInfo = (env and env().debug and env().debug.info) or (debug and debug.info)
	local newcc = newcclosure or function(fn)
		return fn
	end
	local typeOf = typeof or function(value)
		return type(value)
	end
	return gc, hookf, env, dbgInfo, newcc, typeOf
end

local function detectAdonis()
	local gc, hookf, env, dbgInfo, _, typeOf = resolveAdonisEnv()
	if not (gc and hookf and env and dbgInfo) then
		return false
	end
	for _, value in ipairs(gc(true)) do -- [FIX TS-ADO-1] was: for _, value in gc(true) do
		if typeOf(value) == "table" then
			local hasDetected = typeOf(rawget(value, "Detected")) == "function"
			local hasKill = typeOf(rawget(value, "Kill")) == "function"
			local hasVars = rawget(value, "Variables") ~= nil
			local hasProcess = rawget(value, "Process") ~= nil
			if hasDetected or (hasKill and hasVars and hasProcess) then
				return true
			end
		end
	end
	return false
end

local function bypassAdonis()
	local gc, hookf, env, dbgInfo, newcc, typeOf = resolveAdonisEnv()
	if not (gc and hookf and env and dbgInfo) then
		return false
	end
	local DetectedMeth, KillMeth
	for _, value in ipairs(gc(true)) do -- [FIX TS-ADO-2] was: for _, value in gc(true) do
		if typeOf(value) == "table" then
			local detected = rawget(value, "Detected")
			local kill = rawget(value, "Kill")
			if typeOf(detected) == "function" and not DetectedMeth then
				DetectedMeth = detected
				-- [FIX TS-ADO-3] dead no-op branch removed
				hookf(DetectedMeth, function(methodName, methodFunc)
					return true
				end)
			end
			if rawget(value, "Variables") and rawget(value, "Process") and typeOf(kill) == "function" and not KillMeth then
				KillMeth = kill
				local old
				old = hookf(KillMeth, function(killFunc) end)
			end
			if DetectedMeth and KillMeth then
				break
			end
		end
	end
	if DetectedMeth and dbgInfo then
		local old
		old = hookf(dbgInfo, newcc(function(...)
			local functionName = ...
			if functionName == DetectedMeth then
				return coroutine.yield(coroutine.running())
			end
			return old(...)
		end))
	end
	return DetectedMeth ~= nil
end

local function runAdonisBypass()
	if tstate.adonisBypassed then
		return
	end
	if detectAdonis() and bypassAdonis() then
		tstate.adonisBypassed = true
	end
end
local ArchelonSpyGUI = Instance.new("ScreenGui");
local mainFrame = Instance.new("Frame");
local Header = Instance.new("Frame");
local HeaderShading = Instance.new("Frame");
local HeaderTextLabel = Instance.new("TextLabel");
local RemoteScrollFrame = Instance.new("ScrollingFrame");
local RemoteButton = Instance.new("TextButton");
local Number = Instance.new("TextLabel");
local RemoteName = Instance.new("TextLabel");
local RemoteIcon = Instance.new("ImageLabel");
local ExpandButton = Instance.new("TextButton");
local InfoFrame = Instance.new("Frame");
local InfoFrameHeader = Instance.new("Frame");
local InfoTitleShading = Instance.new("Frame");
local CodeFrame = Instance.new("ScrollingFrame");
local Code = Instance.new("TextBox");
local InfoHeaderText = Instance.new("TextLabel");
local InfoButtonsScroll = Instance.new("ScrollingFrame");
local CopyCode = Instance.new("TextButton");
local RunCode = Instance.new("TextButton");
local CopyScriptPath = Instance.new("TextButton");
local CopyDecompiled = Instance.new("TextButton");
local IgnoreRemote = Instance.new("TextButton");
local BlockRemote = Instance.new("TextButton");
local WhileLoop = Instance.new("TextButton");
local ConditionsBtn = Instance.new("TextButton");
local HexStringsBtn = Instance.new("TextButton");
local ConditionsFrame = Instance.new("Frame");
local CondHeader = Instance.new("TextLabel");
local CondClose = Instance.new("TextButton");
local CondListScroll = Instance.new("ScrollingFrame");
local CondIndexBox = Instance.new("TextBox");
local CondStatusBtn = Instance.new("TextButton");
local CondValueTypeBtn = Instance.new("TextButton");
local CondTypeBox = Instance.new("TextBox");
local CondValueBox = Instance.new("TextBox");
local CondAddBtn = Instance.new("TextButton");
local CondHint = Instance.new("TextLabel");
-- [PATCH TS-5a] CopyReturn dihapus: tombol dead (Visible=false, tanpa
-- handler, overlap slot SpamRemote). Lihat TS-5b untuk config block-nya.
tstate.SpamRemote = Instance.new("TextButton");
tstate.SpamDelayBox = Instance.new("TextBox");
tstate.SpamMode = Instance.new("TextButton");
local Clear = Instance.new("TextButton");
local FrameDivider = Instance.new("Frame");
local CloseInfoFrame = Instance.new("TextButton");
local OpenInfoFrame = Instance.new("TextButton");
local Minimize = Instance.new("TextButton");
local DoNotStack = Instance.new("TextButton");
local ImageButton = Instance.new("ImageButton");
local BrowserHeader = Instance.new("Frame");
local BrowserHeaderFrame = Instance.new("Frame");
local BrowserHeaderText = Instance.new("TextLabel");
local CloseInfoFrame2 = Instance.new("TextButton");
local RemoteBrowserFrame = Instance.new("ScrollingFrame");
local RemoteButton2 = Instance.new("TextButton");
local RemoteName2 = Instance.new("TextLabel");
local RemoteIcon2 = Instance.new("ImageLabel");
local BrowserSearch = Instance.new("TextBox");
local BrowseExecFrame = Instance.new("Frame");
local BrowseExecHeader = Instance.new("Frame");
local BrowseExecTitle = Instance.new("TextLabel");
local BrowseExecClose = Instance.new("TextButton");
local BrowseExecArgsLabel = Instance.new("TextLabel");
local BrowseExecArgsBox = Instance.new("TextBox");
local BrowseExecTimesLabel = Instance.new("TextLabel");
local BrowseExecTimesBox = Instance.new("TextBox");
local BrowseExecRun = Instance.new("TextButton");
local BrowseExecLoop = Instance.new("TextButton");
local CallsScroll = Instance.new("ScrollingFrame");
local CallButton = Instance.new("TextButton");
local ClientEventToggle = Instance.new("TextButton");
local PathModeBtn = Instance.new("TextButton");
ArchelonSpyGUI.Name = "ArchelonSpyGUI";
ArchelonSpyGUI.Parent = __NAArchelonParent or ClonedService("CoreGui");
ArchelonSpyGUI.ResetOnSpawn = false;
ArchelonSpyGUI.IgnoreGuiInset = true;
ArchelonSpyGUI.DisplayOrder = 999999;
ArchelonSpyGUI.ZIndexBehavior = Enum.ZIndexBehavior.Sibling;
mainFrame.Name = "mainFrame";
mainFrame.Parent = ArchelonSpyGUI;
mainFrame.BackgroundColor3 = Color3.fromRGB(53, 59, 72);
mainFrame.BorderColor3 = Color3.fromRGB(53, 59, 72);
mainFrame.Position = UDim2.new(0.5, -380, 0.5, -207);
mainFrame.Size = UDim2.new(0, 760, 0, 415);
mainFrame.ZIndex = 8;
mainFrame.Active = true;
mainFrame.Draggable = true;
BrowserHeader.Name = "BrowserHeader";
BrowserHeader.Parent = ArchelonSpyGUI;
BrowserHeader.BackgroundColor3 = colorSettings.Main.HeaderShadingColor;
BrowserHeader.BorderColor3 = colorSettings.Main.HeaderShadingColor;
BrowserHeader.Position = UDim2.new(0.7, 0, 0.34, 0);
BrowserHeader.Size = UDim2.new(0, 230, 0, 320);
BrowserHeader.ZIndex = 20;
BrowserHeader.Active = true;
BrowserHeader.Draggable = true;
BrowserHeader.Visible = false;
BrowserHeaderFrame.Name = "BrowserHeaderFrame";
BrowserHeaderFrame.Parent = BrowserHeader;
BrowserHeaderFrame.BackgroundColor3 = colorSettings.Main.HeaderColor;
BrowserHeaderFrame.BorderColor3 = colorSettings.Main.HeaderColor;
BrowserHeaderFrame.Position = UDim2.new(0, 0, 0, 0);
BrowserHeaderFrame.Size = UDim2.new(0, 230, 0, 26);
BrowserHeaderFrame.ZIndex = 21;
BrowserHeaderText.Name = "InfoHeaderText";
BrowserHeaderText.Parent = BrowserHeaderFrame;
BrowserHeaderText.BackgroundTransparency = 1;
BrowserHeaderText.Position = UDim2.new(0, 0, -0.002, 0);
BrowserHeaderText.Size = UDim2.new(0, 206, 0, 26);
BrowserHeaderText.ZIndex = 22;
BrowserHeaderText.Font = Enum.Font.SourceSans;
BrowserHeaderText.Text = "Remote Browser";
BrowserHeaderText.TextColor3 = colorSettings.Main.HeaderTextColor;
BrowserHeaderText.TextSize = 17;
CloseInfoFrame2.Name = "CloseInfoFrame";
CloseInfoFrame2.Parent = BrowserHeaderFrame;
CloseInfoFrame2.BackgroundColor3 = colorSettings.Main.HeaderColor;
CloseInfoFrame2.BorderColor3 = colorSettings.Main.HeaderColor;
CloseInfoFrame2.Position = UDim2.new(0, 208, 0, 2);
CloseInfoFrame2.Size = UDim2.new(0, 20, 0, 20);
CloseInfoFrame2.ZIndex = 38;
CloseInfoFrame2.Font = Enum.Font.SourceSansLight;
CloseInfoFrame2.Text = "X";
CloseInfoFrame2.TextColor3 = Color3.fromRGB(0, 0, 0);
CloseInfoFrame2.TextSize = 20;
BrowserSearch.Name = "BrowserSearch";
BrowserSearch.Parent = BrowserHeader;
BrowserSearch.BackgroundColor3 = Color3.fromRGB(47, 54, 64);
BrowserSearch.BorderColor3 = Color3.fromRGB(53, 59, 72);
BrowserSearch.Position = UDim2.new(0, 8, 0, 30);
BrowserSearch.Size = UDim2.new(0, 214, 0, 22);
BrowserSearch.ZIndex = 21;
BrowserSearch.Font = Enum.Font.SourceSans;
BrowserSearch.PlaceholderText = "Search remotes...";
BrowserSearch.Text = "";
BrowserSearch.TextColor3 = colorSettings.RemoteButtons.TextColor;
BrowserSearch.TextSize = 16;
BrowserSearch.ClearTextOnFocus = false;
RemoteBrowserFrame.Name = "RemoteBrowserFrame";
RemoteBrowserFrame.Parent = BrowserHeader;
RemoteBrowserFrame.Active = true;
RemoteBrowserFrame.BackgroundColor3 = Color3.fromRGB(47, 54, 64);
RemoteBrowserFrame.BorderColor3 = Color3.fromRGB(47, 54, 64);
RemoteBrowserFrame.Position = UDim2.new(0, 0, 0, 58);
RemoteBrowserFrame.Size = UDim2.new(0, 230, 0, 252);
RemoteBrowserFrame.ZIndex = 19;
RemoteBrowserFrame.CanvasSize = UDim2.new(0, 0, 0, 252);
RemoteBrowserFrame.ScrollBarThickness = 8;
RemoteBrowserFrame.VerticalScrollBarPosition = Enum.VerticalScrollBarPosition.Left;
RemoteBrowserFrame.ScrollBarImageColor3 = colorSettings.Main.ScrollBarImageColor;
RemoteButton2.Name = "RemoteButton";
RemoteButton2.Parent = RemoteBrowserFrame;
RemoteButton2.BackgroundColor3 = colorSettings.RemoteButtons.BackgroundColor;
RemoteButton2.BorderColor3 = colorSettings.RemoteButtons.BorderColor;
RemoteButton2.Position = UDim2.new(0, 17, 0, 10);
RemoteButton2.Size = UDim2.new(0, 196, 0, 26);
RemoteButton2.ZIndex = 20;
RemoteButton2.Selected = true;
RemoteButton2.Font = Enum.Font.SourceSans;
RemoteButton2.Text = "";
RemoteButton2.TextSize = 18;
RemoteButton2.TextStrokeTransparency = 0.5; -- [FIX TS-MIN-STROKE] was 123 (clamped to 1, stroke hilang)
RemoteButton2.TextWrapped = true;
RemoteButton2.TextXAlignment = Enum.TextXAlignment.Left;
RemoteButton2.Visible = false;
RemoteName2.Name = "RemoteName2";
RemoteName2.Parent = RemoteButton2;
RemoteName2.BackgroundTransparency = 1;
RemoteName2.Position = UDim2.new(0, 5, 0, 0);
RemoteName2.Size = UDim2.new(0, 160, 0, 26);
RemoteName2.ZIndex = 21;
RemoteName2.Font = Enum.Font.SourceSans;
RemoteName2.Text = "RemoteEvent";
RemoteName2.TextColor3 = colorSettings.RemoteButtons.TextColor;
RemoteName2.TextSize = 16;
RemoteName2.TextXAlignment = Enum.TextXAlignment.Left;
RemoteName2.TextTruncate = 1;
RemoteIcon2.Name = "RemoteIcon2";
RemoteIcon2.Parent = RemoteButton2;
RemoteIcon2.BackgroundTransparency = 1;
RemoteIcon2.Position = UDim2.new(0.84, 0, 0.022, 0);
RemoteIcon2.Size = UDim2.new(0, 24, 0, 24);
RemoteIcon2.ZIndex = 21;
RemoteIcon2.Image = functionImage;
BrowseExecFrame.Name = "BrowseExecFrame";
BrowseExecFrame.Parent = ArchelonSpyGUI;
BrowseExecFrame.BackgroundColor3 = colorSettings.Main.MainBackgroundColor;
BrowseExecFrame.BorderColor3 = colorSettings.Main.MainBackgroundColor;
BrowseExecFrame.Position = UDim2.new(0.7, 0, 0.34, 0);
BrowseExecFrame.Size = UDim2.new(0, 230, 0, 170);
BrowseExecFrame.ZIndex = 20;
BrowseExecFrame.Visible = false;
BrowseExecFrame.Active = true;
BrowseExecFrame.Draggable = true;
BrowseExecHeader.Name = "BrowseExecHeader";
BrowseExecHeader.Parent = BrowseExecFrame;
BrowseExecHeader.BackgroundColor3 = colorSettings.Main.HeaderColor;
BrowseExecHeader.BorderColor3 = colorSettings.Main.HeaderColor;
BrowseExecHeader.Size = UDim2.new(0, 230, 0, 24);
BrowseExecHeader.ZIndex = 21;
BrowseExecTitle.Name = "BrowseExecTitle";
BrowseExecTitle.Parent = BrowseExecHeader;
BrowseExecTitle.BackgroundTransparency = 1;
BrowseExecTitle.Position = UDim2.new(0, 5, 0, 0);
BrowseExecTitle.Size = UDim2.new(0, 200, 0, 24);
BrowseExecTitle.ZIndex = 22;
BrowseExecTitle.Font = Enum.Font.SourceSans;
BrowseExecTitle.Text = "Execute remote";
BrowseExecTitle.TextColor3 = colorSettings.Main.HeaderTextColor;
BrowseExecTitle.TextSize = 16;
BrowseExecTitle.TextXAlignment = Enum.TextXAlignment.Left;
BrowseExecClose.Name = "BrowseExecClose";
BrowseExecClose.Parent = BrowseExecHeader;
BrowseExecClose.BackgroundColor3 = colorSettings.Main.HeaderColor;
BrowseExecClose.BorderColor3 = colorSettings.Main.HeaderColor;
BrowseExecClose.Position = UDim2.new(0, 208, 0, 1);
BrowseExecClose.Size = UDim2.new(0, 20, 0, 20);
BrowseExecClose.ZIndex = 22;
BrowseExecClose.Font = Enum.Font.SourceSans;
BrowseExecClose.Text = "X";
BrowseExecClose.TextColor3 = Color3.fromRGB(0, 0, 0);
BrowseExecClose.TextSize = 16;
BrowseExecArgsLabel.Name = "BrowseExecArgsLabel";
BrowseExecArgsLabel.Parent = BrowseExecFrame;
BrowseExecArgsLabel.BackgroundTransparency = 1;
BrowseExecArgsLabel.Position = UDim2.new(0, 8, 0, 30);
BrowseExecArgsLabel.Size = UDim2.new(0, 214, 0, 18);
BrowseExecArgsLabel.ZIndex = 21;
BrowseExecArgsLabel.Font = Enum.Font.SourceSans;
BrowseExecArgsLabel.Text = "Args (Lua expression)";
BrowseExecArgsLabel.TextColor3 = colorSettings.RemoteButtons.TextColor;
BrowseExecArgsLabel.TextSize = 14;
BrowseExecArgsLabel.TextXAlignment = Enum.TextXAlignment.Left;
BrowseExecArgsBox.Name = "BrowseExecArgsBox";
BrowseExecArgsBox.Parent = BrowseExecFrame;
BrowseExecArgsBox.BackgroundColor3 = Color3.fromRGB(47, 54, 64);
BrowseExecArgsBox.BorderColor3 = Color3.fromRGB(53, 59, 72);
BrowseExecArgsBox.Position = UDim2.new(0, 8, 0, 48);
BrowseExecArgsBox.Size = UDim2.new(0, 214, 0, 22);
BrowseExecArgsBox.ZIndex = 21;
BrowseExecArgsBox.Font = Enum.Font.SourceSans;
BrowseExecArgsBox.Text = "";
BrowseExecArgsBox.TextColor3 = colorSettings.RemoteButtons.TextColor;
BrowseExecArgsBox.TextSize = 14;
BrowseExecArgsBox.ClearTextOnFocus = false;
BrowseExecTimesLabel.Name = "BrowseExecTimesLabel";
BrowseExecTimesLabel.Parent = BrowseExecFrame;
BrowseExecTimesLabel.BackgroundTransparency = 1;
BrowseExecTimesLabel.Position = UDim2.new(0, 8, 0, 76);
BrowseExecTimesLabel.Size = UDim2.new(0, 100, 0, 18);
BrowseExecTimesLabel.ZIndex = 21;
BrowseExecTimesLabel.Font = Enum.Font.SourceSans;
BrowseExecTimesLabel.Text = "Times";
BrowseExecTimesLabel.TextColor3 = colorSettings.RemoteButtons.TextColor;
BrowseExecTimesLabel.TextSize = 14;
BrowseExecTimesLabel.TextXAlignment = Enum.TextXAlignment.Left;
BrowseExecTimesBox.Name = "BrowseExecTimesBox";
BrowseExecTimesBox.Parent = BrowseExecFrame;
BrowseExecTimesBox.BackgroundColor3 = Color3.fromRGB(47, 54, 64);
BrowseExecTimesBox.BorderColor3 = Color3.fromRGB(53, 59, 72);
BrowseExecTimesBox.Position = UDim2.new(0, 8, 0, 94);
BrowseExecTimesBox.Size = UDim2.new(0, 80, 0, 22);
BrowseExecTimesBox.ZIndex = 21;
BrowseExecTimesBox.Font = Enum.Font.SourceSans;
BrowseExecTimesBox.Text = "1";
BrowseExecTimesBox.TextColor3 = colorSettings.RemoteButtons.TextColor;
BrowseExecTimesBox.TextSize = 14;
BrowseExecTimesBox.ClearTextOnFocus = false;
BrowseExecRun.Name = "BrowseExecRun";
BrowseExecRun.Parent = BrowseExecFrame;
BrowseExecRun.BackgroundColor3 = colorSettings.MainButtons.BackgroundColor;
BrowseExecRun.BorderColor3 = colorSettings.MainButtons.BorderColor;
BrowseExecRun.Position = UDim2.new(0, 8, 0, 126);
BrowseExecRun.Size = UDim2.new(0, 100, 0, 26);
BrowseExecRun.ZIndex = 21;
BrowseExecRun.Font = Enum.Font.SourceSans;
BrowseExecRun.Text = "Run";
BrowseExecRun.TextColor3 = Color3.fromRGB(250, 251, 255);
BrowseExecRun.TextSize = 16;
BrowseExecLoop.Name = "BrowseExecLoop";
BrowseExecLoop.Parent = BrowseExecFrame;
BrowseExecLoop.BackgroundColor3 = colorSettings.MainButtons.BackgroundColor;
BrowseExecLoop.BorderColor3 = colorSettings.MainButtons.BorderColor;
BrowseExecLoop.Position = UDim2.new(0, 122, 0, 126);
BrowseExecLoop.Size = UDim2.new(0, 100, 0, 26);
BrowseExecLoop.ZIndex = 21;
BrowseExecLoop.Font = Enum.Font.SourceSans;
BrowseExecLoop.Text = "Loop: OFF";
BrowseExecLoop.TextColor3 = Color3.fromRGB(250, 251, 255);
BrowseExecLoop.TextSize = 16;
local browsedButtonOffset = 10;
local browseRemotes = {};
local browseSelRemote;
local browseLoop = false;
local browseLoopToken = 0;
local function parseArgsText(txt)
	txt = txt or "";
	txt = txt:match("^%s*(.-)%s*$");
	if txt == "" then
		return table.pack();
	end;
	if typeof(loadstring) == "function" then
		local src = "return " .. txt;
		local ok, fn = pcall(loadstring, src);
		if ok and type(fn) == "function" then
			local ok2, r1, r2, r3, r4, r5 = pcall(fn);
			if ok2 then
				return table.pack(r1, r2, r3, r4, r5);
			end;
		end;
	end;
	return table.pack(txt);
end;
local function fireRemoteNow(r, argsPack)
	if not r then
		return
	end
	if table.find(BlockList, r) then
		return
	end
	local a = argsPack or table.pack()
	local n = a.n or #a
	if r:IsA("RemoteEvent") or r:IsA("UnreliableRemoteEvent") then
		r:FireServer(table.unpack(a, 1, n))
	elseif r:IsA("RemoteFunction") then
		r:InvokeServer(table.unpack(a, 1, n))
	elseif isA(r, "BindableEvent") then
		-- [PATCH INTG B] BindableEvent:Fire — komunikasi antar-script LOKAL.
		-- Run/Loop di Remote Browser Runner kini berfungsi utk Bindable.
		r:Fire(table.unpack(a, 1, n))
	elseif isA(r, "BindableFunction") then
		-- [PATCH INTG B] BindableFunction:Invoke — sinkron, hasil dibuang di sini
		r:Invoke(table.unpack(a, 1, n))
	end
end
local function openBrowseRunner(r)
	browseSelRemote = r;
	if not r then
		return;
	end;
	BrowseExecFrame.Visible = true;
	BrowseExecTitle.Text = "Execute: " .. (r.Name or "Remote");
end;
local function refreshBrowserList(filter)
	for _, child in ipairs(RemoteBrowserFrame:GetChildren()) do -- [FIX TS-BRW-1] was: for _, child in ...:GetChildren() do
		if child:IsA("TextButton") and child ~= RemoteButton2 then
			child:Destroy()
		end
	end
	browsedButtonOffset = 10
	filter = filter and filter:lower() or ""
	for _, r in ipairs(browseRemotes) do -- [FIX TS-BRW-2] was: for _, r in browseRemotes do
		local name = r.Name or ""
		if filter == "" or name:lower():find(filter, 1, true) then
			local btn = RemoteButton2:Clone()
			btn.Parent = RemoteBrowserFrame
			btn.Visible = true
			btn.Position = UDim2.new(0, 17, 0, browsedButtonOffset)
			if r:IsA("RemoteEvent") or r:IsA("UnreliableRemoteEvent") then
				btn.RemoteIcon2.Image = eventImage
			elseif r:IsA("BindableEvent") or r:IsA("BindableFunction") then
				btn.RemoteIcon2.Image = eventImage
			else
				btn.RemoteIcon2.Image = functionImage
			end
			btn.RemoteName2.Text = name
			btn.MouseButton1Click:Connect(function()
				openBrowseRunner(r)
			end)
			browsedButtonOffset = browsedButtonOffset + 35
		end
	end
	if browsedButtonOffset > 252 then
		RemoteBrowserFrame.CanvasSize = UDim2.new(0, 0, 0, browsedButtonOffset)
	else
		RemoteBrowserFrame.CanvasSize = UDim2.new(0, 0, 0, 252)
	end
end
BrowserSearch:GetPropertyChangedSignal("Text"):Connect(function()
	if BrowserHeader.Visible then
		refreshBrowserList(BrowserSearch.Text);
	end;
end);
BrowseExecClose.MouseButton1Click:Connect(function()
	browseLoopToken = browseLoopToken + 1
	browseLoop = false
	BrowseExecFrame.Visible = false
end)
BrowseExecLoop.MouseButton1Click:Connect(function()
	local r = browseSelRemote
	if not r then
		return
	end
	if not browseLoop then
		browseLoop = true
		browseLoopToken = browseLoopToken + 1
		local token = browseLoopToken
		BrowseExecLoop.Text = "Loop: ON"
		BrowseExecLoop.TextColor3 = Color3.fromRGB(76, 209, 55)
		local argsPack = parseArgsText(BrowseExecArgsBox.Text)
		local times = tonumber(BrowseExecTimesBox.Text) or 1
		if times < 1 then
			times = 1
		end
		task.spawn(function()
			while browseLoop and token == browseLoopToken and tstate.enabled do
				for i = 1, times do
					fireRemoteNow(r, argsPack)
				end
				task.wait()
			end
		end)
	else
		browseLoop = false
		browseLoopToken = browseLoopToken + 1
		BrowseExecLoop.Text = "Loop: OFF"
		BrowseExecLoop.TextColor3 = Color3.fromRGB(250, 251, 255)
	end
end)
BrowseExecRun.MouseButton1Click:Connect(function()
	local r = browseSelRemote
	if not r then
		return
	end
	local argsPack = parseArgsText(BrowseExecArgsBox.Text)
	local times = tonumber(BrowseExecTimesBox.Text) or 1
	if times < 1 then
		times = 1
	end
	for i = 1, times do
		fireRemoteNow(r, argsPack)
	end
end)
Header.Name = "Header";
Header.Parent = mainFrame;
Header.BackgroundColor3 = colorSettings.Main.HeaderColor;
Header.BorderColor3 = colorSettings.Main.HeaderColor;
Header.Size = UDim2.new(0, 207, 0, 26);
Header.ZIndex = 9;
HeaderShading.Name = "HeaderShading";
HeaderShading.Parent = Header;
HeaderShading.BackgroundColor3 = colorSettings.Main.HeaderShadingColor;
HeaderShading.BorderColor3 = colorSettings.Main.HeaderShadingColor;
HeaderShading.Position = UDim2.new(0, 0, 0.286, 0);
HeaderShading.Size = UDim2.new(0, 207, 0, 27);
HeaderShading.ZIndex = 8;
HeaderTextLabel.Name = "HeaderTextLabel";
HeaderTextLabel.Parent = HeaderShading;
HeaderTextLabel.BackgroundTransparency = 1;
HeaderTextLabel.Position = UDim2.new(-0.005, 0, -0.203, 0);
HeaderTextLabel.Size = UDim2.new(0, 215, 0, 29);
HeaderTextLabel.ZIndex = 10;
HeaderTextLabel.Font = Enum.Font.SourceSans;
HeaderTextLabel.Text = "Archelon Spy";
HeaderTextLabel.TextColor3 = colorSettings.Main.HeaderTextColor;
HeaderTextLabel.TextSize = 17;
ImageButton.Parent = Header;
ImageButton.BackgroundColor3 = Color3.fromRGB(255, 255, 255);
ImageButton.BackgroundTransparency = 1;
ImageButton.Position = UDim2.new(0, 8, 0, 8);
ImageButton.Size = UDim2.new(0, 18, 0, 18);
ImageButton.ZIndex = 9;
ImageButton.Image = "rbxassetid://169476802";
ImageButton.ImageColor3 = Color3.fromRGB(53, 53, 53); -- [FIX TS-MIN-IMG] dedup
-- [PATCH VIS-A1] badge status MCP di Header — hasil diagnosis: bridge MCP
-- jalan (18 helper) tapi TIDAK ditampilkan di GUI mana pun. Badge ini
-- menampilkan status ON/OFF + jumlah aktivitas, klik = buka panel Activity.
-- Dibuat dalam function-scope (limit 200 local main-chunk sudah tercapai).
tstate.visBuildBadge = function()
local MCPBadge = Instance.new("TextButton")
MCPBadge.Name = "MCPBadge"
MCPBadge.Parent = Header
MCPBadge.Position = UDim2.new(0, 30, 0, 3)
MCPBadge.Size = UDim2.new(0, 55, 0, 20)
MCPBadge.BackgroundColor3 = colorSettings.Main.MainBackgroundColor
MCPBadge.BorderColor3 = colorSettings.MainButtons.BorderColor
MCPBadge.ZIndex = 12
MCPBadge.Font = Enum.Font.SourceSans
MCPBadge.Text = "MCP: ..."
MCPBadge.TextColor3 = Color3.fromRGB(250, 251, 255)
MCPBadge.TextSize = 13
MCPBadge.Visible = false
return MCPBadge
end
tstate.visMCPBadge = tstate.visBuildBadge()

RemoteScrollFrame.Name = "RemoteScrollFrame";
RemoteScrollFrame.Parent = mainFrame;
RemoteScrollFrame.Active = true;
RemoteScrollFrame.BackgroundColor3 = Color3.fromRGB(47, 54, 64);
RemoteScrollFrame.BorderColor3 = Color3.fromRGB(47, 54, 64);
RemoteScrollFrame.Position = UDim2.new(0, 0, 1.0229, 0);
RemoteScrollFrame.Size = UDim2.new(0, 207, 0, 286);
RemoteScrollFrame.CanvasSize = UDim2.new(0, 0, 0, 287);
RemoteScrollFrame.ScrollBarThickness = 8;
RemoteScrollFrame.VerticalScrollBarPosition = Enum.VerticalScrollBarPosition.Left;
RemoteScrollFrame.ScrollBarImageColor3 = colorSettings.Main.ScrollBarImageColor;
RemoteButton.Name = "RemoteButton";
RemoteButton.Parent = RemoteScrollFrame;
RemoteButton.BackgroundColor3 = colorSettings.RemoteButtons.BackgroundColor;
RemoteButton.BorderColor3 = colorSettings.RemoteButtons.BorderColor;
RemoteButton.Position = UDim2.new(0, 17, 0, 10);
RemoteButton.Size = UDim2.new(0, 182, 0, 26);
RemoteButton.Selected = true;
RemoteButton.Font = Enum.Font.SourceSans;
RemoteButton.Text = "";
RemoteButton.TextColor3 = Color3.fromRGB(220, 221, 225);
RemoteButton.TextSize = 18;
RemoteButton.TextStrokeTransparency = 0.5; -- [FIX TS-MIN-STROKE2] was 123
RemoteButton.TextWrapped = true;
RemoteButton.TextXAlignment = Enum.TextXAlignment.Left;
RemoteButton.Visible = false;
Number.Name = "Number";
Number.Parent = RemoteButton;
Number.BackgroundTransparency = 1;
Number.Position = UDim2.new(0, 5, 0, 0);
Number.Size = UDim2.new(0, 300, 0, 26);
Number.ZIndex = 2;
Number.Font = Enum.Font.SourceSans;
Number.Text = "1";
Number.TextColor3 = colorSettings.RemoteButtons.NumberTextColor;
Number.TextSize = 16;
Number.TextWrapped = true;
Number.TextXAlignment = Enum.TextXAlignment.Left;
RemoteName.Name = "RemoteName";
RemoteName.Parent = RemoteButton;
RemoteName.BackgroundTransparency = 1;
RemoteName.Position = UDim2.new(0, 20, 0, 0);
RemoteName.Size = UDim2.new(0, 120, 0, 26);
RemoteName.Font = Enum.Font.SourceSans;
RemoteName.Text = "RemoteEvent";
RemoteName.TextColor3 = colorSettings.RemoteButtons.TextColor;
RemoteName.TextSize = 16;
RemoteName.TextXAlignment = Enum.TextXAlignment.Left;
RemoteName.TextTruncate = 1;
RemoteIcon.Name = "RemoteIcon";
RemoteIcon.Parent = RemoteButton;
RemoteIcon.BackgroundTransparency = 1;
RemoteIcon.Position = UDim2.new(0.78, 0, 0.022, 0);
RemoteIcon.Size = UDim2.new(0, 24, 0, 24);
RemoteIcon.Image = eventImage;
ExpandButton.Name = "Expand";
ExpandButton.Parent = RemoteButton;
ExpandButton.BackgroundTransparency = 1;
ExpandButton.Position = UDim2.new(0.9, 0, 0, 0);
ExpandButton.Size = UDim2.new(0, 20, 0, 26);
ExpandButton.ZIndex = 3;
ExpandButton.Font = Enum.Font.SourceSansBold;
ExpandButton.Text = "+";
ExpandButton.TextColor3 = colorSettings.RemoteButtons.TextColor;
ExpandButton.TextSize = 18;
InfoFrame.Name = "InfoFrame";
InfoFrame.Parent = mainFrame;
InfoFrame.BackgroundColor3 = colorSettings.Main.MainBackgroundColor;
InfoFrame.BorderColor3 = colorSettings.Main.MainBackgroundColor;
InfoFrame.Position = UDim2.new(0, 207, 0, 0);
InfoFrame.Size = UDim2.new(0, 553, 0, 322);
InfoFrame.Visible = true;
InfoFrame.ZIndex = 6;
InfoFrameHeader.Name = "InfoFrameHeader";
InfoFrameHeader.Parent = InfoFrame;
InfoFrameHeader.BackgroundColor3 = colorSettings.Main.HeaderColor;
InfoFrameHeader.BorderColor3 = colorSettings.Main.HeaderColor;
InfoFrameHeader.Size = UDim2.new(0, 553, 0, 26);
InfoFrameHeader.ZIndex = 14;
InfoTitleShading.Name = "InfoTitleShading";
InfoTitleShading.Parent = InfoFrame;
InfoTitleShading.BackgroundColor3 = colorSettings.Main.HeaderShadingColor;
InfoTitleShading.BorderColor3 = colorSettings.Main.HeaderShadingColor;
InfoTitleShading.Position = UDim2.new(-0.0028, 0, 0, 0);
InfoTitleShading.Size = UDim2.new(0, 554, 0, 34);
InfoTitleShading.ZIndex = 13;
CodeFrame.Name = "CodeFrame";
CodeFrame.Parent = InfoFrame;
CodeFrame.Active = true;
CodeFrame.BackgroundColor3 = colorSettings.Code.BackgroundColor;
CodeFrame.BorderColor3 = colorSettings.Code.BackgroundColor;
CodeFrame.Position = UDim2.new(0, 14, 0, 43);
CodeFrame.Size = UDim2.new(0, 525, 0, 154);
CodeFrame.ZIndex = 16;
CodeFrame.CanvasSize = UDim2.new(0, 525, 0, 154);
CodeFrame.ScrollBarThickness = 6;
CodeFrame.ScrollingDirection = Enum.ScrollingDirection.XY;
CodeFrame.ScrollBarImageColor3 = colorSettings.Main.ScrollBarImageColor;
Code.Name = "Code";
Code.Parent = CodeFrame;
Code.BackgroundTransparency = 1;
Code.ClearTextOnFocus = false;
Code.MultiLine = true;
Code.Position = UDim2.new(0, 8, 0, 6);
Code.Size = UDim2.new(0, 509, 0, 138);
Code.ZIndex = 18;
Code.Font = Enum.Font.Code;
Code.Text = "Thanks for using Archelon Spy! :D";
Code.TextColor3 = colorSettings.Code.TextColor;
Code.TextSize = 14;
Code.TextWrapped = false;
Code.TextXAlignment = Enum.TextXAlignment.Left;
Code.TextYAlignment = Enum.TextYAlignment.Top;
InfoHeaderText.Name = "InfoHeaderText";
InfoHeaderText.Parent = InfoFrame;
InfoHeaderText.BackgroundTransparency = 1;
InfoHeaderText.Position = UDim2.new(0, 14, 0, -1);
InfoHeaderText.Size = UDim2.new(0, 520, 0, 35);
InfoHeaderText.ZIndex = 18;
InfoHeaderText.Font = Enum.Font.SourceSans;
InfoHeaderText.Text = "Info: RemoteFunction";
InfoHeaderText.TextColor3 = colorSettings.Main.HeaderTextColor;
InfoHeaderText.TextSize = 17;
InfoButtonsScroll.Name = "InfoButtonsScroll";
InfoButtonsScroll.Parent = InfoFrame;
InfoButtonsScroll.Active = true;
InfoButtonsScroll.BackgroundColor3 = colorSettings.Main.MainBackgroundColor;
InfoButtonsScroll.BorderColor3 = colorSettings.Main.MainBackgroundColor;
InfoButtonsScroll.Position = UDim2.new(0, 14, 0, 205);
InfoButtonsScroll.Size = UDim2.new(0, 525, 0, 117); -- [PATCH VIS-B1] was 105 — tombol fitur butuh terlihat
InfoButtonsScroll.ZIndex = 11;
-- [PATCH 3] Canvas diperbesar untuk WhileLoop + Conditions/Hex/Deep
InfoButtonsScroll.CanvasSize = UDim2.new(0, 0, 0, 312); -- [PATCH VIS-B11] grid kompak + Bindable/ScriptInfo rows -- [FIX DS-CANVAS] +row ScriptScanner/ClosureSpy

-- [PATCH VIS-B12] label indikator: beri tahu user tombol lain ada di bawah
-- (function-scope; tidak menambah local main-chunk)
tstate.visBuildHint = function()
local MoreBtnsHint = Instance.new("TextLabel")
MoreBtnsHint.Name = "MoreBtnsHint"
MoreBtnsHint.Parent = InfoFrame
MoreBtnsHint.BackgroundTransparency = 1
MoreBtnsHint.Position = UDim2.new(0, 14, 0, 324)
MoreBtnsHint.Size = UDim2.new(0, 525, 0, 14)
MoreBtnsHint.ZIndex = 12
MoreBtnsHint.Font = Enum.Font.SourceSans
MoreBtnsHint.Text = "v more buttons below (scroll)"
MoreBtnsHint.TextColor3 = Color3.fromRGB(127, 143, 166)
MoreBtnsHint.TextSize = 11
MoreBtnsHint.TextXAlignment = Enum.TextXAlignment.Left
return MoreBtnsHint
end
tstate.visMoreBtnsHint = tstate.visBuildHint()

InfoButtonsScroll.ScrollBarThickness = 6;
InfoButtonsScroll.VerticalScrollBarPosition = Enum.VerticalScrollBarPosition.Left;
InfoButtonsScroll.ScrollBarImageColor3 = colorSettings.Main.ScrollBarImageColor;
CopyCode.Name = "CopyCode";
CopyCode.Parent = InfoButtonsScroll;
CopyCode.BackgroundColor3 = colorSettings.MainButtons.BackgroundColor;
CopyCode.BorderColor3 = colorSettings.MainButtons.BorderColor;
CopyCode.Position = UDim2.new(0, 10, 0, 6);
CopyCode.Size = UDim2.new(0, 248, 0, 22);
CopyCode.ZIndex = 15;
CopyCode.Font = Enum.Font.SourceSans;
CopyCode.Text = "Copy code";
CopyCode.TextColor3 = Color3.fromRGB(250, 251, 255);
CopyCode.TextSize = 14;
RunCode.Name = "RunCode";
RunCode.Parent = InfoButtonsScroll;
RunCode.BackgroundColor3 = colorSettings.MainButtons.BackgroundColor;
RunCode.BorderColor3 = colorSettings.MainButtons.BorderColor;
RunCode.Position = UDim2.new(0, 267, 0, 6);
RunCode.Size = UDim2.new(0, 248, 0, 22);
RunCode.ZIndex = 15;
RunCode.Font = Enum.Font.SourceSans;
RunCode.Text = "Execute";
RunCode.TextColor3 = Color3.fromRGB(250, 251, 255);
RunCode.TextSize = 14;
CopyScriptPath.Name = "CopyScriptPath";
CopyScriptPath.Parent = InfoButtonsScroll;
CopyScriptPath.BackgroundColor3 = colorSettings.MainButtons.BackgroundColor;
CopyScriptPath.BorderColor3 = colorSettings.MainButtons.BorderColor;
CopyScriptPath.Position = UDim2.new(0, 10, 0, 32);
CopyScriptPath.Size = UDim2.new(0, 248, 0, 22);
CopyScriptPath.ZIndex = 15;
CopyScriptPath.Font = Enum.Font.SourceSans;
CopyScriptPath.Text = "Copy script path";
CopyScriptPath.TextColor3 = Color3.fromRGB(250, 251, 255);
CopyScriptPath.TextSize = 14;
CopyDecompiled.Name = "CopyDecompiled";
CopyDecompiled.Parent = InfoButtonsScroll;
CopyDecompiled.BackgroundColor3 = colorSettings.MainButtons.BackgroundColor;
CopyDecompiled.BorderColor3 = colorSettings.MainButtons.BorderColor;
CopyDecompiled.Position = UDim2.new(0, 267, 0, 32);
CopyDecompiled.Size = UDim2.new(0, 248, 0, 22);
CopyDecompiled.ZIndex = 15;
CopyDecompiled.Font = Enum.Font.SourceSans;
CopyDecompiled.Text = "Copy decompiled script";
CopyDecompiled.TextColor3 = Color3.fromRGB(250, 251, 255);
CopyDecompiled.TextSize = 14;
IgnoreRemote.Name = "IgnoreRemote";
IgnoreRemote.Parent = InfoButtonsScroll;
IgnoreRemote.BackgroundColor3 = colorSettings.MainButtons.BackgroundColor;
IgnoreRemote.BorderColor3 = colorSettings.MainButtons.BorderColor;
IgnoreRemote.Position = UDim2.new(0, 267, 0, 58);
IgnoreRemote.Size = UDim2.new(0, 248, 0, 22);
IgnoreRemote.ZIndex = 15;
IgnoreRemote.Font = Enum.Font.SourceSans;
IgnoreRemote.Text = "Ignore remote";
IgnoreRemote.TextColor3 = Color3.fromRGB(250, 251, 255);
IgnoreRemote.TextSize = 14;
BlockRemote.Name = "Block Remote";
BlockRemote.Parent = InfoButtonsScroll;
BlockRemote.BackgroundColor3 = colorSettings.MainButtons.BackgroundColor;
BlockRemote.BorderColor3 = colorSettings.MainButtons.BorderColor;
BlockRemote.Position = UDim2.new(0, 10, 0, 84);
BlockRemote.Size = UDim2.new(0, 248, 0, 22);
BlockRemote.ZIndex = 15;
BlockRemote.Font = Enum.Font.SourceSans;
BlockRemote.Text = "Block remote from firing";
BlockRemote.TextColor3 = Color3.fromRGB(250, 251, 255);
BlockRemote.TextSize = 14;
DoNotStack.Name = "DoNotStack";
DoNotStack.Parent = InfoButtonsScroll;
DoNotStack.BackgroundColor3 = colorSettings.MainButtons.BackgroundColor;
DoNotStack.BorderColor3 = colorSettings.MainButtons.BorderColor;
DoNotStack.Position = UDim2.new(0, 10, 0, 58);
DoNotStack.Size = UDim2.new(0, 248, 0, 22);
DoNotStack.ZIndex = 15;
DoNotStack.Font = Enum.Font.SourceSans;
DoNotStack.Text = "Unstack new args";
DoNotStack.TextColor3 = Color3.fromRGB(250, 251, 255);
DoNotStack.TextSize = 14;
Clear.Name = "Clear";
Clear.Parent = InfoButtonsScroll;
Clear.BackgroundColor3 = colorSettings.MainButtons.BackgroundColor;
Clear.BorderColor3 = colorSettings.MainButtons.BorderColor;
Clear.Position = UDim2.new(0, 267, 0, 84);
Clear.Size = UDim2.new(0, 248, 0, 22);
Clear.ZIndex = 15;
Clear.Font = Enum.Font.SourceSans;
Clear.Text = "Clear logs";
Clear.TextColor3 = Color3.fromRGB(250, 251, 255);
Clear.TextSize = 14;
-- [PATCH TS-5b] CopyReturn config block dihapus (tombol dead, lihat TS-5a).
tstate.SpamRemote.Name = "SpamRemote";
tstate.SpamRemote.Parent = InfoButtonsScroll;
tstate.SpamRemote.BackgroundColor3 = colorSettings.MainButtons.BackgroundColor;
tstate.SpamRemote.BorderColor3 = colorSettings.MainButtons.BorderColor;
tstate.SpamRemote.Position = UDim2.new(0, 10, 0, 110);
tstate.SpamRemote.Size = UDim2.new(0, 248, 0, 22);
tstate.SpamRemote.ZIndex = 15;
tstate.SpamRemote.Font = Enum.Font.SourceSans;
tstate.SpamRemote.Text = "Spam Remote: OFF";
tstate.SpamRemote.TextColor3 = Color3.fromRGB(250, 251, 255);
tstate.SpamRemote.TextSize = 14;
tstate.SpamDelayBox.Name = "SpamDelayBox";
tstate.SpamDelayBox.Parent = InfoButtonsScroll;
tstate.SpamDelayBox.BackgroundColor3 = colorSettings.MainButtons.BackgroundColor;
tstate.SpamDelayBox.BorderColor3 = colorSettings.MainButtons.BorderColor;
tstate.SpamDelayBox.Position = UDim2.new(0, 267, 0, 110);
tstate.SpamDelayBox.Size = UDim2.new(0, 248, 0, 22);
tstate.SpamDelayBox.ZIndex = 15;
tstate.SpamDelayBox.Font = Enum.Font.SourceSans;
tstate.SpamDelayBox.PlaceholderText = "Spam delay seconds";
tstate.SpamDelayBox.Text = "0";
tstate.SpamDelayBox.TextColor3 = Color3.fromRGB(250, 251, 255);
tstate.SpamDelayBox.TextSize = 14;
tstate.SpamDelayBox.ClearTextOnFocus = false;
tstate.SpamMode.Name = "SpamMode";
tstate.SpamMode.Parent = InfoButtonsScroll;
tstate.SpamMode.BackgroundColor3 = colorSettings.MainButtons.BackgroundColor;
tstate.SpamMode.BorderColor3 = colorSettings.MainButtons.BorderColor;
tstate.SpamMode.Position = UDim2.new(0, 10, 0, 136);
tstate.SpamMode.Size = UDim2.new(0, 505, 0, 22);
tstate.SpamMode.ZIndex = 15;
tstate.SpamMode.Font = Enum.Font.SourceSans;
tstate.SpamMode.Text = "Spam Mode: PreSimulation";
tstate.SpamMode.TextColor3 = Color3.fromRGB(250, 251, 255);
tstate.SpamMode.TextSize = 14;
ClientEventToggle.Name = "ClientEventToggle";
ClientEventToggle.Parent = InfoButtonsScroll;
ClientEventToggle.BackgroundColor3 = colorSettings.MainButtons.BackgroundColor;
ClientEventToggle.BorderColor3 = colorSettings.MainButtons.BorderColor;
ClientEventToggle.Position = UDim2.new(0, 10, 0, 188);
ClientEventToggle.Size = UDim2.new(0, 248, 0, 22);
ClientEventToggle.ZIndex = 15;
ClientEventToggle.Font = Enum.Font.SourceSans;
ClientEventToggle.Text = "Log OnClientEvent: OFF";
ClientEventToggle.TextColor3 = Color3.fromRGB(250, 251, 255);
ClientEventToggle.TextSize = 14;
PathModeBtn.Name = "PathModeBtn";
PathModeBtn.Parent = InfoButtonsScroll;
PathModeBtn.BackgroundColor3 = colorSettings.MainButtons.BackgroundColor;
PathModeBtn.BorderColor3 = colorSettings.MainButtons.BorderColor;
PathModeBtn.Position = UDim2.new(0, 267, 0, 188);
PathModeBtn.Size = UDim2.new(0, 248, 0, 22);
PathModeBtn.ZIndex = 15;
PathModeBtn.Font = Enum.Font.SourceSans;
PathModeBtn.Text = "Path: .";
PathModeBtn.TextColor3 = Color3.fromRGB(250, 251, 255);
PathModeBtn.TextSize = 14;

-- [PATCH 2] WhileLoop sebelumnya tidak di-parent — fitur mati
WhileLoop.Name = "WhileLoop";
WhileLoop.Parent = InfoButtonsScroll;
WhileLoop.BackgroundColor3 = colorSettings.MainButtons.BackgroundColor;
WhileLoop.BorderColor3 = colorSettings.MainButtons.BorderColor;
WhileLoop.Position = UDim2.new(0, 10, 0, 162);
WhileLoop.Size = UDim2.new(0, 505, 0, 22);
WhileLoop.ZIndex = 15;
WhileLoop.Font = Enum.Font.SourceSans;
WhileLoop.Text = "Copy as while-loop";
WhileLoop.TextColor3 = Color3.fromRGB(250, 251, 255);
WhileLoop.TextSize = 14;

-- [INTEGRATION] ConditionsBtn + HexStringsBtn (baris baru y=216)
ConditionsBtn.Name = "ConditionsBtn";
ConditionsBtn.Parent = InfoButtonsScroll;
ConditionsBtn.BackgroundColor3 = colorSettings.MainButtons.BackgroundColor;
ConditionsBtn.BorderColor3 = colorSettings.MainButtons.BorderColor;
ConditionsBtn.Position = UDim2.new(0, 10, 0, 214);
ConditionsBtn.Size = UDim2.new(0, 248, 0, 22);
ConditionsBtn.ZIndex = 15;
ConditionsBtn.Font = Enum.Font.SourceSans;
ConditionsBtn.Text = "Conditions";
ConditionsBtn.TextColor3 = Color3.fromRGB(250, 251, 255);
ConditionsBtn.TextSize = 14;
HexStringsBtn.Name = "HexStringsBtn";
HexStringsBtn.Parent = InfoButtonsScroll;
HexStringsBtn.BackgroundColor3 = colorSettings.MainButtons.BackgroundColor;
HexStringsBtn.BorderColor3 = colorSettings.MainButtons.BorderColor;
HexStringsBtn.Position = UDim2.new(0, 267, 0, 214);
HexStringsBtn.Size = UDim2.new(0, 248, 0, 22);
HexStringsBtn.ZIndex = 15;
HexStringsBtn.Font = Enum.Font.SourceSans;
HexStringsBtn.Text = "Hex strings: OFF";
HexStringsBtn.TextColor3 = Color3.fromRGB(250, 251, 255);
HexStringsBtn.TextSize = 14;

-- [INTEGRATION] ConditionsFrame — overlay seukuran InfoFrame (child of mainFrame)
ConditionsFrame.Name = "ConditionsFrame";
ConditionsFrame.Parent = mainFrame;
ConditionsFrame.BackgroundColor3 = colorSettings.Main.MainBackgroundColor;
ConditionsFrame.BorderColor3 = colorSettings.Main.MainBackgroundColor;
ConditionsFrame.Position = UDim2.new(0, 207, 0, 0);
ConditionsFrame.Size = UDim2.new(0, 553, 0, 322);
ConditionsFrame.ZIndex = 25;
ConditionsFrame.Visible = false;
CondHeader.Name = "CondHeader";
CondHeader.Parent = ConditionsFrame;
CondHeader.BackgroundTransparency = 1;
CondHeader.Position = UDim2.new(0, 14, 0, -1);
CondHeader.Size = UDim2.new(0, 520, 0, 35);
CondHeader.ZIndex = 26;
CondHeader.Font = Enum.Font.SourceSans;
CondHeader.Text = "Conditions";
CondHeader.TextColor3 = colorSettings.Main.HeaderTextColor;
CondHeader.TextSize = 17;
CondHeader.TextXAlignment = Enum.TextXAlignment.Left;
CondClose.Name = "CondClose";
CondClose.Parent = ConditionsFrame;
CondClose.BackgroundColor3 = colorSettings.Main.HeaderColor;
CondClose.BorderColor3 = colorSettings.Main.HeaderColor;
CondClose.Position = UDim2.new(0, 529, 0, 2);
CondClose.Size = UDim2.new(0, 22, 0, 22);
CondClose.ZIndex = 26;
CondClose.Font = Enum.Font.SourceSans;
CondClose.Text = "<";
CondClose.TextColor3 = Color3.fromRGB(250, 251, 255);
CondClose.TextSize = 14;
CondListScroll.Name = "CondListScroll";
CondListScroll.Parent = ConditionsFrame;
CondListScroll.Active = true;
CondListScroll.BackgroundColor3 = colorSettings.Main.MainBackgroundColor;
CondListScroll.BorderColor3 = colorSettings.Main.MainBackgroundColor;
CondListScroll.Position = UDim2.new(0, 14, 0, 40);
CondListScroll.Size = UDim2.new(0, 525, 0, 180);
CondListScroll.ZIndex = 26;
CondListScroll.CanvasSize = UDim2.new(0, 0, 0, 0);
CondListScroll.ScrollBarThickness = 6;
CondListScroll.VerticalScrollBarPosition = Enum.VerticalScrollBarPosition.Left;
CondListScroll.ScrollBarImageColor3 = colorSettings.Main.ScrollBarImageColor;
CondIndexBox.Name = "CondIndexBox";
CondIndexBox.Parent = ConditionsFrame;
CondIndexBox.BackgroundColor3 = colorSettings.MainButtons.BackgroundColor;
CondIndexBox.BorderColor3 = colorSettings.MainButtons.BorderColor;
CondIndexBox.Position = UDim2.new(0, 14, 0, 230);
CondIndexBox.Size = UDim2.new(0, 60, 0, 22);
CondIndexBox.ZIndex = 26;
CondIndexBox.Font = Enum.Font.SourceSans;
CondIndexBox.PlaceholderText = "arg #";
CondIndexBox.Text = "1";
CondIndexBox.TextColor3 = Color3.fromRGB(250, 251, 255);
CondIndexBox.TextSize = 14;
CondIndexBox.ClearTextOnFocus = false;
CondStatusBtn.Name = "CondStatusBtn";
CondStatusBtn.Parent = ConditionsFrame;
CondStatusBtn.BackgroundColor3 = colorSettings.MainButtons.BackgroundColor;
CondStatusBtn.BorderColor3 = colorSettings.MainButtons.BorderColor;
CondStatusBtn.Position = UDim2.new(0, 80, 0, 230);
CondStatusBtn.Size = UDim2.new(0, 110, 0, 22);
CondStatusBtn.ZIndex = 26;
CondStatusBtn.Font = Enum.Font.SourceSans;
CondStatusBtn.Text = "Status: Ignore";
CondStatusBtn.TextColor3 = Color3.fromRGB(127, 143, 166);
CondStatusBtn.TextSize = 14;
CondValueTypeBtn.Name = "CondValueTypeBtn";
CondValueTypeBtn.Parent = ConditionsFrame;
CondValueTypeBtn.BackgroundColor3 = colorSettings.MainButtons.BackgroundColor;
CondValueTypeBtn.BorderColor3 = colorSettings.MainButtons.BorderColor;
CondValueTypeBtn.Position = UDim2.new(0, 196, 0, 230);
CondValueTypeBtn.Size = UDim2.new(0, 110, 0, 22);
CondValueTypeBtn.ZIndex = 26;
CondValueTypeBtn.Font = Enum.Font.SourceSans;
CondValueTypeBtn.Text = "Match: Value";
CondValueTypeBtn.TextColor3 = Color3.fromRGB(250, 251, 255);
CondValueTypeBtn.TextSize = 14;
CondTypeBox.Name = "CondTypeBox";
CondTypeBox.Parent = ConditionsFrame;
CondTypeBox.BackgroundColor3 = colorSettings.MainButtons.BackgroundColor;
CondTypeBox.BorderColor3 = colorSettings.MainButtons.BorderColor;
CondTypeBox.Position = UDim2.new(0, 312, 0, 230);
CondTypeBox.Size = UDim2.new(0, 120, 0, 22);
CondTypeBox.ZIndex = 26;
CondTypeBox.Font = Enum.Font.SourceSans;
CondTypeBox.PlaceholderText = "typeof (string/number/Instance...)";
CondTypeBox.Text = "";
CondTypeBox.TextColor3 = Color3.fromRGB(250, 251, 255);
CondTypeBox.TextSize = 14;
CondTypeBox.Visible = false;
CondValueBox.Name = "CondValueBox";
CondValueBox.Parent = ConditionsFrame;
CondValueBox.BackgroundColor3 = colorSettings.MainButtons.BackgroundColor;
CondValueBox.BorderColor3 = colorSettings.MainButtons.BorderColor;
CondValueBox.Position = UDim2.new(0, 312, 0, 230);
CondValueBox.Size = UDim2.new(0, 120, 0, 22);
CondValueBox.ZIndex = 26;
CondValueBox.Font = Enum.Font.SourceSans;
CondValueBox.PlaceholderText = "value (Lua expr, e.g. 42 or \"hi\")";
CondValueBox.Text = "";
CondValueBox.TextColor3 = Color3.fromRGB(250, 251, 255);
CondValueBox.TextSize = 14;
CondAddBtn.Name = "CondAddBtn";
CondAddBtn.Parent = ConditionsFrame;
CondAddBtn.BackgroundColor3 = colorSettings.MainButtons.BackgroundColor;
CondAddBtn.BorderColor3 = colorSettings.MainButtons.BorderColor;
CondAddBtn.Position = UDim2.new(0, 438, 0, 230);
CondAddBtn.Size = UDim2.new(0, 101, 0, 22);
CondAddBtn.ZIndex = 26;
CondAddBtn.Font = Enum.Font.SourceSans;
CondAddBtn.Text = "Add condition";
CondAddBtn.TextColor3 = Color3.fromRGB(250, 251, 255);
CondAddBtn.TextSize = 14;
CondHint.Name = "CondHint";
CondHint.Parent = ConditionsFrame;
CondHint.BackgroundTransparency = 1;
CondHint.Position = UDim2.new(0, 14, 0, 258);
CondHint.Size = UDim2.new(0, 525, 0, 40);
CondHint.ZIndex = 26;
CondHint.Font = Enum.Font.SourceSans;
CondHint.Text = "Match=Type uses typeof(arg). Match=Value uses a Lua expression (42, \"hi\", true). Click a row below to remove it.";
CondHint.TextColor3 = Color3.fromRGB(127, 143, 166);
CondHint.TextSize = 12;
CondHint.TextWrapped = true;
CondHint.TextXAlignment = Enum.TextXAlignment.Left;
CondHint.TextYAlignment = Enum.TextYAlignment.Top;

-- [PATCH VIS-A2] Panel aktivitas MCP — menampilkan tstate.mcpActivity
-- (aksi record() dari seluruh helper bridge: ping/replay/fire/block/...).
-- Gaya: sama seperti ConditionsFrame overlay (553x322 @ 207,0).
-- Semua instance dalam function-scope (limit 200 local main-chunk).
tstate.visBuildPanel = function()
local MCPPanel = Instance.new("Frame")
MCPPanel.Name = "MCPPanel"
MCPPanel.Parent = mainFrame
MCPPanel.BackgroundColor3 = colorSettings.Main.MainBackgroundColor
MCPPanel.BorderColor3 = colorSettings.Main.MainBackgroundColor
MCPPanel.Position = UDim2.new(0, 207, 0, 0)
MCPPanel.Size = UDim2.new(0, 553, 0, 322)
MCPPanel.ZIndex = 40
MCPPanel.Visible = false
local MCPPanelTitle = Instance.new("TextLabel")
MCPPanelTitle.Name = "MCPPanelTitle"
MCPPanelTitle.Parent = MCPPanel
MCPPanelTitle.BackgroundColor3 = colorSettings.Main.HeaderColor
MCPPanelTitle.BorderColor3 = colorSettings.Main.HeaderColor
MCPPanelTitle.Size = UDim2.new(0, 553, 0, 26)
MCPPanelTitle.ZIndex = 41
MCPPanelTitle.Font = Enum.Font.SourceSans
MCPPanelTitle.Text = "MCP Bridge Activity"
MCPPanelTitle.TextColor3 = colorSettings.Main.HeaderTextColor
MCPPanelTitle.TextSize = 17
local MCPClose = Instance.new("TextButton")
MCPClose.Name = "MCPClose"
MCPClose.Parent = MCPPanel
MCPClose.Position = UDim2.new(0, 529, 0, 2)
MCPClose.Size = UDim2.new(0, 22, 0, 22)
MCPClose.BackgroundColor3 = colorSettings.Main.HeaderColor
MCPClose.BorderColor3 = colorSettings.Main.HeaderColor
MCPClose.ZIndex = 41
MCPClose.Font = Enum.Font.SourceSans
MCPClose.Text = "X"
MCPClose.TextColor3 = Color3.fromRGB(0, 0, 0)
MCPClose.TextSize = 20
local MCPListScroll = Instance.new("ScrollingFrame")
MCPListScroll.Name = "MCPListScroll"
MCPListScroll.Parent = MCPPanel
MCPListScroll.BackgroundColor3 = colorSettings.Main.MainBackgroundColor
MCPListScroll.BorderColor3 = colorSettings.Main.MainBackgroundColor
MCPListScroll.Position = UDim2.new(0, 14, 0, 34)
MCPListScroll.Size = UDim2.new(0, 525, 0, 250)
MCPListScroll.ZIndex = 41
MCPListScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
MCPListScroll.ScrollBarThickness = 6
MCPListScroll.VerticalScrollBarPosition = Enum.VerticalScrollBarPosition.Left
local MCPRefresh = Instance.new("TextButton")
MCPRefresh.Name = "MCPRefresh"
MCPRefresh.Parent = MCPPanel
MCPRefresh.Position = UDim2.new(0, 14, 0, 292)
MCPRefresh.Size = UDim2.new(0, 120, 0, 22)
MCPRefresh.BackgroundColor3 = colorSettings.MainButtons.BackgroundColor
MCPRefresh.BorderColor3 = colorSettings.MainButtons.BorderColor
MCPRefresh.ZIndex = 41
MCPRefresh.Font = Enum.Font.SourceSans
MCPRefresh.Text = "Refresh"
MCPRefresh.TextColor3 = Color3.fromRGB(250, 251, 255)
MCPRefresh.TextSize = 14
local MCPStat = Instance.new("TextLabel")
MCPStat.Name = "MCPStat"
MCPStat.Parent = MCPPanel
MCPStat.Position = UDim2.new(0, 144, 0, 292)
MCPStat.Size = UDim2.new(0, 395, 0, 22)
MCPStat.BackgroundTransparency = 1
MCPStat.ZIndex = 41
MCPStat.Font = Enum.Font.SourceSans
MCPStat.Text = ""
MCPStat.TextColor3 = Color3.fromRGB(127, 143, 166)
MCPStat.TextSize = 13
MCPStat.TextXAlignment = Enum.TextXAlignment.Left
return MCPPanel, MCPPanelTitle, MCPClose, MCPListScroll, MCPRefresh, MCPStat
end
do
local _p, _t, _c, _l, _r, _s = tstate.visBuildPanel()
tstate.visMCPPanel, tstate.visMCPPanelTitle, tstate.visMCPClose,
		tstate.visMCPListScroll, tstate.visMCPRefresh, tstate.visMCPStat = _p, _t, _c, _l, _r, _s
end

-- [PATCH KRITIK D1] Script Info panel — informasi script pemanggil dari
-- remote terpilih: path, class, source/decompile availability.
-- JUJUR: ini info caller-reference (remoteScripts[]), bukan Script Scanner
-- penuh yang memindai seluruh script di game.
tstate.visBuildScriptPanel = function()
local panel = Instance.new("Frame")
panel.Name = "ScriptInfoPanel"
panel.Parent = mainFrame
panel.BackgroundColor3 = colorSettings.Main.MainBackgroundColor
panel.BorderColor3 = colorSettings.Main.MainBackgroundColor
panel.Position = UDim2.new(0, 207, 0, 0)
panel.Size = UDim2.new(0, 553, 0, 322)
panel.ZIndex = 43
panel.Visible = false
local title = Instance.new("TextLabel")
title.Name = "ScriptInfoTitle"
title.Parent = panel
title.BackgroundColor3 = colorSettings.Main.HeaderColor
title.BorderColor3 = colorSettings.Main.HeaderColor
title.Size = UDim2.new(0, 553, 0, 26)
title.ZIndex = 44
title.Font = Enum.Font.SourceSans
title.Text = "Script Info (caller of selected remote)"
title.TextColor3 = colorSettings.Main.HeaderTextColor
title.TextSize = 17
local close = Instance.new("TextButton")
close.Name = "ScriptInfoClose"
close.Parent = panel
close.Position = UDim2.new(0, 529, 0, 2)
close.Size = UDim2.new(0, 22, 0, 22)
close.BackgroundColor3 = colorSettings.Main.HeaderColor
close.BorderColor3 = colorSettings.Main.HeaderColor
close.ZIndex = 44
close.Font = Enum.Font.SourceSans
close.Text = "X"
close.TextColor3 = Color3.fromRGB(0, 0, 0)
close.TextSize = 20
local listScroll = Instance.new("ScrollingFrame")
listScroll.Name = "ScriptInfoList"
listScroll.Parent = panel
listScroll.BackgroundColor3 = colorSettings.Main.MainBackgroundColor
listScroll.BorderColor3 = colorSettings.Main.MainBackgroundColor
listScroll.Position = UDim2.new(0, 14, 0, 34)
listScroll.Size = UDim2.new(0, 525, 0, 276)
listScroll.ZIndex = 44
listScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
listScroll.ScrollBarThickness = 6
listScroll.VerticalScrollBarPosition = Enum.VerticalScrollBarPosition.Left
local note = Instance.new("TextLabel")
note.Name = "ScriptInfoNote"
note.Parent = panel
note.BackgroundTransparency = 1
note.Position = UDim2.new(0, 14, 0, 312)
note.Size = UDim2.new(0, 525, 0, 12)
note.ZIndex = 44
note.Font = Enum.Font.SourceSans
note.Text = "// script info = caller reference only (bukan full Script Scanner)"
note.TextColor3 = Color3.fromRGB(127, 143, 166)
note.TextSize = 11
note.TextXAlignment = Enum.TextXAlignment.Left
close.MouseButton1Click:Connect(function()
	panel.Visible = false
	InfoFrame.Visible = true
end)
return panel, listScroll
end
do
local _pn, _ls = tstate.visBuildScriptPanel()
tstate.visScriptPanel, tstate.visScriptList = _pn, _ls
end



-- [DEPTH GUI] Deep Trace panel — desain baru (dark + cyan, Font Code,
-- UICorner, RichText rows, pill selector). Sengaja beda dari gaya ArchelonSpy lama.
-- FIX: instansi UI dibuat dalam function-scope agar tidak menambah local
-- variables main chunk (limit 200 Luau — penyebab chunk gagal load).
local function buildDeepUI()
local DeepTraceFrame = Instance.new("Frame")
local DeepTitle = Instance.new("TextLabel")
local DeepSubtitle = Instance.new("TextLabel")
local DeepClose = Instance.new("TextButton")
local DeepPillsFrame = Instance.new("Frame")
local DeepPillStack = Instance.new("TextButton")
local DeepPillUps = Instance.new("TextButton")
local DeepPillCons = Instance.new("TextButton")
local DeepPillInfo = Instance.new("TextButton")
local DeepPillClosure = Instance.new("TextButton")
local DeepListScroll = Instance.new("ScrollingFrame")
local DeepStatus = Instance.new("TextLabel")
local DeepBtn = Instance.new("TextButton")

DeepTraceFrame.Name = "DeepTraceFrame"
DeepTraceFrame.Parent = mainFrame
DeepTraceFrame.BackgroundColor3 = Color3.fromRGB(13, 17, 23)
DeepTraceFrame.BorderSizePixel = 0
DeepTraceFrame.Position = UDim2.new(0, 207, 0, 0)
DeepTraceFrame.Size = UDim2.new(0, 553, 0, 322)
DeepTraceFrame.ZIndex = 35
DeepTraceFrame.Visible = false
local DeepCorner = Instance.new("UICorner")
DeepCorner.CornerRadius = UDim.new(0, 10)
DeepCorner.Parent = DeepTraceFrame
DeepTitle.Name = "DeepTitle"
DeepTitle.Parent = DeepTraceFrame
DeepTitle.BackgroundTransparency = 1
DeepTitle.Position = UDim2.new(0, 14, 0, 8)
DeepTitle.Size = UDim2.new(0, 300, 0, 26)
DeepTitle.ZIndex = 36
DeepTitle.Font = Enum.Font.Code
DeepTitle.Text = "// DEEP TRACE"
DeepTitle.TextColor3 = Color3.fromRGB(0, 209, 178)
DeepTitle.TextSize = 20
DeepTitle.TextXAlignment = Enum.TextXAlignment.Left
DeepSubtitle.Name = "DeepSubtitle"
DeepSubtitle.Parent = DeepTraceFrame
DeepSubtitle.BackgroundTransparency = 1
DeepSubtitle.Position = UDim2.new(0, 14, 0, 32)
DeepSubtitle.Size = UDim2.new(0, 480, 0, 16)
DeepSubtitle.ZIndex = 36
DeepSubtitle.Font = Enum.Font.Code
DeepSubtitle.Text = "caller context > stack / upvalues / constants"
DeepSubtitle.TextColor3 = Color3.fromRGB(105, 112, 125)
DeepSubtitle.TextSize = 12
DeepSubtitle.TextXAlignment = Enum.TextXAlignment.Left
DeepClose.Name = "DeepClose"
DeepClose.Parent = DeepTraceFrame
DeepClose.BackgroundColor3 = Color3.fromRGB(22, 27, 34)
DeepClose.BorderSizePixel = 0
DeepClose.Text = "x"
DeepClose.TextColor3 = Color3.fromRGB(139, 148, 158)
DeepClose.Font = Enum.Font.Code
DeepClose.TextSize = 16
DeepClose.Position = UDim2.new(0, 519, 0, 8)
DeepClose.Size = UDim2.new(0, 22, 0, 22)
DeepClose.ZIndex = 36
local DeepCloseCorner = Instance.new("UICorner")
DeepCloseCorner.CornerRadius = UDim.new(0, 6)
DeepCloseCorner.Parent = DeepClose
DeepPillsFrame.Name = "DeepPillsFrame"
DeepPillsFrame.Parent = DeepTraceFrame
DeepPillsFrame.BackgroundTransparency = 1
DeepPillsFrame.Position = UDim2.new(0, 14, 0, 56)
DeepPillsFrame.Size = UDim2.new(0, 525, 0, 24)
DeepPillsFrame.ZIndex = 36
local pillDefs = {
	{ obj = DeepPillStack, label = "STACK", off = 0, w = 80 },
	{ obj = DeepPillUps, label = "UPVALUES", off = 86, w = 100 },
	{ obj = DeepPillCons, label = "CONSTANTS", off = 192, w = 110 },
	{ obj = DeepPillInfo, label = "INFO", off = 308, w = 70 },
	-- [PATCH KRITIK D2] ClosureSpy jujur: pill CLOSURE menampilkan ringkasan
	-- closure caller (upv + cons + proto count bila getprotos tersedia).
	{ obj = DeepPillClosure, label = "CLOSURE", off = 384, w = 90 }
}
for _, p in pillDefs do
	local btn = p.obj
	btn.Name = "DeepPill" .. p.label
	btn.Parent = DeepPillsFrame
	btn.BackgroundColor3 = Color3.fromRGB(22, 27, 34)
	btn.BorderSizePixel = 0
	btn.Font = Enum.Font.Code
	btn.Text = p.label
	btn.TextColor3 = Color3.fromRGB(139, 148, 158)
	btn.TextSize = 12
	btn.Position = UDim2.new(0, p.off, 0, 0)
	btn.Size = UDim2.new(0, p.w, 0, 22)
	btn.ZIndex = 36
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(1, 0)
	c.Parent = btn
end
DeepPillStack.TextColor3 = Color3.fromRGB(0, 209, 178)
DeepListScroll.Name = "DeepListScroll"
DeepListScroll.Parent = DeepTraceFrame
DeepListScroll.BackgroundColor3 = Color3.fromRGB(9, 12, 16)
DeepListScroll.BorderSizePixel = 0
DeepListScroll.Position = UDim2.new(0, 14, 0, 88)
DeepListScroll.Size = UDim2.new(0, 525, 0, 196)
DeepListScroll.ZIndex = 36
DeepListScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
DeepListScroll.ScrollBarThickness = 4
DeepListScroll.ScrollBarImageColor3 = Color3.fromRGB(0, 209, 178)
local DeepListCorner = Instance.new("UICorner")
DeepListCorner.CornerRadius = UDim.new(0, 8)
DeepListCorner.Parent = DeepListScroll
DeepStatus.Name = "DeepStatus"
DeepStatus.Parent = DeepTraceFrame
DeepStatus.BackgroundTransparency = 1
DeepStatus.Position = UDim2.new(0, 14, 0, 292)
DeepStatus.Size = UDim2.new(0, 525, 0, 20)
DeepStatus.ZIndex = 36
DeepStatus.Font = Enum.Font.Code
DeepStatus.Text = ""
DeepStatus.TextColor3 = Color3.fromRGB(63, 185, 160)
DeepStatus.TextSize = 12
DeepStatus.TextXAlignment = Enum.TextXAlignment.Left

DeepBtn.Name = "DeepBtn"
DeepBtn.Parent = InfoButtonsScroll
DeepBtn.BackgroundColor3 = colorSettings.MainButtons.BackgroundColor
DeepBtn.BorderColor3 = colorSettings.MainButtons.BorderColor
DeepBtn.Position = UDim2.new(0, 10, 0, 240)
DeepBtn.Size = UDim2.new(0, 505, 0, 22)
DeepBtn.ZIndex = 15
DeepBtn.Font = Enum.Font.SourceSans
DeepBtn.Text = "Deep trace caller"
DeepBtn.TextColor3 = Color3.fromRGB(250, 251, 255)
DeepBtn.TextSize = 14
-- [PATCH KRITIK D3] tombol Script info: tampilkan panel info script pemanggil
local ScriptInfoBtn = Instance.new("TextButton")
ScriptInfoBtn.Name = "ScriptInfoBtn"
ScriptInfoBtn.Parent = InfoButtonsScroll
ScriptInfoBtn.BackgroundColor3 = colorSettings.MainButtons.BackgroundColor
ScriptInfoBtn.BorderColor3 = colorSettings.MainButtons.BorderColor
ScriptInfoBtn.Position = UDim2.new(0, 267, 0, 262)
ScriptInfoBtn.Size = UDim2.new(0, 248, 0, 22)
ScriptInfoBtn.ZIndex = 15
ScriptInfoBtn.Font = Enum.Font.SourceSans
ScriptInfoBtn.Text = "Script info"
ScriptInfoBtn.TextColor3 = Color3.fromRGB(250, 251, 255)
ScriptInfoBtn.TextSize = 14
return {
	DeepTraceFrame = DeepTraceFrame,
	DeepSubtitle = DeepSubtitle,
	DeepListScroll = DeepListScroll,
	DeepStatus = DeepStatus,
	DeepBtn = DeepBtn,
	DeepClose = DeepClose,
	DeepPillStack = DeepPillStack,
	DeepPillUps = DeepPillUps,
	DeepPillCons = DeepPillCons,
	DeepPillInfo = DeepPillInfo,
	DeepPillClosure = DeepPillClosure
}
end
local Deep = buildDeepUI()

FrameDivider.Name = "FrameDivider";
FrameDivider.Parent = InfoFrame;
FrameDivider.BackgroundColor3 = Color3.fromRGB(53, 59, 72);
FrameDivider.BorderColor3 = Color3.fromRGB(53, 59, 72);
FrameDivider.Position = UDim2.new(0, 3, 0, 0);
FrameDivider.Size = UDim2.new(0, 4, 0, 322);
FrameDivider.ZIndex = 7;
local InfoFrameOpen = true;
CloseInfoFrame.Name = "CloseInfoFrame";
CloseInfoFrame.Parent = InfoFrame;
CloseInfoFrame.BackgroundColor3 = colorSettings.Main.HeaderColor;
CloseInfoFrame.BorderColor3 = colorSettings.Main.HeaderColor;
CloseInfoFrame.Position = UDim2.new(0, 529, 0, 2);
CloseInfoFrame.Size = UDim2.new(0, 22, 0, 22);
CloseInfoFrame.ZIndex = 18;
CloseInfoFrame.Font = Enum.Font.SourceSansLight;
CloseInfoFrame.Text = "X";
CloseInfoFrame.TextColor3 = Color3.fromRGB(0, 0, 0);
CloseInfoFrame.TextSize = 20;
OpenInfoFrame.Name = "OpenInfoFrame";
OpenInfoFrame.Parent = mainFrame;
OpenInfoFrame.BackgroundColor3 = colorSettings.Main.HeaderColor;
OpenInfoFrame.BorderColor3 = colorSettings.Main.HeaderColor;
OpenInfoFrame.Position = UDim2.new(0, 185, 0, 2);
OpenInfoFrame.Size = UDim2.new(0, 22, 0, 22);
OpenInfoFrame.ZIndex = 18;
OpenInfoFrame.Font = Enum.Font.SourceSans;
OpenInfoFrame.Text = ">";
OpenInfoFrame.TextColor3 = Color3.fromRGB(0, 0, 0);
OpenInfoFrame.TextSize = 16;
Minimize.Name = "Minimize";
Minimize.Parent = mainFrame;
Minimize.BackgroundColor3 = colorSettings.Main.HeaderColor;
Minimize.BorderColor3 = colorSettings.Main.HeaderColor;
Minimize.Position = UDim2.new(0, 164, 0, 2);
Minimize.Size = UDim2.new(0, 22, 0, 22);
Minimize.ZIndex = 18;
Minimize.Font = Enum.Font.SourceSans;
Minimize.Text = "_";
Minimize.TextColor3 = Color3.fromRGB(0, 0, 0);
Minimize.TextSize = 16;
CallsScroll.Name = "CallsScroll";
CallsScroll.Parent = InfoFrame;
CallsScroll.Active = true;
CallsScroll.BackgroundColor3 = colorSettings.Main.MainBackgroundColor;
CallsScroll.BorderColor3 = colorSettings.Main.MainBackgroundColor;
CallsScroll.Position = InfoButtonsScroll.Position;
CallsScroll.Size = InfoButtonsScroll.Size;
CallsScroll.ZIndex = 30;
CallsScroll.CanvasSize = UDim2.new(0, 0, 0, 0);
CallsScroll.ScrollBarThickness = 6;
CallsScroll.VerticalScrollBarPosition = Enum.VerticalScrollBarPosition.Left;
CallsScroll.ScrollBarImageColor3 = colorSettings.Main.ScrollBarImageColor;
CallsScroll.Visible = false;
CallButton.Name = "CallButton";
CallButton.Parent = CallsScroll;
CallButton.BackgroundColor3 = colorSettings.MainButtons.BackgroundColor;
CallButton.BorderColor3 = colorSettings.MainButtons.BorderColor;
CallButton.Position = UDim2.new(0, 10, 0, 10);
CallButton.Size = UDim2.new(0, 505, 0, 24);
CallButton.ZIndex = 31;
CallButton.Font = Enum.Font.SourceSans;
CallButton.Text = "Call #1";
CallButton.TextColor3 = Color3.fromRGB(250, 251, 255);
CallButton.TextSize = 14;
CallButton.Visible = false;
__NAProtectUI(ArchelonSpyGUI);
local defaultButtonState = {}
local function ButtonEffect(textlabel, text)
	if not textlabel then
		return
	end
	local state = defaultButtonState[textlabel]
	if not state then
		state = {
			text = textlabel.Text,
			color = textlabel.TextColor3
		}
		defaultButtonState[textlabel] = state
	end
	local msg = text or "Copied!"
	textlabel.Text = msg
	textlabel.TextColor3 = Color3.fromRGB(76, 209, 55)
	task.delay(0.8, function()
		if defaultButtonState[textlabel] == state and textlabel.Parent then
			textlabel.Text = state.text
			textlabel.TextColor3 = state.color
		end
	end)
end
-- [PATCH TS-3] len() dihapus: dead code (hanya buffer.len yang dipakai).
local hasBuffer = type(buffer) == "table" and type(buffer.fromstring) == "function";
local function quoteString(str)
	str = tostring(str or "")
	local out = {
		"\""
	}
	for i = 1, #str do
		local b = string.byte(str, i)
		if b == 34 then
			out[#out + 1] = "\\\""
		elseif b == 92 then
			out[#out + 1] = "\\\\"
		elseif b == 10 then
			out[#out + 1] = "\\n"
		elseif b == 13 then
			out[#out + 1] = "\\r"
		elseif b == 9 then
			out[#out + 1] = "\\t"
		elseif b >= 32 and b <= 126 then
			out[#out + 1] = string.char(b)
		else
			out[#out + 1] = string.format("\\%03d", b)
		end
	end
	out[#out + 1] = "\""
	local literal = table.concat(out)
	-- [INTEGRATION] hex view: annotate string dgn hex dump kalau ada
	-- byte non-printable DAN hexStringView aktif. Literal tetap valid Lua.
	if hexStringView then
		local hasNonPrintable = false
		for i = 1, #str do
			local b = string.byte(str, i)
			if b < 32 or b > 126 then
				hasNonPrintable = true
				break
			end
		end
		if hasNonPrintable and #str > 0 then
			local hex = {}
			for i = 1, #str do
				hex[#hex + 1] = string.format("%02X", string.byte(str, i))
			end
			literal = literal .. " --[[HEX: " .. table.concat(hex, " ") .. "]]"
		end
	end
	return literal
end
local function isBufferValue(value)
	if not hasBuffer then
		return false
	end
	if typeof(value) == "buffer" then
		return true
	end
	if type(buffer.len) == "function" then
		local ok = pcall(buffer.len, value)
		return ok
	end
	return false
end
local function bufferLiteral(value)
	if type(buffer.tostring) == "function" then
		local ok, str = pcall(buffer.tostring, value)
		if ok and type(str) == "string" then
			return "buffer.fromstring(" .. quoteString(str) .. ")"
		end
	end
	if type(buffer.len) == "function" and type(buffer.readu8) == "function" then
		local okLen, len = pcall(buffer.len, value)
		if okLen and type(len) == "number" then
			local bytes = {}
			for i = 0, len - 1 do
				local okByte, byte = pcall(buffer.readu8, value, i)
				bytes[#bytes + 1] = tostring((okByte and type(byte) == "number") and byte or 0)
			end
			return "buffer.fromstring(string.char(" .. table.concat(bytes, ",") .. "))"
		end
	end
	return "buffer.fromstring(\"\")"
end
local function isArray(tbl)
	local max = 0;
	local c = 0;
	for k in pairs(tbl) do -- [FIX TS-SER-1] was: for k in tbl do
		if type(k) ~= "number" then
			return false;
		end;
		if k > max then
			max = k;
		end;
		c = c + 1;
	end;
	return max == c;
end;
local function serializeValue(v, depth)
	depth = depth or 0;
	local t = typeof(v);
	if t == "Instance" then
		return GetFullPathOfAnInstance(v);
	elseif isBufferValue(v) then
		return bufferLiteral(v);
	elseif t == "Vector3" then
		return string.format("Vector3.new(%s, %s, %s)", v.X, v.Y, v.Z);
	elseif t == "Vector2" then
		return string.format("Vector2.new(%s, %s)", v.X, v.Y);
	elseif t == "CFrame" then
		local comps = {
			v:GetComponents()
		};
		return "CFrame.new(" .. table.concat(comps, ", ") .. ")";
	elseif t == "Color3" then
		return string.format("Color3.new(%s, %s, %s)", v.R, v.G, v.B);
	elseif t == "BrickColor" then
		return string.format("BrickColor.new(%q)", v.Name);
	elseif t == "EnumItem" then
		return tostring(v);
	end;
	if type(v) == "string" then
		return quoteString(v);
	elseif type(v) == "number" or type(v) == "boolean" then
		return tostring(v);
	elseif type(v) == "table" then
		return convertTableToString(v, depth);
	elseif type(v) == "userdata" then
		return "(" .. tostring(v) .. ")";
	else
		return tostring(v);
	end;
end;
function convertTableToString(tbl, depth)
	depth = depth or 0;
	local indent = string.rep("\t", depth);
	if type(tbl) ~= "table" then
		return serializeValue(tbl, depth);
	end;
	local parts = {};
	local innerIndent = indent .. "\t";
	if isArray(tbl) then
		for i = 1, #tbl do
			parts[(#parts) + 1] = innerIndent .. serializeValue(tbl[i], depth + 1);
		end;
	else
		local keys = {};
		for k in pairs(tbl) do -- [FIX TS-SER-2] was: for k in tbl do
			keys[(#keys) + 1] = k;
		end;
		table.sort(keys, function(a, b)
			return tostring(a) < tostring(b);
		end);
		for _, k in ipairs(keys) do -- [FIX TS-SER-3] was: for _, k in keys do
			local keyStr;
			if type(k) == "string" and k:match("^[%a_][%w_]*$") then
				keyStr = k .. " = ";
			else
				keyStr = "[" .. serializeValue(k, depth + 1) .. "] = ";
			end;
			parts[(#parts) + 1] = innerIndent .. keyStr .. serializeValue(tbl[k], depth + 1);
		end;
	end;
	if #parts == 0 then
		return "{}";
	end;
	return "{\n" .. table.concat(parts, ",\n") .. "\n" .. indent .. "}";
end;
-- [INTEGRATION] Conditions matching (diadaptasi dari Hydroxide RemoteSpy).
-- rule = { types = {[typeof]=true}, values = {[serializedForm]=true} }
-- types  -> cocok berdasarkan typeof(arg)
-- values -> cocok berdasarkan serializeValue(arg) (string/number/bool/Instance path)
local function argMatchesRule(value, rule)
	if not rule then
		return false
	end
	local vt = typeof(value)
	if rule.types and rule.types[vt] then
		return true
	end
	if rule.values and next(rule.values) then
		local ok, ser = pcall(serializeValue, value, 0)
		if ok and rule.values[ser] then
			return true
		end
	end
	return false
end
-- remoteMatchesArgRule: cek apakah salah satu arg dari remote cocok rule di
-- ruleTable[remote]. Dipakai hook (block) dan handler (ignore).
local function remoteMatchesArgRule(remote, args, ruleTable)
	if not ruleTable then
		return false
	end
	local rules = ruleTable[remote]
	if not rules then
		return false
	end
	local n = args.n or #args
	for idx = 1, n do
		if argMatchesRule(args[idx], rules[idx]) then
			return true
		end
	end
	return false
end
local function buildNamedListTable(name, list)
	if type(list) ~= "table" then
		list = {
			list
		};
	end;
	local lines = {};
	local n = list.n or #list
	lines[(#lines) + 1] = "local " .. name .. " = {";
	for i = 1, n do
		lines[(#lines) + 1] = "\t[" .. i .. "] = " .. serializeValue(list[i], 1) .. ",";
	end;
	lines[(#lines) + 1] = "\tn = " .. tostring(n) .. ",";
	lines[(#lines) + 1] = "}";
	lines[(#lines) + 1] = "";
	return table.concat(lines, "\n");
end;
local function buildArgsTable(args)
	args = args or {};
	local n = args.n or #args;
	if n == 0 then
		return "";
	end;
	return buildNamedListTable("args", args);
end;
-- [PATCH TS-4] buildResultTable dihapus: dead code (tidak pernah dipanggil).
local function codeSize(text)
	text = tostring(text or ""):gsub("\r\n", "\n"):gsub("\r", "\n"):gsub("\t", "    ")
	local char = MeasureText("M", Code.TextSize, Code.Font, Vector2.new(1000, 1000))
	local cw = math.max(char.X, 8)
	local lh = math.max(char.Y + 2, 16)
	local lines = 0
	local longest = 0
	for line in (text .. "\n"):gmatch("(.-)\n") do
		lines = lines + 1
		if #line > longest then
			longest = #line
		end
	end
	if lines < 1 then
		lines = 1
	end
	local minW = math.max(CodeFrame.AbsoluteSize.X - 16, 509)
	local minH = math.max(CodeFrame.AbsoluteSize.Y - 16, 138)
	return math.max(longest * cw + 20, minW), math.max(lines * lh + 12, minH)
end
local function fitCode()
	local w, h = codeSize(Code.Text)
	Code.Size = UDim2.new(0, w, 0, h)
	CodeFrame.CanvasSize = UDim2.new(0, w + 16, 0, h + 12)
end
local function updateCodeDisplay(remote, args, isClientEvent, callType)
	if not remote then
		return
	end
	args = args or {}
	local ok, codeText = pcall(function()
		local path = GetFullPathOfAnInstance(remote)
		local okDesc, inGame = pcall(function()
			return remote:IsDescendantOf(game)
		end)
		local needsNil = not (okDesc and inGame)
		local n = args.n or #args
		local text
		if callType == "OnClientInvoke" then
			text = buildArgsTable(args) .. path .. ".OnClientInvoke = function(...)\n\treturn nil\nend"
		elseif isClientEvent or callType == "OnClientEvent" then
			local evtPath = path .. ".OnClientEvent"
			if n == 0 then
				text = "firesignal(" .. evtPath .. ")"
			else
				text = buildArgsTable(args) .. "firesignal(" .. evtPath .. ", unpack(args, 1, args.n or #args))"
			end
		elseif callType == "Bindable:Fire" then
			-- [PATCH INTG A] BindableEvent:Fire — BUKAN :FireServer (itu milik Remote)
			local call = ":Fire"
			if n == 0 then
				text = path .. call .. "()"
			else
				text = buildArgsTable(args) .. path .. call .. "(unpack(args, 1, args.n or #args))"
			end
		elseif callType == "Bindable:Invoke" then
			-- [PATCH INTG A] BindableFunction:Invoke — pemanggilan lokal, return nilai
			local call = ":Invoke"
			if n == 0 then
				text = "local ret = " .. path .. call .. "()\n-- ret: hasil Invoke (sinkron)"
			else
				text = buildArgsTable(args) .. "local ret = " .. path .. call .. "(unpack(args, 1, args.n or #args))\n-- ret: hasil Invoke (sinkron)"
			end
		else
			local call = (callType == "InvokeServer" and ":InvokeServer") or ":FireServer"
			if callType == nil and isA(remote, "RemoteFunction") then
				call = ":InvokeServer"
			end
			if callType == nil and isA(remote, "BindableEvent") then
				call = ":Fire"
			end
			if callType == nil and isA(remote, "BindableFunction") then
				call = ":Invoke"
			end
			if n == 0 then
				text = path .. call .. "()"
			else
				text = buildArgsTable(args) .. path .. call .. "(unpack(args, 1, args.n or #args))"
			end
		end
		if needsNil then
			text = getNilSource .. text
		end
		return text
	end)
	local finalText
	if not ok then
		local pathOk, path = pcall(GetFullPathOfAnInstance, remote)
		finalText = "-- Archelon Spy render error: " .. tostring(codeText) .. "\n" .. tostring(pathOk and path or remote)
	else
		finalText = codeText
	end
	local okSet = pcall(function()
		Code.Text = finalText
	end)
	if not okSet then
		Code.Text = "-- Archelon Spy text render error. The args contained invalid text bytes.\n" .. tostring(remote)
	end
	Code.TextWrapped = false
	fitCode()
end
Code:GetPropertyChangedSignal("Text"):Connect(fitCode)
CodeFrame:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitCode)
local function isRemoteEvent(obj)
	return isA(obj, "RemoteEvent") or isA(obj, "UnreliableRemoteEvent");
end;
local function isRemoteInstance(obj)
	return typeof(obj) == "Instance" and (isRemoteEvent(obj) or isA(obj, "RemoteFunction"))
end
-- [PATCH KRITIK C1] BindableEvent/BindableFunction = komunikasi ANTAR-SCRIPT
-- lokal (bukan client-server). ArchelonSpy sebelumnya RemoteSpy murni; kini
-- Bindable dideteksi & bisa dipantau (toggle ON/OFF, default ON).
-- Function-scope via tstate (limit 200 local main-chunk sudah penuh).
tstate.visBindables = tstate.visBindables or {}
tstate.visBindables.isBindableEvent = function(obj)
	return isA(obj, "BindableEvent")
end
tstate.visBindables.isBindableFunction = function(obj)
	return isA(obj, "BindableFunction")
end
tstate.visBindables.isBindableInstance = function(obj)
	return typeof(obj) == "Instance"
		and (tstate.visBindables.isBindableEvent(obj) or tstate.visBindables.isBindableFunction(obj))
end
if tstate.bindableScan == nil then
	tstate.bindableScan = true
end
tstate.visBindables.scan = tstate.bindableScan

-- [PATCH 10] QueryDescendants kompatibilitas + fallback GetDescendants
local function getRemoteInstances()
	local out = {}
	local seen = {}
	local list
	if type(game.QueryDescendants) == "function" then
		local ok, result = pcall(function() return game:QueryDescendants("Instance") end)
		if ok then list = result end
	end
	if not list then
		local ok, result = pcall(function() return game:GetDescendants() end)
		if ok then list = result end
	end
	for _, v in list or {} do
		local match = isRemoteInstance(v)
			or (tstate.bindableScan and tstate.visBindables and tstate.visBindables.isBindableInstance(v))
		if match and not seen[v] then
			seen[v] = true
			out[#out + 1] = v
		end
	end
	for _, v in next, getNilInstancesSafe() do
		if isRemoteInstance(v) and v.Parent == nil and not seen[v] then
			seen[v] = true
			out[#out + 1] = v
		end
	end
	return out
end
local lookingAt
local lookingAtArgs
local lookingAtButton
local lookingAtIsClientEvent
-- [PATCH KRITIK A4] konteks deep PER-CALL: call yang DIPILIH user, bukan
-- selalu call terbaru. Disimpan di tstate (limit local main-chunk penuh).
tstate.visLookingAtCallIdx = tstate.visLookingAtCallIdx
local callLocked = false
tstate.spamRemote = {
	modes = { "RenderStepped", "PreSimulation", "Heartbeat" },
	modeIndex = 2,
	enabled = false,
	delay = 0,
	elapsed = 0
}

tstate.spamRemote.refreshControls = function()
	tstate.SpamRemote.Text = "Spam Remote: " .. (tstate.spamRemote.enabled and "ON" or "OFF")
	tstate.SpamRemote.TextColor3 = tstate.spamRemote.enabled and Color3.fromRGB(76, 209, 55) or Color3.fromRGB(250, 251, 255)
	tstate.SpamMode.Text = "Spam Mode: " .. tstate.spamRemote.modes[tstate.spamRemote.modeIndex]
	tstate.SpamDelayBox.Text = ("%g"):format(tstate.spamRemote.delay)
end

tstate.spamRemote.disconnect = function()
	if tstate.spamRemote.connection then
		pcall(function()
			tstate.spamRemote.connection:Disconnect()
		end)
		tstate.spamRemote.connection = nil
	end
end

-- [PATCH 4a] unpack dengan bound eksplisit
tstate.spamRemote.runLookingAt = function()
	if not lookingAt or table.find(BlockList, lookingAt) then
		return false
	end
	local a = lookingAtArgs or { n = 0 }
	local n = a.n or #a
	local ok = pcall(function()
		if lookingAtIsClientEvent and isRemoteEvent(lookingAt) then
			if firesignal then
				firesignal(lookingAt.OnClientEvent, table.unpack(a, 1, n))
			end
		elseif isA(lookingAt, "RemoteFunction") then
			lookingAt:InvokeServer(table.unpack(a, 1, n))
		elseif isRemoteEvent(lookingAt) then
			lookingAt:FireServer(table.unpack(a, 1, n))
		end
	end)
	return ok
end

tstate.spamRemote.connect = function()
	tstate.spamRemote.disconnect()
	tstate.spamRemote.elapsed = 0
	local mode = tstate.spamRemote.modes[tstate.spamRemote.modeIndex]
	local signal = tstate.RunService[mode] or tstate.RunService.Heartbeat
	tstate.spamRemote.connection = signal:Connect(function(dt)
		if not tstate.spamRemote.enabled then
			return
		end
		if tstate.spamRemote.delay <= 0 then
			tstate.spamRemote.runLookingAt()
			return
		end
		tstate.spamRemote.elapsed = tstate.spamRemote.elapsed + (dt or 0)
		if tstate.spamRemote.elapsed >= tstate.spamRemote.delay then
			tstate.spamRemote.elapsed = 0
			tstate.spamRemote.runLookingAt()
		end
	end)
end

tstate.spamRemote.setEnabled = function(enabled)
	tstate.spamRemote.enabled = enabled == true
	if tstate.spamRemote.enabled then
		tstate.spamRemote.connect()
	else
		tstate.spamRemote.disconnect()
	end
	tstate.spamRemote.refreshControls()
end

local function attachClientLogger(re)
	if clientEventConns[re] then
		return
	end
	clientEventConns[re] = re.OnClientEvent:Connect(function(...)
		if logClientEvents and not table.find(BlockList, re) and not table.find(IgnoreList, re) then
			local args = table.pack(...)
			addToList(true, re, args, nil, "OnClientEvent")
		end
	end)
	table.insert(connections, clientEventConns[re])
end

local function wrapOnClientInvokeCallback(rf, callback)
	if type(callback) ~= "function" then
		return callback
	end
	if wrappedInvokeCallbacks[callback] then
		return callback
	end
	wrappedInvokeCallbacks[callback] = rf
	local invoking = false
	return function(...)
		if invoking then
			return callback(...)
		end
		invoking = true
		local args = table.pack(...)
		local ok, results = pcall(function()
			return table.pack(callback(table.unpack(args, 1, args.n or #args)))
		end)
		invoking = false
		if not ok then
			addToList(false, rf, args, { results }, "OnClientInvoke")
			error(results)
		end
		addToList(false, rf, args, results, "OnClientInvoke")
		return table.unpack(results, 1, results.n or #results)
	end
end

local function wrapClientInvoke(rf)
	if wrappedClientInvoke[rf] then
		return
	end
	wrappedClientInvoke[rf] = true
	local current
	if getcallbackmember then
		local ok, cb = pcall(getcallbackmember, rf, "OnClientInvoke")
		if ok and type(cb) == "function" then
			current = cb
		end
	end
	if not current then
		local ok, cb = pcall(function()
			return rf.OnClientInvoke
		end)
		if ok and type(cb) == "function" then
			current = cb
		end
	end
	if type(current) == "function" then
		_origClientInvoke[rf] = current
		local ok = pcall(function()
			rf.OnClientInvoke = wrapOnClientInvokeCallback(rf, current)
		end)
		if not ok then
			wrappedClientInvoke[rf] = nil
		end
	end
end
local function setClientEventLogging(on)
	logClientEvents = on;
	if on then
		for _, v in getRemoteInstances() do
			if isRemoteEvent(v) then
				attachClientLogger(v);
			end;
		end;
		if not descAddedConn then
			descAddedConn = game.DescendantAdded:Connect(function(o)
				if logClientEvents and isRemoteEvent(o) then
					attachClientLogger(o);
				end;
			end);
			table.insert(connections, descAddedConn);
		end;
	else
		for remote, c in clientEventConns do
			pcall(function()
				c:Disconnect();
			end);
			clientEventConns[remote] = nil
		end;
	end;
end;

local function initClientInvokeLogging()
	for _, v in getRemoteInstances() do
		if isA(v, "RemoteFunction") then
			wrapClientInvoke(v)
		end
	end
	if not descAddedInvokeConn then
		descAddedInvokeConn = game.DescendantAdded:Connect(function(o)
			if isA(o, "RemoteFunction") then
				wrapClientInvoke(o)
			end
		end)
		table.insert(connections, descAddedInvokeConn)
	end
end
local function disableIncomingHooks()
	setClientEventLogging(false)
	if descAddedInvokeConn then
		pcall(function()
			descAddedInvokeConn:Disconnect()
		end)
		descAddedInvokeConn = nil
	end
	if tstate.oldNewIndex then
		local restored = hookMetaMethod and pcall(function()
			hookMetaMethod(game, "__newindex", tstate.oldNewIndex)
		end)
		if restored then
			tstate.newIndexHooked = false
			tstate.oldNewIndex = nil
		end
	end
	for remote, callback in _origClientInvoke do
		pcall(function()
			remote.OnClientInvoke = callback
		end)
		_origClientInvoke[remote] = nil
	end
	wrappedClientInvoke = {}
	wrappedInvokeCallbacks = {}
	tstate.wrappedClientInvoke = wrappedClientInvoke
end

local function enableIncomingHooks()
	setClientEventLogging(true)
	initClientInvokeLogging()
	if not tstate.newIndexHooked and hookMetaMethod then
		local oldNewIndex
		local ok, previous = pcall(hookMetaMethod, game, "__newindex", function(self, k, v)
			if tstate.enabled and logClientEvents and not safeCheckCaller() and typeof(self) == "Instance" and self:IsA("RemoteFunction") and k == "OnClientInvoke" and type(v) == "function" then
				wrapClientInvoke(self)
				return oldNewIndex(self, k, wrapOnClientInvokeCallback(self, v))
			end
			return oldNewIndex(self, k, v)
		end)
		if ok and previous then
			oldNewIndex = previous
			tstate.newIndexHooked = true
			tstate.oldNewIndex = tstate.oldNewIndex or previous
		end
	end
end
CopyCode.MouseButton1Click:Connect(function()
	if not lookingAt then
		return;
	end;
	setclipboard(Code.Text);
	ButtonEffect(CopyCode);
end);
-- [PATCH 4b] RunCode dengan bound unpack
RunCode.MouseButton1Click:Connect(function()
	if not lookingAt then
		return
	end
	if table.find(BlockList, lookingAt) then
		ButtonEffect(RunCode, "Blocked")
		return
	end
	local a = lookingAtArgs or { n = 0 }
	local n = a.n or #a
	if lookingAtIsClientEvent and isRemoteEvent(lookingAt) then
		if firesignal then
			firesignal(lookingAt.OnClientEvent, table.unpack(a, 1, n))
		end
	else
		if isA(lookingAt, "RemoteFunction") then
			lookingAt:InvokeServer(table.unpack(a, 1, n))
		elseif isRemoteEvent(lookingAt) then
			lookingAt:FireServer(table.unpack(a, 1, n))
		end
	end
end)
tstate.SpamRemote.MouseButton1Click:Connect(function()
	if not lookingAt then
		return
	end
	tstate.spamRemote.setEnabled(not tstate.spamRemote.enabled)
end)
tstate.SpamDelayBox.FocusLost:Connect(function()
	local value = tonumber(tstate.SpamDelayBox.Text) or 0
	if value < 0 then
		value = 0
	end
	tstate.spamRemote.delay = value
	tstate.spamRemote.elapsed = 0
	tstate.spamRemote.refreshControls()
end)
tstate.SpamMode.MouseButton1Click:Connect(function()
	tstate.spamRemote.modeIndex = tstate.spamRemote.modeIndex + 1
	if tstate.spamRemote.modeIndex > #tstate.spamRemote.modes then
		tstate.spamRemote.modeIndex = 1
	end
	if tstate.spamRemote.enabled then
		tstate.spamRemote.connect()
	end
	tstate.spamRemote.refreshControls()
end)
tstate.spamRemote.refreshControls()

-- [PATCH 7] CopyScriptPath — guard nil scriptRef
CopyScriptPath.MouseButton1Click:Connect(function()
	local remoteIdx = nil;
	if lookingAt then
		if table.find(unstacked, lookingAt) then
			for i, v in remotes do
				if v == lookingAt and remoteArgs[i] == lookingAtArgs then
					remoteIdx = i;
					break;
				end;
			end;
		else
			remoteIdx = table.find(remotes, lookingAt);
		end;
	end;
	if remoteIdx and lookingAt then
		local scriptRef = remoteScripts[remoteIdx]
		if scriptRef then
			local ok = pcall(function()
				setclipboard(GetFullPathOfAnInstance(scriptRef))
			end)
			if ok then
				ButtonEffect(CopyScriptPath)
			else
				ButtonEffect(CopyScriptPath, "Path error")
			end
		else
			ButtonEffect(CopyScriptPath, "Script unavailable")
		end
	end;
end);

local decompiling;
-- [PATCH 5 lanjutan] CopyDecompiled sudah aman via isSynapse yang benar
CopyDecompiled.MouseButton1Click:Connect(function()
	local remoteIdx = nil;
	if lookingAt then
		if table.find(unstacked, lookingAt) then
			for i, v in remotes do
				if v == lookingAt and remoteArgs[i] == lookingAtArgs then
					remoteIdx = i;
					break;
				end;
			end;
		else
			remoteIdx = table.find(remotes, lookingAt);
		end;
	end;
	if not isSynapse() or type(decompile) ~= "function" then
		CopyDecompiled.Text = "This exploit doesn't support decompilation!";
		CopyDecompiled.TextColor3 = Color3.fromRGB(232, 65, 24);
		task.wait(1.6);
		CopyDecompiled.Text = "Copy decompiled script";
		CopyDecompiled.TextColor3 = Color3.fromRGB(250, 251, 255);
		return;
	end;
	if not decompiling and remoteIdx and lookingAt then
		decompiling = true;
		task.spawn(function()
			while decompiling do
				CopyDecompiled.Text = "Decompiling.";
				task.wait(0.8);
				if not decompiling then
					break;
				end;
				CopyDecompiled.Text = "Decompiling..";
				task.wait(0.8);
				if not decompiling then
					break;
				end;
				CopyDecompiled.Text = "Decompiling...";
				task.wait(0.8);
			end;
		end);
		local success = {
			pcall(function()
				setclipboard(decompile(remoteScripts[remoteIdx]));
			end)
		};
		decompiling = false;
		if success[1] then
			CopyDecompiled.Text = "Copied decompilation!";
			CopyDecompiled.TextColor3 = Color3.fromRGB(76, 209, 55);
		else
			warn(success[2], success[3]);
			CopyDecompiled.Text = "Decompilation error! Check F9 to see the error.";
			CopyDecompiled.TextColor3 = Color3.fromRGB(232, 65, 24);
		end;
		task.wait(1.6);
		CopyDecompiled.Text = "Copy decompiled script";
		CopyDecompiled.TextColor3 = Color3.fromRGB(250, 251, 255);
	end;
end);
BlockRemote.MouseButton1Click:Connect(function()
	local idx = table.find(BlockList, lookingAt)
	if lookingAt and not idx then
		table.insert(BlockList, lookingAt)
		if not refreshBlockNamecall() then
			table.remove(BlockList, #BlockList)
			BlockRemote.Text = "Block unavailable (__namecall unsupported)"
			BlockRemote.TextColor3 = Color3.fromRGB(232, 65, 24)
			return
		end
		BlockRemote.Text = "Unblock remote"
		BlockRemote.TextColor3 = Color3.fromRGB(251, 197, 49)
		local rIndex = table.find(remotes, lookingAt)
		if rIndex then
			local num = remoteButtons[rIndex]
			if num and num.Parent then
				local rn = num.Parent:FindFirstChild("RemoteName")
				if rn then
					rn.TextColor3 = Color3.fromRGB(225, 177, 44)
				end
			end
		end
	elseif lookingAt and idx then
		table.remove(BlockList, idx)
		refreshBlockNamecall()
		BlockRemote.Text = "Block remote from firing"
		BlockRemote.TextColor3 = Color3.fromRGB(250, 251, 255)
		local rIndex = table.find(remotes, lookingAt)
		if rIndex then
			local num = remoteButtons[rIndex]
			if num and num.Parent then
				local rn = num.Parent:FindFirstChild("RemoteName")
				if rn then
					rn.TextColor3 = Color3.fromRGB(245, 246, 250)
				end
			end
		end
	end
end)
IgnoreRemote.MouseButton1Click:Connect(function()
	local idx = table.find(IgnoreList, lookingAt);
	if lookingAt and (not idx) then
		table.insert(IgnoreList, lookingAt);
		IgnoreRemote.Text = "Stop ignoring remote";
		IgnoreRemote.TextColor3 = Color3.fromRGB(127, 143, 166);
		local rIndex = table.find(remotes, lookingAt);
		if rIndex then
			local num = remoteButtons[rIndex];
			if num and num.Parent then
				local rn = num.Parent:FindFirstChild("RemoteName");
				if rn then
					rn.TextColor3 = Color3.fromRGB(127, 143, 166);
				end;
			end;
		end;
	elseif lookingAt and idx then
		table.remove(IgnoreList, idx);
		IgnoreRemote.Text = "Ignore remote";
		IgnoreRemote.TextColor3 = Color3.fromRGB(250, 251, 255);
		local rIndex = table.find(remotes, lookingAt);
		if rIndex then
			local num = remoteButtons[rIndex];
			if num and num.Parent then
				local rn = num.Parent:FindFirstChild("RemoteName");
				if rn then
					rn.TextColor3 = Color3.fromRGB(245, 246, 250);
				end;
			end;
		end;
	end;
end);
WhileLoop.MouseButton1Click:Connect(function()
	if not lookingAt then
		return;
	end;
	setclipboard("while task.wait() do\n   " .. Code.Text .. "\nend");
	ButtonEffect(WhileLoop);
end);
-- [PATCH 8 + 9] Clear — pakai perbandingan referensi + reset namecallLogging
Clear.MouseButton1Click:Connect(function()
	for _, v in RemoteScrollFrame:GetChildren() do
		if v:IsA("TextButton") and v ~= RemoteButton then
			v:Destroy();
		end;
	end;
	for _, v in connections do
		pcall(function()
			v:Disconnect();
		end);
	end;
	buttonOffset = -25;
	scrollSizeOffset = 287; -- [PATCH TS-6] was 0 → canvas menyusut ke ~35px setelah clear saat >8 remote
	remotes = {};
	remoteArgs = {};
	remoteButtons = {};
	remoteScripts = {};
	remoteLogs = {};
	IgnoreList = {};
	BlockList = {};
	argBlockRules = {};
	argIgnoreRules = {};
	tstate.deepCapture = tstate.deepCapture;
	tstate.namecallLoggingRequired = tstate.directColonSupported ~= true;
	refreshBlockNamecall();
	unstacked = {};
	connections = {};
	syncArchelonStateCollections();
	RemoteScrollFrame.CanvasSize = UDim2.new(0, 0, 0, 287);
	ButtonEffect(Clear, "Cleared!");
end);
DoNotStack.MouseButton1Click:Connect(function()
	if lookingAt then
		local isUnstacked = table.find(unstacked, lookingAt);
		if isUnstacked then
			table.remove(unstacked, isUnstacked);
			DoNotStack.Text = "Unstack new args";
			DoNotStack.TextColor3 = Color3.fromRGB(245, 246, 250);
		else
			table.insert(unstacked, lookingAt);
			DoNotStack.Text = "Stack remote";
			DoNotStack.TextColor3 = Color3.fromRGB(251, 197, 49);
		end;
	end;
end);
-- [INTEGRATION] Conditions panel logic + Hex toggle handlers
local condStatusMode = "Ignore"
local condValueTypeMode = "Value"

local function refreshConditionsList()
	for _, c in CondListScroll:GetChildren() do
		if c:IsA("TextButton") then
			c:Destroy()
		end
	end
	local remote = lookingAt
	if not remote then
		CondListScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
		return
	end
	local offset = 6
	local function addRow(status, idx, kind, label)
		local row = Instance.new("TextButton")
		row.Name = "CondRow"
		row.Parent = CondListScroll
		row.BackgroundColor3 = colorSettings.MainButtons.BackgroundColor
		row.BorderColor3 = colorSettings.MainButtons.BorderColor
		row.Position = UDim2.new(0, 8, 0, offset)
		row.Size = UDim2.new(0, 509, 0, 22)
		row.ZIndex = 27
		row.Font = Enum.Font.SourceSans
		row.Text = string.format("[%s] arg #%d  %s=%s", status, idx, kind, label)
		row.TextColor3 = (status == "Block") and Color3.fromRGB(232, 65, 24) or Color3.fromRGB(127, 143, 166)
		row.TextSize = 13
		row.TextXAlignment = Enum.TextXAlignment.Left
		row.MouseButton1Click:Connect(function()
			local ruleTable = (status == "Block") and argBlockRules or argIgnoreRules
			local rules = ruleTable[remote]
			if rules and rules[idx] then
				if kind == "type" then
					rules[idx].types[label] = nil
				else
					rules[idx].values[label] = nil
				end
				if not next(rules[idx].types) and not next(rules[idx].values) then
					rules[idx] = nil
				end
				if not next(rules) then
					ruleTable[remote] = nil
				end
			end
			refreshConditionsList()
		end)
		offset = offset + 26
	end
	local bRules = argBlockRules[remote]
	if bRules then
		for idx, rule in bRules do
			for t in rule.types do addRow("Block", idx, "type", t) end
			for v in rule.values do addRow("Block", idx, "value", v) end
		end
	end
	local iRules = argIgnoreRules[remote]
	if iRules then
		for idx, rule in iRules do
			for t in rule.types do addRow("Ignore", idx, "type", t) end
			for v in rule.values do addRow("Ignore", idx, "value", v) end
		end
	end
	CondListScroll.CanvasSize = UDim2.new(0, 0, 0, offset)
end

ConditionsBtn.MouseButton1Click:Connect(function()
	if not lookingAt then
		ButtonEffect(ConditionsBtn, "No remote")
		return
	end
	CondHeader.Text = "Conditions: " .. tostring(lookingAt.Name)
	InfoFrame.Visible = false
	ConditionsFrame.Visible = true
	refreshConditionsList()
end)
CondClose.MouseButton1Click:Connect(function()
	ConditionsFrame.Visible = false
	InfoFrame.Visible = true
end)
CondStatusBtn.MouseButton1Click:Connect(function()
	condStatusMode = (condStatusMode == "Ignore") and "Block" or "Ignore"
	CondStatusBtn.Text = "Status: " .. condStatusMode
	CondStatusBtn.TextColor3 = (condStatusMode == "Block") and Color3.fromRGB(232, 65, 24) or Color3.fromRGB(127, 143, 166)
end)
CondValueTypeBtn.MouseButton1Click:Connect(function()
	condValueTypeMode = (condValueTypeMode == "Value") and "Type" or "Value"
	CondValueTypeBtn.Text = "Match: " .. condValueTypeMode
	CondValueBox.Visible = (condValueTypeMode == "Value")
	CondTypeBox.Visible = (condValueTypeMode == "Type")
end)
CondAddBtn.MouseButton1Click:Connect(function()
	local remote = lookingAt
	if not remote then
		ButtonEffect(CondAddBtn, "No remote")
		return
	end
	local idx = tonumber(CondIndexBox.Text)
	if not idx or idx < 1 then
		ButtonEffect(CondAddBtn, "Bad index")
		return
	end
	local ruleTable = (condStatusMode == "Block") and argBlockRules or argIgnoreRules
	local rules = ruleTable[remote]
	if not rules then
		rules = {}
		ruleTable[remote] = rules
	end
	local rule = rules[idx]
	if not rule then
		rule = { types = {}, values = {} }
		rules[idx] = rule
	end
	if condValueTypeMode == "Type" then
		local t = CondTypeBox.Text
		if not t or t == "" then
			ButtonEffect(CondAddBtn, "Bad type")
			return
		end
		rule.types[t] = true
	else
		local raw = CondValueBox.Text
		if not raw or raw == "" then
			ButtonEffect(CondAddBtn, "Bad value")
			return
		end
		local loader = loadstring or load
		-- compile THEN call: loadstring/load returns a function, not the value
		local compiled = loader and loader("return " .. raw)
		local val
		if type(compiled) == "function" then
			local ok, r = pcall(compiled)
			if ok then
				val = r
			end
		end
		local ser
		if val ~= nil then
			ser = select(2, pcall(serializeValue, val, 0))
		end
		if not ser or ser == "" then
			-- fallback: anggap input mentah sebagai literal string
			ser = select(2, pcall(serializeValue, raw, 0))
		end
		if not ser or ser == "" then
			ButtonEffect(CondAddBtn, "Bad value")
			return
		end
		rule.values[ser] = true
	end
	ButtonEffect(CondAddBtn, "Added")
	refreshConditionsList()
end)
HexStringsBtn.MouseButton1Click:Connect(function()
	hexStringView = not hexStringView
	HexStringsBtn.Text = "Hex strings: " .. (hexStringView and "ON" or "OFF")
	HexStringsBtn.TextColor3 = hexStringView and Color3.fromRGB(76, 209, 55) or Color3.fromRGB(250, 251, 255)
	if lookingAt then
		updateCodeDisplay(lookingAt, lookingAtArgs, lookingAtIsClientEvent, nil)
	end
end)

-- [DEPTH LOGIC] render deep context ke panel baru; RichText selalu ON
-- (aman: teks di-escape dulu). Pill: STACK/UPVALUES/CONSTANTS/INFO.
-- FIX: dibungkus function scope (limit 200 locals di main chunk Luau).
local function initDeepLogic()
local DeepTraceFrame = Deep.DeepTraceFrame
local DeepSubtitle = Deep.DeepSubtitle
local DeepListScroll = Deep.DeepListScroll
local DeepStatus = Deep.DeepStatus
local DeepBtn = Deep.DeepBtn
local DeepClose = Deep.DeepClose
local DeepPillStack = Deep.DeepPillStack
local DeepPillUps = Deep.DeepPillUps
local DeepPillCons = Deep.DeepPillCons
local DeepPillInfo = Deep.DeepPillInfo
local DeepPillClosure = Deep.DeepPillClosure
local deepPillMode = "STACK"
local function deepEscape(s)
	s = tostring(s or "")
	s = s:gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;")
	return s
end
local function deepRow(parent, offset, plain, colored)
	local row = Instance.new("TextLabel")
	row.Name = "DeepRow"
	row.Parent = parent
	row.BackgroundTransparency = 1
	row.Position = UDim2.new(0, 8, 0, offset)
	row.Size = UDim2.new(0, 509, 0, 17)
	row.ZIndex = 37
	row.Font = Enum.Font.Code
	row.RichText = true
	row.Text = colored or deepEscape(plain)
	row.TextColor3 = Color3.fromRGB(139, 148, 158)
	row.TextSize = 13
	row.TextXAlignment = Enum.TextXAlignment.Left
	row.TextYAlignment = Enum.TextYAlignment.Top
	row.TextWrapped = true
	return row
end
local function deepSetPill(mode)
	deepPillMode = mode
	DeepPillStack.TextColor3 = (mode == "STACK") and Color3.fromRGB(0, 209, 178) or Color3.fromRGB(139, 148, 158)
	DeepPillUps.TextColor3 = (mode == "UPVALUES") and Color3.fromRGB(0, 209, 178) or Color3.fromRGB(139, 148, 158)
	DeepPillClosure.TextColor3 = (mode == "CLOSURE") and Color3.fromRGB(0, 209, 178) or Color3.fromRGB(139, 148, 158)
	DeepPillCons.TextColor3 = (mode == "CONSTANTS") and Color3.fromRGB(0, 209, 178) or Color3.fromRGB(139, 148, 158)
	DeepPillInfo.TextColor3 = (mode == "INFO") and Color3.fromRGB(0, 209, 178) or Color3.fromRGB(139, 148, 158)
end
local function refreshDeepPanel()
	for _, c in DeepListScroll:GetChildren() do
		c:Destroy()
	end
	local remote = lookingAt
	local ctx = nil
	if remote then
		local idx = table.find(remotes, remote)
		local list = idx and remoteLogs[idx] or nil
		-- [PATCH KRITIK A4] PER-CALL: pakai call yang dipilih; fallback
		-- terakhir hanya bila belum pernah memilih call.
		local wanted = list and (tstate.visLookingAtCallIdx and list[tstate.visLookingAtCallIdx] or list[#list]) or nil
		ctx = wanted and wanted.deep or nil
	end
	if not ctx then
		deepRow(DeepListScroll, 8, "// no deep context on latest call — enable & fire remote")
		DeepListScroll.CanvasSize = UDim2.new(0, 0, 0, 40)
		DeepStatus.Text = "ctx: none"
		return
	end
	-- [PATCH KRITIK D2i] fungsi caller utk view CLOSURE (bisa nil)
	local callerOfCtx = type(ctx.caller) == "function" and ctx.caller or nil
	local n = 8
	if deepPillMode == "INFO" then
		deepRow(DeepListScroll, n, nil, string.format('<font color="#00D1B2">%s</font> @ %s:%d', deepEscape(ctx.name), deepEscape(ctx.source), ctx.line or -1))
		n = n + 22
		deepRow(DeepListScroll, n, "upvalues: " .. tostring(ctx.upvalues and #ctx.upvalues or 0) .. "   constants: " .. tostring(ctx.constants and #ctx.constants or 0))
		n = n + 22
		deepRow(DeepListScroll, n, ctx.stack and ("stack captured (" .. #ctx.stack .. " chars)") or "stack unavailable")
		n = n + 22
	elseif deepPillMode == "STACK" then
		local text = ctx.stack or "// traceback unavailable on this executor"
		for line in text:gmatch("[^\n]+") do
			deepRow(DeepListScroll, n, nil, '<font color="#00D1B2">' .. deepEscape(line) .. '</font>')
			n = n + 19
			if n > 600 then
				deepRow(DeepListScroll, n, "// ... truncated")
				n = n + 19
				break
			end
		end
	elseif deepPillMode == "UPVALUES" then
		if ctx.upvalues and #ctx.upvalues > 0 then
			for i, u in ipairs(ctx.upvalues) do
				local vser = select(2, pcall(serializeValue, u.value, 0))
				if not vser or vser == "" then
					vser = tostring(u.value)
				end
				if #vser > 90 then
					vser = vser:sub(1, 87) .. "..."
				end
				deepRow(DeepListScroll, n, nil, string.format('<font color="#00D1B2">[%d]</font> <font color="#8B94A0">%s</font> = %s', i, deepEscape(u.name), deepEscape(vser)))
				n = n + 19
			end
		else
			deepRow(DeepListScroll, n, "// no upvalues captured")
			n = n + 22
		end
	elseif deepPillMode == "CONSTANTS" then
		if ctx.constants and #ctx.constants > 0 then
			for i, c in ipairs(ctx.constants) do
				local s = (type(c) == "string") and ('"' .. tostring(c) .. '"') or tostring(c)
				if #s > 90 then
					s = s:sub(1, 87) .. "..."
				end
				deepRow(DeepListScroll, n, nil, string.format('<font color="#00D1B2">[%d]</font> %s', i, deepEscape(s)))
				n = n + 19
			end
		else
			deepRow(DeepListScroll, n, "// no constants captured (getconstants not available?)")
			n = n + 22
		end
	elseif deepPillMode == "CLOSURE" then
		-- [PATCH KRITIK D2] ClosureSpy view: ringkas info closure caller:
		-- jumlah upvalue/constant, proto count (getprotos bila tersedia),
		-- dan daftar nama upvalue. Jujur bila executor tak menyediakan.
		local closureRows = {}
		if ctx.upvalues then
			local names = {}
			for i, u in ipairs(ctx.upvalues) do
				names[#names + 1] = tostring(u.name or "?")
				if #names >= 12 then
					names[#names + 1] = "..."
					break
				end
			end
			closureRows[#closureRows + 1] = "upvalue names: " .. table.concat(names, ", ")
		else
			closureRows[#closureRows + 1] = "// upvalues unavailable"
		end
		if ctx.constants then
			closureRows[#closureRows + 1] = "constants captured: " .. #ctx.constants
		else
			closureRows[#closureRows + 1] = "// constants unavailable (getconstants not available?)"
		end
		if type(getprotos) == "function" then
			local okPr, protos = pcall(getprotos, callerOfCtx)
			if okPr and type(protos) == "table" then
				closureRows[#closureRows + 1] = "protos: " .. #protos
			else
				closureRows[#closureRows + 1] = "// getprotos present but failed on this function"
			end
		else
			closureRows[#closureRows + 1] = "// getprotos unavailable on this executor"
			end
		closureRows[#closureRows + 1] = "source: " .. tostring(ctx.source or "?") .. ":" .. tostring(ctx.line or -1)
		for _, line in closureRows do
			deepRow(DeepListScroll, n, nil, '<font color="#00D1B2">' .. deepEscape(line) .. '</font>')
			n = n + 19
		end
	end
	DeepListScroll.CanvasSize = UDim2.new(0, 0, 0, n + 12)
	DeepStatus.Text = string.format("call #%s | ctx: %s  |  %d upv  %d cons", tostring(tstate.visLookingAtCallIdx or "last"), tostring(ctx.status or (ctx.ok and "OK" or "FAIL")), ctx.upvalues and #ctx.upvalues or 0, ctx.constants and #ctx.constants or 0)
end
DeepBtn.MouseButton1Click:Connect(function()
	if not lookingAt then
		ButtonEffect(DeepBtn, "No remote")
		return
	end
	DeepSubtitle.Text = "caller context of " .. tostring(lookingAt.Name)
	InfoFrame.Visible = false
	DeepTraceFrame.Visible = true
	deepSetPill(deepPillMode)
	refreshDeepPanel()
end)
DeepClose.MouseButton1Click:Connect(function()
	DeepTraceFrame.Visible = false
	InfoFrame.Visible = true
end)
DeepPillStack.MouseButton1Click:Connect(function()
	deepSetPill("STACK")
	refreshDeepPanel()
end)
DeepPillUps.MouseButton1Click:Connect(function()
	deepSetPill("UPVALUES")
	refreshDeepPanel()
end)
DeepPillCons.MouseButton1Click:Connect(function()
	deepSetPill("CONSTANTS")
	refreshDeepPanel()
end)
DeepPillInfo.MouseButton1Click:Connect(function()
	deepSetPill("INFO")
	refreshDeepPanel()
end)
DeepPillClosure.MouseButton1Click:Connect(function()
	deepSetPill("CLOSURE")
	refreshDeepPanel()
end)
end
initDeepLogic()

local function showCallsForRemote(remote, idx, button)
	local function callTypeLabel(entry)
		local t = entry and entry.callType
		if not t or t == "" then
			if entry and entry.isClientEvent then
				t = "OnClientEvent"
			elseif isA(remote, "RemoteFunction") then
				t = "InvokeServer"
			else
				t = "FireServer"
			end
		end
		return t
	end
	CallsScroll.Visible = true
	for _, c in CallsScroll:GetChildren() do
		if c:IsA("TextButton") and c ~= CallButton then
			c:Destroy()
		end
	end
	local list = remoteLogs[idx] or {}
	local offset = 10
	for i, data in list do
		local btn = CallButton:Clone()
		btn.Name = "CallItem"
		btn.Parent = CallsScroll
		btn.Visible = true
		btn.Position = UDim2.new(0, 10, 0, offset)
		btn.Text = ("Call #%d [%s]"):format(i, callTypeLabel(data))
		-- [PATCH VIS-D2] tombol Replay (via bridge MCP) di tiap baris call
		local rp = Instance.new("TextButton")
		rp.Name = "ReplayBtn"
		rp.Position = UDim2.new(0, 470, 0, 0)
		rp.Size = UDim2.new(0, 30, 0, 22)
		rp.BackgroundColor3 = colorSettings.MainButtons.BackgroundColor
		rp.BorderColor3 = colorSettings.MainButtons.BorderColor
		rp.ZIndex = 32
		rp.Font = Enum.Font.SourceSans
		rp.Text = "↻"
		rp.TextColor3 = Color3.fromRGB(0, 209, 178)
		rp.TextSize = 14
		rp.Parent = btn
		rp.MouseButton1Click:Connect(function()
			local bridge = tstate.mcp
			if type(bridge) == "table" and type(bridge.replay) == "function" then
				local res = bridge.replay(idx, i, 1)
				ButtonEffect(btn, res and res.ok and "Replayed!" or "Replay fail")
			else
				ButtonEffect(btn, "No MCP")
			end
		end)
		btn.MouseButton1Click:Connect(function()
			InfoHeaderText.Text = "Info: " .. remote.Name .. " #" .. i
			lookingAt = remote
			lookingAtArgs = data.args
			lookingAtIsClientEvent = data.isClientEvent
			lookingAtButton = button.Number
			-- [PATCH KRITIK A4] call yang dipilih = konteks deep yang ditampilkan
			tstate.visLookingAtCallIdx = i
			callLocked = true
			updateCodeDisplay(remote, data.args, data.isClientEvent, data.callType)
			CallsScroll.Visible = false
		end)
		offset = offset + 30
	end
	CallsScroll.CanvasSize = UDim2.new(0, 0, 0, offset)
end
-- [PATCH 5b] ChildAdded — baca index dari attribute
RemoteScrollFrame.ChildAdded:Connect(function(child)
	if not child:IsA("TextButton") then
		return
	end
	local idx = child:GetAttribute("ArchelonSpyRemoteIndex")
	if not idx then return end
	local remote = remotes[idx]
	if not remote then return end
	local event = true
	if isA(remote, "RemoteFunction") then
		event = false
	end
	local connection = child.MouseButton1Click:Connect(function()
		InfoHeaderText.Text = "Info: " .. remote.Name
		mainFrame.Size = UDim2.new(0, 760, 0, 415)
		OpenInfoFrame.Text = "<"
		InfoFrame.Visible = true
		local list = remoteLogs[idx]
		local last = list and list[#list] or nil
		lookingAt = remote
		lookingAtArgs = last and last.args or remoteArgs[idx]
		lookingAtIsClientEvent = last and last.isClientEvent or false
		lookingAtButton = child.Number
		-- [PATCH KRITIK A4] pilih call terakhir utk remote ini (default);
		-- user bisa ganti lewat daftar CallsScroll -> per-call ctx
		tstate.visLookingAtCallIdx = last and #list or nil
		callLocked = false
		updateCodeDisplay(remote, lookingAtArgs, lookingAtIsClientEvent, last and last.callType or nil)
		local blocked = table.find(BlockList, remote)
		if blocked then
			BlockRemote.Text = "Unblock remote"
			BlockRemote.TextColor3 = Color3.fromRGB(251, 197, 49)
		else
			BlockRemote.Text = "Block remote from firing"
			BlockRemote.TextColor3 = Color3.fromRGB(250, 251, 255)
		end
		local iRemote = table.find(IgnoreList, lookingAt)
		if iRemote then
			IgnoreRemote.Text = "Stop ignoring remote"
			IgnoreRemote.TextColor3 = Color3.fromRGB(127, 143, 166)
		else
			IgnoreRemote.Text = "Ignore remote"
			IgnoreRemote.TextColor3 = Color3.fromRGB(250, 251, 255)
		end
		InfoFrameOpen = true
	end)
	table.insert(connections, connection)
	local expand = child:FindFirstChild("Expand")
	if expand then
		expand.MouseButton1Click:Connect(function()
			showCallsForRemote(remote, idx, child)
		end)
	end
end)
local function FindRemote(remote, args)
	local get_identity = syn and syn.get_thread_identity or getidentity or getthreadidentity or function()
		return 2;
	end;
	local set_identity = syn and syn.set_thread_identity or setidentity or setthreadidentity or function()
	end;
	local currentIdentity = get_identity();
	set_identity(7);
	local foundIndex = nil;
	if table.find(unstacked, remote) then
		for index, value in remotes do
			if value == remote and remoteArgs[index] == args then
				foundIndex = index;
				break;
			end;
		end;
	else
		foundIndex = table.find(remotes, remote);
	end;
	set_identity(currentIdentity);
	return foundIndex;
end;
-- [PATCH 3 lanjutan + PATCH 5a] addToList: getcallingscript aman + attribute index
function addToList(event, remote, argsPack, results, callType)
	local get_identity = syn and syn.get_thread_identity or getidentity or getthreadidentity or function()
		return 2
	end
	local set_identity = syn and syn.set_thread_identity or setidentity or setthreadidentity or function()
	end
	local currentId = get_identity()
	set_identity(7)
	if not remote then
		set_identity(currentId)
		return
	end
	local args = {}
	if type(argsPack) == "table" then
		local n = argsPack.n or #argsPack
		args.n = n
		for i = 1, n do
			args[i] = argsPack[i]
		end
		-- [FIX U1-DEEPPIPE #1] deep ctx HARUS disalin eksplisit dari sumber:
		-- loop di atas hanya menyalin indeks 1..n, sehingga `args.deep`
		-- (set oleh hook) sebelumnya hilang sebelum masuk log.
		if type(argsPack.deep) == "table" then
			args.deep = argsPack.deep
		end
	end
	local isClientEvent = event and results == nil
	local name = remote.Name
	local i = FindRemote(remote, args)
	if not i then
		table.insert(remotes, remote)
		local newIdx = #remotes
		local rButton = clone(RemoteButton)
		remoteButtons[newIdx] = rButton.Number
		remoteArgs[newIdx] = args
		local scriptRef = nil
		-- [FIX U2-CAPS #6] getcallingscript diperiksa lewat kapabilitasnya
		-- sendiri — ketersediaan decompile TIDAK menjadi syarat.
		if tstate.capabilities and tstate.capabilities.callingScript then
			local okScript, s = pcall(getcallingscript)
			if okScript then scriptRef = s end
		end
		remoteScripts[newIdx] = scriptRef or rawget(getfenv(0), "script")
		remoteLogs[newIdx] = { { args = args, results = results, isClientEvent = isClientEvent, callType = callType, deep = args.deep } }
		rButton:SetAttribute("ArchelonSpyRemoteIndex", newIdx)
		rButton.Parent = RemoteScrollFrame
		rButton.Visible = true
		local numberTextsize = MeasureText(rButton.Number.Text, rButton.Number.TextSize, rButton.Number.Font)
		rButton.RemoteName.Position = UDim2.new(0, 49, 0, 0)
		rButton.RemoteName.Size = UDim2.new(0, 160, 0, 30)
		if name then
			rButton.RemoteName.Text = name
		end
		-- [PATCH VIS-C] badge "D" pada baris remote: deep context tersedia
		do
			local db = rButton:FindFirstChild("DeepBadge")
			if not db then
				db = Instance.new("TextLabel")
				db.Name = "DeepBadge"
				db.BackgroundTransparency = 1
				db.Position = UDim2.new(0, 214, 0, 6)
				db.Size = UDim2.new(0, 16, 0, 18)
				db.ZIndex = 4
				db.Font = Enum.Font.SourceSansBold
				db.Text = "D"
				db.TextColor3 = Color3.fromRGB(0, 209, 178)
				db.TextSize = 14
				db.Parent = rButton
			end
			-- [FIX U1-DEEPPIPE #12] badge D hanya bila call terakhir
			-- remote ini benar-benar punya deep ctx (ok), bukan sekadar
			-- deepCapture aktif.
			do
				local lg = remoteLogs[newIdx]
				local lastCtx = lg and lg[#lg] and lg[#lg].deep or nil
				db.Visible = (type(lastCtx) == "table" and lastCtx.ok == true)
			end
			-- [FIX U3-BADGE C3] simpan referensi badge per-index: else-branch
			-- tidak perlu bergantung pada Parent-chain Number→rButton.
			tstate.visDeepBadges = tstate.visDeepBadges or {}
			tstate.visDeepBadges[newIdx] = db
		end
		if not event then
			rButton.RemoteIcon.Image = functionImage
		end
		buttonOffset = buttonOffset + 35
		rButton.Position = UDim2.new(0, 10, 0, buttonOffset)
		if #remotes > 8 then
			scrollSizeOffset = scrollSizeOffset + 35
			RemoteScrollFrame.CanvasSize = UDim2.new(0, 0, 0, scrollSizeOffset)
		end
	else
		local list = remoteLogs[i]
		if not list then
			list = {}
			remoteLogs[i] = list
		end
		table.insert(list, { args = args, results = results, isClientEvent = isClientEvent, callType = callType, deep = args.deep })
		remoteButtons[i].Text = tostring(#list)
		-- [FIX U3-BADGE C] badge D di-refresh dari call TERBARU remote ini
		-- (remote yang sudah terdaftar): indikator tidak lagi tertinggal
		-- saat capture berhasil/gagal pada call berikutnya.
		do
			-- [FIX U3-BADGE C2/C3] refresh badge: preferensi referensi
			-- tersimpan tstate.visDeepBadges[i] (tidak bergantung Parent-chain
			-- Number→rButton); fallback Parent-chain bila belum ada.
			local db = (tstate.visDeepBadges and tstate.visDeepBadges[i]) or nil
			if not db then
				local btnRow = remoteButtons[i]
				local btnHost = (typeof(btnRow) == "Instance") and btnRow.Parent or nil
				db = btnHost and btnHost:FindFirstChild("DeepBadge") or nil
			end
			if db then
				local lastCtx = list[#list] and list[#list].deep or nil
				db.Visible = (type(lastCtx) == "table" and lastCtx.ok == true)
			end
		end
		local numberTextsize = MeasureText(remoteButtons[i].Text, remoteButtons[i].TextSize, remoteButtons[i].Font)
		if remoteButtons[i].Parent then
			remoteButtons[i].Parent.RemoteName.Position = UDim2.new(0, 49, 0, 0)
			remoteButtons[i].Parent.RemoteName.Size = UDim2.new(0, 160, 0, 30)
		end
		remoteArgs[i] = args
		if not callLocked and lookingAt and lookingAt == remote and lookingAtButton == remoteButtons[i] and InfoFrame.Visible then
			local last = list[#list]
			if last then
				lookingAtArgs = last.args
				lookingAtIsClientEvent = last.isClientEvent
				updateCodeDisplay(remote, lookingAtArgs, lookingAtIsClientEvent, last.callType)
			else
				updateCodeDisplay(remote, remoteArgs[i], false, nil)
			end
		end
	end
	set_identity(currentId)
end
local pathModeList = {
	"dot",
	"wait",
	"find"
};
ClientEventToggle.MouseButton1Click:Connect(function()
	if logClientEvents then
		disableIncomingHooks();
		ClientEventToggle.Text = "Log OnClientEvent: OFF";
		ClientEventToggle.TextColor3 = Color3.fromRGB(250, 251, 255);
	else
		enableIncomingHooks();
		ClientEventToggle.Text = "Log OnClientEvent: ON";
		ClientEventToggle.TextColor3 = Color3.fromRGB(76, 209, 55);
	end;
end);
PathModeBtn.MouseButton1Click:Connect(function()
	local idx = table.find(pathModeList, pathMode) or 1;
	idx = idx % (#pathModeList) + 1;
	pathMode = pathModeList[idx];
	if pathMode == "dot" then
		PathModeBtn.Text = "Path: .";
	elseif pathMode == "wait" then
		PathModeBtn.Text = "Path: WaitForChild";
	else
		PathModeBtn.Text = "Path: FindFirstChild";
	end;
	if lookingAt then
		updateCodeDisplay(lookingAt, lookingAtArgs, lookingAtIsClientEvent, nil);
	end;
end);
ImageButton.MouseButton1Click:Connect(function()
	BrowserHeader.Visible = not BrowserHeader.Visible;
	if not BrowserHeader.Visible then
		return;
	end;
	browseRemotes = {};
	for _, v in getRemoteInstances() do
		browseRemotes[#browseRemotes + 1] = v;
	end;
	refreshBrowserList(BrowserSearch.Text);
end);
CloseInfoFrame2.MouseButton1Click:Connect(function()
	BrowserHeader.Visible = false
end)
CloseInfoFrame.MouseButton1Click:Connect(function()
	if tstate and tstate.cleanup then
		tstate.cleanup();
	end;
end);
OpenInfoFrame.MouseButton1Click:Connect(function()
	if not InfoFrame.Visible then
		mainFrame.Size = UDim2.new(0, 760, 0, 415);
		OpenInfoFrame.Text = "<";
	elseif RemoteScrollFrame.Visible then
		mainFrame.Size = UDim2.new(0, 285, 0, 415);
		OpenInfoFrame.Text = ">";
	end;
	InfoFrame.Visible = not InfoFrame.Visible;
	InfoFrameOpen = not InfoFrameOpen;
end);
Minimize.MouseButton1Click:Connect(function()
	if RemoteScrollFrame.Visible then
		mainFrame.Size = UDim2.new(0, 285, 0, 415);
		OpenInfoFrame.Text = "<";
		InfoFrame.Visible = false;
	elseif InfoFrameOpen then
		mainFrame.Size = UDim2.new(0, 760, 0, 415);
		OpenInfoFrame.Text = "<";
		InfoFrame.Visible = true;
	else
		mainFrame.Size = UDim2.new(0, 285, 0, 415);
		OpenInfoFrame.Text = ">";
		InfoFrame.Visible = false;
	end;
	RemoteScrollFrame.Visible = not RemoteScrollFrame.Visible;
end);
table.insert(connections, mouse.KeyDown:Connect(function(key)
	if key:lower() == settings.Keybind:lower() then
		ArchelonSpyGUI.Enabled = not ArchelonSpyGUI.Enabled;
	end;
end));
if tstate.directColonSupported == nil then
	tstate.directColonSupported = probeDirectNamecall()
end
tstate.namecallLoggingRequired = tstate.directColonSupported ~= true
if not directHookState.fireServer and hookFunction then
	local oldFireServer
	local hookedFireServer = hookClone(function(self, ...)
		if tstate.enabled and typeof(self) == "Instance" and isRemoteEvent(self) and not safeCheckCaller() then
			if table.find(BlockList, self) then
				return
			end
			local args = table.pack(...)
			if remoteMatchesArgRule(self, args, argBlockRules) then
				return
			end
			-- [FIX U3-POLICY B] SATU kebijakan seragam utk semua jalur hook:
			-- ctx hasil USAHA capture selalu disimpan (status jujur ada di
			-- dalamnya, termasuk FAIL); beda dari 'tidak ada data Deep Trace'
			-- (args.deep == nil, karena deepCapture off). Konsisten dgn
			-- installNamecall.
			local deep
			if deepCapture then
				local okD, d = pcall(captureDeepContext)
				if okD and type(d) == "table" then
					deep = d
				end
			end
			local results = table.pack(oldFireServer(self, ...))
			if deep then
				args.deep = deep
			end
			if tstate.handler then
				task.spawn(function()
					pcall(tstate.handler, self, "fireserver", args, results)
				end)
			end
			return table.unpack(results, 1, results.n)
		end
		return oldFireServer(self, ...)
	end)
	local ok, previous = pcall(hookFunction, baseFireServer, hookedFireServer)
	if ok and previous then
		oldFireServer = previous
		tstate.oldFireServer = tstate.oldFireServer or previous
		directHookState.fireServer = true
	end
end
if not directHookState.unreliableFireServer and hookFunction and type(baseUnreliableFireServer) == "function" then
	local oldUnreliableFireServer
	local hookedUnreliableFireServer = hookClone(function(self, ...)
		if tstate.enabled and typeof(self) == "Instance" and isRemoteEvent(self) and not safeCheckCaller() then
			if table.find(BlockList, self) then
				return
			end
			local args = table.pack(...)
			if remoteMatchesArgRule(self, args, argBlockRules) then
				return
			end
			-- [FIX U3-POLICY B] kebijakan capture seragam (lihat hookedFireServer).
			local deep
			if deepCapture then
				local okD, d = pcall(captureDeepContext)
				if okD and type(d) == "table" then
					deep = d
				end
			end
			local results = table.pack(oldUnreliableFireServer(self, ...))
			if deep then
				args.deep = deep
			end
			if tstate.handler then
				task.spawn(function()
					pcall(tstate.handler, self, "fireserver", args, results)
				end)
			end
			return table.unpack(results, 1, results.n)
		end
		return oldUnreliableFireServer(self, ...)
	end)
	local ok, previous = pcall(hookFunction, baseUnreliableFireServer, hookedUnreliableFireServer)
	if ok and previous then
		oldUnreliableFireServer = previous
		tstate.oldUnreliableFireServer = tstate.oldUnreliableFireServer or previous
		directHookState.unreliableFireServer = true
	end
end
if not directHookState.invokeServer and hookFunction then
	local oldInvokeServer
	local hookedInvokeServer = hookClone(function(self, ...)
		if tstate.enabled and typeof(self) == "Instance" and isA(self, "RemoteFunction") and not safeCheckCaller() then
			if table.find(BlockList, self) then
				return nil
			end
			local args = table.pack(...)
			if remoteMatchesArgRule(self, args, argBlockRules) then
				return nil
			end
			-- [FIX U3-POLICY B] kebijakan capture seragam (lihat hookedFireServer).
			local deep
			if deepCapture then
				local okD, d = pcall(captureDeepContext)
				if okD and type(d) == "table" then
					deep = d
				end
			end
			local results = table.pack(oldInvokeServer(self, ...))
			if deep then
				args.deep = deep
			end
			if tstate.handler then
				task.spawn(function()
					pcall(tstate.handler, self, "invokeserver", args, results)
				end)
			end
			return table.unpack(results, 1, results.n)
		end
		return oldInvokeServer(self, ...)
	end)
	local ok, previous = pcall(hookFunction, baseInvokeServer, hookedInvokeServer)
	if ok and previous then
		oldInvokeServer = previous
		tstate.oldInvokeServer = tstate.oldInvokeServer or previous
		directHookState.invokeServer = true
	end
end
tstate.handler = function(self, method, args, results)
	if method == "fireserver" and isRemoteEvent(self) then
		if not table.find(BlockList, self) and not table.find(IgnoreList, self)
			and not remoteMatchesArgRule(self, args, argIgnoreRules) then
			addToList(true, self, args, results, "FireServer")
		end
	elseif method == "invokeserver" and isA(self, "RemoteFunction") then
		if not table.find(BlockList, self) and not table.find(IgnoreList, self)
			and not remoteMatchesArgRule(self, args, argIgnoreRules) then
			addToList(false, self, args, results, "InvokeServer")
		end
	end
end
refreshBlockNamecall()

-- ============================================================
-- [PATCH MCP] installArchelonSpyMCP — REKONSTRUKSI LENGKAP
-- Bagian ini sebelumnya terpotong di file asli. Saya rekonstruksi
-- berdasarkan potongan yang ada + fungsi yang direferensikan.
-- Semua fungsi MCP bekerja sama dengan UI yang sudah ada.
-- ============================================================
local function installArchelonSpyMCP()
	local options = type(tstate.mcpOptions) == "table" and tstate.mcpOptions or {}
	tstate.mcpOptions = options
	if options.allowUIAccess == nil then
		options.allowUIAccess = false
	end
	if options.maxPreviewDepth == nil then
		options.maxPreviewDepth = 3
	end
	if options.maxPreviewItems == nil then
		options.maxPreviewItems = 50
	end
	if options.actor == nil then
		options.actor = ""
	end
	-- [PATCH KRITIK B1] gate efek: fire/replay menimbulkan efek nyata.
	-- Default FALSE — harus diaktifkan eksplisit lewat bridge.options().
	if options.allowFire == nil then
		options.allowFire = false
	end
	if options.maxTimes == nil then
		options.maxTimes = 100
	end

	local activity = type(tstate.mcpActivity) == "table" and tstate.mcpActivity or {}
	tstate.mcpActivity = activity

	local function record(action, detail)
		activity[#activity + 1] = {
			-- [PATCH KRITIK B2] waktu presisi sub-detik (os.clock) + detik UTC
			t = os.time and os.time() or nil,
			tc = (os.clock and os.clock()) or nil,
			action = tostring(action or "activity"),
			detail = tostring(detail or ""),
			actor = tostring(options.actor or ""),
		}
		while #activity > 200 do
			table.remove(activity, 1)
		end
	end

	local function safePath(instance)
		if typeof(instance) ~= "Instance" then
			return nil
		end
		local ok, value = pcall(GetFullPathOfAnInstance, instance)
		if ok then
			return value
		end
		return nil
	end

	local function safeDebugId(instance)
		if typeof(instance) ~= "Instance" then
			return nil
		end
		local ok, value = pcall(function()
			return instance:GetDebugId()
		end)
		if ok then
			return value
		end
		return nil
	end

	local function previewValue(value, depth, seen)
		depth = tonumber(depth) or 0
		seen = seen or {}
		local maxDepth = math.clamp(math.floor(tonumber(options.maxPreviewDepth) or 3), 1, 8)
		local maxItems = math.clamp(math.floor(tonumber(options.maxPreviewItems) or 50), 1, 250)
		local valueType = typeof(value)

		if value == nil then
			return { type = "nil" }
		end
		if valueType == "boolean" or valueType == "number" or valueType == "string" then
			return value
		end
		if valueType == "Instance" then
			return {
				type = "Instance",
				name = value.Name,
				className = value.ClassName,
				path = safePath(value),
				debugId = safeDebugId(value),
			}
		end
		if valueType == "Vector2" then
			return { type = "Vector2", x = value.X, y = value.Y }
		end
		if valueType == "Vector3" then
			return { type = "Vector3", x = value.X, y = value.Y, z = value.Z }
		end
		if valueType == "Color3" then
			return { type = "Color3", r = value.R, g = value.G, b = value.B }
		end
		if valueType == "UDim" then
			return { type = "UDim", scale = value.Scale, offset = value.Offset }
		end
		if valueType == "UDim2" then
			return {
				type = "UDim2",
				xScale = value.X.Scale,
				xOffset = value.X.Offset,
				yScale = value.Y.Scale,
				yOffset = value.Y.Offset,
			}
		end
		if valueType == "CFrame" then
			local values = table.pack(value:GetComponents())
			local out = {}
			for i = 1, values.n do
				out[i] = values[i]
			end
			return { type = "CFrame", components = out }
		end
		if valueType == "EnumItem" then
			return { type = "EnumItem", value = tostring(value) }
		end
		if type(value) == "table" then
			if seen[value] then
				return { type = "table", cycle = true }
			end
			if depth >= maxDepth then
				return { type = "table", truncated = true }
			end
			seen[value] = true
			local entries = {}
			local count = 0
			local truncated = false
			for key, child in next, value do
				count = count + 1
				if count > maxItems then
					truncated = true
					break
				end
				entries[#entries + 1] = {
					key = previewValue(key, depth + 1, seen),
					value = previewValue(child, depth + 1, seen),
				}
			end
			seen[value] = nil
			return {
				type = "table",
				entries = entries,
				truncated = truncated,
			}
		end
		return {
			type = valueType,
			value = tostring(value),
		}
	end

	local function previewPack(pack)
		if type(pack) ~= "table" then
			return { count = 0, values = {} }
		end
		local n = pack.n or #pack
		local maxItems = math.clamp(math.floor(tonumber(options.maxPreviewItems) or 50), 1, 250)
		local values = {}
		for i = 1, math.min(n, maxItems) do
			values[#values + 1] = {
				index = i,
				value = previewValue(pack[i], 0, {}),
			}
		end
		return {
			count = n,
			values = values,
			truncated = n > maxItems,
		}
	end

	local function describeRemote(remote, index)
		-- [PATCH INTG C1] MCP kini menerima Bindable juga (browser listing
		-- sudah mengambil dari getRemoteInstances yang mencakup bindable;
		-- representasi & pengelolaan lewat bridge jadi konsisten).
		if not (isRemoteInstance(remote)
			or (tstate.visBindables and tstate.visBindables.isBindableInstance and tstate.visBindables.isBindableInstance(remote))) then
			return nil
		end
		local logs = index and remoteLogs[index] or nil
		local latest = logs and logs[#logs] or nil
		local scriptPath = nil
		if index and typeof(remoteScripts[index]) == "Instance" then
			scriptPath = safePath(remoteScripts[index])
		end
		return {
			index = index,
			name = remote.Name,
			className = remote.ClassName,
			path = safePath(remote),
			debugId = safeDebugId(remote),
			callCount = logs and #logs or 0,
			latestCallType = latest and latest.callType or nil,
			blocked = table.find(BlockList, remote) ~= nil,
			ignored = table.find(IgnoreList, remote) ~= nil,
			scriptPath = scriptPath,
		}
	end

	local function resolveRemote(ref)
		if isRemoteInstance(ref)
			or (tstate.visBindables and tstate.visBindables.isBindableInstance and tstate.visBindables.isBindableInstance(ref)) then
			return ref, table.find(remotes, ref)
		end

		if type(ref) == "number" then
			local index = math.floor(ref)
			local remote = remotes[index]
			if remote then
				return remote, index
			end
			return nil, nil, "remote index not found"
		end

		if type(ref) == "table" then
			if ref.index ~= nil then
				return resolveRemote(ref.index)
			end
			ref = ref.debugId or ref.path or ref.name
		end

		if type(ref) ~= "string" or ref == "" then
			return nil, nil, "remote reference required"
		end

		local numeric = tonumber(ref)
		if numeric and tostring(math.floor(numeric)) == ref:gsub("^%s+", ""):gsub("%s+$", "") then
			return resolveRemote(math.floor(numeric))
		end

		local lowered = ref:lower()
		local firstNameMatch = nil
		local firstNameIndex = nil
		for index, remote in remotes do
			if remote and remote.Parent ~= nil or remote then
				local path = safePath(remote)
				local debugId = safeDebugId(remote)
				if path == ref or debugId == ref then
					return remote, index
				end
				if remote.Name:lower() == lowered and not firstNameMatch then
					firstNameMatch = remote
					firstNameIndex = index
				end
			end
		end
		if firstNameMatch then
			return firstNameMatch, firstNameIndex
		end

		for _, remote in getRemoteInstances() do
			local path = safePath(remote)
			local debugId = safeDebugId(remote)
			if path == ref or debugId == ref or remote.Name:lower() == lowered then
				return remote, table.find(remotes, remote)
			end
		end

		return nil, nil, "remote not found"
	end

	local function packFromArgs(args)
		if args == nil then
			return nil
		end
		if type(args) ~= "table" then
			return table.pack(args)
		end
		if args.n ~= nil then
			return args
		end
		local out = {}
		out.n = #args
		for i = 1, out.n do
			out[i] = args[i]
		end
		return out
	end

	local function invokeRemote(remote, argsPack)
		argsPack = argsPack or table.pack()
		local n = argsPack.n or #argsPack
		if table.find(BlockList, remote) then
			return false, "remote is blocked"
		end
		if isA(remote, "RemoteFunction") then
			local results = table.pack(pcall(function()
				return remote:InvokeServer(table.unpack(argsPack, 1, n))
			end))
			if not results[1] then
				return false, tostring(results[2])
			end
			local out = { n = results.n - 1 }
			for i = 2, results.n do
				out[i - 1] = results[i]
			end
			return true, out
		end
		if isRemoteEvent(remote) then
			local ok, err = pcall(function()
				remote:FireServer(table.unpack(argsPack, 1, n))
			end)
			if not ok then
				return false, tostring(err)
			end
			return true, table.pack()
		end
		-- [PATCH INTG C2] invokeRemote jalur Bindable: Fire (satu arah) /
		-- Invoke (sinkron, hasil dikembalikan ke pemanggil MCP).
		if tstate.visBindables and tstate.visBindables.isBindableInstance and tstate.visBindables.isBindableInstance(remote) then
			if isA(remote, "BindableEvent") then
				local okE, errE = pcall(function()
					remote:Fire(table.unpack(argsPack, 1, n))
				end)
				if not okE then
					return false, tostring(errE)
				end
				return true, table.pack()
			end
			if isA(remote, "BindableFunction") then
				local results = table.pack(pcall(function()
					return remote:Invoke(table.unpack(argsPack, 1, n))
				end))
				if not results[1] then
					return false, tostring(results[2])
				end
				local out = { n = results.n - 1 }
				for i = 2, results.n do
					out[i - 1] = results[i]
				end
				return true, out
			end
		end
		return false, "unsupported remote type"
	end

	local function buildCode(remote, entry)
		if not remote then
			return nil, "remote not found"
		end
		entry = type(entry) == "table" and entry or {}
		local args = entry.args or table.pack()
		local isClientEvent = entry.isClientEvent == true
		local callType = entry.callType
		local ok, codeText = pcall(function()
			local path = GetFullPathOfAnInstance(remote)
			local okDesc, inGame = pcall(function()
				return remote:IsDescendantOf(game)
			end)
			local needsNil = not (okDesc and inGame)
			local n = args.n or #args
			local text
			if callType == "OnClientInvoke" then
				text = buildArgsTable(args) .. path .. ".OnClientInvoke = function(...)\n\treturn nil\nend"
			elseif isClientEvent or callType == "OnClientEvent" then
				local evtPath = path .. ".OnClientEvent"
				if n == 0 then
					text = "firesignal(" .. evtPath .. ")"
				else
					text = buildArgsTable(args) .. "firesignal(" .. evtPath .. ", unpack(args, 1, args.n or #args))"
				end
			elseif callType == "Bindable:Fire" then
				-- [FIX U2-CODE #7] BindableEvent:Fire = pemanggilan LOKAL —
				-- konsisten dgn preview lokal updateCodeDisplay (bukan :FireServer).
				local call = ":Fire"
				if n == 0 then
					text = path .. call .. "()"
				else
					text = buildArgsTable(args) .. path .. call .. "(unpack(args, 1, args.n or #args))"
				end
			elseif callType == "Bindable:Invoke" then
				-- [FIX U2-CODE #7] BindableFunction:Invoke = LOKAL + sinkron,
				-- hasil dibinding ke variabel — konsisten preview lokal.
				local call = ":Invoke"
				if n == 0 then
					text = "local ret = " .. path .. call .. "()\n-- ret: hasil Invoke (sinkron)"
				else
					text = buildArgsTable(args) .. "local ret = " .. path .. call .. "(unpack(args, 1, args.n or #args))\n-- ret: hasil Invoke (sinkron)"
				end
			else
				local call = (callType == "InvokeServer" and ":InvokeServer") or ":FireServer"
				if callType == nil and isA(remote, "RemoteFunction") then
					call = ":InvokeServer"
				end
				if callType == nil and isA(remote, "BindableEvent") then
					call = ":Fire"
				end
				if callType == nil and isA(remote, "BindableFunction") then
					call = ":Invoke"
				end
				if n == 0 then
					text = path .. call .. "()"
				else
					text = buildArgsTable(args) .. path .. call .. "(unpack(args, 1, args.n or #args))"
				end
			end
			if needsNil then
				text = getNilSource .. text
			end
			return text
		end)
		if not ok then
			return nil, tostring(codeText)
		end
		return codeText
	end

	local bridge = type(tstate.mcp) == "table" and tstate.mcp or {}
	tstate.mcp = bridge

	bridge.name = "Archelon Spy Local Bridge (MCP-style)" -- [FIX DS-MCPDOC] honest: API lokal, bukan protokol MCP penuh
	bridge.version = 2
	-- [PATCH KRITIK B4] jujur: ini API LOKAL Lua on-memory (bukan transport
	-- MCP JSON-RPC sejati). Kind menandai bentuk nyatanya.
	bridge.kind = "turtle-spy-local-api"
	bridge.transport = "lua-table (getgenv/_G/shared) — no MCP wire protocol"
	bridge.ready = true
	bridge.helpers = {
		"ping",
		"options",
		"snapshot",
		"remotes",
		"browser",
		"calls",
		"code",
		"fire",
		"replay",
		"block",
		"unblock",
		"ignore",
		"unignore",
		"incoming",
		"pathMode",
		"clear",
		"ui",
		"activity",
	}

	bridge.ping = function()
		record("ping")
		return {
			ok = true,
			name = bridge.name,
			version = bridge.version,
			kind = bridge.kind,
			ready = bridge.ready == true and tstate.enabled == true,
			placeId = game.PlaceId,
			gameId = game.GameId,
			remoteCount = #remotes,
			incoming = logClientEvents == true,
			pathMode = pathMode,
			time = os.time and os.time() or nil,
		}
	end

	bridge.options = function(nextOptions)
		if type(nextOptions) == "table" then
			if nextOptions.allowUIAccess ~= nil then
				options.allowUIAccess = nextOptions.allowUIAccess == true
			end
			if nextOptions.actor ~= nil or nextOptions.clientName ~= nil then
				options.actor = tostring(nextOptions.actor or nextOptions.clientName or "")
			end
			if nextOptions.maxPreviewDepth ~= nil then
				options.maxPreviewDepth = math.clamp(math.floor(tonumber(nextOptions.maxPreviewDepth) or options.maxPreviewDepth), 1, 8)
			end
			if nextOptions.maxPreviewItems ~= nil then
				options.maxPreviewItems = math.clamp(math.floor(tonumber(nextOptions.maxPreviewItems) or options.maxPreviewItems), 1, 250)
			end
			if nextOptions.allowFire ~= nil then
				options.allowFire = nextOptions.allowFire == true
			end
			if nextOptions.maxTimes ~= nil then
				options.maxTimes = math.clamp(math.floor(tonumber(nextOptions.maxTimes) or options.maxTimes), 1, 100)
			end
			record("options", "updated")
		end
		return {
			allowUIAccess = options.allowUIAccess == true,
			allowFire = options.allowFire == true,
			maxTimes = options.maxTimes,
			actor = options.actor,
			maxPreviewDepth = options.maxPreviewDepth,
			maxPreviewItems = options.maxPreviewItems,
		}
	end

	bridge.snapshot = function()
		local totalCalls = 0
		for _, logs in remoteLogs do
			totalCalls = totalCalls + #logs
		end
		record("snapshot", tostring(#remotes) .. " remotes")
		return {
			ok = true,
			enabled = tstate.enabled == true,
			remoteCount = #remotes,
			totalCalls = totalCalls,
			blockedCount = #BlockList,
			ignoredCount = #IgnoreList,
			incoming = logClientEvents == true,
			pathMode = pathMode,
			hooks = {
				namecall = tstate.namecallHooked == true,
				namecallLogging = tstate.namecallLoggingRequired == true,
				fireServer = directHookState.fireServer == true,
				unreliableFireServer = directHookState.unreliableFireServer == true,
				invokeServer = directHookState.invokeServer == true,
				newIndex = tstate.newIndexHooked == true,
			},
		}
	end

	bridge.remotes = function(filter, limit)
		filter = tostring(filter or ""):lower()
		limit = math.clamp(math.floor(tonumber(limit) or 100), 1, 1000)
		local out = {}
		for index, remote in remotes do
			if remote and (filter == "" or remote.Name:lower():find(filter, 1, true) or tostring(safePath(remote) or ""):lower():find(filter, 1, true)) then
				out[#out + 1] = describeRemote(remote, index)
				if #out >= limit then
					break
				end
			end
		end
		record("remotes", tostring(filter) .. " / " .. tostring(limit))
		return { ok = true, remotes = out, count = #remotes }
	end

	bridge.browser = function(filter, limit)
		filter = tostring(filter or ""):lower()
		limit = math.clamp(math.floor(tonumber(limit) or 100), 1, 1000)
		local out = {}
		local all = getRemoteInstances()
		for _, remote in all do
			if filter == "" or remote.Name:lower():find(filter, 1, true) or tostring(safePath(remote) or ""):lower():find(filter, 1, true) then
				out[#out + 1] = describeRemote(remote, table.find(remotes, remote))
				if #out >= limit then
					break
				end
			end
		end
		record("browser", tostring(filter) .. " / " .. tostring(limit))
		return { ok = true, remotes = out, count = #all }
	end

	bridge.calls = function(ref, limit)
		local remote, index, err = resolveRemote(ref)
		if not remote then
			return { ok = false, error = err or "remote not found" }
		end
		if not index then
			return { ok = true, remote = describeRemote(remote, nil), calls = {}, count = 0 }
		end
		local logs = remoteLogs[index] or {}
		limit = math.clamp(math.floor(tonumber(limit) or 25), 1, 250)
		local out = {}
		local first = math.max(1, #logs - limit + 1)
		for callIndex = first, #logs do
			local entry = logs[callIndex]
			out[#out + 1] = {
				callIndex = callIndex,
				callType = entry.callType,
				isClientEvent = entry.isClientEvent == true,
				args = previewPack(entry.args),
				results = previewPack(entry.results),
			}
		end
		record("calls", tostring(index) .. " / " .. tostring(limit))
		return {
			ok = true,
			remote = describeRemote(remote, index),
			calls = out,
			count = #logs,
		}
	end

	bridge.code = function(ref, callIndex)
		local remote, index, err = resolveRemote(ref)
		if not remote then
			return { ok = false, error = err or "remote not found" }
		end
		local logs = index and remoteLogs[index] or nil
		local entry
		if logs and #logs > 0 then
			local wanted = math.floor(tonumber(callIndex) or #logs)
			entry = logs[wanted]
			if not entry then
				return { ok = false, error = "call index not found" }
			end
		else
			entry = { args = table.pack(), callType = isA(remote, "RemoteFunction") and "InvokeServer" or "FireServer" }
		end
		local codeText, codeErr = buildCode(remote, entry)
		if not codeText then
			return { ok = false, error = codeErr or "render failed" }
		end
		record("code", tostring(index or remote.Name))
		return { ok = true, code = codeText, remote = describeRemote(remote, index) }
	end

	bridge.fire = function(ref, args, times)
		local remote, index, err = resolveRemote(ref)
		if not remote then
			return { ok = false, error = err or "remote not found" }
		end
		local argsPack = packFromArgs(args)
		if not argsPack and index then
			argsPack = remoteArgs[index]
		end
		argsPack = argsPack or table.pack()
		-- [PATCH KRITIK B1] efek samping HARUS di-gate; batas ulang 100x
		if options.allowFire ~= true then
			record("fire denied", "allowFire=false")
			return { ok = false, error = "fire denied: call bridge.options({allowFire=true}) to enable effectful calls" }
		end
		times = math.clamp(math.floor(tonumber(times) or 1), 1, math.floor(options.maxTimes or 100))
		local lastResults = table.pack()
		for _ = 1, times do
			local ok, resultOrErr = invokeRemote(remote, argsPack)
			if not ok then
				record("fire error", tostring(resultOrErr))
				return { ok = false, error = resultOrErr, remote = describeRemote(remote, index) }
			end
			lastResults = resultOrErr
		end
		record("fire", tostring(index or remote.Name) .. " x" .. tostring(times))
		return {
			ok = true,
			times = times,
			remote = describeRemote(remote, index),
			results = previewPack(lastResults),
		}
	end

	bridge.replay = function(ref, callIndex, times)
		local remote, index, err = resolveRemote(ref)
		if not remote then
			return { ok = false, error = err or "remote not found" }
		end
		if not index then
			return { ok = false, error = "remote has no captured calls" }
		end
		local logs = remoteLogs[index] or {}
		local wanted = math.floor(tonumber(callIndex) or #logs)
		local entry = logs[wanted]
		if not entry then
			return { ok = false, error = "call index not found" }
		end
		-- [PATCH KRITIK B1] replay = efek nyata juga; gate + cap sama dengan fire
		if options.allowFire ~= true then
			record("replay denied", "allowFire=false")
			return { ok = false, error = "replay denied: call bridge.options({allowFire=true}) to enable effectful calls" }
		end
		times = math.clamp(math.floor(tonumber(times) or 1), 1, math.floor(options.maxTimes or 100))
		if entry.isClientEvent or entry.callType == "OnClientEvent" then
			if type(firesignal) ~= "function" or not isRemoteEvent(remote) then
				return { ok = false, error = "firesignal unavailable for incoming event replay" }
			end
			local n = entry.args and (entry.args.n or #entry.args) or 0
			for _ = 1, times do
				firesignal(remote.OnClientEvent, table.unpack(entry.args or {}, 1, n))
			end
			record("replay incoming", tostring(index) .. "#" .. tostring(wanted) .. " x" .. tostring(times))
			return { ok = true, times = times, remote = describeRemote(remote, index), callIndex = wanted }
		end
		if entry.callType == "OnClientInvoke" then
			return { ok = false, error = "OnClientInvoke replay is not supported" }
		end
		local lastResults = table.pack()
		for _ = 1, times do
			local ok, resultOrErr = invokeRemote(remote, entry.args or table.pack())
			if not ok then
				record("replay error", tostring(resultOrErr))
				return { ok = false, error = resultOrErr, remote = describeRemote(remote, index) }
			end
			lastResults = resultOrErr
		end
		record("replay", tostring(index) .. "#" .. tostring(wanted) .. " x" .. tostring(times))
		return {
			ok = true,
			times = times,
			callIndex = wanted,
			remote = describeRemote(remote, index),
			results = previewPack(lastResults),
		}
	end

	local function setMembership(list, ref, enabled, label)
		local remote, index, err = resolveRemote(ref)
		if not remote then
			return { ok = false, error = err or "remote not found" }
		end
		local existing = table.find(list, remote)
		if enabled and not existing then
			table.insert(list, remote)
		elseif not enabled and existing then
			table.remove(list, existing)
		end
		if list == BlockList then
			if not refreshBlockNamecall() then
				local current = table.find(BlockList, remote)
				if enabled and current then
					table.remove(BlockList, current)
				end
				return { ok = false, error = "remote blocking requires __namecall interception" }
			end
		end
		record(label, tostring(index or remote.Name) .. "=" .. tostring(enabled))
		return {
			ok = true,
			enabled = table.find(list, remote) ~= nil,
			remote = describeRemote(remote, index),
		}
	end

	bridge.block = function(ref)
		return setMembership(BlockList, ref, true, "block")
	end

	bridge.unblock = function(ref)
		return setMembership(BlockList, ref, false, "block")
	end

	bridge.ignore = function(ref)
		return setMembership(IgnoreList, ref, true, "ignore")
	end

	bridge.unignore = function(ref)
		return setMembership(IgnoreList, ref, false, "ignore")
	end

	bridge.incoming = function(enabled)
		if enabled ~= nil then
			if enabled == true then
				enableIncomingHooks()
				ClientEventToggle.Text = "Log OnClientEvent: ON"
				ClientEventToggle.TextColor3 = Color3.fromRGB(76, 209, 55)
			else
				disableIncomingHooks()
				ClientEventToggle.Text = "Log OnClientEvent: OFF"
				ClientEventToggle.TextColor3 = Color3.fromRGB(250, 251, 255)
			end
			record("incoming", tostring(enabled == true))
		end
		return { ok = true, enabled = logClientEvents == true }
	end

	bridge.pathMode = function(mode)
		if mode ~= nil then
			mode = tostring(mode):lower()
			if mode ~= "dot" and mode ~= "wait" and mode ~= "find" then
				return { ok = false, error = "path mode must be dot, wait, or find" }
			end
			pathMode = mode
			if pathMode == "dot" then
				PathModeBtn.Text = "Path: ."
			elseif pathMode == "wait" then
				PathModeBtn.Text = "Path: WaitForChild"
			else
				PathModeBtn.Text = "Path: FindFirstChild"
			end
			record("pathMode", mode)
		end
		return { ok = true, mode = pathMode }
	end

	bridge.clear = function()
		for _, child in RemoteScrollFrame:GetChildren() do
			if child:IsA("TextButton") and child ~= RemoteButton then
				child:Destroy()
			end
		end
		buttonOffset = -25
		scrollSizeOffset = 287 -- [PATCH TS-6] was 0 → bug sama dengan UI clear
		remotes = {}
		remoteArgs = {}
		remoteButtons = {}
		remoteScripts = {}
		remoteLogs = {}
		IgnoreList = {}
		BlockList = {}
		argBlockRules = {}
		argIgnoreRules = {}
		tstate.deepCapture = tstate.deepCapture
		tstate.namecallLoggingRequired = tstate.directColonSupported ~= true
		refreshBlockNamecall()
		unstacked = {}
		lookingAt = nil
		lookingAtArgs = nil
		lookingAtButton = nil
		callLocked = false
		RemoteScrollFrame.CanvasSize = UDim2.new(0, 0, 0, 287)
		CallsScroll.Visible = false
		syncArchelonStateCollections()
		record("clear", "logs and rules")
		return { ok = true }
	end

	bridge.ui = function()
		record("ui", options.allowUIAccess == true and "granted" or "metadata")
		local info = {
			ok = true,
			hasUI = typeof(ArchelonSpyGUI) == "Instance",
			enabled = typeof(ArchelonSpyGUI) == "Instance" and ArchelonSpyGUI.Enabled or false,
			allowUIAccess = options.allowUIAccess == true,
		}
		if typeof(ArchelonSpyGUI) == "Instance" then
			info.name = ArchelonSpyGUI.Name
			info.parentClassName = ArchelonSpyGUI.Parent and ArchelonSpyGUI.Parent.ClassName or nil
			if options.allowUIAccess == true then
				info.instance = ArchelonSpyGUI
			end
		end
		return info
	end

	bridge.activity = function(limit)
		limit = math.clamp(math.floor(tonumber(limit) or 25), 1, 50)
		local out = {}
		local first = math.max(1, #activity - limit + 1)
		for i = first, #activity do
			local item = activity[i]
			out[#out + 1] = {
				t = item.t,
				action = item.action,
				detail = item.detail,
				actor = item.actor,
			}
		end
		return { ok = true, activity = out, count = #activity }
	end

	local targets = {}
	local seenTargets = {}
	local function addTarget(target)
		if type(target) == "table" and not seenTargets[target] then
			seenTargets[target] = true
			targets[#targets + 1] = target
		end
	end
	addTarget(G)
	addTarget(_G)
	if type(shared) == "table" then
		addTarget(shared)
	end

	for _, target in targets do
		pcall(function()
			target.ARCHELONSPY_MCP = bridge
			target.ArchelonSpyMCP = bridge
			target.ASPY_MCP = bridge
			target.ARCHELONSPY_MCP_OPTIONS = options
		end)
	end

	tstate.mcpTargets = targets
	record("installed", bridge.name)
	return bridge
end

-- ============================================================
-- [PATCH 11] Urutan eksekusi: cleanup dulu, baru install MCP
-- Mencegah kalau MCP error, cleanup tidak pernah ter-set
-- ============================================================
syncArchelonStateCollections()

tstate.cleanup = function()
	tstate.enabled = false;
	-- [PATCH KRITIK B3] matikan poll loop badge sebelum GUI dihancurkan
	tstate.visPollAlive = false
	local mcpBridge = tstate.mcp
	if type(mcpBridge) == "table" then
		mcpBridge.ready = false
		local targets = type(tstate.mcpTargets) == "table" and tstate.mcpTargets or {}
		for _, target in targets do
			if type(target) == "table" then
				pcall(function()
					if rawget(target, "ARCHELONSPY_MCP") == mcpBridge then
						target.ARCHELONSPY_MCP = nil
					end
					if rawget(target, "ArchelonSpyMCP") == mcpBridge then
						target.ArchelonSpyMCP = nil
					end
					if rawget(target, "ASPY_MCP") == mcpBridge then
						target.ASPY_MCP = nil
					end
				end)
			end
		end
	end
	-- [PATCH INTG D] pulihkan hook Bindable sebelum GUI dihancurkan:
	-- tanpa ini hook lama tertinggal & pemasangan ulang gagal diam-diam.
	-- [FIX U3-RESTORE E] guard: fungsi opsional bisa tidak ada (partial
	-- load / versi beda) — cleanup tetap lanjut tanpa error.
	if type(tstate.visRestoreBindables) == "function" then
		pcall(tstate.visRestoreBindables)
	end
	if tstate.spamRemote and type(tstate.spamRemote.disconnect) == "function" then
		pcall(tstate.spamRemote.disconnect)
	end
	for _, c in connections do
		pcall(function()
			c:Disconnect()
		end)
	end
	for _, c in clientEventConns do
		pcall(function()
			c:Disconnect()
		end)
	end
	if descAddedInvokeConn then
		pcall(function()
			descAddedInvokeConn:Disconnect()
		end)
		descAddedInvokeConn = nil
	end
	if descAddedConn then
		pcall(function()
			descAddedConn:Disconnect()
		end)
		descAddedConn = nil
	end
	uninstallNamecall(true)
	if directHookState.fireServer and tstate.oldFireServer then
		local restored = false
		if type(restoreFunction) == "function" then
			restored = pcall(function()
				restoreFunction(baseFireServer)
			end)
		end
		if not restored then
			restored = pcall(function()
				hookFunction(baseFireServer, tstate.oldFireServer)
			end)
		end
		if restored then
			directHookState.fireServer = false
		end
	end
	if directHookState.unreliableFireServer and tstate.oldUnreliableFireServer and type(baseUnreliableFireServer) == "function" then
		local restored = false
		if type(restoreFunction) == "function" then
			restored = pcall(function()
				restoreFunction(baseUnreliableFireServer)
			end)
		end
		if not restored then
			restored = pcall(function()
				hookFunction(baseUnreliableFireServer, tstate.oldUnreliableFireServer)
			end)
		end
		if restored then
			directHookState.unreliableFireServer = false
		end
	end
	if directHookState.invokeServer and tstate.oldInvokeServer then
		local restored = false
		if type(restoreFunction) == "function" then
			restored = pcall(function()
				restoreFunction(baseInvokeServer)
			end)
		end
		if not restored then
			restored = pcall(function()
				hookFunction(baseInvokeServer, tstate.oldInvokeServer)
			end)
		end
		if restored then
			directHookState.invokeServer = false
		end
	end
	if tstate.oldNewIndex and hookMetaMethod then
		local restored = pcall(function()
			hookMetaMethod(game, "__newindex", tstate.oldNewIndex)
		end)
		if restored then
			tstate.newIndexHooked = false
		end
	end
	connections = {}
	clientEventConns = {}
	wrappedClientInvoke = {}
	wrappedInvokeCallbacks = {}
	_origClientInvoke = {}
	if ArchelonSpyGUI and ArchelonSpyGUI.Parent then
		pcall(function()
			ArchelonSpyGUI:Destroy()
		end)
	end
end;


-- ============================================================
-- [PATCH VIS-D] wiring tampilan fitur (function-scope: local limit 200):
-- 1. MCPBadge (Header): status + klik = buka MCPPanel
-- 2. refreshMCPPanel(): render tstate.mcpActivity ke MCPListScroll
-- 3. MCPClose/Refresh handlers + poll badge tiap 2 dtk
-- ============================================================
tstate.visWire = function()
local MCPBadge = tstate.visMCPBadge
local MCPPanel = tstate.visMCPPanel
local MCPPanelTitle = tstate.visMCPPanelTitle
local MCPClose = tstate.visMCPClose
local MCPListScroll = tstate.visMCPListScroll
local MCPRefresh = tstate.visMCPRefresh
local MCPStat = tstate.visMCPStat
local function mcpBadgeUpdate()
	if not (MCPBadge and tstate) then return end
	local bridge = tstate.mcp
	local act = tstate.mcpActivity
	local n = (type(act) == "table") and #act or 0
	if bridge and bridge.ready then
		MCPBadge.Text = "MCP: ON"
		MCPBadge.TextColor3 = Color3.fromRGB(76, 209, 55)
	else
		MCPBadge.Text = "MCP: OFF"
		MCPBadge.TextColor3 = Color3.fromRGB(127, 143, 166)
	end
	MCPBadge.Text = MCPBadge.Text .. " " .. tostring(n)
	MCPBadge.Visible = true
end

local function refreshMCPPanel()
	if not MCPListScroll then return end
	for _, c in MCPListScroll:GetChildren() do
		if c:IsA("TextLabel") and c.Name == "MCPRow" then
			c:Destroy()
		end
	end
	local act = tstate.mcpActivity
	if type(act) ~= "table" or #act == 0 then
		local row = Instance.new("TextLabel")
		row.Name = "MCPRow"
		row.BackgroundTransparency = 1
		row.Position = UDim2.new(0, 8, 0, 8)
		row.Size = UDim2.new(0, 509, 0, 17)
		row.ZIndex = 42
		row.Font = Enum.Font.SourceSans
		row.Text = "// belum ada aktivitas MCP — panggil helper (mis. ARCHELONSPY_MCP.ping())"
		row.TextColor3 = Color3.fromRGB(127, 143, 166)
		row.TextSize = 13
		row.TextXAlignment = Enum.TextXAlignment.Left
		row.Parent = MCPListScroll
		MCPListScroll.CanvasSize = UDim2.new(0, 0, 0, 40)
	else
		local n = 8
		local total = #act
		local first = math.max(1, total - 50 + 1)
		for i = first, total do
			local it = act[i]
			local row = Instance.new("TextLabel")
			row.Name = "MCPRow"
			row.BackgroundTransparency = 1
			row.Position = UDim2.new(0, 8, 0, n)
			row.Size = UDim2.new(0, 509, 0, 17)
			row.ZIndex = 42
			row.Font = Enum.Font.SourceSans
			row.Text = string.format("[%d] %s %s%s",
				it and it.t or 0,
				tostring(it and it.action or "?"),
				tostring(it and it.detail or ""),
				(it and it.actor and it.actor ~= "" and (" @" .. tostring(it.actor)) or ""))
			row.TextColor3 = Color3.fromRGB(250, 251, 255)
			row.TextSize = 13
			row.TextXAlignment = Enum.TextXAlignment.Left
			row.Parent = MCPListScroll
			n = n + 19
		end
		MCPListScroll.CanvasSize = UDim2.new(0, 0, 0, n + 8)
	end
	local stat = ""
	do
		local totalCalls = 0
		for _, logs in remoteLogs do
			totalCalls = totalCalls + #logs
		end
		stat = string.format("remotes: %d  |  calls: %d  |  incoming: %s  |  deepCapture: %s",
			#remotes, totalCalls,
			tostring(logClientEvents == true),
			tostring(tstate.deepCapture == true))
	end
	if MCPStat then
		MCPStat.Text = stat
	end
	if MCPPanel and MCPPanel.Visible then
		MCPPanelTitle.Text = "MCP Bridge Activity (" .. tostring(#(tstate.mcpActivity or {})) .. ")"
	end
end

MCPBadge.MouseButton1Click:Connect(function()
	if not MCPPanel.Visible then
		refreshMCPPanel()
	end
	MCPPanel.Visible = not MCPPanel.Visible
end)

MCPClose.MouseButton1Click:Connect(function()
	MCPPanel.Visible = false
end)

MCPRefresh.MouseButton1Click:Connect(function()
	refreshMCPPanel()
end)

-- hook record(): badge diperbarui oleh poll ringan di bawah (record adalah
-- local di installArchelonSpyMCP sehingga tidak bisa di-hook langsung).
-- [PATCH KRITIK B3] poll diberi stop-flag; tstate.cleanup() mematikan poll
-- (sebelumnya loop yatim terus berjalan setelah GUI dihancurkan).
tstate.visPollAlive = true
task.spawn(function()
	while tstate.visPollAlive do
		pcall(mcpBadgeUpdate)
		task.wait(2)
	end
end)
mcpBadgeUpdate()
end
tstate.visWire()

-- ============================================================
-- [PATCH KRITIK C4] Bindable monitoring:
-- - Tombol "Scan Bindables: ON/OFF" (default ON) di InfoButtonsScroll
-- - Hook :Fire/:Invoke BindableEvent/Function via hookFunction;
--   pencatatan masuk ke list sama seperti remote (callType Bindable:*)
-- ============================================================
tstate.visBuildBindables = function()
local btn = Instance.new("TextButton")
btn.Name = "BindableToggle"
btn.Parent = InfoButtonsScroll
btn.BackgroundColor3 = colorSettings.MainButtons.BackgroundColor
btn.BorderColor3 = colorSettings.MainButtons.BorderColor
btn.Position = UDim2.new(0, 10, 0, 262)
btn.Size = UDim2.new(0, 248, 0, 22)
btn.ZIndex = 15
btn.Font = Enum.Font.SourceSans
btn.Text = "Scan Bindables: " .. (tstate.bindableScan and "ON" or "OFF")
btn.TextColor3 = tstate.bindableScan and Color3.fromRGB(76, 209, 55) or Color3.fromRGB(250, 251, 255)
btn.TextSize = 14
btn.MouseButton1Click:Connect(function()
	tstate.bindableScan = not tstate.bindableScan
	btn.Text = "Scan Bindables: " .. (tstate.bindableScan and "ON" or "OFF")
	btn.TextColor3 = tstate.bindableScan and Color3.fromRGB(76, 209, 55) or Color3.fromRGB(250, 251, 255)
	if BrowserHeader.Visible then
		refreshBrowserList(BrowserSearch.Text)
	end
end)
return btn
end
tstate.visBindableToggle = tstate.visBuildBindables()

tstate.visHookBindables = function()
-- [PATCH INTG E] status hook TERPISAH per metode — jujur bila hanya
-- salah satu terpasang (tidak lagi satu flag gabungan yang menyesatkan).
if tstate.visBindFireHooked and tstate.visBindInvokeHooked then return end
if type(hookFunction) ~= "function" then return end
local _bb = tstate.visBindables
if not _bb or type(_bb.baseFire) ~= "function" then return end
local oldFireB, oldInvokeB
if not tstate.visBindFireHooked then
	local hookedFire = hookClone(function(self, ...)
		if tstate.enabled and typeof(self) == "Instance"
			and self:IsA("BindableEvent") and tstate.bindableScan and not safeCheckCaller() then
			local args = table.pack(...)
			local results = table.pack(oldFireB(self, ...))
			if tstate.visBindableHandler then
				tstate.visBindableHandler(self, "fire", args, results)
			end
			return table.unpack(results, 1, results.n)
		end
		return oldFireB(self, ...)
	end)
	local okF, prevF = pcall(hookFunction, _bb.baseFire, hookedFire)
	if okF and prevF then
		oldFireB = prevF
		tstate.oldBindableFire = tstate.oldBindableFire or prevF
		tstate.visBindFireHooked = true
		-- [FIX U3-RESTORE E] simpan hook yg terpasang utk verifikasi restore.
		tstate.visBindableFireHook = hookedFire
	end
end
if type(_bb.baseInvoke) == "function" and not tstate.visBindInvokeHooked then
	local hookedInvoke = hookClone(function(self, ...)
		if tstate.enabled and typeof(self) == "Instance"
			and self:IsA("BindableFunction") and tstate.bindableScan and not safeCheckCaller() then
			local args = table.pack(...)
			local results = table.pack(oldInvokeB(self, ...))
			if tstate.visBindableHandler then
				tstate.visBindableHandler(self, "invoke", args, results)
			end
			return table.unpack(results, 1, results.n)
		end
		return oldInvokeB(self, ...)
	end)
	local okI, prevI = pcall(hookFunction, _bb.baseInvoke, hookedInvoke)
	if okI and prevI then
		oldInvokeB = prevI
		tstate.oldBindableInvoke = tstate.oldBindableInvoke or prevI
		tstate.visBindInvokeHooked = true
		-- [FIX U3-RESTORE E] simpan hook yg terpasang utk verifikasi restore.
		tstate.visBindableInvokeHook = hookedInvoke
	end
end
-- flag lama dipertahankan sebagai derived (compat): true hanya bila
-- KEDUanya terpasang
tstate.visBindableHooked = (tstate.visBindFireHooked == true and tstate.visBindInvokeHooked == true)
end

-- [PATCH INTG D] pemulihan hook Bindable yang bersih: dipanggil dari
-- tstate.cleanup() — pulihkan Fire & Invoke satu per satu, reset flag.
tstate.visRestoreBindables = function()
-- [FIX U3-RESTORE E] verifikasi PASCA-restore, bukan sekadar pcall-ok:
-- hookFunction(base, old) mengembalikan fungsi yang TERPASANG saat itu;
-- bila return ~= hook yang kita pasang, hook lama kita sudah tidak aktif
-- -> restore terkonfirmasi. Bila return == hook kita (hook tak terganti)
-- atau verifikasi tak bisa dilakukan -> status "unverified", referensi
-- & flag DIPERTAHANKAN (tidak ada klaim sukses palsu).
local _bb = tstate.visBindables
if not _bb then return end
local fireRestored, invokeRestored = false, false
local fireStatus, invokeStatus = "not hooked", "not hooked"
if tstate.visBindFireHooked and tstate.oldBindableFire and type(hookFunction) == "function" and type(_bb.baseFire) == "function" then
	local okF, replaced = pcall(hookFunction, _bb.baseFire, tstate.oldBindableFire)
	if okF and type(replaced) == "function" then
		-- hook terpasang sebelum restore = hasil call ini; restore sukses
		-- bila hook yang terpasang itu BUKAN hook yang pernah kita pasang.
		local stillOurHook = (tstate.visBindableFireHook and replaced == tstate.visBindableFireHook)
		if not stillOurHook then
			tstate.visBindFireHooked = false
			tstate.oldBindableFire = nil
			tstate.visBindableFireHook = nil
			fireRestored = true
			fireStatus = "restored"
		else
			fireStatus = "unverified (hook still active)"
		end
	else
		fireStatus = "restore failed"
	end
end
if tstate.visBindInvokeHooked and tstate.oldBindableInvoke and type(hookFunction) == "function" and type(_bb.baseInvoke) == "function" then
	local okI, replaced = pcall(hookFunction, _bb.baseInvoke, tstate.oldBindableInvoke)
	if okI and type(replaced) == "function" then
		local stillOurHook = (tstate.visBindableInvokeHook and replaced == tstate.visBindableInvokeHook)
		if not stillOurHook then
			tstate.visBindInvokeHooked = false
			tstate.oldBindableInvoke = nil
			tstate.visBindableInvokeHook = nil
			invokeRestored = true
			invokeStatus = "restored"
		else
			invokeStatus = "unverified (hook still active)"
		end
	else
		invokeStatus = "restore failed"
	end
end
if fireRestored and invokeRestored then
	tstate.visBindableHooked = false
end
tstate.visBindableRestoreReport = {
	fire = fireStatus,
	invoke = invokeStatus,
}
end

tstate.visBindableHandler = function(self, method, args, results)
	if method == "fire" and self:IsA("BindableEvent") then
		if not table.find(IgnoreList, self) then
			addToList(true, self, args, results, "Bindable:Fire")
		end
	elseif method == "invoke" and self:IsA("BindableFunction") then
		if not table.find(IgnoreList, self) then
			addToList(false, self, args, results, "Bindable:Invoke")
		end
	end
end

tstate.visHookBindables()

-- [PATCH KRITIK D3c] wiring tombol "Script info": render panel info script
-- pemanggil remote terpilih (remoteScripts[]); jujur bila tidak ada referensi.
tstate.visWireScriptInfo = function()
local panel = tstate.visScriptPanel
local list = tstate.visScriptList
if not (panel and list) then return end
local btn = InfoButtonsScroll:FindFirstChild("ScriptInfoBtn")
if not btn then return end
btn.MouseButton1Click:Connect(function()
	if not lookingAt then
		ButtonEffect(btn, "No remote")
		return
	end
	local idx = table.find(remotes, lookingAt)
	local scr = idx and remoteScripts[idx] or nil
	for _, c in list:GetChildren() do
		if c:IsA("TextLabel") and c.Name == "SIRow" then
			c:Destroy()
		end
	end
	local n = 8
	local function row(text, color)
		local r = Instance.new("TextLabel")
		r.Name = "SIRow"
		r.BackgroundTransparency = 1
		r.Position = UDim2.new(0, 8, 0, n)
		r.Size = UDim2.new(0, 509, 0, 17)
		r.ZIndex = 44
		r.Font = Enum.Font.SourceSans
		r.Text = text
		r.TextColor3 = color or Color3.fromRGB(250, 251, 255)
		r.TextSize = 13
		r.TextXAlignment = Enum.TextXAlignment.Left
		r.Parent = list
		n = n + 19
	end
	if typeof(scr) == "Instance" then
		row("name: " .. tostring(scr.Name))
		row("class: " .. tostring(scr.ClassName))
		local pOk, p = pcall(GetFullPathOfAnInstance, scr)
		row("path: " .. tostring(pOk and p or "?"))
		row("enabled: " .. tostring(scr.Enabled))
		if type(decompile) == "function" then
			row("decompile: available (use 'Copy decompiled script')")
		else
			row("decompile: NOT available on this executor")
		end
	else
		row("// no script reference captured for this remote", Color3.fromRGB(127, 143, 166))
		row("// (getcallingscript unavailable / non-Synapse executor)", Color3.fromRGB(127, 143, 166))
	end
	list.CanvasSize = UDim2.new(0, 0, 0, n + 8)
	panel.Visible = true
	InfoFrame.Visible = false
end)
end
tstate.visWireScriptInfo()


-- Install MCP + bypass Adonis — dibungkus pcall agar script tetap
-- jalan kalau ada error di environment tertentu
-- ============================================================
-- [FIX DS-SCRIPTSCAN] Script Scanner — fitur TERPISAH (kritik DeepSeek #3):
-- scan script game (bukan hanya script pemanggil remote yang tercatat).
-- Sumber scan: Descendants game + getscriptbytecode/getscriptinfo bila ada.
-- ============================================================
tstate.visBuildScriptScan = function()
local panel = Instance.new("Frame")
panel.Name = "ScriptScanPanel"
panel.Parent = mainFrame
panel.BackgroundColor3 = Color3.fromRGB(13, 17, 23)
panel.BorderSizePixel = 0
panel.Position = UDim2.new(0, 207, 0, 0)
panel.Size = UDim2.new(0, 553, 0, 322)
panel.ZIndex = 35
panel.Visible = false
local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 10)
corner.Parent = panel
local title = Instance.new("TextLabel")
title.Name = "ScriptScanTitle"
title.Parent = panel
title.BackgroundTransparency = 1
title.Position = UDim2.new(0, 14, 0, 8)
title.Size = UDim2.new(0, 300, 0, 26)
title.ZIndex = 36
title.Font = Enum.Font.Code
title.Text = "// SCRIPT SCANNER"
title.TextColor3 = Color3.fromRGB(0, 209, 178)
title.TextSize = 20
title.TextXAlignment = Enum.TextXAlignment.Left
local sub = Instance.new("TextLabel")
sub.Name = "ScriptScanSub"
sub.Parent = panel
sub.BackgroundTransparency = 1
sub.Position = UDim2.new(0, 14, 0, 32)
sub.Size = UDim2.new(0, 400, 0, 16)
sub.ZIndex = 36
sub.Font = Enum.Font.SourceSans
sub.Text = "Scan script di game: name, class, path, bytecode info"
sub.TextColor3 = Color3.fromRGB(127, 143, 166)
sub.TextSize = 12
sub.TextXAlignment = Enum.TextXAlignment.Left
local search = Instance.new("TextBox")
search.Name = "ScriptScanSearch"
search.Parent = panel
search.BackgroundColor3 = Color3.fromRGB(24, 30, 39)
search.BorderSizePixel = 0
search.Position = UDim2.new(0, 14, 0, 54)
search.Size = UDim2.new(0, 525, 0, 24)
search.ZIndex = 36
search.Font = Enum.Font.SourceSans
search.PlaceholderText = "filter script by name..."
search.Text = ""
search.TextColor3 = Color3.fromRGB(250, 251, 255)
search.TextSize = 13
local searchCorner = Instance.new("UICorner")
searchCorner.CornerRadius = UDim.new(0, 6)
searchCorner.Parent = search
local list = Instance.new("ScrollingFrame")
list.Name = "ScriptScanList"
list.Parent = panel
list.BackgroundColor3 = Color3.fromRGB(24, 30, 39)
list.BorderSizePixel = 0
list.Position = UDim2.new(0, 14, 0, 84)
list.Size = UDim2.new(0, 525, 0, 192)
list.ZIndex = 36
list.CanvasSize = UDim2.new(0, 0, 0, 0)
list.ScrollBarThickness = 6
local listCorner = Instance.new("UICorner")
listCorner.CornerRadius = UDim.new(0, 6)
listCorner.Parent = list
local status = Instance.new("TextLabel")
status.Name = "ScriptScanStatus"
status.Parent = panel
status.BackgroundTransparency = 1
status.Position = UDim2.new(0, 14, 0, 280)
status.Size = UDim2.new(0, 525, 0, 16)
status.ZIndex = 36
status.Font = Enum.Font.SourceSans
status.Text = "idle"
status.TextColor3 = Color3.fromRGB(127, 143, 166)
status.TextSize = 12
status.TextXAlignment = Enum.TextXAlignment.Left
local close = Instance.new("TextButton")
close.Name = "ScriptScanClose"
close.Parent = panel
close.BackgroundColor3 = Color3.fromRGB(53, 59, 72)
close.BorderSizePixel = 0
close.Position = UDim2.new(0, 499, 0, 8)
close.Size = UDim2.new(0, 40, 0, 22)
close.ZIndex = 36
close.Font = Enum.Font.SourceSans
close.Text = "X"
close.TextColor3 = Color3.fromRGB(250, 251, 255)
close.TextSize = 14
close.MouseButton1Click:Connect(function()
	panel.Visible = false
end)
return { panel = panel, search = search, list = list, status = status }
end
local ScriptScan = tstate.visBuildScriptScan()
tstate.visScriptScan = ScriptScan

-- [FIX DS-SCRIPTSCAN] wiring: tombol row + filter + scan logic
tstate.visWireScriptScan = function()
local btn = InfoButtonsScroll:FindFirstChild("ScriptScanBtn")
if not btn then return end
local panel = tstate.visScriptScan.panel
local search = tstate.visScriptScan.search
local list = tstate.visScriptScan.list
local status = tstate.visScriptScan.status

local function scanScripts(filter)
	filter = tostring(filter or ""):lower()
	for _, c in list:GetChildren() do
		if c:IsA("TextButton") and c.Name == "SSRow" then
			c:Destroy()
		end
	end
	local n = 4
	local count = 0
	local seen = {}
	local scanFn = game.GetDescendants
	local okDesc, all = pcall(function() return game:GetDescendants() end)
	if okDesc and type(all) == "table" then
		for i = 1, math.min(#all, 20000) do
			local inst = all[i]
			local cn = typeof(inst) == "Instance" and inst.ClassName or ""
			if cn == "LocalScript" or cn == "ModuleScript" or cn == "Script" then
				count = count + 1
				local nm = tostring(inst.Name)
				if filter == "" or nm:lower():find(filter, 1, true) then
					local pOk, path = pcall(GetFullPathOfAnInstance, inst)
					local row = Instance.new("TextButton")
					row.Name = "SSRow"
					row.BackgroundColor3 = Color3.fromRGB(24, 30, 39)
					row.BorderSizePixel = 0
					row.Position = UDim2.new(0, 4, 0, n)
					row.Size = UDim2.new(0, 517, 0, 22)
					row.ZIndex = 37
					row.Font = Enum.Font.SourceSans
					row.Text = "  " .. nm .. "  [" .. cn .. "]"
					row.TextColor3 = Color3.fromRGB(250, 251, 255)
					row.TextSize = 13
					row.TextXAlignment = Enum.TextXAlignment.Left
					row.Parent = list
					row.MouseButton1Click:Connect(function()
						-- [FIX U2-SCAN #11] jujur: kita hanya memeriksa
						-- ketersediaan API bytecode, bukan membaca isinya.
						status.Text = "path: " .. tostring(pOk and path or "?")
							.. "  |  bytecode API: "
							.. (type(getscriptbytecode) == "function" and "available (not inspected)" or "not available")
					end)
					local rc = Instance.new("UICorner")
					rc.CornerRadius = UDim.new(0, 4)
					rc.Parent = row
					n = n + 26
				end
			end
			if n > 4000 then break end
		end
	end
	list.CanvasSize = UDim2.new(0, 0, 0, math.max(n, 192))
	status.Text = "scanned " .. tostring(count) .. " scripts"
end

btn.MouseButton1Click:Connect(function()
	panel.Visible = not panel.Visible
	if panel.Visible then
		scanScripts(search.Text)
	end
end)
search.FocusLost:Connect(function(enter)
	if enter then
		scanScripts(search.Text)
	end
end)
end
tstate.visWireScriptScan()

-- ============================================================
-- [FIX DS-CLOSURESPY] Closure Spy — fitur TERPISAH (kritik DeepSeek #4):
-- scan closure via getgc(), tampil upv/cons/protos per closure dipilih.
-- ============================================================
tstate.visBuildClosureSpy = function()
local panel = Instance.new("Frame")
panel.Name = "ClosureSpyPanel"
panel.Parent = mainFrame
panel.BackgroundColor3 = Color3.fromRGB(13, 17, 23)
panel.BorderSizePixel = 0
panel.Position = UDim2.new(0, 207, 0, 0)
panel.Size = UDim2.new(0, 553, 0, 322)
panel.ZIndex = 35
panel.Visible = false
local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 10)
corner.Parent = panel
local title = Instance.new("TextLabel")
title.Name = "ClosureSpyTitle"
title.Parent = panel
title.BackgroundTransparency = 1
title.Position = UDim2.new(0, 14, 0, 8)
title.Size = UDim2.new(0, 300, 0, 26)
title.ZIndex = 36
title.Font = Enum.Font.Code
title.Text = "// CLOSURE SPY"
title.TextColor3 = Color3.fromRGB(0, 209, 178)
title.TextSize = 20
title.TextXAlignment = Enum.TextXAlignment.Left
local sub = Instance.new("TextLabel")
sub.Name = "ClosureSpySub"
sub.Parent = panel
sub.BackgroundTransparency = 1
sub.Position = UDim2.new(0, 14, 0, 32)
sub.Size = UDim2.new(0, 400, 0, 16)
sub.ZIndex = 36
sub.Font = Enum.Font.SourceSans
sub.Text = "Scan closure via getgc(): upvalues, constants, protos"
sub.TextColor3 = Color3.fromRGB(127, 143, 166)
sub.TextSize = 12
sub.TextXAlignment = Enum.TextXAlignment.Left
local search = Instance.new("TextBox")
search.Name = "ClosureSpySearch"
search.Parent = panel
search.BackgroundColor3 = Color3.fromRGB(24, 30, 39)
search.BorderSizePixel = 0
search.Position = UDim2.new(0, 14, 0, 54)
search.Size = UDim2.new(0, 525, 0, 24)
search.ZIndex = 36
search.Font = Enum.Font.SourceSans
search.PlaceholderText = "filter by upvalue/constant..."
search.Text = ""
search.TextColor3 = Color3.fromRGB(250, 251, 255)
search.TextSize = 13
local searchCorner = Instance.new("UICorner")
searchCorner.CornerRadius = UDim.new(0, 6)
searchCorner.Parent = search
local list = Instance.new("ScrollingFrame")
list.Name = "ClosureSpyList"
list.Parent = panel
list.BackgroundColor3 = Color3.fromRGB(24, 30, 39)
list.BorderSizePixel = 0
list.Position = UDim2.new(0, 14, 0, 84)
list.Size = UDim2.new(0, 525, 0, 192)
list.ZIndex = 36
list.CanvasSize = UDim2.new(0, 0, 0, 0)
list.ScrollBarThickness = 6
local listCorner = Instance.new("UICorner")
listCorner.CornerRadius = UDim.new(0, 6)
listCorner.Parent = list
local status = Instance.new("TextLabel")
status.Name = "ClosureSpyStatus"
status.Parent = panel
status.BackgroundTransparency = 1
status.Position = UDim2.new(0, 14, 0, 280)
status.Size = UDim2.new(0, 525, 0, 16)
status.ZIndex = 36
status.Font = Enum.Font.SourceSans
status.Text = "idle"
status.TextColor3 = Color3.fromRGB(127, 143, 166)
status.TextSize = 12
status.TextXAlignment = Enum.TextXAlignment.Left
local close = Instance.new("TextButton")
close.Name = "ClosureSpyClose"
close.Parent = panel
close.BackgroundColor3 = Color3.fromRGB(53, 59, 72)
close.BorderSizePixel = 0
close.Position = UDim2.new(0, 499, 0, 8)
close.Size = UDim2.new(0, 40, 0, 22)
close.ZIndex = 36
close.Font = Enum.Font.SourceSans
close.Text = "X"
close.TextColor3 = Color3.fromRGB(250, 251, 255)
close.TextSize = 14
close.MouseButton1Click:Connect(function()
	panel.Visible = false
end)
return { panel = panel, search = search, list = list, status = status }
end
local ClosureSpyUI = tstate.visBuildClosureSpy()
tstate.visClosureSpy = ClosureSpyUI

-- [FIX DS-CLOSURESPY] wiring: tombol row + scan getgc()
tstate.visWireClosureSpy = function()
local btn = InfoButtonsScroll:FindFirstChild("ClosureBtn")
if not btn then return end
local panel = tstate.visClosureSpy.panel
local search = tstate.visClosureSpy.search
local list = tstate.visClosureSpy.list
local status = tstate.visClosureSpy.status

local function scanClosures(filter)
	filter = tostring(filter or ""):lower()
	-- [FIX U3-CLOSURE D] rescan: hapus baris closure (TextButton) DAN sisa
	-- panel detail (TextLabel) — detail lama tidak lagi tertinggal.
	for _, c in list:GetChildren() do
		if (c:IsA("TextButton") or c:IsA("TextLabel")) and c.Name == "CSRow" then
			c:Destroy()
		end
	end
	local n = 4
	local count = 0
	local gcf = getgc or (debug and debug.getgc)
	if type(gcf) ~= "function" then
		status.Text = "getgc not available on this executor"
		list.CanvasSize = UDim2.new(0, 0, 0, 192)
		return
	end
	local okGC, gctab = pcall(gcf, false)
	if not okGC or type(gctab) ~= "table" then
		status.Text = "getgc() failed: " .. tostring(gctab)
		return
	end
	local maxRows = 200
	for i = 1, #gctab do
		local value = gctab[i]
		if type(value) == "function" then
			local okI, info
			local dbg = debug
			local getInfo = (dbg and (dbg.info or dbg.getinfo)) or getinfo
			if type(getInfo) ~= "function" then
				-- [FIX U2-CLOSURE #9] bedakan: API tidak tersedia vs gagal.
				info = nil
			else
				-- [FIX U2-CLOSURE #9] debug.info Luau return TUPLE (f,n,s,l):
				-- mapping harus f=func n=name s=source l=line — BUKAN
				-- {source=info} (mapping lama salah semua field).
				local a, b, c, d
				okI, a, b, c, d = pcall(getInfo, value, "fnsl")
				if okI then
					if type(a) == "table" then
						info = a
					else
						info = { func = a, name = b, source = c, short_src = c, currentline = d }
					end
				end
			end
			-- [FIX U3-CLOSURE D] unavailable vs failed dibedakan jelas.
			local src = (okI and info and (info.source or info.short_src)) or (okI and "?")
				or (type(getInfo) == "function" and "(debug API failed)" or "(debug API not available)")
			local nm = (okI and info and type(info.name) == "string" and info.name ~= "" and info.name) or "anonymous"
			local label = tostring(nm) .. "  @  " .. tostring(src)
			if filter == "" or label:lower():find(filter, 1, true) then
				local row = Instance.new("TextButton")
				row.Name = "CSRow"
				row.BackgroundColor3 = Color3.fromRGB(24, 30, 39)
				row.BorderSizePixel = 0
				row.Position = UDim2.new(0, 4, 0, n)
				row.Size = UDim2.new(0, 517, 0, 22)
				row.ZIndex = 37
				row.Font = Enum.Font.SourceSans
				row.Text = "  " .. label
				row.TextColor3 = Color3.fromRGB(250, 251, 255)
				row.TextSize = 13
				row.TextXAlignment = Enum.TextXAlignment.Left
				row.Parent = list
				local f = value
				row.MouseButton1Click:Connect(function()
					-- [FIX U3-CLOSURE D] tampil DETAIL upvalue/constant + status
					-- per-API. Pesan status TIDAK dimasukkan ke tabel data
					-- (jumlah murni data nyata); getupvalues bulk didukung
					-- sebagai jalur utama, debug.getupvalue loop sbg fallback.
					local function detailRow(y, text, color)
						local r = Instance.new("TextLabel")
						r.Name = "CSRow"
						r.BackgroundTransparency = 1
						r.Position = UDim2.new(0, 4, 0, y)
						r.Size = UDim2.new(0, 517, 0, 17)
						r.ZIndex = 37
						r.Font = Enum.Font.SourceSans
						r.Text = text
						r.TextColor3 = color or Color3.fromRGB(250, 251, 255)
						r.TextSize = 12
						r.TextXAlignment = Enum.TextXAlignment.Left
						r.Parent = list
						return 19
					end
					local ups = {}
					local upvNote = nil
					local bulkUpv = getupvalues
					local getUpv = (dbg and dbg.getupvalue) or getupvalue
					if type(bulkUpv) == "function" then
						local okB, map = pcall(bulkUpv, f)
						if okB and type(map) == "table" then
							for k, v in pairs(map) do
								if k ~= "env" and k ~= "_ENV" then
									ups[#ups + 1] = tostring(k) .. " = " .. tostring(v)
								end
								if #ups >= 30 then
									break
								end
							end
							if #ups == 0 then
								upvNote = "// upvalues: captured — none (empty)"
							end
						else
							upvNote = "// getupvalues call failed: " .. tostring(map)
						end
					elseif type(getUpv) == "function" then
						for j = 1, 60 do
							local okU, un, uv = pcall(getUpv, f, j)
							if okU and un then
								ups[#ups + 1] = tostring(un) .. " = " .. tostring(uv)
							else
								break
							end
						end
						if #ups == 0 then
							upvNote = "// upvalues: captured — none (empty)"
						end
					else
						upvNote = "// upvalue API not available on this executor"
					end
					local cons = {}
					local consNote = nil
					if type(getconstants) ~= "function" then
						consNote = "// constant API not available on this executor"
					else
						local okC, cl = pcall(getconstants, f)
						if okC and type(cl) == "table" then
							for j = 1, math.min(#cl, 30) do
								cons[#cons + 1] = tostring(cl[j])
							end
							if #cons == 0 then
								consNote = "// constants: captured — none (empty)"
							end
						else
							consNote = "// getconstants call failed: " .. tostring(cl)
						end
					end
					local protoCount = "API n/a"
					if type(getprotos) == "function" then
						local okP, protos = pcall(getprotos, f)
						protoCount = (okP and type(protos) == "table") and tostring(#protos) or ("failed: " .. tostring(protos))
					end
					-- [FIX U3-CLOSURE D] render detail (clear baris lama dulu);
					-- note status dirender TERPISAH dari data — jumlah data
					-- murni hasil capture nyata.
					for _, c2 in list:GetChildren() do
						if (c2:IsA("TextButton") or c2:IsA("TextLabel")) and c2.Name == "CSRow" then
							c2:Destroy()
						end
					end
					local y = 4
					y = detailRow(y, "// upvalues (" .. tostring(#ups) .. "):") + 1
					for i2 = 1, math.min(#ups, 30) do
						local t2 = ups[i2]
						if #t2 > 90 then t2 = t2:sub(1, 87) .. "..." end
						y = detailRow(y, "  [" .. i2 .. "] " .. t2)
					end
					if #ups > 30 then
						y = detailRow(y, "  ... " .. tostring(#ups - 30) .. " more") + 1
					end
					if upvNote then
						y = detailRow(y, upvNote, Color3.fromRGB(127, 143, 166)) + 1
					end
					y = detailRow(y, "// constants (" .. tostring(#cons) .. "):") + 1
					for i2 = 1, math.min(#cons, 30) do
						local t2 = cons[i2]
						if #t2 > 90 then t2 = t2:sub(1, 87) .. "..." end
						y = detailRow(y, "  [" .. i2 .. "] " .. t2)
					end
					if #cons > 30 then
						y = detailRow(y, "  ... " .. tostring(#cons - 30) .. " more") + 1
					end
					if consNote then
						y = detailRow(y, consNote, Color3.fromRGB(127, 143, 166)) + 1
					end
					y = detailRow(y, "// protos: " .. protoCount) + 1
					list.CanvasSize = UDim2.new(0, 0, 0, math.max(y + 8, 192))
					status.Text = "detail: " .. tostring(#ups) .. " upv, "
						.. tostring(#cons) .. " cons — see list"
				end)
				local rc = Instance.new("UICorner")
				rc.CornerRadius = UDim.new(0, 4)
				rc.Parent = row
				n = n + 26
				count = count + 1
				if count >= maxRows then break end
			end
		end
		if n > 4000 then break end
	end
	list.CanvasSize = UDim2.new(0, 0, 0, math.max(n, 192))
	status.Text = "scanned " .. tostring(count) .. " closures"
end

btn.MouseButton1Click:Connect(function()
	panel.Visible = not panel.Visible
	if panel.Visible then
		scanClosures(search.Text)
	end
end)
search.FocusLost:Connect(function(enter)
	if enter then
		scanClosures(search.Text)
	end
end)
end
tstate.visWireClosureSpy()

-- ============================================================
-- [FIX DS-SCRIPTSCAN] + [FIX DS-CLOSURESPY] tombol fitur row 286
-- (function-scope: tidak menambah local main-chunk)
-- ============================================================
tstate.visBuildFeatBtns = function()
local scanBtn = Instance.new("TextButton")
scanBtn.Name = "ScriptScanBtn"
scanBtn.Parent = InfoButtonsScroll
scanBtn.BackgroundColor3 = colorSettings.MainButtons.BackgroundColor
scanBtn.BorderColor3 = colorSettings.MainButtons.BorderColor
scanBtn.Position = UDim2.new(0, 10, 0, 286)
scanBtn.Size = UDim2.new(0, 248, 0, 22)
scanBtn.ZIndex = 15
scanBtn.Font = Enum.Font.SourceSans
scanBtn.Text = "Script Scanner"
scanBtn.TextColor3 = Color3.fromRGB(250, 251, 255)
scanBtn.TextSize = 14
local spyBtn = Instance.new("TextButton")
spyBtn.Name = "ClosureBtn"
spyBtn.Parent = InfoButtonsScroll
spyBtn.BackgroundColor3 = colorSettings.MainButtons.BackgroundColor
spyBtn.BorderColor3 = colorSettings.MainButtons.BorderColor
spyBtn.Position = UDim2.new(0, 267, 0, 286)
spyBtn.Size = UDim2.new(0, 248, 0, 22)
spyBtn.ZIndex = 15
spyBtn.Font = Enum.Font.SourceSans
spyBtn.Text = "Closure Spy"
spyBtn.TextColor3 = Color3.fromRGB(250, 251, 255)
spyBtn.TextSize = 14
end
tstate.visBuildFeatBtns()

-- [ARCH-GUI-VISUAL] Gemini-inspired visual/layout pass.
-- Only GUI instances, styling, and presentation geometry are changed here.
-- Remote capture, hook, logging, and data-processing code are not modified.
do
	local Theme = {
		Bg = Color3.fromRGB(22, 27, 34),
		Header = Color3.fromRGB(28, 34, 43),
		Surface = Color3.fromRGB(33, 40, 50),
		SurfaceAlt = Color3.fromRGB(16, 20, 26),
		Border = Color3.fromRGB(52, 61, 74),
		Accent = Color3.fromRGB(0, 209, 178),
		Text = Color3.fromRGB(235, 240, 245),
		TextDim = Color3.fromRGB(139, 148, 158),
		Red = Color3.fromRGB(232, 65, 80),
		RedBg = Color3.fromRGB(58, 28, 36),
	}

	local function addCorner(gui, radius)
		if gui and gui:IsA("GuiObject") and not gui:FindFirstChildOfClass("UICorner") then
			local c = Instance.new("UICorner")
			c.CornerRadius = UDim.new(0, radius or 6)
			c.Parent = gui
		end
	end

	local function addStroke(gui, color, thickness)
		if gui and gui:IsA("GuiObject") and not gui:FindFirstChildOfClass("UIStroke") then
			local st = Instance.new("UIStroke")
			st.Color = color or Theme.Border
			st.Thickness = thickness or 1
			st.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
			st.Parent = gui
		end
	end

	local function setPanel(panel, pos, size, accent)
		if not panel then return end
		panel.Position = pos
		panel.Size = size
		panel.BackgroundColor3 = Theme.SurfaceAlt
		panel.BorderSizePixel = 0
		addCorner(panel, 8)
		addStroke(panel, accent and Theme.Accent or Theme.Border, 1)
	end

	-- Main shell and title bar.
	mainFrame.Position = UDim2.new(0.5, -380, 0.5, -207)
	mainFrame.Size = UDim2.new(0, 760, 0, 415)
	mainFrame.BackgroundColor3 = Theme.Bg
	mainFrame.BorderSizePixel = 0
	mainFrame.ClipsDescendants = true
	mainFrame.Active = true
	mainFrame.Draggable = true
	addCorner(mainFrame, 10)
	addStroke(mainFrame, Theme.Border, 1)

	Header.Parent = mainFrame
	Header.Position = UDim2.new(0, 0, 0, 0)
	Header.Size = UDim2.new(1, 0, 0, 40)
	Header.BackgroundColor3 = Theme.Header
	Header.BorderSizePixel = 0
	Header.ZIndex = 50
	Header.Active = true
	addCorner(Header, 10)

	HeaderShading.Position = UDim2.new(0, 0, 1, -1)
	HeaderShading.Size = UDim2.new(1, 0, 0, 1)
	HeaderShading.BackgroundColor3 = Theme.Border
	HeaderShading.BorderSizePixel = 0
	HeaderShading.ZIndex = 51

	ImageButton.Parent = Header
	ImageButton.Position = UDim2.new(0, 14, 0.5, -9)
	ImageButton.Size = UDim2.new(0, 18, 0, 18)
	ImageButton.ImageColor3 = Color3.fromRGB(76, 209, 55)
	ImageButton.ZIndex = 52

	HeaderTextLabel.Parent = Header
	HeaderTextLabel.Position = UDim2.new(0, 40, 0, 0)
	HeaderTextLabel.Size = UDim2.new(0, 150, 0, 40)
	HeaderTextLabel.BackgroundTransparency = 1
	HeaderTextLabel.Font = Enum.Font.GothamBold
	HeaderTextLabel.Text = "ARCHELON SPY"
	HeaderTextLabel.TextColor3 = Theme.Text
	HeaderTextLabel.TextSize = 18
	HeaderTextLabel.TextXAlignment = Enum.TextXAlignment.Left
	HeaderTextLabel.ZIndex = 52

	local keyBadge = Instance.new("TextLabel")
	keyBadge.Name = "KeybindBadge"
	keyBadge.Parent = Header
	keyBadge.Size = UDim2.new(0, 26, 0, 22)
	keyBadge.Position = UDim2.new(0, 194, 0.5, -11)
	keyBadge.BackgroundColor3 = Theme.Surface
	keyBadge.BorderSizePixel = 0
	keyBadge.Font = Enum.Font.Code
	keyBadge.Text = tostring(settings.Keybind or "P")
	keyBadge.TextColor3 = Theme.Text
	keyBadge.TextSize = 12
	keyBadge.ZIndex = 52
	addCorner(keyBadge, 5)
	addStroke(keyBadge, Theme.Border, 1)

	Minimize.Parent = Header
	Minimize.Position = UDim2.new(1, -66, 0.5, -13)
	Minimize.Size = UDim2.new(0, 26, 0, 26)
	Minimize.BackgroundColor3 = Theme.Surface
	Minimize.BorderSizePixel = 0
	Minimize.Text = "-"
	Minimize.TextColor3 = Theme.Text
	Minimize.Font = Enum.Font.GothamBold
	Minimize.TextSize = 18
	Minimize.ZIndex = 52
	addCorner(Minimize, 6)

	CloseInfoFrame.Parent = Header
	CloseInfoFrame.Position = UDim2.new(1, -36, 0.5, -13)
	CloseInfoFrame.Size = UDim2.new(0, 26, 0, 26)
	CloseInfoFrame.BackgroundColor3 = Theme.Surface
	CloseInfoFrame.BorderSizePixel = 0
	CloseInfoFrame.Text = "X"
	CloseInfoFrame.TextColor3 = Theme.Text
	CloseInfoFrame.Font = Enum.Font.GothamBold
	CloseInfoFrame.TextSize = 14
	CloseInfoFrame.ZIndex = 52
	addCorner(CloseInfoFrame, 6)

	OpenInfoFrame.Parent = Header
	OpenInfoFrame.Visible = true
	OpenInfoFrame.Position = UDim2.new(0, 230, 0.5, -11)
	OpenInfoFrame.Size = UDim2.new(0, 22, 0, 22)
	OpenInfoFrame.BackgroundColor3 = Theme.Surface
	OpenInfoFrame.BorderSizePixel = 0
	OpenInfoFrame.TextColor3 = Theme.TextDim
	OpenInfoFrame.Font = Enum.Font.GothamBold
	OpenInfoFrame.TextSize = 13
	OpenInfoFrame.ZIndex = 52
	addCorner(OpenInfoFrame, 5)
	addStroke(OpenInfoFrame, Theme.Border, 1)

	-- Two-column body: remote list on the left, selected-remote details on the right.
	RemoteScrollFrame.Parent = mainFrame
	RemoteScrollFrame.Position = UDim2.new(0, 0, 0, 40)
	RemoteScrollFrame.Size = UDim2.new(0, 285, 0, 375)
	RemoteScrollFrame.BackgroundColor3 = Theme.SurfaceAlt
	RemoteScrollFrame.BorderSizePixel = 0
	RemoteScrollFrame.ScrollBarThickness = 5
	RemoteScrollFrame.ScrollBarImageColor3 = Theme.Border
	RemoteScrollFrame.VerticalScrollBarPosition = Enum.VerticalScrollBarPosition.Right

	RemoteButton.Size = UDim2.new(0, 263, 0, 30)
	RemoteButton.BackgroundColor3 = Theme.Surface
	RemoteButton.BorderSizePixel = 0
	RemoteButton.Font = Enum.Font.GothamMedium
	RemoteButton.TextColor3 = Theme.Text
	RemoteButton.TextSize = 12
	RemoteButton.AutoButtonColor = true
	addCorner(RemoteButton, 6)
	addStroke(RemoteButton, Theme.Border, 1)

	RemoteIcon.Position = UDim2.new(0, 7, 0.5, -7)
	RemoteIcon.Size = UDim2.new(0, 14, 0, 14)
	Number.Position = UDim2.new(0, 27, 0.5, -8)
	Number.Size = UDim2.new(0, 18, 0, 16)
	Number.BackgroundTransparency = 1
	Number.Font = Enum.Font.Code
	Number.TextColor3 = Theme.Accent
	Number.TextSize = 11
	RemoteName.Position = UDim2.new(0, 49, 0, 0)
	RemoteName.Size = UDim2.new(1, -82, 1, 0)
	RemoteName.Font = Enum.Font.GothamMedium
	RemoteName.TextColor3 = Theme.Text
	RemoteName.TextSize = 12
	ExpandButton.Position = UDim2.new(1, -27, 0.5, -11)
	ExpandButton.Size = UDim2.new(0, 22, 0, 22)
	ExpandButton.BackgroundColor3 = Theme.SurfaceAlt
	ExpandButton.BorderSizePixel = 0
	ExpandButton.Font = Enum.Font.GothamBold
	ExpandButton.TextColor3 = Theme.Text
	ExpandButton.TextSize = 14
	addCorner(ExpandButton, 5)

	FrameDivider.Parent = mainFrame
	FrameDivider.Position = UDim2.new(0, 285, 0, 40)
	FrameDivider.Size = UDim2.new(0, 1, 0, 375)
	FrameDivider.BackgroundColor3 = Theme.Border
	FrameDivider.BorderSizePixel = 0
	FrameDivider.ZIndex = 12

	InfoFrame.Parent = mainFrame
	InfoFrame.Position = UDim2.new(0, 286, 0, 40)
	InfoFrame.Size = UDim2.new(0, 474, 0, 375)
	InfoFrame.BackgroundColor3 = Theme.Bg
	InfoFrame.BorderSizePixel = 0
	InfoFrame.Visible = true
	InfoFrame.ZIndex = 6

	InfoFrameHeader.Visible = false
	InfoTitleShading.Visible = false
	InfoFrameHeader.Size = UDim2.new(0, 474, 0, 30)
	InfoFrameHeader.BackgroundColor3 = Theme.Header
	InfoFrameHeader.BorderSizePixel = 0
	InfoTitleShading.Size = UDim2.new(0, 474, 0, 30)
	InfoTitleShading.BackgroundColor3 = Theme.Header
	InfoTitleShading.BorderSizePixel = 0
	InfoHeaderText.Position = UDim2.new(0, 14, 0, 0)
	InfoHeaderText.Size = UDim2.new(0, 446, 0, 30)
	InfoHeaderText.BackgroundTransparency = 1
	InfoHeaderText.Font = Enum.Font.GothamBold
	InfoHeaderText.Text = "Info: Select a remote"
	InfoHeaderText.TextColor3 = Theme.Text
	InfoHeaderText.TextSize = 15
	InfoHeaderText.TextXAlignment = Enum.TextXAlignment.Left

	CodeFrame.Position = UDim2.new(0, 14, 0, 43)
	CodeFrame.Size = UDim2.new(0, 446, 0, 154)
	CodeFrame.BackgroundColor3 = Theme.SurfaceAlt
	CodeFrame.BorderSizePixel = 0
	CodeFrame.ScrollBarThickness = 5
	CodeFrame.ScrollBarImageColor3 = Theme.Border
	addCorner(CodeFrame, 8)
	addStroke(CodeFrame, Theme.Border, 1)
	Code.Position = UDim2.new(0, 8, 0, 6)
	Code.Size = UDim2.new(0, 430, 0, 138)
	Code.BackgroundTransparency = 1
	Code.Font = Enum.Font.Code
	Code.TextColor3 = Theme.Text
	Code.TextSize = 13

	InfoButtonsScroll.Position = UDim2.new(0, 14, 0, 205)
	InfoButtonsScroll.Size = UDim2.new(0, 446, 0, 117)
	InfoButtonsScroll.BackgroundTransparency = 1
	InfoButtonsScroll.BorderSizePixel = 0
	InfoButtonsScroll.ScrollBarThickness = 5
	InfoButtonsScroll.ScrollBarImageColor3 = Theme.Border
	CallsScroll.Position = InfoButtonsScroll.Position
	CallsScroll.Size = InfoButtonsScroll.Size
	CallsScroll.BackgroundColor3 = Theme.SurfaceAlt
	CallsScroll.BorderSizePixel = 0
	CallsScroll.ScrollBarThickness = 5
	CallsScroll.ScrollBarImageColor3 = Theme.Border
	CallButton.Size = UDim2.new(0, 505, 0, 28)
	CallButton.BackgroundColor3 = Theme.Surface
	CallButton.BorderSizePixel = 0
	CallButton.Font = Enum.Font.GothamMedium
	CallButton.TextColor3 = Theme.Text
	CallButton.TextSize = 12
	addCorner(CallButton, 6)
	addStroke(CallButton, Theme.Border, 1)

	if tstate.visMoreBtnsHint then
		tstate.visMoreBtnsHint.Position = UDim2.new(0, 14, 0, 324)
		tstate.visMoreBtnsHint.Size = UDim2.new(0, 525, 0, 14)
		tstate.visMoreBtnsHint.TextColor3 = Theme.TextDim
		tstate.visMoreBtnsHint.Font = Enum.Font.Gotham
	end

	-- All existing auxiliary panels stay attached to the detail column.
	-- Their child offsets are scaled to fit the narrower right-hand column.
	local function fitPanel(panel, accent)
		if not panel then return end
		local sx = 474 / 553
		setPanel(panel, UDim2.new(0, 286, 0, 40), UDim2.new(0, 474, 0, 375), accent)
		for _, child in ipairs(panel:GetDescendants()) do
			if child:IsA("GuiObject") then
				local pos, size = child.Position, child.Size
				child.Position = UDim2.new(pos.X.Scale, math.floor(pos.X.Offset * sx + 0.5), pos.Y.Scale, pos.Y.Offset)
				child.Size = UDim2.new(size.X.Scale, math.floor(size.X.Offset * sx + 0.5), size.Y.Scale, size.Y.Offset)
			end
		end
	end
	fitPanel(ConditionsFrame, false)
	fitPanel(tstate.visMCPPanel, false)
	fitPanel(tstate.visScriptPanel, false)
	fitPanel(mainFrame:FindFirstChild("ScriptScanPanel"), false)
	fitPanel(mainFrame:FindFirstChild("ClosureSpyPanel"), false)
	fitPanel(Deep.DeepTraceFrame, true)

	-- Give the selected-remote content a matching inner width.
	local innerWidth = 446
	CodeFrame.Size = UDim2.new(0, innerWidth, 0, 154)
	Code.Size = UDim2.new(0, innerWidth - 16, 0, 138)
	CodeFrame.CanvasSize = UDim2.new(0, innerWidth, 0, 154)
	InfoButtonsScroll.Size = UDim2.new(0, innerWidth, 0, 117)
	CallsScroll.Size = InfoButtonsScroll.Size
	CallButton.Size = UDim2.new(0, innerWidth - 20, 0, 28)
	if tstate.visMoreBtnsHint then
		tstate.visMoreBtnsHint.Visible = false
	end
	-- Footer controls keep their original callbacks while moving out of the scroll area.
	PathModeBtn.Parent = InfoFrame
	PathModeBtn.Position = UDim2.new(0, 12, 0, 344)
	PathModeBtn.Size = UDim2.new(0, 150, 0, 20)
	PathModeBtn.BackgroundTransparency = 1
	PathModeBtn.TextColor3 = Theme.TextDim
	PathModeBtn.TextXAlignment = Enum.TextXAlignment.Left
	ClientEventToggle.Parent = InfoFrame
	ClientEventToggle.Position = UDim2.new(1, -146, 0, 344)
	ClientEventToggle.Size = UDim2.new(0, 134, 0, 20)
	ClientEventToggle.BackgroundTransparency = 1
	ClientEventToggle.TextColor3 = Theme.TextDim
	ClientEventToggle.TextXAlignment = Enum.TextXAlignment.Right
	local footerDivider = Instance.new("Frame")
	footerDivider.Name = "VisualFooterDivider"
	footerDivider.Parent = InfoFrame
	footerDivider.Position = UDim2.new(0, 14, 0, 340)
	footerDivider.Size = UDim2.new(0, innerWidth, 0, 1)
	footerDivider.BackgroundColor3 = Theme.Border
	footerDivider.BorderSizePixel = 0
	footerDivider.ZIndex = 14
	Deep.DeepBtn.Parent = InfoFrame
	Deep.DeepBtn.Position = UDim2.new(0, 12, 0, 320)
	Deep.DeepBtn.Size = UDim2.new(0, 260, 0, 20)
	Deep.DeepBtn.BackgroundTransparency = 1
	Deep.DeepBtn.TextColor3 = Theme.Accent
	Deep.DeepBtn.TextXAlignment = Enum.TextXAlignment.Left

	-- Fit every remaining existing button/input horizontally while keeping its row and callback.
	local sx = innerWidth / 525
	for _, child in ipairs(InfoButtonsScroll:GetChildren()) do
		if child:IsA("GuiObject") and child ~= PathModeBtn and child ~= ClientEventToggle and child ~= Deep.DeepBtn then
			local pos, size = child.Position, child.Size
			child.Position = UDim2.new(pos.X.Scale, math.floor(pos.X.Offset * sx + 0.5), pos.Y.Scale, pos.Y.Offset)
			child.Size = UDim2.new(size.X.Scale, math.floor(size.X.Offset * sx + 0.5), size.Y.Scale, size.Y.Offset)
		end
	end

	-- Deep Trace content uses the full inner width and extra vertical room.
	if Deep.DeepListScroll then
		Deep.DeepListScroll.Size = UDim2.new(0, innerWidth, 0, 240)
		Deep.DeepListScroll.BackgroundColor3 = Theme.SurfaceAlt
		Deep.DeepListScroll.ScrollBarImageColor3 = Theme.Accent
	end
	if Deep.DeepStatus then
		Deep.DeepStatus.Position = UDim2.new(0, 12, 0, 340)
		Deep.DeepStatus.Size = UDim2.new(0, innerWidth, 0, 20)
		Deep.DeepStatus.TextColor3 = Theme.Accent
	end

	-- Centre independent windows and apply the same visual language.
	BrowserHeader.Position = UDim2.new(0.5, -115, 0.5, -160)
	BrowseExecFrame.Position = UDim2.new(0.5, -115, 0.5, -85)
	for _, panel in ipairs({BrowserHeader, BrowseExecFrame}) do
		panel.BackgroundColor3 = Theme.SurfaceAlt
		panel.BorderSizePixel = 0
		addCorner(panel, 8)
		addStroke(panel, Theme.Accent, 1)
	end

	-- Restyle existing controls only; no new action controls or handlers are added.
	for _, obj in ipairs(ArchelonSpyGUI:GetDescendants()) do
		if obj:IsA("ScrollingFrame") then
			obj.BorderSizePixel = 0
			obj.ScrollBarThickness = math.min(obj.ScrollBarThickness, 5)
			obj.ScrollBarImageColor3 = Theme.Border
			if obj ~= RemoteScrollFrame and obj ~= InfoButtonsScroll then
				obj.BackgroundColor3 = Theme.SurfaceAlt
			end
			addCorner(obj, 7)
		elseif obj:IsA("TextButton") then
			obj.BorderSizePixel = 0
			obj.Font = Enum.Font.GothamMedium
			obj.TextColor3 = Theme.Text
			obj.AutoButtonColor = true
			if obj.Name == "Block Remote" then
				obj.BackgroundColor3 = Theme.RedBg
				obj.TextColor3 = Theme.Red
			elseif obj.Name == "CloseInfoFrame" or obj.Name == "CloseInfoFrame2" or obj.Name == "BrowseExecClose" or obj.Name == "CondClose" or obj.Name == "DeepClose" or obj.Name == "MCPClose" or obj.Name == "ScriptInfoClose" or obj.Name == "ClosureSpyClose" then
				obj.BackgroundColor3 = Theme.Header
			else
				obj.BackgroundColor3 = Theme.Surface
			end
			addCorner(obj, 6)
			addStroke(obj, Theme.Border, 1)
		elseif obj:IsA("TextBox") then
			obj.BorderSizePixel = 0
			obj.BackgroundColor3 = Theme.Surface
			obj.TextColor3 = Theme.Text
			obj.Font = (obj.Name == "Code" or obj.Name == "BrowseExecArgsBox") and Enum.Font.Code or Enum.Font.Gotham
			obj.TextSize = math.min(obj.TextSize, 14)
			addCorner(obj, 6)
			addStroke(obj, Theme.Border, 1)
		elseif obj:IsA("TextLabel") then
			if obj.Font ~= Enum.Font.Code then
				obj.Font = Enum.Font.Gotham
			end
		end
	end

	if tstate.visMCPBadge then
		tstate.visMCPBadge.ZIndex = 52
		tstate.visMCPBadge.Position = UDim2.new(0, 265, 0.5, -10)
	end

	-- Reapply footer states after the generic button theme pass.
	PathModeBtn.BackgroundTransparency = 1
	PathModeBtn.TextColor3 = Theme.TextDim
	PathModeBtn.TextSize = 11
	ClientEventToggle.BackgroundTransparency = 1
	ClientEventToggle.TextColor3 = Theme.TextDim
	ClientEventToggle.TextSize = 11
	Deep.DeepBtn.BackgroundTransparency = 1
	Deep.DeepBtn.TextColor3 = Theme.Accent
	Deep.DeepBtn.TextSize = 12

	-- Reapply the primary hierarchy colors after generic child styling.
	mainFrame.BackgroundColor3 = Theme.Bg
	Header.BackgroundColor3 = Theme.Header
	RemoteScrollFrame.BackgroundColor3 = Theme.SurfaceAlt
	InfoFrame.BackgroundColor3 = Theme.Bg
	CodeFrame.BackgroundColor3 = Theme.SurfaceAlt
	InfoButtonsScroll.BackgroundTransparency = 1
	InfoButtonsScroll.BackgroundColor3 = Theme.Bg
	InfoHeaderText.TextColor3 = Theme.Text
	local deepTitle = Deep.DeepTraceFrame and Deep.DeepTraceFrame:FindFirstChild("DeepTitle")
	if deepTitle then deepTitle.TextColor3 = Theme.Accent end
	if Deep.DeepSubtitle then Deep.DeepSubtitle.TextColor3 = Theme.TextDim end
	if Deep.DeepStatus then Deep.DeepStatus.TextColor3 = Theme.Accent end
end

pcall(installArchelonSpyMCP)
pcall(runAdonisBypass)
