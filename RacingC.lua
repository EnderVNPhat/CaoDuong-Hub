--[[
    BF Size Customizer - Blox Fruits
    Icy Blue GUI
    Body & Weapon scaling
    Handles R6 + R15 rigs
]]--

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

-- cleanup old
local old = playerGui:FindFirstChild("BFSizeCustomizer")
if old then old:Destroy() end

--============================================================
-- CONFIG
--============================================================
local CONFIG = {
    BodyScales = {
        Overall     = 1,
        Head        = 1,
        Torso       = 1,
        Arms        = 1,
        Legs        = 1,
        Accessories = 1,
    },
    WeaponScales = {},   -- [toolName] = scale
    AutoApply = true,
}

-- original size cache: [part] = originalSize
local originalSizes = setmetatable({}, {__mode = "k"})

--============================================================
-- COLORS — Icy Blue
--============================================================
local C = {
    bg          = Color3.fromRGB(10,  22,  40),
    bgGradient1 = Color3.fromRGB(16,  36,  62),
    bgGradient2 = Color3.fromRGB(8,   18,  34),
    panel       = Color3.fromRGB(20,  40,  66),
    panelLight  = Color3.fromRGB(30,  58,  92),
    accent      = Color3.fromRGB(0,   200, 255),
    accentDark  = Color3.fromRGB(0,   140, 200),
    accentGlow  = Color3.fromRGB(120, 230, 255),
    text        = Color3.fromRGB(220, 240, 255),
    textDim     = Color3.fromRGB(140, 185, 225),
    border      = Color3.fromRGB(50,  105, 160),
    knob        = Color3.fromRGB(190, 240, 255),
}

--============================================================
-- UI HELPERS
--============================================================
local function create(className, props, children)
    local inst = Instance.new(className)
    for k, v in pairs(props) do
        if k ~= "Parent" then inst[k] = v end
    end
    if children then
        for _, c in ipairs(children) do
            c.Parent = inst
        end
    end
    if props.Parent then inst.Parent = props.Parent end
    return inst
end

--============================================================
-- MAIN SCREEN GUI
--============================================================
local gui = create("ScreenGui", {
    Name = "BFSizeCustomizer",
    ResetOnSpawn = false,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
    Parent = playerGui,
})

local main = create("Frame", {
    Name = "Main",
    Size = UDim2.new(0, 560, 0, 460),
    Position = UDim2.new(0.5, -280, 0.5, -230),
    BackgroundColor3 = C.bg,
    BorderSizePixel = 0,
    Parent = gui,
})

create("UICorner", {CornerRadius = UDim.new(0, 14), Parent = main})

create("UIGradient", {
    Rotation = 90,
    Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, C.bgGradient1),
        ColorSequenceKeypoint.new(1, C.bgGradient2),
    }),
    Parent = main,
})

create("UIStroke", {
    Color = C.accent,
    Thickness = 1.5,
    Transparency = 0.35,
    Parent = main,
})

--============================================================
-- HEADER
--============================================================
local header = create("Frame", {
    Name = "Header",
    Size = UDim2.new(1, 0, 0, 44),
    BackgroundColor3 = C.panel,
    BackgroundTransparency = 0.3,
    BorderSizePixel = 0,
    Parent = main,
})

create("UICorner", {CornerRadius = UDim.new(0, 14), Parent = header})

-- frost line at bottom of header
create("Frame", {
    Size = UDim2.new(1, -20, 0, 1),
    Position = UDim2.new(0, 10, 1, -1),
    BackgroundColor3 = C.accent,
    BackgroundTransparency = 0.6,
    BorderSizePixel = 0,
    Parent = header,
})

local title = create("TextLabel", {
    Size = UDim2.new(1, -100, 1, 0),
    Position = UDim2.new(0, 18, 0, 0),
    BackgroundTransparency = 1,
    Text = "❄  BF SIZE CUSTOMIZER",
    TextColor3 = C.accentGlow,
    Font = Enum.Font.GothamBold,
    TextSize = 15,
    TextXAlignment = Enum.TextXAlignment.Left,
    Parent = header,
})

