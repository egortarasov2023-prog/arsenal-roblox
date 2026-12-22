--[[
    SWILL ARSENAL TOOLS (educational)
    TriggerBot + Aimbot + ESP + Menu
    Для локальных тестов / Studio / приватных серверов.
    Автор: Swill Way
--]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local CoreGui = game:GetService("CoreGui")
local Workspace = game:GetService("Workspace")
local Camera = Workspace.CurrentCamera

local LocalPlayer = Players.LocalPlayer

-- ============ НАСТРОЙКИ ПО УМОЛЧАНИЮ ============
local Config = {
    -- ESP
    ESP_Enabled = false,
    ESP_Color = Color3.fromRGB(255, 60, 60),
    ESP_Box = true,
    ESP_Name = true,
    ESP_Health = true,
    ESP_Distance = true,
    ESP_MaxDistance = 500,

    -- Aimbot
    Aimbot_Enabled = false,
    Aimbot_Key = Enum.KeyCode.Q,          -- кнопка удержания
    Aimbot_Smooth = 0.25,                 -- 0 = мгновенно, 1 = очень плавно
    Aimbot_FOV = 120,                     -- радиус захвата (пиксели)
    Aimbot_Part = "Head",                 -- "Head" / "Torso" / "HumanoidRootPart" / "UpperTorso"
    Aimbot_VisibleOnly = true,            -- только видимые (не через стены)
    Aimbot_MaxDistance = 500,
    Aimbot_TeamCheck = true,              -- не целиться в союзников

    -- TriggerBot
    Trigger_Enabled = false,
    Trigger_Key = Enum.KeyCode.E,         -- кнопка удержания
    Trigger_Delay = 0.05,                 -- задержка перед выстрелом (сек)
    Trigger_FOV = 8,                      -- насколько точно должен быть прицел на цели
    Trigger_VisibleOnly = true,
    Trigger_TeamCheck = true,
    Trigger_MaxDistance = 300,

    -- Anti-detection
    AntiDetect_Randomize = true,          -- рандомизировать задержки/движения
    AntiDetect_Jitter = 0.02,             -- разброс задержки (сек)
    AntiDetect_Humanize = true,           -- плавные движения мыши
}

-- ============ СОСТОЯНИЕ ============
local espObjects = {}     -- [player] = {highlight, billboard...}
local aimbotTarget = nil
local triggerTarget = nil
local triggerLastShot = 0
local menuOpen = true

-- ============ ВСПОМОГАТЕЛЬНОЕ ============
local function isAlive(plr)
    local char = plr.Character
    if not char then return false end
    local hum = char:FindFirstChildOfClass("Humanoid")
    return hum and hum.Health > 0
end

local function isSameTeam(plr)
    if not Config.Aimbot_TeamCheck then return false end
    if not LocalPlayer.Team then return false end
    return plr.Team == LocalPlayer.Team
end

local function getPart(plr, partName)
    local char = plr.Character
    if not char then return nil end
    return char:FindFirstChild(partName)
end

local function getRoot(plr)
    local char = plr.Character
    if not char then return nil end
    return char:FindFirstChild("HumanoidRootPart")
end

-- Проверка видимости через Raycast (не через стены)
local function isVisible(plr, part)
    if not part then return false end
    local origin = Camera.CFrame.Position
    local direction = (part.Position - origin)
    local rayParams = RaycastParams.new()
    rayParams.FilterType = Enum.RaycastFilterType.Exclude
    rayParams.FilterDescendantsInstances = {LocalPlayer.Character, part.Parent}
    local result = Workspace:Raycast(origin, direction, rayParams)
    return result == nil
end

-- Расстояние от центра экрана до игрока (в пикселях)
local function getScreenDistance(plr, part)
    if not part then return math.huge end
    local screenPos, onScreen = Camera:WorldToViewportPoint(part.Position)
    if not onScreen then return math.huge end
    local center = Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y / 2)
    return (Vector2.new(screenPos.X, screenPos.Y) - center).Magnitude
end

