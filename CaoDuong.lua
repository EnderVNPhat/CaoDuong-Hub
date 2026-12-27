--[[
    BF Size Customizer v2 - Blox Fruits
    Icy Blue GUI
    - Body scaling: works with ALL fruit transformations
    - Weapon scaling: full mesh support
    - Overall max x50
    - Hide: RightShift keybind + floating ❄ toggle
]]--

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

for _, name in ipairs({"BFSizeCustomizer", "BFSizeToggle"}) do
    local old = playerGui:FindFirstChild(name)
    if old then old:Destroy() end
end

--============================================================
-- CONFIG
--============================================================
local CONFIG = {
    BodyScales = {
        Overall = 1, Head = 1, Torso = 1,
        Arms = 1, Legs = 1, Accessories = 1,
    },
    WeaponScales = {},
    AutoApply = true,
}

local gameBaseSizes = setmetatable({}, {__mode = "k"})
local appliedScales = setmetatable({}, {__mode = "k"})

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
    knob        = Color3.fromRGB(190, 240, 255),
}

local function create(className, props)
    local inst = Instance.new(className)
    for k, v in pairs(props) do
        if k ~= "Parent" then inst[k] = v end
    end
    if props.Parent then inst.Parent = props.Parent end
    return inst
end

--============================================================
-- MAIN GUI
--============================================================
local gui = create("ScreenGui", {
    Name = "BFSizeCustomizer",
    ResetOnSpawn = false,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
    Parent = playerGui,
})

local main = create("Frame", {
    Name = "Main",
    Size = UDim2.new(0, 560, 0, 470),
    Position = UDim2.new(0.5, -280, 0.5, -235),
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
    Color = C.accent, Thickness = 1.5, Transparency = 0.35, Parent = main,
})

-- Header
local header = create("Frame", {
    Name = "Header",
    Size = UDim2.new(1, 0, 0, 44),
    BackgroundColor3 = C.panel,
    BackgroundTransparency = 0.3,
    BorderSizePixel = 0,
    Parent = main,
})
create("UICorner", {CornerRadius = UDim.new(0, 14), Parent = header})
create("Frame", {
    Size = UDim2.new(1, -20, 0, 1),
    Position = UDim2.new(0, 10, 1, -1),
    BackgroundColor3 = C.accent,
    BackgroundTransparency = 0.6,
    BorderSizePixel = 0,
    Parent = header,
})
create("TextLabel", {
    Size = UDim2.new(1, -60, 1, 0),
    Position = UDim2.new(0, 18, 0, 0),
    BackgroundTransparency = 1,
    Text = "❄  BF SIZE CUSTOMIZER",
    TextColor3 = C.accentGlow,
    Font = Enum.Font.GothamBold,
    TextSize = 15,
    TextXAlignment = Enum.TextXAlignment.Left,
    Parent = header,
})

local closeBtn = create("TextButton", {
    Size = UDim2.new(0, 32, 0, 32),
    Position = UDim2.new(1, -40, 0.5, -16),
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
    local tg = playerGui:FindFirstChild("BFSizeToggle")
    if tg then tg:Destroy() end
end)

-- Drag (skips if pointer is over close button)
local dragging, dragStart, startPos = false, nil, nil

local function isOverButton(input, btn)
    local p = btn.AbsolutePosition
    local s = btn.AbsoluteSize
    local x, y = input.Position.X, input.Position.Y
    return x >= p.X and x <= p.X + s.X and y >= p.Y and y <= p.Y + s.Y
end

header.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
    or input.UserInputType == Enum.UserInputType.Touch then
        if isOverButton(input, closeBtn) then return end
        dragging = true
        dragStart = input.Position
        startPos = main.Position
    end
end)

