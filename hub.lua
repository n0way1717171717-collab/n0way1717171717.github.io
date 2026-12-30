--[[
    OpenHub | Blox Fruits
    Открытый хаб без ключей. Код можно свободно читать и менять.
    Вкладки: Море (Sea Beasts), Фарм (мобы/мастерство), Игрок, ESP, Разное.
    Запуск: loadstring(game:HttpGet("RAW-ссылка на loader.lua"))()
]]

if getgenv and getgenv().OpenHub_Loaded then
    return
end
if getgenv then
    getgenv().OpenHub_Loaded = true
end

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local VIM = game:GetService("VirtualInputManager")
local VU = game:GetService("VirtualUser")
local TeleportService = game:GetService("TeleportService")
local StarterGui = game:GetService("StarterGui")
local CoreGui = game:GetService("CoreGui")

local LP = Players.LocalPlayer

-- ======================= СОСТОЯНИЕ (настройки) =======================
local S = {
    -- Море
    AutoSeaBeast = false,
    SeaHover = 60,          -- высота над Sea Beast
    SeaSkills = true,       -- использовать скиллы фрукта Z X C V
    -- Фарм
    KillAura = false,
    Mastery = false,        -- режим прокачки фрукта (спам скиллов)
    FarmDist = 300,         -- радиус поиска мобов
    Hover = 9,              -- высота над мобом
    Filter = "",            -- фильтр по имени моба (для lair/конкретных мобов)
    Weapon = "Melee",       -- Melee / Sword / Gun / Blox Fruit
    -- Игрок
    SpeedEnabled = false,
    Speed = 100,
    JumpEnabled = false,
    Jump = 100,
    Noclip = false,
    AntiAFK = true,
    -- ESP
    EspEnemies = false,
    EspSea = false,
    EspBoats = false,
}

-- ======================= УТИЛИТЫ =======================
local function notify(text)
    pcall(function()
        StarterGui:SetCore("SendNotification", {
            Title = "OpenHub",
            Text = text,
            Duration = 4,
        })
    end)
end

local function getChar() return LP.Character end
local function getRoot()
    local c = getChar()
    return c and c:FindFirstChild("HumanoidRootPart")
end
local function getHum()
    local c = getChar()
    return c and c:FindFirstChildOfClass("Humanoid")
end

local function equip(tooltip)
    local char, hum = getChar(), getHum()
    if not char or not hum then return end
    local current = char:FindFirstChildOfClass("Tool")
    if current and current.ToolTip == tooltip then return end
    local bp = LP:FindFirstChildOfClass("Backpack")
    if not bp then return end
    for _, tool in ipairs(bp:GetChildren()) do
        if tool:IsA("Tool") and tool.ToolTip == tooltip then
            pcall(function() hum:EquipTool(tool) end)
            return
        end
    end
end

local function aimAt(pos)
    local cam = workspace.CurrentCamera
    if cam then
        cam.CFrame = CFrame.lookAt(cam.CFrame.Position, pos)
    end
end

local function pressSkill(key, hold)
    local kc = Enum.KeyCode[key]
    if not kc then return end
    pcall(function()
        VIM:SendKeyEvent(true, kc, false, game)
        task.wait(hold or 0.08)
        VIM:SendKeyEvent(false, kc, false, game)
    end)
end

local function attack(targetPos)
    aimAt(targetPos)
    local char = getChar()
    local tool = char and char:FindFirstChildOfClass("Tool")
    if tool then
        pcall(function() tool:Activate() end)
    end
    pcall(function()
        VU:CaptureController()
        local cam = workspace.CurrentCamera
        local pos = Vector2.new(512, 512)
        VU:Button1Down(pos, cam and cam.CFrame)
        task.wait(0.03)
        VU:Button1Up(pos, cam and cam.CFrame)
    end)
end

local function aliveModel(m)
    local hrp = m:FindFirstChild("HumanoidRootPart")
    local hum = m:FindFirstChildOfClass("Humanoid")
    if hrp and hum and hum.Health > 0 then
        return hrp, hum
    end
    return nil
end