-- ============ ESP ============
local function createESP(plr)
    if plr == LocalPlayer then return end
    if espObjects[plr] then return end

    local char = plr.Character
    if not char then return end

    local highlight = Instance.new("Highlight")
    highlight.Name = "SWILL_ESP_HL"
    highlight.Adornee = char
    highlight.FillColor = Config.ESP_Color
    highlight.FillTransparency = 0.7
    highlight.OutlineColor = Config.ESP_Color
    highlight.OutlineTransparency = 0
    highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
    highlight.Parent = ScreenGui

    local billboard = Instance.new("BillboardGui")
    billboard.Name = "SWILL_ESP_BB"
    billboard.Size = UDim2.new(0, 120, 0, 50)
    billboard.StudsOffset = Vector3.new(0, 2.5, 0)
    billboard.AlwaysOnTop = true
    billboard.Adornee = char
    billboard.Parent = ScreenGui

    local nameLabel = Instance.new("TextLabel")
    nameLabel.Size = UDim2.new(1, 0, 0, 18)
    nameLabel.BackgroundTransparency = 1
    nameLabel.Text = plr.Name
    nameLabel.TextColor3 = Config.ESP_Color
    nameLabel.TextStrokeTransparency = 0.3
    nameLabel.TextScaled = true
    nameLabel.Font = Enum.Font.GothamBold
    nameLabel.Parent = billboard

    local distLabel = Instance.new("TextLabel")
    distLabel.Size = UDim2.new(1, 0, 0, 14)
    distLabel.Position = UDim2.new(0, 0, 0, 18)
    distLabel.BackgroundTransparency = 1
    distLabel.Text = ""
    distLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
    distLabel.TextStrokeTransparency = 0.3
    distLabel.TextScaled = true
    distLabel.Font = Enum.Font.Gotham
    distLabel.Parent = billboard

    local healthBarBg = Instance.new("Frame")
    healthBarBg.Size = UDim2.new(1, 0, 0, 6)
    healthBarBg.Position = UDim2.new(0, 0, 0, 34)
    healthBarBg.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
    healthBarBg.BorderSizePixel = 0
    healthBarBg.Parent = billboard

    local healthBar = Instance.new("Frame")
    healthBar.Size = UDim2.new(1, 0, 1, 0)
    healthBar.BackgroundColor3 = Color3.fromRGB(60, 220, 60)
    healthBar.BorderSizePixel = 0
    healthBar.Parent = healthBarBg

    espObjects[plr] = {
        highlight = highlight,
        billboard = billboard,
        nameLabel = nameLabel,
        distLabel = distLabel,
        healthBar = healthBar,
        healthBarBg = healthBarBg,
    }
end

local function removeESP(plr)
    local obj = espObjects[plr]
    if not obj then return end
    for _, v in pairs(obj) do
        if v and v.Destroy then v:Destroy() end
    end
    espObjects[plr] = nil
end

local function clearAllESP()
    for plr, _ in pairs(espObjects) do
        removeESP(plr)
    end
end

local function refreshESP()
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer and isAlive(plr) then
            if Config.ESP_Enabled then
                createESP(plr)
            else
                removeESP(plr)
            end
        else
            removeESP(plr)
        end
    end
end

local function updateESP()
    if not Config.ESP_Enabled then return end
    for plr, obj in pairs(espObjects) do
        local char = plr.Character
        if not char or not isAlive(plr) then
            removeESP(plr)
            continue
        end
        local root = getRoot(plr)
        local hum = char:FindFirstChildOfClass("Humanoid")
        if root and obj.healthBar and hum then
            obj.healthBar.Size = UDim2.new(math.clamp(hum.Health / hum.MaxHealth, 0, 1), 0, 1, 0)
            obj.healthBar.BackgroundColor3 = Color3.fromRGB(
                255 - math.floor(hum.Health / hum.MaxHealth * 195),
                60 + math.floor(hum.Health / hum.MaxHealth * 160),
                60
            )
        end
        if root and obj.distLabel then
            local dist = (root.Position - Camera.CFrame.Position).Magnitude
            obj.distLabel.Text = string.format("%d studs", math.floor(dist))
            obj.billboard.Enabled = dist <= Config.ESP_MaxDistance
        end
    end