UserInputService.InputChanged:Connect(function(input)
    if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement
                 or input.UserInputType == Enum.UserInputType.Touch) then
        local d = input.Position - dragStart
        main.Position = UDim2.new(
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

--============================================================
-- FLOATING TOGGLE + KEYBIND (fixed hide mechanism)
--============================================================
local toggleGui = create("ScreenGui", {
    Name = "BFSizeToggle",
    ResetOnSpawn = false,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
    Parent = playerGui,
})

local toggleBtn = create("TextButton", {
    Size = UDim2.new(0, 44, 0, 44),
    Position = UDim2.new(1, -64, 0, 70),
    BackgroundColor3 = C.accentDark,
    BorderSizePixel = 0,
    Text = "❄",
    TextColor3 = C.text,
    Font = Enum.Font.GothamBold,
    TextSize = 20,
    AutoButtonColor = false,
    Parent = toggleGui,
})
create("UICorner", {CornerRadius = UDim.new(1, 0), Parent = toggleBtn})
create("UIStroke", {Color = C.accent, Thickness = 1.5, Parent = toggleBtn})

toggleBtn.MouseButton1Click:Connect(function()
    main.Visible = not main.Visible
end)

UserInputService.InputBegan:Connect(function(input, gp)
    if gp then return end
    if input.KeyCode == Enum.KeyCode.RightShift then
        main.Visible = not main.Visible
    end
end)

--============================================================
-- TABS
--============================================================
local tabBar = create("Frame", {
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
    VerticalAlignment = Enum.VerticalAlignment.Center,
    Padding = UDim.new(0, 6),
    Parent = tabHolder,
})

local TABS = {"Body", "Weapons", "Settings"}
local tabButtons, tabPages = {}, {}

local contentArea = create("Frame", {
    Size = UDim2.new(1, -20, 1, -44 - 38 - 20),
    Position = UDim2.new(0, 10, 0, 44 + 38 + 10),
    BackgroundColor3 = C.panel,
    BackgroundTransparency = 0.4,
    BorderSizePixel = 0,
    Parent = main,
})
create("UICorner", {CornerRadius = UDim.new(0, 10), Parent = contentArea})

local function switchTab(name)
    for n, btn in pairs(tabButtons) do
        btn.BackgroundColor3 = (n == name) and C.accentDark or C.panelLight
        btn.TextColor3 = (n == name) and C.accentGlow or C.textDim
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

    btn.MouseButton1Click:Connect(function() switchTab(name) end)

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
    local label = opts.Label or "Slider"
    local minV = opts.Min or 0
    local maxV = opts.Max or 3
    local defaultVal = opts.Default or 1
    local suffix = opts.Suffix or "x"
    local order = opts.Order or 0
    local onChange = opts.OnChange

    local row = create("Frame", {
        Size = UDim2.new(1, -16, 0, 46),
        BackgroundColor3 = C.bg,
        BackgroundTransparency = 0.5,
        BorderSizePixel = 0,
        LayoutOrder = order,
        Parent = parent,
    })
    create("UICorner", {CornerRadius = UDim.new(0, 8), Parent = row})

    create("TextLabel", {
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
    local drag = false

    local function updateUI()
        local pct = math.clamp((value - minV) / (maxV - minV), 0, 1)
        fill.Size = UDim2.new(pct, 0, 1, 0)
        knob.Position = UDim2.new(pct, 0, 0.5, 0)
        valLbl.Text = string.format("%.2f%s", value, suffix)
    end

    local function setFromX(x)
        local ax, w = track.AbsolutePosition.X, track.AbsoluteSize.X
        local pct = math.clamp((x - ax) / w, 0, 1)
        value = minV + (maxV - minV) * pct
        local step = (maxV - minV) > 10 and 0.1 or 0.05
        value = math.floor(value / step + 0.5) * step
        value = math.clamp(value, minV, maxV)
        updateUI()
        if onChange then onChange(value) end
    end

    track.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
            drag = true
            setFromX(input.Position.X)
        end
    end)

    UserInputService.InputChanged:Connect(function(input)
        if drag and (input.UserInputType == Enum.UserInputType.MouseMovement
                  or input.UserInputType == Enum.UserInputType.Touch) then
            setFromX(input.Position.X)
        end
    end)

    UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
            drag = false
        end
    end)

    updateUI()

    return {
        set = function(v)
            value = math.clamp(v, minV, maxV)
            updateUI()
            if onChange then onChange(value) end
        end,
        get = function() return value end,
    }
end

--============================================================
-- SCALING CORE
--============================================================
local function scalePart(part, totalScale)
    if not part or not part:IsA("BasePart") then return end

    if not gameBaseSizes[part] then
        gameBaseSizes[part] = part.Size
    end
    part.Size = gameBaseSizes[part] * totalScale
    appliedScales[part] = totalScale

    for _, child in ipairs(part:GetChildren()) do
        if child:IsA("SpecialMesh") or child:IsA("Mesh") then
            if not gameBaseSizes[child] then
                gameBaseSizes[child] = child.Scale
            end
            child.Scale = gameBaseSizes[child] * totalScale
        end
    end
end

--============================================================
-- BODY SCALING (works with all transformations)
--============================================================
local function applyBodyScales()
    local char = player.Character
    if not char then return end

    local B = CONFIG.BodyScales
    local overall = B.Overall
    local handled = {}

    -- Accessories first
    for _, d in ipairs(char:GetDescendants()) do
        if d:IsA("Accessory") or d:IsA("Accoutrement") then
            for _, p in ipairs(d:GetDescendants()) do
                if p:IsA("BasePart") then
                    scalePart(p, B.Accessories * overall)
                    handled[p] = true
                end
            end
        end
    end

    -- Named body parts
    for _, d in ipairs(char:GetDescendants()) do
        if d:IsA("BasePart") and not handled[d] then
            if not d:FindFirstAncestorOfClass("Tool") then
                local n = d.Name
                if n == "Head" then
                    scalePart(d, B.Head * overall); handled[d] = true
                elseif n == "Torso" or n == "UpperTorso" or n == "LowerTorso" then
                    scalePart(d, B.Torso * overall); handled[d] = true
                elseif n:find("Arm") or n:find("Hand") then
                    scalePart(d, B.Arms * overall); handled[d] = true
                elseif n:find("Leg") or n:find("Foot") then
                    scalePart(d, B.Legs * overall); handled[d] = true
                end
            end
        end
    end

    -- Everything else (transformation bodies, unknown parts)
    for _, d in ipairs(char:GetDescendants()) do
        if d:IsA("BasePart") and not handled[d] then
            if not d:FindFirstAncestorOfClass("Tool") and d.Name ~= "HumanoidRootPart" then
                scalePart(d, overall)
                handled[d] = true
            end
        end
    end
end

--============================================================
-- WEAPON SCALING (with mesh support)
--============================================================
local function scaleTool(tool, scale)
    if not tool or not tool:IsA("Tool") then return end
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
                    scaleTool(tool, scale)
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
        Label = "Overall  (works with all fruit transformations)",
        Min = 0.5, Max = 50, Default = 1, Order = 1,
        OnChange = function(v)
            CONFIG.BodyScales.Overall = v
            if CONFIG.AutoApply then applyBodyScales() end
        end,
    })
    createSlider(page, {
        Label = "Head", Min = 0.3, Max = 3, Default = 1, Order = 2,
        OnChange = function(v)
            CONFIG.BodyScales.Head = v
            if CONFIG.AutoApply then applyBodyScales() end
        end,
    })
    createSlider(page, {
        Label = "Torso", Min = 0.3, Max = 3, Default = 1, Order = 3,
        OnChange = function(v)
            CONFIG.BodyScales.Torso = v
            if CONFIG.AutoApply then applyBodyScales() end
        end,
    })
    createSlider(page, {
        Label = "Arms", Min = 0.3, Max = 3, Default = 1, Order = 4,
        OnChange = function(v)
            CONFIG.BodyScales.Arms = v
            if CONFIG.AutoApply then applyBodyScales() end
        end,
    })
    createSlider(page, {
        Label = "Legs", Min = 0.3, Max = 3, Default = 1, Order = 5,
        OnChange = function(v)
            CONFIG.BodyScales.Legs = v
            if CONFIG.AutoApply then applyBodyScales() end
        end,
    })
    createSlider(page, {
        Label = "Accessories (hats, gear)", Min = 0.3, Max = 3, Default = 1, Order = 6,
        OnChange = function(v)
            CONFIG.BodyScales.Accessories = v
            if CONFIG.AutoApply then applyBodyScales() end
        end,
    })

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
            for _, d in ipairs(char:GetDescendants()) do
                if d:IsA("BasePart") and gameBaseSizes[d] then
                    d.Size = gameBaseSizes[d]
                    appliedScales[d] = 1
                    for _, c in ipairs(d:GetChildren()) do
                        if (c:IsA("SpecialMesh") or c:IsA("Mesh")) and gameBaseSizes[c] then
                            c.Scale = gameBaseSizes[c]
                        end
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

                    create("TextLabel", {
                        Size = UDim2.new(0, 130, 1, 0),
                        Position = UDim2.new(0, 10, 0, 0),
                        BackgroundTransparency = 1,
                        Text = tool.Name,
                        TextColor3 = C.text,
                        Font = Enum.Font.GothamMedium,
                        TextSize = 12,
                        TextXAlignment = Enum.TextXAlignment.Left,
                        TextTruncate = Enum.TextTruncate.AtEnd,
                        Parent = row,
                    })

                    local track = create("Frame", {
                        Size = UDim2.new(1, -210, 0, 6),
                        Position = UDim2.new(0, 145, 0.5, -3),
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
                        Size = UDim2.new(0, 12, 0, 12),
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        Position = UDim2.new(0, 0, 0.5, 0),
                        BackgroundColor3 = C.knob,
                        BorderSizePixel = 0,
                        Parent = track,
                    })
                    create("UICorner", {CornerRadius = UDim.new(1, 0), Parent = knob})
                    create("UIStroke", {Color = C.accent, Thickness = 1.5, Parent = knob})

                    local valLbl = create("TextLabel", {
                        Size = UDim2.new(0, 55, 1, 0),
                        Position = UDim2.new(1, -58, 0, 0),
                        BackgroundTransparency = 1,
                        Text = string.format("%.2fx", CONFIG.WeaponScales[tool.Name] or 1),
                        TextColor3 = C.accent,
                        Font = Enum.Font.GothamBold,
                        TextSize = 12,
                        TextXAlignment = Enum.TextXAlignment.Right,
                        Parent = row,
                    })

                    local minV, maxV = 0.2, 50.0
                    local val = CONFIG.WeaponScales[tool.Name] or 1.0
                    local drg2 = false

                    local function updateUI()
                        local pct = math.clamp((val - minV) / (maxV - minV), 0, 1)
                        fill.Size = UDim2.new(pct, 0, 1, 0)
                        knob.Position = UDim2.new(pct, 0, 0.5, 0)
                        valLbl.Text = string.format("%.2fx", val)
                    end

                    local function applyToAll(name, scale)
                        local cons = {player:FindFirstChild("Backpack")}
                        if player.Character then table.insert(cons, player.Character) end
                        for _, c in ipairs(cons) do
                            if c then
                                for _, t in ipairs(c:GetChildren()) do
                                    if t:IsA("Tool") and t.Name == name then
                                        scaleTool(t, scale)
                                    end
                                end
                            end
                        end
                    end

                    local function setFromX(x)
                        local ax, w = track.AbsolutePosition.X, track.AbsoluteSize.X
                        local pct = math.clamp((x - ax) / w, 0, 1)
                        val = minV + (maxV - minV) * pct
                        val = math.floor(val / 0.05 + 0.5) * 0.05
                        val = math.clamp(val, minV, maxV)
                        CONFIG.WeaponScales[tool.Name] = val
                        updateUI()
                        applyToAll(tool.Name, val)
                    end

                    track.InputBegan:Connect(function(input)
                        if input.UserInputType == Enum.UserInputType.MouseButton1
                        or input.UserInputType == Enum.UserInputType.Touch then
                            drg2 = true
                            setFromX(input.Position.X)
                        end
                    end)
                    UserInputService.InputChanged:Connect(function(input)
                        if drg2 and (input.UserInputType == Enum.UserInputType.MouseMovement
                                   or input.UserInputType == Enum.UserInputType.Touch) then
                            setFromX(input.Position.X)
                        end
                    end)
                    UserInputService.InputEnded:Connect(function(input)
                        if input.UserInputType == Enum.UserInputType.MouseButton1
                        or input.UserInputType == Enum.UserInputType.Touch then
                            drg2 = false
                        end
                    end)

                    updateUI()
                    table.insert(weaponRows, row)
                end
            end
        end
    end

    if #weaponRows == 0 then
        local empty = create("TextLabel", {
            Size = UDim2.new(1, 0, 0, 40),
            BackgroundTransparency = 1,
            Text = "No tools found. Equip or pick up a weapon first.",
            TextColor3 = C.textDim,
            Font = Enum.Font.Gotham,
            TextSize = 12,
            LayoutOrder = 1,
            Parent = weaponsPage,
        })
        table.insert(weaponRows, empty)
    end
