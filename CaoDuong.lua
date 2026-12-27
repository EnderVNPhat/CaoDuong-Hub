-- ══════════════════════════════════════════════════════
--   OUTCOME // Blox Fruits Suite  v2
--   green · animated · fixed combat
-- ══════════════════════════════════════════════════════

local C = {
    bg      = Color3.fromRGB(13, 19, 15),
    surf    = Color3.fromRGB(20, 30, 23),
    surf2   = Color3.fromRGB(28, 42, 32),
    acc     = Color3.fromRGB(46, 204, 113),
    accHi   = Color3.fromRGB(96, 240, 156),
    accLo   = Color3.fromRGB(18, 120, 64),
    text    = Color3.fromRGB(232, 246, 236),
    dim     = Color3.fromRGB(120, 148, 130),
    red     = Color3.fromRGB(224, 82, 82),
    off     = Color3.fromRGB(42, 52, 45),
}

local CFG = {
    running = true,
    farm = false, quest = false, gather = false, killAura = false,
    autoEquip = true, fruitSkills = false,
    esp = false, noclip = false, antiAfk = true, autoRespawn = true,
    weaponType = "melee",
    farmRange = 220, gatherRange = 240, killAuraRange = 90,
    attackDelay = 80, flyHeight = 6,
    walkSpeed = 16, jumpPower = 50,
}

local P = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local TS = game:GetService("TweenService")
local RUN = game:GetService("RunService")
local LP = P.LocalPlayer

local Remotes = RS:WaitForChild("Remotes", 10)
local CommF_ = Remotes:WaitForChild("CommF_", 10)
local CommE_ = Remotes:WaitForChild("CommE_", 10)

-- ══════════ WEAPONS ══════════
local MELEE = {Combat=1,["Black Leg"]=1,["Electric Claw"]=1,["Dragon Talon"]=1,Godhuman=1,["Sanguine Art"]=1,Superhuman=1}
local SWORD = {"Sword","Blade","Saber","Cutlass","Katana","Rapier","Yoru","Shisui","Wando","Trident","Scythe","Axe","Staff","Cursed","Pole","Bisento","Dao","Koko","Dark Blade","Vampire"}
local GUN = {"Flintlock","Musket","Cannon","Pistol","Rifle","Bow","Slingshot","Bazooka","Caster","Acidum","Serpent"}

local function classify(name)
    if MELEE[name] then return "melee" end
    for _, p in ipairs(SWORD) do if name:find(p, 1, true) then return "sword" end end
    for _, p in ipairs(GUN) do if name:find(p, 1, true) then return "gun" end end
    return "fruit"
end

-- ══════════ HELPERS ══════════
local function char()
    local c = LP.Character
    if not c then return nil end
    return c, c:FindFirstChild("HumanoidRootPart"), c:FindFirstChildOfClass("Humanoid")
end