end

-- ============ AIMBOT ============
local aimbotHeld = false

local function findBestTarget(partName, maxDist, fovPixels, visibleOnly, teamCheck)
    local best, bestScore = nil, math.huge
    local center = Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y / 2)
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer and isAlive(plr) then
            if not (teamCheck and isSameTeam(plr)) then
                local part = getPart(plr, partName)
                if part then
                    local dist = (part.Position - Camera.CFrame.Position).Magnitude
                    if dist <= maxDist then
                        local screenPos, onScreen = Camera:WorldToViewportPoint(part.Position)
                        if onScreen then
                            local screenDist = (Vector2.new(screenPos.X, screenPos.Y) - center).Magnitude
                            if screenDist <= fovPixels then
                                if not visibleOnly or isVisible(plr, part) then
                                    -- Приоритет: ближе к прицелу + ближе к игроку
                                    local score = screenDist + dist * 0.02
                                    if score < bestScore then
                                        best = {player = plr, part = part, screenPos = Vector2.new(screenPos.X, screenPos.Y)}
                                        bestScore = score
                                    end
                                end
                            end
                        end
                    end
                end
            end
        end
    end
    return best
end

local function aimAt(target)
    if not target or not target.part then return end
    local partPos = target.part.Position
    local screenPos, onScreen = Camera:WorldToViewportPoint(partPos)
    if not onScreen then return end

    local center = Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y / 2)
    local delta = Vector2.new(screenPos.X, screenPos.Y) - center

    -- Плавность: делим на (1 + smooth * k)
    local smooth = Config.Aimbot_Smooth
    local factor = 1
    if smooth > 0 then
        factor = 1 / (1 + smooth * 10)
        if Config.AntiDetect_Humanize then
            factor = factor * (0.7 + math.random() * 0.6) -- ±30% вариация
        end
    end

    local moveX = delta.X * factor
    local moveY = delta.Y * factor

    -- Движение мыши
    mousemoverel(moveX, moveY)
end

-- ============ TRIGGERBOT ============
local function fireWeapon()
    -- Имитация нажатия ЛКМ через виртуальный ввод
    if mouse1click then
        mouse1click()
    else
        -- Fallback: через VirtualInputManager
        local VIM = game:GetService("VirtualInputManager")
        VIM:SendMouseButtonEvent(0, 0, 0, true, game, 0)
        VIM:SendMouseButtonEvent(0, 0, 0, false, game, 0)
    end
end

local function triggerShouldFire()
    local target = findBestTarget(
        "Head",
        Config.Trigger_MaxDistance,
        Config.Trigger_FOV,
        Config.Trigger_VisibleOnly,
        Config.Trigger_TeamCheck
    )
    if not target then return false end

    -- Проверка задержки с рандомизацией
    local now = tick()
    local delay = Config.Trigger_Delay
    if Config.AntiDetect_Randomize then
        delay = delay + (math.random() - 0.5) * 2 * Config.AntiDetect_Jitter
        delay = math.max(0, delay)
    end
    if (now - triggerLastShot) < delay then return false end

    triggerLastShot = now
    triggerTarget = target
    return true
end

-- ============ ОСНОВНОЙ ЦИКЛ (Heartbeat) ============
RunService.Heartbeat:Connect(function()
    -- ESP
    if Config.ESP_Enabled then
        refreshESP()
        updateESP()
    end

    -- Aimbot
    if Config.Aimbot_Enabled and aimbotHeld then
        local target = findBestTarget(
            Config.Aimbot_Part,
            Config.Aimbot_MaxDistance,
            Config.Aimbot_FOV,
            Config.Aimbot_VisibleOnly,
            Config.Aimbot_TeamCheck
        )
        aimbotTarget = target
        if target then
            aimAt(target)
        end
    else
        aimbotTarget = nil
    end

    -- TriggerBot
    if Config.Trigger_Enabled and triggerHeld then
        if triggerShouldFire() then
            fireWeapon()
        end
    end
end)