end

refreshBtn.MouseButton1Click:Connect(rebuildWeaponList)

local resetWeapons = create("TextButton", {
    Size = UDim2.new(0, 160, 0, 30),
    BackgroundColor3 = Color3.fromRGB(140, 40, 60),
    BorderSizePixel = 0,
    Text = "RESET ALL WEAPONS",
    TextColor3 = C.text,
    Font = Enum.Font.GothamBold,
    TextSize = 12,
    LayoutOrder = 9999,
    Parent = weaponsPage,
})
create("UICorner", {CornerRadius = UDim.new(0, 8), Parent = resetWeapons})
resetWeapons.MouseButton1Click:Connect(function()
    for name, _ in pairs(CONFIG.WeaponScales) do
        CONFIG.WeaponScales[name] = 1
    end
    local containers = {player:FindFirstChild("Backpack")}
    if player.Character then table.insert(containers, player.Character) end
    for _, c in ipairs(containers) do
        if c then
            for _, t in ipairs(c:GetChildren()) do
                if t:IsA("Tool") then
                    for _, p in ipairs(t:GetDescendants()) do
                        if p:IsA("BasePart") and gameBaseSizes[p] then
                            p.Size = gameBaseSizes[p]
                            appliedScales[p] = 1
                            for _, ch in ipairs(p:GetChildren()) do
                                if (ch:IsA("SpecialMesh") or ch:IsA("Mesh")) and gameBaseSizes[ch] then
                                    ch.Scale = gameBaseSizes[ch]
                                end
                            end
                        end
                    end
                end
            end
        end
    end
    rebuildWeaponList()
end)