local function scanEnemies(cont, out, seen)
    for _, v in ipairs(cont:GetChildren()) do
        if not seen[v] then
            if v:IsA("Model") and v:FindFirstChildOfClass("Humanoid") then
                local h = v:FindFirstChildOfClass("Humanoid")
                local r = v:FindFirstChild("HumanoidRootPart")
                if h and r and h.Health > 0 and not P:GetPlayerFromCharacter(v) then
                    seen[v] = true
                    out[#out+1] = v
                end
            elseif v:IsA("Folder") or v:IsA("Model") then
                scanEnemies(v, out, seen)
            end
        end
    end
end

local enemyCache, lastScan = {}, 0
local function enemies()
    if tick() - lastScan < 0.12 then return enemyCache end
    lastScan = tick()
    local out, seen = {}, {}
    scanEnemies(workspace, out, seen)
    enemyCache = out
    return out
end

local function nearestEnemy(max)
    local _, r = char(); if not r then return nil end
    local best, bd = nil, max or 200
    for _, e in ipairs(enemies()) do
        local er = e:FindFirstChild("HumanoidRootPart")
        if er then
            local d = (er.Position - r.Position).Magnitude
            if d < bd then best, bd = e, d end
        end
    end
    return best, bd
end

local function weaponOfType(wt)
    local c = LP.Character
    local bp = LP:FindFirstChild("Backpack")
    local names = {}
    for _, src in ipairs({c, bp}) do
        if src then
            for _, v in ipairs(src:GetChildren()) do
                if v:IsA("Tool") then names[#names+1] = v.Name end
            end
        end
    end
    for _, n in ipairs(names) do if classify(n) == wt then return n end end
    return nil
end

-- ══════════ ATTACK (FIXED) ══════════
local function attack(enemy)
    local c, r, h = char()
    if not c or not r or not h or h.Health <= 0 then return end
    if not enemy or not enemy.Parent then return end
    local er = enemy:FindFirstChild("HumanoidRootPart")
    if not er then return end
    local ep = er.Position

    -- auto equip correct weapon
    if CFG.autoEquip then
        local wn = weaponOfType(CFG.weaponType)
        if wn then
            local t = c:FindFirstChildOfClass("Tool")
            if not t or t.Name ~= wn then
                pcall(function() CommF_:InvokeServer("equip", wn) end)
                task.wait(0.04)
            end
        end
    end

    -- position: fly above + face enemy (KEY FIX — faces down toward target)
    local off
    if CFG.weaponType == "gun" then off = Vector3.new(0, 14, 0)
    elseif CFG.weaponType == "fruit" then off = Vector3.new(0, 9, 0)
    else off = Vector3.new(0, CFG.flyHeight, 0) end
    local stand = ep + off

    r.CFrame = CFrame.lookAt(stand, ep)
    r.Velocity = Vector3.zero

    -- FIRE BOTH PATHWAYS — tool:Activate() was missing before
    local t = c:FindFirstChildOfClass("Tool")
    if t then pcall(function() t:Activate() end) end
    pcall(function() CommE_:FireServer() end)

    -- fruit skill spam
    if CFG.fruitSkills and CFG.weaponType == "fruit" then
        for _, k in ipairs({"Z", "X", "C"}) do
            pcall(function() CommE_:FireServer(k) end)
        end
    end
end

local function startQuest()
    local ls = LP:FindFirstChild("leaderstats")
    local lv = ls and ls:FindFirstChild("Level")
    if lv then pcall(function() CommF_:InvokeServer("startQuest", "Level", lv.Value) end) end
end

-- ══════════ GATHER ══════════
local function gather()
    local c, r = char(); if not r then return end
    local look = r.CFrame.LookVector
    local center = r.Position + look * 7
    local i = 0
    for _, e in ipairs(enemies()) do
        local er = e:FindFirstChild("HumanoidRootPart")
        if er then
            local d = (er.Position - r.Position).Magnitude
            if d < CFG.gatherRange then
                i = i + 1
                local a = i * 0.6
                local spread = Vector3.new(math.cos(a) * 5, 0, math.sin(a) * 5)
                er.CFrame = CFrame.new(center + spread)
            end
        end
    end
end

-- ══════════ ESP ══════════
local espSet = {}

local function clearESP(e)
    if not e then return end
    for _, n in ipairs({"ESP_HL", "ESP_BB"}) do
        local h = e:FindFirstChild(n, true)
        if h then h:Destroy() end
    end
end

local function makeESP(e)
    if e:FindFirstChild("ESP_HL") then return end
    local hl = Instance.new("Highlight")
    hl.Name = "ESP_HL"
    hl.FillColor = C.acc
    hl.OutlineColor = C.accHi
    hl.FillTransparency = 0.6
    hl.OutlineTransparency = 0
    hl.Parent = e

    local er = e:FindFirstChild("HumanoidRootPart")
    local h = e:FindFirstChildOfClass("Humanoid")
    if not er or not h then return end

    local bb = Instance.new("BillboardGui")
    bb.Name = "ESP_BB"
    bb.Size = UDim2.new(0, 130, 0, 52)
    bb.StudsOffset = Vector3.new(0, 3.2, 0)
    bb.AlwaysOnTop = true
    bb.Parent = er

    local nm = Instance.new("TextLabel")
    nm.Size = UDim2.new(1, 0, 0, 17)
    nm.BackgroundTransparency = 1
    nm.TextColor3 = C.accHi
    nm.Font = Enum.Font.GothamBold
    nm.TextSize = 12
    nm.TextStrokeTransparency = 0.3
    nm.TextStrokeColor3 = Color3.new(0, 0, 0)
    nm.Text = e.Name
    nm.Parent = bb

    local bg = Instance.new("Frame")
    bg.Size = UDim2.new(0.9, 0, 0, 9)
    bg.Position = UDim2.new(0.05, 0, 0, 20)
    bg.BackgroundColor3 = Color3.fromRGB(35, 45, 38)
    bg.BorderSizePixel = 0
    bg.Parent = bb
    local bgc = Instance.new("UICorner"); bgc.CornerRadius = UDim.new(0, 3); bgc.Parent = bg

    local fill = Instance.new("Frame")
    fill.Name = "Fill"
    fill.Size = UDim2.new(1, 0, 1, 0)
    fill.BackgroundColor3 = C.acc
    fill.BorderSizePixel = 0
    fill.Parent = bg
    local fc = Instance.new("UICorner"); fc.CornerRadius = UDim.new(0, 3); fc.Parent = fill

    local ds = Instance.new("TextLabel")
    ds.Name = "Dist"
    ds.Size = UDim2.new(1, 0, 0, 14)
    ds.Position = UDim2.new(0, 0, 0, 32)
    ds.BackgroundTransparency = 1
    ds.TextColor3 = C.dim
    ds.Font = Enum.Font.Gotham
    ds.TextSize = 10
    ds.TextStrokeTransparency = 0.3
    ds.Text = ""
    ds.Parent = bb
end

local function tickESP()
    if not CFG.esp then
        for e, _ in pairs(espSet) do clearESP(e) end
        espSet = {}
        return
    end
    local list = enemies()
    local live = {}
    local _, r = char()
    for _, e in ipairs(list) do
        live[e] = true
        espSet[e] = true
        makeESP(e)
        local er = e:FindFirstChild("HumanoidRootPart")
        local h = e:FindFirstChildOfClass("Humanoid")
        local bb = er and er:FindFirstChild("ESP_BB")
        if bb and h then
            local fill = bb:FindFirstChild("Fill", true)
            if fill then fill.Size = UDim2.new(h.Health / h.MaxHealth, 0, 1, 0) end
            local ds = bb:FindFirstChild("Dist")
            if ds and r and er then
                ds.Text = string.format("%.0fm", (er.Position - r.Position).Magnitude)
            end
        end
    end
    for e, _ in pairs(espSet) do
        if not live[e] then clearESP(e); espSet[e] = nil end
    end
end

-- ══════════ ISLAND TELEPORT ══════════
local ISLANDS = {
    ["Sea 1"] = {
        ["Starter Island"] = Vector3.new(-1070, 15, -1070),
        ["Marine Fortress"] = Vector3.new(-2550, 15, -120),
        ["Jungle"] = Vector3.new(-1570, 15, 200),
        ["Pirate Village"] = Vector3.new(-750, 15, 4300),
        ["Desert"] = Vector3.new(840, 15, 2750),
        ["Frozen Village"] = Vector3.new(-60, 15, 1530),
        ["Marine Ford"] = Vector3.new(-2050, 15, -3470),
        ["Skylands"] = Vector3.new(220, 15, 660),
        ["Prison"] = Vector3.new(3450, 15, 950),
        ["Colosseum"] = Vector3.new(3750, 15, -870),
        ["Magma Village"] = Vector3.new(-5300, 15, -170),
        ["Underwater City"] = Vector3.new(6000, 15, -1200),
        ["Fountain City"] = Vector3.new(3400, 15, 3750),
    },
    ["Sea 2"] = {
        ["Kingdom of Rose"] = Vector3.new(400, 15, 3400),
        ["Green Zone"] = Vector3.new(500, 15, -2500),
        ["Graveyard"] = Vector3.new(-4000, 15, 1500),
        ["Snow Mountain"] = Vector3.new(200, 15, 5000),
        ["Hot and Cold"] = Vector3.new(2200, 15, 6400),
        ["Cursed Ship"] = Vector3.new(9500, 15, 5000),
        ["Ice Castle"] = Vector3.new(-5400, 15, 5500),
        ["Forgotten Island"] = Vector3.new(-5000, 15, 3000),
        ["Factory"] = Vector3.new(1900, 15, -3000),
        ["Sunken City"] = Vector3.new(-1500, 15, -6500),
    },
    ["Sea 3"] = {
        ["Port Town"] = Vector3.new(3500, 15, 6200),
        ["Hydra Island"] = Vector3.new(1500, 15, -4800),
        ["Great Tree"] = Vector3.new(-1500, 15, -6800),
        ["Floating Turtle"] = Vector3.new(3000, 15, -4000),
        ["Haunted Castle"] = Vector3.new(-3700, 15, -5700),
        ["Sea of Treats"] = Vector3.new(2500, 15, -10000),
        ["Castle on the Sea"] = Vector3.new(1000, 15, 7200),
        ["Tiki Outpost"] = Vector3.new(2000, 15, 3500),
    },
}

local function teleportIsland(name)
    local pos = nil
    for _, sea in pairs(ISLANDS) do
        if sea[name] then pos = sea[name]; break end
    end
    if not pos then return end
    local _, r = char()
    if r then r.CFrame = CFrame.new(pos) end
end

-- ══════════ GUI ══════════
local gui = Instance.new("ScreenGui")
gui.Name = "BF_Outcome"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = LP:WaitForChild("PlayerGui")

local function corner(p, r) local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, r); c.Parent = p; return c end
local function stroke(p, col, t) local s = Instance.new("UIStroke"); s.Color = col; s.Thickness = t or 1.5; s.Parent = p; return s end
local function makeBtn(parent, txt, y, fn, col)
    local b = Instance.new("TextButton")
    b.Size = UDim2.new(1, -20, 0, 32)
    b.Position = UDim2.new(0, 10, 0, y)
    b.BackgroundColor3 = col or C.surf2
    b.Text = txt
    b.TextColor3 = C.text
    b.Font = Enum.Font.Gotham
    b.TextSize = 13
    b.BorderSizePixel = 0
    b.AutoButtonColor = true
    b.Parent = parent
    corner(b, 6)
    b.MouseButton1Click:Connect(fn)
    return b
end

local function toggleStyle(btn, on)
    btn.BackgroundColor3 = on and C.acc or C.off
    btn.TextColor3 = on and C.bg or C.text
end

-- ── MAIN WINDOW ──
local main = Instance.new("Frame")
main.Size = UDim2.new(0, 340, 0, 480)
main.Position = UDim2.new(0.5, -170, 0.5, -240)
main.BackgroundColor3 = C.bg
main.BorderSizePixel = 0
main.Parent = gui
corner(main, 14)
stroke(main, C.acc, 1.5).Transparency = 0.5

-- title bar
local tb = Instance.new("Frame")
tb.Size = UDim2.new(1, 0, 0, 44)
tb.BackgroundColor3 = C.surf
tb.BorderSizePixel = 0
tb.Parent = main
corner(tb, 14)
local tbFix = Instance.new("Frame")
tbFix.Size = UDim2.new(1, 0, 0, 14)
tbFix.Position = UDim2.new(0, 0, 1, -14)
tbFix.BackgroundColor3 = C.surf
tbFix.BorderSizePixel = 0
tbFix.Parent = tb

local tt = Instance.new("TextLabel")
tt.Size = UDim2.new(1, -60, 1, 0)
tt.Position = UDim2.new(0, 16, 0, 0)
tt.BackgroundTransparency = 1
tt.Text = "OUTCOME // Blox Fruits"
tt.TextColor3 = C.accHi
tt.Font = Enum.Font.GothamBold
tt.TextSize = 14
tt.TextXAlignment = Enum.TextXAlignment.Left
tt.Parent = tb

local xBtn = Instance.new("TextButton")
xBtn.Size = UDim2.new(0, 30, 0, 30)
xBtn.Position = UDim2.new(1, -38, 0, 7)
xBtn.BackgroundColor3 = C.red
xBtn.Text = "✕"
xBtn.TextColor3 = C.text
xBtn.Font = Enum.Font.GothamBold
xBtn.TextSize = 16
xBtn.BorderSizePixel = 0
xBtn.Parent = tb
corner(xBtn, 8)

-- drag
local drag, ds, sp
tb.InputBegan:Connect(function(i)
    if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
        drag = true; ds = i.Position; sp = main.Position
        i.Changed:Connect(function() if i.UserInputState == Enum.UserInputState.End then drag = false end end)
    end
end)
UIS.InputChanged:Connect(function(i)
    if drag and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
        local d = i.Position - ds
        main.Position = UDim2.new(sp.X.Scale, sp.X.Offset + d.X, sp.Y.Scale, sp.Y.Offset + d.Y)
    end
end)

-- ── TABS ──
local tabs = {"Combat", "Player", "ESP", "Teleport", "Misc"}
local tabBtns, tabFrames = {}, {}
local tabBar = Instance.new("Frame")
tabBar.Size = UDim2.new(1, -20, 0, 36)
tabBar.Position = UDim2.new(0, 10, 0, 50)
tabBar.BackgroundColor3 = C.surf
tabBar.BorderSizePixel = 0
tabBar.Parent = main
corner(tabBar, 8)

local content = Instance.new("Frame")
content.Size = UDim2.new(1, -20, 1, -140)
content.Position = UDim2.new(0, 10, 0, 92)
content.BackgroundColor3 = C.surf
content.BorderSizePixel = 0
content.Parent = main
corner(content, 8)

local function showTab(name)
    for _, n in ipairs(tabs) do
        tabFrames[n].Visible = (n == name)
        tabBtns[n].BackgroundColor3 = (n == name) and C.acc or C.surf2
        tabBtns[n].TextColor3 = (n == name) and C.bg or C.dim
    end
end

for i, name in ipairs(tabs) do
    local b = Instance.new("TextButton")
    b.Size = UDim2.new(1 / #tabs, -2, 1, -6)
    b.Position = UDim2.new((i - 1) / #tabs, 1, 0, 3)
    b.BackgroundColor3 = C.surf2
    b.Text = name
    b.TextColor3 = C.dim
    b.Font = Enum.Font.GothamBold
    b.TextSize = 11
    b.BorderSizePixel = 0
    b.Parent = tabBar
    corner(b, 6)
    b.MouseButton1Click:Connect(function() showTab(name) end)
    tabBtns[name] = b

    local f = Instance.new("ScrollingFrame")
    f.Size = UDim2.new(1, -20, 1, -20)
    f.Position = UDim2.new(0, 10, 0, 10)
    f.BackgroundTransparency = 1
    f.BorderSizePixel = 0
    f.ScrollBarThickness = 3
    f.ScrollBarImageColor3 = C.acc
    f.CanvasSize = UDim2.new(0, 0, 0, 400)
    f.Visible = false
    f.Parent = content
    tabFrames[name] = f
end

-- ── COMBAT TAB ──
local cy = 0
local function combatBtn(txt, k)
    local b = makeBtn(tabFrames.Combat, txt, cy, function()
        CFG[k] = not CFG[k]
        toggleStyle(b, CFG[k])
        b.Text = txt:gsub(": %a+$", "") .. ": " .. (CFG[k] and "ON" or "OFF")
    end, C.off)
    b.Text = txt .. ": OFF"
    cy = cy + 38
    return b
end
combatBtn("Auto Farm", "farm")
combatBtn("Auto Quest", "quest")
combatBtn("Gather Enemies", "gather")
combatBtn("Kill Aura", "killAura")
combatBtn("Auto Equip", "autoEquip").BackgroundColor3 = C.acc
combatBtn("Fruit Skills Z/X/C", "fruitSkills")

-- weapon selector
local wl = Instance.new("TextLabel")
wl.Size = UDim2.new(1, 0, 0, 20)
wl.Position = UDim2.new(0, 0, 0, cy + 4)
wl.BackgroundTransparency = 1
wl.Text = "Weapon Type"
wl.TextColor3 = C.dim
wl.Font = Enum.Font.GothamBold
wl.TextSize = 11
wl.TextXAlignment = Enum.TextXAlignment.Left
wl.Parent = tabFrames.Combat
cy = cy + 26

local wtypes = {"melee", "sword", "gun", "fruit"}
local wbtns = {}
for i, wt in ipairs(wtypes) do
    local b = Instance.new("TextButton")
    b.Size = UDim2.new(0.25, -4, 0, 30)
    b.Position = UDim2.new((i - 1) * 0.25, 4, 0, cy)
    b.BackgroundColor3 = (wt == CFG.weaponType) and C.acc or C.surf2
    b.Text = wt:upper()
    b.TextColor3 = (wt == CFG.weaponType) and C.bg or C.text
    b.Font = Enum.Font.GothamBold
    b.TextSize = 11
    b.BorderSizePixel = 0
    b.Parent = tabFrames.Combat
    corner(b, 6)
    b.MouseButton1Click:Connect(function()
        CFG.weaponType = wt
        for t, btn in pairs(wbtns) do
            btn.BackgroundColor3 = (t == wt) and C.acc or C.surf2
            btn.TextColor3 = (t == wt) and C.bg or C.text
        end
    end)
    wbtns[wt] = b
end
cy = cy + 40

-- sliders
local function slider(parent, label, min, max, val, fn)
    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1, 0, 0, 18)
    lbl.Position = UDim2.new(0, 0, 0, cy)
    lbl.BackgroundTransparency = 1
    lbl.Text = label .. ": " .. val
    lbl.TextColor3 = C.dim
    lbl.Font = Enum.Font.Gotham
    lbl.TextSize = 11
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.Parent = parent

    local bar = Instance.new("Frame")
    bar.Size = UDim2.new(1, 0, 0, 8)
    bar.Position = UDim2.new(0, 0, 0, cy + 20)
    bar.BackgroundColor3 = C.surf2
    bar.BorderSizePixel = 0
    bar.Parent = parent
    corner(bar, 4)

    local fill = Instance.new("Frame")
    fill.Size = UDim2.new((val - min) / (max - min), 0, 1, 0)
    fill.BackgroundColor3 = C.acc
    fill.BorderSizePixel = 0
    fill.Parent = bar
    corner(fill, 4)

    local drag = false
    bar.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            drag = true
        end
    end)
    UIS.InputEnded:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            drag = false
        end
    end)
    UIS.InputChanged:Connect(function(i)
        if drag and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
            local p = bar.AbsolutePosition
            local w = bar.AbsoluteSize.X
            local pct = math.clamp((i.Position.X - p.X) / w, 0, 1)
            local nv = math.floor(min + (max - min) * pct)
            fill.Size = UDim2.new(pct, 0, 1, 0)
            lbl.Text = label .. ": " .. nv
            fn(nv)
        end
    end)
    cy = cy + 36