-- ============ ВВОД ============
local triggerHeld = false

UserInputService.InputBegan:Connect(function(input, gpe)
    if gpe then return end
    if input.KeyCode == Config.Aimbot_Key then
        aimbotHeld = true
    elseif input.KeyCode == Config.Trigger_Key then
        triggerHeld = true
    elseif input.KeyCode == Enum.KeyCode.RightShift then
        menuOpen = not menuOpen
        if MenuFrame then MenuFrame.Visible = menuOpen end
    end
end)

UserInputService.InputEnded:Connect(function(input, gpe)
    if input.KeyCode == Config.Aimbot_Key then
        aimbotHeld = false
    elseif input.KeyCode == Config.Trigger_Key then
        triggerHeld = false
    end
end)

-- ============ МЕНЮ ============
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "SWILL_ARSENAL_MENU"
ScreenGui.ResetOnSpawn = false
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ScreenGui.Parent = (gethui and gethui()) or CoreGui or LocalPlayer:WaitForChild("PlayerGui")

local MenuFrame = Instance.new("Frame")
MenuFrame.Name = "Menu"
MenuFrame.Size = UDim2.new(0, 320, 0, 460)
MenuFrame.Position = UDim2.new(0, 20, 0, 20)
MenuFrame.BackgroundColor3 = Color3.fromRGB(18, 18, 24)
MenuFrame.BackgroundTransparency = 0.15
MenuFrame.BorderSizePixel = 0
MenuFrame.Active = true
MenuFrame.Draggable = true
MenuFrame.Parent = ScreenGui

local UICorner = Instance.new("UICorner")
UICorner.CornerRadius = UDim.new(0, 10)
UICorner.Parent = MenuFrame

local UIStroke = Instance.new("UIStroke")
UIStroke.Color = Color3.fromRGB(80, 80, 110)
UIStroke.Thickness = 1
UIStroke.Transparency = 0.3
UIStroke.Parent = MenuFrame

-- Заголовок
local Title = Instance.new("TextLabel")
Title.Size = UDim2.new(1, -20, 0, 30)
Title.Position = UDim2.new(0, 10, 0, 5)
Title.BackgroundTransparency = 1
Title.Text = "SWILL ARSENAL TOOLS"
Title.TextColor3 = Color3.fromRGB(230, 230, 240)
Title.TextScaled = true
Title.Font = Enum.Font.GothamBold
Title.TextXAlignment = Enum.TextXAlignment.Left
Title.Parent = MenuFrame

-- Контейнер с прокруткой
local ScrollFrame = Instance.new("ScrollingFrame")
ScrollFrame.Size = UDim2.new(1, -20, 1, -45)
ScrollFrame.Position = UDim2.new(0, 10, 0, 40)
ScrollFrame.BackgroundTransparency = 1
ScrollFrame.BorderSizePixel = 0
ScrollFrame.ScrollBarThickness = 4
ScrollFrame.CanvasSize = UDim2.new(0, 0, 0, 0)
ScrollFrame.AutomaticCanvasSize = Enum.AutomaticSize.Y
ScrollFrame.Parent = MenuFrame

local UIListLayout = Instance.new("UIListLayout")
UIListLayout.Padding = UDim.new(0, 6)
UIListLayout.SortOrder = Enum.SortOrder.LayoutOrder
UIListLayout.Parent = ScrollFrame

-- Хелпер: кнопка-переключатель
local function addToggle(text, getValue, setValue)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, -8, 0, 32)
    btn.BackgroundColor3 = getValue() and Color3.fromRGB(60, 160, 90) or Color3.fromRGB(45, 45, 60)
    btn.BackgroundTransparency = 0.1
    btn.Text = text .. ": " .. (getValue() and "ВКЛ" or "ВЫКЛ")
    btn.TextColor3 = Color3.fromRGB(230, 230, 240)
    btn.TextScaled = true
    btn.Font = Enum.Font.GothamBold
    btn.BorderSizePixel = 0
    btn.AutoButtonColor = true
    btn.Parent = ScrollFrame
    local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, 6); c.Parent = btn
    btn.MouseButton1Click:Connect(function()
        setValue(not getValue())
        btn.Text = text .. ": " .. (getValue() and "ВКЛ" or "ВЫКЛ")
        btn.BackgroundColor3 = getValue() and Color3.fromRGB(60, 160, 90) or Color3.fromRGB(45, 45, 60)
    end)
    return btn