-- minimize button
local minimizeBtn = create("TextButton", {
    Size = UDim2.new(0, 32, 0, 32),
    Position = UDim2.new(1, -74, 0.5, -16),
    BackgroundColor3 = C.panelLight,
    BorderSizePixel = 0,
    Text = "—",
    TextColor3 = C.text,
    Font = Enum.Font.GothamBold,
    TextSize = 16,
    Parent = header,
})
create("UICorner", {CornerRadius = UDim.new(0, 8), Parent = minimizeBtn})

-- close button
local closeBtn = create("TextButton", {
    Size = UDim2.new(0, 32, 0, 32),
    Position = UDim2.new(1, -38, 0.5, -16),
    BackgroundColor3 = Color3.fromRGB(180, 60, 80),
    BorderSizePixel = 0,
    Text = "×",
    TextColor3 = C.text,
    Font = Enum.Font.GothamBold,
    TextSize = 18,
    Parent = header,
})
create("UICorner", {CornerRadius = UDim.new(0, 8), Parent = closeBtn})

closeBtn.MouseButton1Click:Connect(function()
    gui:Destroy()
end)

--============================================================
-- TABS BAR
--============================================================
local tabBar = create("Frame", {
    Name = "TabBar",
    Size = UDim2.new(1, 0, 0, 38),
    Position = UDim2.new(0, 0, 0, 44),
    BackgroundColor3 = C.panel,
    BackgroundTransparency = 0.55,
    BorderSizePixel = 0,
    Parent = main,
})

local tabHolder = create("Frame", {
    Size = UDim2.new(1, -20, 1, 0),
    Position = UDim2.new(0, 10, 0, 0),
    BackgroundTransparency = 1,
    Parent = tabBar,
})
create("UIListLayout", {
    FillDirection = Enum.FillDirection.Horizontal,
    HorizontalAlignment = Enum.HorizontalAlignment.Left,
    VerticalAlignment = Enum.VerticalAlignment.Center,
    Padding = UDim.new(0, 6),
    Parent = tabHolder,
})

local TABS = {"Body", "Weapons", "Settings"}
local tabButtons = {}
local tabPages = {}
local activeTab = "Body"

local contentArea = create("Frame", {
    Name = "Content",
    Size = UDim2.new(1, -20, 1, -44 - 38 - 20),
    Position = UDim2.new(0, 10, 0, 44 + 38 + 10),
    BackgroundColor3 = C.panel,
    BackgroundTransparency = 0.4,
    BorderSizePixel = 0,
    Parent = main,
})
create("UICorner", {CornerRadius = UDim.new(0, 10), Parent = contentArea})

local function switchTab(name)
    activeTab = name
    for n, btn in pairs(tabButtons) do
        if n == name then
            btn.BackgroundColor3 = C.accentDark
            btn.TextColor3 = C.accentGlow
        else
            btn.BackgroundColor3 = C.panelLight
            btn.TextColor3 = C.textDim
        end
    end
    for n, page in pairs(tabPages) do
        page.Visible = (n == name)
    end
end

for _, name in ipairs(TABS) do
    local btn = create("TextButton", {
        Size = UDim2.new(0, 110, 0, 28),
        BackgroundColor3 = C.panelLight,
        BorderSizePixel = 0,
        Text = name:upper(),
        TextColor3 = C.textDim,
        Font = Enum.Font.GothamBold,
        TextSize = 12,
        AutoButtonColor = false,
        Parent = tabHolder,
    })
    create("UICorner", {CornerRadius = UDim.new(0, 6), Parent = btn})
    tabButtons[name] = btn

    btn.MouseButton1Click:Connect(function()
        switchTab(name)
    end)

    local page = create("ScrollingFrame", {
        Name = name .. "Page",
        Size = UDim2.new(1, -16, 1, -16),
        Position = UDim2.new(0, 8, 0, 8),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ScrollBarThickness = 4,
        ScrollBarImageColor3 = C.accent,
        CanvasSize = UDim2.new(0, 0, 0, 0),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        Parent = contentArea,
    })
    create("UIListLayout", {
        Padding = UDim.new(0, 8),
        SortOrder = Enum.SortOrder.LayoutOrder,
        Parent = page,
    })
    tabPages[name] = page