end
slider(tabFrames.Combat, "Attack Delay (ms)", 40, 400, CFG.attackDelay, function(v) CFG.attackDelay = v end)
slider(tabFrames.Combat, "Farm Range", 80, 500, CFG.farmRange, function(v) CFG.farmRange = v end)
slider(tabFrames.Combat, "Fly Height", 2, 20, CFG.flyHeight, function(v) CFG.flyHeight = v end)
tabFrames.Combat.CanvasSize = UDim2.new(0, 0, 0, cy + 10)

-- ── PLAYER TAB ──
local py = 0
local function playerBtn(txt, k, isNum)
    local b = makeBtn(tabFrames.Player, txt, py, function()
        CFG[k] = not CFG[k]
        toggleStyle(b, CFG[k])
        b.Text = txt:gsub(": %a+$", "") .. ": " .. (CFG[k] and "ON" or "OFF")
        if k == "noclip" then
            local c, _, h = char()
            if h then h:ChangeState(CFG.noclip and Enum.HumanoidStateType.Physics or Enum.HumanoidStateType.Running) end
        end
    end, C.off)
    b.Text = txt .. ": OFF"
    py = py + 38
    return b
end
playerBtn("Noclip", "noclip")
playerBtn("Anti AFK", "antiAfk").BackgroundColor3 = C.acc
playerBtn("Auto Respawn", "autoRespawn").BackgroundColor3 = C.acc