local function nearestInFolder(folderName, maxDist, nameFilter)
    local root = getRoot()
    local folder = workspace:FindFirstChild(folderName)
    if not root or not folder then return nil end
    local best, bestDist
    for _, m in ipairs(folder:GetChildren()) do
        if m:IsA("Model") then
            local hrp = aliveModel(m)
            if hrp then
                local pass = nameFilter == ""
                    or string.find(string.lower(m.Name), string.lower(nameFilter), 1, true)
                if pass then
                    local d = (hrp.Position - root.Position).Magnitude
                    if d <= maxDist and (not bestDist or d < bestDist) then
                        best, bestDist = m, d
                    end
                end
            end
        end
    end
    return best
end

-- встать над целью и бить; смотрим вниз, чтобы мили-атаки доставали
local function hoverAttack(model, height, useSkills)
    local hrp = aliveModel(model)
    local root = getRoot()
    if not hrp or not root then return end
    root.CFrame = hrp.CFrame * CFrame.new(0, height, 0) * CFrame.Angles(math.rad(-90), 0, 0)
    root.AssemblyLinearVelocity = Vector3.zero
    attack(hrp.Position)
    if useSkills then
        for _, k in ipairs({ "Z", "X", "C", "V" }) do
            pressSkill(k, 0.08)
            task.wait(0.12)
        end
    end
end

-- ======================= GUI БИБЛИОТЕКА =======================
local gui = Instance.new("ScreenGui")
gui.Name = "OpenHub"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.DisplayOrder = 999
gui.Parent = (gethui and gethui()) or CoreGui

local COL = {
    bg = Color3.fromRGB(24, 24, 30),
    panel = Color3.fromRGB(32, 32, 40),
    row = Color3.fromRGB(40, 40, 50),
    accent = Color3.fromRGB(90, 170, 255),
    text = Color3.fromRGB(235, 235, 240),
    dim = Color3.fromRGB(150, 150, 160),
    off = Color3.fromRGB(70, 70, 80),
}

local function corner(parent, r)
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, r or 6)
    c.Parent = parent
    return c
end

local main = Instance.new("Frame")
main.Name = "Main"
main.Size = UDim2.fromOffset(480, 330)
main.Position = UDim2.new(0.5, -240, 0.5, -165)
main.BackgroundColor3 = COL.bg
main.BorderSizePixel = 0
main.Parent = gui
corner(main, 10)

local title = Instance.new("Frame")
title.Size = UDim2.new(1, 0, 0, 34)
title.BackgroundColor3 = COL.panel
title.BorderSizePixel = 0
title.Parent = main
corner(title, 10)

local titleLabel = Instance.new("TextLabel")
titleLabel.Size = UDim2.new(1, -80, 1, 0)
titleLabel.Position = UDim2.fromOffset(12, 0)
titleLabel.BackgroundTransparency = 1
titleLabel.Text = "OpenHub | Blox Fruits (без ключа)"
titleLabel.TextColor3 = COL.text
titleLabel.Font = Enum.Font.GothamBold
titleLabel.TextSize = 14
titleLabel.TextXAlignment = Enum.TextXAlignment.Left
titleLabel.Parent = title

local closeBtn = Instance.new("TextButton")
closeBtn.Size = UDim2.fromOffset(30, 26)
closeBtn.Position = UDim2.new(1, -36, 0, 4)
closeBtn.BackgroundColor3 = COL.row
closeBtn.Text = "X"
closeBtn.TextColor3 = COL.text
closeBtn.Font = Enum.Font.GothamBold
closeBtn.TextSize = 13
closeBtn.Parent = title
corner(closeBtn, 6)

-- перетаскивание окна
do
    local dragging, dragStart, startPos
    title.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragStart = input.Position
            startPos = main.Position
        end
    end)
    UIS.InputChanged:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement
            or input.UserInputType == Enum.UserInputType.Touch) then
            local delta = input.Position - dragStart
            main.Position = UDim2.new(
                startPos.X.Scale, startPos.X.Offset + delta.X,
                startPos.Y.Scale, startPos.Y.Offset + delta.Y)
        end
    end)
    UIS.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then
            dragging = false
        end
    end)
end

local tabBar = Instance.new("Frame")
tabBar.Size = UDim2.new(0, 110, 1, -44)
tabBar.Position = UDim2.fromOffset(8, 38)
tabBar.BackgroundTransparency = 1
tabBar.Parent = main