rebuildWeaponList()

--============================================================
-- SETTINGS TAB
--============================================================
do
    local page = tabPages["Settings"]

    local autoRow = create("Frame", {
        Size = UDim2.new(1, -16, 0, 40),
        BackgroundColor3 = C.bg,
        BackgroundTransparency = 0.5,
        BorderSizePixel = 0,
        LayoutOrder = 1,
        Parent = page,
    })
    create("UICorner", {CornerRadius = UDim.new(0, 8), Parent = autoRow})

    create("TextLabel", {
        Size = UDim2.new(1, -70, 1, 0),
        Position = UDim2.new(0, 10, 0, 0),
        BackgroundTransparency = 1,
        Text = "Auto-Apply on slider change",
        TextColor3 = C.text,
        Font = Enum.Font.GothamMedium,
        TextSize = 13,
        TextXAlignment = Enum.TextXAlignment.Left,
        Parent = autoRow,
    })

    local autoBtn = create("TextButton", {
        Size = UDim2.new(0, 50, 0, 24),
        Position = UDim2.new(1, -58, 0.5, -12),
        BackgroundColor3 = C.accent,
        BorderSizePixel = 0,
        Text = "ON",
        TextColor3 = C.bg,
        Font = Enum.Font.GothamBold,
        TextSize = 11,
        Parent = autoRow,
    })
    create("UICorner", {CornerRadius = UDim.new(0, 6), Parent = autoBtn})

    autoBtn.MouseButton1Click:Connect(function()
        CONFIG.AutoApply = not CONFIG.AutoApply
        autoBtn.Text = CONFIG.AutoApply and "ON" or "OFF"
        autoBtn.BackgroundColor3 = CONFIG.AutoApply and C.accent or C.panelLight
        autoBtn.TextColor3 = CONFIG.AutoApply and C.bg or C.textDim
    end)

    local applyBtn = create("TextButton", {
        Size = UDim2.new(0, 200, 0, 34),
        BackgroundColor3 = C.accentDark,
        BorderSizePixel = 0,
        Text = "APPLY ALL NOW",
        TextColor3 = C.text,
        Font = Enum.Font.GothamBold,
        TextSize = 13,
        LayoutOrder = 2,
        Parent = page,
    })
    create("UICorner", {CornerRadius = UDim.new(0, 8), Parent = applyBtn})
    applyBtn.MouseButton1Click:Connect(applyAll)

    local info = create("TextLabel", {
        Size = UDim2.new(1, -16, 0, 110),
        BackgroundColor3 = C.bg,
        BackgroundTransparency = 0.5,
        BorderSizePixel = 0,
        Text = "Controls:\n• RightShift — hide/show GUI\n• Floating ❄ button — hide/show GUI\n• Overall slider works with ALL fruit transformations\n• Max scale: x50\n• Weapons: full mesh support",
        TextColor3 = C.textDim,
        Font = Enum.Font.Gotham,
        TextSize = 12,
        TextWrapped = true,
        TextXAlignment = Enum.TextXAlignment.Left,
        LayoutOrder = 3,
        Parent = page,
    })
    create("UICorner", {CornerRadius = UDim.new(0, 8), Parent = info})