end

--============================================================
-- SLIDER FACTORY
--============================================================
local function createSlider(parent, opts)
    local label       = opts.Label       or "Slider"
    local minVal      = opts.Min         or 0
    local maxVal      = opts.Max         or 3
    local defaultVal  = opts.Default     or 1
    local suffix      = opts.Suffix      or "x"
    local order       = opts.Order       or 0
    local onChange    = opts.OnChange

    local row = create("Frame", {
        Size = UDim2.new(1, -16, 0, 46),
        BackgroundColor3 = C.bg,
        BackgroundTransparency = 0.5,
        BorderSizePixel = 0,
        LayoutOrder = order,
        Parent = parent,
    })
    create("UICorner", {CornerRadius = UDim.new(0, 8), Parent = row})

    local lbl = create("TextLabel", {
        Size = UDim2.new(1, -16, 0, 18),
        Position = UDim2.new(0, 10, 0, 5),
        BackgroundTransparency = 1,
        Text = label,
        TextColor3 = C.text,
        Font = Enum.Font.GothamMedium,
        TextSize = 13,
        TextXAlignment = Enum.TextXAlignment.Left,
        Parent = row,
    })

    local valLbl = create("TextLabel", {
        Size = UDim2.new(0, 70, 0, 18),
        Position = UDim2.new(1, -80, 0, 5),
        BackgroundTransparency = 1,
        Text = string.format("%.2f%s", defaultVal, suffix),
        TextColor3 = C.accent,
        Font = Enum.Font.GothamBold,
        TextSize = 13,
        TextXAlignment = Enum.TextXAlignment.Right,
        Parent = row,
    })

    local track = create("Frame", {
        Size = UDim2.new(1, -20, 0, 6),
        Position = UDim2.new(0, 10, 1, -14),
        BackgroundColor3 = C.panelLight,
        BorderSizePixel = 0,
        Parent = row,
    })
    create("UICorner", {CornerRadius = UDim.new(1, 0), Parent = track})

    local fill = create("Frame", {
        Size = UDim2.new(0, 0, 1, 0),
        BackgroundColor3 = C.accent,
        BorderSizePixel = 0,
        Parent = track,
    })
    create("UICorner", {CornerRadius = UDim.new(1, 0), Parent = fill})

    local knob = create("Frame", {
        Size = UDim2.new(0, 14, 0, 14),
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(0, 0, 0.5, 0),
        BackgroundColor3 = C.knob,
        BorderSizePixel = 0,
        Parent = track,
    })
    create("UICorner", {CornerRadius = UDim.new(1, 0), Parent = knob})
    create("UIStroke", {Color = C.accent, Thickness = 1.5, Parent = knob})

    local value = defaultVal
    local dragging = false

    local function updateUI()
        local pct = (value - minVal) / (maxVal - minVal)
        pct = math.clamp(pct, 0, 1)
        fill.Size = UDim2.new(pct, 0, 1, 0)
        knob.Position = UDim2.new(pct, 0, 0.5, 0)
        valLbl.Text = string.format("%.2f%s", value, suffix)
    end

    local function setFromX(x)
        local absX = track.AbsolutePosition.X
        local width = track.AbsoluteSize.X
        local pct = math.clamp((x - absX) / width, 0, 1)
        value = minVal + (maxVal - minVal) * pct
        -- snap to 0.05 for smoothness
        value = math.floor(value / 0.05 + 0.5) * 0.05
        updateUI()
        if onChange then onChange(value) end
    end

    track.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            setFromX(input.Position.X)
        end
    end)

    UserInputService.InputChanged:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement
                     or input.UserInputType == Enum.UserInputType.Touch) then
            setFromX(input.Position.X)
        end
    end)

    UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
            dragging = false
        end
    end)

    updateUI()

    return {
        set = function(v)
            value = math.clamp(v, minVal, maxVal)
            updateUI()
            if onChange then onChange(value) end
        end,
        get = function() return value end,
    }
