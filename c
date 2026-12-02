-- ══════════════════════════════════════════════════════════════
--  WIDE UP — Client-Side (single script)
--  Tempel langsung ke LocalScript kamu (StarterPlayerScripts / StarterGui)
--  Tidak butuh ModuleScript, tidak butuh file lain.
-- ══════════════════════════════════════════════════════════════

local Players    = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace  = game:GetService("Workspace")

local plr    = Players.LocalPlayer
local playerGui = plr:WaitForChild("PlayerGui")

-- ══════════════════════════════════════════════════════════════
--  KONFIGURASI
-- ══════════════════════════════════════════════════════════════
local CONFIG = {
	Radius       = 18,      -- R: radius deteksi
	MaxPushSpeed = 80,      -- ΔV maksimum (target kecepatan radial)
	MaxImpulse   = 6000,    -- batas J supaya tidak meledak
	Cooldown     = 0.12,    -- jeda per assembly
	ScanInterval = 0.05,    -- interval scan (20 Hz)
}

-- ══════════════════════════════════════════════════════════════
--  STATE
-- ══════════════════════════════════════════════════════════════
local enabled   = false
local lastScan  = 0
local cooldowns = {}   -- [assemblyRoot] = os.clock()

-- ══════════════════════════════════════════════════════════════
--  PLAYER CONTROLLER
-- ══════════════════════════════════════════════════════════════
local function GetCharacter()
	return plr.Character
end

local function GetRootPart()
	local c = plr.Character
	return c and c:FindFirstChild("HumanoidRootPart")
end

local function BuildOverlapParams()
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local c = plr.Character
	params.FilterDescendantsInstances = c and { c } or {}
	return params
end

-- ══════════════════════════════════════════════════════════════
--  OBJECT SCANNER
-- ══════════════════════════════════════════════════════════════
local function GetPartBoundsInRadius(pos, radius, params)
	return Workspace:GetPartBoundsInRadius(pos, radius, params)
end

