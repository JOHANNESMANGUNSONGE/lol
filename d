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
	-- [FIX-SRV] ServiceResolver kini OPSIONAL: HttpGet dibungkus pcall; bila
	-- gagal (situs down / offline / request diblokir executor), dipakai
	-- fallback lokal (__lt.cs / __lt.cm / __lt.gs) sehingga script tetap load.
	local function fallbackResolver()
		local gs = function(name)
			return game:GetService(name);
		end;
		return {
			cs = function(name, clonerefFn)
				local okSvc, svc = pcall(gs, name);
				if not okSvc or typeof(svc) ~= "Instance" then
					return nil;
				end;
				if type(clonerefFn) == "function" then
					local okRef, ref = pcall(clonerefFn, svc);
					if okRef then
						return ref;
					end;
				end;
				return svc;
			end,
			cm = function(name, method, ...)
				local okSvc, svc = pcall(gs, name);
				if not okSvc or typeof(svc) ~= "Instance" then
					return nil;
				end;
				local m = svc[method];
				if type(m) ~= "function" then
					return nil;
				end;
				return m(svc, ...);
			end,
			gs = gs,
		};
	end;
	local loaded;
	local loader = loadstring or load;
	local okSource, source = pcall(function()
		return game:HttpGet("https://ltseverydayyou.gitlab.io/ServiceResolver.luau");
	end);
	if okSource and type(source) == "string" and source ~= "" and type(loader) == "function" then
		local okChunk, chunk = pcall(loader, source, "@ServiceResolver.luau");
		if okChunk and type(chunk) == "function" then
			local okRun, result = pcall(chunk);
			if okRun and type(result) == "table" and type(result.cs) == "function" and type(result.gs) == "function" then
				loaded = result;
			end;
		end;
	end;
	if type(loaded) ~= "table" then
		loaded = fallbackResolver();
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
-- [FIX AD-5] primary key generik G._h — game yang scan getgenv() tidak
-- lagi melihat nama spy obvious sebagai key utama. __aspy tetap alias
-- (console access lama tetap jalan).
-- Opt-in maksimal (stealth): set getgenv().hideObviousGenvKeys = true
-- SEBELUM execute -> alias __aspy dihapus + bridge global ARCHELONSPY_*
-- di-skip; akses console: getgenv()._h.api / getgenv()._a.
-- Flag netral di getgenv ikut dibersihkan setelah dibaca.
if rawget(G, "_h") == nil then
	G._h = rawget(G, "__aspy") or {};
end
local tstate = G._h;
if rawget(G, "hideObviousGenvKeys") == true then
	tstate.hideObviousGenvKeys = true;
end
if tstate.hideObviousGenvKeys == true then
	if rawget(G, "hideObviousGenvKeys") ~= nil then
		G.hideObviousGenvKeys = nil;
	end
	if rawget(G, "__aspy") ~= nil then
		G.__aspy = nil;
	end
else
	G.__aspy = G._h; -- alias compat
end
-- [FIX AD-2] cache getnamecallmethod SEKALI (first-capture-wins): bila
-- game mengganti global getnamecallmethod SETELAH kita load, namecall
-- replacement tetap memanggil original via tstate._gncm.
if type(tstate._gncm) ~= "function" and type(getnamecallmethod) == "function" then
	tstate._gncm = getnamecallmethod;
end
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
-- [FIX U4-UPVSAFE] return status triplet (n, v, state): "ok" |
-- "failed" | "unavailable". Sebelumnya nil dikembalikan baik saat
-- tidak ada upvalue berikutnya maupun saat panggilan API gagal —
-- kegagalan API disalahartikan sebagai hasil kosong.
	local dbg = debug
	local getUpv = (dbg and dbg.getupvalue) or getupvalue
	if type(getUpv) ~= "function" then
		return nil, nil, "unavailable"
	end
	local ok, n, v = pcall(getUpv, f, i)
	if not ok then
		return nil, nil, "failed"
	end
	return n, v, "ok"
end
-- [DEEP-FRAMES] stack TERSTRUKTUR per-frame: array {func, name, source,
-- line, level} — bisa di-render frame-by-frame & di-query, melengkapi
-- ctx.stack (string traceback). Frame internal spy tampil jujur di level
-- rendah; penomoran relatif terhadap struktur panggilan pcall di sini.
local function captureStackFrames(maxFrames)
	local dbg = debug
	local infoFn = (dbg and (dbg.info or dbg.getinfo)) or getinfo
	if type(infoFn) ~= "function" then
		return nil
	end
	-- [DEEP-FRAMES+] klasifikasi frame internal vs user: frame script spy
	-- sendiri (env.script == selfScript), frame TANPA script di env (wrapper
	-- executor / loadstring — biasanya bukan kode game), atau source yang
	-- menyebut ArchelonSpy/__namecall. Dipakai UI (grey-out) dan
	-- caller-finding (presisi).
	local selfScript = rawget(getfenv and getfenv(2) or {}, "script")
	local frames = {}
	for level = 2, (maxFrames or 30) + 2 do
		local ok, a, b, c, d = pcall(infoFn, level, "fnsl")
		if not ok then
			break
		end
		local f, n, s, l
		if type(a) == "table" then
			f, n, s, l = a.func, a.name, a.short_src or a.source, a.currentline
		else
			f, n, s, l = a, b, c, d
		end
		if not f and not s then
			break
		end
		-- [DEEP-FRAMES+] internal = true default (frame C/non-function);
		-- frame Lua dicek env-nya (lihat komentar header fungsi).
		local isInternal = true
		if type(f) == "function" then
			local srcName = tostring(s or "")
			if srcName:find("ArchelonSpy", 1, true) or srcName:find("__namecall", 1, true) then
				isInternal = true
			else
				local okE, e = pcall(getfenv, f)
				if okE and type(e) == "table" then
					local fsc = rawget(e, "script") or nil
					isInternal = (fsc == nil) or (fsc == selfScript)
				end
			end
		end
		frames[#frames + 1] = {
			func = f,
			name = (n and n ~= "") and n or "?",
			source = s or "?",
			line = l or -1,
			level = level,
			internal = isInternal,
		}
	end
	return frames
