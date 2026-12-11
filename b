local __lt = (function()
	local globalEnv = (getgenv and getgenv()) or _G or {}
	local sharedEnv = rawget(_G, "shared")
	local cacheHost = type(sharedEnv) == "table" and sharedEnv or (type(globalEnv) == "table" and globalEnv or nil)
	if cacheHost then
		local cached = rawget(cacheHost, "__lt_service_resolver")
		if type(cached) == "table" then
			return cached
		end
	end
	local loader = loadstring or load
	if type(loader) ~= "function" then
		error("Service resolver loader unavailable")
	end
	local resolver = loader(game:HttpGet("https://ltseverydayyou.gitlab.io/ServiceResolver.luau"), "@ServiceResolver.luau")
	if type(resolver) ~= "function" then
		error("Service resolver failed to compile")
	end
	local loaded = resolver()
	if type(loaded) ~= "table" then
		error("Service resolver failed to load")
	end
	if cacheHost then
		cacheHost.__lt_service_resolver = loaded
	end
	return loaded
end)()

local __NAUIProtector = (function()
	local globalEnv = (getgenv and getgenv()) or _G or {}
	local sharedEnv = rawget(_G, "shared")
	local cacheHost = type(sharedEnv) == "table" and sharedEnv or (type(globalEnv) == "table" and globalEnv or nil)
	if cacheHost then
		local cached = rawget(cacheHost, "__lt_ui_protector")
		if type(cached) == "table" then
			return cached
		end
	end
	local loader = loadstring or load
	if type(loader) ~= "function" then
		return nil
	end
	local okSource, source = pcall(function()
		return game:HttpGet("https://ltseverydayyou.gitlab.io/UIprotector.luau")
	end)
	if not okSource or type(source) ~= "string" or source == "" then
		return nil
	end
	local chunk = loader(source, "@UIprotector.luau")
	if type(chunk) ~= "function" then
		return nil
	end
	local okLoaded, loaded = pcall(chunk)
	if okLoaded and type(loaded) == "table" then
		if cacheHost then
			cacheHost.__lt_ui_protector = loaded
		end
		return loaded
	end
	return nil
end)()

local __NAOriginalGetHui = gethui
local gethui = function()
	if __NAUIProtector and type(__NAUIProtector.huiGrabber) == "function" then
		local ok, ui = pcall(__NAUIProtector.huiGrabber)
		if ok and typeof(ui) == "Instance" then
			return ui
		end
	end
	if type(__NAOriginalGetHui) == "function" then
		local ok, ui = pcall(__NAOriginalGetHui)
		if ok then
			return ui
		end
	end
	return nil
end

local function __NAProtectUI(gui, options)
	if __NAUIProtector and type(__NAUIProtector.protectUI) == "function" then
		local ok, protected = pcall(__NAUIProtector.protectUI, gui, options)
		if ok and protected then
			return protected
		end
	end
	return nil
end

local colorSettings = {
	Main = {
		HeaderColor = Color3.fromRGB(0, 168, 255),
		HeaderShadingColor = Color3.fromRGB(0, 151, 230),
		HeaderTextColor = Color3.fromRGB(25, 30, 38),
		MainBackgroundColor = Color3.fromRGB(47, 54, 64),
		InfoScrollingFrameBgColor = Color3.fromRGB(47, 54, 64),
		ScrollBarImageColor = Color3.fromRGB(127, 143, 166),
		AccentActive = Color3.fromRGB(76, 209, 55),
		AccentWarn = Color3.fromRGB(251, 197, 49),
		AccentDanger = Color3.fromRGB(232, 65, 24),
	},
	RemoteButtons = {
		BorderColor = Color3.fromRGB(113, 128, 147),
		BackgroundColor = Color3.fromRGB(53, 59, 72),
		SelectedBackground = Color3.fromRGB(66, 78, 98),
		TextColor = Color3.fromRGB(220, 221, 225),
		NumberTextColor = Color3.fromRGB(203, 204, 207),
	},
	MainButtons = {
		BorderColor = Color3.fromRGB(113, 128, 147),
		BackgroundColor = Color3.fromRGB(53, 59, 72),
		ActiveTabColor = Color3.fromRGB(0, 151, 230),
		TextColor = Color3.fromRGB(250, 251, 255),
	},
	Code = {
		BackgroundColor = Color3.fromRGB(35, 40, 48),
		TextColor = Color3.fromRGB(220, 221, 225),
		CreditsColor = Color3.fromRGB(108, 108, 108),
	},
}

local settings = {
	Keybind = "P",
}

if PROTOSMASHER_LOADED then
	(getgenv()).isfile = newcclosure(function(File)
		local Suc = pcall(readfile, File)
		if not Suc then
			return false
		end
		return true
	end)
end

local function ClonedService(name)
	local Reference = cloneref or function(reference)
		return reference
	end
	return __lt.cs(name, Reference)
end

local HttpService = ClonedService("HttpService")
if type(isfile) == "function" and type(readfile) == "function" and type(writefile) == "function" then
	pcall(function()
		if not isfile("SpectreSettings.json") then
			writefile("SpectreSettings.json", __lt.cm("HttpService", "JSONEncode", settings))
		else
			local decoded = __lt.cm("HttpService", "JSONDecode", readfile("SpectreSettings.json"))
			if type(decoded) == "table" and type(decoded.Keybind) == "string" then
				settings = decoded
			end
		end
	end)
end

local function isSynapse()
	return type(decompile) == "function"
end

local client = (ClonedService("Players")).LocalPlayer
local G = (getgenv and getgenv()) or _G or {}
G.__spectre = G.__spectre or {}
local tstate = G.__spectre
tstate.RunService = ClonedService("RunService")

if type(tstate.cleanup) == "function" then
	pcall(tstate.cleanup)
end

tstate.enabled = true
local pathMode = "dot"

local isA = game.IsA
local clone = game.Clone
local hookClone = clonefunction or function(fn)
	return fn
end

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
	if type(hookfunction) ~= "function" and type(setreadonly) ~= "function" and type(make_writeable) ~= "function" and type(makewritable) ~= "function" then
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
	local ok, v = pcall(function()
		return __lt.cm("TextService", "GetTextSize", text, size, font, bounds or Vector2.new(math.huge, math.huge))
	end)
	if ok and typeof(v) == "Vector2" then
		return v
	end
	return Vector2.new(0, 0)
end

pcall(function()
	(ClonedService("StarterGui")).ResetPlayerGuiOnSpawn = false
end)

local mouse = (ClonedService("Players")).LocalPlayer:GetMouse()

local function formatChild(parentPath, inst)
	local name = inst.Name
	local safe = name:match("^[%a_][%w_]*$")
	if pathMode == "dot" and safe then
		return parentPath .. "." .. name
	end
	local method = pathMode == "wait" and ":WaitForChild(" or ":FindFirstChild("
	return parentPath .. method .. string.format("%q", name) .. ")"
end

local getNilSource = "local function getNil(name, class)\n\tif type(getnilinstances) ~= \"function\" then\n\t\treturn nil\n\tend\n\tfor _, v in next, getnilinstances() do\n\t\tif typeof(v) == \"Instance\" and v.Parent == nil and v.ClassName == class and v.Name == name then\n\t\t\treturn v\n\t\tend\n\tend\nend\n\n"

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
		return "game"
	end
	if instance == workspace then
		return "workspace"
	end
	local parent = instance.Parent
	if not parent then
		return nilPathForInstance(instance)
	end
	local parentPath = GetFullPathOfAnInstance(parent)
	if parent == game then
		local svcName = instance.ClassName
		local ok, svc = pcall(function()
			return __lt.gs(svcName)
		end)
		if not ok or svc ~= instance then
			svcName = instance.Name
			ok, svc = pcall(function()
				return __lt.gs(svcName)
			end)
		end
		if ok and svc == instance then
			return string.format("game:GetService(%q)", svcName)
		end
	end
	local siblings = parent:GetChildren()
	local sameCount = 0
	local sameIndex = 0
	for i, child in siblings do
		if child.Name == instance.Name and child.ClassName == instance.ClassName then
			sameCount = sameCount + 1
			sameIndex = i
		end
	end
	if sameCount > 1 then
		return parentPath .. ":GetChildren()[" .. sameIndex .. "]"
	end
	if instance == client and parent == ClonedService("Players") then
		return "game:GetService(\"Players\").LocalPlayer"
	end
	return formatChild(parentPath, instance)
end

local __NASpectreParent = gethui() or ClonedService("CoreGui")
if __NASpectreParent and __NASpectreParent:FindFirstChild("SpectreGUI") then
	__NASpectreParent.SpectreGUI:Destroy()
end

local functionImage = "http://www.roblox.com/asset/?id=413369623"
local eventImage = "http://www.roblox.com/asset/?id=413369506"

local remotes = {}
local remoteArgs = {}
local remoteButtons = {}
local remoteScripts = {}
local remoteFuncs = {}
local remoteLogs = {}
local IgnoreList = {}
local BlockList = {}
local connections = {}
local unstacked = {}
local selectedRemotes = {}
local remoteArgConditions = {}
local closureHooks = {}

local function syncTurtleStateCollections()
	tstate.remotes = remotes
	tstate.remoteArgs = remoteArgs
	tstate.remoteButtons = remoteButtons
	tstate.remoteScripts = remoteScripts
	tstate.remoteFuncs = remoteFuncs
	tstate.remoteLogs = remoteLogs
	tstate.IgnoreList = IgnoreList
	tstate.BlockList = BlockList
	tstate.connections = connections
	tstate.unstacked = unstacked
	tstate.selectedRemotes = selectedRemotes
	tstate.remoteArgConditions = remoteArgConditions
	tstate.closureHooks = closureHooks
end

local function ensureArgBucket(remote, action, argIndex)
	argIndex = math.max(1, math.floor(tonumber(argIndex) or 1))
	action = (action == "Ignore") and "Ignore" or "Block"
	local byRemote = remoteArgConditions[remote]
	if not byRemote then
		byRemote = { Block = {}, Ignore = {} }
		remoteArgConditions[remote] = byRemote
	end
	local side = byRemote[action]
	local bucket = side[argIndex]
	if not bucket then
		bucket = { values = {}, types = {} }
		side[argIndex] = bucket
	end
	return bucket
end

local function addArgCondition(remote, action, argIndex, valueOrType, byType)
	if typeof(remote) ~= "Instance" then
		return false, "invalid remote"
	end
	local bucket = ensureArgBucket(remote, action, argIndex)
	if byType then
		bucket.types[tostring(valueOrType)] = true
	else
		bucket.values[valueOrType] = true
	end
	return true
end

local function removeArgCondition(remote, action, argIndex, valueOrType, byType)
	local byRemote = remoteArgConditions[remote]
	local side = byRemote and byRemote[action]
	local bucket = side and side[argIndex]
	if not bucket then
		return false
	end
	if byType then
		bucket.types[tostring(valueOrType)] = nil
	else
		bucket.values[valueOrType] = nil
	end
	return true
end

local function matchesArgCondition(remote, action, argsPack)
	local byRemote = remoteArgConditions[remote]
	local side = byRemote and byRemote[action]
	if not side or type(argsPack) ~= "table" then
		return false
	end
	local n = argsPack.n or #argsPack
	for argIndex, bucket in pairs(side) do
		if argIndex >= 1 and argIndex <= n then
			local val = argsPack[argIndex]
			local valType = typeof(val)
			if bucket.types and bucket.types[valType] then
				return true
			end
			if bucket.values and bucket.values[val] then
				return true
			end
		end
	end
	return false
end

local function resolveCallerFunction()
	if type(debug) ~= "table" or type(debug.info) ~= "function" then
		return nil
	end
	for level = 2, 7 do
		local ok, fn = pcall(debug.info, level, "f")
		if ok and type(fn) == "function" and fn ~= hookfunction and fn ~= hookClone then
			return fn
		end
	end
	return nil
end

local hexViewEnabled = false
local hexStringCache = {}