slider(tabFrames.Player, "Walk Speed", 16, 200, CFG.walkSpeed, function(v) CFG.walkSpeed = v; local _, _, h = char(); if h then h.WalkSpeed = v end end)
slider(tabFrames.Player, "Jump Power", 50, 200, CFG.jumpPower, function(v) CFG.jumpPower = v; local _, _, h = char(); if h then h.JumpPower = v end end)
tabFrames.Player.CanvasSize = UDim2.new(0, 0, 0, py + 80)

-- ── ESP TAB ──
local espY = 0
local espToggle = makeBtn(tabFrames.ESP, "ESP: OFF", espY, function()
    CFG.esp = not CFG.esp
    toggleStyle(espToggle, CFG.esp)
    espToggle.Text = "ESP: " .. (CFG.esp and "ON" or "OFF")
end, C.off)
espY = espY + 40

local espInfo = Instance.new("TextLabel")
espInfo.Size = UDim2.new(1, 0, 0, 60)
espInfo.Position = UDim2.new(0, 0, 0, espY)
espInfo.BackgroundTransparency = 1
espInfo.Text = "ESP shows enemies with:\n• green highlight\n• name label\n• HP bar\n• distance"
espInfo.TextColor3 = C.dim
espInfo.Font = Enum.Font.Gotham
espInfo.TextSize = 11
espInfo.TextWrapped = true
espInfo.TextXAlignment = Enum.TextXAlignment.Left
espInfo.Parent = tabFrames.ESP
tabFrames.ESP.CanvasSize = UDim2.new(0, 0, 0, espY + 80)