end
-- [DEEP-CONS] getconstants(fn) hanya memberi konstanta LEVEL ATAS fungsi itu.
-- Rekursi getprotos (visited-set mencegah loop proto; batas depth 4 & total
-- 200) ikut membaca konstanta closure di dalamnya.
-- [FIX CONS-PROPAGATE] status jujur — return kini (array, ok, truncated):
--   ok        = false bila getconstants GAGAL pada root ATAU closure nested,
--               atau getprotos GAGAL dipanggil (pcall error / hasil bukan
--               tabel) — kegagalan nested diteruskan ke atas, tidak ditelan.
--   truncated = true bila eksplorasi TIDAK tuntas: batas depth 4 / batas
--               200 konstanta tercapai, atau getprotos tidak tersedia di
--               executor (nesting tidak bisa dijelajahi).
-- Sebelumnya ketiga kondisi itu dianggap sukses → consState bisa "ok"
-- padahal data terpotong / sebagian closure gagal dibaca (fullOk menipu).
local function collectConstantsDeep(fn, out, depth, visited)
	out = out or {}
	depth = depth or 0
	visited = visited or {}
	if depth > 4 or #out >= 200 then
		-- sisa subtree TIDAK dieksplor → bukan sukses penuh
		return out, true, true
	end
	if visited[fn] then
		return out, true, false
	end
	visited[fn] = true
	local ok = true
	local truncated = false
	local okC, cons = pcall(getconstants, fn)
	if okC and type(cons) == "table" then
		for i = 1, #cons do
			if #out >= 200 then
				truncated = true
				break
			end
			local c = cons[i]
			local tc = type(c)
			if tc == "string" or tc == "number" or tc == "boolean" then
				out[#out + 1] = c
			elseif tc == "userdata" or tc == "table" then
				out[#out + 1] = tostring(c)
			end
		end
	else
		ok = false
	end
	if type(getprotos) ~= "function" then
		-- API tidak tersedia: nesting tidak dieksplor → tidak boleh klaim lengkap
		truncated = true
	else
		local okP, protos = pcall(getprotos, fn)
		if okP and type(protos) == "table" then
				for i = 1, #protos do
					if type(protos[i]) == "function" then
						-- [FIX CONS-RECVAR] tangkap TIGA nilai balik (out, ok,
						-- truncated). Sebelumnya hanya dua: tabel out masuk ke
						-- okR (selalu truthy -> kegagalan nested tak terdeteksi),
						-- ok masuk ke truncR (sukses nested dibaca sebagai
						-- pemotongan -> spurious "partial"), dan truncated
						-- yang asli HILANG. out tetap dimutasi in-place.
						local outR, okR, truncR = collectConstantsDeep(protos[i], out, depth + 1, visited)
						ok = ok and okR
						truncated = truncated or truncR
					end
				end
		else
			-- getprotos gagal: subtree ini tidak dieksplor
			ok = false
			truncated = true
		end
	end
	return out, ok, truncated
end
local function captureDeepContext()
	-- [PATCH KRITIK A] Deep Trace jujur:
	-- * debug.info() Luau mengembalikan TUPLE dan format "fSlun" tidak valid
	--   (resmi: s l n a f). Tangani kedua bentuk (tuple Luau / table Lua).
	-- * caller harus punya env terbaca (fe ~= nil) — frame tanpa env DITOLAK.
	-- * ctx.status jujur: OK/PARTIAL/FAIL sesuai kelengkapan hasil.
	local ctx = { ok = false, fullOk = false, status = "FAIL" }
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
	-- [DEEP-FRAMES+] presisi caller: frame internal (env TANPA script —
	-- wrapper executor / loadstring) dilewati DULU; fallback ke aturan lama
	-- bila tak ada frame kode game murni. Tanpa ini wrapper executor bisa
	-- terpilih sebagai "caller" — upvalues/constants/locals salah sasaran.
	local selfScript = rawget(getfenv and getfenv(2) or {}, "script")
	local caller, cinfo
	-- [ENH-6-CALLER] script env milik frame caller terpilih — dipakai untuk
	-- mendeteksi kondisi (b): caller DITEMUKAN tapi env frame tak punya field
	-- script (C closure / wrapper executor) -> konsultasi getCallingScript.
	local callerEnvScript
	for pass = 1, 2 do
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
					if fScript ~= selfScript and (pass == 2 or fScript ~= nil) then
						caller = f
						cinfo = info
						callerEnvScript = fScript
					end
				end
			end
		end
		if caller then
			break
		end
	end
	-- [ENH-6-CALLER] fallback caller identification via getCallingScript()
	-- (API executor: script aktif di stack, native — lebih reliable & murah
	-- dari iterasi frame + getfenv). Konsultasi HANYA saat getfenv-based gagal:
	-- (a) caller tak ketemu sama sekali (getfenv restricted / semua frame
	-- ditolak), atau (b) caller ketemu tapi env frame tanpa field script.
	-- getfenv sukses + script didapat -> perilaku lama TIDAK tersentuh
	-- (fallback, bukan pengganti). Capability check disimpan di tstate —
	-- jangan asumsikan API tersedia. ctx.caller TETAP function ref; script
	-- instance masuk field terpisah ctx.callerScript (read-only). Dua-duanya
	-- gagal -> status tetap jujur FAIL, bukan false-positive.
	if caller == nil or callerEnvScript == nil then
		tstate.capGetCallingScript = (type(getCallingScript) == "function")
		if tstate.capGetCallingScript then
			local okGcs, scr = pcall(getCallingScript)
			if okGcs and typeof(scr) == "Instance" and scr ~= selfScript then
				ctx.callerScript = scr
			end
		end
	end
	if type(caller) ~= "function" then
		ctx.status = ctx.callerScript
			and "FAIL (caller not identified; script via getCallingScript)"
			or "FAIL (caller not identified)"
		return ctx
	end
	-- [PATCH KRITIK D2h] simpan fungsi caller utk CLOSURE view (getprotos)
	ctx.caller = caller
	-- [FIX ASYNC-SCRIPT #1] script caller juga diambil dari ENV fungsi
	-- caller (fallback yang tidak bergantung API executor). Jalur logging
	-- utama memanggil addToList dari DALAM task.spawn — stack caller remote
	-- sudah hilang saat itu, getcallingscript() mengembalikan context
	-- thread spawn (nil), sehingga tanpa ctx ini "Copy script path" /
	-- "Copy decompiled" tidak pernah mendapat script pemanggil.
	do
		local okFe2, eFe2 = pcall(getfenv, caller)
		if okFe2 and type(eFe2) == "table" then
			local cScript = rawget(eFe2, "script") or nil
			if cScript ~= nil then
				ctx.callerEnvScript = cScript
				if ctx.callerScript == nil then
					ctx.callerScript = cScript
				end
			end
		end
	end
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
		-- [FIX U4-UPVLOOP] bedakan "tidak ada upvalue lagi" (clean
		-- end) dari "panggilan API gagal" (failed). Sebagian terbaca
		-- lalu gagal -> "partial", bukan "empty".
		upvState = "ok"
		for i = 1, 60 do
			local n, v, st = getUpvSafe(caller, i)
			if st == "failed" or st == "unavailable" then
				upvState = (#ups > 0) and "partial" or st
				break
			end
			if not n then
				break -- clean end: tidak ada upvalue lagi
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
	-- [DEEP-CONS] diperdalam via proto-walk: rekursi getprotos ikut membaca
	-- konstanta closure bersarang di dalam caller (lihat helper di atas).
	local consState = "unavailable"
	if type(getconstants) == "function" then
		-- [FIX CONS-PROPAGATE] status jujur: konsOk=false (getconstants gagal
		-- di root/nested, atau getprotos error) -> "partial" bila ada data,
		-- "failed" bila kosong.
		-- [FIX CONS-TRUNC-EMPTY] konsTrunc (batas depth/200 atau getprotos
		-- absen) -> SELALU "partial", termasuk saat #cl == 0: "empty" berarti
		-- "pengambilan berhasil namun memang tidak ada data" — padahal
		-- sebagian closure belum diperiksa, jadi fullOk boleh true secara
		-- menyesatkan. Eksplorasi yang tidak tuntas tidak pernah "empty".
		local cl, consOk, consTrunc = collectConstantsDeep(caller)
		if #cl > 96 then
			local trimmed = {}
			for i = 1, 96 do
				trimmed[i] = cl[i]
			end
			cl = trimmed
		end
		ctx.constants = cl
		if not consOk then
			consState = (#cl > 0) and "partial" or "failed"
		elseif consTrunc then
			consState = "partial"
		else
			consState = (#cl == 0) and "empty" or "ok"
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
	-- [DEEP-FRAMES] frames TERSTRUKTUR (array per-frame). Bila traceback
	-- string gagal tapi frames berhasil, stackState tetap jujur "ok"
	-- (data stack memang ada, hanya bentuknya bukan string).
	local frames = captureStackFrames(30)
	if type(frames) == "table" and #frames > 0 then
		ctx.frames = frames
		if stackState ~= "ok" then
			stackState = "ok"
		end
	end
	ctx.stackState = stackState
	-- [FIX U4-STATUS] stateRank memasukkan "partial" (sebagian terbaca
	-- lalu gagal): ok=4, empty=3, partial=2, unavailable=1, failed=0.
	-- [FIX FRLOCALS-STATE] ditambah "unmapped" (frame tak terpetakan ke
	-- level debug.getlocal) — diranking setara "partial": locals frame itu
	-- tidak didapat, jadi capture tidak boleh klaim lengkap.
	-- Didefinisikan sebelum bagian locals karena dipakai juga untuk
	-- agregasi per-frame locals, bukan hanya status final.
	local function stateRank(s)
		if s == "ok" then return 4 end
		if s == "empty" then return 3 end
		if s == "partial" or s == "unmapped" then return 2 end
		if s == "unavailable" then return 1 end
		return 0
	end
	-- [DEEP-LOCALS] locals = variabel yang HIDUP di stack frame caller saat
	-- remote dipanggil — lebih kaya dari upvalues (yang hanya data tertangkap
	-- closure). Kalibrasi level dilakukan ULANG dengan struktur panggilan yang
	-- identik untuk debug.info & debug.getlocal (penomoran level debug berbeda
	-- antar kedalaman panggilan — pakai callerLevel mentah bisa salah frame).
	local locals = {}
	local localsState = "unavailable"
	local dbgGetLocal = dbg and dbg.getlocal
	if type(dbgGetLocal) == "function" then
		-- [DEEP-LOCALS+] kalibrasi SEKALI: map func -> DAFTAR level (struktur
		-- panggilan identik utk debug.info & debug.getlocal). Dipakai utk
		-- caller DAN per-frame locals — tidak scan ulang per frame.
		-- [FIX CALIB-RECURSE] fungsi REKURSIF muncul di >1 level stack; map
		-- lama (func -> level PERTAMA) membuat frame ke-N membaca locals
		-- kemunculan pertama — data frame lain salah tanpa jejak. Sekarang
		-- func -> {semua level, naik}; caller tetap pakai level pertama
		-- (terdalam — semantik lama), frame lain memilih kemunculan pertama
		-- >= (fr.level - 1): penomoran level captureStackFrames relatif SATU
		-- frame lebih dalam daripada scan ini (level 2 di sana = level 1 di
		-- sini), dan keduanya berjalan pada stack yang sama.
		local calib = {}
		for candidate = 1, 32 do
			local okF, f = pcall(getInfo, candidate, "f")
			if not okF or f == nil then
				break
			end
			if type(f) == "function" then
				local lst = calib[f]
				if lst == nil then
					lst = {}
					calib[f] = lst
				end
				lst[#lst + 1] = candidate
			end
		end
		local lvl = (type(calib[caller]) == "table") and calib[caller][1] or nil
		if lvl then
			localsState = "ok"
			for i = 1, 40 do
				local okL, name, val = pcall(dbgGetLocal, lvl, i)
				if not okL then
					localsState = (#locals > 0) and "partial" or "failed"
					break
				end
				if not name then
					break
				end
				if name ~= "env" and name ~= "_ENV" then
					locals[#locals + 1] = { name = name, value = val }
				end
			end
		else
			localsState = "failed"
		end
		-- [DEEP-LOCALS+] per-frame locals: variabel kunci (token, state,
		-- config) sering hidup di frame TENGAH — locals caller tunggal buta
		-- ke layer itu. Isi locals utk 8 frame teratas.
		-- [FIX FRLOCALS-STATE] kegagalan per-frame DICATAT di fr.localsState
		-- ("ok"|"empty"|"partial"|"failed"|"unmapped") dan diagregasi ke
		-- ctx.frameLocalsState. Sebelumnya pcall yang gagal hanya break
		-- tanpa jejak & localsState hanya mencerminkan caller — fullOk tetap
		-- true walau locals beberapa frame gagal diambil.
		local frameLocalsState = nil
		if type(ctx.frames) == "table" and #ctx.frames > 0 then
			local worstFrame = 4
			local nProc = 0
			for fi = 1, math.min(#ctx.frames, 8) do
				local fr = ctx.frames[fi]
				if type(fr) == "table" and type(fr.func) == "function" then
					nProc = nProc + 1
					-- pilih level debug.getlocal utk frame ini: kemunculan
					-- pertama func di >= level frame (offset -1, lihat
					-- [FIX CALIB-RECURSE]); fallback kemunculan terakhir.
					local flvl
					local levels = calib[fr.func]
					if type(levels) == "table" then
						local want = (tonumber(fr.level) or 2) - 1
						for lix = 1, #levels do
							if levels[lix] >= want then
								flvl = levels[lix]
								break
							end
						end
						flvl = flvl or levels[#levels]
					end
					if not flvl then
						-- level frame tak terpetakan (mis. di luar jangkauan
						-- scan calib) — locals frame ini TIDAK didapat
						fr.localsState = "unmapped"
					else
						local flocals = {}
						local fState = "ok"
						for li = 1, 20 do
							local okL, name, val = pcall(dbgGetLocal, flvl, li)
							if not okL then
								-- API error ≠ clean end — dicatat, bukan
								-- ditelan break
								fState = (#flocals > 0) and "partial" or "failed"
								break
							end
							if not name then
								break -- clean end: tidak ada local lagi
							end
							if name ~= "env" and name ~= "_ENV" then
								flocals[#flocals + 1] = { name = name, value = val }
							end
						end
						if fState == "ok" and #flocals == 0 then
							fState = "empty"
						end
						fr.localsState = fState
						if #flocals > 0 then
							fr.locals = flocals
						end
					end
					worstFrame = math.min(worstFrame, stateRank(fr.localsState))
				end
			end
			if nProc > 0 then
				frameLocalsState = (worstFrame >= 4 and "ok")
					or (worstFrame == 3 and "empty")
					or (worstFrame == 2 and "partial")
					or (worstFrame == 1 and "unavailable")
					or "failed"
			end
		end
		-- ctx.frameLocalsState = nil bila per-frame capture tidak berjalan
		-- (tanpa frame / semua frame tanpa func) — dikecualikan dari status
		-- final agar jalur yang memang tidak menjanjikannya tidak dihukum.
		ctx.frameLocalsState = frameLocalsState
	elseif type(getlocals) == "function" then
		local okL, map = pcall(getlocals, caller)
		if okL and type(map) == "table" then
			localsState = "ok"
			for k, v in pairs(map) do
				if k ~= "env" and k ~= "_ENV" then
					locals[#locals + 1] = { name = tostring(k), value = v }
				end
				if #locals >= 40 then
					break
				end
			end
		else
			localsState = "failed"
		end
	end
	if localsState == "ok" and #locals == 0 then
		localsState = "empty"
	end
	ctx.locals = locals
	ctx.localsState = localsState
	-- [DEEP-SRCCTX] context source ±2 baris di sekitar ctx.line via
	-- decompile, dengan CACHE per-script (decompile mahal; hasilnya dipakai
	-- ulang antar capture). Line decompiler tidak selalu = line source asli,
	-- UI melabeli "approx".
	if type(decompile) == "function" and ctx.line and ctx.line > 0 then
		local src = nil
		local okFe, eFe = pcall(getfenv, caller)
		local fScript = (okFe and type(eFe) == "table") and (rawget(eFe, "script") or nil) or nil
		if fScript then
			tstate.__decCache = tstate.__decCache or setmetatable({}, { __mode = "k" })
			if tstate.__decCache[fScript] == nil then
				local okS, s = pcall(decompile, fScript)
				tstate.__decCache[fScript] = (okS and type(s) == "string" and s) or false
			end
			src = tstate.__decCache[fScript] or nil
		else
			local okS, s = pcall(decompile, caller)
			if okS and type(s) == "string" then
				src = s
			end
		end
		if src then
			local ctxLines = {}
			local ln = 0
			for line in (src .. "\n"):gmatch("(.-)\n") do
				ln = ln + 1
				if ln >= ctx.line - 2 and ln <= ctx.line + 2 then
					ctxLines[#ctxLines + 1] = { n = ln, text = line }
				end
				if ln > ctx.line + 2 then
					break
				end
			end
			ctx.sourceContext = ctxLines
		end
	end
	-- [KRITIK A3] status jujur berdasarkan kelengkapan hasil, bukan sekadar
	-- caller ditemukan: PARTIAL bila ada bagian yang gagal/terbatas.
	-- [FIX U3-DEEPSTATE A] status FINAL hanya dari state per-bagian nyata:
	-- OK / OK (empty) / PARTIAL / FAIL — tidak ada lagi kesimpulan dari
	-- sekadar "tabel terinisialisasi".
	-- PARTIAL kini membedakan penyebab. fullOk=true hanya bila SELURUH
	-- sub-capture berjalan (worst >= 3) — dipakai DeepBadge agar
	-- "caller ditemukan" tidak disamakan dengan "capture lengkap".
	-- [FIX FRLOCALS-STATE] agregat per-frame locals (ctx.frameLocalsState)
	-- ikut menentukan worst — hanya bila per-frame capture memang berjalan.
	local sUp, sCons, sStack, sLoc = ctx.upvState, ctx.consState, ctx.stackState, ctx.localsState
	local sFLoc = ctx.frameLocalsState
	if ctx.ok then
		-- [DEEP-LOCALS] localsState ikut menentukan worst — status tetap jujur.
		local worst = math.min(stateRank(sUp), stateRank(sCons), stateRank(sStack), stateRank(sLoc))
		if sFLoc ~= nil then
			worst = math.min(worst, stateRank(sFLoc))
		end
		ctx.fullOk = (worst >= 3)
		if worst == 4 then
			ctx.status = "OK"
		elseif worst == 3 then
			-- semua sub-capture BERHASIL dijalankan; hasil memang bisa kosong
			ctx.status = "OK (empty: upv=" .. sUp .. " cons=" .. sCons .. " stack=" .. sStack .. " loc=" .. sLoc .. " frloc=" .. tostring(sFLoc or "n/a") .. ")"
		elseif worst == 2 then
			ctx.status = "PARTIAL (partial capture: upv=" .. sUp .. " cons=" .. sCons .. " stack=" .. sStack .. " loc=" .. sLoc .. " frloc=" .. tostring(sFLoc or "n/a") .. ")"
		elseif worst == 1 then
			ctx.status = "PARTIAL (api unavailable: upv=" .. sUp .. " cons=" .. sCons .. " stack=" .. sStack .. " loc=" .. sLoc .. " frloc=" .. tostring(sFLoc or "n/a") .. ")"
		else
			ctx.status = "PARTIAL (failed: upv=" .. sUp .. " cons=" .. sCons .. " stack=" .. sStack .. " loc=" .. sLoc .. " frloc=" .. tostring(sFLoc or "n/a") .. ")"
		end
	end
	return ctx
end
return captureDeepContext
end
local captureDeepContext = buildDeepCapture()

-- ============================================================
-- [MUT] MUTATION ENGINE — ubah upvalue / constant function CALLER
-- remote dari dalam hook, sebagai ACTIVE TOOL dengan master switch.
-- Default OFF (arahan safety: mutation bisa break game state).
-- Semua state field tstate — zero main-chunk local ([ENH-5-REFACTOR]).
--   tstate.mutationEnabled : master switch (bool, default false).
--     Toggle via tombol "Mutation: ON/OFF" (info panel, row baru
--     y=310) atau langsung dari console. OFF → rules tetap
--     tersimpan tapi tidak dipakai (user bisa toggle off/on tanpa
--     setup ulang — arahan: jangan auto-clear).
--   tstate.mutationRules   : map [caller_fn] = { upvalues =
--     { [name] = value }, constants = { [idx] = value } }.
--     WEAK-KEY di caller_fn — rule tidak menahan GC; closure game
--     yang sudah di-GC membawa rule-nya mati sendiri.
--   tstate.mutation        : API console (arahan: TANPA rule editor
--     UI — cukup console / script lain):
--     .setUpvalue(caller_fn, name, value)  queue rule upvalue (by name)
--     .setConstant(caller_fn, idx, value)   queue rule constant (by index)
--     .clear(caller_fn)                     hapus rules caller itu
--     .clearAll()                           hapus semua rules
--     .list()          semua rules aktif + info caller (verifikasi)
--     .lastError       string error apply terakhir (diagnostic)
-- TIMING apply: di SEMUA 4 capture site (namecall + 3 direct hook),
-- SETELAH captureDeepContext, SEBELUM old() dipanggil — perubahan
-- upvalue sudah aktif saat remote dieksekusi (arahan). Executor
-- dengan direct hook covering → namecall skip capture
-- (directCovered) → mutation WAJIB di-wire di direct hook juga.
-- Setter berlapis: upvalue → debug.setupvalue → global setupvalue
-- (index-based; by-name di-resolve via loop debug.getupvalue —
-- bulk getupvalues TIDAK dipakai karena map-nya tidak menyimpan
-- index); constant → debug.setconstant → global setconstant
-- (executor-only; constant immutable di Lua asli).
-- Safety (arahan): JANGAN apply ke upvalue "env"/"_ENV" — ditolak
-- di API DAN di apply (defense in depth; sama seperti filter deep
-- trace). Tidak ada auto-mutate (rule hanya dari user), tidak ada
-- arg mutation, tidak ada auto-replay. Rules TIDAK ikut
-- syncArchelonStateCollections (beda fitur — bukan collection).
-- ============================================================
if tstate.mutationEnabled == nil then
	tstate.mutationEnabled = false
end
tstate.mutationRules = tstate.mutationRules or setmetatable({}, { __mode = "k" })
tstate.mutation = tstate.mutation or { lastError = nil }
-- [MUT-ROW] baris rule per-caller, dibuat on-demand — tidak ada row
-- kosong untuk caller tanpa rule (map tetap ramping).
tstate._mutationRuleRow = function(caller_fn)
	if type(caller_fn) ~= "function" then
		return nil
	end
	local row = tstate.mutationRules[caller_fn]
	if type(row) ~= "table" then
		row = { upvalues = {}, constants = {} }
		tstate.mutationRules[caller_fn] = row
	end
	if type(row.upvalues) ~= "table" then
		row.upvalues = {}
	end
	if type(row.constants) ~= "table" then
		row.constants = {}
	end
	return row
end
-- [MUT-ENV] guard nama upvalue terlarang (arahan safety): env/_ENV
-- terlalu global, bisa break everything. Dipakai di API (queue
-- ditolak) DAN di apply (rule hasil injeksi langsung di-skip).
tstate._mutationIsEnvName = function(name)
	return name == "env" or name == "_ENV"
end
tstate.mutation.setUpvalue = function(caller_fn, upv_name, value)
	if type(caller_fn) ~= "function" then
		tstate.mutation.lastError = "setUpvalue: caller_fn bukan function"
		return false
	end
	if type(upv_name) ~= "string" or upv_name == "" then
		tstate.mutation.lastError = "setUpvalue: nama upvalue invalid"
		return false
	end
	if tstate._mutationIsEnvName(upv_name) then
		tstate.mutation.lastError = "setUpvalue: env/_ENV tidak boleh dimutasi (arahan safety)"
		return false
	end
	local row = tstate._mutationRuleRow(caller_fn)
	if not row then
		tstate.mutation.lastError = "setUpvalue: gagal membuat row rule"
		return false
	end
	row.upvalues[upv_name] = value
	tstate.mutation.lastError = nil
	return true
end
tstate.mutation.setConstant = function(caller_fn, idx, value)
	if type(caller_fn) ~= "function" then
		tstate.mutation.lastError = "setConstant: caller_fn bukan function"
		return false
	end
	idx = tonumber(idx)
	if not idx or idx < 1 or idx ~= math.floor(idx) then
		tstate.mutation.lastError = "setConstant: index constant invalid"
		return false
	end
	local row = tstate._mutationRuleRow(caller_fn)
	if not row then
		tstate.mutation.lastError = "setConstant: gagal membuat row rule"
		return false
	end
	row.constants[idx] = value
	tstate.mutation.lastError = nil
	return true
end
tstate.mutation.clear = function(caller_fn)
	if type(caller_fn) == "function" then
		tstate.mutationRules[caller_fn] = nil
		return true
	end
	return false
end
tstate.mutation.clearAll = function()
	tstate.mutationRules = setmetatable({}, { __mode = "k" })
	tstate.mutation.lastError = nil
	return true
end
-- [MUT-INFO] metadata caller utk list(): source/line/name via
-- debug.info (Luau tuple) atau debug.getinfo (Lua table) — semua
-- pcall, display-only.
tstate._mutationCallerInfo = function(f)
	local info = { source = "?", line = -1, name = "anonymous" }
	local dbg = debug
	local getInfo = (dbg and (dbg.info or dbg.getinfo)) or getinfo
	if type(getInfo) == "function" then
		local ok, a, b = pcall(getInfo, f, "sl")
		if ok then
			if type(a) == "table" then
				info.source = tostring(a.short_src or a.source or "?")
				info.line = tonumber(a.currentline) or -1
			elseif type(a) == "string" then
				-- tuple Luau: (source, currentline)
				info.source = a
				info.line = tonumber(b) or -1
			end
		end
		local ok2, nm = pcall(getInfo, f, "n")
		if ok2 then
			if type(nm) == "table" then
				nm = nm.name or nm.what
			end
			if type(nm) == "string" and nm ~= "" then
				info.name = nm
			end
		end
	end
	return info
end
tstate.mutation.list = function()
	local out = {}
	for caller_fn, row in pairs(tstate.mutationRules) do
		if type(caller_fn) == "function" and type(row) == "table" then
			local ups, cons = {}, {}
			for k, v in pairs(row.upvalues or {}) do
				ups[#ups + 1] = { name = tostring(k), value = v }
			end
			for k, v in pairs(row.constants or {}) do
				cons[#cons + 1] = { index = k, value = v }
			end
			if #ups + #cons > 0 then
				local info = tstate._mutationCallerInfo(caller_fn)
				table.sort(ups, function(a, b) return a.name < b.name end)
				table.sort(cons, function(a, b) return a.index < b.index end)
				out[#out + 1] = {
					caller = caller_fn,
					source = info.source,
					line = info.line,
					name = info.name,
					upvalues = ups,
					constants = cons,
				}
			end
		end
	end
	table.sort(out, function(a, b) return tostring(a.source) < tostring(b.source) end)
	return out
end
-- [MUT-SET] set upvalue by NAME → resolve index via loop
-- debug.getupvalue, lalu setupvalue (index-based). Resolver berlapis
-- debug.setupvalue → global setupvalue. Gagal resolve/gagal set →
-- (false, alasan) — TIDAK error (dipanggil dari dalam hook).
tstate._mutationSetUpvalue = function(f, name, value)
	if tstate._mutationIsEnvName(name) then
		return false, "skip env/_ENV (arahan safety)"
	end
	local dbg = debug
	local setUpv = (dbg and dbg.setupvalue) or setupvalue
	local getUpv = (dbg and dbg.getupvalue) or getupvalue
	if type(setUpv) ~= "function" then
		return false, "setupvalue unavailable di environment ini"
	end
	if type(getUpv) ~= "function" then
		return false, "getupvalue unavailable (index resolver)"
	end
	for i = 1, 256 do
		local ok, n = pcall(getUpv, f, i)
		if not ok then
			return false, "getupvalue gagal saat resolve index"
		end
		if n == nil then
			break -- clean end: tidak ada upvalue lagi
		end
		if n == name then
			local okSet = pcall(setUpv, f, i, value)
			if not okSet then
				return false, "setupvalue gagal utk index " .. i
			end
			return true
		end
	end
	return false, "upvalue tidak ditemukan: " .. tostring(name)
end
-- [MUT-SET] set constant by INDEX → debug.setconstant → global
-- setconstant. Constant immutable di Lua asli — API ini
-- executor-only; bila tidak ada, rule constant jujur gagal di
-- lastError (tidak pernah crash hook).
tstate._mutationSetConstant = function(f, idx, value)
	local dbg = debug
	local setC = (dbg and dbg.setconstant) or setconstant
	if type(setC) ~= "function" then
		return false, "setconstant unavailable di environment ini"
	end
	local ok = pcall(setC, f, idx, value)
	if not ok then
		return false, "setconstant gagal utk index " .. tostring(idx)
	end
	return true
end
-- [MUT-APPLY] core: dipanggil dari 4 capture site via
-- pcall(tstate._applyMutationRules, deep). Baca rules utk caller
-- dari deep-ctx, apply SEMUA upvalue + constant rules. Gagal satu
-- rule tidak menghentikan rule lain; lastError = error TERAKHIR.
-- deep nil (capture gagal / deepCapture off) → no-op diam.
tstate._applyMutationRules = function(deep)
	if not tstate.mutationEnabled then
		return
	end
	if type(deep) ~= "table" then
		return
	end
	local caller_fn = (type(deep.caller) == "function") and deep.caller or nil
	if not caller_fn then
		return
	end
	local row = tstate.mutationRules[caller_fn]
	if type(row) ~= "table" then
		return
	end
	if type(row.upvalues) == "table" then
		for name, value in pairs(row.upvalues) do
			if not tstate._mutationIsEnvName(name) then
				local ok, err = tstate._mutationSetUpvalue(caller_fn, name, value)
				if not ok then
					tstate.mutation.lastError = "upvalue '" .. tostring(name) .. "': " .. tostring(err)
				end
			else
				-- rule env/_ENV bisa masuk lewat injeksi langsung ke
				-- mutationRules — tetap di-skip saat apply (arahan).
				tstate.mutation.lastError = "upvalue '" .. tostring(name) .. "': skip env/_ENV (arahan safety)"
			end
		end
	end
	if type(row.constants) == "table" then
		for idx, value in pairs(row.constants) do
			local ok, err = tstate._mutationSetConstant(caller_fn, idx, value)
			if not ok then
				tstate.mutation.lastError = "constant[" .. tostring(idx) .. "]: " .. tostring(err)
			end
		end
	end
end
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
-- [FIX C1-2] fallback chain clonefunction -> newcclosure -> identity.
-- newcclosure tetap menghasilkan C closure di executor tanpa clonefunction
-- (hook TIDAK terlihat via islclosure); identity hanya upaya terakhir
-- (hook = plain Lua function -> detectable — lihat probe C1-3 di bawah).
local hookClone = clonefunction or newcclosure or function(fn)
	return fn
end;
-- [FIX C1-3 / AD-1] verifikasi SEKALI saat load: probe hookClone harus
-- menghasilkan C closure (iscclosure true / islclosure false). Kalau Lua
-- closure -> SEMUA hook (namecall + 3 direct + 2 Bindable + __newindex)
-- memakai hookClone -> semuanya DETECTABLE via
-- islclosure(getrawmetatable(game).__namecall) -> warning keras. Ini tidak
-- bisa di-fix dari sisi script: user harus ganti executor.
-- (function-scope: tidak makan budget local main-chunk.)
tstate._probeHookClone = function()
	local okProbe, probe = pcall(hookClone, function() end)
	local probeIsC = true
	if not okProbe then
		probeIsC = false
	elseif type(probe) == "function" then
		if type(iscclosure) == "function" then
			probeIsC = (iscclosure(probe) == true)
		elseif type(islclosure) == "function" then
			probeIsC = (islclosure(probe) ~= true)
		end
	else
		probeIsC = false
	end
	tstate.hookCloneIsCClosure = probeIsC
	tstate.hookStealthOk = probeIsC
	if not probeIsC then
		warn("[ArchelonSpy] hooks are Lua closures — detectable via islclosure(). " ..
			"An anti-cheat that inspects getrawmetatable(game).__namecall WILL detect the hook. " ..
			"Use an executor with clonefunction or newcclosure support.")
	end
end
tstate._probeHookClone()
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

-- [FIX C1-4] jangan degrade senyap: tanpa checkcaller, safeCheckCaller()
-- selalu false -> SEMUA call (termasuk game sendiri) masuk jalur log —
-- overhead timing + stack capture per call. Warning sekali saat load agar
-- user tahu (game dengan timing-based anti-cheat bisa flag).
if type(checkcaller) ~= "function" then
	warn("[ArchelonSpy] checkcaller not available — all remote calls (game + exploit) will be logged. " ..
		"This adds timing overhead; a game with an anti-cheat timing detector could flag it.")
end

-- [FIX C2-10] tstate.pcallOld (default true): false -> old() dipanggil
-- LANGSUNG tanpa pcall — frame pcall tidak terlihat di stack selama yield
-- InvokeServer (vektor B7), dengan konsekuensi [DEEP-ERRPATH] hilang
-- (error remote tidak tercatat sebagai metadata results.error).
if tstate.pcallOld == nil then
	tstate.pcallOld = true
end

-- [FIX C2-12] opsi queue dispatch: tstate.asyncDispatch = true ->
-- handler diproses SATU coroutine background (drain queue) alih-alih
-- task.spawn PER remote call (game yang menghitung coroutine/task.spawn
-- per-call tidak melihat pola). Trade-off: log tampil dengan delay
-- pendek (<= ~100ms). Default false = perilaku lama (task.spawn per call).
-- Queue penuh -> fallback task.spawn (log tidak pernah di-drop).
tstate.handlerQueue = tstate.handlerQueue or {}
tstate.handlerQueueCap = tstate.handlerQueueCap or 512
tstate.asyncDispatch = tstate.asyncDispatch == true
tstate._dispatchHandler = function(fn)
	if tstate.asyncDispatch then
		local q = tstate.handlerQueue
		if type(q) == "table" and #q < (tstate.handlerQueueCap or 512) then
			q[#q + 1] = fn
			return
		end
		-- queue penuh / tidak siap -> fallback spawn (jangan drop log)
	end
	task.spawn(function()
		pcall(fn)
	end)
end
tstate._startHandlerQueue = function()
	if tstate._queueProcRunning then
		return
	end
	tstate._queueProcRunning = true
	pcall(function()
		task.spawn(function()
			while tstate._queueProcRunning do
				local q = tstate.handlerQueue
				if type(q) == "table" then
					while #q > 0 do
						local fn = table.remove(q, 1)
						pcall(fn)
					end
				end
				task.wait(0.1)
			end
		end)
	end)
end

-- [FIX C2-15] opsi penyimpanan referensi old-hook direct. Default: field
-- tstate (konsisten dgn semua reader — tstate = getgenv().__aspy).
-- tstate.stealthRefStore = "shared" -> referensi old-hook disimpan di
-- shared dengan key sesi (os.time) — game yang scan getgenv().__aspy
-- tidak lagi menemukan oldFireServer/oldInvokeServer sbg bukti hook.
-- Restore tetap jalan: tstate._refBox memegang box yang sama.
if tstate.stealthRefStore ~= "shared" then
	tstate.stealthRefStore = "tstate"
end
tstate._refSet = function(key, value)
	if tstate.stealthRefStore == "shared" and type(shared) == "table" then
		local box = tstate._refBox
		if type(box) ~= "table" then
			box = {}
			tstate._refBox = box
			pcall(function()
				shared["__asp" .. tostring(os.time and os.time() or 0)] = box
			end)
		end
		box[key] = value
		tstate[key] = nil
		return
	end
	tstate[key] = value
end
tstate._refGet = function(key)
	if tstate.stealthRefStore == "shared" then
		local box = tstate._refBox
		if type(box) == "table" then
			return box[key]
		end
		return nil
	end
	return tstate[key]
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

-- [FIX-CLR] koneksi infrastruktur (keybind) dipisah dari `connections`:
-- "Clear logs" mendisconnect semua `connections` — keybind tidak boleh ikut
-- mati. Disimpan di tstate (main chunk sudah TEPAT di limit 200 local Luau).
tstate.infraConnections = tstate.infraConnections or {}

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

-- [R1-TMP] instance sementara kini LAZY: hanya dibuat bila game tidak
-- punya instance hidup kelas tsb (game tanpa remote sama sekali).
-- Dulu 2-3 tmp instance SELALU dibuat lalu di-destroy tiap startup.
-- Method diekstrak SEBELUM Destroy — referensi method tetap valid.
local function baseMethodOf(className, methodName)
	local inst = findLiveMethodInstance(className)
	if not inst then
		local okTmp, tmp = pcall(Instance.new, className)
		if not okTmp then
			return nil
		end
		local method = tmp[methodName]
		tmp:Destroy()
		return method
	end
	return inst[methodName]
end
local baseFireServer = baseMethodOf("RemoteEvent", "FireServer")
local baseInvokeServer = baseMethodOf("RemoteFunction", "InvokeServer")
local baseUnreliableFireServer = baseMethodOf("UnreliableRemoteEvent", "FireServer")
if baseUnreliableFireServer == baseFireServer then
	baseUnreliableFireServer = nil
end

tstate.namecallHooked = false
tstate.oldNamecall = nil
tstate.namecallMode = nil
tstate.namecallTarget = nil
tstate.namecallLoggingRequired = false
tstate.directColonSupported = nil

-- [FIX AD-7] opt-in auto-block remote anti-cheat — DEFAULT OFF (risiko
-- false positive: remote game legit bernama "report"/"verify" bisa
-- ke-block). Kontrol:
--   tstate.anticheatMode = "off" | "warn" | "block"   (default "off")
--   tstate.autoBlockAnticheat = true  (= alias utk mode "block")
-- "warn"  = log saja (results.blocked = "anticheat-warn"), call tetap
--           di-forward — tidak memutus perilaku game.
-- "block" = remote match pattern -> return nil + log
--           (results.blocked = "anticheat") — game tidak bisa lapor.
-- Pattern match per-remote di-CACHE (weak-key) — bukan per call.
tstate.autoBlockAnticheat = (tstate.autoBlockAnticheat == true)
if tstate.anticheatMode == nil then
	tstate.anticheatMode = "off"
end
tstate.anticheatPatterns = tstate.anticheatPatterns or {
	"kick", "ban", "flag", "report", "detect", "exploit",
	"anticheat", "cheat", "violation", "monitor", "suspicious",
	"verify", "trust",
}
tstate._anticheatSuspectCache = tstate._anticheatSuspectCache
	or setmetatable({}, { __mode = "k" })
-- _isSuspectAnticheat(remote): remote.Name ATAU full path match salah satu
-- pattern (case-insensitive, plain find). Hasil di-cache per-remote.
tstate._isSuspectAnticheat = function(remote)
	if typeof(remote) ~= "Instance" then
		return false
	end
	local cache = tstate._anticheatSuspectCache
	if type(cache) ~= "table" then
		return false
	end
	local hit = cache[remote]
	if hit ~= nil then
		return hit
	end
	local suspect = false
	local nameOk, name = pcall(function()
		return remote.Name
	end)
	local pathOk, path = pcall(GetFullPathOfAnInstance, remote)
	local hay = ((nameOk and name or "") .. " " .. (pathOk and path or "")):lower()
	for _, pat in ipairs(tstate.anticheatPatterns) do
		if pat and hay:find(pat, 1, true) then
			suspect = true
			break
		end
	end
	cache[remote] = suspect
	return suspect
end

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
	else
		-- [FIX-BADPREV] executor yang sukses mem-hook tapi TIDAK mengembalikan
		-- fungsi lama: replacement kita aktif dengan old=nil -> SETIAP FireServer
		-- game-wide error "attempt to call nil". Pemulihan terbaik: restorefunction.
		if type(restoreFunction) == "function" then
			pcall(restoreFunction, baseFireServer)
		end
	end
	probe:Destroy()
	return hit
end

-- [FIX-DL] helper: apakah hook direct TERVERIFIKASI probe sudah mencakup
-- SEMUA jalur logging keluar (FireServer + Unreliable + InvokeServer)?
-- Hook __namecall tidak perlu ikut logging bila true — dulu tiap panggilan
-- remote tercatat DUA kali di executor yang mendukung hookfunction.
-- Field tstate (bukan local): main chunk sudah tepat di limit 200 local.
tstate.directHooksCoverLogging = function()
	-- [ENH-5-MON12] Bindable direct hooks juga di-cover: bila visBind*
	-- aktif, namecall skip utk Bindable:Fire/Invoke (dedup konsisten).
	if tstate.directColonSupported ~= true then
		return false
	end
	if not (directHookState.fireServer and directHookState.invokeServer) then
		return false
	end
	if type(baseUnreliableFireServer) == "function" then
		if directHookState.unreliableFireServer ~= true then return false end
	end
	-- Bindable: bila baseFire/baseInvoke ada TAPI direct hook tak aktif,
	-- namecall HARUS ikut logging utk Bindable (jangan klaim covered).
	local _bb = tstate.visBindables
	if _bb and type(_bb.baseFire) == "function" and tstate.visBindFireHooked ~= true then
		return false
	end
	if _bb and type(_bb.baseInvoke) == "function" and tstate.visBindInvokeHooked ~= true then
		return false
	end
	return true
end

local function installNamecall(allowMetaFallback)
	if tstate.namecallHooked then
		return true
	end
	if type(getnamecallmethod) ~= "function" then
		return false
	end
	-- [FIX C1-6/AD-2] cache reference getnamecallmethod SEKALI (first-capture-
	-- wins via tstate._gncm — capture utama di awal file): global lookup tiap
	-- call bisa di-intercept game yang mengganti global SETELAH kita load;
	-- via cache kita tetap memanggil original.
	if type(tstate._gncm) ~= "function" then
		tstate._gncm = getnamecallmethod
	end
	local _gncm = tstate._gncm

	local old
	local target
	local mode
	local replacement = hookClone(function(self, ...)
		local method = ((_gncm and _gncm()) or ""):lower()
		-- [ENH-5-LIFE] method namecall destroy/clone pada remote instance
		-- -> lifecycle tracking (state-only). Dispatch tSTATE (bukan local
		-- isRemoteInstance: closure ini dideklarasikan SEBELUM local itu
		-- lexically visible; runtime lookup tetap aman). pcall: tracker
		-- tidak boleh mengganggu jalur asli (yield/rethrow tetap jalan).
		-- Sengaja TIDAK digate safeCheckCaller: destroy/clone dari console/
		-- exploit user juga lifecycle info yg relevan (arahan: "Clone ->
		-- handler sementara / exploit"). Self-pollution aman: destroy remote
		-- temporer internal (setup, line ~1088) terjadi SEBELUM hook pasang.
		if tstate.enabled and typeof(self) == "Instance"
			and (method == "destroy" or method == "clone") and tstate.lifecycleTracking ~= false then
			pcall(function()
				if tstate.isRemoteInstanceCheck and tstate.trackRemoteLifecycle
					and tstate.isRemoteInstanceCheck(self) then
					tstate.trackRemoteLifecycle(self, method)
				end
			end)
		end
			-- [FIX AD-3] urutan cek di-reorder: enabled -> typeof(self) ->
			-- safeCheckCaller(). typeof = paling murah; safeCheckCaller =
			-- pcall (mahal). Mayoritas namecall game = bukan remote ->
			-- shortcut cepat utk non-Instance. HANYA urutan — behavior sama.
			if tstate.enabled and typeof(self) == "Instance" and not safeCheckCaller() then
			local className = self.ClassName
			-- [ENH-5-MON12] Bindable:Fire/Invoke kini di-capture via namecall
			-- bila direct Bindable hook tidak covering (dedup via
			-- directHooksCoverLogging). Bila direct Bindable aktif, namecall
			-- skip — tidak double-log.
			local bindableOutbound = (method == "fire" and className == "BindableEvent")
				or (method == "invoke" and className == "BindableFunction")
			local outbound = (method == "fireserver" and (className == "RemoteEvent" or className == "UnreliableRemoteEvent"))
				or (method == "invokeserver" and className == "RemoteFunction")
				or (bindableOutbound and not tstate.directHooksCoverLogging())
			if outbound then
				if table.find(BlockList, self) then
					return nil
				end
				-- [FIX AD-7] opt-in auto-block remote anti-cheat (default
				-- "off"): cek SETELAH BlockList (block eksplisit user tetap
				-- didahulukan) dan SEBELUM fast-path directCovered (agar
				-- tetap dieksekusi walau direct hook covering logging).
				-- "block" -> return nil (game tidak bisa lapor);
				-- "warn"   -> marker log (results.blocked) lalu forward ke
				--             old — perilaku game tidak berubah.
				-- Catatan celah (sama dgn stealth): hanya jalur :Namecall —
				-- dot-call (pcall(remote.FireServer, ...)) lewat direct hook.
				local acMode = tstate.anticheatMode
				local acActive = (acMode == "warn" or acMode == "block")
					or (tstate.autoBlockAnticheat == true)
				if acActive
					and tstate._isSuspectAnticheat and tstate._isSuspectAnticheat(self) then
					if acMode ~= "warn" and acMode ~= "block" then
						acMode = "block" -- tstate.autoBlockAnticheat == true ≡ "block"
					end
					local acArgs = table.pack(...)
					local acResults = { n = 0 }
					acResults.blocked = (acMode == "warn") and "anticheat-warn" or "anticheat"
					if tstate.handler then
						tstate._dispatchHandler(function()
							return tstate.handler(self, method, acArgs, acResults)
						end)
					end
					if acMode == "block" then
						return nil
					end
					-- "warn": marker log terkirim; forward ke old langsung
					-- (skip pipeline logging normal — tidak double-log).
					return old(self, ...)
				end
				-- [FIX TS-HOOK] namecallLoggingRequired OR (deep+handler) -> capture.
				-- Tanpa ini, flag tak pernah di-set -> DeepTrace selalu kosong.
				-- [FIX-DL] kecuali bila hook direct TERVERIFIKASI probe aktif untuk
				-- class ini — logging cukup oleh hook direct (tiap panggilan tidak
				-- lagi tercatat dua kali di executor yang mendukung hookfunction).
				local directCovered = tstate.directColonSupported == true and (
					(method == "fireserver"
						and ((className == "RemoteEvent" and directHookState.fireServer)
							or (className == "UnreliableRemoteEvent" and directHookState.unreliableFireServer)))
					or (method == "invokeserver" and directHookState.invokeServer))
				-- [FIX C1-5] FAST-PATH: hook direct terverifikasi covering untuk
				-- metode ini (logging + blocking + mutation ditangani direct
				-- hook) -> namecall hanya forward ke old — TANPA table.pack
				-- (hemat alokasi per call, ~30% saat game fire remote normal).
				if directCovered then
					return old(self, ...)
				end
				local shouldLog = tstate.namecallLoggingRequired
					or (deepCapture and tstate.handler ~= nil)
				-- [FIX C1-5] args LAZY: table.pack hanya bila perlu — cek rule
				-- Block per-arg (argBlockRules keyed by Instance -> lookup O(1)
				-- `argBlockRules[self]`; remote tanpa rule tidak perlu pack),
				-- atau saat memang akan log.
				-- [FIX-COND-BLOCK] rule Conditions "Block" per-arg kini juga
				-- ditegakkan di jalur namecall — dulu hanya di 3 direct hook,
				-- sehingga executor TANPA hookfunction tidak pernah memblokir
				-- berdasarkan isi arg (panel Conditions tidak berefek di sana).
				-- Dispatch via tstate: closure ini dideklarasikan SEBELUM local
				-- remoteMatchesArgRule lexically visible (pola yang sama dengan
				-- tstate.isRemoteInstanceCheck di atas) — lookup global = nil.
				local args
				if argBlockRules[self] ~= nil then
					args = table.pack(...)
					if tstate._remoteMatchesArgRule
						and tstate._remoteMatchesArgRule(self, args, argBlockRules) then
						return nil
					end
				end
				if shouldLog then
					-- [FIX C2-11] latency accounting — tstate.hookLatency
					-- {count,total,max}; avg = total/count. avg > ~1ms =
					-- timing-probe anti-cheat (vektor B5) bisa flag.
					local lat0 = os.clock()
					args = args or table.pack(...)
					local deep
					if deepCapture then
						local okD, d = pcall(captureDeepContext)
						if okD and type(d) == "table" then
							deep = d
							args.deep = d
						end
					end
					-- [MUT-WIRE] mutation: apply rules caller SEBELUM old()
					-- dipanggil — perubahan upvalue/constant aktif saat
					-- remote dieksekusi (arahan timing). Master switch
					-- OFF -> no-op; rules tetap tersimpan. deep nil saat
					-- deepCapture off (mutation butuh ctx.caller).
					pcall(tstate._applyMutationRules, deep)
					-- [FIX C2-10] tstate.pcallOld (default true): false ->
					-- old() LANGSUNG tanpa pcall (frame pcall tidak terlihat
					-- di stack selama yield InvokeServer — vektor B7) dengan
					-- konsekuensi [DEEP-ERRPATH] hilang (error tidak tercatat
					-- sbg metadata, langsung propagate natural).
					-- [DEEP-ERRPATH] log juga jalur ERROR: bila old throw (mis.
					-- InvokeServer timeout / error dari server), dulu log hilang
					-- total. pcall -> error jadi metadata results.error -> rethrow
					-- (perilaku caller game tetap sama).
					local results
					local rethrow
					if tstate.pcallOld == false then
						results = table.pack(old(self, ...))
					else
						local packed = table.pack(pcall(old, self, ...))
						if packed[1] then
							results = table.pack(table.unpack(packed, 2, packed.n))
						else
							-- [DEEP-ERRPATH] error = METADATA, bukan return value —
							-- remote yang throw tidak "mengembalikan" string error.
							results = table.pack()
							results.error = tostring(packed[2])
							rethrow = packed[2]
						end
					end
					-- [ENH-5-MON12] Bindable namecall route ke visBindableHandler
					-- (sama dgn direct Bindable hook), BUKAN tstate.handler
					-- (tstate.handler hanya RemoteEvent/Function). Pola
					-- deep+handler tetap dipakai sbg trigger capture.
					-- [FIX C2-12] dispatch via tstate._dispatchHandler: default
					-- task.spawn per call (perilaku lama); tstate.asyncDispatch =
					-- true -> satu coroutine drain queue (spawn count minimal).
					if (method == "fire" or method == "invoke") and tstate.visBindableHandler then
						tstate._dispatchHandler(function()
							return tstate.visBindableHandler(self, method, args, results)
						end)
					elseif tstate.handler then
						tstate._dispatchHandler(function()
							return tstate.handler(self, method, args, results)
						end)
					end
					local HL = tstate.hookLatency
					if HL then
						local dt = os.clock() - lat0
						HL.count = HL.count + 1
						HL.total = HL.total + dt
						if dt > HL.max then
							HL.max = dt
						end
					end
					if rethrow ~= nil then
						error(rethrow, 0)
					end
					return table.unpack(results, 1, results.n)
				end
			end
		end
		return old(self, ...)
	end)

		-- [FIX TS-RINGBUF] getrawmetatable dibungkus pcall: sebelumnya panggilan
		-- tanpa guard bisa crash installNamecall (dipanggil saat LOAD via
		-- refreshBlockNamecall di line ~5117) pada executor yang membatasi
		-- getrawmetatable terhadap game -> seluruh script gagal load.
	if type(hookFunction) == "function" and type(getrawmetatable) == "function" then
		local okMT, mt = pcall(getrawmetatable, game)
		if okMT and type(mt) == "table" then
			target = mt and mt.__namecall or nil
			if type(target) == "function" then
				local ok, previous = pcall(hookFunction, target, replacement)
				if ok and type(previous) == "function" then
					old = previous
					mode = "hookfunction"
				elseif ok and type(restoreFunction) == "function" then
					-- [FIX-BADPREV] hook terpasang tanpa referensi fungsi lama
					-- (return executor tidak valid) — coba pulihkan agar tidak
					-- meninggalkan __namecall rusak.
					pcall(restoreFunction, target)
				end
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
	-- [FIX-DL] ... kecuali hook direct terverifikasi sudah meng-cover logging
	if not force and (tstate.namecallLoggingRequired or #BlockList > 0
		or (deepCapture and tstate.handler ~= nil and not tstate.directHooksCoverLogging())) then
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
		-- [FIX-DL] ... kecuali hook direct terverifikasi sudah meng-cover logging
		-- semua jalur (namecall cukup dipakai untuk block list saja).
		-- [ENH-5-LIFE] lifecycle tracking butuh __namecall tetap terpasang
		-- (destroy/clone TIDAK dicover direct hook — direct hook hanya
		-- FireServer/InvokeServer/Bindable). Tanpa ini, executor dgn direct
		-- colon hook akan uninstall namecall → destroy/clone tak tercatat.
		-- Dedup logging tetap aman: replacement memakai directCovered.
		if tstate.namecallLoggingRequired or blocking
			or (deepCapture and tstate.handler ~= nil and not tstate.directHooksCoverLogging())
			or (tstate.lifecycleTracking ~= false) then
			return installNamecall(blocking)
		end
		return uninstallNamecall(false)
	end

-- [R1-DEAD] rantai Adonis legacy dihapus di Putaran 1:
-- resolveAdonisEnv / detectAdonis / bypassAdonis / runAdonisBypass.
-- Keempatnya tidak pernah dipanggil (bypass generik hidup di
-- tstate.runGenericBypass, lihat BYPASS-3.2 di bawah).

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
mainFrame.Position = UDim2.new(0.1, 0, 0.24, 0);
mainFrame.Size = UDim2.new(0, 207, 0, 35);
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
	-- [FIX-PCALL] InvokeServer bisa error/timeout (remote tanpa callback
	-- server / server throw) — dulu error propagasi ke handler klik Run/
	-- Loop di Remote Browser. pcall menjaga runner tetap hidup (fire & forget).
	pcall(function()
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
	end)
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
MCPBadge.Text = "API: ..."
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
InfoFrame.Visible = false;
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
InfoButtonsScroll.CanvasSize = UDim2.new(0, 0, 0, 340); -- [PATCH VIS-B11] grid kompak + Bindable/ScriptInfo rows -- [FIX DS-CANVAS] +row ScriptScanner/ClosureSpy -- [MUT-CANVAS] +row MutationBtn (y=310)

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
CondHint.Text = "Match=Type uses typeof(arg). Match=Value uses a Lua expression (42, \"hi\", true) or /text/ for contains-match. Click a row to remove it.";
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
-- [RS-UI] RecipePanel — panel Recipe System (arahan §6: panel sendiri;
-- Script Reader consolidation tidak dipakai sebagai tab generik, jadi
-- pola MCP panel dipakai ulang: title + close + scroll + stat line).
local RecipePanel = Instance.new("Frame")
RecipePanel.Name = "RecipePanel"
RecipePanel.Parent = mainFrame
RecipePanel.BackgroundColor3 = colorSettings.Main.MainBackgroundColor
RecipePanel.BorderColor3 = colorSettings.Main.MainBackgroundColor
RecipePanel.Position = UDim2.new(0, 207, 0, 0)
RecipePanel.Size = UDim2.new(0, 553, 0, 322)
RecipePanel.ZIndex = 40
RecipePanel.Visible = false
local RecipePanelTitle = Instance.new("TextLabel")
RecipePanelTitle.Name = "RecipePanelTitle"
RecipePanelTitle.Parent = RecipePanel
RecipePanelTitle.BackgroundColor3 = colorSettings.Main.HeaderColor
RecipePanelTitle.BorderColor3 = colorSettings.Main.HeaderColor
RecipePanelTitle.Size = UDim2.new(0, 553, 0, 26)
RecipePanelTitle.ZIndex = 41
RecipePanelTitle.Font = Enum.Font.SourceSans
RecipePanelTitle.Text = "Recipe List (Correlation → Actionable)"
RecipePanelTitle.TextColor3 = colorSettings.Main.HeaderTextColor
RecipePanelTitle.TextSize = 17
local RecipeClose = Instance.new("TextButton")
RecipeClose.Name = "RecipeClose"
RecipeClose.Parent = RecipePanel
RecipeClose.Position = UDim2.new(0, 529, 0, 2)
RecipeClose.Size = UDim2.new(0, 22, 0, 22)
RecipeClose.BackgroundColor3 = colorSettings.Main.HeaderColor
RecipeClose.BorderColor3 = colorSettings.Main.HeaderColor
RecipeClose.ZIndex = 41
RecipeClose.Font = Enum.Font.SourceSans
RecipeClose.Text = "X"
RecipeClose.TextColor3 = Color3.fromRGB(0, 0, 0)
RecipeClose.TextSize = 20
local RecipeListScroll = Instance.new("ScrollingFrame")
RecipeListScroll.Name = "RecipeListScroll"
RecipeListScroll.Parent = RecipePanel
RecipeListScroll.BackgroundColor3 = colorSettings.Main.MainBackgroundColor
RecipeListScroll.BorderColor3 = colorSettings.Main.MainBackgroundColor
RecipeListScroll.Position = UDim2.new(0, 14, 0, 34)
RecipeListScroll.Size = UDim2.new(0, 525, 0, 250)
RecipeListScroll.ZIndex = 41
RecipeListScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
RecipeListScroll.ScrollBarThickness = 6
RecipeListScroll.VerticalScrollBarPosition = Enum.VerticalScrollBarPosition.Left
local RecipeStat = Instance.new("TextLabel")
RecipeStat.Name = "RecipeStat"
RecipeStat.Parent = RecipePanel
RecipeStat.Position = UDim2.new(0, 14, 0, 292)
RecipeStat.Size = UDim2.new(0, 525, 0, 22)
RecipeStat.BackgroundColor3 = colorSettings.Main.MainBackgroundColor
RecipeStat.BorderColor3 = colorSettings.Main.MainBackgroundColor
RecipeStat.ZIndex = 41
RecipeStat.Font = Enum.Font.SourceSans
RecipeStat.Text = "recipes: 0"
RecipeStat.TextColor3 = Color3.fromRGB(250, 251, 255)
RecipeStat.TextSize = 13
RecipeStat.TextXAlignment = Enum.TextXAlignment.Left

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
MCPPanelTitle.Text = "Internal API Activity"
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
-- [DEEP-FRAMES]/[DEEP-LOCALS] pill baru: stack terstruktur & locals caller.
local DeepPillFrames = Instance.new("TextButton")
local DeepPillLocals = Instance.new("TextButton")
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
DeepSubtitle.Text = "caller context > stack / frames / upvalues / locals / constants"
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
-- [DEEP-FRAMES]/[DEEP-LOCALS] row pill ditata ulang agar 7 pill muat di
-- lebar 525px (label dipadatkan + gap 4px; total 510px).
local pillDefs = {
	{ obj = DeepPillStack, label = "STACK", off = 0, w = 56 },
	{ obj = DeepPillFrames, label = "FRAMES", off = 60, w = 62 },
	{ obj = DeepPillUps, label = "UPVALUES", off = 126, w = 84 },
	{ obj = DeepPillCons, label = "CONSTANTS", off = 214, w = 92 },
	{ obj = DeepPillInfo, label = "INFO", off = 310, w = 50 },
	{ obj = DeepPillLocals, label = "LOCALS", off = 364, w = 64 },
	-- [PATCH KRITIK D2] ClosureSpy jujur: pill CLOSURE menampilkan ringkasan
	-- closure caller (upv + cons + proto count bila getprotos tersedia).
	{ obj = DeepPillClosure, label = "CLOSURE", off = 432, w = 78 }
}
for _, p in ipairs(pillDefs) do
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

-- [MUT-BTN] toggle master switch mutation (gaya sama dgn
-- ClientEventToggle/PathModeBtn; row baru y=310 di bawah
-- ScriptScan/ClosureSpy). Rule di-set via console API
-- tstate.mutation (arahan: TANPA rule editor UI). Warna ON
-- merah — warning active tool (arahan).
-- [MUT-BTN-LOCAL] tstate field, BUKAN local: main chunk sudah
-- di limit 200 local Luau ([ENH-5-REFACTOR]) — 1 local tombol
-- melebihi budget (terverifikasi parse Lua 5.5 gagal saat
-- local dipakai).
tstate.MutationBtn = Instance.new("TextButton")
tstate.MutationBtn.Name = "MutationBtn"
tstate.MutationBtn.Parent = InfoButtonsScroll
tstate.MutationBtn.BackgroundColor3 = colorSettings.MainButtons.BackgroundColor
tstate.MutationBtn.BorderColor3 = colorSettings.MainButtons.BorderColor
tstate.MutationBtn.Position = UDim2.new(0, 10, 0, 310)
tstate.MutationBtn.Size = UDim2.new(0, 505, 0, 22)
tstate.MutationBtn.ZIndex = 15
tstate.MutationBtn.Font = Enum.Font.SourceSans
tstate.MutationBtn.Text = "Mutation: OFF"
tstate.MutationBtn.TextColor3 = Color3.fromRGB(250, 251, 255)
tstate.MutationBtn.TextSize = 14
return {
	DeepTraceFrame = DeepTraceFrame,
	DeepSubtitle = DeepSubtitle,
	DeepListScroll = DeepListScroll,
	DeepStatus = DeepStatus,
	DeepBtn = DeepBtn,
	DeepClose = DeepClose,
	DeepPillStack = DeepPillStack,
	DeepPillFrames = DeepPillFrames,
	DeepPillLocals = DeepPillLocals,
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
local InfoFrameOpen = false;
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
	-- [DEEP-SER] hard cap kedalaman: tabel bersarang dalam tidak lagi
	-- membuat rekursi tanpa batas. Penanda cycle dikelola penuh oleh
	-- tstate.serializeRoot di entry point (lihat bawah) — nested call
	-- cukup memakai map yang ada.
	if depth > 16 then
		return "--[[max depth]]";
	end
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
		-- [DEEP-SER] cycle-safe: a.b = a tidak lagi infinite-recurse.
		-- Penanda DFS di jalur aktif (weak-key, tidak menahan GC), dilepas
		-- setelah subtree selesai.
		tstate.__serSeen = tstate.__serSeen or setmetatable({}, { __mode = "k" });
		if tstate.__serSeen[v] then
			return "--[[cycle: " .. tostring(v) .. "]]";
		end
		tstate.__serSeen[v] = true;
		-- [DEEP-SER] metatable-aware: tabel dengan __tostring ditandai
		-- (identitas tidak hilang diam-diam).
		local serMt = getmetatable(v);
		local mtMarker = (type(serMt) == "table" and type(rawget(serMt, "__tostring")) == "function")
			and "--[[mt: __tostring]] " or "";
		local serOut = tstate.convertTableToString(v, depth);
		tstate.__serSeen[v] = nil;
		return mtMarker .. serOut;
	elseif type(v) == "userdata" then
		return "(" .. tostring(v) .. ")";
	else
		return tostring(v);
	end;
end;
-- [FIX-GLOB] convertTableToString kini field tstate — tidak lagi menulis
-- ke global env (main chunk tepat di limit 200 local Luau, tanpa local baru).
tstate.convertTableToString = function(tbl, depth)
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
-- [DEEP-SER] serializeRoot: entry point serialisasi yang SELALU mem-bracket
-- penanda cycle (bersih di awal DAN di akhir — termasuk saat error di tengah
-- rekursi). Fix stale marker: reset depth-0 saja tidak menutup entry point
-- depth-1 (buildNamedListTable) — tabel normal bisa salah tampil
-- "--[[cycle]]" setelah serialisasi sebelumnya error & meninggalkan marker.
-- Kompatibel pola pcall(serializeValue, ...): return ok, out.
tstate.serializeRoot = function(v, depth)
	tstate.__serSeen = nil
	local ok, out = pcall(serializeValue, v, depth or 0)
	tstate.__serSeen = nil
	return ok, out
end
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
		-- [DEEP-SER] entry via serializeRoot (bracket cycle-marker penuh)
		local ok, ser = tstate.serializeRoot(value, 0)
		if ok and rule.values[ser] then
			return true
		end
	end
	-- [DEEP-COND] substring rule: nilai berbentuk /teks/ (slash pembuka &
	-- penutup) mencocokkan string arg yang MENGANDUNG teks (plain find).
	-- Disimpan di rule.substrings — terpisah dari rule.values agar tidak
	-- tertukar dengan exact-match yang bentuknya terserialisasi (berkutip).
	if rule.substrings and type(value) == "string" then
		for needle in pairs(rule.substrings) do
			if type(needle) == "string" and needle ~= "" and value:find(needle, 1, true) then
				return true
			end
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
-- [FIX-COND-BLOCK] dispatch tstate utk namecall hook (dideklarasikan
-- SEBELUM local remoteMatchesArgRule lexically visible — lihat
-- installNamecall; pola sama dengan tstate.isRemoteInstanceCheck).
tstate._remoteMatchesArgRule = remoteMatchesArgRule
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
		-- [DEEP-SER] entry point via serializeRoot: bracket cycle-marker
		-- penuh di kedalaman berapa pun (bug stale marker di entry depth-1).
		local ser = select(2, tstate.serializeRoot(list[i], 1))
		lines[(#lines) + 1] = "\t[" .. i .. "] = " .. (ser or "--[[ser error]]") .. ",";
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
local function updateCodeDisplay(remote, args, isClientEvent, callType, results)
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
		-- [ENH-RET] hasil tertangkap (InvokeServer/Bindable:Invoke/
		-- OnClientInvoke) tampil sebagai komentar — sebelumnya results
		-- tercatat di log tapi tidak pernah tampil di panel kode.
		if results and type(results) == "table" then
			if results.error ~= nil then
				text = text .. "\n-- captured error: " .. tostring(results.error)
			else
				local rn = results.n or #results
				if rn > 0 then
					local parts = {}
					for ri = 1, math.min(rn, 4) do
						local okS, s = tstate.serializeRoot(results[ri], 0)
						s = (okS and type(s) == "string") and s or tostring(results[ri])
						if #s > 90 then
							s = s:sub(1, 87) .. "..."
						end
						parts[#parts + 1] = s
					end
					text = text .. "\n-- captured returns: " .. table.concat(parts, ", ")
					if rn > 4 then
						text = text .. " (+" .. (rn - 4) .. " more)"
					end
				end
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
-- [ENH-5-LIFE] expose ke namecall replacement (closure di line ~1169
-- dideklarasikan sebelum local ini lexically visible; field tstate =
-- runtime lookup). Kontrak: pakai helper ini, tidak duplikat logika.
tstate.isRemoteInstanceCheck = isRemoteInstance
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
	for _, v in ipairs(list or {}) do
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
-- [ENH-FIRESIG] replay OnClientEvent tanpa firesignal: fallback
-- getconnections(signal) + :Fire(...) — executor tanpa firesignal kini
-- tetap bisa replay event masuk (RunCode / Spam / bridge.replay).
tstate.fireSignalSafe = function(signal, ...)
	if typeof(signal) ~= "RBXScriptSignal" then
		return false, "not a signal"
	end
	if type(firesignal) == "function" then
		local ok = pcall(firesignal, signal, ...)
		if ok then
			return true, "firesignal"
		end
	end
	if type(getconnections) == "function" then
		local okC, conns = pcall(getconnections, signal)
		if okC and type(conns) == "table" and #conns > 0 then
			local fired = 0
			for i = 1, #conns do
				local c = conns[i]
				if type(c) == "table" and type(c.Fire) == "function" then
					if pcall(c.Fire, c, ...) then
						fired = fired + 1
					end
				end
			end
			if fired > 0 then
				return true, "getconnections:" .. tostring(fired)
			end
		end
	end
	return false, "no way to fire signal (firesignal & getconnections unavailable)"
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
			-- [ENH-FIRESIG] fallback getconnections bila firesignal absen
			tstate.fireSignalSafe(lookingAt.OnClientEvent, table.unpack(a, 1, n))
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
			-- [ENH-COND-IN] Conditions (Ignore/Block per-arg) kini berlaku juga
			-- utk traffic INCOMING OnClientEvent. Event sudah diterima client —
			-- rule di sini menyaring LOG, bukan memblokir kiriman.
			if not remoteMatchesArgRule(re, args, argIgnoreRules)
				and not remoteMatchesArgRule(re, args, argBlockRules) then
				tstate.addToList(true, re, args, nil, "OnClientEvent")
			end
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
		-- [ENH-COND-IN] Conditions (Ignore/Block — remote maupun per-arg)
		-- kini juga menyaring log OnClientInvoke. Callback ASLI tetap
		-- dipanggil — penyaringan hanya memutus LOG, bukan perilaku game.
		local shouldLog = not table.find(IgnoreList, rf) and not table.find(BlockList, rf)
			and not remoteMatchesArgRule(rf, args, argIgnoreRules)
			and not remoteMatchesArgRule(rf, args, argBlockRules)
		local ok, results = pcall(function()
			return table.pack(callback(table.unpack(args, 1, args.n or #args)))
		end)
		invoking = false
		if not ok then
			-- [DEEP-ERRPATH] error = METADATA, bukan return value (konsisten
			-- dengan hook): callback yang throw tidak "mengembalikan" error.
			if shouldLog then
				tstate.addToList(false, rf, args, { n = 0, error = tostring(results) }, "OnClientInvoke")
			end
			error(results)
		end
		if shouldLog then
			tstate.addToList(false, rf, args, results, "OnClientInvoke")
		end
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
		for _, v in ipairs(getRemoteInstances()) do
			if isRemoteEvent(v) then
				attachClientLogger(v);
			end;
		end;
		-- [FIX-CLR2] cek .Connected, bukan sekadar non-nil: "Clear logs"
		-- mendisconnect SEMUA connections (termasuk watcher ini) — bila Clear
		-- dijalankan saat toggle OFF, referensi lokal tetap terisi (stale) &
		-- re-enable berikutnya TIDAK memasang watcher baru -> remote baru
		-- tidak pernah ter-log diam-diam.
		local descConnAlive = false
		if descAddedConn then
			local okC, alive = pcall(function()
				return descAddedConn.Connected
			end)
			descConnAlive = okC and alive == true
		end
		if not descAddedConn or not descConnAlive then
			descAddedConn = game.DescendantAdded:Connect(function(o)
				if logClientEvents and isRemoteEvent(o) then
					attachClientLogger(o);
				end;
			end);
			table.insert(connections, descAddedConn);
		end;
	else
		for remote, c in pairs(clientEventConns) do
			pcall(function()
				c:Disconnect();
			end);
			clientEventConns[remote] = nil
		end;
	end;
end;

local function initClientInvokeLogging()
	for _, v in ipairs(getRemoteInstances()) do
		if isA(v, "RemoteFunction") then
			wrapClientInvoke(v)
		end
	end
	-- [FIX-CLR2] cek .Connected (bukan sekadar non-nil) — referensi stale
	-- setelah "Clear logs" mencegah watcher dipasang ulang saat toggle
	-- dinyalakan kembali (lihat setClientEventLogging).
	local invokeConnAlive = false
	if descAddedInvokeConn then
		local okC, alive = pcall(function()
			return descAddedInvokeConn.Connected
		end)
		invokeConnAlive = okC and alive == true
	end
	if not descAddedInvokeConn or not invokeConnAlive then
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
	for remote, callback in pairs(_origClientInvoke) do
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
	-- [FIX AD-4] stealth mode: pemasangan hook __newindex di-skip saat
	-- stealth (namecall only — 1 permukaan hook).
	-- [FIX AD-1] replacement dibungkus hookClone (C closure di executor
	-- yang mendukung) — konsisten dengan namecall + 3 direct + 2 Bindable.
	if not tstate.newIndexHooked and hookMetaMethod and not tstate.stealthMode then
		local oldNewIndex
		local ok, previous = pcall(hookMetaMethod, game, "__newindex", hookClone(function(self, k, v)
			-- [FIX-PERF] cek termurah duluan: k == "OnClientInvoke" (string
			-- compare) sebelum typeof/IsA — __newindex game adalah hot path
			-- (dipanggil utk SETIAP property assignment di DataModel).
			if k == "OnClientInvoke" and tstate.enabled and logClientEvents
				and not safeCheckCaller() and typeof(self) == "Instance"
				and self:IsA("RemoteFunction") and type(v) == "function" then
				wrapClientInvoke(self)
				return oldNewIndex(self, k, wrapOnClientInvokeCallback(self, v))
			end
			return oldNewIndex(self, k, v)
		end))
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
		-- [ENH-FIRESIG] fallback getconnections bila firesignal absen
		local okF = tstate.fireSignalSafe(lookingAt.OnClientEvent, table.unpack(a, 1, n))
		if not okF then
			ButtonEffect(RunCode, "No signal API")
		end
	else
		-- [FIX-PCALL] InvokeServer bisa error/timeout (remote tanpa
		-- callback server / server throw) — dulu error propagasi ke
		-- handler klik tombol.
		local okCall = pcall(function()
			if isA(lookingAt, "RemoteFunction") then
				lookingAt:InvokeServer(table.unpack(a, 1, n))
			elseif isRemoteEvent(lookingAt) then
				lookingAt:FireServer(table.unpack(a, 1, n))
			end
		end)
		if not okCall then
			ButtonEffect(RunCode, "Call failed")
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
			for i, v in ipairs(remotes) do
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
			for i, v in ipairs(remotes) do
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
		-- [FIX TS-DECOMP-NIL] sebelumnya decompile(remoteScripts[remoteIdx])
		-- dipanggil tanpa cek: bila tidak ada scriptRef tercatat (executor
		-- non-Synapse / getcallingscript unavailable), decompile(nil) throw
		-- -> pcall menelan error & user cuma lihat "Decompilation error".
		-- Sekarang di-guard: tampilkan "Script unavailable" tanpa spinner.
		local scriptRef = remoteScripts[remoteIdx]
		if typeof(scriptRef) ~= "Instance" then
			CopyDecompiled.Text = "Script unavailable";
			CopyDecompiled.TextColor3 = Color3.fromRGB(232, 65, 24);
			task.wait(1.6);
			CopyDecompiled.Text = "Copy decompiled script";
			CopyDecompiled.TextColor3 = Color3.fromRGB(250, 251, 255);
			return;
		end;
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
				setclipboard(decompile(scriptRef));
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
	for _, v in ipairs(RemoteScrollFrame:GetChildren()) do
		if v:IsA("TextButton") and v ~= RemoteButton then
			v:Destroy();
		end;
	end;
	for _, v in ipairs(connections) do
		pcall(function()
			v:Disconnect();
		end);
	end;
	-- [FIX-CLR] reset TABEL connections dulu, lalu re-attach logger incoming
	-- bila aktif. Sebelumnya guard clientEventConns[re] / descAddedConn
	-- mencegah pemasangan ulang: logging OnClientEvent mati diam-diam
	-- setelah Clear padahal toggle UI masih "ON".
	connections = {};
	-- [FIX-CLR2] referensi watcher SELALU di-reset (dulu hanya saat toggle
	-- ON) — referensi stale mencegah watcher dipasang ulang saat toggle
	-- dinyalakan kemudian (lihat setClientEventLogging /
	-- initClientInvokeLogging yang kini juga cek .Connected).
	descAddedConn = nil;
	descAddedInvokeConn = nil;
	if logClientEvents then
		for re in pairs(clientEventConns) do
			clientEventConns[re] = nil;
		end
		enableIncomingHooks();
	end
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
	tstate.visDeepBadges = nil;
	-- [FIX C2-8] stealth: direct hook TIDAK dipasang -> namecall wajib log.
	tstate.namecallLoggingRequired = (tstate.directColonSupported ~= true) or tstate.stealthMode;
	-- [FIX-CLR] reset seleksi + hentikan spam — selaras dengan bridge.clear()
	lookingAt = nil;
	lookingAtArgs = nil;
	lookingAtButton = nil;
	callLocked = false;
	tstate.visLookingAtCallIdx = nil;
	CallsScroll.Visible = false;
	tstate.spamRemote.setEnabled(false);
	refreshBlockNamecall();
	unstacked = {};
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
	for _, c in ipairs(CondListScroll:GetChildren()) do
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
	local function addRow(status, idx, kind, label, rawKey)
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
				-- [FIX-SUBSKEY] rule substring disimpan dengan key MENTAH,
				-- tapi baris menampilkan "/teks/" — dulu delete memakai label
				-- ber-slash sehingga rule substring TIDAK PERNAH terhapus saat
				-- barisnya diklik.
				local delKey = rawKey or label
				if kind == "type" then
					rules[idx].types[delKey] = nil
				elseif kind == "subs" then
					-- [DEEP-COND] hapus rule substring
					if rules[idx].substrings then
						rules[idx].substrings[delKey] = nil
					end
				else
					rules[idx].values[delKey] = nil
				end
				-- [DEEP-COND] rule juga dianggap kosong bila substrings kosong
				if not next(rules[idx].types) and not next(rules[idx].values)
					and not next(rules[idx].substrings or {}) then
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
		for idx, rule in pairs(bRules) do
			for t in pairs(rule.types) do addRow("Block", idx, "type", t) end
			for v in pairs(rule.values) do addRow("Block", idx, "value", v) end
			-- [DEEP-COND] tampilkan rule substring sebagai /teks/
			for s in pairs(rule.substrings or {}) do addRow("Block", idx, "subs", "/" .. s .. "/", s) end
		end
	end
	local iRules = argIgnoreRules[remote]
	if iRules then
		for idx, rule in pairs(iRules) do
			for t in pairs(rule.types) do addRow("Ignore", idx, "type", t) end
			for v in pairs(rule.values) do addRow("Ignore", idx, "value", v) end
			-- [DEEP-COND] tampilkan rule substring sebagai /teks/
			for s in pairs(rule.substrings or {}) do addRow("Ignore", idx, "subs", "/" .. s .. "/", s) end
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
		-- [DEEP-COND] /teks/ = rule substring (contains-match, plain find),
		-- disimpan di rule.substrings — BUKAN exact-match serialized values.
		if #raw > 2 and raw:sub(1, 1) == "/" and raw:sub(-1) == "/" then
			local needle = raw:sub(2, -2)
			if needle == "" then
				ButtonEffect(CondAddBtn, "Bad value")
				return
			end
			rule.substrings = rule.substrings or {}
			rule.substrings[needle] = true
			ButtonEffect(CondAddBtn, "Added")
			refreshConditionsList()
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
			-- [DEEP-SER] entry via serializeRoot (bracket cycle-marker penuh)
			ser = select(2, tstate.serializeRoot(val, 0))
		end
		if not ser or ser == "" then
			-- fallback: anggap input mentah sebagai literal string
			ser = select(2, tstate.serializeRoot(raw, 0))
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
local DeepPillFrames = Deep.DeepPillFrames
local DeepPillLocals = Deep.DeepPillLocals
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
	DeepPillFrames.TextColor3 = (mode == "FRAMES") and Color3.fromRGB(0, 209, 178) or Color3.fromRGB(139, 148, 158)
	DeepPillLocals.TextColor3 = (mode == "LOCALS") and Color3.fromRGB(0, 209, 178) or Color3.fromRGB(139, 148, 158)
	DeepPillUps.TextColor3 = (mode == "UPVALUES") and Color3.fromRGB(0, 209, 178) or Color3.fromRGB(139, 148, 158)
	DeepPillClosure.TextColor3 = (mode == "CLOSURE") and Color3.fromRGB(0, 209, 178) or Color3.fromRGB(139, 148, 158)
	DeepPillCons.TextColor3 = (mode == "CONSTANTS") and Color3.fromRGB(0, 209, 178) or Color3.fromRGB(139, 148, 158)
	DeepPillInfo.TextColor3 = (mode == "INFO") and Color3.fromRGB(0, 209, 178) or Color3.fromRGB(139, 148, 158)
end
local function refreshDeepPanel()
	for _, c in ipairs(DeepListScroll:GetChildren()) do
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
		-- [DEEP-FRAMES]/[DEEP-LOCALS] hitungan locals & frames ikut tampil
		-- [DEEP-FRAMES+] frame internal vs user dibedakan
		local userFrames = 0
		for _, fr in ipairs(ctx.frames or {}) do
			if not fr.internal then
				userFrames = userFrames + 1
			end
		end
		deepRow(DeepListScroll, n, "upvalues: " .. tostring(ctx.upvalues and #ctx.upvalues or 0) .. "   constants: " .. tostring(ctx.constants and #ctx.constants or 0) .. "   locals: " .. tostring(ctx.locals and #ctx.locals or 0) .. "   frames: " .. tostring(ctx.frames and #ctx.frames or 0) .. " (user " .. userFrames .. ")")
		n = n + 22
		deepRow(DeepListScroll, n, ctx.stack and ("stack captured (" .. #ctx.stack .. " chars)") or "stack unavailable")
		n = n + 22
		-- [DEEP-SRCCTX] ±2 baris source di sekitar ctx.line (decompiled, approx)
		if ctx.sourceContext and #ctx.sourceContext > 0 then
			deepRow(DeepListScroll, n, nil, '<font color="#8B94A0">source context (decompiled, approx):</font>')
			n = n + 17
			for _, sl in ipairs(ctx.sourceContext) do
				local sText = tostring(sl.text or "")
				if #sText > 90 then
					sText = sText:sub(1, 87) .. "..."
				end
				local sMark = (sl.n == ctx.line) and ">" or " "
				deepRow(DeepListScroll, n, nil, string.format('<font color="%s">%s%d | %s</font>', (sl.n == ctx.line) and "#00D1B2" or "#8B94A0", sMark, sl.n, deepEscape(sText)))
				n = n + 17
			end
		end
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
	elseif deepPillMode == "FRAMES" then
		-- [DEEP-FRAMES] render frame-by-frame (name @ source:line).
		-- [DEEP-FRAMES+]/[DEEP-LOCALS+] frame internal (spy/wrapper) digelapkan
		-- & ditandai "i"; frame user menampilkan locals-nya (max 4, dipotong).
		-- [FIX FRLOCALS-STATE] frame TANPA locals kini menampilkan alasannya
		-- (unmapped / partial / failed) — bukan diam-diam kosong.
		if ctx.frames and #ctx.frames > 0 then
			for i, fr in ipairs(ctx.frames) do
				local fcol = fr.internal and "#6E7681" or "#00D1B2"
				deepRow(DeepListScroll, n, nil, string.format('<font color="%s">[%d]%s</font> %s @ %s:%d', fcol, i, fr.internal and "i" or "", deepEscape(fr.name), deepEscape(fr.source), fr.line or -1))
				n = n + 19
				if fr.locals and #fr.locals > 0 then
					local parts = {}
					for li = 1, math.min(#fr.locals, 4) do
						local lv = select(2, tstate.serializeRoot(fr.locals[li].value, 0))
						if not lv or lv == "" then
							lv = tostring(fr.locals[li].value)
						end
						if #lv > 40 then
							lv = lv:sub(1, 37) .. "..."
						end
						parts[#parts + 1] = deepEscape(fr.locals[li].name) .. "=" .. deepEscape(lv)
					end
					local extra = (#fr.locals > 4) and (", +" .. (#fr.locals - 4) .. " more") or ""
					deepRow(DeepListScroll, n, nil, '<font color="#8B94A0"> - ' .. table.concat(parts, ", ") .. extra .. "</font>")
					n = n + 17
				elseif fr.localsState == "unmapped" then
					deepRow(DeepListScroll, n, nil, '<font color="#6E7681"> - locals unmapped (frame beyond level calibration)</font>')
					n = n + 17
				elseif fr.localsState == "partial" or fr.localsState == "failed" then
					deepRow(DeepListScroll, n, nil, '<font color="#D17A00"> - locals ' .. fr.localsState .. ' (debug.getlocal error on this frame)</font>')
					n = n + 17
				end
				if n > 600 then
					deepRow(DeepListScroll, n, "// ... truncated")
					n = n + 19
					break
				end
			end
		else
			deepRow(DeepListScroll, n, "// no structured frames (debug.info unavailable?)")
			n = n + 22
		end
	elseif deepPillMode == "LOCALS" then
		-- [DEEP-LOCALS] render locals frame caller (name = serialized value)
		if ctx.locals and #ctx.locals > 0 then
			for i, loc in ipairs(ctx.locals) do
				local vser = select(2, tstate.serializeRoot(loc.value, 0))
				if not vser or vser == "" then
					vser = tostring(loc.value)
				end
				if #vser > 90 then
					vser = vser:sub(1, 87) .. "..."
				end
				deepRow(DeepListScroll, n, nil, string.format('<font color="#00D1B2">[%d]</font> <font color="#8B94A0">%s</font> = %s', i, deepEscape(loc.name), deepEscape(vser)))
				n = n + 19
				if n > 600 then
					deepRow(DeepListScroll, n, "// ... truncated")
					n = n + 19
					break
				end
			end
		elseif ctx.localsState == "unavailable" then
			deepRow(DeepListScroll, n, "// locals unavailable (debug.getlocal / getlocals not present)")
			n = n + 22
		else
			deepRow(DeepListScroll, n, "// no locals captured in caller frame")
			n = n + 22
		end
	elseif deepPillMode == "UPVALUES" then
		if ctx.upvalues and #ctx.upvalues > 0 then
			for i, u in ipairs(ctx.upvalues) do
				local vser = select(2, tstate.serializeRoot(u.value, 0))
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
		for _, line in ipairs(closureRows) do
			deepRow(DeepListScroll, n, nil, '<font color="#00D1B2">' .. deepEscape(line) .. '</font>')
			n = n + 19
		end
	end
	DeepListScroll.CanvasSize = UDim2.new(0, 0, 0, n + 12)
	DeepStatus.Text = string.format("call #%s | ctx: %s  |  %d upv  %d cons  %d loc", tostring(tstate.visLookingAtCallIdx or "last"), tostring(ctx.status or (ctx.ok and "OK" or "FAIL")), ctx.upvalues and #ctx.upvalues or 0, ctx.constants and #ctx.constants or 0, ctx.locals and #ctx.locals or 0)
end
-- [SR-16] Script Reader consolidation: DeepBtn kini tombol TUNGGAL
-- "Script Reader" — membuka container konsolidasi (4 section), bukan lagi
-- hanya Deep Trace. Tab default: CALLER CONTEXT bila ada remote terpilih,
-- GAME SCRIPTS bila belum (section itu tidak butuh remote terpilih).
tstate._deepOpen = function()
	if lookingAt then
		DeepSubtitle.Text = "caller context of " .. tostring(lookingAt.Name)
	else
		DeepSubtitle.Text = "caller context — select a remote first"
	end
	InfoFrame.Visible = false
	DeepTraceFrame.Visible = true
	deepSetPill(deepPillMode)
	refreshDeepPanel()
end
DeepBtn.Text = "Script Reader"
DeepBtn.MouseButton1Click:Connect(function()
	if type(tstate.visOpenScriptReader) == "function" then
		tstate.visOpenScriptReader(lookingAt and "ctx" or "scripts")
	else
		-- container belum dibangun (partial load) — fallback perilaku lama.
		tstate._deepOpen()
	end
end)
DeepClose.MouseButton1Click:Connect(function()
	DeepTraceFrame.Visible = false
	InfoFrame.Visible = true
end)
DeepPillStack.MouseButton1Click:Connect(function()
	deepSetPill("STACK")
	refreshDeepPanel()
end)
DeepPillFrames.MouseButton1Click:Connect(function()
	deepSetPill("FRAMES")
	refreshDeepPanel()
end)
DeepPillLocals.MouseButton1Click:Connect(function()
	deepSetPill("LOCALS")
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
	for _, c in ipairs(CallsScroll:GetChildren()) do
		if c:IsA("TextButton") and c ~= CallButton then
			c:Destroy()
		end
	end
	local list = remoteLogs[idx] or {}
	local offset = 10
	for i, data in ipairs(list) do
		local btn = CallButton:Clone()
		btn.Name = "CallItem"
		btn.Parent = CallsScroll
		btn.Visible = true
		btn.Position = UDim2.new(0, 10, 0, offset)
		-- [DEEP-ERRPATH]/[DEEP-TIME] tandai call error & burst di label tombol
		local errMark = (data.results and data.results.error) and " (error)" or ""
		local burstMark = data.burst and " (burst)" or ""
		btn.Text = ("Call #%d [%s]%s%s"):format(i, callTypeLabel(data), errMark, burstMark)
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
			local bridge = tstate.api or tstate.mcp -- [FIX C4-17] alias API dulu
			if type(bridge) == "table" and type(bridge.replay) == "function" then
				local res = bridge.replay(idx, i, 1)
				ButtonEffect(btn, res and res.ok and "Replayed!" or "Replay fail")
			else
				ButtonEffect(btn, "No API")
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
			updateCodeDisplay(remote, data.args, data.isClientEvent, data.callType, data.results)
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
		mainFrame.Size = UDim2.new(0, 760, 0, 35)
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
		updateCodeDisplay(remote, lookingAtArgs, lookingAtIsClientEvent, last and last.callType or nil, last and last.results or nil)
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
-- [FIX-IDSAFE] elevasi identity kini pcall + capability-caching: beberapa
-- executor melempar error dari setidentity(7) (permission) — dulu error itu
-- kabur dari FindRemote/addToList & mematikan SEMUA logging. Gagal sekali
-- -> elevasi dinonaktifkan permanen (no-op), logging tetap jalan.
tstate._idGet = function()
	local getFn = syn and syn.get_thread_identity or getidentity or getthreadidentity
	if type(getFn) ~= "function" then
		return 2
	end
	local ok, v = pcall(getFn)
	if not ok or type(v) ~= "number" then
		return 2
	end
	return v
end
tstate._idSet = function(level)
	if tstate._idElevationBroken then
		return
	end
	local setFn = syn and syn.set_thread_identity or setidentity or setthreadidentity
	if type(setFn) ~= "function" then
		return
	end
	local ok = pcall(setFn, level)
	if not ok then
		tstate._idElevationBroken = true
	end
end
-- [FIX-UNSTACK] perbandingan args BERDASARKAN ISI (bukan referensi):
-- mode unstacked dulu membandingkan remoteArgs[index] == args — args
-- selalu tabel BARU per call, jadi args identik TIDAK PERNAH menumpuk
-- (tiap call = baris baru; loop FindRemote jadi dead code). Sekarang isi
-- dibandingkan: rawequal utk nilai, __eq (pcall) utk userdata Roblox,
-- deep-compare utk tabel dengan cycle-guard & depth cap. Hanya indeks
-- 1..n yang dibandingkan — field .n/.deep bukan bagian data.
tstate.argsEquivalent = function(a, b)
	if a == b then
		return true
	end
	if type(a) ~= "table" or type(b) ~= "table" then
		local ok, eq = pcall(function()
			return a == b
		end)
		return ok and eq == true
	end
	local an = (type(a.n) == "number") and a.n or #a
	local bn = (type(b.n) == "number") and b.n or #b
	if an ~= bn then
		return false
	end
	local seen = {}
	local function eqv(x, y, depth)
		if x == y then
			return true
		end
		local tx, ty = type(x), type(y)
		if tx ~= ty then
			return false
		end
		if tx ~= "table" then
			local ok, eq = pcall(function()
				return x == y
			end)
			return ok and eq == true
		end
		if depth > 6 or seen[x] or seen[y] then
			return false
		end
		-- tabel dengan __eq (wrapper Vector3-like / userdata): pakai
		-- semantik __eq, bukan perbandingan struktural.
		local okMt, mtx = pcall(getmetatable, x)
		if okMt and type(mtx) == "table" and rawget(mtx, "__eq") ~= nil then
			local ok, eq = pcall(function()
				return x == y
			end)
			return ok and eq == true
		end
		seen[x] = true
		seen[y] = true
		-- bandingkan SEMUA pasangan kunci (array + hash): perbandingan
		-- hanya-indeks membuat tabel hash-only ({coins=1} vs {coins=2})
		-- salah dianggap sama.
		local cnt = 0
		local same = true
		for k, v in pairs(x) do
			cnt = cnt + 1
			if y[k] == nil or not eqv(v, y[k], depth + 1) then
				same = false
				break
			end
		end
		if same then
			local cnty = 0
			for _ in pairs(y) do
				cnty = cnty + 1
			end
			same = (cnty == cnt)
		end
		seen[x] = nil
		seen[y] = nil
		return same
	end
	for i = 1, an do
		if not eqv(a[i], b[i], 0) then
			return false
		end
	end
	return true
end
local function FindRemote(remote, args)
	local currentIdentity = tstate._idGet();
	tstate._idSet(7);
	local foundIndex = nil;
	if table.find(unstacked, remote) then
		for index, value in ipairs(remotes) do
			if value == remote and tstate.argsEquivalent(remoteArgs[index], args) then
				foundIndex = index;
				break;
			end;
		end;
	else
		foundIndex = table.find(remotes, remote);
	end;
	tstate._idSet(currentIdentity);
	return foundIndex;
end;
-- [PATCH 3 lanjutan + PATCH 5a] addToList: getcallingscript aman + attribute index
-- [FIX-GLOB] addToList kini field tstate — bukan global env. Main chunk
-- sudah TEPAT di limit 200 local Luau, jadi tidak memakai local baru.
-- [FIX-ID] body dibungkus pcall: error di tengah body tidak lagi membocorkan
-- thread identity 7 — restore dijalankan SEBELUM error di-raise ulang.
tstate.addToList = function(event, remote, argsPack, results, callType)
	-- [FIX-IDSAFE] elevasi identity via helper pcall-safe (lihat FindRemote):
	-- executor yang melempar error dari setidentity tidak lagi mematikan
	-- seluruh logging (dulu error kabur ke handler & SEMUA log mati).
	local currentId = tstate._idGet()
	tstate._idSet(7)
	local okBody, errBody = pcall(function()
	if not remote then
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
	-- [DEEP-TIME] timestamp + deteksi burst per remote (monotonic os.clock):
	-- call beruntun < 50ms pada remote sama = burst (>= 5 rapid berturut).
	-- Metadata saja (entry.t / entry.burst) — tidak mengubah kebijakan log.
	local nowT = os.clock()
	tstate.burst = tstate.burst or setmetatable({}, { __mode = "k" })
	local bState = tstate.burst[remote]
	if not bState then
		bState = { count = 0 }
		tstate.burst[remote] = bState
	end
	if bState.lastT and (nowT - bState.lastT) < 0.05 then
		bState.count = (bState.count or 0) + 1
	else
		bState.count = 0
	end
	bState.lastT = nowT
	bState.flag = (bState.count or 0) >= 5
	local i = FindRemote(remote, args)
	if not i then
		table.insert(remotes, remote)
		local newIdx = #remotes
		local rButton = clone(RemoteButton)
		remoteButtons[newIdx] = rButton.Number
		remoteArgs[newIdx] = args
		local scriptRef = nil
		-- [FIX ASYNC-SCRIPT #2] jalur logging utama (namecall + direct hook)
		-- memanggil addToList dari DALAM task.spawn — stack caller remote
		-- sudah hilang, getcallingscript() di sana mengembalikan context
		-- thread (nil), BUKAN script pemanggil remote. Script caller yang
		-- benar sudah disimpan captureDeepContext secara SINKRON di hook:
		-- ctx.callerScript (getCallingScript) / ctx.callerEnvScript (env).
		if type(args.deep) == "table" then
			local d = args.deep
			if typeof(d.callerScript) == "Instance" then
				scriptRef = d.callerScript
			elseif typeof(d.callerEnvScript) == "Instance" then
				scriptRef = d.callerEnvScript
			end
		end
		-- [FIX U2-CAPS #6] getcallingscript diperiksa lewat kapabilitasnya
		-- sendiri — ketersediaan decompile TIDAK menjadi syarat. Jalur
		-- synchronous (OnClientEvent/OnClientInvoke) masih memakai API ini.
		if not scriptRef and tstate.capabilities and tstate.capabilities.callingScript then
			local okScript, s = pcall(getcallingscript)
			if okScript and typeof(s) == "Instance" then scriptRef = s end
		end
		remoteScripts[newIdx] = scriptRef or rawget(getfenv(0), "script")
		remoteLogs[newIdx] = { { args = args, results = results, isClientEvent = isClientEvent, callType = callType, deep = args.deep, t = nowT, burst = bState.flag } }
		rButton:SetAttribute("ArchelonSpyRemoteIndex", newIdx)
		rButton.Parent = RemoteScrollFrame
		rButton.Visible = true
		local numberTextsize = MeasureText(rButton.Number.Text, rButton.Number.TextSize, rButton.Number.Font)
		rButton.RemoteName.Position = UDim2.new(0, numberTextsize.X + 10, 0, 0)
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
				db.Position = UDim2.new(0, 178, 0, 4)
				db.Size = UDim2.new(0, 24, 0, 18)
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
				db.Visible = (type(lastCtx) == "table" and lastCtx.fullOk == true)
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
		rButton.Position = UDim2.new(0.0912, 0, 0, buttonOffset)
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
		table.insert(list, { args = args, results = results, isClientEvent = isClientEvent, callType = callType, deep = args.deep, t = nowT, burst = bState.flag })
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
				db.Visible = (type(lastCtx) == "table" and lastCtx.fullOk == true)
			end
		end
		local numberTextsize = MeasureText(remoteButtons[i].Text, remoteButtons[i].TextSize, remoteButtons[i].Font)
		if remoteButtons[i].Parent then
			remoteButtons[i].Parent.RemoteName.Position = UDim2.new(0, numberTextsize.X + 10, 0, 0)
			remoteButtons[i].Parent.RemoteName.Size = UDim2.new(0, math.max(20, 149 - numberTextsize.X), 0, 26)
		end
		remoteArgs[i] = args
		if not callLocked and lookingAt and lookingAt == remote and lookingAtButton == remoteButtons[i] and InfoFrame.Visible then
			local last = list[#list]
			if last then
				lookingAtArgs = last.args
				lookingAtIsClientEvent = last.isClientEvent
				updateCodeDisplay(remote, lookingAtArgs, lookingAtIsClientEvent, last.callType, last.results)
			else
				updateCodeDisplay(remote, remoteArgs[i], false, nil)
			end
		end
	end
	end) -- [FIX-ID] akhir body pcall
	tstate._idSet(currentId)
	if not okBody then
		error(errBody, 0)
	end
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

-- [MUT-HANDLER] toggle mutationEnabled + update text/warna.
-- JANGAN auto-clear rules saat OFF (arahan: user bisa toggle
-- off/on tanpa setup ulang). tstate field semua (limit 200
-- local main-chunk, lihat [MUT-BTN-LOCAL]).
tstate.updateMutationBtn = function()
	if type(tstate.MutationBtn) == "userdata" or type(tstate.MutationBtn) == "table" then
		if tstate.mutationEnabled then
			tstate.MutationBtn.Text = "Mutation: ON"
			tstate.MutationBtn.TextColor3 = Color3.fromRGB(255, 100, 100)
		else
			tstate.MutationBtn.Text = "Mutation: OFF"
			tstate.MutationBtn.TextColor3 = Color3.fromRGB(250, 251, 255)
		end
	end
end
tstate.MutationBtn.MouseButton1Click:Connect(function()
	tstate.mutationEnabled = not tstate.mutationEnabled
	tstate.updateMutationBtn()
end)
ImageButton.MouseButton1Click:Connect(function()
	BrowserHeader.Visible = not BrowserHeader.Visible;
	if not BrowserHeader.Visible then
		return;
	end;
	browseRemotes = {};
	for _, v in ipairs(getRemoteInstances()) do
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
		mainFrame.Size = UDim2.new(0, 760, 0, 35);
		OpenInfoFrame.Text = "<";
	elseif RemoteScrollFrame.Visible then
		mainFrame.Size = UDim2.new(0, 207, 0, 35);
		OpenInfoFrame.Text = ">";
	end;
	InfoFrame.Visible = not InfoFrame.Visible;
	InfoFrameOpen = not InfoFrameOpen;
end);
Minimize.MouseButton1Click:Connect(function()
	if RemoteScrollFrame.Visible then
		mainFrame.Size = UDim2.new(0, 207, 0, 35);
		OpenInfoFrame.Text = "<";
		InfoFrame.Visible = false;
	elseif InfoFrameOpen then
		mainFrame.Size = UDim2.new(0, 760, 0, 35);
		OpenInfoFrame.Text = "<";
		InfoFrame.Visible = true;
	else
		mainFrame.Size = UDim2.new(0, 207, 0, 35);
		OpenInfoFrame.Text = ">";
		InfoFrame.Visible = false;
	end;
	RemoteScrollFrame.Visible = not RemoteScrollFrame.Visible;
end);
-- [FIX-KB] keybind dipindah ke tstate.infraConnections ("Clear logs"
-- mendisconnect semua `connections` — dulu toggle GUI mati permanen
-- setelah Clear) + jangan toggle saat fokus mengetik di TextBox.
tstate.textboxHasFocus = function()
	local ok, box = pcall(function()
		return (ClonedService("UserInputService")):GetFocusedTextBox()
	end)
	return ok and box ~= nil
end
table.insert(tstate.infraConnections, mouse.KeyDown:Connect(function(key)
	if tstate.textboxHasFocus() then
		return
	end
	if key:lower() == settings.Keybind:lower() then
		ArchelonSpyGUI.Enabled = not ArchelonSpyGUI.Enabled;
	end;
end));
-- [FIX C2-8] STEALTH MODE (default OFF): tstate.stealthMode = true sebelum
-- eksekusi (atau runtime via tstate.setStealthMode(true)) -> HANYA hook
-- __namecall yang dipasang; 3 direct hook + 2 Bindable hook + __newindex
-- di-skip (1 permukaan hook vs 7). Trade-off: logging pindah otomatis ke
-- namecall (directHookState.* tetap false -> directCovered false);
-- dot-call remote TIDAK ter-cover (documented trade-off stealth).
if tstate.stealthMode == nil then
	tstate.stealthMode = false
end
if tstate.directColonSupported == nil then
	-- [FIX C2-8] stealth: SKIP probe direct (hook transien + restore) —
	-- permukaan hook minimal; hasil probe tak relevan (directHookState.*
	-- tetap false -> directCovered selalu false di namecall wrapper).
	tstate.directColonSupported = (not tstate.stealthMode) and probeDirectNamecall() or false
end
-- [FIX C2-8] dalam stealth direct hook TIDAK dipasang — namecall wajib
-- logging TANPA melihat hasil probe (directColonSupported dipaksa false).
tstate.namecallLoggingRequired = (tstate.directColonSupported ~= true) or tstate.stealthMode
-- [FIX AD-4] direct hook install di-extract jadi fungsi REUSABLE: dipakai
-- saat load (bila tidak stealth) DAN saat tstate.setStealthMode(false)
-- memasang ulang — tidak duplikat kode. Guard per-hook (directHookState.*)
-- membuatnya idempoten (aman dipanggil berkali-kali).
tstate.installDirectHooks = function()
if not directHookState.fireServer and hookFunction then
	local oldFireServer
	local hookedFireServer = hookClone(function(self, ...)
		if tstate.enabled and typeof(self) == "Instance" and isRemoteEvent(self) and not safeCheckCaller() then
			if table.find(BlockList, self) then
				return
			end
			-- [FIX C2-11] latency accounting — mulai setelah block check
			-- (call yang di-block tidak menambah statistik; lihat namecall).
			local lat0 = os.clock()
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
			-- [MUT-WIRE-DIRECT] mutation di direct hook juga: di
			-- executor dgn direct hook covering, namecall SKIP capture
			-- (directCovered) — tanpa wire ini mutation diam-diam
			-- mati. Timing sama: sebelum old dipanggil (arahan).
			pcall(tstate._applyMutationRules, deep)
			-- [FIX C2-10] tstate.pcallOld (default true): false -> old()
			-- LANGSUNG tanpa pcall — frame pcall tidak terlihat di stack
			-- selama yield (vektor B7); konsekuensi [DEEP-ERRPATH] hilang.
			-- [DEEP-ERRPATH] log juga jalur ERROR lalu rethrow (lihat
			-- installNamecall) — error disimpan sbg metadata results.error.
			local results
			local rethrow
			if tstate.pcallOld == false then
				results = table.pack(oldFireServer(self, ...))
			else
				local packed = table.pack(pcall(oldFireServer, self, ...))
				if packed[1] then
					results = table.pack(table.unpack(packed, 2, packed.n))
				else
					-- [DEEP-ERRPATH] error = METADATA, bukan return value —
					-- remote yang throw tidak "mengembalikan" string error.
					results = table.pack()
					results.error = tostring(packed[2])
					rethrow = packed[2]
				end
			end
			if deep then
				args.deep = deep
			end
			if tstate.handler then
				-- [FIX C2-12] dispatch via tstate._dispatchHandler (default
				-- task.spawn per call; asyncDispatch=true -> queue + 1 coroutine).
				tstate._dispatchHandler(function()
					return tstate.handler(self, "fireserver", args, results)
				end)
			end
			local HL = tstate.hookLatency
			if HL then
				local dt = os.clock() - lat0
				HL.count = HL.count + 1
				HL.total = HL.total + dt
				if dt > HL.max then
					HL.max = dt
				end
			end
			if rethrow ~= nil then
				error(rethrow, 0)
			end
			return table.unpack(results, 1, results.n)
		end
		return oldFireServer(self, ...)
	end)
	local ok, previous = pcall(hookFunction, baseFireServer, hookedFireServer)
	if ok and type(previous) == "function" then
		oldFireServer = previous
		-- [FIX C2-15] referensi old-hook via accessor (default tstate;
		-- stealthRefStore="shared" -> pindah ke shared, jauh dari getgenv scan).
		if tstate._refGet("oldFireServer") == nil then
			tstate._refSet("oldFireServer", previous)
		end
		directHookState.fireServer = true
	elseif ok and type(restoreFunction) == "function" then
		-- [FIX-BADPREV] hook terpasang TANPA referensi fungsi lama (return
		-- executor tidak valid) — replacement kita akan error "call nil" di
		-- setiap FireServer game-wide. Pulihkan secepatnya.
		pcall(restoreFunction, baseFireServer)
	end
end
if not directHookState.unreliableFireServer and hookFunction and type(baseUnreliableFireServer) == "function" then
	local oldUnreliableFireServer
	local hookedUnreliableFireServer = hookClone(function(self, ...)
		if tstate.enabled and typeof(self) == "Instance" and isRemoteEvent(self) and not safeCheckCaller() then
			if table.find(BlockList, self) then
				return
			end
			-- [FIX C2-11] latency accounting (lihat hookedFireServer).
			local lat0 = os.clock()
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
			-- [MUT-WIRE-DIRECT] mutation di direct hook juga: di
			-- executor dgn direct hook covering, namecall SKIP capture
			-- (directCovered) — tanpa wire ini mutation diam-diam
			-- mati. Timing sama: sebelum old dipanggil (arahan).
			pcall(tstate._applyMutationRules, deep)
			-- [FIX C2-10] tstate.pcallOld (default true): false -> old()
			-- LANGSUNG tanpa pcall — frame pcall tidak terlihat selama
			-- yield (vektor B7); konsekuensi [DEEP-ERRPATH] hilang.
			-- [DEEP-ERRPATH] log juga jalur ERROR lalu rethrow (lihat
			-- installNamecall) — error disimpan sbg metadata results.error.
			local results
			local rethrow
			if tstate.pcallOld == false then
				results = table.pack(oldUnreliableFireServer(self, ...))
			else
				local packed = table.pack(pcall(oldUnreliableFireServer, self, ...))
				if packed[1] then
					results = table.pack(table.unpack(packed, 2, packed.n))
				else
					-- [DEEP-ERRPATH] error = METADATA, bukan return value —
					-- remote yang throw tidak "mengembalikan" string error.
					results = table.pack()
					results.error = tostring(packed[2])
					rethrow = packed[2]
				end
			end
			if deep then
				args.deep = deep
			end
			if tstate.handler then
				-- [FIX C2-12] dispatch via tstate._dispatchHandler.
				tstate._dispatchHandler(function()
					return tstate.handler(self, "fireserver", args, results)
				end)
			end
			local HL = tstate.hookLatency
			if HL then
				local dt = os.clock() - lat0
				HL.count = HL.count + 1
				HL.total = HL.total + dt
				if dt > HL.max then
					HL.max = dt
				end
			end
			if rethrow ~= nil then
				error(rethrow, 0)
			end
			return table.unpack(results, 1, results.n)
		end
		return oldUnreliableFireServer(self, ...)
	end)
	local ok, previous = pcall(hookFunction, baseUnreliableFireServer, hookedUnreliableFireServer)
	if ok and type(previous) == "function" then
		oldUnreliableFireServer = previous
		-- [FIX C2-15] referensi old-hook via accessor (default tstate).
		if tstate._refGet("oldUnreliableFireServer") == nil then
			tstate._refSet("oldUnreliableFireServer", previous)
		end
		directHookState.unreliableFireServer = true
	elseif ok and type(restoreFunction) == "function" then
		-- [FIX-BADPREV] lihat hookedFireServer — pulihkan hook rusak.
		pcall(restoreFunction, baseUnreliableFireServer)
	end
end
if not directHookState.invokeServer and hookFunction then
	local oldInvokeServer
	local hookedInvokeServer = hookClone(function(self, ...)
		if tstate.enabled and typeof(self) == "Instance" and isA(self, "RemoteFunction") and not safeCheckCaller() then
			if table.find(BlockList, self) then
				return nil
			end
			-- [FIX C2-11] latency accounting (lihat hookedFireServer).
			local lat0 = os.clock()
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
			-- [MUT-WIRE-DIRECT] mutation di direct hook juga: di
			-- executor dgn direct hook covering, namecall SKIP capture
			-- (directCovered) — tanpa wire ini mutation diam-diam
			-- mati. Timing sama: sebelum old dipanggil (arahan).
			pcall(tstate._applyMutationRules, deep)
			-- [FIX C2-10] tstate.pcallOld (default true): false -> old()
			-- LANGSUNG tanpa pcall — frame pcall tidak terlihat selama
			-- yield InvokeServer (vektor B7); konsekuensi [DEEP-ERRPATH]
			-- hilang.
			-- [DEEP-ERRPATH] log juga jalur ERROR lalu rethrow (lihat
			-- installNamecall) — error disimpan sbg metadata results.error.
			local results
			local rethrow
			if tstate.pcallOld == false then
				results = table.pack(oldInvokeServer(self, ...))
			else
				local packed = table.pack(pcall(oldInvokeServer, self, ...))
				if packed[1] then
					results = table.pack(table.unpack(packed, 2, packed.n))
				else
					-- [DEEP-ERRPATH] error = METADATA, bukan return value —
					-- remote yang throw tidak "mengembalikan" string error.
					results = table.pack()
					results.error = tostring(packed[2])
					rethrow = packed[2]
				end
			end
			if deep then
				args.deep = deep
			end
			if tstate.handler then
				-- [FIX C2-12] dispatch via tstate._dispatchHandler.
				tstate._dispatchHandler(function()
					return tstate.handler(self, "invokeserver", args, results)
				end)
			end
			local HL = tstate.hookLatency
			if HL then
				local dt = os.clock() - lat0
				HL.count = HL.count + 1
				HL.total = HL.total + dt
				if dt > HL.max then
					HL.max = dt
				end
			end
			if rethrow ~= nil then
				error(rethrow, 0)
			end
			return table.unpack(results, 1, results.n)
		end
		return oldInvokeServer(self, ...)
	end)
	local ok, previous = pcall(hookFunction, baseInvokeServer, hookedInvokeServer)
	if ok and type(previous) == "function" then
		oldInvokeServer = previous
		-- [FIX C2-15] referensi old-hook via accessor (default tstate).
		if tstate._refGet("oldInvokeServer") == nil then
			tstate._refSet("oldInvokeServer", previous)
		end
		directHookState.invokeServer = true
	elseif ok and type(restoreFunction) == "function" then
		-- [FIX-BADPREV] lihat hookedFireServer — pulihkan hook rusak.
		pcall(restoreFunction, baseInvokeServer)
	end
end
end -- installDirectHooks
-- [FIX AD-4] load: pasang direct hooks kecuali stealth (namecall only).
if not tstate.stealthMode then
	tstate.installDirectHooks()
end
-- [FIX C2-8/AD-4] STEALTH MODE runtime switch — DUA ARAH:
--   tstate.setStealthMode(true)  -> lepas SEMUA hook kecuali namecall
--                                   (3 direct + 2 Bindable + __newindex)
--                                   = 1 permukaan hook.
--   tstate.setStealthMode(false) -> PASANG ULANG via tstate.installDirectHooks()
--                                   (fungsi reusable, bukan duplikat kode)
--                                   + visHookBindables + __newindex bila
--                                   incoming logging memang aktif.
-- Trade-off yang harus user tahu (stealth ON): dot-call
-- (pcall(remote.FireServer, remote, args)) TIDAK ke-log; Bindable
-- fire/invoke tidak ke-log; hanya :FireServer() / :InvokeServer() via
-- namecall yang ke-log. Default OFF — user yang memutuskan, tidak
-- pernah auto-enable. Alias kompatibilitas: tstate.applyStealthMode.
tstate.setStealthMode = function(on)
	tstate.stealthMode = (on == true)
	if tstate.stealthMode then
		local restored = {}
		if type(hookFunction) == "function" then
			if directHookState.fireServer then
				local oldRef = tstate._refGet("oldFireServer")
				if type(oldRef) == "function" and pcall(hookFunction, baseFireServer, oldRef) then
					directHookState.fireServer = false
					restored[#restored + 1] = "fireServer"
				end
			end
			if directHookState.unreliableFireServer and type(baseUnreliableFireServer) == "function" then
				local oldRef = tstate._refGet("oldUnreliableFireServer")
				if type(oldRef) == "function" and pcall(hookFunction, baseUnreliableFireServer, oldRef) then
					directHookState.unreliableFireServer = false
					restored[#restored + 1] = "unreliableFireServer"
				end
			end
			if directHookState.invokeServer then
				local oldRef = tstate._refGet("oldInvokeServer")
				if type(oldRef) == "function" and pcall(hookFunction, baseInvokeServer, oldRef) then
					directHookState.invokeServer = false
					restored[#restored + 1] = "invokeServer"
				end
			end
		end
		-- [AD-4] __newindex (incoming logging) ikut dilepas — bagian dari
		-- permukaan hook. Preferensi user disimpan utk dipasang ulang saat
		-- stealth dimatikan.
		if tstate.newIndexHooked then
			tstate._stealthHadIncoming = (logClientEvents == true)
			if type(disableIncomingHooks) == "function" then
				pcall(disableIncomingHooks)
			end
			restored[#restored + 1] = "newindex"
		end
		if type(tstate.visRestoreBindables) == "function"
			and (tstate.visBindFireHooked or tstate.visBindInvokeHooked) then
			pcall(tstate.visRestoreBindables)
			restored[#restored + 1] = "bindables"
		end
		-- namecall kini satu-satunya jalur logging — wajib ON.
		tstate.namecallLoggingRequired = true
		pcall(refreshBlockNamecall)
		return true, restored
	else
		-- [AD-4] probe ulang bila directColonSupported belum terverifikasi
		-- (dipaksa false saat stealth load) — tanpa ini directCovered tidak
		-- pernah true -> namecall + direct hook DOUBLE-LOG.
		if tstate.directColonSupported ~= true then
			local okProbe, hit = pcall(probeDirectNamecall)
			if okProbe then
				tstate.directColonSupported = (hit == true)
			end
		end
		if type(tstate.installDirectHooks) == "function" then
			pcall(tstate.installDirectHooks)
		end
		if type(tstate.visHookBindables) == "function" then
			pcall(tstate.visHookBindables)
		end
		if tstate._stealthHadIncoming then
			if type(enableIncomingHooks) == "function" then
				pcall(enableIncomingHooks)
			end
			tstate._stealthHadIncoming = nil
		end
		tstate.namecallLoggingRequired = (tstate.directColonSupported ~= true)
		pcall(refreshBlockNamecall)
		return true
	end
end
tstate.applyStealthMode = tstate.setStealthMode -- alias kompatibilitas
-- ============================================================
-- [ENH-5] ANALYSIS + INTEGRITY + GENERIC BYPASS module
-- Tracker (schema/timing/caller) di-wire di tstate.handler (chokepoint:
-- 4 call sites: namecall + 3 direct hooks). Integrity cek namecall +
-- direct hooks + Bindable. Generic bypass generalize Adonis code.
-- [ENH-5-REFACTOR] ZERO main-chunk locals: setiap helper jadi tstate.*
-- field (Luau menghitung local do-block ke limit 200 chunk utama).
-- ============================================================
tstate.remoteSchemas = tstate.remoteSchemas or setmetatable({}, { __mode = "k" })
tstate.remoteTiming = tstate.remoteTiming or setmetatable({}, { __mode = "k" })
tstate.remoteCallers = tstate.remoteCallers or setmetatable({}, { __mode = "k" })
tstate.timingCap = tstate.timingCap or 128
tstate.hookIntegrityReport = { lastCheck = 0, status = "idle", fails = 0, reinstallOk = 0 }
-- [FIX C2-11] hook latency stats — di-update semua jalur hook (namecall +
-- 3 direct + 2 Bindable). Query dari console: tstate.hookLatency.total /
-- tstate.hookLatency.count (avg), .max. Avg > ~1ms = timing-probe
-- anti-cheat (vektor B5) bisa flag — user tahu penyebabnya.
tstate.hookLatency = tstate.hookLatency or { count = 0, total = 0, max = 0 }
-- [FIX C2-12] jalankan pemroses queue bila asyncDispatch aktif (drain
-- coroutine tunggal; dipanggil ulang aman — guard _queueProcRunning).
if tstate.asyncDispatch then
	pcall(tstate._startHandlerQueue)
end
-- [ENH-5-LIFE] Remote Lifecycle Tracking state: list destroy/clone remote
-- (FIFO, cap di bawah) — state-only, tanpa UI.
-- [ENH-5-RET] RemoteFunction return-type distribution (weak-key map).
tstate.remoteLifecycle = tstate.remoteLifecycle or {}
tstate.remoteLifecycleCap = tstate.remoteLifecycleCap or 500
tstate.remoteReturnTypes = tstate.remoteReturnTypes or setmetatable({}, { __mode = "k" })
-- [ENH-5-LIFE] default ON; user bisa matikan via tstate.lifecycleTracking = false
-- (refreshBlockNamecall membaca flag ini — hook __namecall dilepas bila OFF).
if tstate.lifecycleTracking == nil then
	tstate.lifecycleTracking = true
end
-- [ENH-6] capability probe eager (type-check saja, tidak memanggil API):
-- tstate.capGetCallingScript / tstate.capGetrenv tersedia sejak load —
-- bisa dicek dari console tanpa menunggu jalur fallback berjalan.
if tstate.capGetCallingScript == nil then
	tstate.capGetCallingScript = (type(getCallingScript) == "function")
end
if tstate.capGetrenv == nil then
	tstate.capGetrenv = (type(getrenv) == "function")
end

-- ANA-2.1: arg schema (typeof per posisi) + polymorphism flag
tstate.trackArgSchema = function(remote, args)
	local n = (args and args.n) or 0
	local sig = {}
	for i = 1, n do
		sig[i] = typeof(args[i])
	end
	local key = (n == 0) and "(none)" or table.concat(sig, ",")
	local schemas = tstate.remoteSchemas[remote]
	if not schemas then
		schemas = { total = 0, byKey = {}, maxArity = 0 }
		tstate.remoteSchemas[remote] = schemas
	end
	schemas.total = schemas.total + 1
	schemas.byKey[key] = (schemas.byKey[key] or 0) + 1
	if n > schemas.maxArity then schemas.maxArity = n end
	-- cap key diversity (anti memory blow): drop least-common bila > 32
	local nk = 0
	for _ in pairs(schemas.byKey) do nk = nk + 1 end
	if nk > 32 then
		local minK, minV = nil, math.huge
		for k, v in pairs(schemas.byKey) do
			if v < minV then minK, minV = k, v end
		end
		if minK then schemas.byKey[minK] = nil end
	end
end
tstate.getRemoteSchemaSummary = function(remote)
	local s = tstate.remoteSchemas[remote]
	if not s then return nil end
	local variants = {}
	for k, v in pairs(s.byKey) do variants[#variants + 1] = { sig = k, count = v } end
	table.sort(variants, function(a, b) return a.count > b.count end)
	return {
		total = s.total,
		maxArity = s.maxArity,
		polymorphic = (#variants > 1),
		variants = variants,
		dominant = variants[1] and variants[1].sig or nil,
	}
end

-- ANA-2.2: timing ring buffer (no O(n) shift) + percentiles + rate
tstate.trackTiming = function(remote, t)
	local tm = tstate.remoteTiming[remote]
	if not tm then
		tm = { count = 0, firstT = t, lastT = 0, intervals = {}, head = 0, burst = 0, maxBurst = 0 }
		tstate.remoteTiming[remote] = tm
	end
	tm.count = tm.count + 1
	if tm.lastT > 0 then
		local delta = t - tm.lastT
		local cap = tstate.timingCap
		tm.head = (tm.head % cap) + 1
		tm.intervals[tm.head] = delta
		-- [FIX TS-RINGDUP] baris append dihapus: ring buffer sudah menulis ke
		-- tm.intervals[tm.head]; append "#tm.intervals < cap" MEMDUPLIKASI
		-- delta terakhir selama fase pengisian (head < cap) -> count, avg, p50,
		-- p95 (getRemoteTimingSummary) terhitung dari N+1 sample dgn 1 duplikat.
		-- Setelah cap terisi append no-op, jadi bug hanya menyentuh remote dgn
		-- <128 call — tepatnya remote yang paling sering dianalisis.
		if delta < 0.05 then
			tm.burst = tm.burst + 1
			if tm.burst > tm.maxBurst then tm.maxBurst = tm.burst end
		else
			tm.burst = 0
		end
	end
	tm.lastT = t
end

-- [ENH-5-LIFE] ANA-2.4: remote lifecycle tracker — method namecall
-- destroy/clone pada remote instance (RemoteEvent/UnreliableRemoteEvent/
-- RemoteFunction) dicatat FIFO di tstate.remoteLifecycle. Entry hard-ref
-- instance secara SENGAJA: remote yang sudah destroyed tetap terbaca
-- namanya & referensinya masih bisa di-fire via jalur getnil; cap FIFO
-- (default 500) mencegah memory leak.
tstate.trackRemoteLifecycle = function(remote, kind)
	if type(kind) ~= "string" then return end
	local list = tstate.remoteLifecycle
	local cap = tstate.remoteLifecycleCap or 500
	list[#list + 1] = {
		type = kind,
		remote = remote,
		t = os.clock and os.clock() or 0,
	}
	if #list > cap then
		table.remove(list, 1)
	end
end

-- [ENH-5-RET] ANA-2.5: RemoteFunction return-type distribution. Read-only
-- agregasi atas results yang sudah ada (results.error => "error",
-- sukses => typeof(results[1])). Tidak mengubah data results.
tstate.trackReturnType = function(remote, results)
	if not tstate.remoteReturnTypes then return end
	local rt = tstate.remoteReturnTypes[remote]
	if not rt then
		rt = { total = 0, byType = {} }
		tstate.remoteReturnTypes[remote] = rt
	end
	rt.total = rt.total + 1
	local key
	if results and results.error ~= nil then
		key = "error"
	elseif results and results.n ~= nil and results.n > 0 and results[1] ~= nil then
		key = typeof(results[1])
	elseif results and results.n == 0 then
		key = "noValue"
	else
		key = "nil"
	end
	rt.byType[key] = (rt.byType[key] or 0) + 1
end
tstate._percentile = function(sorted, p)
	local m = #sorted
	if m == 0 then return 0 end
	local idx = math.floor((p / 100) * (m - 1)) + 1
	if idx < 1 then idx = 1 elseif idx > m then idx = m end
	return sorted[idx]
end
tstate.getRemoteTimingSummary = function(remote)
	local tm = tstate.remoteTiming[remote]
	if not tm or #tm.intervals == 0 then return nil end
	local sum, sorted = 0, {}
	for _, iv in ipairs(tm.intervals) do sum = sum + iv; sorted[#sorted + 1] = iv end
	table.sort(sorted)
	local avg = sum / #sorted
	return {
		count = tm.count,
		avgInterval = avg,
		rate = (avg > 0) and (1 / avg) or 0,
		p50 = tstate._percentile(sorted, 50),
		p95 = tstate._percentile(sorted, 95),
		maxBurst = tm.maxBurst,
		burstNow = tm.burst,
		samples = #sorted,
	}
end

-- ANA-2.3: caller freq (weak-key via remote) + source fingerprint
tstate._callerFingerprint = function(deep)
	if not deep then return nil end
	return tostring(deep.source or "") .. ":" .. tostring(deep.line or "?") .. ":" .. tostring(deep.name or "?")
end
tstate.trackCaller = function(remote, deep)
	if not deep then return end
	local fp = tstate._callerFingerprint(deep)
	if not fp then return end
	local map = tstate.remoteCallers[remote]
	if not map then
		map = {}
		tstate.remoteCallers[remote] = map
	end
	local entry = map[fp]
	if not entry then
		entry = { count = 0, source = deep.source, line = deep.line, name = deep.name, fp = fp }
		map[fp] = entry
	end
	entry.count = entry.count + 1
	if deep.caller then entry.funcRef = deep.caller end
end
tstate.getRemoteCallerList = function(remote)
	local map = tstate.remoteCallers[remote]
	if not map then return {} end
	local out = {}
	for fp, e in pairs(map) do
		out[#out + 1] = { func = e.funcRef, count = e.count, source = e.source, name = e.name, line = e.line, fp = fp }
	end
	table.sort(out, function(a, b) return a.count > b.count end)
	return out
end

-- ============================================================
-- [XCORR] CROSS-REMOTE CORRELATION — state BARU (di luar deepening).
-- Use case: "remote A dan B fire berdekatan (simultaneous/sequential)".
-- Sebelumnya semua data per-remote; tanpa timeline global "apa fire
-- kapan", korelasi lintas remote mustahil. Tiga komponen (semua field
-- tstate — zero main-chunk local, lihat [ENH-5-REFACTOR]):
--   [XCORR-1] tstate.fireLog  : ring buffer global entry fire
--     { remote, method, args_snapshot, caller, t, seq } — FIFO cap
--     (fireLogCap, default 800). args_snapshot = typeof + nilai
--     serialized pendek (cap 200 char per entry), BUKAN referensi
--     live. caller = function ref dari args.deep.caller (bila ada)
--     utk correlation-by-caller; callerFp = fingerprint (biar match
--     caller tetap jalan bila ref closure di-rebind); seq = counter
--     monotonic — urutan tetap unik walau resolusi os.clock rendah.
--   [XCORR-2] tstate.sequences : agregat pair TERURUT (a = fire dulu,
--     b = fire kemudian) dalam window sequenceWindow (default 0.1s;
--     set 1/60 utk korelasi "same tick" 1 frame). HANYA counter +
--     stats — pair individual TIDAK disimpan (arahan: anti leak).
--     same_caller & arg_overlap dihitung per kejadian lalu diagregasi.
--   [XCORR-3] tstate.cooccur : matriks simetrik utk query
--     "remote apa yang biasanya fire bareng X" —
--     cooccur[A][B] = { count, avg_delta_ms, same_caller_pct,
--     order_stats = { xy (A dulu), yx (B dulu) } }.
-- Query (console / script lain — TIDAK ada UI, sesuai arahan):
--   tstate.getCooccurrences(remote)  → partner sorted by count
--   tstate.getSequencesFor(remote)   → pairs (remote sebagai a ATAU b)
--   tstate.getRecentFires(n)         → snapshot n fire terakhir
--   tstate.resetCorrelation()        → kosongkan semua state XCORR
-- Note urutan: call site handler di-task.spawn (resume sinkron dlm
-- urutan spawn) → append fireLog mengikuti urutan fire; delta antar
-- entry tetap bermakna. Matikan seluruhnya via
-- tstate.correlationEnabled = false.
-- ============================================================
tstate.fireLog = tstate.fireLog or {}
tstate.fireLogCap = tstate.fireLogCap or 800
tstate.fireSeq = tstate.fireSeq or 0
tstate.sequenceWindow = tstate.sequenceWindow or 0.1
-- [XCORR-2] batas scan mundur per append: pelindung pathologis (burst
-- ratusan fire dalam satu window → O(n^2) pair). 64 entry terakhir
-- cukup utk pola protokol nyata (2-5 fire per window).
tstate.sequenceScanCap = tstate.sequenceScanCap or 64
-- weak-key outer map: row milik remote yang sudah di-GC ikut lepas.
-- Inner map menyimpan partner sebagai KEY (bukan field) supaya tidak
-- ada referensi instance terkubur di dalam value entry.
tstate.sequences = tstate.sequences or setmetatable({}, { __mode = "k" })
tstate.cooccur = tstate.cooccur or setmetatable({}, { __mode = "k" })
if tstate.correlationEnabled == nil then
	tstate.correlationEnabled = true
end
-- [XCORR-1] serialisasi SATU arg utk snapshot: typeof + short value.
-- Referensi live (instance/table/function) TIDAK ikut disimpan —
-- entry fireLog berumur panjang (cap 800), referensi hidup = leak.
tstate._corrSerializeArg = function(v, tv)
	local sv
	if tv == "string" then
		sv = v
		if #sv > 40 then
			sv = sv:sub(1, 37) .. "..."
		end
		sv = '"' .. sv .. '"'
	elseif tv == "number" or tv == "boolean" then
		sv = tostring(v)
	elseif tv == "Instance" then
		-- tostring(Instance) = "Name (ClassName)" — string, aman.
		local ok, r = pcall(tostring, v)
		sv = (ok and type(r) == "string") and r or "Instance"
	else
		sv = tv
	end
	return sv
end
-- [XCORR-1] snapshot args: join "type:value" per arg (max 8 arg,
-- cap 200 char total per entry — arahan) + argKeys = set nilai string
-- pendek (token khas protokol) utk deteksi arg_overlap antar remote.
tstate._corrSnapshotArgs = function(argsPack)
	local parts, keys = {}, nil
	local n = (type(argsPack) == "table" and argsPack.n) or 0
	if n > 8 then n = 8 end
	local used, nk = 0, 0
	for i = 1, n do
		local v = argsPack[i]
		local tv = (typeof or type)(v)
		local part = tv .. ":" .. tstate._corrSerializeArg(v, tv)
		if used + #part > 200 then
			-- cap 200 char tercapai → tandai sisa, berhenti (buffer
			-- tidak membengkak — arahan).
			parts[#parts + 1] = "(+" .. (n - i + 1) .. " more)"
			break
		end
		used = used + #part
		parts[#parts + 1] = part
		if tv == "string" and #v <= 64 and nk < 16 then
			if keys == nil then keys = {} end
			if keys[v] == nil then
				keys[v] = true
				nk = nk + 1
			end
		end
	end
	return table.concat(parts, " "), keys
end
-- [XCORR-1] append entry fireLog + trigger [XCORR-2] detection.
-- Dipanggil dari tstate.handler (chokepoint 4 call site — jalur yang
-- sama dgn tracker schema/timing/caller) dan visBindableHandler.
-- args.deep bisa nil (direct bindable hook tidak capture deep) →
-- caller/callerFp = nil; caller match utk pair itu tetap jalan via
-- jalur namecall yang membawa deep.
tstate.trackFire = function(remote, method, args)
	if not tstate.correlationEnabled then return end
	if (typeof or type)(remote) ~= "Instance" then return end
	method = tostring(method or "?")
	local deep = (type(args) == "table") and args.deep or nil
	local caller = (type(deep) == "table" and type(deep.caller) == "function")
		and deep.caller or nil
	local cfp = nil
	if type(deep) == "table" and tstate._callerFingerprint then
		cfp = tstate._callerFingerprint(deep)
	end
	local snap, keys = tstate._corrSnapshotArgs(args)
	tstate.fireSeq = tstate.fireSeq + 1
	-- [RS-STASH] args ASLI (packed copy) per remote utk Recipe System:
	-- fireLog menyimpan args TERSERIALISASI (anti-leak [XCORR-1]) tapi
	-- executeRecipe butuh nilai asli utk replay. Snapshot copy (bukan
	-- reference ke argsPack handler — arahan "snapshot only"), weak-key
	-- by remote, HANYA entry terbaru per remote (bounded jumlah remote
	-- unik — bukan akumulasi). Dalam gate correlationEnabled: recipe
	-- derivation memang turunan correlation (arahan).
	if tstate._recipeStashArgs then
		pcall(tstate._recipeStashArgs, remote, method, args)
	end
	local log = tstate.fireLog
	log[#log + 1] = {
		remote = remote,
		name = tostring(remote.Name),
		method = method,
		args = snap,
		argKeys = keys,
		caller = caller,
		callerFp = cfp,
		t = (os.clock and os.clock()) or 0,
		seq = tstate.fireSeq,
	}
	local cap = tstate.fireLogCap or 800
	if #log > cap then
		table.remove(log, 1)
	end
	tstate._corrDetectSequences(log[#log])
	-- [NWAY-WIRE] N-way combination: cluster builder feed dari
	-- timeline yang sama (chokepoint trackFire — handler/namecall
	-- tidak disentuh lagi). Pairwise tetap jalan di atas (arahan:
	-- additive).
	pcall(tstate._comboAppend, log[#log])
end
-- [XCORR-2] window detector: setelah append, scan entry terakhir
-- dalam window W (sequenceWindow, detik; 0.1 = 100ms). Pair valid =
-- remote BERBEDA, atau remote sama tapi method beda (burst
-- remote-sama/method-sama sudah dicover tracker timing/burst —
-- jangan double-count). Scan mundur; fireLog urut waktu → berhenti
-- begitu keluar window / cap scan (bukan full scan).
tstate._corrDetectSequences = function(entry)
	if type(entry) ~= "table" then return end
	local log = tstate.fireLog
	local W = tstate.sequenceWindow or 0.1
	local scanCap = tstate.sequenceScanCap or 64
	local n = #log
	for i = n - 1, math.max(1, n - scanCap), -1 do
		local prev = log[i]
		if type(prev) ~= "table" then break end
		if (entry.t - prev.t) <= W then
			if prev.remote ~= entry.remote or prev.method ~= entry.method then
				tstate._corrRecordPair(prev, entry)
			end
		else
			break
		end
	end
end
-- [XCORR-2] agregasi SATU kejadian pair: sequences[a][b] (terurut,
-- a = fire dulu) + cooccur dua arah (view simetrik). caller match =
-- function ref identik ATAU fingerprint sama (closure sama yang
-- di-rebind tiap frame punya ref beda tapi fp sama). arg overlap =
-- ada token string sama di kedua fire.
tstate._corrRecordPair = function(prev, cur)
	local a, b = prev.remote, cur.remote
	local d = cur.t - prev.t
	if d < 0 then d = 0 end
	local sameCaller = (prev.caller ~= nil and prev.caller == cur.caller)
		or (prev.callerFp ~= nil and prev.callerFp == cur.callerFp)
	local argOverlap = false
	if type(prev.argKeys) == "table" and type(cur.argKeys) == "table" then
		for k in pairs(prev.argKeys) do
			if cur.argKeys[k] then
				argOverlap = true
				break
			end
		end
	end
	local sa = tstate.sequences[a]
	if not sa then
		sa = {}
		tstate.sequences[a] = sa
	end
	local e = sa[b]
	if not e then
		e = {
			count = 0,
			totalDelta = 0,
			minDelta = math.huge,
			maxDelta = 0,
			sameCallerCount = 0,
			argOverlapCount = 0,
		}
		sa[b] = e
	end
	e.count = e.count + 1
	e.totalDelta = e.totalDelta + d
	if d < e.minDelta then e.minDelta = d end
	if d > e.maxDelta then e.maxDelta = d end
	if sameCaller then e.sameCallerCount = e.sameCallerCount + 1 end
	if argOverlap then e.argOverlapCount = e.argOverlapCount + 1 end
	-- [XCORR-3] view simetrik: dari perspektif X, order_stats.xy =
	-- X fire DULU, order_stats.yx = partner fire dulu.
	tstate._corrBumpCooccur(a, b, d, sameCaller, "xy")
	tstate._corrBumpCooccur(b, a, d, sameCaller, "yx")
end
tstate._corrBumpCooccur = function(x, y, d, sameCaller, orderKey)
	local cx = tstate.cooccur[x]
	if not cx then
		cx = {}
		tstate.cooccur[x] = cx
	end
	local e = cx[y]
	if not e then
		e = { count = 0, totalDelta = 0, sameCallerCount = 0, order_stats = { xy = 0, yx = 0 } }
		cx[y] = e
	end
	e.count = e.count + 1
	e.totalDelta = e.totalDelta + d
	if sameCaller then e.sameCallerCount = e.sameCallerCount + 1 end
	e.order_stats[orderKey] = (e.order_stats[orderKey] or 0) + 1
end
-- [XCORR-3] query: "remote apa yang biasanya fire bareng X?" —
-- sorted by count desc. order_stats dari perspektif remote argumen:
-- .xy = remote ini fire dulu, .yx = partner fire dulu.
tstate.getCooccurrences = function(remote)
	local out = {}
	if (typeof or type)(remote) ~= "Instance" then return out end
	local row = tstate.cooccur[remote]
	if type(row) ~= "table" then return out end
	for partner, e in pairs(row) do
		if type(e) == "table" and (e.count or 0) > 0 then
			local ost = type(e.order_stats) == "table" and e.order_stats or { xy = 0, yx = 0 }
			out[#out + 1] = {
				partner = partner,
				partner_name = ((typeof or type)(partner) == "Instance")
					and tostring(partner.Name) or tostring(partner),
				count = e.count,
				avg_delta_ms = (e.totalDelta / e.count) * 1000,
				same_caller_pct = (e.sameCallerCount / e.count) * 100,
				order_stats = { xy = ost.xy or 0, yx = ost.yx or 0 },
			}
		end
	end
	table.sort(out, function(a, b) return a.count > b.count end)
	return out
end
-- [XCORR-2] query: semua sequence (pair terurut) yang melibatkan
-- remote ini — sebagai a (fire dulu) ATAU b (fire kemudian).
-- remote sama beda method muncul sebagai pair a == b (self-method
-- chain, e.g. FireServer lalu InvokeServer di remote yang sama).
tstate.getSequencesFor = function(remote)
	local out = {}
	if (typeof or type)(remote) ~= "Instance" then return out end
	local function add(a, b, e)
		out[#out + 1] = {
			a = a,
			b = b,
			a_name = tostring(a.Name),
			b_name = tostring(b.Name),
			count = e.count,
			avg_delta_ms = (e.totalDelta / e.count) * 1000,
			min_delta_ms = e.minDelta * 1000,
			max_delta_ms = e.maxDelta * 1000,
			same_caller_pct = (e.sameCallerCount / e.count) * 100,
			arg_overlap_pct = (e.argOverlapCount / e.count) * 100,
		}
	end
	local asA = tstate.sequences[remote]
	if type(asA) == "table" then
		for b, e in pairs(asA) do
			if type(e) == "table" and (e.count or 0) > 0 then
				add(remote, b, e)
			end
		end
	end
	for a, row in pairs(tstate.sequences) do
		if a ~= remote and type(row) == "table" then
			local e = row[remote]
			if type(e) == "table" and (e.count or 0) > 0 then
				add(a, remote, e)
			end
		end
	end
	table.sort(out, function(p, q) return p.count > q.count end)
	return out
end
-- [XCORR-1] query: snapshot N fire terakhir (copy array — bukan
-- referensi internal fireLog). Urut seq naik (kronologis).
tstate.getRecentFires = function(limit)
	local log = tstate.fireLog
	local n = #log
	limit = tonumber(limit) or 20
	if limit < 1 then limit = 1 end
	local out = {}
	for i = math.max(1, n - limit + 1), n do
		local e = log[i]
		if type(e) == "table" then
			out[#out + 1] = {
				remote = e.remote,
				name = e.name,
				method = e.method,
				args = e.args,
				caller = e.caller,
				callerFp = e.callerFp,
				t = e.t,
				seq = e.seq,
			}
		end
	end
	return out
end
tstate.resetCorrelation = function()
	-- kosongkan timeline + agregat. fireSeq TIDAK direset — counter
	-- seq harus tetap monotonic lintas reset (arahan [XCORR-1]) biar
	-- urutan entry setelah reset tetap unik & tersortir.
	tstate.fireLog = {}
	tstate.sequences = setmetatable({}, { __mode = "k" })
	tstate.cooccur = setmetatable({}, { __mode = "k" })
	-- [NWAY-RESET] state N-way ikut dikosongkan (konsisten:
	-- "kosongkan semua state XCORR"). nextRemoteId TIDAK direset —
	-- ID monotonic lintas reset (urutan signature stabil).
	tstate._comboCluster = nil
	tstate.combinations = {}
	tstate._comboClusterLog = {}
end

-- ============================================================
-- [XCORR-4..9] N-WAY COMBINATION DETECTION (3+ remote fire bareng)
-- Komponen 2 sistem korelasi. Pairwise ([XCORR-1..3]) TETAP jalan
-- untuk 2-remote (arahan: additive — jangan hapus pairwise). Ini
-- menjawab "A+B+C harus fire bareng" — kombinasi SET yang berulang,
-- bukan cuma relasi pasangan. Spy = deteksi + agregasi; interpretasi
-- (necessary/sufficient) user yang tes (arahan).
-- Semua field tstate (zero main-chunk local, [ENH-5-REFACTOR]).
-- Config (user-tunable via console, arahan):
--   tstate.combinationWindowMs   (default 150) — gap threshold
--     cluster: fire berurutan gap < W digabung satu cluster; gap
--     >= W menutup cluster (lebih lebar dari pairwise 100ms
--     supaya 3+ remote ke-capture utuh — arahan).
--   tstate.combinationMinRemotes (default 3) — minimal remote
--     distinct di cluster tertutup untuk dianggap kombinasi.
--   tstate.combinationMinCount   (default 2) — default filter
--     minimal kejadian di query getCombinations (pola vs noise).
-- Arsitektur:
--   [XCORR-4] tstate.remoteId : weak-key map remote -> integer ID
--     (arahan: biar bisa di-hash jadi signature). ID dari counter
--     nextRemoteId — monotonic, tidak di-reuse → urutan signature
--     stabil dalam satu session.
--   [XCORR-5] tstate._comboCluster : cluster terbuka saat ini
--     { remotes = {refs TRANSIENT — lepas saat cluster ditutup},
--       seen = {[remote]=id}, firstT, lastT, lastSeq, fpCounts,
--       fpTotal, entries }. Gap >= W (berdasar t) → tutup → eval.
--       Cap 12 remote distinct/cluster (arahan): remote ke-13 →
--       tutup paksa + cluster BARU di-seed entry itu (state tidak
--       membengkak, hitungan tetap jalan). fp* = statistik caller
--       (fingerprint) utk mixedCallerPct.
--   [XCORR-6] signature (arahan): unordered = sort ID asc → join
--     "," ("1,3,7"); ordered = ID sesuai urutan fire → join ">"
--     ("1>3>7"). Cluster dengan >= combinationMinRemotes distinct
--     → aggregate.
--   [XCORR-7] tstate.combinations : map sig_unordered →
--     { count, remotes = {{id,name},...}, _idSet, _spanSum,
--       _closedCount, _mixedSum, orderedSeqCounts, firstSeen,
--       lastSeen }. Hanya aggregate saat cluster DITUTUP (arahan:
--       jangan double-count — extend tidak aggregate, tidak sentuh
--       firstSeen/lastSeen/count).
--   [XCORR-8] tstate._comboClusterLog : ring buffer cluster
--     tertutup FIFO cap 500 (arahan) — {sig, remotes_n, closedT}
--     (statistik saja, BUKAN args snapshot — arahan).
--   [XCORR-9] query API (arahan: TANPA UI — console saja):
--   tstate.getCombinations(minCount)   → semua kombinasi dengan
--     count >= (minCount or combinationMinCount), sorted by count
--   tstate.getCombinationsFor(remote) → kombinasi yang melibatkan
--     remote itu (membership via ID — aman GC)
--   tstate.getExpectedPartners(remote)→ flat list remote lain yang
--     sering fire bareng remote, sorted by weight (jawaban paling
--     langsung use case user)
--   tstate.getCombinationFor(remote)  → kombinasi dominan remote:
--     hanya return bila SATU kombinasi mencakup >= 50% kejadian
--     kombinasi remote itu; selain itu nil (tanpa interpretasi —
--     angka mentah, user yang menyimpulkan)
--   tstate.getRemoteById(id)          → resolve balik ID → remote
--     (scan reverse remoteId; query-time only)
-- Anti-leak: row combinations HANYA menyimpan id + name (string)
--   — TIDAK ada ref Instance di agregat berumur panjang (kalau ada,
--   remoteId weak-key tidak pernah bisa melepas remote → leak).
--   Ref remote hidup hanya di _comboCluster (transient, satu
--   window) + fireLog (ring buffer cap 800, sudah ada).
--   _comboGCRows: buang row yang semua remote-nya sudah lepas dari
--   remoteId (di-GC) — dipanggil saat cluster ditutup (piggyback,
--   bukan timer baru).
-- Exclusion (arahan): Bindable TIDAK ikut combination detection —
--   gate by method: hanya "fireserver"/"invokeserver" masuk cluster
--   (_comboAppend return early utk method lain). Timeline pairwise
--   Bindable TIDAK disentuh (komponen 1 tetap jalan).
-- ============================================================
tstate.combinationWindowMs = tstate.combinationWindowMs or 150
tstate.combinationMinRemotes = tstate.combinationMinRemotes or 3
tstate.combinationMinCount = tstate.combinationMinCount or 2
tstate.remoteId = tstate.remoteId or setmetatable({}, { __mode = "k" })
tstate.nextRemoteId = tstate.nextRemoteId or 0
tstate.combinations = tstate.combinations or {}
tstate._comboCluster = nil
tstate._comboClusterLog = tstate._comboClusterLog or {}
tstate.combinationClusterLogCap = tstate.combinationClusterLogCap or 500
-- [XCORR-4] ID assignment: satu kali per remote, monotonic.
tstate._comboRemoteId = function(remote)
	local id = tstate.remoteId[remote]
	if type(id) ~= "number" then
		tstate.nextRemoteId = tstate.nextRemoteId + 1
		id = tstate.nextRemoteId
		tstate.remoteId[remote] = id
	end
	return id
end
-- [XCORR-5] cluster builder — dipanggil dari trackFire SETELAH
-- pairwise detect (chokepoint sama; handler/namecall tidak disentuh
-- lagi). entry = fireLog entry {remote, method, t, callerFp, seq}.
-- Gap logic: cluster terbuka & gap >= W → tutup dulu (aggregate),
-- baru proses entry. Cap 12 remote distinct: remote ke-13 menutup
-- paksa cluster + membuka cluster baru (di-seed entry ini) —
-- bukan drop (hitungan lanjut bersih di cluster berikutnya).
tstate._comboAppend = function(entry)
	if type(entry) ~= "table" then return end
	-- exclusion Bindable (arahan): hanya method RemoteEvent/
	-- RemoteFunction ("fireserver"/"invokeserver") masuk cluster
	-- N-way. Bindable ("fire"/"invoke") tetap jalan di pairwise.
	if entry.method ~= "fireserver" and entry.method ~= "invokeserver" then
		return
	end
	local W = (tstate.combinationWindowMs or 150) / 1000
	local c = tstate._comboCluster
	if c and (entry.t - c.lastT) >= W then
		tstate._comboCloseCluster(c)
		c = nil
	end
	if not c then
		c = {
			remotes = {},
			seen = {},
			firstT = entry.t,
			lastT = entry.t,
			lastSeq = entry.seq,
			fpCounts = {},
			fpTotal = 0,
			entries = 0,
		}
		tstate._comboCluster = c
	end
	local seen = c.seen
	if not seen[entry.remote] then
		if #c.remotes >= 12 then
			-- [XCORR-5-CAP] cap 12 remote (arahan): tutup paksa,
			-- cluster baru di-seed entry ini.
			tstate._comboCloseCluster(c)
			c = {
				remotes = {},
				seen = {},
				firstT = entry.t,
				lastT = entry.t,
				lastSeq = entry.seq,
				fpCounts = {},
				fpTotal = 0,
				entries = 0,
			}
			tstate._comboCluster = c
			seen = c.seen
		end
		local rid = tstate._comboRemoteId(entry.remote)
		seen[entry.remote] = rid
		c.remotes[#c.remotes + 1] = entry.remote
	end
	c.lastT = entry.t
	c.lastSeq = entry.seq
	c.entries = c.entries + 1
	if type(entry.callerFp) == "string" then
		c.fpCounts[entry.callerFp] = (c.fpCounts[entry.callerFp] or 0) + 1
		c.fpTotal = c.fpTotal + 1
	end
end
-- [XCORR-6/7/8] tutup cluster: build signature, aggregate KE SATU
-- row unordered, log FIFO. Aggregate HANYA di sini (bukan saat
-- extend — arahan anti double-count).
tstate._comboCloseCluster = function(c)
	tstate._comboCluster = nil
	if type(c) ~= "table" then return end
	local minR = tstate.combinationMinRemotes or 3
	local remotes = c.remotes
	if #remotes < minR then
		return -- bukan kombinasi N-way (pair/remote tunggal →
	end  -- domain [XCORR-1..3], sudah dicover)
	-- [XCORR-6] unordered sig: sort ID asc → join ","
	local ids = {}
	for i = 1, #remotes do
		ids[i] = tstate._comboRemoteId(remotes[i])
	end
	local sortedIds = {}
	for i = 1, #ids do sortedIds[i] = ids[i] end
	table.sort(sortedIds)
	local sig = table.concat(sortedIds, ",")
	-- [XCORR-6] ordered sig: ID sesuai urutan fire (append order)
	local osig = table.concat(ids, ">")
	local row = tstate.combinations[sig]
	if type(row) ~= "table" then
		local remotesOut = {}
		local idSet = {}
		local names = {}
		for i = 1, #remotes do
			local rid = ids[i]
			local nm = "?"
			local okN, rn = pcall(function() return tostring(remotes[i].Name) end)
			if okN and type(rn) == "string" then nm = rn end
			remotesOut[#remotesOut + 1] = { id = rid, name = nm }
			idSet[rid] = true
			names[rid] = nm
		end
		row = {
			sig = sig,
			remotes = remotesOut,
			_idSet = idSet,
			_names = names,
			count = 0,
			_spanSum = 0,
			_closedCount = 0,
			_mixedSum = 0,
			orderedSeqCounts = {},
			firstSeen = nil,
			lastSeen = nil,
		}
		tstate.combinations[sig] = row
	end
	local spanMs = (c.lastT - c.firstT) * 1000
	if spanMs < 0 then spanMs = 0 end
	row.count = row.count + 1
	row._closedCount = row._closedCount + 1
	row._spanSum = row._spanSum + spanMs
	-- [XCORR-7] mixedCallerPct: proporsi entry BERBEDA dari caller
	-- dominan cluster (0% = semua fire dari satu caller). Cluster
	-- tanpa data caller (fpTotal 0) → 0 (tidak mengklaim "mixed").
	local mixed = 0
	if c.fpTotal > 0 then
		local dominant = 0
		for _, n in pairs(c.fpCounts) do
			if n > dominant then dominant = n end
		end
		mixed = 1 - (dominant / c.fpTotal)
	end
	row._mixedSum = row._mixedSum + mixed
	row.orderedSeqCounts[osig] = (row.orderedSeqCounts[osig] or 0) + 1
	local now = (os.clock and os.clock()) or 0
	if row.firstSeen == nil then row.firstSeen = now end
	row.lastSeen = now
	-- [XCORR-8] log cluster tertutup (aggregated) — FIFO cap 500.
	local clog = tstate._comboClusterLog
	clog[#clog + 1] = {
		sig = sig,
		ordered = osig,
		remotes_n = #remotes,
		span_ms = spanMs,
		closedT = now,
	}
	local capLog = tstate.combinationClusterLogCap or 500
	while #clog > capLog do
		table.remove(clog, 1)
	end
	-- anti-leak piggyback: buang row yang seluruh remote-nya sudah
	-- di-GC (tidak ada lagi di remoteId). Murah (sekali per close).
	tstate._comboGCRows()
end
-- [XCORR-9-prep] row view utk query — angka mentah + nama; ref
-- remote di-resolve terpisah via getRemoteById (user memanggil).
tstate._comboRowView = function(row)
	local osc = {}
	for s, n in pairs(row.orderedSeqCounts) do
		osc[#osc + 1] = { ordered = s, count = n }
	end
	table.sort(osc, function(a, b) return a.count > b.count end)
	return {
		sig = row.sig,
		remotes = row.remotes,
		count = row.count,
		avg_span_ms = row._spanSum / row._closedCount,
		mixed_caller_pct = (row._mixedSum / row._closedCount) * 100,
		ordered_seqs = osc,
		first_seen = row.firstSeen,
		last_seen = row.lastSeen,
	}
end
-- [XCORR-9] buang row kombinasi yang semua remote-nya sudah lepas
-- dari remoteId (GC) — agregat tidak menahan hidup apa pun.
tstate._comboGCRows = function()
	local live = {}
	for _, id in pairs(tstate.remoteId) do
		live[id] = true
	end
	for sig, row in pairs(tstate.combinations) do
		local anyLive = false
		for rid in pairs(row._idSet) do
			if live[rid] then
				anyLive = true
				break
			end
		end
		if not anyLive then
			tstate.combinations[sig] = nil
		end
	end
end
-- [XCORR-9] query: semua kombinasi, filter count >= minCount
-- (default combinationMinCount — arahan config), sorted by count.
tstate.getCombinations = function(minCount)
	local mc = tonumber(minCount) or tstate.combinationMinCount or 2
	local out = {}
	for _, row in pairs(tstate.combinations) do
		if type(row) == "table" and row.count >= mc then
			out[#out + 1] = tstate._comboRowView(row)
		end
	end
	table.sort(out, function(a, b) return a.count > b.count end)
	return out
end
-- [XCORR-9] query: kombinasi yang melibatkan remote ini
-- (membership via remoteId — bukan ref scan).
tstate.getCombinationsFor = function(remote)
	local out = {}
	if (typeof or type)(remote) ~= "Instance" then return out end
	local rid = tstate.remoteId[remote]
	if type(rid) ~= "number" then return out end
	for _, row in pairs(tstate.combinations) do
		if type(row) == "table" and row._idSet[rid] then
			out[#out + 1] = tstate._comboRowView(row)
		end
	end
	table.sort(out, function(a, b) return a.count > b.count end)
	return out
end
-- [XCORR-9] query: flat list partner yang sering fire bareng remote
-- — weight = total kejadian kombinasi yang memuat pasangan
-- (remote+partner). Sorted by weight desc. Use case utama user:
-- "kalau remote A fire, apa yang biasanya ikut".
tstate.getExpectedPartners = function(remote)
	local out = {}
	if (typeof or type)(remote) ~= "Instance" then return out end
	local rid = tstate.remoteId[remote]
	if type(rid) ~= "number" then return out end
	local acc = {}
	for _, row in pairs(tstate.combinations) do
		if type(row) == "table" and row._idSet[rid] then
			for _, pr in ipairs(row.remotes) do
				if pr.id ~= rid then
					local e = acc[pr.id]
					if not e then
						e = { id = pr.id, name = pr.name, weight = 0 }
						acc[pr.id] = e
					end
					e.weight = e.weight + row.count
					if pr.name ~= "?" and e.name == "?" then
						e.name = pr.name
					end
				end
			end
		end
	end
	for _, e in pairs(acc) do
		out[#out + 1] = e
	end
	table.sort(out, function(a, b) return a.weight > b.weight end)
	return out
end
-- [XCORR-9] query: kombinasi dominan remote — return HANYA bila
-- satu kombinasi mencakup >= 50% kejadian kombinasi remote itu
-- (dominan objektif); selain itu nil. Tidak ada interpretasi
-- necessary/sufficient (arahan) — user yang tes.
tstate.getCombinationFor = function(remote)
	if (typeof or type)(remote) ~= "Instance" then return nil end
	local rid = tstate.remoteId[remote]
	if type(rid) ~= "number" then return nil end
	local best, total = nil, 0
	for _, row in pairs(tstate.combinations) do
		if type(row) == "table" and row._idSet[rid] then
			total = total + row.count
			if not best or row.count > best.count then
				best = row
			end
		end
	end
	if not best or total <= 0 then return nil end
	if (best.count / total) < 0.5 then return nil end
	return tstate._comboRowView(best)
end
-- [XCORR-9] resolve balik ID → remote (scan reverse remoteId).
-- Query-time only (O(n) kecil — jumlah remote yang pernah fire).
tstate.getRemoteById = function(id)
	id = tonumber(id)
	if not id then return nil end
	for remote, rid in pairs(tstate.remoteId) do
		if rid == id then
			return remote
		end
	end
	return nil
end

-- ============================================================
-- [RS] RECIPE SYSTEM — Correlation → Actionable Execution
-- ============================================================
-- KLARIFIKASI WAJIB (arahan §0): "Fenomena" = outcome game-side yang
-- USER observe (item masuk inventory, UI popup, damage naik, teleport,
-- dll). Spy TIDAK BISA auto-detect fenomena — hanya user yang bisa
-- konfirmasi. Flow: spy siapkan recipe + execute → user konfirmasi
-- worked/failed → kalau failed, spy diagnosis berdasarkan delta yang
-- TERLIHAT. "verified" = USER bilang works (minimal sekali) — spy hanya
-- mengingat; TIDAK ada klaim "verified" tanpa input user.
-- recipeAutoVerify = false SELALU — tidak ada jalur yang men-set
-- verified tanpa markRecipeResult (panggilan user).
-- Diagnosis = GUESS from visible delta: bila game butuh state yang
-- tidak terlihat di remote/fireLog (posisi player, inventory, waktu
-- siang/malam), spy tidak bisa deteksi — suggestion cuma tebakan dari
-- data yang ada. Derivation = HEURISTIK dari correlation — bukan
-- jaminan works; user wajib test + verify manual.
-- ============================================================
tstate.recipeMinCount = tstate.recipeMinCount or 2
tstate.recipeIncludeSingle = (tstate.recipeIncludeSingle ~= false) -- default true
tstate.recipeAutoVerify = false -- NEVER — verified hanya via user (arahan §7)
tstate.recipeMaxList = tstate.recipeMaxList or 200
tstate.recipes = tstate.recipes or {}
-- latest REAL args per remote (weak-key by remote; diisi chokepoint
-- trackFire — lihat [RS-STASH]; hanya entry terbaru per remote).
tstate._recipeStash = tstate._recipeStash or setmetatable({}, { __mode = "k" })
tstate._recipeStashArgs = function(remote, method, args)
	if (typeof or type)(remote) ~= "Instance" then return end
	if type(args) ~= "table" then return end
	local n = tonumber(args.n) or #args
	if n < 0 then n = 0 end
	-- snapshot copy packed — detached dari argsPack handler (arahan §7:
	-- jangan simpan live-reference args; ini BUKAN reference ke table
	-- handler — table baru, isi = nilai saat fire itu).
	local cp = table.pack(table.unpack(args, 1, n))
	tstate._recipeStash[remote] = { method = tostring(method or "?"), args = cp }
end
-- [RS-KEY] merge key stabil: urutan remoteId (monotonic, sekali per
-- remote via _comboRemoteId) + method per step.
local function _recipeKey(steps)
	local ids, ms = {}, {}
	for i = 1, #steps do
		ids[i] = tstate._comboRemoteId(steps[i].remote)
		ms[i] = tostring(steps[i].method or "?")
	end
	return table.concat(ids, ">") .. "|" .. table.concat(ms, ">")
end
-- [RS-2] derivation engine: single/pair/combo dari correlation yang
-- sudah ada. Merge PRESERVE user state (verified/success/failure/
-- suggestions/_pending). Cap recipeMaxList FIFO. pcall oleh pemanggil
-- (poll 2s / buka panel) — tidak boleh crash jalur fire.
tstate.rebuildRecipes = function()
	local log = tstate.fireLog
	if type(log) ~= "table" then return end
	-- pass tunggal: latest entry + total fires per remote (fireLog ring
	-- buffer cap 800 — jumlah observed adalah "in wild" dalam window).
	local latest, fireCount = {}, {}
	for i = 1, #log do
		local e = log[i]
		local r = e and e.remote
		if (typeof or type)(r) == "Instance" then
			latest[r] = e
			fireCount[r] = (fireCount[r] or 0) + 1
		end
	end
	local stash = tstate._recipeStash
	-- remote hidup (belum Destroy) + punya args ASLI (stash) + ada di
	-- fireLog — tanpa salah satunya recipe tidak executable → skip.
	local function aliveWithArgs(r)
		if (typeof or type)(r) ~= "Instance" then return false end
		if r.Parent == nil then return false end -- Destroy() → Parent nil
		if type(stash[r]) ~= "table" then return false end
		if latest[r] == nil then return false end
		return true
	end
	local function stepFor(r, delayMs)
		local st = stash[r]
		local e = latest[r]
		local n = tonumber(st.args.n) or #st.args
		-- snapshot kedua: recipe pegang copy-nya sendiri — stash akan
		-- ditimpa fire berikutnya, recipe tetap pegang args capture ini.
		local snap = table.pack(table.unpack(st.args, 1, n))
		return {
			remote = r,
			method = e.method or st.method,
			args = snap,
			-- preview terserialisasi (pola _corrSerializeArg — sudah
			-- built-in di fireLog entry, cap 200 char) utk display +
			-- diagnosis "args changed".
			argsPreview = tostring(e.args or ""),
			delay_ms = delayMs or 0,
		}
	end
	local now = (os.clock and os.clock()) or 0
	local cand = {}
	-- [1] single: setiap remote unik di fireLog (recipeIncludeSingle).
	if tstate.recipeIncludeSingle then
		for r in pairs(latest) do
			if aliveWithArgs(r) then
				cand[#cand + 1] = {
					kind = "single",
					steps = { stepFor(r, 0) },
					observed_count = fireCount[r] or 1,
					avg_span_ms = nil,
					_derivedCallerFp = latest[r].callerFp,
				}
			end
		end
	end
	-- [2] pair: tstate.sequences[a][b] (a fire dulu) count >= recipeMinCount.
	local minC = tstate.recipeMinCount or 2
	for a, row in pairs(tstate.sequences) do
		if type(row) == "table" then
			for b, e in pairs(row) do
				if type(e) == "table" and (e.count or 0) >= minC
					and aliveWithArgs(a) and aliveWithArgs(b) then
					local gapMs = (e.totalDelta / e.count) * 1000
					if gapMs < 0 then gapMs = 0 end
					cand[#cand + 1] = {
						kind = "pair",
						steps = { stepFor(a, 0), stepFor(b, gapMs) },
						observed_count = e.count,
						avg_span_ms = gapMs,
						_derivedCallerFp = latest[a].callerFp or latest[b].callerFp,
					}
				end
			end
		end
	end
	-- [3] combo: tstate.combinations[sig] count >= combinationMinCount.
	-- Row menyimpan id+name (anti-leak) → resolve balik via getRemoteById.
	-- Urutan steps: osig dominan (orderedSeqCounts terbesar — urutan
	-- fire yang benar-benar teramati); fallback: urutan t entry latest
	-- per member. delay = delta antar entry latest (heuristic).
	for _, row in pairs(tstate.combinations) do
		if type(row) == "table" and (row.count or 0) >= (tstate.combinationMinCount or 2) then
			local members, complete = {}, true
			for _, m in ipairs(row.remotes or {}) do
				local r = tstate.getRemoteById(m.id)
				if not aliveWithArgs(r) then
					complete = false
					break
				end
				members[#members + 1] = r
			end
			if complete and #members >= (tstate.combinationMinRemotes or 3) then
				local order, best = nil, 0
				for osig, cnt in pairs(row.orderedSeqCounts or {}) do
					if cnt > best then
						best = cnt
						order = osig
					end
				end
				local ordered = nil
				if order then
					local tmp = {}
					for idStr in order:gmatch("%d+") do
						local rid = tonumber(idStr)
						for k = 1, #members do
							if tstate.remoteId[members[k]] == rid then
								tmp[#tmp + 1] = members[k]
							end
						end
					end
					if #tmp == #members then
						ordered = tmp
					end
				end
				if not ordered then
					ordered = {}
					local tmp = {}
					for k = 1, #members do
						tmp[#tmp + 1] = { r = members[k], t = (latest[members[k]].t or 0) }
					end
					table.sort(tmp, function(x, y) return x.t < y.t end)
					for k = 1, #tmp do ordered[k] = tmp[k].r end
				end
				local steps = {}
				for i = 1, #ordered do
					local d = 0
					if i > 1 then
						d = ((latest[ordered[i]].t or 0) - (latest[ordered[i - 1]].t or 0)) * 1000
						if d < 0 then d = 0 end
					end
					steps[#steps + 1] = stepFor(ordered[i], d)
				end
				local avgSpan = nil
				if (row._closedCount or 0) > 0 then
					avgSpan = row._spanSum / row._closedCount
				end
				cand[#cand + 1] = {
					kind = "combo",
					steps = steps,
					observed_count = row.count,
					avg_span_ms = avgSpan,
					_derivedCallerFp = latest[ordered[1]] and latest[ordered[1]].callerFp or nil,
				}
			end
		end
	end
	-- merge: kandidat baru + existing (preserve user state).
	local byKey = {}
	for _, rc in ipairs(tstate.recipes) do
		if type(rc) == "table" and rc._key then
			byKey[rc._key] = rc
		end
	end
	local merged, seenKeys = {}, {}
	for _, c in ipairs(cand) do
		local key = _recipeKey(c.steps)
		if not seenKeys[key] then
			seenKeys[key] = true
			local ex = byKey[key]
			if ex then
				if not ex._pending then
					-- refresh field derived; user state (verified,
					-- success/failure, suggestions, last_result) utuh.
					ex.steps = c.steps
					ex.kind = c.kind
					ex.observed_count = c.observed_count
					ex.avg_span_ms = c.avg_span_ms
					ex._derivedCallerFp = c._derivedCallerFp
					ex.last_seen = now
				end
				-- _pending: derived freeze — konfirmasi user berjalan.
				merged[#merged + 1] = ex
			else
				local names = {}
				for i = 1, #c.steps do
					local okN, rn = pcall(function()
						return tostring(c.steps[i].remote.Name)
					end)
					names[i] = (okN and rn) or "?"
				end
				-- remotes: array weak-value (arahan data model) — sinyal
				-- GC; steps tetap pegang ref utk execute (prune saat
				-- rebuild bila Parent == nil → bounded, bukan leak).
				merged[#merged + 1] = {
					id = 0,
					kind = c.kind,
					name = table.concat(names, " → "),
					remotes = setmetatable({}, { __mode = "v" }),
					steps = c.steps,
					observed_count = c.observed_count,
					avg_span_ms = c.avg_span_ms,
					verified = false, -- HANYA user (markRecipeResult)
					success_count = 0,
					failure_count = 0,
					last_result = nil,
					last_error = nil,
					last_suggestions = {},
					first_seen = now,
					last_seen = now,
					_pending = false,
					_derivedCallerFp = c._derivedCallerFp,
					_key = key,
				}
				for i = 1, #c.steps do
					merged[#merged].remotes[i] = c.steps[i].remote
				end
			end
		end
	end
	-- existing yang tidak re-derive: PERTAHANKAN (user state prioritas —
	-- window fireLog berputar bisa menjatuhkan count di bawah threshold),
	-- KECUALI semua remotenya sudah mati (Parent nil / stale ref).
	for _, rc in ipairs(tstate.recipes) do
		if type(rc) == "table" and not seenKeys[rc._key] then
			local aliveAny = false
			local steps = rc.steps or {}
			for i = 1, #steps do
				local r = steps[i].remote
				if (typeof or type)(r) == "Instance" and r.Parent ~= nil then
					aliveAny = true
					break
				end
			end
			if aliveAny then
				merged[#merged + 1] = rc
			end
		end
	end
	-- sort display: verified desc, observed_count desc → id = index.
	table.sort(merged, function(x, y)
		local xv, yv = x.verified == true, y.verified == true
		if xv ~= yv then
			return xv
		end
		return (x.observed_count or 0) > (y.observed_count or 0)
	end)
	-- cap FIFO (arahan: cap 200): drop unverified-terlama dulu;
	-- _pending & verified diproteksi (state aktif/user-confirmed).
	local max = tstate.recipeMaxList or 200
	if #merged > max then
		local over = #merged - max
		local droppable = {}
		for i, rc in ipairs(merged) do
			if rc.verified ~= true and rc._pending ~= true then
				droppable[#droppable + 1] = { i = i, fs = rc.first_seen or 0 }
			end
		end
		table.sort(droppable, function(x, y) return x.fs < y.fs end)
		local dropSet = {}
		for k = 1, math.min(over, #droppable) do
			dropSet[droppable[k].i] = true
		end
		local capped = {}
		for i, rc in ipairs(merged) do
			if not dropSet[i] then
				capped[#capped + 1] = rc
			end
		end
		merged = capped
	end
	for i = 1, #merged do
		merged[i].id = i
	end
	tstate.recipes = merged
	return merged
end
-- [RS-3] execute — HANYA via user klik tombol Execute (tidak ada
-- auto-execute — arahan §7). Args dari snapshot capture (bukan live).
-- Fire :Namecall dari konteks exploit → hook sendiri skip via
-- safeCheckCaller → fireSeq tidak bertambah oleh fire kita sendiri →
-- window diagnosis bersih (hanya respons game yang ter-log).
tstate.executeRecipe = function(recipe)
	if not recipe or type(recipe.steps) ~= "table" then return false end
	recipe._lastExecErrors = nil
	recipe._lastExecSkipped = nil
	recipe._execStepSeq = {}
	local t0 = (os.clock and os.clock()) or 0
	-- [RS-DEV] _execStartSeq di-capture SEBELUM step 1 (snippet arahan
	-- menaruhnya setelah loop — window "remote ekstra saat execute"
	-- harus mencakup SEMUA step; tanpa ini step 1 tidak tercover).
	recipe._execStartSeq = tstate.fireSeq
	for i, step in ipairs(recipe.steps) do
		if i > 1 and (step.delay_ms or 0) > 0 then
			pcall(task.wait, (step.delay_ms or 0) / 1000)
		end
		local remote = step.remote
		if typeof(remote) ~= "Instance" or remote.Parent == nil then
			-- skip step (GC / destroyed) — dicatat utk diagnosis
			recipe._lastExecSkipped = recipe._lastExecSkipped or {}
			recipe._lastExecSkipped[i] = "gone"
		elseif table.find(BlockList, remote) then
			-- skip step (BlockList) — BlockList TIDAK dimodifikasi
			-- otomatis (arahan §7) — user yang menghapusnya.
			recipe._lastExecSkipped = recipe._lastExecSkipped or {}
			recipe._lastExecSkipped[i] = "blocked"
		else
			local args = step.args or { n = 0 }
			local n = tonumber(args.n) or #args
			local ok, err = pcall(function()
				if isA(remote, "RemoteEvent") or isA(remote, "UnreliableRemoteEvent") then
					remote:FireServer(table.unpack(args, 1, n))
				elseif isA(remote, "RemoteFunction") then
					remote:InvokeServer(table.unpack(args, 1, n))
				elseif isA(remote, "BindableEvent") then
					-- [RS-EXT] pairwise timeline TIDAK mengecualikan
					-- Bindable ([XCORR] note) — pair recipe bisa berisi
					-- Bindable:Fire; tanpa dispatch ini step = no-op senyap.
					remote:Fire(table.unpack(args, 1, n))
				elseif isA(remote, "BindableFunction") then
					remote:Invoke(table.unpack(args, 1, n))
				end
			end)
			if not ok then
				recipe._lastExecErrors = recipe._lastExecErrors or {}
				recipe._lastExecErrors[i] = tostring(err)
			end
		end
		recipe._execStepSeq[i] = tstate.fireSeq
	end
	recipe._execSpanMs = (((os.clock and os.clock()) or 0) - t0) * 1000
	recipe.last_executed = t0
	-- [RS] _pending: menunggu KONFIRMASI USER (fenomena muncul / tidak)
	-- — spy TIDAK menilai hasil sendiri (arahan §0/§7).
	recipe._pending = true
	return true
end
-- [RS-5] failure diagnosis — array of strings (guess from visible
-- delta — lihat klarifikasi atas). Urut sinyal terkuat dulu.
tstate.diagnoseFailure = function(recipe)
	local out = {}
	if not recipe or type(recipe.steps) ~= "table" then return out end
	local function add(s)
		out[#out + 1] = s
	end
	-- (1) server error saat execute — sinyal terkuat.
	if type(recipe._lastExecErrors) == "table" then
		for i = 1, #recipe.steps do
			local e = recipe._lastExecErrors[i]
			if e then
				add(("Step %d error: %s — precondition not met (server-side check / state / item / position)")
					:format(i, tostring(e)))
			end
		end
	end
	-- (2) step di-skip (BlockList / remote mati).
	if type(recipe._lastExecSkipped) == "table" then
		for i = 1, #recipe.steps do
			local why = recipe._lastExecSkipped[i]
			if why == "blocked" then
				add(("Step %d blocked — remove it from the blocklist first."):format(i))
			elseif why == "gone" then
				add(("Step %d remote no longer exists (destroyed) — recipe is stale."):format(i))
			end
		end
	end
	-- (3) remote ekstra fire saat window execute (respons game yang
	-- tidak ada di recipe) — scan fireLog _execStartSeq → sekarang.
	local startSeq = tonumber(recipe._execStartSeq)
	if startSeq then
		local inRecipe = {}
		for _, s in ipairs(recipe.steps) do
			if (typeof or type)(s.remote) == "Instance" then
				inRecipe[s.remote] = true
			end
		end
		local extras, seenExtra = {}, {}
		local log = tstate.fireLog or {}
		for j = #log, 1, -1 do
			local e = log[j]
			if not e or (e.seq or 0) <= startSeq then
				break
			end
			local r = e.remote
			if (typeof or type)(r) == "Instance" and not inRecipe[r] and not seenExtra[r] then
				seenExtra[r] = true
				local nm = tostring(e.name or "?")
				local between = ""
				if type(recipe._execStepSeq) == "table" then
					local lo, hi = 1, #recipe.steps
					for k = 1, #recipe.steps do
						if (recipe._execStepSeq[k] or 0) >= (e.seq or 0) then
							hi = k - 1
							break
						end
					end
					if hi < lo then
						hi = lo
					end
					between = (" (between steps %d–%d)"):format(lo, hi)
				end
				extras[#extras + 1] = ("During execute, remote %s fired%s but is not in this recipe. Try including %s.")
					:format(nm, between, nm)
				if #extras >= 3 then
					break
				end
			end
		end
		for _, s in ipairs(extras) do
			add(s)
		end
	end
	-- (4) caller mismatch: recipe dari game-script caller, execute dari
	-- exploit (executeRecipe SELALU user klik = konteks exploit).
	if type(recipe._derivedCallerFp) == "string" then
		add("Recipe captured from game-script caller. Executed from exploit. Server may check caller source.")
	end
	-- (5) timing mismatch: span aktual > 2× avg_span_ms.
	local span = tonumber(recipe._execSpanMs)
	local avg = tonumber(recipe.avg_span_ms)
	if span and avg and avg > 0 and span > 2 * avg then
		add(("Timing too slow (%d ms vs %d ms expected). Try faster.")
			:format(math.floor(span), math.floor(avg)))
	end
	-- (6) args berubah dari capture (state game bergeser).
	do
		local log = tstate.fireLog or {}
		for i, s in ipairs(recipe.steps) do
			local r = s.remote
			if (typeof or type)(r) == "Instance" then
				for j = #log, 1, -1 do
					local e = log[j]
					if e and e.remote == r then
						local cur = tostring(e.args or "")
						local cap = tostring(s.argsPreview or "")
						if cur ~= "" and cap ~= "" and cur ~= cap then
							add(("Step %d args differ from capture. Try captured args (game state may have changed).")
								:format(i))
						end
						break
					end
				end
			end
		end
	end
	-- (7) belum pernah verified (generic — paling akhir).
	if recipe.verified ~= true then
		add("Recipe never verified by you. Not confirmed to work — try again or look for other conditions.")
	end
	-- fallback jujur: tanpa delta terlihat apapun.
	if #out == 0 then
		add("No visible delta detected (no exec error, no extra remote, timing/args look the same). Server-side state may differ — position/item/time not visible to the spy.")
	end
	-- cap utk UI-light: keep 6 terkuat.
	while #out > 6 do
		table.remove(out)
	end
	return out
end
-- [RS-4] konfirmasi USER — satu-satunya jalur verified = true.
tstate.markRecipeResult = function(recipe, worked)
	if not recipe then return end
	if worked == true then
		recipe.verified = true -- user confirmation ONLY (bukan auto)
		recipe.success_count = (recipe.success_count or 0) + 1
		recipe.last_result = "success"
		recipe.last_error = nil
		recipe.last_suggestions = {}
	else
		recipe.failure_count = (recipe.failure_count or 0) + 1
		recipe.last_result = "failure"
		local errs = recipe._lastExecErrors
		if type(errs) == "table" then
			for i = 1, #(recipe.steps or {}) do
				if errs[i] then
					recipe.last_error = ("step %d: %s"):format(i, tostring(errs[i]))
					break
				end
			end
		else
			recipe.last_error = nil
		end
		recipe.last_suggestions = tstate.diagnoseFailure(recipe)
	end
	recipe._pending = false
end
-- [RS-2b] poll rebuild 2 detik (arahan: poll / pcall — panel membaca
-- data terbaru). Stop-flag dibunuh tstate.cleanup (pola [PATCH KRITIK B3]).
tstate._recipePollAlive = true
task.spawn(function()
	while tstate._recipePollAlive do
		pcall(tstate.rebuildRecipes)
		task.wait(2)
	end
end)

-- PROT-3.1: hook integrity check (namecall + direct + bindable)
-- Never silent-blind: tstate.hookIntegrityReport selalu update.
tstate.checkHookIntegrity = function()
	local rep = tstate.hookIntegrityReport
	rep.lastCheck = os.clock and os.clock() or 0
	if tstate.namecallHooked then
		if type(getrawmetatable) == "function" then
			local okMT, mt = pcall(getrawmetatable, game)
			if okMT and type(mt) == "table" then
				local nc = mt.__namecall
				if type(nc) ~= "function" then
					tstate.namecallHooked = false
					tstate.oldNamecall = nil
					rep.fails = rep.fails + 1
					local ok = installNamecall(true)
					if ok then rep.reinstallOk = rep.reinstallOk + 1; rep.status = "reinstalled:namecall"
					else rep.status = "failed:namecall" end
					return rep.status
				end
			end
		end
	end
	local broken = {}
	-- [FIX C2-15] baca referensi old-hook via accessor (stealthRefStore-aware).
	if directHookState.fireServer and type(tstate._refGet("oldFireServer")) ~= "function" then
		broken[#broken + 1] = "fireServer"; directHookState.fireServer = false
	end
	if directHookState.unreliableFireServer and type(tstate._refGet("oldUnreliableFireServer")) ~= "function" then
		broken[#broken + 1] = "unreliableFireServer"; directHookState.unreliableFireServer = false
	end
	if directHookState.invokeServer and type(tstate._refGet("oldInvokeServer")) ~= "function" then
		broken[#broken + 1] = "invokeServer"; directHookState.invokeServer = false
	end
	if tstate.visBindFireHooked and type(tstate.visBindableFireHook) ~= "function" then
		broken[#broken + 1] = "bindableFire"; tstate.visBindFireHooked = false
	end
	if tstate.visBindInvokeHooked and type(tstate.visBindableInvokeHook) ~= "function" then
		broken[#broken + 1] = "bindableInvoke"; tstate.visBindInvokeHooked = false
	end
	if #broken > 0 then
		rep.fails = rep.fails + 1
		rep.status = "broken:" .. table.concat(broken, ",")
		if tstate.visHookBindables then pcall(tstate.visHookBindables) end
		pcall(refreshBlockNamecall)
		return rep.status
	end
	rep.status = "ok"
	return "ok"
end
tstate._startIntegrityLoop = function()
	if not (type(task) == "table" and type(task.spawn) == "function") then return end
	pcall(task.spawn, function()
		-- [FIX AD-6] ADAPTIVE interval: 30 detik pertama = 0.5s — window
		-- deteksi setelah hook dibongkar mengecil (game yang kick 1-2 detik
		-- setelah tamper tertangkap sebelum kick terjadi); setelahnya
		-- backoff gradual ke 3s (CPU kembali normal). Status != "ok" ->
		-- reset ke 0.5s (restore cepat). Logika checkHookIntegrity TIDAK
		-- diubah — hanya interval.
		local delay = 0.5
		local started = os.clock()
		while true do
			if not tstate.enabled then break end
			pcall(tstate.checkHookIntegrity)
			local st = tstate.hookIntegrityReport.status or "ok"
			if st ~= "ok" then
				delay = 0.5
			elseif (os.clock() - started) <= 30 then
				delay = 0.5
			else
				delay = math.min(delay + 0.25, 3)
			end
			task.wait(delay)
		end
	end)
end

-- BYPASS-3.2: generic admin framework bypass registry
tstate.adminFrameworks = tstate.adminFrameworks or {
	adonis = {
		detect = function(v)
			local typeOf = typeof or type
			return typeOf(v) == "table"
				and typeOf(rawget(v, "Detected")) == "function"
				and (typeOf(rawget(v, "Kill")) == "function"
					or (rawget(v, "Variables") ~= nil and rawget(v, "Process") ~= nil))
		end,
		bypass = function(v, hookf)
			local DetectedMeth = rawget(v, "Detected")
			local KillMeth = rawget(v, "Kill")
			if type(DetectedMeth) == "function" then
				pcall(hookf, DetectedMeth, function(_, _) return true end)
			end
			if type(KillMeth) == "function" then
				pcall(hookf, KillMeth, function(_) return nil end)
			end
			return DetectedMeth ~= nil
		end,
	},
	kohls = {
		detect = function(v)
			local typeOf = typeof or type
			return typeOf(v) == "table"
				and typeOf(rawget(v, "Commands")) == "table"
				and typeOf(rawget(v, "CommandHandler")) == "function"
		end,
		bypass = function(v, hookf)
			local handler = rawget(v, "CommandHandler")
			if type(handler) ~= "function" then return false end
			local old
			pcall(function()
				old = hookf(handler, function(cmd, ...)
					if type(cmd) == "string" and cmd:lower():find("kick") then return nil end
					return old(cmd, ...)
				end)
			end)
			return true
		end,
	},
	hdadmin = {
		detect = function(v)
			local typeOf = typeof or type
			return typeOf(v) == "table"
				and rawget(v, "Admin") ~= nil
				and typeOf(rawget(v, "Kick")) == "function"
		end,
		bypass = function(v, hookf)
			local kick = rawget(v, "Kick")
			if type(kick) ~= "function" then return false end
			pcall(hookf, kick, function() return nil end)
			return true
		end,
	},
}
tstate.adminBypassHit = tstate.adminBypassHit or {}
tstate.runGenericBypass = function()
	if tstate.genericBypassDone then return tstate.genericBypassDone end
	local gc = getgc or (debug and debug.getgc)
	local hookf = hookfunction
	if not (gc and hookf) then return false end
	local hitAny = false
	-- [ENH-6-ENVFAST] fast-path getrenv(): scan env game dulu dengan
	-- pattern registry yang SAMA (tstate.adminFrameworks) — env jauh lebih
	-- kecil dari GC penuh (cepat, minim false-positive). Hit -> bypass +
	-- tandai done, GC scan di-skip. Miss -> GC scan lama tetap jalan
	-- (jangan dihapus: env scan bisa miss framework yang di-load lokal
	-- di script). getrenv TIDAK di-hook — read-only detection.
	tstate.capGetrenv = (type(getrenv) == "function")
	if tstate.capGetrenv then
		local okEnv, genv = pcall(getrenv)
		if okEnv and type(genv) == "table" then
			for _, value in pairs(genv) do
				if typeof(value) == "table" then
					for name, pattern in pairs(tstate.adminFrameworks) do
						if not tstate.adminBypassHit[name] then
							local okD, isFw = pcall(pattern.detect, value)
							if okD and isFw then
								local okB, did = pcall(pattern.bypass, value, hookf)
								if okB and did then
									tstate.adminBypassHit[name] = true
									hitAny = true
								end
							end
						end
					end
				end
			end
		end
	end
	if hitAny then
		tstate.genericBypassDone = true
		if tstate.adminBypassHit.adonis then
			tstate.adonisBypassed = true
		end
		return true
	end
	local okGc, list = pcall(gc, true)
	if not okGc or type(list) ~= "table" then return false end
	for _, value in ipairs(list) do
		if typeof(value) == "table" then
			for name, pattern in pairs(tstate.adminFrameworks) do
				if not tstate.adminBypassHit[name] then
					local okD, isFw = pcall(pattern.detect, value)
					if okD and isFw then
						local okB, did = pcall(pattern.bypass, value, hookf)
						if okB and did then
							tstate.adminBypassHit[name] = true
							hitAny = true
						end
					end
				end
			end
		end
	end
	tstate.genericBypassDone = hitAny
	if tstate.adminBypassHit.adonis then
		tstate.adonisBypassed = true
	end
	return hitAny
end
-- [ENH-5-PROT] start integrity loop (safe: pcall'd, breaks bila disabled)
pcall(tstate._startIntegrityLoop)

tstate.handler = function(self, method, args, results)
-- [ENH-5] chokepoint: semua 4 call sites (namecall + 3 direct hooks)
-- feed here. Trackers (schema/timing/caller) di-wire di bawah.
	-- [ENH-5-ANA] trackers: schema + timing + capture, pcall-safe,
	-- metadata-only (tidak ubah kebijakan log). deep dari args.deep.
	-- [ENH-5-LIFE] note: method destroy/clone di-dispatch langsung di
	-- namecall replacement (hook __namecall selalu terpasang, lihat
	-- refreshBlockNamecall), tidak melewati handler ini — call sites
	-- hanya mengirim fireserver/invokeserver/fire/invoke.
	pcall(tstate.trackArgSchema, self, args)
	pcall(tstate.trackTiming, self, os.clock and os.clock() or 0)
	pcall(tstate.trackCaller, self, args and args.deep or nil)
	-- [XCORR-WIRE] korelasi lintas remote: append timeline global
	-- (fireLog) + deteksi pair dalam window. Chokepoint sama dgn
	-- tracker schema/timing/caller — tidak ada capture tambahan
	-- per call (arahan: handler tidak diubah utk RemoteEvent).
	pcall(tstate.trackFire, self, method, args)
	if method == "fireserver" and isRemoteEvent(self) then
		if not table.find(BlockList, self) and not table.find(IgnoreList, self)
			and not remoteMatchesArgRule(self, args, argIgnoreRules) then
			tstate.addToList(true, self, args, results, "FireServer")
		end
	elseif method == "invokeserver" and isA(self, "RemoteFunction") then
		-- [ENH-5-RET] return-type distribution untuk RemoteFunction
		-- (chokepoint = satu titik wiring utk semua call site). Read-only:
		-- hanya agregasi results, data tidak diubah.
		pcall(tstate.trackReturnType, self, results)
		if not table.find(BlockList, self) and not table.find(IgnoreList, self)
			and not remoteMatchesArgRule(self, args, argIgnoreRules) then
			tstate.addToList(false, self, args, results, "InvokeServer")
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
		-- [DEEP-ERRPATH] metadata error (remote throw) ikut ke preview MCP
		return {
			count = n,
			values = values,
			truncated = n > maxItems,
			error = pack.error,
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
		for index, remote in ipairs(remotes) do
			-- [FIX-COND] kondisi lama `remote and remote.Parent ~= nil or remote`
			-- selalu truthy selama remote ada — cek Parent tidak berefek apa pun.
			if remote then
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

		for _, remote in ipairs(getRemoteInstances()) do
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
	-- [FIX C4-17] alias tstate.api (penamaan jujur: internal API lokal);
	-- tstate.mcp dipertahankan untuk kompatibilitas script user lama.
	tstate.api = bridge

	bridge.name = "Archelon Spy Internal API" -- [FIX DS-MCPDOC/C4-17] honest: API lokal, bukan protokol MCP penuh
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
		for _, logs in ipairs(remoteLogs) do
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
		for index, remote in ipairs(remotes) do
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
		for _, remote in ipairs(all) do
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
			if not isRemoteEvent(remote) then
				return { ok = false, error = "incoming event replay requires a RemoteEvent" }
			end
			local n = entry.args and (entry.args.n or #entry.args) or 0
			-- [ENH-FIRESIG] firesignal + fallback getconnections — executor
			-- tanpa firesignal kini tetap bisa replay event masuk.
			local fired = false
			for _ = 1, times do
				local okF = tstate.fireSignalSafe(remote.OnClientEvent, table.unpack(entry.args or {}, 1, n))
				fired = fired or okF
			end
			if not fired then
				return { ok = false, error = "cannot fire OnClientEvent (firesignal & getconnections unavailable)" }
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
		for _, child in ipairs(RemoteScrollFrame:GetChildren()) do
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
		tstate.visDeepBadges = nil
		-- [FIX C2-8] stealth: direct hook TIDAK dipasang -> namecall wajib log.
		tstate.namecallLoggingRequired = (tstate.directColonSupported ~= true) or tstate.stealthMode
		refreshBlockNamecall()
		unstacked = {}
		lookingAt = nil
		lookingAtArgs = nil
		lookingAtButton = nil
		callLocked = false
		-- [FIX-PARITY] UI "Clear logs" me-reset ini; bridge.clear dulu
		-- meninggalkan spam tetap aktif + indeks call terpilih stale.
		tstate.visLookingAtCallIdx = nil
		if tstate.spamRemote and type(tstate.spamRemote.setEnabled) == "function" then
			tstate.spamRemote.setEnabled(false)
		end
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

	for _, target in ipairs(targets) do
		pcall(function()
			-- [FIX AD-5] mode tersembunyi (tstate.hideObviousGenvKeys /
			-- getgenv().hideObviousGenvKeys = true sebelum load): HANYA alias
			-- generik pendek — tidak ada nama ArchelonSpy/ASPY/MCP/API di
			-- getgenv. Akses console: getgenv()._a.ping() / getgenv()._h.api.
			if tstate.hideObviousGenvKeys == true then
				target._a = bridge
				return
			end
			-- [FIX C4-17] alias API jujur di depan; alias MCP lama dipertahankan
			-- untuk kompatibilitas script user yang sudah memakai nama lama.
			target.ARCHELONSPY_API = bridge
			target.ArchelonSpyAPI = bridge
			target.ASPY_API = bridge
			target.ARCHELONSPY_MCP = bridge
			target.ArchelonSpyMCP = bridge
			target.ASPY_MCP = bridge
			target.ARCHELONSPY_MCP_OPTIONS = options
			target.ARCHELONSPY_API_OPTIONS = options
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
	-- [FIX C2-12] matikan pemroses queue dispatch (loop while berhenti).
	tstate._queueProcRunning = false
	-- [XCORR-CLEANUP] state korelasi dilepas saat cleanup: timeline
	-- fireLog + agregat sequences/cooccur berumur panjang (anti leak).
	pcall(function()
		if tstate.resetCorrelation then tstate.resetCorrelation() end
	end)
	-- [NWAY-CLEANUP] resetCorrelation (di atas) sudah mengosongkan
	-- state N-way; baris ini hanya mengulang release transient
	-- cluster (anti leak belt-and-suspenders).
	tstate._comboCluster = nil
	-- [MUT-CLEANUP] mutation OFF saat cleanup (safety: active tool
	-- jangan tertinggal ON). Rules TIDAK di-clear — arahan toggle
	-- ON jangan auto-clear; restore session berikutnya tetap jujur.
	tstate.mutationEnabled = false
	-- [PATCH KRITIK B3] matikan poll loop badge sebelum GUI dihancurkan
	tstate.visPollAlive = false
	-- [RS] matikan poll loop Recipe System (rebuild + render) — pola
	-- stop-flag yang sama.
	tstate._recipePollAlive = false
	local mcpBridge = tstate.mcp
	if type(mcpBridge) == "table" then
		mcpBridge.ready = false
		local targets = type(tstate.mcpTargets) == "table" and tstate.mcpTargets or {}
		for _, target in ipairs(targets) do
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
				-- [FIX C4-17] bersihkan alias API baru juga.
				if rawget(target, "ARCHELONSPY_API") == mcpBridge then
					target.ARCHELONSPY_API = nil
				end
				if rawget(target, "ArchelonSpyAPI") == mcpBridge then
					target.ArchelonSpyAPI = nil
				end
				if rawget(target, "ASPY_API") == mcpBridge then
					target.ASPY_API = nil
				end
				if rawget(target, "ARCHELONSPY_MCP_OPTIONS") ~= nil then
					target.ARCHELONSPY_MCP_OPTIONS = nil
				end
				if rawget(target, "ARCHELONSPY_API_OPTIONS") ~= nil then
					target.ARCHELONSPY_API_OPTIONS = nil
				end
				-- [FIX AD-5] alias generik mode tersembunyi ikut dibersihkan.
				if rawget(target, "_a") == mcpBridge then
					target._a = nil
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
	for _, c in ipairs(connections) do
		pcall(function()
			c:Disconnect()
		end)
	end
	-- [FIX-CLR] koneksi infrastruktur (keybind) ikut dilepas saat cleanup
	for _, c in pairs(tstate.infraConnections or {}) do
		pcall(function()
			c:Disconnect()
		end)
	end
	for _, c in pairs(clientEventConns) do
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
	-- [FIX C2-15] baca referensi old-hook via accessor (stealthRefStore-aware).
	if directHookState.fireServer and tstate._refGet("oldFireServer") then
		local restored = false
		if type(restoreFunction) == "function" then
			restored = pcall(function()
				restoreFunction(baseFireServer)
			end)
		end
		if not restored then
			restored = pcall(function()
				hookFunction(baseFireServer, tstate._refGet("oldFireServer"))
			end)
		end
		if restored then
			directHookState.fireServer = false
		end
	end
	if directHookState.unreliableFireServer and tstate._refGet("oldUnreliableFireServer") and type(baseUnreliableFireServer) == "function" then
		local restored = false
		if type(restoreFunction) == "function" then
			restored = pcall(function()
				restoreFunction(baseUnreliableFireServer)
			end)
		end
		if not restored then
			restored = pcall(function()
				hookFunction(baseUnreliableFireServer, tstate._refGet("oldUnreliableFireServer"))
			end)
		end
		if restored then
			directHookState.unreliableFireServer = false
		end
	end
	if directHookState.invokeServer and tstate._refGet("oldInvokeServer") then
		local restored = false
		if type(restoreFunction) == "function" then
			restored = pcall(function()
				restoreFunction(baseInvokeServer)
			end)
		end
		if not restored then
			restored = pcall(function()
				hookFunction(baseInvokeServer, tstate._refGet("oldInvokeServer"))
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
	local bridge = tstate.api or tstate.mcp -- [FIX C4-17] alias API dulu
	local act = tstate.mcpActivity
	local n = (type(act) == "table") and #act or 0
	if bridge and bridge.ready then
		MCPBadge.Text = "API: ON"
		MCPBadge.TextColor3 = Color3.fromRGB(76, 209, 55)
	else
		MCPBadge.Text = "API: OFF"
		MCPBadge.TextColor3 = Color3.fromRGB(127, 143, 166)
	end
	MCPBadge.Text = MCPBadge.Text .. " " .. tostring(n)
	MCPBadge.Visible = true
end

local function refreshMCPPanel()
	if not MCPListScroll then return end
	for _, c in ipairs(MCPListScroll:GetChildren()) do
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
		row.Text = "// belum ada aktivitas Internal API — panggil helper (mis. ARCHELONSPY_API.ping())"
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
		for _, logs in ipairs(remoteLogs) do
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
		MCPPanelTitle.Text = "Internal API Activity (" .. tostring(#(tstate.mcpActivity or {})) .. ")"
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
-- [FIX C2-8] stealth mode: 2 hook Bindable di-skip — namecall yang
-- menangani logging Bindable (bindableOutbound di wrapper namecall).
if tstate.stealthMode then return end
if type(hookFunction) ~= "function" then return end
local _bb = tstate.visBindables
if not _bb or type(_bb.baseFire) ~= "function" then return end
local oldFireB, oldInvokeB
if not tstate.visBindFireHooked then
	local hookedFire = hookClone(function(self, ...)
		if tstate.enabled and typeof(self) == "Instance"
			and self:IsA("BindableEvent") and tstate.bindableScan and not safeCheckCaller() then
			-- [FIX C2-11] latency accounting (lihat hookedFireServer).
			local lat0 = os.clock()
			local args = table.pack(...)
			-- [FIX-BIND-BLOCK] BlockList + rule Block per-arg kini dihormati di
			-- jalur direct hook — dulu hanya di jalur namecall: executor dengan
			-- hookfunction tidak pernah benar-benar memblokir Bindable.
			if table.find(BlockList, self) or remoteMatchesArgRule(self, args, argBlockRules) then
				return
			end
			-- [FIX C2-10] tstate.pcallOld (default true): false -> old()
			-- LANGSUNG tanpa pcall (stack lebih bersih; [DEEP-ERRPATH] hilang).
			-- [DEEP-ERRPATH] log juga jalur error lalu rethrow (lihat
			-- installNamecall).
			local results
			local rethrow
			if tstate.pcallOld == false then
				results = table.pack(oldFireB(self, ...))
			else
				local packed = table.pack(pcall(oldFireB, self, ...))
				if packed[1] then
					results = table.pack(table.unpack(packed, 2, packed.n))
				else
					-- [DEEP-ERRPATH] error = METADATA, bukan return value —
					-- remote yang throw tidak "mengembalikan" string error.
					results = table.pack()
					results.error = tostring(packed[2])
					rethrow = packed[2]
				end
			end
			-- [FIX-DISPATCH] dispatch SAMA dengan call site lain (namecall + 3
			-- direct hook): [FIX C2-12] tstate._dispatchHandler (default
			-- task.spawn + pcall; asyncDispatch=true -> queue). addToList
			-- sengaja me-raise error (setelah restore identity) — tanpa
			-- spawn+pcall, error itu bocor ke jalur :Fire game dan memecahkan
			-- perilaku game.
			if tstate.visBindableHandler then
				tstate._dispatchHandler(function()
					return tstate.visBindableHandler(self, "fire", args, results)
				end)
			end
			local HL = tstate.hookLatency
			if HL then
				local dt = os.clock() - lat0
				HL.count = HL.count + 1
				HL.total = HL.total + dt
				if dt > HL.max then
					HL.max = dt
				end
			end
			if rethrow ~= nil then
				error(rethrow, 0)
			end
			return table.unpack(results, 1, results.n)
		end
		return oldFireB(self, ...)
	end)
	local okF, prevF = pcall(hookFunction, _bb.baseFire, hookedFire)
	if okF and type(prevF) == "function" then
		oldFireB = prevF
		-- [FIX C2-15] referensi old-hook via accessor (default tstate).
		if tstate._refGet("oldBindableFire") == nil then
			tstate._refSet("oldBindableFire", prevF)
		end
		tstate.visBindFireHooked = true
		-- [FIX U3-RESTORE E] simpan hook yg terpasang utk verifikasi restore.
		tstate.visBindableFireHook = hookedFire
	elseif okF and type(restoreFunction) == "function" then
		-- [FIX-BADPREV] hook terpasang tanpa referensi lama — pulihkan.
		pcall(restoreFunction, _bb.baseFire)
	end
end
if type(_bb.baseInvoke) == "function" and not tstate.visBindInvokeHooked then
	local hookedInvoke = hookClone(function(self, ...)
		if tstate.enabled and typeof(self) == "Instance"
			and self:IsA("BindableFunction") and tstate.bindableScan and not safeCheckCaller() then
			-- [FIX C2-11] latency accounting (lihat hookedFireServer).
			local lat0 = os.clock()
			local args = table.pack(...)
			-- [FIX-BIND-BLOCK] BlockList + rule Block per-arg kini dihormati
			-- (konsisten dengan hookedFire di atas & jalur namecall).
			if table.find(BlockList, self) or remoteMatchesArgRule(self, args, argBlockRules) then
				return nil
			end
			-- [FIX C2-10] tstate.pcallOld (default true): false -> old()
			-- LANGSUNG tanpa pcall (stack lebih bersih; [DEEP-ERRPATH] hilang).
			-- [DEEP-ERRPATH] log juga jalur error lalu rethrow (lihat
			-- installNamecall).
			local results
			local rethrow
			if tstate.pcallOld == false then
				results = table.pack(oldInvokeB(self, ...))
			else
				local packed = table.pack(pcall(oldInvokeB, self, ...))
				if packed[1] then
					results = table.pack(table.unpack(packed, 2, packed.n))
				else
					-- [DEEP-ERRPATH] error = METADATA, bukan return value —
					-- remote yang throw tidak "mengembalikan" string error.
					results = table.pack()
					results.error = tostring(packed[2])
					rethrow = packed[2]
				end
			end
			-- [FIX-DISPATCH] [FIX C2-12] tstate._dispatchHandler (konsisten
			-- dengan semua call site lain) — error handler tidak bocor ke
			-- jalur :Invoke game.
			if tstate.visBindableHandler then
				tstate._dispatchHandler(function()
					return tstate.visBindableHandler(self, "invoke", args, results)
				end)
			end
			local HL = tstate.hookLatency
			if HL then
				local dt = os.clock() - lat0
				HL.count = HL.count + 1
				HL.total = HL.total + dt
				if dt > HL.max then
					HL.max = dt
				end
			end
			if rethrow ~= nil then
				error(rethrow, 0)
			end
			return table.unpack(results, 1, results.n)
		end
		return oldInvokeB(self, ...)
	end)
	local okI, prevI = pcall(hookFunction, _bb.baseInvoke, hookedInvoke)
	if okI and type(prevI) == "function" then
		oldInvokeB = prevI
		-- [FIX C2-15] referensi old-hook via accessor (default tstate).
		if tstate._refGet("oldBindableInvoke") == nil then
			tstate._refSet("oldBindableInvoke", prevI)
		end
		tstate.visBindInvokeHooked = true
		-- [FIX U3-RESTORE E] simpan hook yg terpasang utk verifikasi restore.
		tstate.visBindableInvokeHook = hookedInvoke
	elseif okI and type(restoreFunction) == "function" then
		-- [FIX-BADPREV] hook terpasang tanpa referensi lama — pulihkan.
		pcall(restoreFunction, _bb.baseInvoke)
	end
end
-- flag lama dipertahankan sebagai derived (compat): true hanya bila
-- KEDUanya terpasang
tstate.visBindableHooked = (tstate.visBindFireHooked == true and tstate.visBindInvokeHooked == true)
end

-- [PATCH INTG D] pemulihan hook Bindable yang bersih: dipanggil dari
-- tstate.cleanup() — pulihkan Fire & Invoke satu per satu, reset flag.
tstate.visRestoreBindables = function()
-- [FIX U5-RESTORE] SEMANTIK & VERIFIKASI:
-- hookFunction(base, new) set-and-get: return = fungsi yang AKTIF sebelum
-- call; tidak ada API read-only utk membaca hook aktif.
-- [FIX RESTORE-PROBE] identitas hook aktif dicek lewat PROBE: pasang
-- ourHook SEBAGAI DIRINYA SENDIRI; prev (return) = fungsi aktif sebelumnya.
--   prev == ourHook -> TERVERIFIKASI milik kita (probe = no-op) ->
--                      restore ke oldRef, lalu VERIFIKASI hasil gantinya.
--   prev == oldRef  -> hook kita tidak aktif -> revert ke prev + verifikasi.
--   prev lain       -> hook pihak ketiga aktif -> revert ke prev + verifikasi.
-- [FIX RESTORE-UNDO] pemeriksaan telat harus MEMBATALKAN perubahan yang
-- sudah terjadi: SETIAP call hookFunction yang kita lakukan diverifikasi
-- return-nya. Bila yang digusur BUKAN fungsi yang barusan kita pasang
-- (pihak ketiga masuk di antara dua call kita — race), fungsi yang
-- tergusur LANGSUNG dipasang ulang (undo) dan hasil undonya pun
-- diverifikasi. Hanya SATU undo — bila rantai masih berubah (chain in
-- flux) berhenti & lapor jujur. Dengan ini status "unverified" kembali
-- MENJAMIN rantai tidak berubah oleh kita (di luar jendela sesaat antara
-- dua call yang tak terhindarkan dari API set-and-get; pola probe+revert
-- sama seperti probe FireServer di atas).
-- [FIX RESTORE-ORDER] ourHook == nil diperiksa SEBELUM semua call — tanpa
-- referensi hook, UNVERIFIED tanpa menyentuh rantai sama sekali.
-- (Riwayat: v-lama restore duluan baru cek, ourHook==nil -> false
-- positive "restored"; round-4 probe-first, tapi restore/revert yang
-- menggusur pihak ketiga hanya DILAPORKAN (tidak dibatalkan) dan jalur
-- revert menganggap pcall-sukses sebagai bukti cukup.)
local _bb = tstate.visBindables
if not _bb then return end
local fireRestored, invokeRestored = false, false
local fireStatus, invokeStatus = "not hooked", "not hooked"
local function doRestore(hookedFlag, oldRef, baseFn, ourHook)
	-- returns: status, confirmed (confirmed=true -> reset flag & referensi)
	if not hookedFlag then
		return "not hooked", true
	end
	-- [FIX RESTORE-ORDER] cek referensi SEBELUM menyentuh rantai: tanpa
	-- ourHook, hasilnya tak terverifikasi — JANGAN panggil hookFunction
	-- (tidak mengubah rantai fungsi yang identitasnya tak bisa dipastikan).
	if ourHook == nil then
		-- tidak ada referensi hook tersimpan -> tidak bisa verifikasi
		return "unverified (no hook reference saved)", false
	end
	if type(oldRef) ~= "function" or type(baseFn) ~= "function" or type(hookFunction) ~= "function" then
		return "restore failed (missing reference/API)", false
	end
	-- [FIX RESTORE-PROBE] PROBE dulu, pulihkan NANTI: pasang ourHook sebagai
	-- dirinya sendiri — return-nya adalah fungsi yang aktif SEBELUM probe.
	local okP, prev = pcall(hookFunction, baseFn, ourHook)
	if not okP or type(prev) ~= "function" then
		-- probe gagal/kosong: state pasca-probe tidak diketahui (bisa sudah
		-- terpasang ourHook tanpa referensi revert) — lapor jujur, jangan
		-- sentuh apa pun lagi.
		return "restore failed (probe)", false
	end
	if prev == ourHook then
		-- identitas TERVERIFIKASI (probe = no-op, memasang ulang fungsi yang
		-- sama) -> aman restore, lalu VERIFIKASI hasil penggantinya.
		local okR, replaced = pcall(hookFunction, baseFn, oldRef)
		if not okR or type(replaced) ~= "function" then
			return "restore failed (no return value)", false
		end
		if replaced == ourHook then
			-- hook kita sedang aktif & baru diganti old -> terverifikasi
			return "restored (verified)", true
		end
		if replaced == oldRef then
			-- seseorang sudah memulihkan di antara probe & restore; state
			-- akhir = oldRef (tujuan restore) — hook kita tidak aktif.
			return "already restored (hook not active)", true
		end
		-- [FIX RESTORE-UNDO] pihak ketiga masuk di antara probe & restore —
		-- restore barusan MENGGUSUR hook mereka. Cek terlambat tidak
		-- berarti apa-apa tanpa pembatalan: pasang ulang fungsi yang tergusur
		-- (undo), VERIFIKASI hasil undonya (unDisplaced harus = oldRef yang
		-- barusan kita pasang), lalu lapor unverified.
		local okU, unDisplaced = pcall(hookFunction, baseFn, replaced)
		if not okU then
			return "restore failed (could not undo)", false
		end
		if unDisplaced == oldRef then
			return "unverified (chain changed during restore; displaced function reinstalled)", false
		end
		-- undo sendiri menggusur fungsi lain — rantai sedang diubah pihak
		-- lain secara aktif; berhenti setelah satu undo, lapor apa adanya.
		return "unverified (chain in flux after undo)", false
	end
	-- prev ~= ourHook: hook kita TIDAK aktif. Probe barusan memasang
	-- ourHook di atas prev -> revert ke prev & VERIFIKASI hasil penggantian:
	-- yang digusur revert harus persis ourHook yang dipasang probe —
	-- pcall-sukses saja bukan bukti (bisa menggusur pihak ketiga).
	local okV, displaced = pcall(hookFunction, baseFn, prev)
	if not okV or type(displaced) ~= "function" then
		return "restore failed (probe could not revert)", false
	end
	if displaced ~= ourHook then
		-- [FIX RESTORE-UNDO] rantai berubah di antara probe & revert —
		-- revert barusan MENGGUSUR fungsi pihak ketiga: pasang ulang fungsi
		-- itu (undo), verifikasi hasil undonya (unDisplaced harus = prev),
		-- lalu lapor unverified.
		local okU, unDisplaced = pcall(hookFunction, baseFn, displaced)
		if not okU then
			return "restore failed (could not undo)", false
		end
		if unDisplaced == prev then
			return "unverified (chain changed during revert; displaced function reinstalled)", false
		end
		return "unverified (chain in flux after undo)", false
	end
	if prev == oldRef then
		-- hook kita tidak aktif (sudah pulih / tak pernah terpasang);
		-- revert terverifikasi menggusur ourHook saja -> rantai utuh.
		return "already restored (hook not active)", true
	end
	-- hook pihak ketiga aktif; revert terverifikasi menggusur ourHook saja
	-- -> rantai mereka kembali persis semula.
	return "unverified (unexpected function in place; chain left unchanged)", false
end
-- [FIX C2-15] baca/tulis referensi old-hook via accessor (stealthRefStore-aware).
local fs, fc = doRestore(tstate.visBindFireHooked, tstate._refGet("oldBindableFire"), _bb.baseFire, tstate.visBindableFireHook)
fireStatus = fs
if fc then
	tstate.visBindFireHooked = false
	tstate._refSet("oldBindableFire", nil)
	tstate.visBindableFireHook = nil
	fireRestored = true
end
local is, ic = doRestore(tstate.visBindInvokeHooked, tstate._refGet("oldBindableInvoke"), _bb.baseInvoke, tstate.visBindableInvokeHook)
invokeStatus = is
if ic then
	tstate.visBindInvokeHooked = false
	tstate._refSet("oldBindableInvoke", nil)
	tstate.visBindableInvokeHook = nil
	invokeRestored = true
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
	-- [XCORR-WIRE-BIND] Bindable ikut timeline korelasi (method
	-- tersimpan "fire"/"invoke" — sudah berbeda dari method
	-- RemoteEvent "fireserver"/"invokeserver" sehingga entry
	-- timeline bindable vs remote tidak ambigu).
	pcall(tstate.trackFire, self, method, args)
	if method == "fire" and self:IsA("BindableEvent") then
		if not table.find(IgnoreList, self) then
			tstate.addToList(true, self, args, results, "Bindable:Fire")
		end
	elseif method == "invoke" and self:IsA("BindableFunction") then
		if not table.find(IgnoreList, self) then
			tstate.addToList(false, self, args, results, "Bindable:Invoke")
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
	for _, c in ipairs(list:GetChildren()) do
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

-- ============================================================
-- [FIX-WIRE] tombol fitur (Script Scanner / Closure Spy) dibuat SEBELUM
-- wiring-nya: sebelumnya visWireScriptScan()/visWireClosureSpy() mencari
-- tombol yang BARU dibuat setelahnya — guard `if not btn then return end`
-- membuat kedua fitur mati senyap (panel ada, klik tidak berfungsi).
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
	for _, c in ipairs(list:GetChildren()) do
		if c:IsA("TextButton") and c.Name == "SSRow" then
			c:Destroy()
		end
	end
	local n = 4
	local count = 0
	-- [FIX-DEAD] dead locals dihapus: `scanFn` tak pernah dipakai; `seen`
	-- diisi tapi tak pernah dibaca (scan tanpa dedup tidak butuh map).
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
-- [SR-16] export agar tab GAME SCRIPTS di Script Reader bisa memicu scan
-- tanpa klik tombol lama (tombol kini dipindah jadi tab container).
tstate._scanScripts = scanScripts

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
	for _, c in ipairs(list:GetChildren()) do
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
							-- [FIX U4-CLOSURE] bedakan "panggilan API gagal" (not okU) dari
							-- "tidak ada upvalue lagi" (okU & not un). Sebagian terbaca lalu
							-- gagal -> dilaporkan sbg partial, bukan ditelan sbg empty.
							if not okU then
								upvNote = "// getupvalue call failed at index " .. tostring(j)
								if #ups > 0 then
									upvNote = upvNote .. " (partial: " .. tostring(#ups) .. " captured before failure)"
								end
								break
							end
							if not un then
								break -- clean end: tidak ada upvalue lagi
							end
							ups[#ups + 1] = tostring(un) .. " = " .. tostring(uv)
						end
						if #ups == 0 and not upvNote then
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
					for _, c2 in ipairs(list:GetChildren()) do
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
-- [SR-16] export agar tab CLOSURES di Script Reader bisa memicu scan
-- tanpa klik tombol lama (tombol kini dipindah jadi tab container).
tstate._scanClosures = scanClosures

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
-- [SR-16] SCRIPT READER — konsolidasi 4 panel jadi 1 tombol + 1 panel
-- ber-tab (permintaan awal user: "gabung 7-pill + Script Info jadi 1
-- Script Reader"; sebelumnya malah jadi 4 panel terpisah). Panel lama
-- (DeepTraceFrame 7-pill, ScriptInfoPanel, ScriptScanPanel,
-- ClosureSpyPanel) TIDAK lagi jendela terpisah — masing-masing menjadi
-- SECTION di dalam ScriptReaderFrame. Render logic & wiring masing-masing
-- TIDAK diubah — hanya reparent; tombol lama dipindah menjadi TAB
-- (wiring klik lama tetap hidup). Tombol entry tunggal: DeepBtn
-- (di-relabel "Script Reader", lihat initDeepLogic).
-- ============================================================
tstate.visBuildScriptReader = function()
local container = Instance.new("Frame")
container.Name = "ScriptReaderFrame"
container.Parent = mainFrame
container.BackgroundColor3 = Color3.fromRGB(13, 17, 23)
container.BorderSizePixel = 0
container.Position = UDim2.new(0, 207, 0, 0)
container.Size = UDim2.new(0, 553, 0, 322)
container.ZIndex = 35
container.Visible = false
local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 10)
corner.Parent = container
local title = Instance.new("TextLabel")
title.Name = "ScriptReaderTitle"
title.Parent = container
title.BackgroundTransparency = 1
title.Position = UDim2.new(0, 14, 0, 4)
title.Size = UDim2.new(0, 320, 0, 22)
title.ZIndex = 36
title.Font = Enum.Font.Code
title.Text = "// SCRIPT READER"
title.TextColor3 = Color3.fromRGB(0, 209, 178)
title.TextSize = 18
title.TextXAlignment = Enum.TextXAlignment.Left
local close = Instance.new("TextButton")
close.Name = "ScriptReaderClose"
close.Parent = container
close.BackgroundColor3 = Color3.fromRGB(53, 59, 72)
close.BorderSizePixel = 0
close.Position = UDim2.new(0, 499, 0, 4)
close.Size = UDim2.new(0, 40, 0, 22)
close.ZIndex = 36
close.Font = Enum.Font.SourceSans
close.Text = "X"
close.TextColor3 = Color3.fromRGB(250, 251, 255)
close.TextSize = 14
-- 4 section = panel lama di-reparent ke dalam container.
local sections = {
	{ key = "ctx", label = "CALLER CONTEXT", panel = Deep and Deep.DeepTraceFrame },
	{ key = "script", label = "CALLER SCRIPT", panel = tstate.visScriptPanel },
	{ key = "scripts", label = "GAME SCRIPTS", panel = tstate.visScriptScan and tstate.visScriptScan.panel },
	{ key = "closures", label = "CLOSURES", panel = tstate.visClosureSpy and tstate.visClosureSpy.panel },
}
local tabs = {}
local active = "ctx"
local function applyTab()
	for _, s in ipairs(sections) do
		if s.panel then
			s.panel.Visible = (s.key == active)
		end
		local tab = tabs[s.key]
		if tab then
			tab.TextColor3 = (s.key == active)
				and Color3.fromRGB(0, 209, 178)
				or Color3.fromRGB(139, 148, 158)
		end
	end
end
-- tombol lama (wiring render-nya tetap hidup) dipakai sebagai tab;
-- section tanpa tombol lama (ctx/DeepTrace) dapat tab baru.
local oldBtnMap = {
	script = InfoButtonsScroll:FindFirstChild("ScriptInfoBtn"),
	scripts = InfoButtonsScroll:FindFirstChild("ScriptScanBtn"),
	closures = InfoButtonsScroll:FindFirstChild("ClosureBtn"),
}
-- [SR-16] elemen internal (list/status/note) di-fit ke tinggi section
-- 264px — panel lama didesain utk frame penuh 322px; tanpa ini elemen
-- bawah (DeepStatus y=292, ScriptInfoNote y=312, dst.) terpotong.
local fitLayout = {
	ctx = {
		{ name = "DeepListScroll", pos = UDim2.new(0, 14, 0, 88), size = UDim2.new(0, 525, 0, 148) },
		{ name = "DeepStatus", pos = UDim2.new(0, 14, 0, 240), size = UDim2.new(0, 525, 0, 20) },
	},
	script = {
		{ name = "ScriptInfoList", pos = UDim2.new(0, 14, 0, 34), size = UDim2.new(0, 525, 0, 210) },
		{ name = "ScriptInfoNote", pos = UDim2.new(0, 14, 0, 246), size = UDim2.new(0, 525, 0, 12) },
	},
	scripts = {
		{ name = "ScriptScanList", pos = UDim2.new(0, 14, 0, 84), size = UDim2.new(0, 525, 0, 158) },
		{ name = "ScriptScanStatus", pos = UDim2.new(0, 14, 0, 244), size = UDim2.new(0, 525, 0, 16) },
	},
	closures = {
		{ name = "ClosureSpyList", pos = UDim2.new(0, 14, 0, 84), size = UDim2.new(0, 525, 0, 158) },
		{ name = "ClosureSpyStatus", pos = UDim2.new(0, 14, 0, 244), size = UDim2.new(0, 525, 0, 16) },
	},
}
local bx = 14
for _, s in ipairs(sections) do
	if s.panel then
		s.panel.Parent = container
		s.panel.Position = UDim2.new(0, 0, 0, 58)
		s.panel.Size = UDim2.new(0, 553, 0, 264)
		s.panel.ZIndex = 37
		s.panel.Visible = false
		for _, adj in ipairs(fitLayout[s.key] or {}) do
			local el = s.panel:FindFirstChild(adj.name)
			if el then
				el.Position = adj.pos
				el.Size = adj.size
			end
		end
		-- tombol X internal tiap section juga menutup CONTAINER (handler
		-- lama tetap jalan: sembunyikan section; sebagian restore InfoFrame —
		-- samakan semua: kembali ke panel info remote).
		for _, c in ipairs(s.panel:GetChildren()) do
			if c:IsA("TextButton") and (c.Name == "DeepClose" or c.Name == "ScriptInfoClose"
				or c.Name == "ScriptScanClose" or c.Name == "ClosureSpyClose") then
				c.MouseButton1Click:Connect(function()
					container.Visible = false
					InfoFrame.Visible = true
				end)
			end
		end
		local tab = oldBtnMap[s.key]
		if not tab then
			tab = Instance.new("TextButton")
			tab.MouseButton1Click:Connect(function()
				active = s.key
				applyTab()
				InfoFrame.Visible = false
				if s.key == "ctx" and type(tstate._deepOpen) == "function" then
					tstate._deepOpen()
				end
			end)
		else
			-- handler KEDUA (jalur tab): set tab aktif — handler PERTAMA
			-- (asli) sudah me-render section ini. applyTab menyembunyikan
			-- section lain (semantik tab, bukan toggle).
			tab.MouseButton1Click:Connect(function()
				active = s.key
				applyTab()
				InfoFrame.Visible = false
			end)
		end
		tab.Name = "SRTab_" .. s.key
		tab.Parent = container
		tab.BackgroundColor3 = Color3.fromRGB(24, 30, 39)
		tab.BorderSizePixel = 0
		tab.Position = UDim2.new(0, bx, 0, 30)
		tab.Size = UDim2.new(0, 128, 0, 24)
		tab.ZIndex = 36
		tab.Font = Enum.Font.Code
		tab.Text = s.label
		tab.TextSize = 13
		tab.TextColor3 = Color3.fromRGB(139, 148, 158)
		local tc = Instance.new("UICorner")
		tc.CornerRadius = UDim.new(0, 6)
		tc.Parent = tab
		tabs[s.key] = tab
		bx = bx + 132
	end
end
close.MouseButton1Click:Connect(function()
	container.Visible = false
	-- konsisten dgn tombol X section lama: kembali ke panel info remote.
	InfoFrame.Visible = true
end)
applyTab()
-- entry API: dipakai DeepBtn "Script Reader" (default tab: CALLER CONTEXT
-- bila ada remote terpilih, GAME SCRIPTS bila belum).
tstate.visOpenScriptReader = function(tabKey)
	container.Visible = true
	InfoFrame.Visible = false
	if tabKey then
		active = tabKey
	end
	applyTab()
	if active == "ctx" and type(tstate._deepOpen) == "function" then
		tstate._deepOpen()
	elseif active == "scripts" and type(tstate._scanScripts) == "function"
		and tstate.visScriptScan and tstate.visScriptScan.search then
		tstate._scanScripts(tstate.visScriptScan.search.Text)
	elseif active == "closures" and type(tstate._scanClosures) == "function"
		and tstate.visClosureSpy and tstate.visClosureSpy.search then
		tstate._scanClosures(tstate.visClosureSpy.search.Text)
	end
end
return container
end
tstate.visScriptReader = tstate.visBuildScriptReader()
-- [SR-16] rapikan grid InfoButtonsScroll: 3 tombol section pindah jadi
-- tab container -> MutationBtn naik ke baris kosong, canvas menyusut.
if tstate.MutationBtn then
	tstate.MutationBtn.Position = UDim2.new(0, 10, 0, 262)
end
InfoButtonsScroll.CanvasSize = UDim2.new(0, 0, 0, 294)

-- ============================================================
-- [RS-UI] Recipe System wiring — tombol "Recipe List" + panel.
-- UI-light (arahan §7): 1 panel, 1 row per recipe, 3 tombol per row
-- (Execute / Mark: worked / Mark: failed), suggestions = text label.
-- TIDAK ada fire saat buka panel — hanya render. Execute = user klik.
-- ============================================================
local RecipeListBtn = Instance.new("TextButton")
RecipeListBtn.Name = "RecipeListBtn"
RecipeListBtn.Parent = InfoButtonsScroll
RecipeListBtn.BackgroundColor3 = colorSettings.MainButtons.BackgroundColor
RecipeListBtn.BorderColor3 = colorSettings.MainButtons.BorderColor
RecipeListBtn.Position = UDim2.new(0, 10, 0, 310)
RecipeListBtn.Size = UDim2.new(0, 248, 0, 22)
RecipeListBtn.ZIndex = 15
RecipeListBtn.Font = Enum.Font.SourceSans
RecipeListBtn.Text = "Recipe List"
RecipeListBtn.TextColor3 = Color3.fromRGB(250, 251, 255)
RecipeListBtn.TextSize = 14
InfoButtonsScroll.CanvasSize = UDim2.new(0, 0, 0, 336) -- [RS-UI] +row Recipe

local function _recipeRowBtn(parent, text, x, y, w, bg)
	local b = Instance.new("TextButton")
	b.Name = "RecipeRowPart"
	b.Parent = parent
	b.Position = UDim2.new(0, x, 0, y)
	b.Size = UDim2.new(0, w, 0, 18)
	b.BackgroundColor3 = bg or colorSettings.MainButtons.BackgroundColor
	b.BorderColor3 = colorSettings.MainButtons.BorderColor
	b.ZIndex = 42
	b.Font = Enum.Font.SourceSans
	b.Text = text
	b.TextColor3 = Color3.fromRGB(250, 251, 255)
	b.TextSize = 13
	return b
end
local function _recipeRowLabel(parent, text, x, y, w, h, color, size)
	local l = Instance.new("TextLabel")
	l.Name = "RecipeRowPart"
	l.Parent = parent
	l.BackgroundTransparency = 1
	l.Position = UDim2.new(0, x, 0, y)
	l.Size = UDim2.new(0, w, 0, h)
	l.ZIndex = 42
	l.Font = Enum.Font.SourceSans
	l.Text = text
	l.TextColor3 = color or Color3.fromRGB(250, 251, 255)
	l.TextSize = size or 13
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.TextWrapped = false
	return l
end
-- [RS-UI] render panel — dipanggil: buka panel / klik tombol / poll 2s
-- saat panel Visible. Change-detection fingerprint: skip rebuild
-- instance bila list tidak berubah (200 row × instance = mahal).
tstate.visRenderRecipes = function(force)
	if not RecipePanel or not RecipeListScroll then
		return
	end
	local list = tstate.recipes or {}
	local fp
	if force then
		fp = "force:" .. tostring((os.clock and os.clock()) or 0)
	else
		local parts = { tostring(#list) }
		for i = 1, #list do
			local rc = list[i]
			parts[#parts + 1] = table.concat({
				tostring(rc.observed_count or 0),
				tostring(rc.avg_span_ms or -1),
				tostring(rc.verified == true),
				tostring(rc.last_result),
				tostring(rc._pending == true),
				tostring(#(rc.last_suggestions or {})),
				tostring(rc.last_error or ""),
				tostring(rc.name or ""),
			}, ",")
		end
		fp = table.concat(parts, ";")
	end
	if fp == tstate._recipeRenderFp then
		return
	end
	tstate._recipeRenderFp = fp
	for _, c in ipairs(RecipeListScroll:GetChildren()) do
		if c.Name == "RecipeRow" or c.Name == "RecipeRowPart" then
			pcall(function() c:Destroy() end)
		end
	end
	local n = 4
	local counts = { single = 0, pair = 0, combo = 0 }
	for i = 1, #list do
		local rc = list[i]
		if counts[rc.kind] then
			counts[rc.kind] = counts[rc.kind] + 1
		end
		local sugg = rc.last_suggestions or {}
		local showFail = (rc.last_result == "failure")
			and (#sugg > 0 or rc.last_error ~= nil)
		local failLines = 0
		if showFail then
			failLines = 1 + math.min(#sugg, 4) -- "last:" + max 4 suggestion
		end
		local rowH = 42 + (rc._pending and 20 or 0) + (failLines * 14)
		local row = Instance.new("Frame")
		row.Name = "RecipeRow"
		row.Parent = RecipeListScroll
		row.BackgroundColor3 = Color3.fromRGB(44, 58, 36) -- pending highlight
		row.BackgroundTransparency = (rc._pending == true) and 0 or 1
		row.BorderColor3 = Color3.fromRGB(44, 58, 36)
		row.Position = UDim2.new(0, 0, 0, n)
		row.Size = UDim2.new(0, 509, 0, rowH)
		row.ZIndex = 41
		-- header: [id] name  Nx  spanms  status
		local status
		if rc.verified == true then
			status = "✓ verified (" .. tostring(rc.success_count or 0) .. "×)"
		elseif rc.last_result == "failure" then
			status = "✗ failed " .. tostring(rc.failure_count or 0) .. "×"
		else
			status = "(unverified)"
		end
		local spanTxt = "—"
		if type(rc.avg_span_ms) == "number" then
			spanTxt = string.format("%dms", math.floor(rc.avg_span_ms))
		end
		_recipeRowLabel(row, string.format("[%d] %s   %d×   %s   %s",
			rc.id or i, tostring(rc.name or "?"),
			rc.observed_count or 0, spanTxt, status),
			6, 0, 497, 17)
		-- 3 tombol per row (arahan §7)
		local execBtn = _recipeRowBtn(row, "Execute", 6, 18, 100)
		execBtn.MouseButton1Click:Connect(function()
			-- [RS] execute = HANYA user klik ini (yield via task.wait antar
			-- step → spawn; render ulang setelah selesai utk state _pending).
			task.spawn(function()
				pcall(tstate.executeRecipe, rc)
				pcall(tstate.visRenderRecipes, true)
			end)
		end)
		local okBtn = _recipeRowBtn(row, "Mark: worked", 112, 18, 100)
		okBtn.MouseButton1Click:Connect(function()
			pcall(tstate.markRecipeResult, rc, true)
			pcall(tstate.visRenderRecipes, true)
		end)
		local noBtn = _recipeRowBtn(row, "Mark: failed", 218, 18, 100)
		noBtn.MouseButton1Click:Connect(function()
			pcall(tstate.markRecipeResult, rc, false)
			pcall(tstate.visRenderRecipes, true)
		end)
		local yc = 40
		if rc._pending then
			-- prompt konfirmasi fenomena (USER yang observe — spy tidak
			-- bisa auto-detect; arahan §0/§6).
			_recipeRowLabel(row, "Confirm: did phenomenon appear?", 6, yc, 280, 16,
				Color3.fromRGB(255, 232, 150))
			local yesBtn = _recipeRowBtn(row, "YES", 330, yc - 1, 48,
				Color3.fromRGB(60, 120, 60))
			yesBtn.MouseButton1Click:Connect(function()
				pcall(tstate.markRecipeResult, rc, true)
				pcall(tstate.visRenderRecipes, true)
			end)
			local no2Btn = _recipeRowBtn(row, "NO", 384, yc - 1, 48,
				Color3.fromRGB(140, 55, 55))
			no2Btn.MouseButton1Click:Connect(function()
				pcall(tstate.markRecipeResult, rc, false)
				pcall(tstate.visRenderRecipes, true)
			end)
			yc = yc + 20
		end
		if showFail then
			_recipeRowLabel(row, "last: " .. tostring(rc.last_error or "no exec error"),
				14, yc, 490, 14, Color3.fromRGB(255, 140, 140))
			yc = yc + 14
			for k = 1, math.min(#sugg, 4) do
				_recipeRowLabel(row, "  - " .. tostring(sugg[k]), 14, yc, 490, 14,
					Color3.fromRGB(255, 214, 120))
				yc = yc + 14
			end
		end
		n = n + rowH + 4
	end
	RecipeListScroll.CanvasSize = UDim2.new(0, 0, 0, n + 8)
	if RecipeStat then
		RecipeStat.Text = string.format(
			"recipes: %d/%d  |  singles %d · pairs %d · combos %d  |  minCount %d  |  includeSingle %s  |  autoVerify OFF (never)",
			#list, tstate.recipeMaxList or 200,
			counts.single, counts.pair, counts.combo,
			tstate.recipeMinCount or 2,
			tostring(tstate.recipeIncludeSingle == true))
	end
end
RecipeListBtn.MouseButton1Click:Connect(function()
	if not RecipePanel.Visible then
		-- [RS] buka panel = rebuild + render SAJA — TIDAK fire apapun
		-- (arahan §7: jangan fire recipe saat user buka panel).
		pcall(tstate.rebuildRecipes)
		pcall(tstate.visRenderRecipes, true)
	end
	RecipePanel.Visible = not RecipePanel.Visible
end)
RecipeClose.MouseButton1Click:Connect(function()
	RecipePanel.Visible = false
end)
-- [RS-UI] poll render 2s HANYA saat panel Visible (change-detection di
-- dalam visRenderRecipes menjaga biaya render). Stop-flag sama dengan
-- rebuild loop — dibunuh tstate.cleanup.
task.spawn(function()
	while tstate._recipePollAlive do
		if RecipePanel and RecipePanel.Visible then
			pcall(tstate.visRenderRecipes)
		end
		task.wait(2)
	end
end)

-- [FIX C1-1] MCP/Internal API install TIDAK lagi silent: kalau salah satu
-- helper error di executor tertentu, bridge gagal total TANPA tanda — user
-- baru tahu ARCHELONSPY_MCP nil saat mencoba memakainya. Sekarang: warn
-- di F9 (output) dengan pesan error asli.
local okMCP, errMCP = pcall(installArchelonSpyMCP)
if not okMCP then
	warn("[ArchelonSpy] Internal API (MCP) install failed:", tostring(errMCP))
end
-- [ENH-5-BYPASS] generic bypass (covers Adonis + Kohl's + HD Admin).
-- [R1-DEAD] rantai legacy runAdonisBypass (+ detectAdonis/bypassAdonis/
-- resolveAdonisEnv) dihapus di Putaran 1 — tidak pernah dipanggil.
pcall(function() if tstate.runGenericBypass then tstate.runGenericBypass() end end)