local function toHexBytes(str)
	str = tostring(str or "")
	if hexStringCache[str] then
		return hexStringCache[str]
	end
	local bytes = table.create(#str)
	for i = 1, #str do
		bytes[i] = string.format("%02X", string.byte(str, i))
	end
	local out = table.concat(bytes, " ")
	hexStringCache[str] = out
	return out
end

local function buildHexPreviewArgs(args)
	local n = (args and (args.n or #args)) or 0
	local out = { n = n }
	for i = 1, n do
		local v = args[i]
		if type(v) == "string" then
			out[i] = "[HEX] " .. toHexBytes(v)
		else
			out[i] = v
		end
	end
	return out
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
	invokeServer = false,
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

local function isRemoteEvent(obj)
	return isA(obj, "RemoteEvent") or isA(obj, "UnreliableRemoteEvent")
end

local function isRemoteInstance(obj)
	return typeof(obj) == "Instance" and (isRemoteEvent(obj) or isA(obj, "RemoteFunction"))
end

local function probeDirectNamecall()
	if type(hookFunction) ~= "function" or type(baseFireServer) ~= "function" then
		return false
	end
	local probe = Instance.new("RemoteEvent")
	probe.Name = "__SpectreDirectHookProbe"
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
				local args = table.pack(...)
				if table.find(BlockList, self) or matchesArgCondition(self, "Block", args) then
					return nil
				end
				if tstate.namecallLoggingRequired then
					local callerFunc = resolveCallerFunction()
					local results = table.pack(old(self, ...))
					if tstate.handler then
						task.spawn(function()
							pcall(tstate.handler, self, method, args, results, callerFunc)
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
	if not force and (tstate.namecallLoggingRequired or #BlockList > 0) then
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
	if tstate.namecallLoggingRequired or blocking then
		return installNamecall(blocking)
	end
	return uninstallNamecall(false)
end

syncTurtleStateCollections()
local SpectreGUI = Instance.new("ScreenGui")
SpectreGUI.Name = "SpectreGUI"
SpectreGUI.Parent = __NASpectreParent or ClonedService("CoreGui")
SpectreGUI.ResetOnSpawn = false
SpectreGUI.IgnoreGuiInset = true
SpectreGUI.DisplayOrder = 999999
SpectreGUI.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

local function applyCorner(obj, radius)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius or 5)
	c.Parent = obj
	return c
end

local function makeButton(parent, name, text, pos, size, zIndex)
	local btn = Instance.new("TextButton")
	btn.Name = name
	btn.Parent = parent
	btn.BackgroundColor3 = colorSettings.MainButtons.BackgroundColor
	btn.BorderColor3 = colorSettings.MainButtons.BorderColor
	btn.Position = pos
	btn.Size = size
	btn.ZIndex = zIndex or 15
	btn.Font = Enum.Font.SourceSans
	btn.Text = text
	btn.TextColor3 = colorSettings.MainButtons.TextColor
	btn.TextSize = 14
	btn.AutoButtonColor = true
	applyCorner(btn, 4)
	return btn
end

local function makeTextBox(parent, name, placeholder, defaultText, pos, size, zIndex)
	local box = Instance.new("TextBox")
	box.Name = name
	box.Parent = parent
	box.BackgroundColor3 = colorSettings.Code.BackgroundColor
	box.BorderColor3 = colorSettings.MainButtons.BorderColor
	box.Position = pos
	box.Size = size
	box.ZIndex = zIndex or 15
	box.Font = Enum.Font.SourceSans
	box.PlaceholderText = placeholder or ""
	box.Text = defaultText or ""
	box.TextColor3 = colorSettings.Code.TextColor
	box.TextSize = 14
	box.ClearTextOnFocus = false
	applyCorner(box, 4)
	return box
end

-- ============================================================
-- 1. Main Window & Left Sidebar (Remotes + Multi-Select)
-- ============================================================
local mainFrame = Instance.new("Frame")
mainFrame.Name = "mainFrame"
mainFrame.Parent = SpectreGUI
mainFrame.BackgroundColor3 = colorSettings.Main.MainBackgroundColor
mainFrame.BorderColor3 = colorSettings.Main.MainBackgroundColor
mainFrame.Position = UDim2.new(0.08, 0, 0.22, 0)
mainFrame.Size = UDim2.new(0, 224, 0, 356)
mainFrame.ZIndex = 8
mainFrame.Active = true
mainFrame.Draggable = true
applyCorner(mainFrame, 6)

local Header = Instance.new("Frame")
Header.Name = "Header"
Header.Parent = mainFrame
Header.BackgroundColor3 = colorSettings.Main.HeaderColor
Header.BorderColor3 = colorSettings.Main.HeaderColor
Header.Size = UDim2.new(1, 0, 0, 28)
Header.ZIndex = 9
applyCorner(Header, 6)

local HeaderFlatBottom = Instance.new("Frame")
HeaderFlatBottom.Name = "HeaderFlatBottom"
HeaderFlatBottom.Parent = Header
HeaderFlatBottom.BackgroundColor3 = colorSettings.Main.HeaderShadingColor
HeaderFlatBottom.BorderSizePixel = 0
HeaderFlatBottom.Position = UDim2.new(0, 0, 0.5, 0)
HeaderFlatBottom.Size = UDim2.new(1, 0, 0.5, 0)
HeaderFlatBottom.ZIndex = 9

local ImageButton = Instance.new("ImageButton")
ImageButton.Name = "BrowserBtn"
ImageButton.Parent = Header
ImageButton.BackgroundTransparency = 1
ImageButton.Position = UDim2.new(0, 8, 0, 5)
ImageButton.Size = UDim2.new(0, 18, 0, 18)
ImageButton.ZIndex = 11
ImageButton.Image = "rbxassetid://169476802"
ImageButton.ImageColor3 = Color3.fromRGB(30, 35, 42)

local HeaderTextLabel = Instance.new("TextLabel")
HeaderTextLabel.Name = "HeaderTextLabel"
HeaderTextLabel.Parent = Header
HeaderTextLabel.BackgroundTransparency = 1
HeaderTextLabel.Position = UDim2.new(0, 30, 0, 0)
HeaderTextLabel.Size = UDim2.new(0, 126, 0, 28)
HeaderTextLabel.ZIndex = 11
HeaderTextLabel.Font = Enum.Font.SourceSansBold
HeaderTextLabel.Text = "SPECTRE"
HeaderTextLabel.TextColor3 = colorSettings.Main.HeaderTextColor
HeaderTextLabel.TextSize = 16
HeaderTextLabel.TextXAlignment = Enum.TextXAlignment.Left

local Minimize = Instance.new("TextButton")
Minimize.Name = "Minimize"
Minimize.Parent = Header
Minimize.BackgroundTransparency = 1
Minimize.Position = UDim2.new(1, -64, 0, 2)
Minimize.Size = UDim2.new(0, 20, 0, 24)
Minimize.ZIndex = 12
Minimize.Font = Enum.Font.SourceSansBold
Minimize.Text = "_"
Minimize.TextColor3 = Color3.fromRGB(20, 24, 30)
Minimize.TextSize = 16

local OpenInfoFrame = Instance.new("TextButton")
OpenInfoFrame.Name = "OpenInfoFrame"
OpenInfoFrame.Parent = Header
OpenInfoFrame.BackgroundTransparency = 1
OpenInfoFrame.Position = UDim2.new(1, -43, 0, 2)
OpenInfoFrame.Size = UDim2.new(0, 20, 0, 24)
OpenInfoFrame.ZIndex = 12
OpenInfoFrame.Font = Enum.Font.SourceSansBold
OpenInfoFrame.Text = ">"
OpenInfoFrame.TextColor3 = Color3.fromRGB(20, 24, 30)
OpenInfoFrame.TextSize = 16

local CloseSpectre = Instance.new("TextButton")
CloseSpectre.Name = "CloseSpectre"
CloseSpectre.Parent = Header
CloseSpectre.BackgroundTransparency = 1
CloseSpectre.Position = UDim2.new(1, -22, 0, 2)
CloseSpectre.Size = UDim2.new(0, 20, 0, 24)
CloseSpectre.ZIndex = 12
CloseSpectre.Font = Enum.Font.SourceSansBold
CloseSpectre.Text = "X"
CloseSpectre.TextColor3 = Color3.fromRGB(20, 24, 30)
CloseSpectre.TextSize = 15

-- Left Panel Container (Search + Multi-Select + Remote List)
local LeftBody = Instance.new("Frame")
LeftBody.Name = "LeftBody"
LeftBody.Parent = mainFrame
LeftBody.BackgroundTransparency = 1
LeftBody.Position = UDim2.new(0, 0, 0, 32)
LeftBody.Size = UDim2.new(0, 224, 0, 322)
LeftBody.ZIndex = 9

local ListSearchBox = makeTextBox(LeftBody, "ListSearchBox", "Filter captured...", "", UDim2.new(0, 8, 0, 2), UDim2.new(0, 146, 0, 22), 11)
local MultiToggleBtn = makeButton(LeftBody, "MultiToggleBtn", "Multi: OFF", UDim2.new(0, 158, 0, 2), UDim2.new(0, 58, 0, 22), 11)
MultiToggleBtn.TextSize = 12

-- Multi-Select Bulk Action Bar (muncul otomatis saat Multi: ON)
local BulkBar = Instance.new("Frame")
BulkBar.Name = "BulkBar"
BulkBar.Parent = LeftBody
BulkBar.BackgroundColor3 = colorSettings.Code.BackgroundColor
BulkBar.BorderSizePixel = 0
BulkBar.Position = UDim2.new(0, 8, 0, 28)
BulkBar.Size = UDim2.new(0, 208, 0, 24)
BulkBar.ZIndex = 12
BulkBar.Visible = false
applyCorner(BulkBar, 4)

local BulkBlockBtn = makeButton(BulkBar, "BulkBlockBtn", "Block", UDim2.new(0, 3, 0, 2), UDim2.new(0, 48, 0, 20), 13)
BulkBlockBtn.TextSize = 12
local BulkIgnoreBtn = makeButton(BulkBar, "BulkIgnoreBtn", "Ignore", UDim2.new(0, 54, 0, 2), UDim2.new(0, 48, 0, 20), 13)
BulkIgnoreBtn.TextSize = 12
local BulkClearBtn = makeButton(BulkBar, "BulkClearBtn", "Remove", UDim2.new(0, 105, 0, 2), UDim2.new(0, 52, 0, 20), 13)
BulkClearBtn.TextSize = 12
local BulkSelectAllBtn = makeButton(BulkBar, "BulkSelectAllBtn", "All", UDim2.new(0, 160, 0, 2), UDim2.new(0, 45, 0, 20), 13)
BulkSelectAllBtn.TextSize = 12

local RemoteScrollFrame = Instance.new("ScrollingFrame")
RemoteScrollFrame.Name = "RemoteScrollFrame"
RemoteScrollFrame.Parent = LeftBody
RemoteScrollFrame.Active = true
RemoteScrollFrame.BackgroundColor3 = colorSettings.Main.MainBackgroundColor
RemoteScrollFrame.BorderSizePixel = 0
RemoteScrollFrame.Position = UDim2.new(0, 0, 0, 28)
RemoteScrollFrame.Size = UDim2.new(0, 224, 0, 290)
RemoteScrollFrame.CanvasSize = UDim2.new(0, 0, 0, 290)
RemoteScrollFrame.ScrollBarThickness = 6
RemoteScrollFrame.VerticalScrollBarPosition = Enum.VerticalScrollBarPosition.Left
RemoteScrollFrame.ScrollBarImageColor3 = colorSettings.Main.ScrollBarImageColor
RemoteScrollFrame.ZIndex = 10

-- Template RemoteItem Button
local RemoteButton = Instance.new("TextButton")
RemoteButton.Name = "RemoteButton"
RemoteButton.Parent = RemoteScrollFrame
RemoteButton.BackgroundColor3 = colorSettings.RemoteButtons.BackgroundColor
RemoteButton.BorderColor3 = colorSettings.RemoteButtons.BorderColor
RemoteButton.Position = UDim2.new(0, 12, 0, 6)
RemoteButton.Size = UDim2.new(0, 202, 0, 28)
RemoteButton.ZIndex = 11
RemoteButton.Font = Enum.Font.SourceSans
RemoteButton.Text = ""
RemoteButton.Visible = false
applyCorner(RemoteButton, 4)

local Number = Instance.new("TextLabel")
Number.Name = "Number"
Number.Parent = RemoteButton
Number.BackgroundTransparency = 1
Number.Position = UDim2.new(0, 6, 0, 0)
Number.Size = UDim2.new(0, 32, 0, 28)
Number.ZIndex = 12
Number.Font = Enum.Font.SourceSansBold
Number.Text = "1"
Number.TextColor3 = colorSettings.RemoteButtons.NumberTextColor
Number.TextSize = 14
Number.TextXAlignment = Enum.TextXAlignment.Left

local RemoteName = Instance.new("TextLabel")
RemoteName.Name = "RemoteName"
RemoteName.Parent = RemoteButton
RemoteName.BackgroundTransparency = 1
RemoteName.Position = UDim2.new(0, 26, 0, 0)
RemoteName.Size = UDim2.new(0, 130, 0, 28)
RemoteName.ZIndex = 12
RemoteName.Font = Enum.Font.SourceSans
RemoteName.Text = "RemoteEvent"
RemoteName.TextColor3 = colorSettings.RemoteButtons.TextColor
RemoteName.TextSize = 15
RemoteName.TextXAlignment = Enum.TextXAlignment.Left
RemoteName.TextTruncate = Enum.TextTruncate.AtEnd

local RemoteIcon = Instance.new("ImageLabel")
RemoteIcon.Name = "RemoteIcon"
RemoteIcon.Parent = RemoteButton
RemoteIcon.BackgroundTransparency = 1
RemoteIcon.Position = UDim2.new(1, -44, 0, 3)
RemoteIcon.Size = UDim2.new(0, 22, 0, 22)
RemoteIcon.ZIndex = 12
RemoteIcon.Image = eventImage

local ExpandButton = Instance.new("TextButton")
ExpandButton.Name = "Expand"
ExpandButton.Parent = RemoteButton
ExpandButton.BackgroundTransparency = 1
ExpandButton.Position = UDim2.new(1, -22, 0, 0)
ExpandButton.Size = UDim2.new(0, 20, 0, 28)
ExpandButton.ZIndex = 13
ExpandButton.Font = Enum.Font.SourceSansBold
ExpandButton.Text = "+"
ExpandButton.TextColor3 = colorSettings.RemoteButtons.TextColor
ExpandButton.TextSize = 17

-- ============================================================
-- 2. Right Inspector Frame (3 Clean Tabs)
-- ============================================================
local InfoFrame = Instance.new("Frame")
InfoFrame.Name = "InfoFrame"
InfoFrame.Parent = mainFrame
InfoFrame.BackgroundColor3 = colorSettings.Main.MainBackgroundColor
InfoFrame.BorderSizePixel = 0
InfoFrame.Position = UDim2.new(0, 226, 0, 0)
InfoFrame.Size = UDim2.new(0, 540, 0, 356)
InfoFrame.Visible = false
InfoFrame.ZIndex = 8
applyCorner(InfoFrame, 6)

local FrameDivider = Instance.new("Frame")
FrameDivider.Name = "FrameDivider"
FrameDivider.Parent = InfoFrame
FrameDivider.BackgroundColor3 = colorSettings.Code.BackgroundColor
FrameDivider.BorderSizePixel = 0
FrameDivider.Position = UDim2.new(0, -2, 0, 28)
FrameDivider.Size = UDim2.new(0, 2, 0, 326)
FrameDivider.ZIndex = 10

local InfoFrameHeader = Instance.new("Frame")
InfoFrameHeader.Name = "InfoFrameHeader"
InfoFrameHeader.Parent = InfoFrame
InfoFrameHeader.BackgroundColor3 = colorSettings.Main.HeaderColor
InfoFrameHeader.BorderSizePixel = 0
InfoFrameHeader.Size = UDim2.new(1, 0, 0, 28)
InfoFrameHeader.ZIndex = 9
applyCorner(InfoFrameHeader, 6)

local InfoHeaderShading = Instance.new("Frame")
InfoHeaderShading.Parent = InfoFrameHeader
InfoHeaderShading.BackgroundColor3 = colorSettings.Main.HeaderShadingColor
InfoHeaderShading.BorderSizePixel = 0
InfoHeaderShading.Position = UDim2.new(0, 0, 0.5, 0)
InfoHeaderShading.Size = UDim2.new(1, 0, 0.5, 0)
InfoHeaderShading.ZIndex = 9

local InfoHeaderText = Instance.new("TextLabel")
InfoHeaderText.Name = "InfoHeaderText"
InfoHeaderText.Parent = InfoFrameHeader
InfoHeaderText.BackgroundTransparency = 1
InfoHeaderText.Position = UDim2.new(0, 12, 0, 0)
InfoHeaderText.Size = UDim2.new(1, -44, 0, 28)
InfoHeaderText.ZIndex = 11
InfoHeaderText.Font = Enum.Font.SourceSansBold
InfoHeaderText.Text = "Inspector: Select a remote"
InfoHeaderText.TextColor3 = colorSettings.Main.HeaderTextColor
InfoHeaderText.TextSize = 15
InfoHeaderText.TextXAlignment = Enum.TextXAlignment.Left
InfoHeaderText.TextTruncate = Enum.TextTruncate.AtEnd

local CloseInfoFrame = Instance.new("TextButton")
CloseInfoFrame.Name = "CloseInfoFrame"
CloseInfoFrame.Parent = InfoFrameHeader
CloseInfoFrame.BackgroundTransparency = 1
CloseInfoFrame.Position = UDim2.new(1, -24, 0, 2)
CloseInfoFrame.Size = UDim2.new(0, 22, 0, 24)
CloseInfoFrame.ZIndex = 12
CloseInfoFrame.Font = Enum.Font.SourceSansBold
CloseInfoFrame.Text = "<"
CloseInfoFrame.TextColor3 = Color3.fromRGB(20, 24, 30)
CloseInfoFrame.TextSize = 16

-- Tab Navigation Bar (3 Tabs: Code, Calls & Rules, Scan & Closure)
local TabBar = Instance.new("Frame")
TabBar.Name = "TabBar"
TabBar.Parent = InfoFrame
TabBar.BackgroundColor3 = colorSettings.Code.BackgroundColor
TabBar.BorderSizePixel = 0
TabBar.Position = UDim2.new(0, 10, 0, 34)
TabBar.Size = UDim2.new(0, 520, 0, 26)
TabBar.ZIndex = 11
applyCorner(TabBar, 4)

local TabCodeBtn = makeButton(TabBar, "TabCodeBtn", "1. Code & Actions", UDim2.new(0, 3, 0, 2), UDim2.new(0, 170, 0, 22), 12)
TabCodeBtn.BackgroundColor3 = colorSettings.MainButtons.ActiveTabColor
local TabCallsBtn = makeButton(TabBar, "TabCallsBtn", "2. Calls & Arg Rules", UDim2.new(0, 175, 0, 2), UDim2.new(0, 170, 0, 22), 12)
local TabScanBtn = makeButton(TabBar, "TabScanBtn", "3. Closure & Scan", UDim2.new(0, 347, 0, 2), UDim2.new(0, 170, 0, 22), 12)

-- ------------------------------------------------------------
-- TAB 1: Code & Actions
-- ------------------------------------------------------------
local TabCodePage = Instance.new("Frame")
TabCodePage.Name = "TabCodePage"
TabCodePage.Parent = InfoFrame
TabCodePage.BackgroundTransparency = 1
TabCodePage.Position = UDim2.new(0, 10, 0, 66)
TabCodePage.Size = UDim2.new(0, 520, 0, 282)
TabCodePage.ZIndex = 11
TabCodePage.Visible = true

local CodeFrame = Instance.new("ScrollingFrame")
CodeFrame.Name = "CodeFrame"
CodeFrame.Parent = TabCodePage
CodeFrame.Active = true
CodeFrame.BackgroundColor3 = colorSettings.Code.BackgroundColor
CodeFrame.BorderSizePixel = 0
CodeFrame.Position = UDim2.new(0, 0, 0, 0)
CodeFrame.Size = UDim2.new(0, 520, 0, 148)
CodeFrame.ZIndex = 12
CodeFrame.CanvasSize = UDim2.new(0, 520, 0, 148)
CodeFrame.ScrollBarThickness = 6
CodeFrame.ScrollingDirection = Enum.ScrollingDirection.XY
CodeFrame.ScrollBarImageColor3 = colorSettings.Main.ScrollBarImageColor
applyCorner(CodeFrame, 4)

local Code = Instance.new("TextBox")
Code.Name = "Code"
Code.Parent = CodeFrame
Code.BackgroundTransparency = 1
Code.ClearTextOnFocus = false
Code.MultiLine = true
Code.Position = UDim2.new(0, 8, 0, 6)
Code.Size = UDim2.new(0, 504, 0, 134)
Code.ZIndex = 13
Code.Font = Enum.Font.Code
Code.Text = "-- SPECTRE ready. Trigger a remote in-game to inspect."
Code.TextColor3 = colorSettings.Code.TextColor
Code.TextSize = 14
Code.TextWrapped = false
Code.TextXAlignment = Enum.TextXAlignment.Left
Code.TextYAlignment = Enum.TextYAlignment.Top

local InfoButtonsScroll = Instance.new("ScrollingFrame")
InfoButtonsScroll.Name = "InfoButtonsScroll"
InfoButtonsScroll.Parent = TabCodePage
InfoButtonsScroll.Active = true
InfoButtonsScroll.BackgroundTransparency = 1
InfoButtonsScroll.BorderSizePixel = 0
InfoButtonsScroll.Position = UDim2.new(0, 0, 0, 154)
InfoButtonsScroll.Size = UDim2.new(0, 520, 0, 128)
InfoButtonsScroll.ZIndex = 12
InfoButtonsScroll.CanvasSize = UDim2.new(0, 0, 0, 192)
InfoButtonsScroll.ScrollBarThickness = 6
InfoButtonsScroll.VerticalScrollBarPosition = Enum.VerticalScrollBarPosition.Left
InfoButtonsScroll.ScrollBarImageColor3 = colorSettings.Main.ScrollBarImageColor

-- Grid tombol yang rapi (2 kolom, 24px tinggi)
local CopyCode = makeButton(InfoButtonsScroll, "CopyCode", "Copy Code", UDim2.new(0, 10, 0, 2), UDim2.new(0, 248, 0, 24), 13)
local RunCode = makeButton(InfoButtonsScroll, "RunCode", "Execute", UDim2.new(0, 264, 0, 2), UDim2.new(0, 248, 0, 24), 13)

local WhileLoop = makeButton(InfoButtonsScroll, "WhileLoop", "Copy While-Loop", UDim2.new(0, 10, 0, 30), UDim2.new(0, 248, 0, 24), 13)
local HexViewBtn = makeButton(InfoButtonsScroll, "HexViewBtn", "Hex View: OFF", UDim2.new(0, 264, 0, 30), UDim2.new(0, 248, 0, 24), 13)

local CopyScriptPath = makeButton(InfoButtonsScroll, "CopyScriptPath", "Copy Script Path", UDim2.new(0, 10, 0, 58), UDim2.new(0, 248, 0, 24), 13)
local CopyDecompiled = makeButton(InfoButtonsScroll, "CopyDecompiled", "Copy Decompiled", UDim2.new(0, 264, 0, 58), UDim2.new(0, 248, 0, 24), 13)

local BlockRemote = makeButton(InfoButtonsScroll, "BlockRemote", "Block Remote", UDim2.new(0, 10, 0, 86), UDim2.new(0, 248, 0, 24), 13)
local IgnoreRemote = makeButton(InfoButtonsScroll, "IgnoreRemote", "Ignore Remote", UDim2.new(0, 264, 0, 86), UDim2.new(0, 248, 0, 24), 13)

local DoNotStack = makeButton(InfoButtonsScroll, "DoNotStack", "Unstack New Args", UDim2.new(0, 10, 0, 114), UDim2.new(0, 248, 0, 24), 13)
local Clear = makeButton(InfoButtonsScroll, "Clear", "Clear Logs", UDim2.new(0, 264, 0, 114), UDim2.new(0, 248, 0, 24), 13)

local ClientEventToggle = makeButton(InfoButtonsScroll, "ClientEventToggle", "Log Incoming: OFF", UDim2.new(0, 10, 0, 142), UDim2.new(0, 248, 0, 24), 13)
local PathModeBtn = makeButton(InfoButtonsScroll, "PathModeBtn", "Path: .", UDim2.new(0, 264, 0, 142), UDim2.new(0, 248, 0, 24), 13)

tstate.SpamRemote = makeButton(InfoButtonsScroll, "SpamRemote", "Spam: OFF", UDim2.new(0, 10, 0, 170), UDim2.new(0, 162, 0, 24), 13)
tstate.SpamDelayBox = makeTextBox(InfoButtonsScroll, "SpamDelayBox", "Delay (s)", "0", UDim2.new(0, 178, 0, 170), UDim2.new(0, 110, 0, 24), 13)
tstate.SpamMode = makeButton(InfoButtonsScroll, "SpamMode", "Mode: PreSimulation", UDim2.new(0, 294, 0, 170), UDim2.new(0, 218, 0, 24), 13)

-- ------------------------------------------------------------
-- TAB 2: Calls History & Per-Argument Rules
-- ------------------------------------------------------------
local TabCallsPage = Instance.new("Frame")
TabCallsPage.Name = "TabCallsPage"
TabCallsPage.Parent = InfoFrame
TabCallsPage.BackgroundTransparency = 1
TabCallsPage.Position = UDim2.new(0, 10, 0, 66)
TabCallsPage.Size = UDim2.new(0, 520, 0, 282)
TabCallsPage.ZIndex = 11
TabCallsPage.Visible = false

local CallsLabel = Instance.new("TextLabel")
CallsLabel.Parent = TabCallsPage
CallsLabel.BackgroundTransparency = 1
CallsLabel.Position = UDim2.new(0, 2, 0, 0)
CallsLabel.Size = UDim2.new(0, 248, 0, 20)
CallsLabel.ZIndex = 12
CallsLabel.Font = Enum.Font.SourceSansBold
CallsLabel.Text = "Call History (click to load)"
CallsLabel.TextColor3 = colorSettings.RemoteButtons.TextColor
CallsLabel.TextSize = 14
CallsLabel.TextXAlignment = Enum.TextXAlignment.Left

local CallsScroll = Instance.new("ScrollingFrame")
CallsScroll.Name = "CallsScroll"
CallsScroll.Parent = TabCallsPage
CallsScroll.Active = true
CallsScroll.BackgroundColor3 = colorSettings.Code.BackgroundColor
CallsScroll.BorderSizePixel = 0
CallsScroll.Position = UDim2.new(0, 0, 0, 22)
CallsScroll.Size = UDim2.new(0, 252, 0, 258)
CallsScroll.ZIndex = 12
CallsScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
CallsScroll.ScrollBarThickness = 6
CallsScroll.ScrollBarImageColor3 = colorSettings.Main.ScrollBarImageColor
applyCorner(CallsScroll, 4)

local CallButton = makeButton(CallsScroll, "CallButton", "Call #1", UDim2.new(0, 6, 0, 6), UDim2.new(0, 234, 0, 24), 13)
CallButton.Visible = false

-- Panel Kanan Tab 2: Per-Argument Block/Ignore Rules
local ArgRulesPanel = Instance.new("Frame")
ArgRulesPanel.Name = "ArgRulesPanel"
ArgRulesPanel.Parent = TabCallsPage
ArgRulesPanel.BackgroundColor3 = colorSettings.Code.BackgroundColor
ArgRulesPanel.BorderSizePixel = 0
ArgRulesPanel.Position = UDim2.new(0, 260, 0, 22)
ArgRulesPanel.Size = UDim2.new(0, 260, 0, 258)
ArgRulesPanel.ZIndex = 12
applyCorner(ArgRulesPanel, 4)

local ArgRulesTitle = Instance.new("TextLabel")
ArgRulesTitle.Parent = TabCallsPage
ArgRulesTitle.BackgroundTransparency = 1
ArgRulesTitle.Position = UDim2.new(0, 262, 0, 0)
ArgRulesTitle.Size = UDim2.new(0, 258, 0, 20)
ArgRulesTitle.ZIndex = 12
ArgRulesTitle.Font = Enum.Font.SourceSansBold
ArgRulesTitle.Text = "Per-Argument Filter (Block / Ignore)"
ArgRulesTitle.TextColor3 = colorSettings.RemoteButtons.TextColor
ArgRulesTitle.TextSize = 14
ArgRulesTitle.TextXAlignment = Enum.TextXAlignment.Left

local ArgIndexBox = makeTextBox(ArgRulesPanel, "ArgIndexBox", "Arg # (1..)", "1", UDim2.new(0, 8, 0, 8), UDim2.new(0, 68, 0, 24), 13)
local ArgActionBtn = makeButton(ArgRulesPanel, "ArgActionBtn", "Action: Block", UDim2.new(0, 82, 0, 8), UDim2.new(0, 88, 0, 24), 13)
ArgActionBtn.TextSize = 12
local ArgMatchBtn = makeButton(ArgRulesPanel, "ArgMatchBtn", "By: Value", UDim2.new(0, 174, 0, 8), UDim2.new(0, 78, 0, 24), 13)
ArgMatchBtn.TextSize = 12

local ArgValueBox = makeTextBox(ArgRulesPanel, "ArgValueBox", "Lua value or Type (e.g. \"Kick\", number)", "", UDim2.new(0, 8, 0, 38), UDim2.new(0, 244, 0, 24), 13)
local ArgAddRuleBtn = makeButton(ArgRulesPanel, "ArgAddRuleBtn", "+ Add Argument Rule", UDim2.new(0, 8, 0, 68), UDim2.new(0, 162, 0, 24), 13)
local ArgClearRulesBtn = makeButton(ArgRulesPanel, "ArgClearRulesBtn", "Clear Rules", UDim2.new(0, 174, 0, 68), UDim2.new(0, 78, 0, 24), 13)
ArgClearRulesBtn.TextSize = 12

local ArgRulesScroll = Instance.new("ScrollingFrame")
ArgRulesScroll.Name = "ArgRulesScroll"
ArgRulesScroll.Parent = ArgRulesPanel
ArgRulesScroll.Active = true
ArgRulesScroll.BackgroundColor3 = colorSettings.Main.MainBackgroundColor
ArgRulesScroll.BorderSizePixel = 0
ArgRulesScroll.Position = UDim2.new(0, 8, 0, 98)
ArgRulesScroll.Size = UDim2.new(0, 244, 0, 152)
ArgRulesScroll.ZIndex = 13
ArgRulesScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
ArgRulesScroll.ScrollBarThickness = 5
ArgRulesScroll.ScrollBarImageColor3 = colorSettings.Main.ScrollBarImageColor
applyCorner(ArgRulesScroll, 4)

-- ------------------------------------------------------------
-- TAB 3: ClosureSpy & Scanners (Hydroxide Bridge)
-- ------------------------------------------------------------
local TabScanPage = Instance.new("Frame")
TabScanPage.Name = "TabScanPage"
TabScanPage.Parent = InfoFrame
TabScanPage.BackgroundTransparency = 1
TabScanPage.Position = UDim2.new(0, 10, 0, 66)
TabScanPage.Size = UDim2.new(0, 520, 0, 282)
TabScanPage.ZIndex = 11
TabScanPage.Visible = false

local ScanUpvaluesBtn = makeButton(TabScanPage, "ScanUpvaluesBtn", "Scan Upvalues", UDim2.new(0, 0, 0, 0), UDim2.new(0, 168, 0, 24), 13)
local ScanConstantsBtn = makeButton(TabScanPage, "ScanConstantsBtn", "Scan Constants", UDim2.new(0, 176, 0, 0), UDim2.new(0, 168, 0, 24), 13)
local SpyClosureBtn = makeButton(TabScanPage, "SpyClosureBtn", "Spy Closure: OFF", UDim2.new(0, 352, 0, 0), UDim2.new(0, 168, 0, 24), 13)

local ScriptQueryBox = makeTextBox(TabScanPage, "ScriptQueryBox", "Search scripts by content (e.g. Kick, Damage)...", "", UDim2.new(0, 0, 0, 30), UDim2.new(0, 396, 0, 24), 13)
local ScanScriptsBtn = makeButton(TabScanPage, "ScanScriptsBtn", "Search Scripts", UDim2.new(0, 402, 0, 30), UDim2.new(0, 118, 0, 24), 13)

local ScanOutputScroll = Instance.new("ScrollingFrame")
ScanOutputScroll.Name = "ScanOutputScroll"
ScanOutputScroll.Parent = TabScanPage
ScanOutputScroll.Active = true
ScanOutputScroll.BackgroundColor3 = colorSettings.Code.BackgroundColor
ScanOutputScroll.BorderSizePixel = 0
ScanOutputScroll.Position = UDim2.new(0, 0, 0, 60)
ScanOutputScroll.Size = UDim2.new(0, 520, 0, 220)
ScanOutputScroll.ZIndex = 12
ScanOutputScroll.CanvasSize = UDim2.new(0, 520, 0, 220)
ScanOutputScroll.ScrollBarThickness = 6
ScanOutputScroll.ScrollingDirection = Enum.ScrollingDirection.XY
ScanOutputScroll.ScrollBarImageColor3 = colorSettings.Main.ScrollBarImageColor
applyCorner(ScanOutputScroll, 4)

local ScanOutputText = Instance.new("TextBox")
ScanOutputText.Name = "ScanOutputText"
ScanOutputText.Parent = ScanOutputScroll
ScanOutputText.BackgroundTransparency = 1
ScanOutputText.ClearTextOnFocus = false
ScanOutputText.MultiLine = true
ScanOutputText.TextEditable = false
ScanOutputText.Position = UDim2.new(0, 8, 0, 6)
ScanOutputText.Size = UDim2.new(0, 504, 0, 206)
ScanOutputText.ZIndex = 13
ScanOutputText.Font = Enum.Font.Code
ScanOutputText.Text = "-- Select a remote to scan upvalues/constants/closure, or search scripts above."
ScanOutputText.TextColor3 = colorSettings.Code.TextColor
ScanOutputText.TextSize = 13
ScanOutputText.TextWrapped = false
ScanOutputText.TextXAlignment = Enum.TextXAlignment.Left
ScanOutputText.TextYAlignment = Enum.TextYAlignment.Top

-- ============================================================
-- 3. Floating Remote Browser & Quick Runner
-- ============================================================
local BrowserHeader = Instance.new("Frame")
BrowserHeader.Name = "BrowserHeader"
BrowserHeader.Parent = SpectreGUI
BrowserHeader.BackgroundColor3 = colorSettings.Main.MainBackgroundColor
BrowserHeader.BorderSizePixel = 0
BrowserHeader.Position = UDim2.new(0.7, 0, 0.25, 0)
BrowserHeader.Size = UDim2.new(0, 236, 0, 326)
BrowserHeader.ZIndex = 20
BrowserHeader.Active = true
BrowserHeader.Draggable = true
BrowserHeader.Visible = false
applyCorner(BrowserHeader, 6)

local BrowserHeaderFrame = Instance.new("Frame")
BrowserHeaderFrame.Name = "BrowserHeaderFrame"
BrowserHeaderFrame.Parent = BrowserHeader
BrowserHeaderFrame.BackgroundColor3 = colorSettings.Main.HeaderColor
BrowserHeaderFrame.BorderSizePixel = 0
BrowserHeaderFrame.Size = UDim2.new(1, 0, 0, 26)
BrowserHeaderFrame.ZIndex = 21
applyCorner(BrowserHeaderFrame, 6)

local BrowserHeaderText = Instance.new("TextLabel")
BrowserHeaderText.Name = "BrowserHeaderText"
BrowserHeaderText.Parent = BrowserHeaderFrame
BrowserHeaderText.BackgroundTransparency = 1
BrowserHeaderText.Position = UDim2.new(0, 10, 0, 0)
BrowserHeaderText.Size = UDim2.new(1, -34, 0, 26)
BrowserHeaderText.ZIndex = 22
BrowserHeaderText.Font = Enum.Font.SourceSansBold
BrowserHeaderText.Text = "Remote Browser"
BrowserHeaderText.TextColor3 = colorSettings.Main.HeaderTextColor
BrowserHeaderText.TextSize = 15
BrowserHeaderText.TextXAlignment = Enum.TextXAlignment.Left

local CloseInfoFrame2 = Instance.new("TextButton")
CloseInfoFrame2.Name = "CloseBrowser"
CloseInfoFrame2.Parent = BrowserHeaderFrame
CloseInfoFrame2.BackgroundTransparency = 1
CloseInfoFrame2.Position = UDim2.new(1, -24, 0, 2)
CloseInfoFrame2.Size = UDim2.new(0, 22, 0, 22)
CloseInfoFrame2.ZIndex = 23
CloseInfoFrame2.Font = Enum.Font.SourceSansBold
CloseInfoFrame2.Text = "X"
CloseInfoFrame2.TextColor3 = Color3.fromRGB(20, 24, 30)
CloseInfoFrame2.TextSize = 15

local BrowserSearch = makeTextBox(BrowserHeader, "BrowserSearch", "Search all remotes...", "", UDim2.new(0, 8, 0, 32), UDim2.new(0, 220, 0, 22), 21)

local RemoteBrowserFrame = Instance.new("ScrollingFrame")
RemoteBrowserFrame.Name = "RemoteBrowserFrame"
RemoteBrowserFrame.Parent = BrowserHeader
RemoteBrowserFrame.Active = true
RemoteBrowserFrame.BackgroundTransparency = 1
RemoteBrowserFrame.BorderSizePixel = 0
RemoteBrowserFrame.Position = UDim2.new(0, 0, 0, 60)
RemoteBrowserFrame.Size = UDim2.new(0, 236, 0, 260)
RemoteBrowserFrame.ZIndex = 20
RemoteBrowserFrame.CanvasSize = UDim2.new(0, 0, 0, 260)
RemoteBrowserFrame.ScrollBarThickness = 6
RemoteBrowserFrame.VerticalScrollBarPosition = Enum.VerticalScrollBarPosition.Left
RemoteBrowserFrame.ScrollBarImageColor3 = colorSettings.Main.ScrollBarImageColor

local RemoteButton2 = Instance.new("TextButton")
RemoteButton2.Name = "RemoteButton2"
RemoteButton2.Parent = RemoteBrowserFrame
RemoteButton2.BackgroundColor3 = colorSettings.RemoteButtons.BackgroundColor
RemoteButton2.BorderColor3 = colorSettings.RemoteButtons.BorderColor
RemoteButton2.Position = UDim2.new(0, 14, 0, 6)
RemoteButton2.Size = UDim2.new(0, 208, 0, 26)
RemoteButton2.ZIndex = 21
RemoteButton2.Font = Enum.Font.SourceSans
RemoteButton2.Text = ""
RemoteButton2.Visible = false
applyCorner(RemoteButton2, 4)

local RemoteName2 = Instance.new("TextLabel")
RemoteName2.Name = "RemoteName2"
RemoteName2.Parent = RemoteButton2
RemoteName2.BackgroundTransparency = 1
RemoteName2.Position = UDim2.new(0, 8, 0, 0)
RemoteName2.Size = UDim2.new(0, 166, 0, 26)
RemoteName2.ZIndex = 22
RemoteName2.Font = Enum.Font.SourceSans
RemoteName2.Text = "RemoteEvent"
RemoteName2.TextColor3 = colorSettings.RemoteButtons.TextColor
RemoteName2.TextSize = 15
RemoteName2.TextXAlignment = Enum.TextXAlignment.Left
RemoteName2.TextTruncate = Enum.TextTruncate.AtEnd

local RemoteIcon2 = Instance.new("ImageLabel")
RemoteIcon2.Name = "RemoteIcon2"
RemoteIcon2.Parent = RemoteButton2
RemoteIcon2.BackgroundTransparency = 1
RemoteIcon2.Position = UDim2.new(1, -28, 0, 2)
RemoteIcon2.Size = UDim2.new(0, 22, 0, 22)
RemoteIcon2.ZIndex = 22
RemoteIcon2.Image = functionImage

-- Quick Remote Runner Popup
local BrowseExecFrame = Instance.new("Frame")
BrowseExecFrame.Name = "BrowseExecFrame"
BrowseExecFrame.Parent = SpectreGUI
BrowseExecFrame.BackgroundColor3 = colorSettings.Main.MainBackgroundColor
BrowseExecFrame.BorderSizePixel = 0
BrowseExecFrame.Position = UDim2.new(0.7, 0, 0.62, 0)
BrowseExecFrame.Size = UDim2.new(0, 236, 0, 166)
BrowseExecFrame.ZIndex = 24
BrowseExecFrame.Visible = false
BrowseExecFrame.Active = true
BrowseExecFrame.Draggable = true
applyCorner(BrowseExecFrame, 6)

local BrowseExecHeader = Instance.new("Frame")
BrowseExecHeader.Parent = BrowseExecFrame
BrowseExecHeader.BackgroundColor3 = colorSettings.Main.HeaderColor
BrowseExecHeader.BorderSizePixel = 0
BrowseExecHeader.Size = UDim2.new(1, 0, 0, 24)
BrowseExecHeader.ZIndex = 25
applyCorner(BrowseExecHeader, 6)

local BrowseExecTitle = Instance.new("TextLabel")
BrowseExecTitle.Parent = BrowseExecHeader
BrowseExecTitle.BackgroundTransparency = 1
BrowseExecTitle.Position = UDim2.new(0, 8, 0, 0)
BrowseExecTitle.Size = UDim2.new(1, -30, 0, 24)
BrowseExecTitle.ZIndex = 26
BrowseExecTitle.Font = Enum.Font.SourceSansBold
BrowseExecTitle.Text = "Execute Remote"
BrowseExecTitle.TextColor3 = colorSettings.Main.HeaderTextColor
BrowseExecTitle.TextSize = 14
BrowseExecTitle.TextXAlignment = Enum.TextXAlignment.Left
BrowseExecTitle.TextTruncate = Enum.TextTruncate.AtEnd

local BrowseExecClose = Instance.new("TextButton")
BrowseExecClose.Parent = BrowseExecHeader
BrowseExecClose.BackgroundTransparency = 1
BrowseExecClose.Position = UDim2.new(1, -22, 0, 1)
BrowseExecClose.Size = UDim2.new(0, 20, 0, 22)
BrowseExecClose.ZIndex = 26
BrowseExecClose.Font = Enum.Font.SourceSansBold
BrowseExecClose.Text = "X"
BrowseExecClose.TextColor3 = Color3.fromRGB(20, 24, 30)
BrowseExecClose.TextSize = 14

local BrowseExecArgsLabel = Instance.new("TextLabel")
BrowseExecArgsLabel.Parent = BrowseExecFrame
BrowseExecArgsLabel.BackgroundTransparency = 1
BrowseExecArgsLabel.Position = UDim2.new(0, 8, 0, 28)
BrowseExecArgsLabel.Size = UDim2.new(0, 220, 0, 18)
BrowseExecArgsLabel.ZIndex = 25
BrowseExecArgsLabel.Font = Enum.Font.SourceSans
BrowseExecArgsLabel.Text = "Args (Lua expression)"
BrowseExecArgsLabel.TextColor3 = colorSettings.RemoteButtons.TextColor
BrowseExecArgsLabel.TextSize = 13
BrowseExecArgsLabel.TextXAlignment = Enum.TextXAlignment.Left

local BrowseExecArgsBox = makeTextBox(BrowseExecFrame, "BrowseExecArgsBox", "\"arg1\", 123", "", UDim2.new(0, 8, 0, 46), UDim2.new(0, 220, 0, 22), 25)

local BrowseExecTimesLabel = Instance.new("TextLabel")
BrowseExecTimesLabel.Parent = BrowseExecFrame
BrowseExecTimesLabel.BackgroundTransparency = 1
BrowseExecTimesLabel.Position = UDim2.new(0, 8, 0, 74)
BrowseExecTimesLabel.Size = UDim2.new(0, 100, 0, 18)
BrowseExecTimesLabel.ZIndex = 25
BrowseExecTimesLabel.Font = Enum.Font.SourceSans
BrowseExecTimesLabel.Text = "Repeat Times"
BrowseExecTimesLabel.TextColor3 = colorSettings.RemoteButtons.TextColor
BrowseExecTimesLabel.TextSize = 13
BrowseExecTimesLabel.TextXAlignment = Enum.TextXAlignment.Left

local BrowseExecTimesBox = makeTextBox(BrowseExecFrame, "BrowseExecTimesBox", "1", "1", UDim2.new(0, 8, 0, 92), UDim2.new(0, 86, 0, 22), 25)
local BrowseExecRun = makeButton(BrowseExecFrame, "BrowseExecRun", "Run", UDim2.new(0, 8, 0, 124), UDim2.new(0, 104, 0, 26), 25)
local BrowseExecLoop = makeButton(BrowseExecFrame, "BrowseExecLoop", "Loop: OFF", UDim2.new(0, 124, 0, 124), UDim2.new(0, 104, 0, 26), 25)

__NAProtectUI(SpectreGUI)
local defaultButtonState = {}
local function ButtonEffect(textlabel, text)
	if not textlabel then
		return
	end
	local state = defaultButtonState[textlabel]
	if not state then
		state = {
			text = textlabel.Text,
			color = textlabel.TextColor3,
		}
		defaultButtonState[textlabel] = state
	end
	local msg = text or "Copied!"
	textlabel.Text = msg
	textlabel.TextColor3 = colorSettings.Main.AccentActive
	task.delay(0.8, function()
		if defaultButtonState[textlabel] == state and textlabel.Parent then
			textlabel.Text = state.text
			textlabel.TextColor3 = state.color
		end
	end)
end

local hasBuffer = type(buffer) == "table" and type(buffer.fromstring) == "function"

local function quoteString(str)
	str = tostring(str or "")
	local out = { "\"" }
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
	return table.concat(out)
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
		local okLen, bLen = pcall(buffer.len, value)
		if okLen and type(bLen) == "number" then
			local bytes = {}
			for i = 0, bLen - 1 do
				local okByte, byte = pcall(buffer.readu8, value, i)
				bytes[#bytes + 1] = tostring((okByte and type(byte) == "number") and byte or 0)
			end
			return "buffer.fromstring(string.char(" .. table.concat(bytes, ",") .. "))"
		end
	end
	return "buffer.fromstring(\"\")"
end

local function isArray(tbl)
	local max = 0
	local c = 0
	for k in tbl do
		if type(k) ~= "number" then
			return false
		end
		if k > max then
			max = k
		end
		c = c + 1
	end
	return max == c
end

local serializeValue
local function convertTableToString(tbl, depth)
	depth = depth or 0
	local indent = string.rep("\t", depth)
	if type(tbl) ~= "table" then
		return serializeValue(tbl, depth)
	end
	local parts = {}
	local innerIndent = indent .. "\t"
	if isArray(tbl) then
		for i = 1, #tbl do
			parts[#parts + 1] = innerIndent .. serializeValue(tbl[i], depth + 1)
		end
	else
		local keys = {}
		for k in tbl do
			keys[#keys + 1] = k
		end
		table.sort(keys, function(a, b)
			return tostring(a) < tostring(b)
		end)
		for _, k in keys do
			local keyStr
			if type(k) == "string" and k:match("^[%a_][%w_]*$") then
				keyStr = k .. " = "
			else
				keyStr = "[" .. serializeValue(k, depth + 1) .. "] = "
			end
			parts[#parts + 1] = innerIndent .. keyStr .. serializeValue(tbl[k], depth + 1)
		end
	end
	if #parts == 0 then
		return "{}"
	end
	return "{\n" .. table.concat(parts, ",\n") .. "\n" .. indent .. "}"
end

serializeValue = function(v, depth)
	depth = depth or 0
	local t = typeof(v)
	if t == "Instance" then
		return GetFullPathOfAnInstance(v)
	elseif isBufferValue(v) then
		return bufferLiteral(v)
	elseif t == "Vector3" then
		return string.format("Vector3.new(%s, %s, %s)", v.X, v.Y, v.Z)
	elseif t == "Vector2" then
		return string.format("Vector2.new(%s, %s)", v.X, v.Y)
	elseif t == "CFrame" then
		local comps = { v:GetComponents() }
		return "CFrame.new(" .. table.concat(comps, ", ") .. ")"
	elseif t == "Color3" then
		return string.format("Color3.new(%s, %s, %s)", v.R, v.G, v.B)
	elseif t == "BrickColor" then
		return string.format("BrickColor.new(%q)", v.Name)
	elseif t == "EnumItem" then
		return tostring(v)
	end
	if type(v) == "string" then
		return quoteString(v)
	elseif type(v) == "number" or type(v) == "boolean" then
		return tostring(v)
	elseif type(v) == "table" then
		return convertTableToString(v, depth)
	elseif type(v) == "userdata" then
		return "(" .. tostring(v) .. ")"
	else
		return tostring(v)
	end
end

local function buildNamedListTable(name, list)
	if type(list) ~= "table" then
		list = { list }
	end
	local lines = {}
	local n = list.n or #list
	lines[#lines + 1] = "local " .. name .. " = {"
	for i = 1, n do
		lines[#lines + 1] = "\t[" .. i .. "] = " .. serializeValue(list[i], 1) .. ","
	end
	lines[#lines + 1] = "\tn = " .. tostring(n) .. ","
	lines[#lines + 1] = "}"
	lines[#lines + 1] = ""
	return table.concat(lines, "\n")
end

local function buildArgsTable(args)
	args = args or {}
	local n = args.n or #args
	if n == 0 then
		return ""
	end
	return buildNamedListTable("args", args)
end

local function measureScrollText(text, textSize, font, minW, minH)
	text = tostring(text or ""):gsub("\r\n", "\n"):gsub("\r", "\n"):gsub("\t", "    ")
	local char = MeasureText("M", textSize, font, Vector2.new(1000, 1000))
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
	return math.max(longest * cw + 20, minW), math.max(lines * lh + 12, minH)
end

local function fitCode()
	local minW = math.max(CodeFrame.AbsoluteSize.X - 16, 504)
	local minH = math.max(CodeFrame.AbsoluteSize.Y - 12, 134)
	local w, h = measureScrollText(Code.Text, Code.TextSize, Code.Font, minW, minH)
	Code.Size = UDim2.new(0, w, 0, h)
	CodeFrame.CanvasSize = UDim2.new(0, w + 16, 0, h + 12)
end

local function fitScanOutput()
	local minW = math.max(ScanOutputScroll.AbsoluteSize.X - 16, 504)
	local minH = math.max(ScanOutputScroll.AbsoluteSize.Y - 12, 206)
	local w, h = measureScrollText(ScanOutputText.Text, ScanOutputText.TextSize, ScanOutputText.Font, minW, minH)
	ScanOutputText.Size = UDim2.new(0, w, 0, h)
	ScanOutputScroll.CanvasSize = UDim2.new(0, w + 16, 0, h + 12)
end

local function setScanOutput(text)
	ScanOutputText.Text = tostring(text or "")
	ScanOutputText.TextWrapped = false
	fitScanOutput()
end

local function updateCodeDisplay(remote, args, isClientEvent, callType)
	if not remote then
		return
	end
	args = args or {}
	local ok, codeText = pcall(function()
		local displayArgs = hexViewEnabled and buildHexPreviewArgs(args) or args
		local path = GetFullPathOfAnInstance(remote)
		local okDesc, inGame = pcall(function()
			return remote:IsDescendantOf(game)
		end)
		local needsNil = not (okDesc and inGame)
		local n = displayArgs.n or #displayArgs
		local text
		if callType == "OnClientInvoke" then
			text = buildArgsTable(displayArgs) .. path .. ".OnClientInvoke = function(...)\n\treturn nil\nend"
		elseif isClientEvent or callType == "OnClientEvent" then
			local evtPath = path .. ".OnClientEvent"
			if n == 0 then
				text = "firesignal(" .. evtPath .. ")"
			else
				text = buildArgsTable(displayArgs) .. "firesignal(" .. evtPath .. ", unpack(args, 1, args.n or #args))"
			end
		else
			local call = (callType == "InvokeServer" and ":InvokeServer") or ":FireServer"
			if callType == nil and isA(remote, "RemoteFunction") then
				call = ":InvokeServer"
			end
			if n == 0 then
				text = path .. call .. "()"
			else
				text = buildArgsTable(displayArgs) .. path .. call .. "(unpack(args, 1, args.n or #args))"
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
		finalText = "-- SPECTRE render error: " .. tostring(codeText) .. "\n" .. tostring(pathOk and path or remote)
	else
		finalText = codeText
	end
	local okSet = pcall(function()
		Code.Text = finalText
	end)
	if not okSet then
		Code.Text = "-- SPECTRE text render error. The args contained invalid text bytes.\n" .. tostring(remote)
	end
	Code.TextWrapped = false
	fitCode()
end

Code:GetPropertyChangedSignal("Text"):Connect(fitCode)
CodeFrame:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitCode)

-- ============================================================
-- Hydroxide Bridge (ClosureSpy, Upvalues, Constants, Scripts)
-- ============================================================
local HydroxideBridge = {}

function HydroxideBridge.scanUpvalues(fn)
	if type(fn) ~= "function" then
		return {}, "invalid function reference"
	end
	local getUp = (type(debug) == "table" and type(debug.getupvalue) == "function" and debug.getupvalue) or getupvalue
	if type(getUp) ~= "function" then
		return {}, "debug.getupvalue unavailable"
	end
	local results = {}
	for i = 1, 255 do
		local ok, name, value = pcall(getUp, fn, i)
		if not ok or not name then
			break
		end
		results[#results + 1] = {
			name = tostring(name),
			value = value,
			type = typeof(value),
		}
	end
	return results
end

function HydroxideBridge.scanConstants(fn)
	if type(fn) ~= "function" then
		return {}, "invalid function reference"
	end
	local getConsts = (type(debug) == "table" and type(debug.getconstants) == "function" and debug.getconstants) or getconstants
	if type(getConsts) ~= "function" then
		return {}, "debug.getconstants unavailable"
	end
	local ok, consts = pcall(getConsts, fn)
	if not ok or type(consts) ~= "table" then
		return {}, "getconstants failed"
	end
	local results = {}
	for i, v in pairs(consts) do
		results[#results + 1] = {
			index = i,
			value = v,
			type = typeof(v),
		}
	end
	return results
end

function HydroxideBridge.scanScripts(query, maxResults)
	maxResults = maxResults or 50
	query = tostring(query or ""):lower()
	if query == "" then
		return {}, "empty query"
	end
	local results = {}
	local gcFn = getgc or (debug and debug.getgc)
	if type(gcFn) ~= "function" then
		return results, "getgc unavailable"
	end
	for _, v in next, gcFn(true) do
		if #results >= maxResults then
			break
		end
		if typeof(v) == "Instance" and v:IsA("LuaSourceContainer") then
			local ok, src = pcall(function()
				return v.Source
			end)
			if ok and type(src) == "string" and src:lower():find(query, 1, true) then
				local okPath, p = pcall(GetFullPathOfAnInstance, v)
				results[#results + 1] = {
					script = v,
					path = okPath and p or v.Name,
				}
			end
		end
	end
	return results
end

function HydroxideBridge.hookClosure(fn, onCall)
	if type(fn) ~= "function" then
		return nil, "invalid function reference"
	end
	if type(hookFunction) ~= "function" then
		return nil, "hookfunction unavailable"
	end
	local original
	local hooked = hookClone(function(...)
		local okUps, ups = pcall(HydroxideBridge.scanUpvalues, fn)
		if okUps and type(onCall) == "function" then
			pcall(onCall, ups, ...)
		end
		if type(original) == "function" then
			return original(...)
		end
	end)
	local ok, prev = pcall(hookFunction, fn, hooked)
	if not ok or type(prev) ~= "function" then
		return nil, "hook failed"
	end
	original = prev
	local handle = {
		fn = fn,
		active = true,
		unhook = function(self)
			if not self.active then
				return
			end
			self.active = false
			if type(restoreFunction) == "function" then
				pcall(restoreFunction, fn)
			else
				pcall(hookFunction, fn, prev)
			end
		end,
	}
	closureHooks[#closureHooks + 1] = handle
	return handle
end

-- ============================================================
-- Remote Discovery, Spam Engine, Arg Rules & Multi-Select State
-- ============================================================
local function getRemoteInstances()
	local out = {}
	local seen = {}
	local list
	if type(game.QueryDescendants) == "function" then
		local ok, result = pcall(function()
			return game:QueryDescendants("Instance")
		end)
		if ok then
			list = result
		end
	end
	if not list then
		local ok, result = pcall(function()
			return game:GetDescendants()
		end)
		if ok then
			list = result
		end
	end
	for _, v in list or {} do
		if isRemoteInstance(v) and not seen[v] then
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
local lookingAtIdx
local lookingAtArgs
local lookingAtButton
local lookingAtIsClientEvent
local callLocked = false
local multiSelectMode = false

tstate.spamRemote = {
	modes = { "RenderStepped", "PreSimulation", "Heartbeat" },
	modeIndex = 2,
	enabled = false,
	delay = 0,
	elapsed = 0,
}

tstate.spamRemote.refreshControls = function()
	tstate.SpamRemote.Text = "Spam: " .. (tstate.spamRemote.enabled and "ON" or "OFF")
	tstate.SpamRemote.TextColor3 = tstate.spamRemote.enabled and colorSettings.Main.AccentActive or colorSettings.MainButtons.TextColor
	tstate.SpamMode.Text = "Mode: " .. tstate.spamRemote.modes[tstate.spamRemote.modeIndex]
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

tstate.spamRemote.runLookingAt = function()
	if not lookingAt or table.find(BlockList, lookingAt) then
		return false
	end
	local a = lookingAtArgs or { n = 0 }
	local n = a.n or #a
	if matchesArgCondition(lookingAt, "Block", a) then
		return false
	end
	local ok = pcall(function()
		if lookingAtIsClientEvent and isRemoteEvent(lookingAt) then
			if type(firesignal) == "function" then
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

-- ============================================================
-- Tab Switching & Arg Rules UI Refresh
-- ============================================================
local function selectInspectorTab(tabName)
	TabCodePage.Visible = (tabName == "code")
	TabCallsPage.Visible = (tabName == "calls")
	TabScanPage.Visible = (tabName == "scan")

	TabCodeBtn.BackgroundColor3 = (tabName == "code") and colorSettings.MainButtons.ActiveTabColor or colorSettings.MainButtons.BackgroundColor
	TabCallsBtn.BackgroundColor3 = (tabName == "calls") and colorSettings.MainButtons.ActiveTabColor or colorSettings.MainButtons.BackgroundColor
	TabScanBtn.BackgroundColor3 = (tabName == "scan") and colorSettings.MainButtons.ActiveTabColor or colorSettings.MainButtons.BackgroundColor
end

TabCodeBtn.MouseButton1Click:Connect(function()
	selectInspectorTab("code")
end)
TabCallsBtn.MouseButton1Click:Connect(function()
	selectInspectorTab("calls")
end)
TabScanBtn.MouseButton1Click:Connect(function()
	selectInspectorTab("scan")
	fitScanOutput()
end)

local argActionMode = "Block" -- "Block" | "Ignore"
local argMatchMode = "Value"  -- "Value" | "Type"

local function refreshArgRulesList(remote)
	for _, c in ArgRulesScroll:GetChildren() do
		if c:IsA("Frame") or c:IsA("TextButton") then
			c:Destroy()
		end
	end
	if not remote or not remoteArgConditions[remote] then
		ArgRulesScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
		return
	end
	local y = 4
	local byRemote = remoteArgConditions[remote]
	for _, act in ipairs({ "Block", "Ignore" }) do
		local side = byRemote[act] or {}
		for argIdx, bucket in pairs(side) do
			for tName in pairs(bucket.types or {}) do
				local row = makeButton(ArgRulesScroll, "RuleRow", ("[%s] Arg#%d Type:%s (x)"):format(act, argIdx, tostring(tName)), UDim2.new(0, 4, 0, y), UDim2.new(0, 232, 0, 22), 14)
				row.TextSize = 12
				row.MouseButton1Click:Connect(function()
					removeArgCondition(remote, act, argIdx, tName, true)
					refreshArgRulesList(remote)
				end)
				y = y + 26
			end
			for val in pairs(bucket.values or {}) do
				local row = makeButton(ArgRulesScroll, "RuleRow", ("[%s] Arg#%d Val:%s (x)"):format(act, argIdx, tostring(val)), UDim2.new(0, 4, 0, y), UDim2.new(0, 232, 0, 22), 14)
				row.TextSize = 12
				row.MouseButton1Click:Connect(function()
					removeArgCondition(remote, act, argIdx, val, false)
					refreshArgRulesList(remote)
				end)
				y = y + 26
			end
		end
	end
	ArgRulesScroll.CanvasSize = UDim2.new(0, 0, 0, y + 4)
end

ArgActionBtn.MouseButton1Click:Connect(function()
	argActionMode = (argActionMode == "Block") and "Ignore" or "Block"
	ArgActionBtn.Text = "Action: " .. argActionMode
end)

ArgMatchBtn.MouseButton1Click:Connect(function()
	argMatchMode = (argMatchMode == "Value") and "Type" or "Value"
	ArgMatchBtn.Text = "By: " .. argMatchMode
	ArgValueBox.PlaceholderText = (argMatchMode == "Type") and "Type name (string, number, Instance...)" or "Lua value (e.g. \"Kick\", 100, true)"
end)

ArgAddRuleBtn.MouseButton1Click:Connect(function()
	if not lookingAt then
		ButtonEffect(ArgAddRuleBtn, "No remote")
		return
	end
	local argIdx = math.max(1, math.floor(tonumber(ArgIndexBox.Text) or 1))
	local rawVal = tostring(ArgValueBox.Text or "")
	if rawVal:match("^%s*$") then
		ButtonEffect(ArgAddRuleBtn, "Empty input")
		return
	end
	if argMatchMode == "Type" then
		local cleanType = rawVal:match("^%s*(.-)%s*$")
		addArgCondition(lookingAt, argActionMode, argIdx, cleanType, true)
		refreshArgRulesList(lookingAt)
		ButtonEffect(ArgAddRuleBtn, "Added!")
		return
	end
	local parsedValue = rawVal
	local loader = loadstring or load
	if type(loader) == "function" then
		local okFn, fn = pcall(loader, "return " .. rawVal)
		if okFn and type(fn) == "function" then
			local okEval, evalVal = pcall(fn)
			if okEval then
				parsedValue = evalVal
			end
		end
	end
	addArgCondition(lookingAt, argActionMode, argIdx, parsedValue, false)
	refreshArgRulesList(lookingAt)
	ButtonEffect(ArgAddRuleBtn, "Added!")
end)

ArgClearRulesBtn.MouseButton1Click:Connect(function()
	if lookingAt then
		remoteArgConditions[lookingAt] = nil
		refreshArgRulesList(lookingAt)
		ButtonEffect(ArgClearRulesBtn, "Cleared")
	end
end)

-- ============================================================
-- Incoming Hooks (OnClientEvent & OnClientInvoke)
-- ============================================================
local function attachClientLogger(re)
	if clientEventConns[re] then
		return
	end
	clientEventConns[re] = re.OnClientEvent:Connect(function(...)
		if logClientEvents and not table.find(BlockList, re) and not table.find(IgnoreList, re) then
			local args = table.pack(...)
			if not matchesArgCondition(re, "Block", args) and not matchesArgCondition(re, "Ignore", args) then
				addToList(true, re, args, nil, "OnClientEvent", nil)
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
		local ok, results = pcall(function()
			return table.pack(callback(table.unpack(args, 1, args.n or #args)))
		end)
		invoking = false
		if not ok then
			addToList(false, rf, args, { results }, "OnClientInvoke", nil)
			error(results)
		end
		addToList(false, rf, args, results, "OnClientInvoke", nil)
		return table.unpack(results, 1, results.n or #results)
	end
end

local function wrapClientInvoke(rf)
	if wrappedClientInvoke[rf] then
		return
	end
	wrappedClientInvoke[rf] = true
	local current
	if type(getcallbackmember) == "function" then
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
	logClientEvents = on
	if on then
		for _, v in getRemoteInstances() do
			if isRemoteEvent(v) then
				attachClientLogger(v)
			end
		end
		if not descAddedConn then
			descAddedConn = game.DescendantAdded:Connect(function(o)
				if logClientEvents and isRemoteEvent(o) then
					attachClientLogger(o)
				end
			end)
			table.insert(connections, descAddedConn)
		end
	else
		for remote, c in clientEventConns do
			pcall(function()
				c:Disconnect()
			end)
			clientEventConns[remote] = nil
		end
	end
end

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

-- ============================================================
-- Remote List Layout, Multi-Select, Calls & Logging
-- ============================================================
local function isRemoteSelected(idx)
	return table.find(selectedRemotes, idx) ~= nil
end

local function refreshRemoteButtonVisual(idx)
	local numLabel = remoteButtons[idx]
	local btn = numLabel and numLabel.Parent
	if not btn or not btn.Parent then
		return
	end
	local remote = remotes[idx]
	local nameLabel = btn:FindFirstChild("RemoteName")
	local isSel = isRemoteSelected(idx)
	btn.BackgroundColor3 = isSel and colorSettings.RemoteButtons.SelectedBackground or colorSettings.RemoteButtons.BackgroundColor
	if nameLabel and remote then
		if table.find(BlockList, remote) then
			nameLabel.TextColor3 = colorSettings.Main.AccentWarn
		elseif table.find(IgnoreList, remote) then
			nameLabel.TextColor3 = colorSettings.Main.ScrollBarImageColor
		else
			nameLabel.TextColor3 = colorSettings.RemoteButtons.TextColor
		end
	end
end

local function relayoutRemoteButtons()
	local filter = tostring(ListSearchBox.Text or ""):lower()
	local y = 6
	local visibleCount = 0
	for idx, remote in ipairs(remotes) do
		local numLabel = remoteButtons[idx]
		local btn = numLabel and numLabel.Parent
		if btn and btn.Parent and remote then
			local rName = tostring(remote.Name or "")
			local matches = (filter == "") or rName:lower():find(filter, 1, true) ~= nil
			btn.Visible = matches
			if matches then
				btn.Position = UDim2.new(0, 12, 0, y)
				y = y + 34
				visibleCount = visibleCount + 1
				refreshRemoteButtonVisual(idx)
			end
		end
	end
	local minCanvas = RemoteScrollFrame.AbsoluteSize.Y > 0 and RemoteScrollFrame.AbsoluteSize.Y or 290
	RemoteScrollFrame.CanvasSize = UDim2.new(0, 0, 0, math.max(y + 6, minCanvas))
	return visibleCount
end

ListSearchBox:GetPropertyChangedSignal("Text"):Connect(function()
	relayoutRemoteButtons()
end)

MultiToggleBtn.MouseButton1Click:Connect(function()
	multiSelectMode = not multiSelectMode
	MultiToggleBtn.Text = multiSelectMode and "Multi: ON" or "Multi: OFF"
	MultiToggleBtn.BackgroundColor3 = multiSelectMode and colorSettings.MainButtons.ActiveTabColor or colorSettings.MainButtons.BackgroundColor
	BulkBar.Visible = multiSelectMode
	if multiSelectMode then
		RemoteScrollFrame.Position = UDim2.new(0, 0, 0, 56)
		RemoteScrollFrame.Size = UDim2.new(0, 224, 0, 262)
	else
		selectedRemotes = {}
		tstate.selectedRemotes = selectedRemotes
		RemoteScrollFrame.Position = UDim2.new(0, 0, 0, 28)
		RemoteScrollFrame.Size = UDim2.new(0, 224, 0, 290)
	end
	relayoutRemoteButtons()
end)

BulkSelectAllBtn.MouseButton1Click:Connect(function()
	selectedRemotes = {}
	for idx, remote in ipairs(remotes) do
		local numLabel = remoteButtons[idx]
		local btn = numLabel and numLabel.Parent
		if remote and btn and btn.Visible then
			selectedRemotes[#selectedRemotes + 1] = idx
		end
	end
	tstate.selectedRemotes = selectedRemotes
	relayoutRemoteButtons()
end)

BulkBlockBtn.MouseButton1Click:Connect(function()
	for _, idx in ipairs(selectedRemotes) do
		local r = remotes[idx]
		if r and not table.find(BlockList, r) then
			table.insert(BlockList, r)
		end
	end
	if #selectedRemotes > 0 then
		refreshBlockNamecall()
	end
	relayoutRemoteButtons()
	ButtonEffect(BulkBlockBtn, "Done")
end)

BulkIgnoreBtn.MouseButton1Click:Connect(function()
	for _, idx in ipairs(selectedRemotes) do
		local r = remotes[idx]
		if r and not table.find(IgnoreList, r) then
			table.insert(IgnoreList, r)
		end
	end
	relayoutRemoteButtons()
	ButtonEffect(BulkIgnoreBtn, "Done")
end)

BulkClearBtn.MouseButton1Click:Connect(function()
	local toRemove = {}
	for _, idx in ipairs(selectedRemotes) do
		toRemove[idx] = true
	end
	for idx in pairs(toRemove) do
		local numLabel = remoteButtons[idx]
		local btn = numLabel and numLabel.Parent
		if btn then
			btn:Destroy()
		end
		remotes[idx] = nil
		remoteArgs[idx] = nil
		remoteButtons[idx] = nil
		remoteScripts[idx] = nil
		remoteFuncs[idx] = nil
		remoteLogs[idx] = nil
	end
	selectedRemotes = {}
	tstate.selectedRemotes = selectedRemotes
	relayoutRemoteButtons()
	ButtonEffect(BulkClearBtn, "Removed")
end)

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
	selectInspectorTab("calls")
	for _, c in CallsScroll:GetChildren() do
		if c:IsA("TextButton") and c ~= CallButton then
			c:Destroy()
		end
	end
	local list = remoteLogs[idx] or {}
	local offset = 6
	for i, data in ipairs(list) do
		local btn = CallButton:Clone()
		btn.Name = "CallItem"
		btn.Parent = CallsScroll
		btn.Visible = true
		btn.Position = UDim2.new(0, 6, 0, offset)
		btn.Text = ("Call #%d [%s]"):format(i, callTypeLabel(data))
		btn.MouseButton1Click:Connect(function()
			InfoHeaderText.Text = "Info: " .. tostring(remote.Name) .. " #" .. i
			lookingAt = remote
			lookingAtIdx = idx
			lookingAtArgs = data.args
			lookingAtIsClientEvent = data.isClientEvent
			lookingAtButton = button.Number
			callLocked = true
			updateCodeDisplay(remote, data.args, data.isClientEvent, data.callType)
			refreshArgRulesList(remote)
			selectInspectorTab("code")
		end)
		offset = offset + 28
	end
	CallsScroll.CanvasSize = UDim2.new(0, 0, 0, math.max(offset + 6, 250))
end

RemoteScrollFrame.ChildAdded:Connect(function(child)
	if not child:IsA("TextButton") then
		return
	end
	local idx = child:GetAttribute("SpectreRemoteIndex")
	if not idx then
		return
	end
	local remote = remotes[idx]
	if not remote then
		return
	end
	local connection = child.MouseButton1Click:Connect(function()
		if multiSelectMode then
			local pos = table.find(selectedRemotes, idx)
			if pos then
				table.remove(selectedRemotes, pos)
			else
				table.insert(selectedRemotes, idx)
			end
			refreshRemoteButtonVisual(idx)
			return
		end
		InfoHeaderText.Text = "Info: " .. tostring(remote.Name)
		mainFrame.Size = UDim2.new(0, 766, 0, 356)
		OpenInfoFrame.Text = "<"
		InfoFrame.Visible = true
		local list = remoteLogs[idx]
		local last = list and list[#list] or nil
		lookingAt = remote
		lookingAtIdx = idx
		lookingAtArgs = last and last.args or remoteArgs[idx]
		lookingAtIsClientEvent = last and last.isClientEvent or false
		lookingAtButton = child.Number
		callLocked = false
		updateCodeDisplay(remote, lookingAtArgs, lookingAtIsClientEvent, last and last.callType or nil)
		refreshArgRulesList(remote)
		if table.find(BlockList, remote) then
			BlockRemote.Text = "Unblock Remote"
			BlockRemote.TextColor3 = colorSettings.Main.AccentWarn
		else
			BlockRemote.Text = "Block Remote"
			BlockRemote.TextColor3 = colorSettings.MainButtons.TextColor
		end
		if table.find(IgnoreList, remote) then
			IgnoreRemote.Text = "Unignore Remote"
			IgnoreRemote.TextColor3 = colorSettings.Main.ScrollBarImageColor
		else
			IgnoreRemote.Text = "Ignore Remote"
			IgnoreRemote.TextColor3 = colorSettings.MainButtons.TextColor
		end
	end)
	table.insert(connections, connection)
	local expand = child:FindFirstChild("Expand")
	if expand then
		expand.MouseButton1Click:Connect(function()
			mainFrame.Size = UDim2.new(0, 766, 0, 356)
			OpenInfoFrame.Text = "<"
			InfoFrame.Visible = true
			lookingAt = remote
			lookingAtIdx = idx
			refreshArgRulesList(remote)
			showCallsForRemote(remote, idx, child)
		end)
	end
end)

local function FindRemote(remote, args)
	local get_identity = (syn and syn.get_thread_identity) or getidentity or getthreadidentity or function()
		return 2
	end
	local set_identity = (syn and syn.set_thread_identity) or setidentity or setthreadidentity or function()
	end
	local currentIdentity = get_identity()
	set_identity(7)
	local foundIndex = nil
	if table.find(unstacked, remote) then
		for index, value in remotes do
			if value == remote and remoteArgs[index] == args then
				foundIndex = index
				break
			end
		end
	else
		foundIndex = table.find(remotes, remote)
	end
	set_identity(currentIdentity)
	return foundIndex
end

function addToList(event, remote, argsPack, results, callType, callerFunc)
	local get_identity = (syn and syn.get_thread_identity) or getidentity or getthreadidentity or function()
		return 2
	end
	local set_identity = (syn and syn.set_thread_identity) or setidentity or setthreadidentity or function()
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
		if isSynapse() and type(getcallingscript) == "function" then
			local okScript, s = pcall(getcallingscript)
			if okScript then
				scriptRef = s
			end
		end
		remoteScripts[newIdx] = scriptRef or rawget(getfenv(0), "script")
		remoteFuncs[newIdx] = callerFunc
		remoteLogs[newIdx] = { { args = args, results = results, isClientEvent = isClientEvent, callType = callType } }
		rButton:SetAttribute("SpectreRemoteIndex", newIdx)
		rButton.Parent = RemoteScrollFrame
		rButton.Visible = true
		local numberTextsize = MeasureText(rButton.Number.Text, rButton.Number.TextSize, rButton.Number.Font)
		rButton.RemoteName.Position = UDim2.new(0, numberTextsize.X + 10, 0, 0)
		if name then
			rButton.RemoteName.Text = name
		end
		if not event then
			rButton.RemoteIcon.Image = functionImage
		end
		relayoutRemoteButtons()
	else
		local list = remoteLogs[i]
		if not list then
			list = {}
			remoteLogs[i] = list
		end
		table.insert(list, { args = args, results = results, isClientEvent = isClientEvent, callType = callType })
		if type(callerFunc) == "function" and not remoteFuncs[i] then
			remoteFuncs[i] = callerFunc
		end
		remoteButtons[i].Text = tostring(#list)
		local numberTextsize = MeasureText(remoteButtons[i].Text, remoteButtons[i].TextSize, remoteButtons[i].Font)
		if remoteButtons[i].Parent then
			remoteButtons[i].Parent.RemoteName.Position = UDim2.new(0, numberTextsize.X + 10, 0, 0)
			remoteButtons[i].Parent.RemoteName.Size = UDim2.new(0, math.max(24, 152 - numberTextsize.X), 0, 28)
		end
		remoteArgs[i] = args
		if not callLocked and lookingAt and lookingAt == remote and lookingAtButton == remoteButtons[i] and InfoFrame.Visible and TabCodePage.Visible then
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

-- ============================================================
-- Action Buttons: Code, Hex, Execute, Script, Block/Ignore, Spam
-- ============================================================
CopyCode.MouseButton1Click:Connect(function()
	if not lookingAt then
		return
	end
	if type(setclipboard) == "function" then
		setclipboard(Code.Text)
	end
	ButtonEffect(CopyCode)
end)

HexViewBtn.MouseButton1Click:Connect(function()
	hexViewEnabled = not hexViewEnabled
	HexViewBtn.Text = hexViewEnabled and "Hex View: ON" or "Hex View: OFF"
	HexViewBtn.TextColor3 = hexViewEnabled and colorSettings.Main.AccentActive or colorSettings.MainButtons.TextColor
	if lookingAt then
		updateCodeDisplay(lookingAt, lookingAtArgs, lookingAtIsClientEvent, nil)
	end
end)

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
	if matchesArgCondition(lookingAt, "Block", a) then
		ButtonEffect(RunCode, "Arg Blocked")
		return
	end
	if lookingAtIsClientEvent and isRemoteEvent(lookingAt) then
		if type(firesignal) == "function" then
			firesignal(lookingAt.OnClientEvent, table.unpack(a, 1, n))
			ButtonEffect(RunCode, "Fired!")
		end
	else
		if isA(lookingAt, "RemoteFunction") then
			lookingAt:InvokeServer(table.unpack(a, 1, n))
			ButtonEffect(RunCode, "Invoked!")
		elseif isRemoteEvent(lookingAt) then
			lookingAt:FireServer(table.unpack(a, 1, n))
			ButtonEffect(RunCode, "Fired!")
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

local function resolveLookingAtIndex()
	if not lookingAt then
		return nil
	end
	if lookingAtIdx and remotes[lookingAtIdx] == lookingAt then
		return lookingAtIdx
	end
	if table.find(unstacked, lookingAt) then
		for i, v in remotes do
			if v == lookingAt and remoteArgs[i] == lookingAtArgs then
				return i
			end
		end
	end
	return table.find(remotes, lookingAt)
end

CopyScriptPath.MouseButton1Click:Connect(function()
	local remoteIdx = resolveLookingAtIndex()
	if remoteIdx and lookingAt then
		local scriptRef = remoteScripts[remoteIdx]
		if scriptRef then
			local ok = pcall(function()
				if type(setclipboard) == "function" then
					setclipboard(GetFullPathOfAnInstance(scriptRef))
				end
			end)
			ButtonEffect(CopyScriptPath, ok and "Copied!" or "Path error")
		else
			ButtonEffect(CopyScriptPath, "Script unavailable")
		end
	end
end)

local decompiling = false
CopyDecompiled.MouseButton1Click:Connect(function()
	local remoteIdx = resolveLookingAtIndex()
	if not isSynapse() or type(decompile) ~= "function" then
		ButtonEffect(CopyDecompiled, "No decompiler")
		return
	end
	if not decompiling and remoteIdx and lookingAt then
		local scr = remoteScripts[remoteIdx]
		if not scr then
			ButtonEffect(CopyDecompiled, "No script")
			return
		end
		decompiling = true
		local success = {
			pcall(function()
				local src = decompile(scr)
				if type(setclipboard) == "function" then
					setclipboard(tostring(src or ""))
				end
			end),
		}
		decompiling = false
		if success[1] then
			ButtonEffect(CopyDecompiled, "Copied!")
		else
			warn(success[2], success[3])
			ButtonEffect(CopyDecompiled, "Error (F9)")
		end
	end
end)

BlockRemote.MouseButton1Click:Connect(function()
	if not lookingAt then
		return
	end
	local idx = table.find(BlockList, lookingAt)
	if not idx then
		table.insert(BlockList, lookingAt)
		if not refreshBlockNamecall() then
			table.remove(BlockList, #BlockList)
			ButtonEffect(BlockRemote, "No __namecall")
			return
		end
		BlockRemote.Text = "Unblock Remote"
		BlockRemote.TextColor3 = colorSettings.Main.AccentWarn
	else
		table.remove(BlockList, idx)
		refreshBlockNamecall()
		BlockRemote.Text = "Block Remote"
		BlockRemote.TextColor3 = colorSettings.MainButtons.TextColor
	end
	relayoutRemoteButtons()
end)

IgnoreRemote.MouseButton1Click:Connect(function()
	if not lookingAt then
		return
	end
	local idx = table.find(IgnoreList, lookingAt)
	if not idx then
		table.insert(IgnoreList, lookingAt)
		IgnoreRemote.Text = "Unignore Remote"
		IgnoreRemote.TextColor3 = colorSettings.Main.ScrollBarImageColor
	else
		table.remove(IgnoreList, idx)
		IgnoreRemote.Text = "Ignore Remote"
		IgnoreRemote.TextColor3 = colorSettings.MainButtons.TextColor
	end
	relayoutRemoteButtons()
end)

WhileLoop.MouseButton1Click:Connect(function()
	if not lookingAt then
		return
	end
	if type(setclipboard) == "function" then
		setclipboard("while task.wait() do\n\t" .. Code.Text:gsub("\n", "\n\t") .. "\nend")
	end
	ButtonEffect(WhileLoop)
end)

Clear.MouseButton1Click:Connect(function()
	for _, v in RemoteScrollFrame:GetChildren() do
		if v:IsA("TextButton") and v ~= RemoteButton then
			v:Destroy()
		end
	end
	remotes = {}
	remoteArgs = {}
	remoteButtons = {}
	remoteScripts = {}
	remoteFuncs = {}
	remoteLogs = {}
	IgnoreList = {}
	BlockList = {}
	selectedRemotes = {}
	remoteArgConditions = {}
	lookingAt = nil
	lookingAtIdx = nil
	lookingAtArgs = nil
	lookingAtButton = nil
	callLocked = false
	tstate.namecallLoggingRequired = tstate.directColonSupported ~= true
	refreshBlockNamecall()
	unstacked = {}
	syncTurtleStateCollections()
	refreshArgRulesList(nil)
	relayoutRemoteButtons()
	ButtonEffect(Clear, "Cleared!")
end)

DoNotStack.MouseButton1Click:Connect(function()
	if not lookingAt then
		return
	end
	local isUnstacked = table.find(unstacked, lookingAt)
	if isUnstacked then
		table.remove(unstacked, isUnstacked)
		DoNotStack.Text = "Unstack New Args"
		DoNotStack.TextColor3 = colorSettings.MainButtons.TextColor
	else
		table.insert(unstacked, lookingAt)
		DoNotStack.Text = "Stack Remote"
		DoNotStack.TextColor3 = colorSettings.Main.AccentWarn
	end
end)

local pathModeList = { "dot", "wait", "find" }
ClientEventToggle.MouseButton1Click:Connect(function()
	if logClientEvents then
		disableIncomingHooks()
		ClientEventToggle.Text = "Log Incoming: OFF"
		ClientEventToggle.TextColor3 = colorSettings.MainButtons.TextColor
	else
		enableIncomingHooks()
		ClientEventToggle.Text = "Log Incoming: ON"
		ClientEventToggle.TextColor3 = colorSettings.Main.AccentActive
	end
end)

PathModeBtn.MouseButton1Click:Connect(function()
	local idx = table.find(pathModeList, pathMode) or 1
	idx = idx % (#pathModeList) + 1
	pathMode = pathModeList[idx]
	if pathMode == "dot" then
		PathModeBtn.Text = "Path: ."
	elseif pathMode == "wait" then
		PathModeBtn.Text = "Path: WaitForChild"
	else
		PathModeBtn.Text = "Path: FindFirstChild"
	end
	if lookingAt then
		updateCodeDisplay(lookingAt, lookingAtArgs, lookingAtIsClientEvent, nil)
	end
end)

-- ============================================================
-- Tab 3 Handlers: ClosureSpy, Upvalues, Constants, Scripts
-- ============================================================
local activeClosureHandle = nil

ScanUpvaluesBtn.MouseButton1Click:Connect(function()
	local idx = resolveLookingAtIndex()
	local fn = idx and remoteFuncs[idx]
	if type(fn) ~= "function" then
		setScanOutput("-- No caller closure captured for this remote.\n-- Fire the remote in-game first, then try again.")
		return
	end
	local ups, err = HydroxideBridge.scanUpvalues(fn)
	if err then
		setScanOutput("-- ScanUpvalues error: " .. tostring(err))
		return
	end
	local lines = { ("-- Upvalues (%d)"):format(#ups), "" }
	for i, up in ipairs(ups) do
		lines[#lines + 1] = ("[%d] %s (%s) = %s"):format(i, tostring(up.name), tostring(up.type), tostring(up.value))
	end
	setScanOutput(table.concat(lines, "\n"))
end)

ScanConstantsBtn.MouseButton1Click:Connect(function()
	local idx = resolveLookingAtIndex()
	local fn = idx and remoteFuncs[idx]
	if type(fn) ~= "function" then
		setScanOutput("-- No caller closure captured for this remote.")
		return
	end
	local consts, err = HydroxideBridge.scanConstants(fn)
	if err then
		setScanOutput("-- ScanConstants error: " .. tostring(err))
		return
	end
	local lines = { ("-- Constants (%d)"):format(#consts), "" }
	for _, c in ipairs(consts) do
		lines[#lines + 1] = ("[%s] (%s) = %s"):format(tostring(c.index), tostring(c.type), tostring(c.value))
	end
	setScanOutput(table.concat(lines, "\n"))
end)

SpyClosureBtn.MouseButton1Click:Connect(function()
	if activeClosureHandle and activeClosureHandle.active then
		activeClosureHandle:unhook()
		activeClosureHandle = nil
		SpyClosureBtn.Text = "Spy Closure: OFF"
		SpyClosureBtn.TextColor3 = colorSettings.MainButtons.TextColor
		setScanOutput("-- Closure hook removed.")
		return
	end
	local idx = resolveLookingAtIndex()
	local fn = idx and remoteFuncs[idx]
	if type(fn) ~= "function" then
		setScanOutput("-- No caller closure captured for this remote.")
		return
	end
	local handle, err = HydroxideBridge.hookClosure(fn, function(ups)
		if not TabScanPage.Visible then
			return
		end
		local lines = { "-- Closure Invoked — Upvalues Snapshot:", "" }
		for i, up in ipairs(ups) do
			lines[#lines + 1] = ("[%d] %s (%s) = %s"):format(i, tostring(up.name), tostring(up.type), tostring(up.value))
		end
		setScanOutput(table.concat(lines, "\n"))
	end)
	if not handle then
		setScanOutput("-- Hook failed: " .. tostring(err))
		return
	end
	activeClosureHandle = handle
	SpyClosureBtn.Text = "Spy Closure: ON"
	SpyClosureBtn.TextColor3 = colorSettings.Main.AccentActive
	setScanOutput("-- Closure hooked. Trigger the remote/function in-game to inspect upvalues.")
end)

ScanScriptsBtn.MouseButton1Click:Connect(function()
	local q = tostring(ScriptQueryBox.Text or "")
	local matches, err = HydroxideBridge.scanScripts(q, 60)
	if err then
		setScanOutput("-- Script scan: " .. tostring(err))
		return
	end
	local lines = { ("-- Matching scripts for %q (%d):"):format(q, #matches), "" }
	for i, item in ipairs(matches) do
		lines[#lines + 1] = ("[%d] %s"):format(i, tostring(item.path))
	end
	setScanOutput(table.concat(lines, "\n"))
end)

-- ============================================================
-- Remote Browser & Runner
-- ============================================================
local browsedButtonOffset = 6
local browseRemotes = {}
local browseSelRemote
local browseLoop = false
local browseLoopToken = 0

local function parseArgsText(txt)
	txt = tostring(txt or ""):match("^%s*(.-)%s*$") or ""
	if txt == "" then
		return table.pack()
	end
	local loader = loadstring or load
	if type(loader) == "function" then
		local ok, fn = pcall(loader, "return " .. txt)
		if ok and type(fn) == "function" then
			local ok2, r1, r2, r3, r4, r5 = pcall(fn)
			if ok2 then
				return table.pack(r1, r2, r3, r4, r5)
			end
		end
	end
	return table.pack(txt)
end

local function fireRemoteNow(r, argsPack)
	if not r or table.find(BlockList, r) then
		return
	end
	local a = argsPack or table.pack()
	local n = a.n or #a
	if matchesArgCondition(r, "Block", a) then
		return
	end
	if isA(r, "RemoteEvent") or isA(r, "UnreliableRemoteEvent") then
		r:FireServer(table.unpack(a, 1, n))
	elseif isA(r, "RemoteFunction") then
		r:InvokeServer(table.unpack(a, 1, n))
	end
end

local function openBrowseRunner(r)
	browseSelRemote = r
	if not r then
		return
	end
	BrowseExecFrame.Visible = true
	BrowseExecTitle.Text = "Exec: " .. tostring(r.Name or "Remote")
end

local function refreshBrowserList(filter)
	for _, child in RemoteBrowserFrame:GetChildren() do
		if child:IsA("TextButton") and child ~= RemoteButton2 then
			child:Destroy()
		end
	end
	browsedButtonOffset = 6
	filter = tostring(filter or ""):lower()
	for _, r in ipairs(browseRemotes) do
		local name = tostring(r.Name or "")
		if filter == "" or name:lower():find(filter, 1, true) then
			local btn = RemoteButton2:Clone()
			btn.Parent = RemoteBrowserFrame
			btn.Visible = true
			btn.Position = UDim2.new(0, 14, 0, browsedButtonOffset)
			if isA(r, "RemoteEvent") or isA(r, "UnreliableRemoteEvent") then
				btn.RemoteIcon2.Image = eventImage
			else
				btn.RemoteIcon2.Image = functionImage
			end
			btn.RemoteName2.Text = name
			btn.MouseButton1Click:Connect(function()
				openBrowseRunner(r)
			end)
			browsedButtonOffset = browsedButtonOffset + 32
		end
	end
	RemoteBrowserFrame.CanvasSize = UDim2.new(0, 0, 0, math.max(browsedButtonOffset + 6, 260))
end

BrowserSearch:GetPropertyChangedSignal("Text"):Connect(function()
	if BrowserHeader.Visible then
		refreshBrowserList(BrowserSearch.Text)
	end
end)

CloseInfoFrame2.MouseButton1Click:Connect(function()
	BrowserHeader.Visible = false
end)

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
		BrowseExecLoop.TextColor3 = colorSettings.Main.AccentActive
		local argsPack = parseArgsText(BrowseExecArgsBox.Text)
		local times = math.max(1, tonumber(BrowseExecTimesBox.Text) or 1)
		task.spawn(function()
			while browseLoop and token == browseLoopToken and tstate.enabled do
				for _ = 1, times do
					fireRemoteNow(r, argsPack)
				end
				task.wait()
			end
		end)
	else
		browseLoop = false
		browseLoopToken = browseLoopToken + 1
		BrowseExecLoop.Text = "Loop: OFF"
		BrowseExecLoop.TextColor3 = colorSettings.MainButtons.TextColor
	end
end)

BrowseExecRun.MouseButton1Click:Connect(function()
	local r = browseSelRemote
	if not r then
		return
	end
	local argsPack = parseArgsText(BrowseExecArgsBox.Text)
	local times = math.max(1, tonumber(BrowseExecTimesBox.Text) or 1)
	for _ = 1, times do
		fireRemoteNow(r, argsPack)
	end
	ButtonEffect(BrowseExecRun, "Sent!")
end)

ImageButton.MouseButton1Click:Connect(function()
	BrowserHeader.Visible = not BrowserHeader.Visible
	if not BrowserHeader.Visible then
		return
	end
	browseRemotes = getRemoteInstances()
	refreshBrowserList(BrowserSearch.Text)
end)

-- ============================================================
-- Window Controls, Keybind & Outbound Hook Installation
-- ============================================================
CloseInfoFrame.MouseButton1Click:Connect(function()
	InfoFrame.Visible = false
	OpenInfoFrame.Text = ">"
	mainFrame.Size = UDim2.new(0, 224, 0, LeftBody.Visible and 356 or 28)
end)

OpenInfoFrame.MouseButton1Click:Connect(function()
	if not LeftBody.Visible then
		LeftBody.Visible = true
		Minimize.Text = "_"
	end
	if not InfoFrame.Visible then
		mainFrame.Size = UDim2.new(0, 766, 0, 356)
		OpenInfoFrame.Text = "<"
		InfoFrame.Visible = true
	else
		mainFrame.Size = UDim2.new(0, 224, 0, 356)
		OpenInfoFrame.Text = ">"
		InfoFrame.Visible = false
	end
end)

Minimize.MouseButton1Click:Connect(function()
	if LeftBody.Visible then
		LeftBody.Visible = false
		InfoFrame.Visible = false
		OpenInfoFrame.Text = ">"
		Minimize.Text = "+"
		mainFrame.Size = UDim2.new(0, 224, 0, 28)
	else
		LeftBody.Visible = true
		Minimize.Text = "_"
		mainFrame.Size = UDim2.new(0, InfoFrame.Visible and 766 or 224, 0, 356)
	end
end)

CloseSpectre.MouseButton1Click:Connect(function()
	if tstate and type(tstate.cleanup) == "function" then
		tstate.cleanup()
	end
end)

table.insert(connections, mouse.KeyDown:Connect(function(key)
	if type(key) == "string" and key:lower() == tostring(settings.Keybind or "p"):lower() then
		SpectreGUI.Enabled = not SpectreGUI.Enabled
	end
end))

if tstate.directColonSupported == nil then
	tstate.directColonSupported = probeDirectNamecall()
end
tstate.namecallLoggingRequired = tstate.directColonSupported ~= true

if not directHookState.fireServer and type(hookFunction) == "function" and type(baseFireServer) == "function" then
	local oldFireServer
	local hookedFireServer = hookClone(function(self, ...)
		if tstate.enabled and typeof(self) == "Instance" and isRemoteEvent(self) and not safeCheckCaller() then
			local args = table.pack(...)
			if table.find(BlockList, self) or matchesArgCondition(self, "Block", args) then
				return
			end
			local callerFunc = resolveCallerFunction()
			local results = table.pack(oldFireServer(self, ...))
			if tstate.handler then
				task.spawn(function()
					pcall(tstate.handler, self, "fireserver", args, results, callerFunc)
				end)
			end
			return table.unpack(results, 1, results.n)
		end
		return oldFireServer(self, ...)
	end)
	local ok, previous = pcall(hookFunction, baseFireServer, hookedFireServer)
	if ok and type(previous) == "function" then
		oldFireServer = previous
		tstate.oldFireServer = tstate.oldFireServer or previous
		directHookState.fireServer = true
	end
end

if not directHookState.unreliableFireServer and type(hookFunction) == "function" and type(baseUnreliableFireServer) == "function" then
	local oldUnreliableFireServer
	local hookedUnreliableFireServer = hookClone(function(self, ...)
		if tstate.enabled and typeof(self) == "Instance" and isRemoteEvent(self) and not safeCheckCaller() then
			local args = table.pack(...)
			if table.find(BlockList, self) or matchesArgCondition(self, "Block", args) then
				return
			end
			local callerFunc = resolveCallerFunction()
			local results = table.pack(oldUnreliableFireServer(self, ...))
			if tstate.handler then
				task.spawn(function()
					pcall(tstate.handler, self, "fireserver", args, results, callerFunc)
				end)
			end
			return table.unpack(results, 1, results.n)
		end
		return oldUnreliableFireServer(self, ...)
	end)
	local ok, previous = pcall(hookFunction, baseUnreliableFireServer, hookedUnreliableFireServer)
	if ok and type(previous) == "function" then
		oldUnreliableFireServer = previous
		tstate.oldUnreliableFireServer = tstate.oldUnreliableFireServer or previous
		directHookState.unreliableFireServer = true
	end
end

if not directHookState.invokeServer and type(hookFunction) == "function" and type(baseInvokeServer) == "function" then
	local oldInvokeServer
	local hookedInvokeServer = hookClone(function(self, ...)
		if tstate.enabled and typeof(self) == "Instance" and isA(self, "RemoteFunction") and not safeCheckCaller() then
			local args = table.pack(...)
			if table.find(BlockList, self) or matchesArgCondition(self, "Block", args) then
				return nil
			end
			local callerFunc = resolveCallerFunction()
			local results = table.pack(oldInvokeServer(self, ...))
			if tstate.handler then
				task.spawn(function()
					pcall(tstate.handler, self, "invokeserver", args, results, callerFunc)
				end)
			end
			return table.unpack(results, 1, results.n)
		end
		return oldInvokeServer(self, ...)
	end)
	local ok, previous = pcall(hookFunction, baseInvokeServer, hookedInvokeServer)
	if ok and type(previous) == "function" then
		oldInvokeServer = previous
		tstate.oldInvokeServer = tstate.oldInvokeServer or previous
		directHookState.invokeServer = true
	end
end

tstate.handler = function(self, method, args, results, callerFunc)
	if matchesArgCondition(self, "Ignore", args) then
		return
	end
	if method == "fireserver" and isRemoteEvent(self) then
		if not table.find(BlockList, self) and not table.find(IgnoreList, self) then
			addToList(true, self, args, results, "FireServer", callerFunc)
		end
	elseif method == "invokeserver" and isA(self, "RemoteFunction") then
		if not table.find(BlockList, self) and not table.find(IgnoreList, self) then
			addToList(false, self, args, results, "InvokeServer", callerFunc)
		end
	end
end

refreshBlockNamecall()
local function installSpectreMCP()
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

	local activity = type(tstate.mcpActivity) == "table" and tstate.mcpActivity or {}
	tstate.mcpActivity = activity

	local function record(action, detail)
		activity[#activity + 1] = {
			t = os.time and os.time() or nil,
			action = tostring(action or "activity"),
			detail = tostring(detail or ""),
			actor = tostring(options.actor or ""),
		}
		while #activity > 50 do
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
		if not isRemoteInstance(remote) then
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
			hasClosure = index and type(remoteFuncs[index]) == "function" or false,
			scriptPath = scriptPath,
		}
	end

	local function resolveRemote(ref)
		if isRemoteInstance(ref) then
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
		for index, remote in pairs(remotes) do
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
		if table.find(BlockList, remote) or matchesArgCondition(remote, "Block", argsPack) then
			return false, "remote or argument is blocked"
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
			else
				local call = (callType == "InvokeServer" and ":InvokeServer") or ":FireServer"
				if callType == nil and isA(remote, "RemoteFunction") then
					call = ":InvokeServer"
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

	bridge.name = "Spectre MCP Bridge"
	bridge.version = 1
	bridge.kind = "spectre-spy"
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
		"argRule",
		"scanUpvalues",
		"scanConstants",
		"scanScripts",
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
			record("options", "updated")
		end
		return {
			allowUIAccess = options.allowUIAccess == true,
			actor = options.actor,
			maxPreviewDepth = options.maxPreviewDepth,
			maxPreviewItems = options.maxPreviewItems,
		}
	end

	bridge.snapshot = function()
		local totalCalls = 0
		for _, logs in pairs(remoteLogs) do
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
		for index, remote in pairs(remotes) do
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
		times = math.clamp(math.floor(tonumber(times) or 1), 1, 1000)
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
		times = math.clamp(math.floor(tonumber(times) or 1), 1, 1000)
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
		relayoutRemoteButtons()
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

	bridge.argRule = function(ref, action, argIndex, valueOrType, byType)
		local remote, index, err = resolveRemote(ref)
		if not remote then
			return { ok = false, error = err or "remote not found" }
		end
		addArgCondition(remote, action, argIndex, valueOrType, byType == true)
		if lookingAt == remote then
			refreshArgRulesList(remote)
		end
		record("argRule", tostring(index or remote.Name))
		return { ok = true, remote = describeRemote(remote, index) }
	end

	bridge.scanUpvalues = function(ref)
		local remote, index, err = resolveRemote(ref)
		if not remote then
			return { ok = false, error = err or "remote not found" }
		end
		local fn = index and remoteFuncs[index]
		local ups, upErr = HydroxideBridge.scanUpvalues(fn)
		if upErr then
			return { ok = false, error = upErr }
		end
		local out = {}
		for i, up in ipairs(ups) do
			out[i] = { name = up.name, type = up.type, value = previewValue(up.value, 0, {}) }
		end
		return { ok = true, upvalues = out }
	end

	bridge.scanConstants = function(ref)
		local remote, index, err = resolveRemote(ref)
		if not remote then
			return { ok = false, error = err or "remote not found" }
		end
		local fn = index and remoteFuncs[index]
		local consts, cErr = HydroxideBridge.scanConstants(fn)
		if cErr then
			return { ok = false, error = cErr }
		end
		local out = {}
		for i, c in ipairs(consts) do
			out[i] = { index = c.index, type = c.type, value = previewValue(c.value, 0, {}) }
		end
		return { ok = true, constants = out }
	end

	bridge.scanScripts = function(query, limit)
		local matches, sErr = HydroxideBridge.scanScripts(query, limit)
		if sErr then
			return { ok = false, error = sErr }
		end
		local out = {}
		for i, m in ipairs(matches) do
			out[i] = { path = m.path, name = m.script and m.script.Name or nil }
		end
		return { ok = true, matches = out }
	end

	bridge.incoming = function(enabled)
		if enabled ~= nil then
			if enabled == true then
				enableIncomingHooks()
				ClientEventToggle.Text = "Log Incoming: ON"
				ClientEventToggle.TextColor3 = colorSettings.Main.AccentActive
			else
				disableIncomingHooks()
				ClientEventToggle.Text = "Log Incoming: OFF"
				ClientEventToggle.TextColor3 = colorSettings.MainButtons.TextColor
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
			if lookingAt then
				updateCodeDisplay(lookingAt, lookingAtArgs, lookingAtIsClientEvent, nil)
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
		remotes = {}
		remoteArgs = {}
		remoteButtons = {}
		remoteScripts = {}
		remoteFuncs = {}
		remoteLogs = {}
		IgnoreList = {}
		BlockList = {}
		selectedRemotes = {}
		remoteArgConditions = {}
		tstate.namecallLoggingRequired = tstate.directColonSupported ~= true
		refreshBlockNamecall()
		unstacked = {}
		lookingAt = nil
		lookingAtIdx = nil
		lookingAtArgs = nil
		lookingAtButton = nil
		callLocked = false
		relayoutRemoteButtons()
		refreshArgRulesList(nil)
		syncTurtleStateCollections()
		record("clear", "logs and rules")
		return { ok = true }
	end

	bridge.ui = function()
		record("ui", options.allowUIAccess == true and "granted" or "metadata")
		local info = {
			ok = true,
			hasUI = typeof(SpectreGUI) == "Instance",
			enabled = typeof(SpectreGUI) == "Instance" and SpectreGUI.Enabled or false,
			allowUIAccess = options.allowUIAccess == true,
		}
		if typeof(SpectreGUI) == "Instance" then
			info.name = SpectreGUI.Name
			info.parentClassName = SpectreGUI.Parent and SpectreGUI.Parent.ClassName or nil
			if options.allowUIAccess == true then
				info.instance = SpectreGUI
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
			target.SPECTRE_MCP = bridge
			target.SpectreMCP = bridge
			target.TURTLESPY_MCP = bridge
			target.TurtleSpyMCP = bridge
			target.TSPY_MCP = bridge
			target.TURTLESPY_MCP_OPTIONS = options
		end)
	end

	tstate.mcpTargets = targets
	record("installed", bridge.name)
	return bridge
end

local function resolveAdonisEnv()
	local gc = getgc or (debug and debug.getgc)
	local hookf = hookFunction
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
	for _, value in ipairs(gc(true)) do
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
	for _, value in ipairs(gc(true)) do
		if typeOf(value) == "table" then
			local detected = rawget(value, "Detected")
			local kill = rawget(value, "Kill")
			if typeOf(detected) == "function" and not DetectedMeth then
				DetectedMeth = detected
				hookf(DetectedMeth, function()
					return true
				end)
			end
			if rawget(value, "Variables") and rawget(value, "Process") and typeOf(kill) == "function" and not KillMeth then
				KillMeth = kill
				hookf(KillMeth, function()
				end)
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

tstate.cleanup = function()
	tstate.enabled = false
	browseLoop = false
	browseLoopToken = browseLoopToken + 1

	for _, handle in ipairs(closureHooks) do
		if type(handle) == "table" and type(handle.unhook) == "function" then
			pcall(handle.unhook, handle)
		end
	end
	table.clear(closureHooks)

	local mcpBridge = tstate.mcp
	if type(mcpBridge) == "table" then
		mcpBridge.ready = false
		local targets = type(tstate.mcpTargets) == "table" and tstate.mcpTargets or {}
		for _, target in ipairs(targets) do
			if type(target) == "table" then
				pcall(function()
					if rawget(target, "SPECTRE_MCP") == mcpBridge then
						target.SPECTRE_MCP = nil
					end
					if rawget(target, "SpectreMCP") == mcpBridge then
						target.SpectreMCP = nil
					end
					if rawget(target, "TURTLESPY_MCP") == mcpBridge then
						target.TURTLESPY_MCP = nil
					end
					if rawget(target, "TurtleSpyMCP") == mcpBridge then
						target.TurtleSpyMCP = nil
					end
					if rawget(target, "TSPY_MCP") == mcpBridge then
						target.TSPY_MCP = nil
					end
				end)
			end
		end
	end

	if tstate.spamRemote and type(tstate.spamRemote.disconnect) == "function" then
		pcall(tstate.spamRemote.disconnect)
	end

	for _, c in ipairs(connections) do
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
	tstate.wrappedClientInvoke = wrappedClientInvoke

	if SpectreGUI and SpectreGUI.Parent then
		pcall(function()
			SpectreGUI:Destroy()
		end)
	end
end

pcall(installSpectreMCP)
pcall(runAdonisBypass)