end

-- Хелпер: слайдер
local function addSlider(text, min, max, getValue, setValue, step)
    step = step or 1
    local container = Instance.new("Frame")
    container.Size = UDim2.new(1, -8, 0, 44)
    container.BackgroundColor3 = Color3.fromRGB(30, 30, 40)
    container.BackgroundTransparency = 0.2
    container.BorderSizePixel = 0
    container.Parent = ScrollFrame
    local cc = Instance.new("UICorner"); cc.CornerRadius = UDim.new(0, 6); cc.Parent = container

    local label = Instance.new("TextLabel")
    label.Size = UDim2.new(1, -10, 0, 18)
    label.Position = UDim2.new(0, 5, 0, 2)
    label.BackgroundTransparency = 1
    label.Text = text .. ": " .. tostring(getValue())
    label.TextColor3 = Color3.fromRGB(230, 230, 240)
    label.TextScaled = true
    label.Font = Enum.Font.Gotham
    label.TextXAlignment = Enum.TextXAlignment.Left
    label.Parent = container

    local bar = Instance.new("Frame")
    bar.Size = UDim2.new(1, -10, 0, 10)
    bar.Position = UDim2.new(0, 5, 0, 26)
    bar.BackgroundColor3 = Color3.fromRGB(50, 50, 65)
    bar.BorderSizePixel = 0
    bar.Parent = container
    local bc = Instance.new("UICorner"); bc.CornerRadius = UDim.new(0, 5); bc.Parent = bar

    local fill = Instance.new("Frame")
    fill.Size = UDim2.new((getValue() - min) / (max - min), 0, 1, 0)
    fill.BackgroundColor3 = Color3.fromRGB(80, 140, 220)
    fill.BorderSizePixel = 0
    fill.Parent = bar
    local fc = Instance.new("UICorner"); fc.CornerRadius = UDim.new(0, 5); fc.Parent = fill

    local dragging = false
    local function updateFromMouse(x)
        local absPos = bar.AbsolutePosition.X
        local absSize = bar.AbsoluteSize.X
        local pct = math.clamp((x - absPos) / absSize, 0, 1)
        local val = min + (max - min) * pct
        if step > 0 then val = math.floor(val / step + 0.5) * step end
        setValue(val)
        fill.Size = UDim2.new((val - min) / (max - min), 0, 1, 0)
        label.Text = text .. ": " .. (step >= 1 and tostring(math.floor(val)) or string.format("%.2f", val))
    end

    bar.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 then
            dragging = true
            updateFromMouse(input.Position.X)
        end
    end)
    UserInputService.InputChanged:Connect(function(input)
        if dragging and input.UserInputType == Enum.UserInputType.MouseMovement then
            updateFromMouse(input.Position.X)
        end
    end)
    UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 then
            dragging = false
        end
    end)
end

-- Хелпер: выбор из списка
local function addDropdown(text, options, getValue, setValue)
    local container = Instance.new("Frame")
    container.Size = UDim2.new(1, -8, 0, 34)
    container.BackgroundColor3 = Color3.fromRGB(30, 30, 40)
    container.BackgroundTransparency = 0.2
    container.BorderSizePixel = 0
    container.Parent = ScrollFrame
    local cc = Instance.new("UICorner"); cc.CornerRadius = UDim.new(0, 6); cc.Parent = container

    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, 0, 1, 0)
    btn.BackgroundTransparency = 1
    btn.Text = text .. ": " .. tostring(getValue())
    btn.TextColor3 = Color3.fromRGB(230, 230, 240)
    btn.TextScaled = true
    btn.Font = Enum.Font.Gotham
    btn.Parent = container

    local idx = 1
    for i, v in ipairs(options) do if v == getValue() then idx = i break end end

    btn.MouseButton1Click:Connect(function()
        idx = idx % #options + 1
        setValue(options[idx])
        btn.Text = text .. ": " .. tostring(options[idx])
    end)