end

--============================================================
-- BODY SCALING LOGIC
--============================================================
local function getBodyParts(char)
    local parts = {
        Head = {},
        Torso = {},
        Arms = {},
        Legs = {},
        Accessories = {},
    }
    -- head
    local head = char:FindFirstChild("Head")
    if head and head:IsA("BasePart") then table.insert(parts.Head, head) end

    -- torso (R6 + R15)
    for _, n in ipairs({"Torso", "UpperTorso", "LowerTorso"}) do
        local p = char:FindFirstChild(n)
        if p and p:IsA("BasePart") then table.insert(parts.Torso, p) end
    end

    -- arms
    for _, n in ipairs({"Left Arm", "Right Arm", "LeftUpperArm", "RightUpperArm",
                        "LeftLowerArm", "RightLowerArm", "LeftHand", "RightHand"}) do
        local p = char:FindFirstChild(n)
        if p and p:IsA("BasePart") then table.insert(parts.Arms, p) end
    end

    -- legs
    for _, n in ipairs({"Left Leg", "Right Leg", "LeftUpperLeg", "RightUpperLeg",
                        "LeftLowerLeg", "RightLowerLeg", "LeftFoot", "RightFoot"}) do
        local p = char:FindFirstChild(n)
        if p and p:IsA("BasePart") then table.insert(parts.Legs, p) end
    end

    -- accessories (hats, etc)
    for _, d in ipairs(char:GetDescendants()) do
        if d:IsA("Accoutrement") or d:IsA("Accessory") then
            for _, p in ipairs(d:GetDescendants()) do
                if p:IsA("BasePart") then table.insert(parts.Accessories, p) end
            end
        end
    end

    return parts
end

local function scalePart(part, scale)
    if not part or not part:IsA("BasePart") then return end
    if not originalSizes[part] then
        originalSizes[part] = part.Size
    end
    part.Size = originalSizes[part] * scale
end

local function applyBodyScales()
    local char = player.Character
    if not char then return end
    local parts = getBodyParts(char)
    local overall = CONFIG.BodyScales.Overall

    for _, p in ipairs(parts.Head) do
        scalePart(p, CONFIG.BodyScales.Head * overall)
    end
    for _, p in ipairs(parts.Torso) do
        scalePart(p, CONFIG.BodyScales.Torso * overall)
    end
    for _, p in ipairs(parts.Arms) do
        scalePart(p, CONFIG.BodyScales.Arms * overall)
    end
    for _, p in ipairs(parts.Legs) do
        scalePart(p, CONFIG.BodyScales.Legs * overall)
    end
    for _, p in ipairs(parts.Accessories) do
        scalePart(p, CONFIG.BodyScales.Accessories * overall)
    end
end

--============================================================
-- WEAPON SCALING LOGIC
--============================================================
local function scaleTool(tool, scale)
    if not tool then return end
    for _, part in ipairs(tool:GetDescendants()) do
        if part:IsA("BasePart") then
            scalePart(part, scale)
        end
    end
end

local function applyWeaponScales()
    local containers = {player:FindFirstChild("Backpack")}
    if player.Character then table.insert(containers, player.Character) end

    for _, container in ipairs(containers) do
        if container then
            for _, tool in ipairs(container:GetChildren()) do
                if tool:IsA("Tool") then
                    local scale = CONFIG.WeaponScales[tool.Name] or 1
                    if scale ~= 1 then
                        scaleTool(tool, scale)
                    end
                end
            end
        end
    end
end

local function applyAll()
    applyBodyScales()
    applyWeaponScales()
end

