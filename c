--[[
    Repulsion Field v3 — EXECUTOR (Client-Side Only)
    Tidak butuh RemoteEvent / Server Script.
    
    Perbaikan vs v2:
    • SetNetworkOwner retry tiap 0.5s per part (agresif)
    • Update rate 0.03s → gerakan lebih halus
    • Ownership check + retry saat gagal
    • pcall di semua operasi berisiko (executor-safe)
    • Cleanup saat mati TANPA mematikan State.Active
    • GUI persisten + pulse animation
]]

-- == SERVICES ==
local Players           = game:GetService("Players")
local RunService        = game:GetService("RunService")
local Workspace         = game:GetService("Workspace")
local UserInputService  = game:GetService("UserInputService")
local TweenService      = game:GetService("TweenService")

local LP = Players.LocalPlayer

-- == CONFIG ==
local CONFIG = {
    FieldRadius          = 35,
    BaseForce            = 500,
    CloseRangeRadius     = 8,
    CloseRangeMultiplier = 10,
    UpdateRate           = 0.03,
    OwnershipRetry       = 0.5,
    Keybind              = Enum.KeyCode.R,
}

-- == STATE (persisten lewat respawn) ==
local State = {
    Active = false,
    Char   = nil,
    HRP    = nil,
    Forces = {},   -- [part] = VectorForce
    Owned  = {},   -- [part] = tick() kapan terakhir SetNetworkOwner dicoba
}

-- ==========================================================
--  GUI
-- ==========================================================
local toggleBtn, btnStroke, pulseTween

local function buildGUI()
    local pg = LP:FindFirstChild("PlayerGui")
    if not pg then return false end

    local old = pg:FindFirstChild("RepulsionFieldGUI")
    if old then old:Destroy() end

    local gui = Instance.new("ScreenGui")
    gui.Name           = "RepulsionFieldGUI"
    gui.ResetOnSpawn   = false
    gui.IgnoreGuiInset = true
    gui.DisplayOrder   = 999

    local btn = Instance.new("TextButton")
    btn.Size                   = UDim2.new(0, 170, 0, 46)
    btn.Position               = UDim2.new(1, -190, 0, 20)
    btn.BackgroundColor3       = Color3.fromRGB(40, 40, 40)
    btn.BackgroundTransparency = 0.15
    btn.Text                   = "Repulsion: OFF"
    btn.TextColor3             = Color3.fromRGB(255, 80, 80)
    btn.TextSize               = 16
    btn.Font                   = Enum.Font.GothamBold
    btn.BorderSizePixel        = 0
    btn.AutoButtonColor        = false
    btn.Parent                 = gui

    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, 10)
    c.Parent = btn

    local s = Instance.new("UIStroke")
    s.Color     = Color3.fromRGB(255, 80, 80)
    s.Thickness = 2
    s.Parent    = btn

    -- coba proteksi GUI (kalau executor support)
    pcall(function()
        if syn and syn.protect_gui then syn.protect_gui(gui) end
        if gethui then gui.Parent = gethui() else gui.Parent = pg end
    end)
    if not gui.Parent then gui.Parent = pg end

    toggleBtn, btnStroke = btn, s
    return true
end

buildGUI()