local tabList = Instance.new("UIListLayout")
tabList.Padding = UDim.new(0, 4)
tabList.Parent = tabBar

local content = Instance.new("Frame")
content.Size = UDim2.new(1, -134, 1, -44)
content.Position = UDim2.fromOffset(126, 38)
content.BackgroundTransparency = 1
content.Parent = main

local pages = {}
local currentTab

local function makePage(name)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, 0, 0, 30)
    btn.BackgroundColor3 = COL.panel
    btn.Text = name
    btn.TextColor3 = COL.dim
    btn.Font = Enum.Font.GothamSemibold
    btn.TextSize = 13
    btn.Parent = tabBar
    corner(btn, 6)

    local page = Instance.new("ScrollingFrame")
    page.Size = UDim2.fromScale(1, 1)
    page.BackgroundTransparency = 1
    page.BorderSizePixel = 0
    page.ScrollBarThickness = 3
    page.AutomaticCanvasSize = Enum.AutomaticSize.Y
    page.CanvasSize = UDim2.new()
    page.Visible = false
    page.Parent = content

    local layout = Instance.new("UIListLayout")
    layout.Padding = UDim.new(0, 6)
    layout.Parent = page
    local pad = Instance.new("UIPadding")
    pad.PaddingRight = UDim.new(0, 4)
    pad.Parent = page

    btn.MouseButton1Click:Connect(function()
        if currentTab then
            currentTab.page.Visible = false
            currentTab.btn.TextColor3 = COL.dim
            currentTab.btn.BackgroundColor3 = COL.panel
        end
        currentTab = { page = page, btn = btn }
        page.Visible = true
        btn.TextColor3 = COL.text
        btn.BackgroundColor3 = COL.row
    end)

    if not currentTab then
        currentTab = { page = page, btn = btn }
        page.Visible = true
        btn.TextColor3 = COL.text
        btn.BackgroundColor3 = COL.row
    end

    local api = {}

    local function row(h)
        local f = Instance.new("Frame")
        f.Size = UDim2.new(1, 0, 0, h or 30)
        f.BackgroundColor3 = COL.row
        f.BorderSizePixel = 0
        f.Parent = page
        corner(f, 6)
        return f
    end

    local function label(f, text, width)
        local l = Instance.new("TextLabel")
        l.Size = UDim2.new(width or 0.7, -10, 1, 0)
        l.Position = UDim2.fromOffset(10, 0)
        l.BackgroundTransparency = 1
        l.Text = text
        l.TextColor3 = COL.text
        l.Font = Enum.Font.Gotham
        l.TextSize = 13
        l.TextXAlignment = Enum.TextXAlignment.Left
        l.TextWrapped = true
        l.Parent = f
        return l
    end

    function api:Label(text)
        local f = row(26)
        f.BackgroundTransparency = 1
        local l = label(f, text, 1)
        l.TextColor3 = COL.dim
        l.TextSize = 12
    end

    function api:Toggle(text, default, callback)
        local f = row(30)
        label(f, text, 0.75)
        local state = default and true or false
        local b = Instance.new("TextButton")
        b.Size = UDim2.fromOffset(46, 22)
        b.Position = UDim2.new(1, -56, 0.5, -11)
        b.BackgroundColor3 = state and COL.accent or COL.off
        b.Text = state and "ON" or "OFF"
        b.TextColor3 = COL.text
        b.Font = Enum.Font.GothamBold
        b.TextSize = 11
        b.Parent = f
        corner(b, 6)
        b.MouseButton1Click:Connect(function()
            state = not state
            b.BackgroundColor3 = state and COL.accent or COL.off
            b.Text = state and "ON" or "OFF"
            task.spawn(callback, state)
        end)
        task.spawn(callback, state)
    end

    function api:Slider(text, min, max, default, callback)
        local f = row(44)
        local l = label(f, text, 1)
        l.Size = UDim2.new(1, -70, 0, 20)
        local val = Instance.new("TextLabel")
        val.Size = UDim2.fromOffset(50, 20)
        val.Position = UDim2.new(1, -60, 0, 0)
        val.BackgroundTransparency = 1
        val.Text = tostring(default)
        val.TextColor3 = COL.accent
        val.Font = Enum.Font.GothamBold
        val.TextSize = 13
        val.Parent = f

        local bar = Instance.new("Frame")
        bar.Size = UDim2.new(1, -20, 0, 6)
        bar.Position = UDim2.new(0, 10, 1, -14)
        bar.BackgroundColor3 = COL.off
        bar.BorderSizePixel = 0
        bar.Parent = f
        corner(bar, 3)

        local fill = Instance.new("Frame")
        fill.Size = UDim2.fromScale((default - min) / (max - min), 1)
        fill.BackgroundColor3 = COL.accent
        fill.BorderSizePixel = 0
        fill.Parent = bar
        corner(fill, 3)

        local function setFromX(x)
            local rel = math.clamp((x - bar.AbsolutePosition.X) / bar.AbsoluteSize.X, 0, 1)
            local v = math.floor(min + (max - min) * rel + 0.5)
            fill.Size = UDim2.fromScale(rel, 1)
            val.Text = tostring(v)
            task.spawn(callback, v)
        end

        local sliding = false
        bar.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1
                or input.UserInputType == Enum.UserInputType.Touch then
                sliding = true
                setFromX(input.Position.X)
            end
        end)
        UIS.InputChanged:Connect(function(input)
            if sliding and (input.UserInputType == Enum.UserInputType.MouseMovement
                or input.UserInputType == Enum.UserInputType.Touch) then
                setFromX(input.Position.X)
            end
        end)
        UIS.InputEnded:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1
                or input.UserInputType == Enum.UserInputType.Touch then
                sliding = false
            end
        end)
        task.spawn(callback, default)
    end

    function api:Box(text, default, callback)
        local f = row(30)
        label(f, text, 0.5)
        local box = Instance.new("TextBox")
        box.Size = UDim2.new(0.5, -16, 0, 22)
        box.Position = UDim2.new(0.5, 6, 0.5, -11)
        box.BackgroundColor3 = COL.panel
        box.Text = default or ""
        box.PlaceholderText = "..."
        box.TextColor3 = COL.text
        box.PlaceholderColor3 = COL.dim
        box.Font = Enum.Font.Gotham
        box.TextSize = 12
        box.ClearTextOnFocus = false
        box.Parent = f
        corner(box, 6)
        box.FocusLost:Connect(function()
            task.spawn(callback, box.Text)
        end)
    end

    function api:Button(text, callback)
        local f = row(30)
        f.BackgroundColor3 = COL.panel
        local b = Instance.new("TextButton")
        b.Size = UDim2.fromScale(1, 1)
        b.BackgroundTransparency = 1
        b.Text = text
        b.TextColor3 = COL.accent
        b.Font = Enum.Font.GothamSemibold
        b.TextSize = 13
        b.Parent = f
        b.MouseButton1Click:Connect(function()
            task.spawn(callback)
        end)
    end

    function api:Dropdown(text, options, default, callback)
        local f = row(30)
        label(f, text, 0.5)
        local idx = table.find(options, default) or 1
        local b = Instance.new("TextButton")
        b.Size = UDim2.new(0.5, -16, 0, 22)
        b.Position = UDim2.new(0.5, 6, 0.5, -11)
        b.BackgroundColor3 = COL.panel
        b.Text = options[idx]
        b.TextColor3 = COL.text
        b.Font = Enum.Font.Gotham
        b.TextSize = 12
        b.Parent = f
        corner(b, 6)
        b.MouseButton1Click:Connect(function()
            idx = idx % #options + 1
            b.Text = options[idx]
            task.spawn(callback, options[idx])
        end)
        task.spawn(callback, options[idx])
    end

    pages[name] = api
    return api