-- ── TELEPORT TAB ──
local seaBar = Instance.new("Frame")
seaBar.Size = UDim2.new(1, 0, 0, 30)
seaBar.Position = UDim2.new(0, 0, 0, 0)
seaBar.BackgroundColor3 = C.surf2
seaBar.BorderSizePixel = 0
seaBar.Parent = tabFrames.Teleport
corner(seaBar, 6)

local seaBtns, seaListFrame = {}, nil
local currentSea = "Sea 1"

local function renderIslands(sea)
    if seaListFrame then seaListFrame:Destroy() end
    local sf = Instance.new("Frame")
    sf.Size = UDim2.new(1, 0, 1, -40)
    sf.Position = UDim2.new(0, 0, 0, 38)
    sf.BackgroundTransparency = 1
    sf.Parent = tabFrames.Teleport
    seaListFrame = sf

    local y = 0
    for name in pairs(ISLANDS[sea]) do
        local b = makeBtn(sf, name, y, function()
            teleportIsland(name)
        end, C.surf2)
        b.TextXAlignment = Enum.TextXAlignment.Left
        b.Text = "  " .. name
        y = y + 38
    end
end

for i, sea in ipairs({"Sea 1", "Sea 2", "Sea 3"}) do
    local b = Instance.new("TextButton")
    b.Size = UDim2.new(1/3, -2, 1, -4)
    b.Position = UDim2.new((i - 1) / 3, 1, 0, 2)
    b.BackgroundColor3 = (sea == currentSea) and C.acc or C.surf2
    b.Text = sea
    b.TextColor3 = (sea == currentSea) and C.bg or C.dim
    b.Font = Enum.Font.GothamBold
    b.TextSize = 12
    b.BorderSizePixel = 0
    b.Parent = seaBar
    corner(b, 5)
    b.MouseButton1Click:Connect(function()
        currentSea = sea
        for s, btn in pairs(seaBtns) do
            btn.BackgroundColor3 = (s == sea) and C.acc or C.surf2
            btn.TextColor3 = (s == sea) and C.bg or C.dim
        end
        renderIslands(sea)
    end)
    seaBtns[sea] = b