local function FilterAnchored(parts)
	local out = {}
	for _, p in ipairs(parts) do
		if p:IsA("BasePart") and not p.Anchored then
			out[#out + 1] = p
		end
	end
	return out
end

local function FilterCharacter(parts, character)
	local out = {}
	for _, p in ipairs(parts) do
		if not character or not p:IsDescendantOf(character) then
			out[#out + 1] = p
		end
	end
	return out
end

local function IdentifyAssembly(parts)
	local seen, roots = {}, {}
	for _, p in ipairs(parts) do
		local root = p.AssemblyRootPart or p
		if not seen[root] then
			seen[root] = true
			roots[#roots + 1] = root
		end
	end
	return roots
end

-- ══════════════════════════════════════════════════════════════
--  MOTION ANALYZER  (Rumus A & C)
-- ══════════════════════════════════════════════════════════════
local function GetPosition(part)
	return part.Position
end

local function GetVelocity(part)
	return part.AssemblyLinearVelocity
end

-- A. Arah dorongan: D = (Po - Pp) / |Po - Pp|
local function CalculateDirection(playerPos, objectPos)
	local delta = objectPos - playerPos
	if delta.Magnitude < 1e-4 then
		return Vector3.zero
	end
	return delta.Unit
end

-- C. Objek mendekat: Vc = max(0, -Vo · D)
local function CalculateIncomingSpeed(velocity, direction)
	return math.max(0, -velocity:Dot(direction))
end

-- ══════════════════════════════════════════════════════════════
--  DISTANCE CONTROLLER  (Rumus B)
-- ══════════════════════════════════════════════════════════════
local function CalculateDistance(a, b)
	return (a - b).Magnitude
end

-- B. Intensitas: I = (clamp(1 - d/R, 0, 1))^2
local function CalculateIntensity(d, r)
	local raw = math.clamp(1 - d / r, 0, 1)
	return raw * raw
end

-- ══════════════════════════════════════════════════════════════
--  REPULSION CONTROLLER  (Rumus D + cooldown per assembly)
-- ══════════════════════════════════════════════════════════════
-- D. Impuls: J = m * ΔV
local function CalculateImpulse(mass, deltaV)
	return mass * deltaV
end

local function ApplyImpulse(part, direction, magnitude)
	part:ApplyImpulse(direction * magnitude)
end

local function CanApply(assemblyRoot, cooldown)
	local now = os.clock()
	local last = cooldowns[assemblyRoot]
	if last and (now - last) < cooldown then
		return false
	end
	cooldowns[assemblyRoot] = now
	return true
end

local function CleanupCooldowns()
	for root in pairs(cooldowns) do
		if not root or not root.Parent then
			cooldowns[root] = nil
		end
	end
end

-- ══════════════════════════════════════════════════════════════
--  STABILITY CONTROLLER
-- ══════════════════════════════════════════════════════════════
local function ExcludePlayerAssembly(roots, playerCharacter)
	local out = {}
	for _, root in ipairs(roots) do
		if not playerCharacter or not root:IsDescendantOf(playerCharacter) then
			out[#out + 1] = root
		end
	end
	return out
end

local function PreventSelfTargeting(root, playerRootPart)
	if not playerRootPart then return true end
	return root ~= playerRootPart
end

-- ══════════════════════════════════════════════════════════════
--  CYCLE — satu siklus scan + repulsion
-- ══════════════════════════════════════════════════════════════
local function RunCycle()
	local char = GetCharacter()
	local root = GetRootPart()
	if not char or not root then return end

	local playerPos = root.Position
	local params    = BuildOverlapParams()

	-- 1. Scan
	local parts = GetPartBoundsInRadius(playerPos, CONFIG.Radius, params)
	parts = FilterAnchored(parts)
	parts = FilterCharacter(parts, char)

	-- 2. Kelompokkan per assembly
	local assemblies = IdentifyAssembly(parts)
	assemblies = ExcludePlayerAssembly(assemblies, char)

	-- 3. Proses tiap assembly
	for _, assemblyRoot in ipairs(assemblies) do
		if PreventSelfTargeting(assemblyRoot, root) then
			local objPos = GetPosition(assemblyRoot)
			local objVel = GetVelocity(assemblyRoot)

			local dir = CalculateDirection(playerPos, objPos)
			if dir.Magnitude > 0 then
				local dist      = CalculateDistance(playerPos, objPos)
				local intensity = CalculateIntensity(dist, CONFIG.Radius)
				local incoming  = CalculateIncomingSpeed(objVel, dir)

				-- hanya dorong kalau objek mendekat atau sudah sangat dekat
				local shouldPush = (incoming > 0) or (dist < CONFIG.Radius * 0.5)

				if shouldPush and CanApply(assemblyRoot, CONFIG.Cooldown) then
					local currentRadial = objVel:Dot(dir)
					local deltaV = (intensity * CONFIG.MaxPushSpeed) - currentRadial

					if deltaV > 0 then
						local mass    = assemblyRoot.AssemblyMass
						local impulse = CalculateImpulse(mass, deltaV)
						impulse = math.min(impulse, CONFIG.MaxImpulse)

						ApplyImpulse(assemblyRoot, dir, impulse)
					end
				end
			end
		end
	end
end

-- ══════════════════════════════════════════════════════════════
--  LOOP UTAMA
-- ══════════════════════════════════════════════════════════════
RunService.Heartbeat:Connect(function()
	if not enabled then return end
	local now = os.clock()
	if now - lastScan < CONFIG.ScanInterval then return end
	lastScan = now
	RunCycle()
end)

task.spawn(function()
	while true do
		task.wait(5)
		CleanupCooldowns()
	end
end)

-- ══════════════════════════════════════════════════════════════
--  GUI
-- ══════════════════════════════════════════════════════════════
local sg = Instance.new("ScreenGui")
sg.Name = "WideUpGUI"
sg.ResetOnSpawn = false
sg.Parent = playerGui

local frame = Instance.new("Frame")
frame.Size = UDim2.fromOffset(230, 52)
frame.Position = UDim2.new(0.5, -115, 0, 20)
frame.BackgroundColor3 = Color3.fromRGB(15, 15, 15)
frame.BorderSizePixel = 0
frame.Parent = sg
Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 8)

local stroke = Instance.new("UIStroke", frame)
stroke.Color = Color3.fromRGB(255, 100, 100)
stroke.Thickness = 2

local btn = Instance.new("TextButton")
btn.Size = UDim2.fromScale(1, 1)
btn.BackgroundTransparency = 1
btn.Text = "WIDE UP : OFF"
btn.TextColor3 = Color3.fromRGB(255, 100, 100)
btn.Font = Enum.Font.GothamBold
btn.TextSize = 16
btn.Parent = frame

btn.MouseButton1Click:Connect(function()
	enabled = not enabled
	if enabled then
		btn.Text = "WIDE UP : ON"
		btn.TextColor3 = Color3.fromRGB(0, 220, 120)
		stroke.Color   = Color3.fromRGB(0, 220, 120)
	else
		btn.Text = "WIDE UP : OFF"
		btn.TextColor3 = Color3.fromRGB(255, 100, 100)
		stroke.Color   = Color3.fromRGB(255, 100, 100)
	end
end)