end

-- ======================= ВКЛАДКИ =======================
local seaTab = makePage("Море")
seaTab:Label("Sea Beasts: плыви в открытое море и включи авто-режим.")
seaTab:Toggle("Авто Sea Beast", S.AutoSeaBeast, function(v) S.AutoSeaBeast = v end)
seaTab:Toggle("Скиллы фрукта (ZXCV)", S.SeaSkills, function(v) S.SeaSkills = v end)
seaTab:Slider("Высота над бистом", 20, 200, S.SeaHover, function(v) S.SeaHover = v end)
seaTab:Label("Совет: возьми фрукт с дальними скиллами (Venom подходит).")

local farmTab = makePage("Фарм")
farmTab:Toggle("Килл-аура (ближние мобы)", S.KillAura, function(v) S.KillAura = v end)
farmTab:Toggle("Прокачка мастерства фрукта", S.Mastery, function(v) S.Mastery = v end)
farmTab:Dropdown("Оружие для килл-ауры", { "Melee", "Sword", "Gun", "Blox Fruit" }, S.Weapon, function(v) S.Weapon = v end)
farmTab:Slider("Радиус поиска мобов", 50, 1000, S.FarmDist, function(v) S.FarmDist = v end)
farmTab:Slider("Высота над мобом", 3, 30, S.Hover, function(v) S.Hover = v end)
farmTab:Box("Фильтр имени моба (lair и т.п.)", S.Filter, function(v) S.Filter = v end)
farmTab:Label("Фильтр: часть имени моба, напр. 'Galley' — бьёт только таких.")
farmTab:Label("Пусто = все мобы в радиусе. Мастерство: экипируй Venom.")

