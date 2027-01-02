--[[
    ICE BOOST by EnderVNPhat  |  Blox Fruits FPS booster (chi thay doi hien thi tren may ban)
    Dan thang vao executor (Delta, Arceus X, ...) roi Execute.

    - Icon FPS nho mau xanh ngoc: keo de di chuyen, cham de mo/dong menu.
    - Cong tac "Giam lag": tat render 3D (NPC, quai, trai ac quy, map, hieu ung,
      nguoi choi khac). Chi con GUI. Tat cong tac de tro lai binh thuong.
    - "Auto Boost Performance": luu vao file, lan execute sau tu bat giam lag.
    - Khong dung toi server, khong sua du lieu game.
]]

-- ========================= CAU HINH =========================
local FORCE_HIDE_MODE = false          -- true: bo qua tat render 3D, dung che do an tung vat the
local CONFIG_FILE = "IceBoost_BloxFruits.json"
local AUTO_BOOST_DELAY = 1.5           -- giay cho GUI hien truoc khi tu bat
-- ============================================================

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local HttpService = game:GetService("HttpService")
local Lighting = game:GetService("Lighting")
local Workspace = game:GetService("Workspace")

if not game:IsLoaded() then
    game.Loaded:Wait()
end

local LocalPlayer = Players.LocalPlayer
while not LocalPlayer do
    task.wait(0.1)
    LocalPlayer = Players.LocalPlayer
end

local genv = (type(getgenv) == "function" and getgenv()) or _G

-- Execute lai: go ban cu (va khoi phuc hien thi) truoc khi tao ban moi
if type(genv.IceBoost) == "table" and type(genv.IceBoost.Destroy) == "function" then
    pcall(genv.IceBoost.Destroy)
end