end
renderIslands(currentSea)

-- ── MISC TAB ──
local my = 0
local function miscBtn(txt, fn, col)
    local b = makeBtn(tabFrames.Misc, txt, my, fn, col or C.surf2)
    my = my + 38
    return b
end
miscBtn("Reset Character", function()
    local _, _, h = char()
    if h then h.Health = 0 end
end, C.red)
miscBtn("Refresh Enemies", function() lastScan = 0 end)
miscBtn("Reset Position", function()
    local c, r = char()
    if c and r then r.CFrame = CFrame.new(0, 50, 0) end
end)
tabFrames.Misc.CanvasSize = UDim2.new(0, 0, 0, my + 20)

showTab("Combat")

-- ══════════ PAWN HIDE BUTTON ══════════
local pawn = Instance.new("TextButton")
pawn.Size = UDim2.new(0, 52, 0, 52)
pawn.Position = UDim2.new(0, 20, 0.5, -26)
pawn.BackgroundColor3 = C.surf
pawn.Text = "♟"
pawn.TextColor3 = C.acc
pawn.Font = Enum.Font.GothamBold
pawn.TextSize = 34
pawn.BorderSizePixel = 0
pawn.Parent = gui
corner(pawn, 26)
stroke(pawn, C.acc, 1.5)

