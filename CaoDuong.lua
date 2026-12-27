-- ══════════════════════════════════════════════════════
--   OUTCOME // Blox Fruits Suite v3
--   green · fixed combat · merged farm
-- ══════════════════════════════════════════════════════

local C = {
    bg    = Color3.fromRGB(13, 19, 15),
    surf  = Color3.fromRGB(20, 30, 23),
    surf2 = Color3.fromRGB(28, 42, 32),
    acc   = Color3.fromRGB(46, 204, 113),
    accHi = Color3.fromRGB(96, 240, 156),
    text  = Color3.fromRGB(232, 246, 236),
    dim   = Color3.fromRGB(120, 148, 130),
    red   = Color3.fromRGB(220, 70, 70),
    off   = Color3.fromRGB(48, 58, 52),
}

local CFG = {
    running = true,
    farm = false,          -- bật farm = tự động gom + đánh + quest
    esp = false,
    espPlayers = false,
    espFruits = false,
    espFlowers = false,
    noclip = false,
    antiAfk = true,
    autoRespawn = true,
    autoEquip = true,
    fruitSkills = false,
    weaponType = "melee",
    farmRange = 250,
    attackDelay = 90,
    walkSpeed = 16,
    jumpPower = 50,
}

local P = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local CS = game:GetService("CollectionService")
local LP = P.LocalPlayer

local Remotes = RS:WaitForChild("Remotes", 10)
local CommF_ = Remotes:WaitForChild("CommF_", 10)
local CommE_ = Remotes:WaitForChild("CommE_", 10)
-- fallback nếu tên remote đổi
if not CommE_ then
    CommE_ = Remotes:FindFirstChild("CommE") or Remotes:FindFirstChild("CommK_") or CommE_
end

-- ══════════════ WEAPONS ══════════════
local MELEE = {
    Combat=1, ["Black Leg"]=1, ["Electric Claw"]=1, ["Dragon Talon"]=1,
    Godhuman=1, ["Sanguine Art"]=1, Superhuman=1, Death=1, ["Death Step"]=1,
    ["Fishman Karate"]=1, ["Water Kung Fu"]=1, ["Superhuman"]=1,
}
local SWORD = {
    "Sword","Blade","Saber","Cutlass","Katana","Rapier","Yoru","Shisui",
    "Wando","Trident","Scythe","Axe","Staff","Cursed","Pole","Bisento",
    "Dao","Koko","Cane","Saw","Yama","Tushita","Rengoku","Jitte",
    "Longsword","Dual","Dagger","Twin","Guitar","Hook","Maul","Club",
    "Saber","Mace","Spear","Glaive","Hammer","Knife","Kunai","Shark",
}
local GUN = {
    "Flintlock","Musket","Cannon","Pistol","Rifle","Bow","Slingshot",
    "Bazooka","Caster","Acidum","Serpent","Blaster","Shotgun","Revolver",
    "Launcher","Gatling",
}

local function classify(name)
    local low = name:lower()
    if low:find("fruit") then return "fruit" end
    if MELEE[name] then return "melee" end
    for _, p in ipairs(SWORD) do
        if low:find(p:lower(), 1, true) then return "sword" end
    end
    for _, p in ipairs(GUN) do
        if low:find(p:lower(), 1, true) then return "gun" end
    end
    return "fruit"
end

local function getChar()
    local c = LP.Character
    if not c then return nil end
    return c, c:FindFirstChild("HumanoidRootPart"), c:FindFirstChildOfClass("Humanoid")
end

-- ══════════════ ENEMY SCAN ══════════════
local function isEnemy(model)
    if not model:IsA("Model") then return false end
    if P:GetPlayerFromCharacter(model) then return false end
    local h = model:FindFirstChildOfClass("Humanoid")
    if not h then return false end
    if h.Health <= 0 then return false end
    -- NPCs (quest giver, shop, trainer) thường có MaxHealth vô hạn hoặc > 100000
    if h.MaxHealth >= math.huge or h.MaxHealth > 100000 then return false end
    -- lọc theo tên
    local n = model.Name:lower()
    if n:find("npc") or n:find("shop") or n:find("quest") or n:find("trainer") then
        return false
    end
    -- có HumanoidRootPart mới đánh được
    if not model:FindFirstChild("HumanoidRootPart") then return false end
    return true