--============================================================
-- BODY TAB
--============================================================
do
    local page = tabPages["Body"]

    createSlider(page, {
        Label = "Overall", Min = 0.5, Max = 3.0, Default = 1.0,
        Order = 1,
        OnChange = function(v)
            CONFIG.BodyScales.Overall = v
            if CONFIG.AutoApply then applyBodyScales() end
        end,
    })
    createSlider(page, {
        Label = "Head", Min = 0.3, Max = 4.0, Default = 1.0,
        Order = 2,
        OnChange = function(v)
            CONFIG.BodyScales.Head = v
            if CONFIG.AutoApply then applyBodyScales() end
        end,
    })
    createSlider(page, {
        Label = "Torso", Min = 0.3, Max = 4.0, Default = 1.0,
        Order = 3,
        OnChange = function(v)
            CONFIG.BodyScales.Torso = v
            if CONFIG.AutoApply then applyBodyScales() end
        end,
    })
    createSlider(page, {
        Label = "Arms", Min = 0.3, Max = 4.0, Default = 1.0,
        Order = 4,
        OnChange = function(v)
            CONFIG.BodyScales.Arms = v
            if CONFIG.AutoApply then applyBodyScales() end
        end,
    })
    createSlider(page, {
        Label = "Legs", Min = 0.3, Max = 4.0, Default = 1.0,
        Order = 5,
        OnChange = function(v)
            CONFIG.BodyScales.Legs = v
            if CONFIG.AutoApply then applyBodyScales() end
        end,
    })
    createSlider(page, {
        Label = "Accessories (hats, gear)", Min = 0.3, Max = 4.0, Default = 1.0,
        Order = 6,
        OnChange = function(v)
            CONFIG.BodyScales.Accessories = v
            if CONFIG.AutoApply then applyBodyScales() end
        end,
    })

    -- reset button
    local resetBody = create("TextButton", {
        Size = UDim2.new(0, 140, 0, 32),
        BackgroundColor3 = C.accentDark,
        BorderSizePixel = 0,
        Text = "RESET BODY",
        TextColor3 = C.text,
        Font = Enum.Font.GothamBold,
        TextSize = 12,
        LayoutOrder = 10,
        Parent = page,
    })
    create("UICorner", {CornerRadius = UDim.new(0, 8), Parent = resetBody})
    resetBody.MouseButton1Click:Connect(function()
        CONFIG.BodyScales = {Overall = 1, Head = 1, Torso = 1, Arms = 1, Legs = 1, Accessories = 1}
        local char = player.Character
        if char then
            for _, p in pairs(originalSizes) do
                -- nothing, just re-apply with scale 1
            end
            local parts = getBodyParts(char)
            for _, group in pairs(parts) do
                for _, p in ipairs(group) do
                    if originalSizes[p] then
                        p.Size = originalSizes[p]
                    end
                end
            end
        end
    end)
end

--============================================================
-- WEAPONS TAB
--============================================================
local weaponRows = {}
local weaponsPage = tabPages["Weapons"]

local refreshBtn = create("TextButton", {
    Size = UDim2.new(0, 160, 0, 30),
    BackgroundColor3 = C.accentDark,
    BorderSizePixel = 0,
    Text = "↻ REFRESH LIST",
    TextColor3 = C.text,
    Font = Enum.Font.GothamBold,
    TextSize = 12,
    LayoutOrder = 0,
    Parent = weaponsPage,
})
create("UICorner", {CornerRadius = UDim.new(0, 8), Parent = refreshBtn})

local function rebuildWeaponList()
    for _, row in ipairs(weaponRows) do row:Destroy() end
    weaponRows = {}

    local seen = {}
    local containers = {player:FindFirstChild("Backpack")}
    if player.Character then table.insert(containers, player.Character) end

    local idx = 1
    for _, container in ipairs(containers) do
        if container then
            for _, tool in ipairs(container:GetChildren()) do
                if tool:IsA("Tool") and not seen[tool.Name] then
                    seen[tool.Name] = true

                    local row = create("Frame", {
                        Size = UDim2.new(1, -8, 0, 44),
                        BackgroundColor3 = C.bg,
                        BackgroundTransparency = 0.5,
                        BorderSizePixel = 0,
                        LayoutOrder = idx,
                        Parent = weaponsPage,
                    })
                    create("UICorner", {CornerRadius = UDim.new(0, 8), Parent = row})
                    idx += 1

                   
