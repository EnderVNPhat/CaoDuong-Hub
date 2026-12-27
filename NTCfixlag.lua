--[[
    BF Lag Fixer - Blox Fruits
    Client-side visual hider — kills render load
    Simple ON/OFF toggle
    Game UI / Blox Fruits GUI untouched
]]--

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local old = playerGui:FindFirstChild("BFLagFixer")
if old then old:Destroy() end

--============================================================
-- STATE
--============================================================
local enabled = false
local hiddenParts   = setmetatable({}, {__mode = "k"})
local hiddenEffects = setmetatable({}, {__mode = "k"})

local EFFECT_CLASSES = {
    ParticleEmitter = true,
    Trail           = true,
    Beam            = true,
    Smoke           = true,
    Fire            = true,
    Sparkles        = true,
    Highlight       = true,
    PointLight      = true,
    SpotLight       = true,
    SurfaceLight    = true,
}

--============================================================
-- CORE
--============================================================
local function hideOne(d)
    if d:IsA("BasePart") then
        if hiddenParts[d] == nil then
            hiddenParts[d] = d.LocalTransparencyModifier
        end
        d.LocalTransparencyModifier = 1
    elseif EFFECT_CLASSES[d.ClassName] then
        if hiddenEffects[d] == nil then
            hiddenEffects[d] = d.Enabled
        end
        d.Enabled = false
    end
end

local function hideAll()
    local count = 0
    for _, d in ipairs(Workspace:GetDescendants()) do
        if d:IsA("BasePart") or EFFECT_CLASSES[d.ClassName] then
            hideOne(d)
            count = count + 1
        end
    end
    print(string.format("[BFLagFixer] hid %d objects", count))
end

local function restoreAll()
    for p, orig in pairs(hiddenParts) do
        if p.Parent then
            p.LocalTransparencyModifier = orig
        end
    end
    for e, orig in pairs(hiddenEffects) do
        if e.Parent then
            e.Enabled = orig
        end
    end
    hiddenParts   = setmetatable({}, {__mode = "k"})
    hiddenEffects = setmetatable({}, {__mode = "k"})
    print("[BFLagFixer] restored")
end

local function setEnabled(state)
    enabled = state
    if enabled then
        hideAll()
    else
        restoreAll()
    end
end

-- catch new spawns (characters, mobs, fruit, drops, effects)
Workspace.DescendantAdded:Connect(function(d)
    if enabled then
        hideOne(d)
    end
end)

--============================================================
-- GUI
--============================================================
local gui = Instance.new("ScreenGui")
gui.Name = "BFLagFixer"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = playerGui

local C = {
    bg        = Color3.fromRGB(10, 22, 40),
    accent    = Color3.fromRGB(0, 200, 255),
    accentOn  = Color3.fromRGB(60, 220, 255),
    accentOff = Color3.fromRGB(50, 70, 100),
    textDim   = Color3.fromRGB(140, 185, 225),
    knob      = Color3.fromRGB(230, 245, 255),
}

local frame = Instance.new("Frame")
frame.Size = UDim2.new(0, 260, 0, 84)
frame.Position = UDim2.new(0, 20, 0, 20)
frame.BackgroundColor3 = C.bg
frame.BorderSizePixel = 0
frame.Parent = gui

local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 12)
corner.Parent = frame

local stroke = Instance.new("UIStroke")
stroke.Color = C.accent
stroke.Thickness = 1.5
stroke.Transparency = 0.4
stroke.Parent = frame

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -20, 0, 22)
title.Position = UDim2.new(0, 12, 0, 8)
title.BackgroundTransparency = 1
title.Text = "❄  BF LAG FIXER"
title.TextColor3 = C.accent
title.Font = Enum.Font.GothamBold
title.TextSize = 14
title.TextXAlignment = Enum.TextXAlignment.Left
title.Parent = frame

local status = Instance.new("TextLabel")
status.Size = UDim2.new(1, -100, 0, 20)
status.Position = UDim2.new(0, 12, 0, 34)
status.BackgroundTransparency = 1
status.Text = "OFF — world visible"
status.TextColor3 = C.textDim
status.Font = Enum.Font.Gotham
status.TextSize = 12
status.TextXAlignment = Enum.TextXAlignment.Left
status.Parent = frame

local switchBg = Instance.new("Frame")
switchBg.Size = UDim2.new(0, 62, 0, 30)
switchBg.Position = UDim2.new(1, -74, 0, 42)
switchBg.BackgroundColor3 = C.accentOff
switchBg.BorderSizePixel = 0
switchBg.Parent = frame

local switchCorner = Instance.new("UICorner")
switchCorner.CornerRadius = UDim.new(1, 0)
switchCorner.Parent = switchBg

local knob = Instance.new("Frame")
knob.Size = UDim2.new(0, 26, 0, 26)
knob.Position = UDim2.new(0, 2, 0.5, -13)
knob.BackgroundColor3 = C.knob
knob.BorderSizePixel = 0
knob.Parent = switchBg

local knobCorner = Instance.new("UICorner")
knobCorner.CornerRadius = UDim.new(1, 0)
knobCorner.Parent = knob

local knobStroke = Instance.new("UIStroke")
knobStroke.Color = C.accent
knobStroke.Thickness = 1.5
knobStroke.Parent = knob

local clickArea = Instance.new("TextButton")
clickArea.Size = UDim2.new(1, 0, 1, 0)
clickArea.BackgroundTransparency = 1
clickArea.Text = ""
clickArea.Parent = switchBg

clickArea.MouseButton1Click:Connect(function()
    setEnabled(not enabled)
    if enabled then
        switchBg.BackgroundColor3 = C.accentOn
        knob.Position = UDim2.new(1, -28, 0.5, -13)
        status.Text = "ON — world hidden"
        status.TextColor3 = C.accent
    else
        switchBg.BackgroundColor3 = C.accentOff
        knob.Position = UDim2.new(0, 2, 0.5, -13)
        status.Text = "OFF — world visible"
        status.TextColor3 = C.textDim
    end
end)

-- drag
local dragging, dragStart, startPos = false, nil, nil
title.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
    or input.UserInputType == Enum.UserInputType.Touch then
        dragging = true
        dragStart = input.Position
        startPos = frame.Position
    end
end)
UserInputService.InputChanged:Connect(function(input)
    if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement
                 or input.UserInputType == Enum.UserInputType.Touch) then
        local d = input.Position - dragStart
        frame.Position = UDim2.new(
            startPos.X.Scale, startPos.X.Offset + d.X,
            startPos.Y.Scale, startPos.Y.Offset + d.Y
        )
    end
end)
UserInputService.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
    or input.UserInputType == Enum.UserInputType.Touch then
        dragging = false
    end
end)

-- cleanup on gui destroy
gui.Destroying:Connect(function()
    if enabled then restoreAll() end
end)

print("[BFLagFixer] loaded. toggle to hide all visuals.")
