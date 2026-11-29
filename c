--[[
    TELEKENIS ADVANCED CLIENT v2.3 (FIXED)

    Perbaikan dari v2.2:
      [v2.3-1] game:GetService("CoreGui") dibungkus pcall + filter nil.
      [v2.3-2] Raycast pakai ScreenPointToRay + input.Position (konsisten).
      [v2.3-3] Mode "All" dibatasi 200 target.
      [v2.3-4] Semua karakter player difilter dari DiscoverAllTargets.
      [v2.3-5] Satu Heartbeat untuk fisika + validasi adornment.
      [v2.3-6] Guard armedAt diperkecil ke 0.05 dtk (tidak blok tap sah).
      [v2.3-7] SelectionBox untuk setiap target SemiMulti.
      [v2.3-8] Satu handler global InputChanged untuk semua slider.
      [v2.3-9] Drag MainFrame di-clamp ke dalam viewport.
      [v2.3-10] Scrollbar diperbesar untuk mobile.
      [v2.3-11] Judul diperbaiki (TELEKINESIS).
      [v2.3-12] Karakter di-cache per scan (hindari O(players·parts) tiap frame).

    IMPORTANT CLIENT-SIDE LIMITATION:
      This script only changes physics from the local client. Roblox server
      authority and network ownership can prevent changes from replicating.
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local LocalPlayer = Players.LocalPlayer

if not LocalPlayer then
    warn("[Telekenis] LocalPlayer tidak ditemukan. Jalankan dari client.")
    return
end

--==============================================================
-- CLEANUP REGISTRY
--==============================================================
local REGISTRY_KEY = "__TELEKENIS_ADVANCED_CLIENT_V23"

local previousCleanup = _G[REGISTRY_KEY]
if type(previousCleanup) == "function" then
    pcall(previousCleanup)
end

local Connections = {}
local ScreenGui
local SingleBox
local SemiMultiBoxes = {}
local ActiveSlider = nil

local function Connect(signal, callback)
    local connection = signal:Connect(callback)
    table.insert(Connections, connection)
    return connection
end

local function Cleanup()
    for _, connection in ipairs(Connections) do
        if connection and connection.Connected then
            connection:Disconnect()
        end
    end
    table.clear(Connections)

    for part, box in pairs(SemiMultiBoxes) do
        pcall(function() box:Destroy() end)
        SemiMultiBoxes[part] = nil
    end
    if SingleBox then
        pcall(function() SingleBox:Destroy() end)
        SingleBox = nil
    end
    if ScreenGui then
        pcall(function() ScreenGui:Destroy() end)
        ScreenGui = nil
    end
    ActiveSlider = nil
end

_G[REGISTRY_KEY] = Cleanup

--==============================================================
-- HELPERS
--==============================================================
local function getCamera()
    return workspace.CurrentCamera
end

local function clampVector(vector, maxMagnitude)
    local magnitude = vector.Magnitude
    if magnitude > maxMagnitude and magnitude > 0 then
        return vector * (maxMagnitude / magnitude)
    end
    return vector
end

local function smoothingAlpha(baseFactor, dt)
    local factor = math.clamp(baseFactor, 0, 1)
    local safeDt = math.clamp(dt or (1 / 60), 0, 0.1)
    if factor <= 0 then return 0 end
    if factor >= 1 then return 1 end
    return 1 - ((1 - factor) ^ (safeDt * 60))
end

local function isBasePart(value)
    return typeof(value) == "Instance" and value:IsA("BasePart")
end

-- [v2.3-12] Cache karakter player per scan.
local CharacterCache = {}
local function rebuildCharacterCache()
    table.clear(CharacterCache)
    for _, plr in ipairs(Players:GetPlayers()) do
        local char = plr.Character
        if char then
            CharacterCache[char] = true
        end
    end
end

local function isOwnCharacter(part)
    local character = LocalPlayer.Character
    return character ~= nil and part:IsDescendantOf(character)
end

local function isAnyPlayerCharacter(part)
    for char in pairs(CharacterCache) do
        if part:IsDescendantOf(char) then
            return true
        end
    end
    return false
end

--==============================================================
-- CONFIGURATION
--==============================================================
local CONFIG = {
    SpringStiffness = 180,
    SpringDamping = 25,
    MaxVelocity = 300,
    SmoothFactor = 0.15,

    TargetMode = "Single",
    ControlMode = "Telekinesis",
    SubMode = "Follow",

    BarrierRadius = 8,
    BarrierForce = 500,
    BarrierDetectionRange = 20,

    FormationType = "Circle",
    FormationRadius = 12,
    FormationSpacing = 2.5,

    SpinSpeed = 8,
    SpinAxis = Vector3.new(0, 1, 0),

    ThrowForce = 150,
    PullForce = 80,

    ManualSpeed = 40,
    ManualDirection = Vector3.zero,

    MaxAllTargets = 200, -- [v2.3-3]
}

--==============================================================
-- TARGET MANAGEMENT
--==============================================================
local TargetManager = {
    SingleTarget = nil,
    SemiMultiTargets = {},
    MaxSemiMulti = 10,
    _cachedTargets = {},
    _lastScan = 0,
    _scanInterval = 0.75,
}

local function isValidTarget(part)
    return isBasePart(part)
        and part.Parent ~= nil
        and part:IsDescendantOf(workspace)
        and not part.Anchored
        and not isOwnCharacter(part)
end

function TargetManager:DiscoverAllTargets(forceRefresh)
    local now = os.clock()
    if not forceRefresh and (now - self._lastScan) < self._scanInterval then
        local valid = {}
        for _, part in ipairs(self._cachedTargets) do
            if isValidTarget(part) then
                table.insert(valid, part)
            end
        end
        self._cachedTargets = valid
        return valid
    end

    self._lastScan = now
    rebuildCharacterCache()

    local targets = {}
    local seen = {}
    for _, object in ipairs(workspace:GetDescendants()) do
        if isValidTarget(object)
            and not isAnyPlayerCharacter(object)   -- [v2.3-4]
            and not seen[object] then
            seen[object] = true
            table.insert(targets, object)
            if #targets >= CONFIG.MaxAllTargets then -- [v2.3-3]
                break
            end
        end
    end

    self._cachedTargets = targets
    return targets
end

function TargetManager:GetActiveTargets()
    if CONFIG.TargetMode == "Single" then
        if isValidTarget(self.SingleTarget) then
            return { self.SingleTarget }
        end
        self.SingleTarget = nil
        return {}

    elseif CONFIG.TargetMode == "SemiMulti" then
        local valid = {}
        local cleaned = {}
        local seen = {}
        for _, part in ipairs(self.SemiMultiTargets) do
            if isValidTarget(part) and not seen[part] then
                seen[part] = true
                table.insert(valid, part)
                table.insert(cleaned, part)
            end
        end
        self.SemiMultiTargets = cleaned
        return valid

    elseif CONFIG.TargetMode == "All" then
        return self:DiscoverAllTargets()
    end
    return {}
end

function TargetManager:SelectSingle(part)
    if not isValidTarget(part) then return false end
    self.SingleTarget = part
    CONFIG.TargetMode = "Single"
    return true
end

function TargetManager:AddSemiMulti(part)
    if not isValidTarget(part) then return false end
    for _, existing in ipairs(self.SemiMultiTargets) do
        if existing == part then
            CONFIG.TargetMode = "SemiMulti"
            return true
        end
    end
    if #self.SemiMultiTargets >= self.MaxSemiMulti then return false end
    table.insert(self.SemiMultiTargets, part)
    CONFIG.TargetMode = "SemiMulti"
    return true
end

function TargetManager:ClearSemiMulti()
    table.clear(self.SemiMultiTargets)
end

function TargetManager:ClearAll()
    self.SingleTarget = nil
    self:ClearSemiMulti()
end

--==============================================================
-- PHYSICS ENGINE
--==============================================================
local PhysicsEngine = {}

function PhysicsEngine:ApplySpringForce(part, targetPos, dt)
    if not isValidTarget(part) then return end
    local safeDt = math.clamp(dt or (1 / 60), 1 / 240, 1 / 20)
    local displacement = targetPos - part.Position
    local currentVelocity = part.AssemblyLinearVelocity
    local acceleration =
        displacement * CONFIG.SpringStiffness
        - currentVelocity * CONFIG.SpringDamping
    local desiredVelocity = currentVelocity + acceleration * safeDt
    desiredVelocity = clampVector(desiredVelocity, CONFIG.MaxVelocity)
    local alpha = smoothingAlpha(CONFIG.SmoothFactor, safeDt)
    local nextVelocity = currentVelocity:Lerp(desiredVelocity, alpha)
    part.AssemblyLinearVelocity = clampVector(nextVelocity, CONFIG.MaxVelocity)
end

function PhysicsEngine:ApplySpinForce(part, dt)
    if not isValidTarget(part) then return end
    local safeDt = math.clamp(dt or (1 / 60), 0, 0.1)
    local targetAngularVelocity = CONFIG.SpinAxis * CONFIG.SpinSpeed
    local alpha = smoothingAlpha(CONFIG.SmoothFactor, safeDt)
    part.AssemblyAngularVelocity =
        part.AssemblyAngularVelocity:Lerp(targetAngularVelocity, alpha)
end

function PhysicsEngine:ApplyThrowForce(part, direction, dt)
    if not isValidTarget(part) or direction.Magnitude <= 0.001 then return end
    local safeDt = math.clamp(dt or (1 / 60), 0, 0.1)
    local targetVelocity = clampVector(direction.Unit * CONFIG.ThrowForce, CONFIG.MaxVelocity)
    local alpha = smoothingAlpha(CONFIG.SmoothFactor * 2, safeDt)
    part.AssemblyLinearVelocity =
        part.AssemblyLinearVelocity:Lerp(targetVelocity, alpha)
end

function PhysicsEngine:ApplyPullForce(part, direction, dt)
    if not isValidTarget(part) or direction.Magnitude <= 0.001 then return end
    local safeDt = math.clamp(dt or (1 / 60), 0, 0.1)
    local targetVelocity = clampVector(direction.Unit * CONFIG.PullForce, CONFIG.MaxVelocity)
    local alpha = smoothingAlpha(CONFIG.SmoothFactor * 2, safeDt)
    part.AssemblyLinearVelocity =
        part.AssemblyLinearVelocity:Lerp(targetVelocity, alpha)
end

--==============================================================
-- BARRIER SYSTEM
--==============================================================
local BarrierSystem = { Active = false }

function BarrierSystem:DetectIncomingObjects()
    local character = LocalPlayer.Character
    if not character then return {} end
    local root = character:FindFirstChild("HumanoidRootPart")
    if not root then return {} end
    local playerPosition = root.Position
    local incoming = {}
    for _, part in ipairs(TargetManager:DiscoverAllTargets()) do
        if isValidTarget(part) then
            local offset = part.Position - playerPosition
            local distance = offset.Magnitude
            if distance > 0.01 and distance < CONFIG.BarrierDetectionRange then
                local velocity = part.AssemblyLinearVelocity
                local speed = velocity.Magnitude
                if speed > 5 then
                    local dot = velocity.Unit:Dot(-offset.Unit)
                    if dot > 0.5 then
                        table.insert(incoming, {
                            Part = part,
                            Distance = distance,
                            Velocity = velocity,
                            ThreatLevel = dot * speed,
                        })
                    end
                end
            end
        end
    end
    return incoming
end

function BarrierSystem:ApplyBarrierForce(list, dt)
    local character = LocalPlayer.Character
    if not character then return end
    local root = character:FindFirstChild("HumanoidRootPart")
    if not root then return end
    local playerPosition = root.Position
    local safeRange = math.max(CONFIG.BarrierDetectionRange - CONFIG.BarrierRadius, 0.1)
    local alpha = smoothingAlpha(CONFIG.SmoothFactor * 3, dt)
    for _, data in ipairs(list) do
        local part = data.Part
        if isValidTarget(part) then
            local offset = part.Position - playerPosition
            if offset.Magnitude > 0.01 then
                local fadeDistance = math.max(data.Distance - CONFIG.BarrierRadius, 0)
                local factor = math.clamp(1 - (fadeDistance / safeRange), 0, 1)
                local barrierVelocity = offset.Unit * CONFIG.BarrierForce * factor
                barrierVelocity = clampVector(barrierVelocity, CONFIG.MaxVelocity)
                part.AssemblyLinearVelocity =
                    part.AssemblyLinearVelocity:Lerp(barrierVelocity, alpha)
            end
        end
    end
end

--==============================================================
-- GUI SETUP
--==============================================================
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

-- [v2.3-1] CoreGui opsional, tidak boleh mematikan script.
local okCore, CoreGui = pcall(function()
    return game:GetService("CoreGui")
end)
if not okCore then CoreGui = nil end

-- Bersihkan GUI lama (baik di CoreGui maupun PlayerGui)
local guiParents = {}
if CoreGui then table.insert(guiParents, CoreGui) end
table.insert(guiParents, PlayerGui)

for _, guiParent in ipairs(guiParents) do
    pcall(function()
        local oldGui = guiParent:FindFirstChild("TelekenisAdvancedGUI")
        if oldGui then oldGui:Destroy() end
    end)
end

ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "TelekenisAdvancedGUI"
ScreenGui.ResetOnSpawn = false
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ScreenGui.IgnoreGuiInset = true

local parentedOk = false
if CoreGui then
    parentedOk = pcall(function() ScreenGui.Parent = CoreGui end)
end
if not parentedOk or not ScreenGui.Parent then
    ScreenGui.Parent = PlayerGui
end

--==============================================================
-- GUI HELPERS
--==============================================================
local function addCorner(instance, radius)
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, radius or 8)
    corner.Parent = instance
    return corner
end

local function makeSection(parent, text, order)
    local label = Instance.new("TextLabel")
    label.Size = UDim2.new(1, 0, 0, 28)
    label.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
    label.Text = text
    label.TextColor3 = Color3.fromRGB(255, 255, 255)
    label.TextSize = 13
    label.Font = Enum.Font.GothamBold
    label.LayoutOrder = order or 0
    label.Parent = parent
    addCorner(label, 6)
    return label
end

local function makeButton(parent, text, color, order)
    local button = Instance.new("TextButton")
    button.Size = UDim2.new(1, 0, 0, 38)
    button.BackgroundColor3 = color or Color3.fromRGB(50, 50, 50)
    button.Text = text
    button.TextColor3 = Color3.fromRGB(255, 255, 255)
    button.TextSize = 13
    button.Font = Enum.Font.Gotham
    button.LayoutOrder = order or 0
    button.AutoButtonColor = true
    button.Parent = parent
    addCorner(button, 6)
    return button
end

local order = 0
local function nextOrder()
    order += 1
    return order
end

--==============================================================
-- FRAME + TOGGLE + DRAG
--==============================================================
local ToggleButton = Instance.new("TextButton")
ToggleButton.Name = "ToggleButton"
ToggleButton.Size = UDim2.new(0, 70, 0, 70)
ToggleButton.Position = UDim2.new(0, 10, 0.5, -35)
ToggleButton.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
ToggleButton.Text = "TK v2.3"
ToggleButton.TextColor3 = Color3.fromRGB(0, 255, 255)
ToggleButton.TextSize = 15
ToggleButton.Font = Enum.Font.GothamBold
ToggleButton.Parent = ScreenGui
addCorner(ToggleButton, 10)

local MainFrame = Instance.new("Frame")
MainFrame.Name = "MainFrame"
MainFrame.Size = UDim2.new(0, 380, 0, 550)
MainFrame.Position = UDim2.new(0.5, -190, 0.5, -275)
MainFrame.BackgroundColor3 = Color3.fromRGB(25, 25, 25)
MainFrame.BorderSizePixel = 0
MainFrame.Visible = false
MainFrame.Active = true
MainFrame.Parent = ScreenGui
addCorner(MainFrame, 12)

local Title = Instance.new("TextLabel")
Title.Size = UDim2.new(1, 0, 0, 45)
Title.BackgroundColor3 = Color3.fromRGB(35, 35, 35)
Title.Text = "TELEKINESIS ADVANCED v2.3"       -- [v2.3-11]
Title.TextColor3 = Color3.fromRGB(0, 255, 255)
Title.TextSize = 14
Title.Font = Enum.Font.GothamBold
Title.Active = true
Title.Parent = MainFrame
addCorner(Title, 12)

local CloseButton = Instance.new("TextButton")
CloseButton.Size = UDim2.new(0, 35, 0, 35)
CloseButton.Position = UDim2.new(1, -40, 0, 5)
CloseButton.BackgroundColor3 = Color3.fromRGB(255, 50, 50)
CloseButton.Text = "X"
CloseButton.TextColor3 = Color3.fromRGB(255, 255, 255)
CloseButton.TextSize = 18
CloseButton.Font = Enum.Font.GothamBold
CloseButton.Parent = MainFrame
addCorner(CloseButton, 8)

local ScrollFrame = Instance.new("ScrollingFrame")
ScrollFrame.Size = UDim2.new(1, -20, 1, -55)
ScrollFrame.Position = UDim2.new(0, 10, 0, 50)
ScrollFrame.BackgroundTransparency = 1
ScrollFrame.BorderSizePixel = 0
ScrollFrame.ScrollBarThickness = 10                  -- [v2.3-10]
ScrollFrame.CanvasSize = UDim2.new(0, 0, 0, 0)
ScrollFrame.AutomaticCanvasSize = Enum.AutomaticSize.Y
ScrollFrame.ScrollingDirection = Enum.ScrollingDirection.Y
ScrollFrame.Parent = MainFrame

local UIListLayout = Instance.new("UIListLayout")
UIListLayout.Padding = UDim.new(0, 8)
UIListLayout.SortOrder = Enum.SortOrder.LayoutOrder
UIListLayout.Parent = ScrollFrame

-- Drag (clamped)                                    [v2.3-9]
do
    local dragging = false
    local dragStart
    local startOffsetX, startOffsetY

    Connect(Title.InputBegan, function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragStart = input.Position
            startOffsetX = MainFrame.AbsolutePosition.X
            startOffsetY = MainFrame.AbsolutePosition.Y
        end
    end)

    Connect(UserInputService.InputChanged, function(input)
        if not dragging then return end
        if input.UserInputType == Enum.UserInputType.MouseMovement
            or input.UserInputType == Enum.UserInputType.Touch then
            local delta = input.Position - dragStart
            local cam = workspace.CurrentCamera
            local vp = cam and cam.ViewportSize or Vector2.new(800, 600)
            local frameSize = MainFrame.AbsoluteSize
            local newX = math.clamp(startOffsetX + delta.X, 0, vp.X - frameSize.X)
            local newY = math.clamp(startOffsetY + delta.Y, 0, vp.Y - frameSize.Y)
            MainFrame.Position = UDim2.new(0, newX, 0, newY)
        end
    end)

    Connect(UserInputService.InputEnded, function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then
            dragging = false
        end
    end)
end

--==============================================================
-- TARGET MODE
--==============================================================
makeSection(ScrollFrame, "TARGET MODE", nextOrder())

local TargetModeButtons = {}
local function refreshTargetModeButtons()
    for _, entry in ipairs(TargetModeButtons) do
        entry.Button.BackgroundColor3 =
            (CONFIG.TargetMode == entry.Mode)
            and Color3.fromRGB(0, 180, 200)
            or Color3.fromRGB(50, 50, 50)
    end
end

for _, data in ipairs({
    { Name = "Tunggal (Single)", Mode = "Single" },
    { Name = "Semi-Jamak (Multi)", Mode = "SemiMulti" },
    { Name = "Jamak (All)", Mode = "All" },
}) do
    local button = makeButton(ScrollFrame, data.Name, Color3.fromRGB(50, 50, 50), nextOrder())
    table.insert(TargetModeButtons, { Button = button, Mode = data.Mode })
    Connect(button.MouseButton1Click, function()
        CONFIG.TargetMode = data.Mode
        refreshTargetModeButtons()
    end)
end
refreshTargetModeButtons()

--==============================================================
-- CONTROL MODE
--==============================================================
makeSection(ScrollFrame, "CONTROL MODE", nextOrder())

local ControlModeButtons = {}
local function refreshControlModeButtons()
    for _, entry in ipairs(ControlModeButtons) do
        entry.Button.BackgroundColor3 =
            (CONFIG.ControlMode == entry.Mode)
            and Color3.fromRGB(210, 125, 0)
            or Color3.fromRGB(50, 50, 50)
    end
end

for _, data in ipairs({
    { Name = "Telekinesis Control", Mode = "Telekinesis" },
    { Name = "Barrier End-to-End", Mode = "Barrier" },
}) do
    local button = makeButton(ScrollFrame, data.Name, Color3.fromRGB(50, 50, 50), nextOrder())
    table.insert(ControlModeButtons, { Button = button, Mode = data.Mode })
    Connect(button.MouseButton1Click, function()
        CONFIG.ControlMode = data.Mode
        BarrierSystem.Active = (data.Mode == "Barrier")
        refreshControlModeButtons()
    end)
end
refreshControlModeButtons()

--==============================================================
-- SUB-MODE
--==============================================================
makeSection(ScrollFrame, "TELEKINESIS SUB-MODE", nextOrder())

local SubModeButtons = {}
local function refreshSubModeButtons()
    for _, entry in ipairs(SubModeButtons) do
        entry.Button.BackgroundColor3 =
            (CONFIG.SubMode == entry.Mode)
            and Color3.fromRGB(0, 170, 0)
            or Color3.fromRGB(50, 50, 50)
    end
end

for _, mode in ipairs({ "Follow", "Spin", "Throw", "Pull", "Formation", "Manual" }) do
    local button = makeButton(ScrollFrame, mode, Color3.fromRGB(50, 50, 50), nextOrder())
    table.insert(SubModeButtons, { Button = button, Mode = mode })
    Connect(button.MouseButton1Click, function()
        CONFIG.SubMode = mode
        refreshSubModeButtons()
    end)
end
refreshSubModeButtons()

--==============================================================
-- SLIDER FACTORY (satu handler global)              [v2.3-8]
--==============================================================
local function makeSlider(parent, labelPrefix, minValue, maxValue, initialValue, fillColor, callback)
    local holder = Instance.new("Frame")
    holder.Size = UDim2.new(1, 0, 0, 40)
    holder.BackgroundColor3 = Color3.fromRGB(45, 45, 45)
    holder.LayoutOrder = nextOrder()
    holder.Parent = parent
    addCorner(holder, 6)

    local label = Instance.new("TextLabel")
    label.Size = UDim2.new(0.4, 0, 1, 0)
    label.BackgroundTransparency = 1
    label.Text = string.format("%s: %.1f", labelPrefix, initialValue)
    label.TextColor3 = Color3.fromRGB(255, 255, 255)
    label.TextSize = 11
    label.Font = Enum.Font.Gotham
    label.TextXAlignment = Enum.TextXAlignment.Left
    label.TextTruncate = Enum.TextTruncate.AtEnd
    label.Position = UDim2.new(0, 6, 0, 0)
    label.Parent = holder

    local track = Instance.new("Frame")
    track.Size = UDim2.new(0.55, 0, 0.45, 0)
    track.Position = UDim2.new(0.42, 0, 0.275, 0)
    track.BackgroundColor3 = Color3.fromRGB(60, 60, 60)
    track.Active = true
    track.Parent = holder
    addCorner(track, 4)

    local fill = Instance.new("Frame")
    local initialPercent = math.clamp((initialValue - minValue) / (maxValue - minValue), 0, 1)
    fill.Size = UDim2.new(initialPercent, 0, 1, 0)
    fill.BackgroundColor3 = fillColor
    fill.Parent = track
    addCorner(fill, 4)

    local function updateFromX(x)
        local trackX = track.AbsolutePosition.X
        local trackWidth = track.AbsoluteSize.X
        if trackWidth <= 0 then return end
        local percent = math.clamp((x - trackX) / trackWidth, 0, 1)
        local value = minValue + percent * (maxValue - minValue)
        fill.Size = UDim2.new(percent, 0, 1, 0)
        label.Text = string.format("%s: %.1f", labelPrefix, value)
        callback(value)
    end

    local sliderState = { Update = updateFromX }

    Connect(track.InputBegan, function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then
            ActiveSlider = sliderState
            updateFromX(input.Position.X)
        end
    end)
end

-- Handler global tunggal untuk semua slider
Connect(UserInputService.InputChanged, function(input)
    if not ActiveSlider then return end
    if input.UserInputType == Enum.UserInputType.MouseMovement
        or input.UserInputType == Enum.UserInputType.Touch then
        ActiveSlider.Update(input.Position.X)
    end
end)

Connect(UserInputService.InputEnded, function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
        ActiveSlider = nil
    end
end)

--==============================================================
-- PHYSICS SLIDERS
--==============================================================
makeSection(ScrollFrame, "PHYSICS SMOOTHNESS", nextOrder())

makeSlider(ScrollFrame, "Stiffness", 50, 300, CONFIG.SpringStiffness,
    Color3.fromRGB(0, 255, 255), function(value) CONFIG.SpringStiffness = value end)

makeSlider(ScrollFrame, "Damping", 5, 50, CONFIG.SpringDamping,
    Color3.fromRGB(255, 165, 0), function(value) CONFIG.SpringDamping = value end)

--==============================================================
-- FORMATION
--==============================================================
makeSection(ScrollFrame, "FORMATION SETTINGS", nextOrder())

local FormationButtons = {}
local function refreshFormationButtons()
    for _, entry in ipairs(FormationButtons) do
        entry.Button.BackgroundColor3 =
            (CONFIG.FormationType == entry.Type)
            and Color3.fromRGB(120, 70, 190)
            or Color3.fromRGB(50, 50, 50)
    end
end

for _, formationType in ipairs({ "Circle", "Line", "Square", "Spiral" }) do
    local button = makeButton(ScrollFrame, "Formation: " .. formationType,
        Color3.fromRGB(50, 50, 50), nextOrder())
    table.insert(FormationButtons, { Button = button, Type = formationType })
    Connect(button.MouseButton1Click, function()
        CONFIG.FormationType = formationType
        refreshFormationButtons()
    end)
end
refreshFormationButtons()

makeSlider(ScrollFrame, "Formation Radius", 2, 40, CONFIG.FormationRadius,
    Color3.fromRGB(160, 100, 220), function(value) CONFIG.FormationRadius = value end)

makeSlider(ScrollFrame, "Formation Spacing", 1, 10, CONFIG.FormationSpacing,
    Color3.fromRGB(160, 100, 220), function(value) CONFIG.FormationSpacing = value end)

--==============================================================
-- MANUAL D-PAD
--==============================================================
makeSection(ScrollFrame, "MANUAL DIRECTION", nextOrder())

local DirectionPad = Instance.new("Frame")
DirectionPad.Size = UDim2.new(1, 0, 0, 160)
DirectionPad.BackgroundColor3 = Color3.fromRGB(45, 45, 45)
DirectionPad.LayoutOrder = nextOrder()
DirectionPad.Parent = ScrollFrame
addCorner(DirectionPad, 8)

for _, directionData in ipairs({
    { Name = "↑", Direction = Vector3.new(0, 1, 0), Position = UDim2.new(0.5, -25, 0, 10) },
    { Name = "↓", Direction = Vector3.new(0, -1, 0), Position = UDim2.new(0.5, -25, 0, 110) },
    { Name = "←", Direction = Vector3.new(-1, 0, 0), Position = UDim2.new(0, 10, 0.5, -25) },
    { Name = "→", Direction = Vector3.new(1, 0, 0), Position = UDim2.new(1, -60, 0.5, -25) },
}) do
    local button = Instance.new("TextButton")
    button.Size = UDim2.new(0, 50, 0, 50)
    button.Position = directionData.Position
    button.BackgroundColor3 = Color3.fromRGB(70, 70, 70)
    button.Text = directionData.Name
    button.TextColor3 = Color3.fromRGB(255, 255, 255)
    button.TextSize = 24
    button.Font = Enum.Font.GothamBold
    button.Parent = DirectionPad
    addCorner(button, 8)

    Connect(button.InputBegan, function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then
            CONFIG.ManualDirection = directionData.Direction
            button.BackgroundColor3 = Color3.fromRGB(0, 255, 255)
        end
    end)

    Connect(button.InputEnded, function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then
            CONFIG.ManualDirection = Vector3.zero
            button.BackgroundColor3 = Color3.fromRGB(70, 70, 70)
        end
    end)
end

--==============================================================
-- TARGET SELECTION GUI
--==============================================================
makeSection(ScrollFrame, "TARGET SELECTION", nextOrder())

-- Single target box
SingleBox = Instance.new("SelectionBox")
SingleBox.Name = "TelekenisSelectionBox"
SingleBox.Color3 = Color3.fromRGB(0, 255, 0)
SingleBox.LineThickness = 0.2                      -- lebih terlihat
SingleBox.SurfaceTransparency = 0.7
SingleBox.Adornee = nil
SingleBox.Parent = workspace

-- [v2.3-7] Box per part SemiMulti
local function refreshSemiMultiBoxes()
    -- Hapus box yang part-nya tidak lagi dipilih
    for part, box in pairs(SemiMultiBoxes) do
        if not table.find(TargetManager.SemiMultiTargets, part) then
            pcall(function() box:Destroy() end)
            SemiMultiBoxes[part] = nil
        end
    end
    -- Tambah box untuk part baru
    for _, part in ipairs(TargetManager.SemiMultiTargets) do
        if not SemiMultiBoxes[part] then
            local box = Instance.new("SelectionBox")
            box.Name = "TelekenisSemiMultiBox"
            box.Color3 = Color3.fromRGB(0, 180, 255)
            box.LineThickness = 0.15
            box.SurfaceTransparency = 0.75
            box.Adornee = part
            box.Parent = workspace
            SemiMultiBoxes[part] = box
        end
    end
end

local SelectSingleButton = makeButton(ScrollFrame,
    "Select Single Target (Tap Object)", Color3.fromRGB(50, 150, 50), nextOrder())
local AddSemiMultiButton = makeButton(ScrollFrame,
    "Add to Semi-Multi (Tap Object)", Color3.fromRGB(50, 100, 150), nextOrder())
local ClearSelectionButton = makeButton(ScrollFrame,
    "Clear All Selections", Color3.fromRGB(150, 50, 50), nextOrder())

local selectionMode = nil
local armedAt = 0

-- [v2.3-2] Raycast dari screen coords, konsisten untuk mouse & touch.
local function castFromScreen(x, y)
    local camera = getCamera()
    if not camera then return nil end
    local ray = camera:ScreenPointToRay(x, y)
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = { LocalPlayer.Character }
    params.IgnoreWater = true
    local result = workspace:Raycast(ray.Origin, ray.Direction * 1000, params)
    return result and result.Instance or nil
end

Connect(SelectSingleButton.MouseButton1Click, function()
    selectionMode = "single"
    armedAt = os.clock()
    SelectSingleButton.Text = "Tap Object Now..."
end)

Connect(AddSemiMultiButton.MouseButton1Click, function()
    selectionMode = "multi"
    armedAt = os.clock()
    AddSemiMultiButton.Text = "Tap Object Now..."
end)

Connect(ClearSelectionButton.MouseButton1Click, function()
    TargetManager:ClearAll()
    if SingleBox then SingleBox.Adornee = nil end
    refreshSemiMultiBoxes()
    refreshTargetModeButtons()
    print("[TK] Semua pilihan target dibersihkan")
end)

Connect(UserInputService.InputBegan, function(input, processed)
    if processed or not selectionMode then return end
    if (os.clock() - armedAt) < 0.05 then return end    -- [v2.3-6]

    if input.UserInputType ~= Enum.UserInputType.MouseButton1
        and input.UserInputType ~= Enum.UserInputType.Touch then
        return
    end

    local screenX, screenY = input.Position.X, input.Position.Y
    local part = castFromScreen(screenX, screenY)

    if isValidTarget(part) then
        if selectionMode == "single" then
            if TargetManager:SelectSingle(part) then
                SingleBox.Adornee = part
                refreshTargetModeButtons()
                print("[TK] Single target: " .. part:GetFullName())
            end
        elseif selectionMode == "multi" then
            if TargetManager:AddSemiMulti(part) then
                refreshTargetModeButtons()
                refreshSemiMultiBoxes()
                print(string.format("[TK] Added: %s (%d/%d)",
                    part.Name,
                    #TargetManager.SemiMultiTargets,
                    TargetManager.MaxSemiMulti))
            else
                warn("[TK] Semi-multi penuh atau target tidak valid")
            end
        end
    else
        print("[TK] Tidak ada BasePart target yang valid pada posisi tersebut")
    end

    selectionMode = nil
    SelectSingleButton.Text = "Select Single Target (Tap Object)"
    AddSemiMultiButton.Text = "Add to Semi-Multi (Tap Object)"
end)

-- Bottom spacer
local Spacer = Instance.new("Frame")
Spacer.Size = UDim2.new(1, 0, 0, 20)
Spacer.BackgroundTransparency = 1
Spacer.LayoutOrder = nextOrder()
Spacer.Parent = ScrollFrame

--==============================================================
-- TOGGLE / CLOSE
--==============================================================
Connect(ToggleButton.MouseButton1Click, function()
    MainFrame.Visible = not MainFrame.Visible
end)

Connect(CloseButton.MouseButton1Click, function()
    MainFrame.Visible = false
end)

--==============================================================
-- MAIN LOOP (satu Heartbeat)
--==============================================================
Connect(RunService.Heartbeat, function(dt)
    -- [v2.3-5] Validasi adornment digabung ke loop utama
    if SingleBox then
        local adornee = SingleBox.Adornee
        if adornee and not isValidTarget(adornee) then
            SingleBox.Adornee = nil
        end
    end
    for part, box in pairs(SemiMultiBoxes) do
        if not isValidTarget(part) then
            pcall(function() box:Destroy() end)
            SemiMultiBoxes[part] = nil
        end
    end

    -- Fisika
    if CONFIG.ControlMode == "Telekinesis" then
        local targets = TargetManager:GetActiveTargets()
        if #targets == 0 then return end

        local character = LocalPlayer.Character
        local root = character and character:FindFirstChild("HumanoidRootPart")
        if not root then return end
        local followPosition = root.Position + root.CFrame.LookVector * 10

        for index, part in ipairs(targets) do
            if isValidTarget(part) then
                local mode = CONFIG.SubMode
                if mode == "Spin" then
                    PhysicsEngine:ApplySpinForce(part, dt)
                elseif mode == "Throw" then
                    local direction = part.Position - root.Position
                    if direction.Magnitude > 0.01 then
                        PhysicsEngine:ApplyThrowForce(part, direction.Unit, dt)
                    end
                elseif mode == "Pull" then
                    local direction = root.Position - part.Position
                    if direction.Magnitude > 0.01 then
                        PhysicsEngine:ApplyPullForce(part, direction.Unit, dt)
                    end
                elseif mode == "Formation" then
                    local count = #targets
                    local center = root.Position + root.CFrame.LookVector * 10
                    local right = root.CFrame.RightVector
                    local forward = root.CFrame.LookVector
                    local targetPosition

                    if CONFIG.FormationType == "Circle" then
                        local angle = ((index - 1) / math.max(count, 1)) * math.pi * 2
                        targetPosition = center
                            + right * (math.cos(angle) * CONFIG.FormationRadius)
                            + forward * (math.sin(angle) * CONFIG.FormationRadius)
                    elseif CONFIG.FormationType == "Line" then
                        local offset = (index - (count + 1) / 2) * CONFIG.FormationSpacing
                        targetPosition = center + right * offset
                    elseif CONFIG.FormationType == "Square" then
                        local columns = math.ceil(math.sqrt(count))
                        local rows = math.ceil(count / columns)
                        local zeroIndex = index - 1
                        local row = math.floor(zeroIndex / columns)
                        local column = zeroIndex % columns
                        local xOffset = (column - (columns - 1) / 2) * CONFIG.FormationSpacing
                        local zOffset = (row - (rows - 1) / 2) * CONFIG.FormationSpacing
                        targetPosition = center + right * xOffset + forward * zOffset
                    elseif CONFIG.FormationType == "Spiral" then
                        local t = (index - 1) / math.max(count - 1, 1)
                        local angle = t * math.pi * 4
                        local radius = t * CONFIG.FormationRadius
                        targetPosition = center
                            + right * (math.cos(angle) * radius)
                            + forward * (math.sin(angle) * radius)
                    end

                    if targetPosition then
                        PhysicsEngine:ApplySpringForce(part, targetPosition, dt)
                    end
                elseif mode == "Manual" then
                    if CONFIG.ManualDirection.Magnitude > 0 then
                        local worldDirection = root.CFrame:VectorToWorldSpace(CONFIG.ManualDirection)
                        PhysicsEngine:ApplySpringForce(part,
                            part.Position + worldDirection * CONFIG.ManualSpeed, dt)
                    end
                else
                    PhysicsEngine:ApplySpringForce(part, followPosition, dt)
                end
            end
        end

    elseif CONFIG.ControlMode == "Barrier" and BarrierSystem.Active then
        BarrierSystem:ApplyBarrierForce(BarrierSystem:DetectIncomingObjects(), dt)
    end
end)

print("[Telekenis Advanced Client v2.3] Loaded")
print("[Telekenis] Client-side physics may not replicate when the server owns an assembly.")