local pDrag, pStart, pOrigPos, pMoved
pawn.InputBegan:Connect(function(i)
    if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
        pDrag = true; pMoved = false
        pStart = i.Position
        pOrigPos = pawn.Position
    end
end)
UIS.InputChanged:Connect(function(i)
    if pDrag and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
        local d = i.Position - pStart
        if math.abs(d.X) + math.abs(d.Y) > 8 then
            pMoved = true
            pawn.Position = UDim2.new(pOrigPos.X.Scale, pOrigPos.X.Offset + d.X, pOrigPos.Y.Scale, pOrigPos.Y.Offset + d.Y)
        end
    end
end)
UIS.InputEnded:Connect(function(i)
    if pDrag and (i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch) then
        if not pMoved then
            main.Visible = not main.Visible
            pMoved = false
        end
        pDrag = false
    end
end)

-- ══════════ CLOSE CONFIRM DIALOG ══════════
local function showConfirm(onYes)
    local overlay = Instance.new("Frame")
    overlay.Size = UDim2.new(1, 0, 1, 0)
    overlay.BackgroundColor3 = Color3.new(0, 0, 0)
    overlay.BackgroundTransparency = 0.5
    overlay.BorderSizePixel = 0
    overlay.ZIndex = 200
    overlay.Parent = gui

    local box = Instance.new("Frame")
    box.Size = UDim2.new(0, 260, 0, 130)
    box.Position = UDim2.new(0.5, -130, 0.5, -65)
    box.BackgroundColor3 = C.surf
    box.BorderSizePixel = 0
    box.ZIndex = 201
    box.Parent = overlay
    corner(box, 12)
    stroke(box, C.acc, 1.5)

    local t = Instance.new("TextLabel")
    t.Size = UDim2.new(1, -20, 0, 28)
    t.Position = UDim2.new(0, 10, 0, 14)
    t.BackgroundTransparency = 1
    t.Text = "Close script?"
    t.TextColor3 = C.text
    t.Font = Enum.Font.GothamBold
    t.TextSize = 15
    t.Parent = box

    local m = Instance.new("TextLabel")
    m.Size = UDim2.new(1, -20, 0, 20)
    m.Position = UDim2.new(0, 10, 0, 44)
    m.BackgroundTransparency = 1
    m.Text = "All features will stop."
    m.TextColor3 = C.dim
    m.Font = Enum.Font.Gotham
    m.TextSize = 11
    m.Parent = box

    local yes = Instance.new("TextButton")
    yes.Size = UDim2.new(0.5, -15, 0, 34)
    yes.Position = UDim2.new(0, 10, 1, -44)
    yes.BackgroundColor3 = C.red
    yes.Text = "Yes"
    yes.TextColor3 = C.text
    yes.Font = Enum.Font.GothamBold
    yes.TextSize = 13
    yes.BorderSizePixel = 0
    yes.Parent = box
    corner(yes, 6)
    yes.MouseButton1Click:Connect(function() overlay:Destroy(); onYes() end)

    local no = Instance.new("TextButton")
    no.Size = UDim2.new(0.5, -15, 0, 34)
    no.Position = UDim2.new(0.5, 5, 1, -44)
    no.BackgroundColor3 = C.acc
    no.Text = "No"
    no.TextColor3 = C.bg
    no.Font = Enum.Font.GothamBold
    no.TextSize = 13
    no.BorderSizePixel = 0
    no.Parent = box
    corner(no, 6)
    no.MouseButton1Click:Connect(function() overlay:Destroy() end)