local playerTab = makePage("Игрок")
playerTab:Toggle("Скорость бега", S.SpeedEnabled, function(v) S.SpeedEnabled = v end)
playerTab:Slider("Скорость", 16, 300, S.Speed, function(v) S.Speed = v end)
playerTab:Toggle("Сила прыжка", S.JumpEnabled, function(v) S.JumpEnabled = v end)
playerTab:Slider("Прыжок", 50, 300, S.Jump, function(v) S.Jump = v end)
playerTab:Toggle("Noclip (сквозь стены)", S.Noclip, function(v) S.Noclip = v end)
playerTab:Toggle("Анти-AFK", S.AntiAFK, function(v) S.AntiAFK = v end)

local espTab = makePage("ESP")
espTab:Toggle("ESP мобов", S.EspEnemies, function(v) S.EspEnemies = v end)
espTab:Toggle("ESP морских ивентов", S.EspSea, function(v) S.EspSea = v end)
espTab:Toggle("ESP лодок", S.EspBoats, function(v) S.EspBoats = v end)

local miscTab = makePage("Разное")
miscTab:Button("Реджойн (перезайти на сервер)", function()
    pcall(function()
        TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, LP)
    end)
end)
miscTab:Button("Скопировать JobId", function()
    if setclipboard then
        setclipboard(game.JobId)
        notify("JobId скопирован")
    else
        notify("Executor не поддерживает setclipboard")
    end
end)
miscTab:Button("Выгрузить хаб", function()
    for k in pairs(S) do
        if type(S[k]) == "boolean" then S[k] = false end
    end
    if getgenv then getgenv().OpenHub_Loaded = nil end
    gui:Destroy()
end)
miscTab:Label("RightControl — скрыть/показать окно.")

-- ======================= ФУНКЦИОНАЛЬНЫЕ ЦИКЛЫ =======================

-- Авто Sea Beast
task.spawn(function()
    while task.wait(0.15) do
        if S.AutoSeaBeast then
            pcall(function()
                equip("Blox Fruit")
                local beast = nearestInFolder("SeaBeasts", 2000, "")
                if beast then
                    hoverAttack(beast, S.SeaHover, S.SeaSkills)
                end
            end)
        end
    end
end)

-- Килл-аура / прокачка мастерства
task.spawn(function()
    while task.wait(0.1) do
        if S.KillAura or S.Mastery then
            pcall(function()
                equip(S.Mastery and "Blox Fruit" or S.Weapon)
                local mob = nearestInFolder("Enemies", S.FarmDist, S.Filter)
                if mob then
                    hoverAttack(mob, S.Hover, S.Mastery)
                end
            end)
        end
    end
end)

-- Скорость / прыжок
RunService.Heartbeat:Connect(function()
    if S.SpeedEnabled or S.JumpEnabled then
        local hum = getHum()
        if hum then
            if S.SpeedEnabled then hum.WalkSpeed = S.Speed end
            if S.JumpEnabled then
                hum.UseJumpPower = true
                hum.JumpPower = S.Jump
            end
        end
    end
end)