end

local function scanEnemies(cont, out, seen)
    for _, v in ipairs(cont:GetChildren()) do
        if not seen[v] then
            if v:IsA("Model") then
                if isEnemy(v) then
                    seen[v] = true
                    out[#out+1] = v
                end
            end
            if v:IsA("Folder") or v:IsA("Model") then
                if v:GetChildren()[1] then
                    scanEnemies(v, out, seen)
                end
            end
        end
    end
end

local enemyCache, lastScan = {}, 0
local function getEnemies()
    if tick() - lastScan < 0.15 then return enemyCache end
    lastScan = tick()
    local out, seen = {}, {}
    -- ưu tiên folder Enemies nếu có
    local ef = workspace:FindFirstChild("Enemies") or workspace:FindFirstChild("enemies")
    if ef then scanEnemies(ef, out, seen) end
    if #out == 0 then scanEnemies(workspace, out, seen) end
    enemyCache = out
    return out
end

local function nearestEnemy(maxDist)
    local _, r = getChar()
    if not r then return nil end
    local best, bd = nil, maxDist or 250
    for _, e in ipairs(getEnemies()) do
        local er = e:FindFirstChild("HumanoidRootPart")
        if er then
            local d = (er.Position - r.Position).Magnitude
            if d < bd then best, bd = e, d end
        end
    end
    return best, bd
end

-- ══════════════ WEAPON SEARCH ══════════════
local function weaponOfType(wt)
    local c, bp = LP.Character, LP:FindFirstChild("Backpack")
    local names = {}
    for _, src in ipairs({c, bp}) do
        if src then
            for _, v in ipairs(src:GetChildren()) do
                if v:IsA("Tool") then names[#names+1] = v.Name end
            end
        end
    end
    for _, n in ipairs(names) do
        if classify(n) == wt then return n end
    end
    return nil
end

-- ══════════════ ATTACK (FIXED) ══════════════
-- Key fix: đứng NGANG TẦM quái (không bay lên trời), cách 4 studs, quay mặt vào quái
local function attackEnemy(enemy)
    local c, r, h = getChar()
    if not c or not r or not h or h.Health <= 0 then return end
    if not enemy or not enemy.Parent then return end
    local er = enemy:FindFirstChild("HumanoidRootPart")
    if not er then return end

    if r.Anchored then r.Anchored = false end

    local ep = er.Position

    -- đứng ngang tầm quái, 4 studs về phía player hiện tại (hoặc random nếu đè lên nhau)
    local diff = r.Position - ep
    if diff.Magnitude < 1 then
        diff = Vector3.new(4, 0, 0)
    else
        diff = diff.Unit
    end
    local stand = ep + diff * 4

    -- quay mặt về quái — hitbox hướng thẳng tới quái
    r.CFrame = CFrame.lookAt(stand, ep)
    r.Velocity = Vector3.zero

    -- reset humanoid state nếu đang bị stun / physics
    pcall(function() h:ChangeState(Enum.HumanoidStateType.Running) end)

    -- equip vũ khí đúng loại
    local tool = c:FindFirstChildOfClass("Tool")
    if CFG.autoEquip then
        local wn = weaponOfType(CFG.weaponType)
        if not wn then
            -- fallback: dùng vũ khí đang equip
            if tool then wn = tool.Name end
        end
        if wn and (not tool or tool.Name ~= wn) then
            pcall(function() CommF_:InvokeServer("equip", wn) end)
            task.wait(0.1)
            tool = c:FindFirstChildOfClass("Tool")
        end
    end

    task.wait(0.05) -- CFrame apply + equip xong

    -- BẮN CẢ 2: tool:Activate() + CommE_
    if tool then pcall(function() tool:Activate() end) end
    pcall(function() CommE_:FireServer() end)

    -- fruit skills
    if CFG.fruitSkills and CFG.weaponType == "fruit" then
        for _, k in ipairs({"Z", "X", "C"}) do
            pcall(function() CommE_:FireServer(k) end)
        end
    end
end

-- ══════════════ GATHER (merged vào farm) ══════════════
local function pullEnemiesNearby(centerPos, exclude)
    local pulled = 0
    for _, e in ipairs(getEnemies()) do
        if e ~= exclude then
            local er = e:FindFirstChild("HumanoidRootPart")
            if er and (er.Position - centerPos).Magnitude < CFG.farmRange then
                pulled = pulled + 1
                if pulled <= 15 then
                    local angle = pulled * 0.5
                    local target = centerPos + Vector3.new(math.cos(angle) * 5, 0, math.sin(angle) * 5)
                    pcall(function() e:PivotTo(CFrame.new(target)) end)
                end
            end
        end
    end
end

-- ══════════════ QUEST (merged vào farm) ══════════════
local lastQuestTick = 0
local function tryQuest()
    if tick() - lastQuestTick < 5 then return end
    lastQuestTick = tick()
    local ls = LP:FindFirstChild("leaderstats")
    local lv = ls and ls:FindFirstChild("Level")
    if lv then
        pcall(function() CommF_:InvokeServer("startQuest", "Level", lv.Value) end)
    end
end

-- ══════════════ ESP ══════════════
local espSet = {}

local function clearESP(obj, tag)
    if not obj then return end
    local e = obj:FindFirstChild(tag or "ESP_HL", true)
    if e then e:Destroy() end
    local bb = obj:FindFirstChild("ESP_BB", true)
    if bb then bb:Destroy() end
end

local function makeESP(obj, color, label, hpBar)
    if obj:FindFirstChild("ESP_HL") then return end
    local hl = Instance.new("Highlight")
    hl.Name = "ESP_HL"
    hl.FillColor = color
    hl.OutlineColor = color
    hl.FillTransparency = 0.6
    hl.OutlineTransparency = 0
    hl.Parent = obj

    local attach = obj:FindFirstChild("HumanoidRootPart") or obj:FindFirstChildWhichIsA("BasePart") or obj.PrimaryPart
    if not attach then return end

    local bb = Instance.new("BillboardGui")
    bb.Name = "ESP_BB"
    bb.Size = UDim2.new(0, 130, 0, hpBar and 52 or 24)
    bb.StudsOffset = Vector3.new(0, 3, 0)
    bb.AlwaysOnTop = true
    bb.Parent = attach

    local nm = Instance.new("TextLabel")
    nm.Size = UDim2.new(1, 0, 0, 17)
    nm.BackgroundTransparency = 1
    nm.TextColor3 = color
    nm.Font = Enum.Font.GothamBold
    nm.TextSize = 12
    nm.TextStrokeTransparency = 0.3
    nm.TextStrokeColor3 = Color3.new(0, 0, 0)
    nm.Text = label
    nm.Parent = bb

    if hpBar then
        local bg = Instance.new("Frame")
        bg.Size = UDim2.new(0.9, 0, 0, 8)
        bg.Position = UDim2.new(0.05, 0, 0, 20)
        bg.BackgroundColor3 = Color3.fromRGB(35, 45, 38)
        bg.BorderSizePixel = 0
        bg.Parent = bb
        local fc = Instance.new("UICorner"); fc.CornerRadius = UDim.new(0, 3); fc.Parent = bg

        local fill = Instance.new("Frame")
        fill.Name = "Fill"
        fill.Size = UDim2.new(1, 0, 1, 0)
        fill.BackgroundColor3 = color
        fill.BorderSizePixel = 0
        fill.Parent = bg
        local fco = Instance.new("UICorner"); fco.CornerRadius = UDim.new(0, 3); fco.Parent = fill

        local ds = Instance.new("TextLabel")
        ds.Name = "Dist"
        ds.Size = UDim2.new(1, 0, 0, 14)
        ds.Position = UDim2.new(0, 0, 0, 32)
        ds.BackgroundTransparency = 1
        ds.TextColor3 = C.dim
        ds.Font = Enum.Font.Gotham
        ds.TextSize = 10
        ds.Text = ""
        ds.Parent = bb
    end
end

local function tickESP()
    -- clear hết nếu tắt hẳn
    if not CFG.esp then
        for obj, _ in pairs(espSet) do clearESP(obj) end
        espSet = {}
        return
    end

    local _, r = getChar()
    local seen = {}

    -- enemy ESP
    if CFG.esp then
        for _, e in ipairs(getEnemies()) do
            seen[e] = true
            espSet[e] = true
            makeESP(e, C.acc, e.Name, true)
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
    end

    -- player ESP
    if CFG.espPlayers then
        for _, pl in ipairs(P:GetPlayers()) do
            if pl ~= LP and pl.Character then
                seen[pl.Character] = true
                espSet[pl.Character] = true
                makeESP(pl.Character, Color3.fromRGB(80, 180, 255), pl.Name, true)
                local pr = pl.Character:FindFirstChild("HumanoidRootPart")
                local ph = pl.Character:FindFirstChildOfClass("Humanoid")
                local bb = pr and pr:FindFirstChild("ESP_BB")
                if bb and ph then
                    local fill = bb:FindFirstChild("Fill", true)
                    if fill then fill.Size = UDim2.new(ph.Health / ph.MaxHealth, 0, 1, 0) end
                    local ds = bb:FindFirstChild("Dist")
                    if ds and r and pr then
                        ds.Text = string.format("%.0fm", (pr.Position - r.Position).Magnitude)
                    end
                end
            end
        end
    end

    -- fruit ESP
    if CFG.espFruits then
        for _, obj in ipairs(workspace:GetChildren()) do
            if obj:IsA("Tool") and obj.Name:lower():find("fruit") then
                seen[obj] = true
                espSet[obj] = true
                makeESP(obj, Color3.fromRGB(255, 220, 80), obj.Name, false)
            elseif obj:IsA("Model") and obj.Name:lower():find("fruit") then
                seen[obj] = true
                espSet[obj] = true
                makeESP(obj, Color3.fromRGB(255, 220, 80), obj.Name, false)
            end
        end
        -- fallback: fruit folder
        local ff = workspace:FindFirstChild("Fruits") or workspace:FindFirstChild("FruitSpawner")
        if ff then
            for _, obj in ipairs(ff:GetDescendants()) do
                if (obj:IsA("Tool") or obj:IsA("Model") or obj:IsA("Part"))
                    and (obj.Name:lower():find("fruit") or obj:GetAttribute("Fruit")) then
                    seen[obj] = true
                    espSet[obj] = true
                    makeESP(obj, Color3.fromRGB(255, 220, 80), obj.Name, false)
                end
            end
        end
    end

    -- flower / V2 race quest item ESP
    if CFG.espFlowers then
        local patterns = {"flower","petal","feather","crystal","gem","shard","fragment","essence","orb","pearl","trophy","artifact"}
        for _, obj in ipairs(workspace:GetDescendants()) do
            if (obj:IsA("Part") or obj:IsA("Model")) and not seen[obj] then
                local n = obj.Name:lower()
                local match = false
                for _, p in ipairs(patterns) do
                    if n:find(p, 1, true) then match = true; break end
                end
                if match and not obj:IsDescendantOf(LP.Character or LP) then
                    seen[obj] = true
                    espSet[obj] = true
                    makeESP(obj, Color3.fromRGB(255, 100, 220), obj.Name, false)
                end
            end
        end
    end

    -- cleanup
    for obj, _ in pairs(espSet) do
        if not seen[obj] then clearESP(obj); espSet[obj] = nil end
    end
end

-- ══════════════ TELEPORT ══════════════
local ISLANDS = {
    ["Sea 1"] = {
        ["Starter Island"]   = Vector3.new(-1070, 15, -1070),
        ["Marine Fortress"]  = Vector3.new(-2550, 15, -120),
        ["Jungle"]           = Vector3.new(-1570, 15, 200),
        ["Pirate Village"]   = Vector3.new(-750, 15, 4300),
        ["Desert"]           = Vector3.new(840, 15, 2750),
        ["Frozen Village"]   = Vector3.new(-60, 15, 1530),
        ["Marine Ford"]      = Vector3.new(-2050, 15, -3470),
        ["Skylands"]         = Vector3.new(220, 15, 660),
        ["Prison"]           = Vector3.new(3450, 15, 950),
        ["Colosseum"]        = Vector3.new(3750, 15, -870),
        ["Magma Village"]    = Vector3.new(-5300, 15, -170),
        ["Underwater City"]  = Vector3.new(6000, 15, -1200),
        ["Fountain City"]    = Vector3.new(3400, 15, 3750),
    },
    ["Sea 2"] = {
        ["Kingdom of Rose"]  = Vector3.new(400, 15, 3400),
        ["Green Zone"]       = Vector3.new(500, 15, -2500),
        ["Graveyard"]        = Vector3.new(-4000, 15, 1500),
        ["Snow Mountain"]    = Vector3.new(200, 15, 5000),
        ["Hot and Cold"]     = Vector3.new(2200, 15, 6400),
        ["Cursed Ship"]      = Vector3.new(9500, 15, 5000),
        ["Ice Castle"]       = Vector3.new(-5400, 15, 5500),
        ["Forgotten Island"] = Vector3.new(-5000, 15, 3000),
        ["Factory"]          = Vector3.new(1900, 15, -3000),
        ["Sunken City"]      = Vector3.new(-1500, 15, -6500),
    },
    ["Sea 3"] = {
        ["Port Town"]        = Vector3.new(3500, 15, 6200),
        ["Hydra Island"]     = Vector3.new(1500, 15, -4800),
        ["Great Tree"]       = Vector3.new(-1500, 15, -6800),
        ["Floating Turtle"]  = Vector3.new(3000, 15, -4000),
        ["Haunted Castle"]   = Vector3.new(-3700, 15, -5700),
        ["Sea of Treats"]    = Vector3.new(2500, 15, -10000),
        ["Castle on the Sea"]= Vector3.new(1000, 15, 7200),
        ["Tiki Outpost"]     = Vector3.new(2000, 15, 3500),
    },
}

local function teleportIsland(name)
    local _, r = getChar()
    if not r then return end

    -- 1. Thử tìm trong workspace trước (chính xác hơn)
    local searchPaths = {
        workspace,
        workspace:FindFirstChild("Map"),
        workspace:FindFirstChild("Islands"),
        workspace:FindFirstChild("Map") and workspace.Map:FindFirstChild("Islands"),
    }
    for _, root in ipairs(searchPaths) do
        if root then
            for _, obj in ipairs(root:GetDescendants()) do
                if (obj:IsA("Model") or obj:IsA("BasePart"))
                    and obj.Name:lower():find(name:lower(), 1, true) then
                    local pos
                    if obj:IsA("Model") then
                        pos = obj:GetPivot().Position
                    else
                        pos = obj.Position
                    end
                    if pos then
                        r.CFrame = CFrame.new(pos + Vector3.new(0, 25, 0))
                        return true
                    end
                end
            end
        end
    end

    -- 2. Fallback: dùng toạ độ đã lưu (Y=40 để an toàn)
    for _, sea in pairs(ISLANDS) do
        if sea[name] then
            r.CFrame = CFrame.new(sea[name] + Vector3.new(0, 25, 0))
            return true
        end
    end
    return false
end

-- ══════════════ GUI ══════════════
local gui = Instance.new("ScreenGui")
gui.Name = "BF_Outcome_v3"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = LP:WaitForChild("PlayerGui")

local function corner(p, r) local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, r); c.Parent = p; return c end
local function stroke(p, col, t) local s = Instance.new("UIStroke"); s.Color = col; s.Thickness = t or 1.5; s.Parent = p; return s end

-- ══════════ MAIN WINDOW ══════════
local main = Instance.new("Frame")
main.Size = UDim2.new(0, 340, 0, 500)
main.Position = UDim2.new(0.5, -170, 0.5, -250)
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
tt.Text = "OUTCOME // Blox Fruits v3"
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

local drag, ds, sp
tb.InputBegan:Connect(function(i