local function startPulse()
    if not btnStroke then return end
    if pulseTween then pulseTween:Cancel() end
    pulseTween = TweenService:Create(
        btnStroke,
        TweenInfo.new(0.8, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
        { Thickness = 4 }
    )
    pulseTween:Play()
end

local function stopPulse()
    if pulseTween then pulseTween:Cancel(); pulseTween = nil end
    if btnStroke then btnStroke.Thickness = 2 end
end

local function refreshUI()
    if not toggleBtn or not btnStroke then return end
    if State.Active then
        toggleBtn.Text       = "Repulsion: ON"
        toggleBtn.TextColor3 = Color3.fromRGB(80, 255, 120)
        TweenService:Create(btnStroke, TweenInfo.new(0.2), {Color = Color3.fromRGB(80, 255, 120)}):Play()
        TweenService:Create(toggleBtn, TweenInfo.new(0.2), {BackgroundColor3 = Color3.fromRGB(30, 60, 40)}):Play()
        startPulse()
    else
        toggleBtn.Text       = "Repulsion: OFF"
        toggleBtn.TextColor3 = Color3.fromRGB(255, 80, 80)
        stopPulse()
        TweenService:Create(btnStroke, TweenInfo.new(0.2), {Color = Color3.fromRGB(255, 80, 80)}):Play()
        TweenService:Create(toggleBtn, TweenInfo.new(0.2), {BackgroundColor3 = Color3.fromRGB(40, 40, 40)}):Play()
    end
end

-- ==========================================================
--  OWNERSHIP & FORCE
-- ==========================================================
local function tryClaimOwnership(part)
    if not part or not part.Parent or part.Anchored then return false end
    local last = State.Owned[part]
    if last and (tick() - last) < CONFIG.OwnershipRetry then
        return true  -- masih dalam window retry, anggap oke
    end
    local ok = pcall(function()
        part:SetNetworkOwner(LP)
    end)
    State.Owned[part] = tick()
    return ok
end

local function releasePart(part)
    local f = State.Forces[part]
    if f then
        pcall(function() f:Destroy() end)
        State.Forces[part] = nil
    end
    if part and part.Parent then
        local att = part:FindFirstChild("RepulsionAtt")
        if att then pcall(function() att:Destroy() end) end
        if State.Owned[part] then
            pcall(function() part:SetNetworkOwnershipAuto() end)
        end
    end
    State.Owned[part] = nil
end

local function cleanupAll()
    local list = {}
    for p in pairs(State.Forces) do table.insert(list, p) end
    for p in pairs(State.Owned)  do table.insert(list, p) end
    for _, p in ipairs(list) do releasePart(p) end
    State.Forces = {}
    State.Owned  = {}
end

local function forceMagnitude(distance)
    local falloff = math.max(0, 1 - (distance / CONFIG.FieldRadius))
    local f = CONFIG.BaseForce * falloff
    if distance < CONFIG.CloseRangeRadius then
        local t = 1 - (distance / CONFIG.CloseRangeRadius)
        f = f * (1 + (CONFIG.CloseRangeMultiplier - 1) * t)
    end
    return f
end

-- ==========================================================
--  MAIN LOOP
-- ==========================================================
local acc = 0
RunService.Heartbeat:Connect(function(dt)
    if not State.Active then return end
    acc = acc + dt
    if acc < CONFIG.UpdateRate then return end
    acc = 0

    local hrp = State.HRP
    if not hrp or not hrp.Parent then return end

    -- kumpulkan part unanchored di radius
    local exclude = {}
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr.Character then table.insert(exclude, plr.Character) end
    end

    local params = OverlapParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = exclude

    local nearby
    local ok = pcall(function()
        nearby = Workspace:GetPartBoundsInRadius(hrp.Position, CONFIG.FieldRadius, params)
    end)
    if not ok or not nearby then return end

    local seen = {}
    for _, part in ipairs(nearby) do
        if part:IsA("BasePart") and not part.Anchored then
            local delta    = part.Position - hrp.Position
            local distance = delta.Magnitude
            if distance > 0.5 and distance <= CONFIG.FieldRadius then
                seen[part] = true

                -- KUNCI KONSISTENSI: ambil network ownership
                tryClaimOwnership(part)

                local force = State.Forces[part]
                if not force or not force.Parent then
                    local att = part:FindFirstChild("RepulsionAtt")
                    if not att then
                        att           = Instance.new("Attachment")
                        att.Name      = "RepulsionAtt"
                        pcall(function() att.Parent = part end)
                    end
                    force = Instance.new("VectorForce")
                    force.Name                = "RepulsionForce"
                    force.Attachment0         = att
                    force.RelativeTo          = Enum.ActuatorRelativeTo.World
                    force.ApplyAtCenterOfMass = true
                    force.Parent              = part
                    State.Forces[part]        = force
                end

                pcall(function()
                    force.Force   = delta.Unit * forceMagnitude(distance)
                    force.Enabled = true
                end)
            end
        end
    end

    -- cleanup stale
    local stale = {}
    for part in pairs(State.Forces) do
        if not seen[part] or not part.Parent or part.Anchored then
            table.insert(stale, part)
        end
    end
    for _, part in ipairs(stale) do releasePart(part) end

    -- cleanup ownership orphan
    local orphan = {}
    for part in pairs(State.Owned) do
        if not seen[part] or not part.Parent then
            table.insert(orphan, part)
        end
    end
    for _, part in ipairs(orphan) do releasePart(part) end
end)

-- ==========================================================
--  TOGGLE
-- ==========================================================
local function setActive(active)
    State.Active = active
    refreshUI()
    if not active then cleanupAll() end
end

if toggleBtn then
    toggleBtn.MouseButton1Click:Connect(function()
        setActive(not State.Active)
    end)
end

UserInputService.InputBegan:Connect(function(input, gp)
    if gp then return end
    if input.KeyCode == CONFIG.Keybind then
        setActive(not State.Active)
    end
end)

-- ==========================================================
--  CHARACTER LIFECYCLE (efek TETAP aktif setelah respawn)
-- ==========================================================
local function bindChar(char)
    State.Char = char
    State.HRP  = char:WaitForChild("HumanoidRootPart", 10)
end

local function watchHumanoid(char)
    local hum = char:WaitForChild("Humanoid", 5)
    if hum then
        hum.Died:Connect(function()
            -- JANGAN State.Active = false
            -- cukup lepas ownership + force agar tidak error,
            -- tapi State.Active tetap true → otomatis lanjut setelah respawn
            cleanupAll()
        end)
    end
end

if LP.Character then
    bindChar(LP.Character)
    task.spawn(watchHumanoid, LP.Character)
end

LP.CharacterAdded:Connect(function(char)
    task.wait(0.2)
    bindChar(char)
    watchHumanoid(char)
    -- State.Active masih true → loop otomatis resume
end)

refreshUI()