-- Noclip
RunService.Stepped:Connect(function()
    if S.Noclip then
        local char = getChar()
        if char then
            for _, part in ipairs(char:GetDescendants()) do
                if part:IsA("BasePart") and part.CanCollide then
                    part.CanCollide = false
                end
            end
        end
    end
end)

-- Анти-AFK
LP.Idled:Connect(function()
    if S.AntiAFK then
        pcall(function()
            VU:CaptureController()
            VU:ClickButton2(Vector2.new(0, 0))
        end)
    end
end)

-- ======================= ESP =======================
local espCache = {}

local function clearEsp(model)
    local e = espCache[model]
    if e then
        if e.hl then e.hl:Destroy() end
        if e.bb then e.bb:Destroy() end
        espCache[model] = nil
    end
end

local function addEsp(model, color)
    if espCache[model] then return end
    local hrp = aliveModel(model)
    if not hrp then return end

    local hl = Instance.new("Highlight")
    hl.FillColor = color
    hl.FillTransparency = 0.6
    hl.OutlineColor = color
    hl.Adornee = model
    hl.Parent = gui

    local bb = Instance.new("BillboardGui")
    bb.Size = UDim2.fromOffset(160, 30)
    bb.StudsOffset = Vector3.new(0, 3, 0)
    bb.AlwaysOnTop = true
    bb.Adornee = hrp
    bb.Parent = gui

    local t = Instance.new("TextLabel")
    t.Size = UDim2.fromScale(1, 1)
    t.BackgroundTransparency = 1
    t.TextColor3 = color
    t.TextStrokeTransparency = 0.5
    t.Font = Enum.Font.GothamSemibold
    t.TextSize = 12
    t.Text = model.Name
    t.Parent = bb

    espCache[model] = { hl = hl, bb = bb, label = t }
end

local espFolders = {
    { folder = "Enemies", color = Color3.fromRGB(255, 90, 90), flag = "EspEnemies" },
    { folder = "SeaBeasts", color = Color3.fromRGB(90, 220, 255), flag = "EspSea" },
    { folder = "Boats", color = Color3.fromRGB(255, 210, 90), flag = "EspBoats" },
}

task.spawn(function()
    while task.wait(0.5) do
        local root = getRoot()
        for _, cfg in ipairs(espFolders) do
            local folder = workspace:FindFirstChild(cfg.folder)
            local enabled = S[cfg.flag]
            if folder then
                local seen = {}
                if enabled then
                    for _, m in ipairs(folder:GetChildren()) do
                        if m:IsA("Model") and aliveModel(m) then
                            seen[m] = true
                            addEsp(m, cfg.color)
                        end
                    end
                end
                for m in pairs(espCache) do
                    if m.Parent == folder and (not enabled or not seen[m]) then
                        clearEsp(m)
                    end
                end
            end
        end
        for m, e in pairs(espCache) do
            if not m.Parent then
                clearEsp(m)
            elseif root and e.label then
                local hrp = m:FindFirstChild("HumanoidRootPart")
                if hrp then
                    local d = math.floor((hrp.Position - root.Position).Magnitude)
                    e.label.Text = m.Name .. " [" .. d .. "m]"
                end
            end
        end
    end
end)

-- ======================= СКРЫТИЕ ОКНА =======================
local minimized = false
closeBtn.MouseButton1Click:Connect(function()
    minimized = true
    main.Visible = false
end)

UIS.InputBegan:Connect(function(input, processed)
    if processed then return end
    if input.KeyCode == Enum.KeyCode.RightControl then
        minimized = not minimized
        main.Visible = not minimized
    end
end)

-- кнопка для мобильных / возврата окна
local openBtn = Instance.new("TextButton")
openBtn.Size = UDim2.fromOffset(44, 44)
openBtn.Position = UDim2.new(0, 10, 0.4, 0)
openBtn.BackgroundColor3 = COL.accent
openBtn.Text = "OH"
openBtn.TextColor3 = COL.text
openBtn.Font = Enum.Font.GothamBold
openBtn.TextSize = 15
openBtn.Parent = gui
corner(openBtn, 22)
openBtn.MouseButton1Click:Connect(function()
    minimized = not minimized
    main.Visible = not minimized
end)

notify("OpenHub загружен. RightControl — скрыть окно.")
