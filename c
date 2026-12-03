--[[
    Script: Repulsion Field (Client-Side)
    Penempatan: StarterPlayer > StarterPlayerScripts (LocalScript)
    Fungsi: Mendorong semua objek unanchored di sekitar pemain menjauh.
]]

-- === KONFIGURASI ===
local FIELD_RADIUS = 30       -- Jarak jangkauan medan tolak (dalam studs)
local FORCE_STRENGTH = 500    -- Kekuatan gaya dorong (semakin besar, semakin kuat)
local UPDATE_RATE = 0.1       -- Seberapa sering gaya diperbarui (detik)

-- === LAYANAN & VARIABEL ===
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local LocalPlayer = Players.LocalPlayer
local Character = LocalPlayer.Character or LocalPlayer.CharacterAdded:Wait()
local HumanoidRootPart = Character:WaitForChild("HumanoidRootPart")

-- Tabel untuk menyimpan referensi ke VectorForce yang aktif
local activeForces = {}

-- === FUNGSI UNTUK MENERAPKAN GAYA ===
local function applyRepulsionForce(part)
    -- Abaikan jika part bukan BasePart, sudah di-anchor, atau bagian dari karakter pemain
    if not part:IsA("BasePart") or part.Anchored then return end
    if part:IsDescendantOf(Character) then return end

    -- Hitung jarak antara part dan pemain
    local distance = (part.Position - HumanoidRootPart.Position).Magnitude
    if distance > FIELD_RADIUS or distance < 0.1 then return end

    -- Hitung arah dorongan (dari pemain ke part)
    local direction = (part.Position - HumanoidRootPart.Position).Unit

    -- Hitung besaran gaya berdasarkan jarak (semakin dekat, semakin kuat)
    local forceMagnitude = FORCE_STRENGTH * (1 - (distance / FIELD_RADIUS))
    local forceVector = direction * forceMagnitude

    -- Cari atau buat VectorForce untuk part ini
    local forceAttachment = part:FindFirstChild("RepulsionForceAttachment")
    local vectorForce = part:FindFirstChild("RepulsionVectorForce")

    if not forceAttachment then
        forceAttachment = Instance.new("Attachment")
        forceAttachment.Name = "RepulsionForceAttachment"
        forceAttachment.Parent = part
    end

    if not vectorForce then
        vectorForce = Instance.new("VectorForce")
        vectorForce.Name = "RepulsionVectorForce"
        vectorForce.Attachment0 = forceAttachment
        vectorForce.RelativeTo = Enum.ActuatorRelativeTo.World
        vectorForce.ApplyAtCenterOfMass = true
        vectorForce.Parent = part
    end

    -- Perbarui gaya
    vectorForce.Force = forceVector
    vectorForce.Enabled = true

    -- Simpan referensi agar bisa dibersihkan nanti
    activeForces[part] = vectorForce
end

-- === FUNGSI UNTUK MEMBERSIHKAN GAYA ===
local function removeRepulsionForce(part)
    if activeForces[part] then
        activeForces[part]:Destroy()
        activeForces[part] = nil
    end
    local attachment = part:FindFirstChild("RepulsionForceAttachment")
    if attachment then attachment:Destroy() end
end

-- === LOOP UTAMA ===
-- Gunakan Heartbeat untuk pembaruan yang lebih halus
local heartbeatConnection
heartbeatConnection = RunService.Heartbeat:Connect(function()
    -- Perbarui karakter jika perlu
    if not Character or not Character.Parent then
        Character = LocalPlayer.Character
        if Character then
            HumanoidRootPart = Character:WaitForChild("HumanoidRootPart")
        end
        return
    end

    -- Kumpulkan semua BasePart unanchored di workspace (kecuali karakter)
    local allParts = Workspace:GetDescendants()
    for _, part in ipairs(allParts) do
        if part:IsA("BasePart") and not part.Anchored and not part:IsDescendantOf(Character) then
            applyRepulsionForce(part)
        end
    end

    -- Bersihkan gaya dari part yang sudah tidak valid (misalnya, di-anchor atau dihapus)
    for part, force in pairs(activeForces) do
        if not part.Parent or part.Anchored then
            removeRepulsionForce(part)
        end
    end
end)

-- === PEMBERSIHAN SAAT KARAKTER MATI / RESPAWN ===
LocalPlayer.CharacterAdded:Connect(function(newCharacter)
    -- Hentikan loop lama
    if heartbeatConnection then
        heartbeatConnection:Disconnect()
    end
    -- Bersihkan semua gaya yang tersisa
    for part, _ in pairs(activeForces) do
        removeRepulsionForce(part)
    end
    activeForces = {}
    -- Atur ulang karakter
    Character = newCharacter
    HumanoidRootPart = Character:WaitForChild("HumanoidRootPart")
    -- Mulai ulang loop (Anda bisa memanggil fungsi setup ulang di sini)
end)