end

-- ============ НАПОЛНЕНИЕ МЕНЮ ============
-- ESP
addToggle("ESP", function() return Config.ESP_Enabled end, function(v)
    Config.ESP_Enabled = v
    if not v then clearAllESP() end
end)
addSlider("ESP дистанция", 50, 1000, function() return Config.ESP_MaxDistance end, function(v) Config.ESP_MaxDistance = v end, 10)

-- Aimbot
addToggle("Aimbot", function() return Config.Aimbot_Enabled end, function(v) Config.Aimbot_Enabled = v end)
addSlider("Aimbot плавность", 0, 1, function() return Config.Aimbot_Smooth end, function(v) Config.Aimbot_Smooth = v end, 0.05)
addSlider("Aimbot FOV", 10, 400, function() return Config.Aimbot_FOV end, function(v) Config.Aimbot_FOV = v end, 5)
addSlider("Aimbot дистанция", 50, 1000, function() return Config.Aimbot_MaxDistance end, function(v) Config.Aimbot_MaxDistance = v end, 10)
addDropdown("Aimbot цель", {"Head", "Torso", "HumanoidRootPart", "UpperTorso"}, function() return Config.Aimbot_Part end, function(v) Config.Aimbot_Part = v end)
addToggle("Aimbot только видимые", function() return Config.Aimbot_VisibleOnly end, function(v) Config.Aimbot_VisibleOnly = v end)
addToggle("Aimbot проверка команды", function() return Config.Aimbot_TeamCheck end, function(v) Config.Aimbot_TeamCheck = v end)

-- TriggerBot
addToggle("TriggerBot", function() return Config.Trigger_Enabled end, function(v) Config.Trigger_Enabled = v end)
addSlider("Trigger задержка", 0, 0.5, function() return Config.Trigger_Delay end, function(v) Config.Trigger_Delay = v end, 0.01)
addSlider("Trigger FOV", 1, 50, function() return Config.Trigger_FOV end, function(v) Config.Trigger_FOV = v end, 1)
addSlider("Trigger дистанция", 50, 500, function() return Config.Trigger_MaxDistance end, function(v) Config.Trigger_MaxDistance = v end, 10)
addToggle("Trigger только видимые", function() return Config.Trigger_VisibleOnly end, function(v) Config.Trigger_VisibleOnly = v end)
addToggle("Trigger проверка команды", function() return Config.Trigger_TeamCheck end, function(v) Config.Trigger_TeamCheck = v end)

-- Anti-detection
addToggle("Антидетект: рандом задержек", function() return Config.AntiDetect_Randomize end, function(v) Config.AntiDetect_Randomize = v end)
addSlider("Антидетект: джиттер", 0, 0.2, function() return Config.AntiDetect_Jitter end, function(v) Config.AntiDetect_Jitter = v end, 0.005)
addToggle("Антидетект: гуманизация мыши", function() return Config.AntiDetect_Humanize end, function(v) Config.AntiDetect_Humanize = v end)

-- Подсказка
local hint = Instance.new("TextLabel")
hint.Size = UDim2.new(1, -8, 0, 40)
hint.BackgroundTransparency = 1
hint.Text = "Q — удерживать Aimbot | E — удерживать TriggerBot | RightShift — скрыть меню"
hint.TextColor3 = Color3.fromRGB(150, 150, 170)
hint.TextScaled = true
hint.Font = Enum.Font.Gotham
hint.TextWrapped = true
hint.Parent = ScrollFrame

-- ============ СОБЫТИЯ ИГРОКОВ ============
Players.PlayerAdded:Connect(function(plr)
    if Config.ESP_Enabled then createESP(plr) end
end)
Players.PlayerRemoving:Connect(function(plr) removeESP(plr) end)

print("[SWILL] Arsenal tools загружены. Insert — скрыть/показать меню.")