end

--============================================================
-- CHARACTER HOOKS
--============================================================
local function hookCharacter(char)
    char.ChildAdded:Connect(function(child)
        if child:IsA("Tool") then
            task.wait(0.05)
            local scale = CONFIG.WeaponScales[child.Name]
            if scale and scale ~= 1 then
                scaleTool(child, scale)
            end
        end
    end)
end

player.CharacterAdded:Connect(function(char)
    hookCharacter(char)
    char:WaitForChild("Humanoid", 5)
    task.wait(1)
    if CONFIG.AutoApply then
        applyBodyScales()
        rebuildWeaponList()
    end
end)

if player.Character then
    hookCharacter(player.Character)
end

--============================================================
-- CHARACTER REFERENCE POLL (catches model swap transforms)
--============================================================
local lastChar = nil
task.spawn(function()
    while gui.Parent do
        local char = player.Character
        if char and char ~= lastChar then
            lastChar = char
            task.wait(0.15)
            if CONFIG.AutoApply then
                applyBodyScales()
                applyWeaponScales()
            end
        end
        task.wait(0.3)
    end
end)

--============================================================
-- GAME SIZE CHANGE POLL (catches buddha / in-place scaling)
--============================================================
task.spawn(function()
    while gui.Parent do
        local char = player.Character
        if char then
            for _, d in ipairs(char:GetDescendants()) do
                if d:IsA("BasePart") and gameBaseSizes[d] and appliedScales[d] then
                    local expected = gameBaseSizes[d] * appliedScales[d]
                    local diff = math.abs(d.Size.X - expected.X)
                               + math.abs(d.Size.Y - expected.Y)
                               + math.abs(d.Size.Z - expected.Z)
                    if diff > 0.5 then
                        gameBaseSizes[d] = d.Size / appliedScales[d]
                        d.Size = gameBaseSizes[d] * appliedScales[d]
                        for _, c in ipairs(d:GetChildren()) do
                            if (c:IsA("SpecialMesh") or c:IsA("Mesh")) and gameBaseSizes[c] then
                                c.Scale = gameBaseSizes[c] * appliedScales[d]
                            end
                        end
                    end
                end
            end
        end
        task.wait(0.2)
    end
end)

-- initial apply
task.spawn(function()
    task.wait(0.5)
    applyAll()
end)

switchTab("Body")

print("[BF Size Customizer v2] loaded. RightShift or ❄ to toggle.")