local connections = {}
local function track(conn)
    connections[#connections + 1] = conn
    return conn
end

-- ========================= LUU CAU HINH =========================
local function canUseFiles()
    return type(isfile) == "function" and type(readfile) == "function" and type(writefile) == "function"
end

local function loadConfig()
    local cfg = { auto = false, hideMode = false }
    if canUseFiles() then
        local ok, raw = pcall(function()
            if isfile(CONFIG_FILE) then
                return readfile(CONFIG_FILE)
            end
            return nil
        end)
        if ok and type(raw) == "string" and raw ~= "" then
            local ok2, data = pcall(function()
                return HttpService:JSONDecode(raw)
            end)
            if ok2 and type(data) == "table" then
                cfg.auto = (data.auto == true)
                cfg.hideMode = (data.hideMode == true)
            end
        end
    elseif type(genv.__IceBoostCfg) == "table" then
        cfg.auto = (genv.__IceBoostCfg.auto == true)
        cfg.hideMode = (genv.__IceBoostCfg.hideMode == true)
    end
    return cfg
end

-- tra ve true neu da ghi duoc ra file
local function saveConfig(cfg)
    local payload = { auto = (cfg.auto == true), hideMode = (cfg.hideMode == true) }
    genv.__IceBoostCfg = payload
    if not canUseFiles() then
        return false
    end
    local ok = pcall(function()
        writefile(CONFIG_FILE, HttpService:JSONEncode(payload))
    end)
    return ok
end

local cfg = loadConfig()

-- ========================= DONG CO GIAM LAG =========================
local HIDE_ENABLED = {
    ParticleEmitter = true, Trail = true, Beam = true, Fire = true, Smoke = true,
    Sparkles = true, Highlight = true, BillboardGui = true, SurfaceGui = true,
    PointLight = true, SpotLight = true, SurfaceLight = true, Clouds = true,
    BloomEffect = true, BlurEffect = true, ColorCorrectionEffect = true,
    SunRaysEffect = true, DepthOfFieldEffect = true,
}
local HIDE_TRANSPARENCY = { Decal = true, Texture = true }

local Boost = { mode = nil, forceHide = (cfg.hideMode == true) } -- mode: nil | "3d" | "hide"

local saved = setmetatable({}, { __mode = "k" }) -- instance -> { prop = giaTriGoc }
local envSaved = {}
local hideConns = {}
local hideActive = false
local hideLite = false
local hideToken = 0

local function remember(inst, prop, newValue)
    local rec = saved[inst]
    if not rec then
        rec = {}
        saved[inst] = rec
    end
    if rec[prop] == nil then
        local ok, old = pcall(function()
            return inst[prop]
        end)
        if not ok or old == nil then
            return
        end
        rec[prop] = old
    end
    pcall(function()
        inst[prop] = newValue
    end)
end

local function hideOne(inst)
    local cn = inst.ClassName
    if cn == "Terrain" then
        return
    end
    if hideLite then
        if HIDE_ENABLED[cn] then
            remember(inst, "Enabled", false)
        elseif cn == "Humanoid" then
            remember(inst, "DisplayDistanceType", Enum.HumanoidDisplayDistanceType.None)
        end
        return
    end
    if HIDE_ENABLED[cn] then
        remember(inst, "Enabled", false)
    elseif HIDE_TRANSPARENCY[cn] then
        remember(inst, "Transparency", 1)
    elseif cn == "Humanoid" then
        remember(inst, "DisplayDistanceType", Enum.HumanoidDisplayDistanceType.None)
    elseif inst:IsA("BasePart") then
        remember(inst, "Transparency", 1)
        remember(inst, "CastShadow", false)
    end
end

local function setEnv(obj, prop, value)
    local ok, old = pcall(function()
        return obj[prop]
    end)
    if not ok then
        return
    end
    envSaved[#envSaved + 1] = { obj = obj, prop = prop, old = old }
    pcall(function()
        obj[prop] = value
    end)
end

local function applyEnvironment()
    envSaved = {}
    setEnv(Lighting, "GlobalShadows", false)
    local terrain = Workspace:FindFirstChildOfClass("Terrain")
    if terrain then
        setEnv(terrain, "Decoration", false)
        setEnv(terrain, "WaterWaveSize", 0)
        setEnv(terrain, "WaterWaveSpeed", 0)
        setEnv(terrain, "WaterReflectance", 0)
        setEnv(terrain, "WaterTransparency", 1)
    end
    local okS, rs = pcall(function()
        return settings().Rendering
    end)
    if okS and rs then
        setEnv(rs, "QualityLevel", Enum.QualityLevel.Level01)
    end
end

local function restoreEnvironment()
    for i = #envSaved, 1, -1 do
        local e = envSaved[i]
        pcall(function()
            e.obj[e.prop] = e.old
        end)
    end
    envSaved = {}
end

local function startHide(lite)
    hideToken = hideToken + 1
    local myToken = hideToken
    hideActive = true
    hideLite = (lite == true)
    applyEnvironment()

    hideConns[#hideConns + 1] = Workspace.DescendantAdded:Connect(function(d)
        if hideActive then
            pcall(hideOne, d)
        end
    end)
    hideConns[#hideConns + 1] = Lighting.DescendantAdded:Connect(function(d)
        if hideActive then
            pcall(hideOne, d)
        end
    end)

    task.spawn(function()
        local lightList = Lighting:GetDescendants()
        for i = 1, #lightList do
            pcall(hideOne, lightList[i])
        end
        local list = Workspace:GetDescendants()
        for i = 1, #list do
            if myToken ~= hideToken then
                return
            end
            pcall(hideOne, list[i])
            if i % 300 == 0 then
                task.wait()
            end
        end
    end)
end

local function stopHide()
    hideActive = false
    hideToken = hideToken + 1
    for _, c in ipairs(hideConns) do
        pcall(function()
            c:Disconnect()
        end)
    end
    hideConns = {}

    local list = {}
    for inst, rec in pairs(saved) do
        list[#list + 1] = { inst, rec }
    end
    saved = setmetatable({}, { __mode = "k" })

    for i = 1, #list do
        local inst, rec = list[i][1], list[i][2]
        for prop, old in pairs(rec) do
            pcall(function()
                inst[prop] = old
            end)
        end
        if i % 300 == 0 then
            task.wait()
        end
    end
    restoreEnvironment()
end

function Boost.Enable()
    if not (FORCE_HIDE_MODE or Boost.forceHide) then
        local ok = pcall(function()
            RunService:Set3dRenderingEnabled(false)
        end)
        if ok then
            Boost.mode = "3d"
            startHide(true)
            return
        end
    end
    Boost.mode = "hide"
    startHide()
end

function Boost.Disable()
    local mode = Boost.mode
    Boost.mode = nil
    if mode == "3d" then
        pcall(function()
            RunService:Set3dRenderingEnabled(true)
        end)
        stopHide()
    elseif mode == "hide" then
        stopHide()
    end
end


-- ========================= GO NHAN VAT / QUAI KHOI CLIENT (thu nghiem) =========================
-- Moi Model co Humanoid (tru nhan vat cua ban) duoc tam thoi chuyen Parent = nil tren may ban.
-- Tat di se tra ve Parent cu. Khong luu vao file: execute lai la ve trang thai binh thuong.
local Actors = { active = false, token = 0, conns = {} }
local parked = setmetatable({}, { __mode = "k" }) -- model -> parent cu

local function parkActor(hum)
    local model = hum.Parent
    if not model or not model:IsA("Model") then
        return
    end
    local own = LocalPlayer.Character
    if own and (model == own or model:IsDescendantOf(own)) then
        return
    end
    if parked[model] ~= nil then
        return
    end
    local parent = model.Parent
    if not parent then
        return
    end
    parked[model] = parent
    pcall(function()
        model.Parent = nil
    end)
end

function Actors.Enable()
    if Actors.active then
        return
    end
    Actors.active = true
    Actors.token = Actors.token + 1
    local myToken = Actors.token
    Actors.conns[#Actors.conns + 1] = Workspace.DescendantAdded:Connect(function(d)
        if Actors.active and d.ClassName == "Humanoid" then
            task.defer(function()
                if Actors.active then
                    pcall(parkActor, d)
                end
            end)
        end
    end)
    task.spawn(function()
        local list = Workspace:GetDescendants()
        local humans = {}
        for i = 1, #list do
            if list[i].ClassName == "Humanoid" then
                humans[#humans + 1] = list[i]
            end
            if i % 2000 == 0 then
                task.wait()
                if myToken ~= Actors.token then
                    return
                end
            end
        end
        for i = 1, #humans do
            if myToken ~= Actors.token then
                return
            end
            pcall(parkActor, humans[i])
            if i % 25 == 0 then
                task.wait()
            end
        end
    end)
end

function Actors.Disable()
    if not Actors.active then
        return
    end
    Actors.active = false
    Actors.token = Actors.token + 1
    for _, c in ipairs(Actors.conns) do
        pcall(function()
            c:Disconnect()
        end)
    end
    Actors.conns = {}
    local list = {}
    for model, parent in pairs(parked) do
        list[#list + 1] = { model, parent }
    end
    parked = setmetatable({}, { __mode = "k" })
    for i = 1, #list do
        local model, parent = list[i][1], list[i][2]
        pcall(function()
            if parent:IsDescendantOf(game) then
                model.Parent = parent
            end
        end)
        if i % 20 == 0 then
            task.wait()
        end
    end
end

-- ========================= GUI: TIEN ICH =========================
local C = {
    navy = Color3.fromRGB(14, 44, 64),
    teal = Color3.fromRGB(46, 232, 212),
    tealBright = Color3.fromRGB(90, 248, 228),
    tealDim = Color3.fromRGB(28, 140, 138),
    ice = Color3.fromRGB(205, 245, 255),
    mute = Color3.fromRGB(122, 192, 210),
    off = Color3.fromRGB(44, 74, 94),
    white = Color3.fromRGB(255, 255, 255),
}

local function corner(inst, radius)
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, radius)
    c.Parent = inst
    return c
end

local function stroke(inst, color, thickness, transparency)
    local s = Instance.new("UIStroke")
    s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    s.Color = color
    s.Thickness = thickness
    s.Transparency = transparency or 0
    s.Parent = inst
    return s
end

local function gradient(inst, c0, c1, rotation)
    local g = Instance.new("UIGradient")
    g.Color = ColorSequence.new(c0, c1)
    g.Rotation = rotation or 90
    g.Parent = inst
    return g
end

local function newLabel(parent, text, size, font, color, pos, sz, alignX)
    local l = Instance.new("TextLabel")
    l.BackgroundTransparency = 1
    l.Text = text
    l.TextSize = size
    l.Font = font
    l.TextColor3 = color
    l.Position = pos
    l.Size = sz
    l.TextXAlignment = alignX or Enum.TextXAlignment.Left
    l.TextYAlignment = Enum.TextYAlignment.Center
    l.TextTruncate = Enum.TextTruncate.AtEnd
    l.Parent = parent
    return l
end

-- Bong tuyet ve bang 3 thanh xoay 0/60/120 do + tam (khong can asset ID)
local function makeSnowflake(parent, size, color)
    local holder = Instance.new("Frame")
    holder.BackgroundTransparency = 1
    holder.Size = UDim2.fromOffset(size, size)
    holder.Parent = parent
    local thick = math.max(2, math.floor(size * 0.12))
    for i = 0, 2 do
        local bar = Instance.new("Frame")
        bar.AnchorPoint = Vector2.new(0.5, 0.5)
        bar.Position = UDim2.fromScale(0.5, 0.5)
        bar.Size = UDim2.new(1, 0, 0, thick)
        bar.BackgroundColor3 = color
        bar.BorderSizePixel = 0
        bar.Rotation = i * 60
        bar.Parent = holder
        corner(bar, thick / 2)
    end
    local hub = Instance.new("Frame")
    hub.AnchorPoint = Vector2.new(0.5, 0.5)
    hub.Position = UDim2.fromScale(0.5, 0.5)
    hub.Size = UDim2.fromOffset(thick + 3, thick + 3)
    hub.BackgroundColor3 = C.ice
    hub.BorderSizePixel = 0
    hub.Parent = holder
    corner(hub, (thick + 3) / 2)
    return holder
end

local function attachGui(g)
    local getters = {}
    if type(gethui) == "function" then
        getters[#getters + 1] = function()
            return gethui()
        end
    end
    getters[#getters + 1] = function()
        return game:GetService("CoreGui")
    end
    getters[#getters + 1] = function()
        return LocalPlayer:WaitForChild("PlayerGui", 5)
    end
    for _, getParent in ipairs(getters) do
        local okGet, parent = pcall(getParent)
        if okGet and parent then
            local okSet = pcall(function()
                g.Parent = parent
            end)
            if okSet and g.Parent == parent then
                return true
            end
        end
    end
    return false
end

-- ========================= GUI: DUNG GIAO DIEN =========================
local gui = Instance.new("ScreenGui")
gui.Name = "IceBoostGui"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 999
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

if not attachGui(gui) then
    warn("[IceBoost] Khong gan duoc GUI vao gethui / CoreGui / PlayerGui.")
    return
end

local MENU_W, MENU_H = 272, 300

-- ---- Icon FPS ----
local badge = Instance.new("TextButton")
badge.Name = "FpsBadge"
badge.Text = ""
badge.AutoButtonColor = false
badge.AnchorPoint = Vector2.new(0, 0)
badge.Size = UDim2.fromOffset(98, 40)
badge.Position = UDim2.new(0.5, -49, 0, 10)
badge.BackgroundColor3 = C.white
badge.BorderSizePixel = 0
badge.Parent = gui
corner(badge, 12)
local badgeStroke = stroke(badge, C.teal, 1.6, 0.1)
gradient(badge, Color3.fromRGB(20, 78, 92), Color3.fromRGB(7, 30, 44), 90)

local badgeFlake = makeSnowflake(badge, 24, C.teal)
badgeFlake.Position = UDim2.fromOffset(9, 8)

local fpsLabel = newLabel(badge, "--", 22, Enum.Font.SourceSansBold, C.tealBright,
    UDim2.fromOffset(40, 2), UDim2.fromOffset(52, 24), Enum.TextXAlignment.Center)
newLabel(badge, "FPS", 12, Enum.Font.SourceSansSemibold, C.mute,
    UDim2.fromOffset(40, 24), UDim2.fromOffset(52, 13), Enum.TextXAlignment.Center)

local dot = Instance.new("Frame")
dot.Size = UDim2.fromOffset(9, 9)
dot.Position = UDim2.new(1, -13, 0, 4)
dot.BackgroundColor3 = C.off
dot.BorderSizePixel = 0
dot.Parent = badge
corner(dot, 4.5)

-- ---- Menu ----
local menu = Instance.new("Frame")
menu.Name = "IceMenu"
menu.Size = UDim2.fromOffset(MENU_W, MENU_H)
menu.BackgroundColor3 = C.white
menu.BorderSizePixel = 0
menu.Visible = false
menu.Active = true
menu.ClipsDescendants = true
menu.Parent = gui
corner(menu, 14)
stroke(menu, C.teal, 1.5, 0.15)
gradient(menu, Color3.fromRGB(20, 66, 90), Color3.fromRGB(6, 20, 36), 90)

-- tuyet roi (tao truoc de nam duoi noi dung)
local flakes = {}
for i = 1, 10 do
    local s = math.random(2, 4)
    local f = Instance.new("Frame")
    f.Size = UDim2.fromOffset(s, s)
    f.BackgroundColor3 = C.ice
    f.BackgroundTransparency = 0.35 + math.random() * 0.35
    f.BorderSizePixel = 0
    f.Parent = menu
    corner(f, s)
    local fx, fy = math.random(0, MENU_W), math.random(0, MENU_H)
    f.Position = UDim2.fromOffset(fx, fy)
    flakes[i] = { frame = f, x = fx, y = fy, speed = math.random(12, 28), drift = math.random(-6, 6) }
end

local menuFlake = makeSnowflake(menu, 26, C.teal)
menuFlake.Position = UDim2.fromOffset(14, 10)
newLabel(menu, "ICE BOOST", 21, Enum.Font.SourceSansBold, C.ice,
    UDim2.fromOffset(50, 5), UDim2.fromOffset(160, 24))
newLabel(menu, "by EnderVNPhat", 14, Enum.Font.SourceSansBold, C.tealBright,
    UDim2.fromOffset(50, 26), UDim2.fromOffset(176, 17))

local closeBtn = Instance.new("TextButton")
closeBtn.Text = "X"
closeBtn.Font = Enum.Font.SourceSansBold
closeBtn.TextSize = 16
closeBtn.TextColor3 = C.ice
closeBtn.AutoButtonColor = true
closeBtn.BackgroundColor3 = C.navy
closeBtn.BorderSizePixel = 0
closeBtn.Size = UDim2.fromOffset(28, 28)
closeBtn.Position = UDim2.fromOffset(MENU_W - 40, 9)
closeBtn.Parent = menu
corner(closeBtn, 8)
stroke(closeBtn, C.tealDim, 1, 0.3)

local divider = Instance.new("Frame")
divider.Size = UDim2.fromOffset(MENU_W - 26, 2)
divider.Position = UDim2.fromOffset(13, 49)
divider.BackgroundColor3 = C.teal
divider.BorderSizePixel = 0
divider.Parent = menu
local dg = Instance.new("UIGradient")
dg.Transparency = NumberSequence.new({
    NumberSequenceKeypoint.new(0, 1),
    NumberSequenceKeypoint.new(0.5, 0),
    NumberSequenceKeypoint.new(1, 1),
})
dg.Parent = divider

local function makeSwitch(parent, x, y, initial, onChanged)
    local w, h = 44, 24
    local trackBtn = Instance.new("TextButton")
    trackBtn.Text = ""
    trackBtn.AutoButtonColor = false
    trackBtn.Size = UDim2.fromOffset(w, h)
    trackBtn.Position = UDim2.fromOffset(x, y)
    trackBtn.BorderSizePixel = 0
    trackBtn.BackgroundColor3 = C.off
    trackBtn.Parent = parent
    corner(trackBtn, h / 2)

    local knob = Instance.new("Frame")
    knob.AnchorPoint = Vector2.new(0, 0.5)
    knob.Size = UDim2.fromOffset(18, 18)
    knob.BackgroundColor3 = Color3.fromRGB(238, 253, 255)
    knob.BorderSizePixel = 0
    knob.Parent = trackBtn
    corner(knob, 9)

    local on = initial
    local function render(animate)
        local targetPos = on and UDim2.new(0, w - 21, 0.5, 0) or UDim2.new(0, 3, 0.5, 0)
        local targetCol = on and C.teal or C.off
        if animate then
            local info = TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
            TweenService:Create(knob, info, { Position = targetPos }):Play()
            TweenService:Create(trackBtn, info, { BackgroundColor3 = targetCol }):Play()
        else
            knob.Position = targetPos
            trackBtn.BackgroundColor3 = targetCol
        end
    end
    render(false)

    track(trackBtn.Activated:Connect(function()
        on = not on
        render(true)
        onChanged(on)
    end))

    return {
        Set = function(v)
            if v ~= on then
                on = v
                render(true)
            end
        end,
        Get = function()
            return on
        end,
    }
end

local body = Instance.new("ScrollingFrame")
body.Name = "Body"
body.Position = UDim2.fromOffset(0, 54)
body.Size = UDim2.fromOffset(MENU_W, MENU_H - 54)
body.BackgroundTransparency = 1
body.BorderSizePixel = 0
body.CanvasSize = UDim2.fromOffset(0, 384)
body.ScrollBarThickness = 3
body.ScrollBarImageColor3 = C.teal
body.ScrollingDirection = Enum.ScrollingDirection.Y
body.Parent = menu

local function makeRow(y, title, desc, initial, onChanged)
    local rowW = MENU_W - 26
    local row = Instance.new("Frame")
    row.Position = UDim2.fromOffset(13, y)
    row.Size = UDim2.fromOffset(rowW, 54)
    row.BackgroundColor3 = C.navy
    row.BackgroundTransparency = 0.1
    row.BorderSizePixel = 0
    row.Parent = body
    corner(row, 10)
    stroke(row, C.tealDim, 1, 0.35)
    newLabel(row, title, 15, Enum.Font.SourceSansBold, C.ice,
        UDim2.fromOffset(10, 6), UDim2.fromOffset(rowW - 66, 22))
    newLabel(row, desc, 13, Enum.Font.SourceSans, C.mute,
        UDim2.fromOffset(10, 28), UDim2.fromOffset(rowW - 66, 18))
    return makeSwitch(row, rowW - 54, 15, initial, onChanged)
end

local state = { boost = false, auto = cfg.auto, hideMode = cfg.hideMode }
local currentFps = 0
local refreshUI, setBoost, refreshNote

local statusLabel = newLabel(body, "", 14, Enum.Font.SourceSansBold, C.mute,
    UDim2.fromOffset(15, 2), UDim2.fromOffset(MENU_W - 30, 18))
local diagLabel = newLabel(body, "Phys ? \u{2022} HB ?\nInst ? \u{2022} Moving ?", 12, Enum.Font.SourceSans, C.ice,
    UDim2.fromOffset(15, 20), UDim2.fromOffset(MENU_W - 30, 30))
diagLabel.TextWrapped = true
diagLabel.TextTruncate = Enum.TextTruncate.None
local noteLabel = newLabel(body, "", 12, Enum.Font.SourceSans, C.mute,
    UDim2.fromOffset(15, 52), UDim2.fromOffset(MENU_W - 30, 28))
noteLabel.TextWrapped = true
noteLabel.TextTruncate = Enum.TextTruncate.None
noteLabel.TextYAlignment = Enum.TextYAlignment.Top

local mainSwitch = makeRow(84, "Giảm lag", "Ẩn mọi thứ 3D, chỉ giữ GUI", false, function(v)
    setBoost(v)
end)

local autoSwitch = makeRow(142, "Auto Boost Performance", "Tự bật ở lần execute sau", state.auto, function(v)
    state.auto = v
    local savedToFile = saveConfig({ auto = v, hideMode = state.hideMode })
    refreshNote(savedToFile)
end)

local hideSwitch = makeRow(200, "Chế độ ẩn vật thể", "Dùng nếu thế giới vẫn hiện", state.hideMode, function(v)
    state.hideMode = v
    Boost.forceHide = v
    saveConfig({ auto = state.auto, hideMode = v })
    if state.boost then
        task.spawn(function()
            setBoost(false)
            setBoost(true)
        end)
    end
end)

local fpsCapSwitch
fpsCapSwitch = makeRow(258, "Mở khóa trần FPS", "Thử nếu FPS kẹt ở 30", false, function(v)
    if type(setfpscap) ~= "function" then
        noteLabel.Text = "Executor không có setfpscap."
        fpsCapSwitch.Set(false)
        return
    end
    local ok = pcall(setfpscap, v and 240 or 60)
    noteLabel.Text = ok and (v and "Đã gọi setfpscap(240). Xem số FPS trên icon." or "Đã gọi setfpscap(60).")
        or "setfpscap báo lỗi."
end)

local actorsSwitch
actorsSwitch = makeRow(316, "Gỡ người chơi/quái", "Thử nghiệm: giảm tải CPU", false, function(v)
    if v then
        Actors.Enable()
    else
        Actors.Disable()
    end
end)

-- do thong so engine (de biet nut that o dau)
local Stats = game:GetService("Stats")
local function readStat(name)
    local ok, v = pcall(function()
        return Stats[name]
    end)
    if ok and type(v) == "number" then
        return v
    end
    return nil
end
local function fmtMs(v)
    return v and string.format("%.1fms", v) or "?"
end
local function fmtCount(v)
    if not v then
        return "?"
    end
    if v >= 1000 then
        return string.format("%.1fk", v / 1000)
    end
    return tostring(math.floor(v))
end
local function updateDiag()
    diagLabel.Text = "Phys " .. fmtMs(readStat("PhysicsStepTimeMs")) .. " \u{2022} HB " .. fmtMs(readStat("HeartbeatTimeMs"))
        .. "\nInst " .. fmtCount(readStat("InstanceCount")) .. " \u{2022} Moving " .. fmtCount(readStat("MovingPrimitivesCount"))
end

local HINT = "Kéo icon FPS để di chuyển \u{2022} chạm để mở/đóng menu."
refreshNote = function(savedToFile)
    if state.auto and savedToFile == false then
        noteLabel.Text = "Executor không ghi được file: Auto chỉ có hiệu lực trong phiên này."
    elseif not canUseFiles() then
        noteLabel.Text = "Executor không có writefile: Auto chỉ giữ trong phiên này. " .. HINT
    else
        noteLabel.Text = HINT
    end
end
refreshNote(nil)

-- ========================= VI TRI / KEO THA =========================
local function placeMenu()
    local screen = gui.AbsoluteSize
    local bp = badge.AbsolutePosition - gui.AbsolutePosition
    local bs = badge.AbsoluteSize
    local x = math.clamp(bp.X + bs.X / 2 - MENU_W / 2, 4, math.max(4, screen.X - MENU_W - 4))
    local y = bp.Y + bs.Y + 8
    if y + MENU_H > screen.Y - 4 then
        y = bp.Y - MENU_H - 8
    end
    y = math.clamp(y, 4, math.max(4, screen.Y - MENU_H - 4))
    menu.Position = UDim2.fromOffset(x, y)
end

local snowConn = nil
local function startSnow()
    if snowConn then
        return
    end
    snowConn = RunService.Heartbeat:Connect(function(dt)
        for i = 1, #flakes do
            local f = flakes[i]
            f.y = f.y + f.speed * dt
            f.x = f.x + f.drift * dt
            if f.y > MENU_H + 4 then
                f.y = -6
                f.x = math.random(0, MENU_W)
            end
            if f.x < -6 then
                f.x = MENU_W + 4
            elseif f.x > MENU_W + 6 then
                f.x = -4
            end
            f.frame.Position = UDim2.fromOffset(f.x, f.y)
        end
    end)
end
local function stopSnow()
    if snowConn then
        snowConn:Disconnect()
        snowConn = nil
    end
end

local function setMenuVisible(v)
    if v == menu.Visible then
        return
    end
    if v then
        placeMenu()
        menu.Visible = true
        startSnow()
    else
        menu.Visible = false
        stopSnow()
    end
end

track(closeBtn.Activated:Connect(function()
    setMenuVisible(false)
end))

local function isPointer(input)
    local t = input.UserInputType
    return t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch
end

local function sameInput(a, b)
    if a == b then
        return true
    end
    return a.UserInputType == Enum.UserInputType.MouseButton1
        and b.UserInputType == Enum.UserInputType.MouseButton1
end

local drag = { input = nil, startInput = nil, startPos = nil, moved = false }

track(badge.InputBegan:Connect(function(input)
    if drag.input or not isPointer(input) then
        return
    end
    drag.input = input
    drag.startInput = Vector2.new(input.Position.X, input.Position.Y)
    drag.startPos = badge.AbsolutePosition - gui.AbsolutePosition
    drag.moved = false
end))

track(UserInputService.InputChanged:Connect(function(input)
    if not drag.input then
        return
    end
    local t = input.UserInputType
    local isMove = (t == Enum.UserInputType.MouseMovement and drag.input.UserInputType == Enum.UserInputType.MouseButton1)
        or (t == Enum.UserInputType.Touch and input == drag.input)
    if not isMove then
        return
    end
    local delta = Vector2.new(input.Position.X, input.Position.Y) - drag.startInput
    if not drag.moved and delta.Magnitude > 8 then
        drag.moved = true
    end
    if drag.moved then
        local screen = gui.AbsoluteSize
        local sz = badge.AbsoluteSize
        local x = math.clamp(drag.startPos.X + delta.X, 0, math.max(0, screen.X - sz.X))
        local y = math.clamp(drag.startPos.Y + delta.Y, 0, math.max(0, screen.Y - sz.Y))
        badge.Position = UDim2.fromOffset(x, y)
        if menu.Visible then
            placeMenu()
        end
    end
end))

track(UserInputService.InputEnded:Connect(function(input)
    if not drag.input or not sameInput(input, drag.input) then
        return
    end
    local wasTap = not drag.moved
    drag.input = nil
    if wasTap then
        setMenuVisible(not menu.Visible)
    end
end))

track(gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
    local screen = gui.AbsoluteSize
    local sz = badge.AbsoluteSize
    if screen.X <= 0 or screen.Y <= 0 or sz.X <= 0 then
        return
    end
    local pos = badge.AbsolutePosition - gui.AbsolutePosition
    badge.Position = UDim2.fromOffset(
        math.clamp(pos.X, 0, math.max(0, screen.X - sz.X)),
        math.clamp(pos.Y, 0, math.max(0, screen.Y - sz.Y))
    )
    if menu.Visible then
        placeMenu()
    end
end))

-- ========================= TRANG THAI / BAT TAT =========================
refreshUI = function()
    mainSwitch.Set(state.boost)
    autoSwitch.Set(state.auto)
    hideSwitch.Set(state.hideMode)
    if state.boost then
        if Boost.mode == "3d" then
            statusLabel.Text = "Đang BẬT \u{2022} render 3D đã tắt"
        else
            statusLabel.Text = "Đang BẬT \u{2022} chế độ ẩn vật thể"
        end
        statusLabel.TextColor3 = C.teal
        dot.BackgroundColor3 = C.tealBright
        badgeStroke.Color = C.tealBright
    else
        statusLabel.Text = "Đang TẮT \u{2022} hiển thị bình thường"
        statusLabel.TextColor3 = C.mute
        dot.BackgroundColor3 = C.off
        badgeStroke.Color = C.teal
    end
end

local busy = false
setBoost = function(on)
    if busy or on == state.boost then
        refreshUI()
        return
    end
    busy = true
    local ok, err = pcall(function()
        if on then
            Boost.Enable()
        else
            Boost.Disable()
        end
    end)
    busy = false
    if ok then
        state.boost = on
        if on then
            local before = currentFps
            task.delay(4, function()
                if state.boost and gui.Parent then
                    noteLabel.Text = "FPS trước: " .. tostring(before) .. " \u{2192} sau: " .. tostring(currentFps)
                        .. " (" .. tostring(Boost.mode) .. ")"
                end
            end)
        end
    else
        warn("[IceBoost] " .. tostring(err))
    end
    refreshUI()
end

-- ========================= FPS THUC =========================
local frames, lastT = 0, os.clock()
track(RunService.Heartbeat:Connect(function()
    frames = frames + 1
    local now = os.clock()
    local dt = now - lastT
    if dt >= 0.5 then
        currentFps = math.floor(frames / dt + 0.5)
        local text = tostring(currentFps)
        if fpsLabel.Text ~= text then
            fpsLabel.Text = text
        end
        if menu.Visible then
            updateDiag()
        end
        frames = 0
        lastT = now
    end
end))

-- ========================= GO BO / EXECUTE LAI =========================
local api = {}
local function destroy()
    pcall(Actors.Disable)
    pcall(function()
        if Boost.mode then
            Boost.Disable()
        end
    end)
    stopSnow()
    for _, c in ipairs(connections) do
        pcall(function()
            c:Disconnect()
        end)
    end
    connections = {}
    pcall(function()
        gui:Destroy()
    end)
    if genv.IceBoost == api then
        genv.IceBoost = nil
    end
end
api.Destroy = destroy
genv.IceBoost = api

refreshUI()

if state.auto then
    task.delay(AUTO_BOOST_DELAY, function()
        if gui.Parent then
            setBoost(true)
        end
    end)
end

print("[IceBoost by EnderVNPhat] Sẵn sàng. Chạm icon FPS để mở menu.")