end

xBtn.MouseButton1Click:Connect(function()
    showConfirm(function()
        CFG.running = false
        CFG.farm = false; CFG.quest = false; CFG.esp = false; CFG.killAura = false; CFG.gather = false
        gui:Destroy()
    end)
end)

-- ══════════ MAIN LOOPS ══════════
task.spawn(function()
    while CFG.running do
        if CFG.farm then
            local list = enemies()
            local _, r = char()
            if r then
                for _, e in ipairs(list) do
                    if not CFG.farm then break end
                    local er = e:FindFirstChild("HumanoidRootPart")
                    if er and (er.Position - r.Position).Magnitude < CFG.farmRange then
                        pcall(attack, e)
                    end
                end
            end
            task.wait(CFG.attackDelay / 1000)
        else
            task.wait(0.15)
        end
    end
end)

task.spawn(function()
    while CFG.running do
        if CFG.quest then pcall(startQuest) end
        if CFG.gather then pcall(gather) end
        task.wait(CFG.gather and 0.3 or 2)
    end
end)

task.spawn(function()
    while CFG.running do
        if CFG.killAura then
            local _, r = char()
            if r then
                for _, e in ipairs(enemies()) do
                    local er = e:FindFirstChild("HumanoidRootPart")
                    if er and (er.Position - r.Position).Magnitude < CFG.killAuraRange then
                        pcall(attack, e)
                    end
                end
            end
        end
        task.wait(0.1)
    end
end)

task.spawn(function()
    while CFG.running do
        pcall(tickESP)
        task.wait(0.3)
    end
end)

-- anti afk
task.spawn(function()
    while CFG.running do
        if CFG.antiAfk then
            local v = LP:FindFirstChild("VirtualUser")
            if v then pcall(function() v:CaptureController() end) end
        end
        task.wait(50)
    end
end)

-- auto respawn
LP.CharacterAdded:Connect(function(c)
    task.wait(0.5)
    local h = c:WaitForChild("Humanoid", 5)
    if h then
        h.WalkSpeed = CFG.walkSpeed
        h.JumpPower = CFG.jumpPower
    end
end)

-- noclip
task.spawn(function()
    while CFG.running do
        if CFG.noclip then
            local c = LP.Character
            if c then
                for _, v in ipairs(c:GetDescendants()) do
                    if v:IsA("BasePart") and v.CanCollide then v.CanCollide = false end
                end
            end
        end
        task.wait(0.1)
    end
end)

print("[OUTCOME] loaded — green suite ready")
