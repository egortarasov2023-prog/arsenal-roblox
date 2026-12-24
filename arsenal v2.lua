--[[
    SWILL ARSENAL SUITE + CS2 HUD (educational)
    Aimbot + TriggerBot + StickyHead + ESP + InfiniteAmmo + Menu + FOV Circles
    Автор: Swill Way
--]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local Camera = Workspace.CurrentCamera
local LocalPlayer = Players.LocalPlayer

-- ============ CONFIG ============
local Config = {
    Aimbot_Enabled = true,
    Aimbot_Key = Enum.KeyCode.Q,
    Aimbot_ToggleMode = false,
    Aimbot_Smoothness = 0.35,
    Aimbot_FOV = 150,
    Aimbot_Part = "Head",
    Aimbot_TeamCheck = true,
    Aimbot_VisibleOnly = true,
    Aimbot_MaxDistance = 600,
    Aimbot_StickyHead = true,

    Trigger_Enabled = true,
    Trigger_Key = Enum.KeyCode.E,
    Trigger_Delay = 0.04,
    Trigger_FOV = 10,
    Trigger_TeamCheck = true,
    Trigger_VisibleOnly = true,
    Trigger_MaxDistance = 350,
    Trigger_Randomize = true,

    ESP_Enabled = true,
    ESP_Color = Color3.fromRGB(255, 60, 60),
    ESP_MaxDistance = 600,

    InfiniteAmmo_Enabled = false,
    MenuKey = Enum.KeyCode.RightShift,

    HUD_Enabled = true,
    HUD_AimbotColor = Color3.fromRGB(170, 100, 255),
    HUD_TriggerColor = Color3.fromRGB(80, 230, 120),
    HUD_CrosshairColor = Color3.fromRGB(255, 255, 255),
}

-- ============ STATE ============
local espObjects = {}
local aimbotHeld = false
local aimbotToggled = false
local triggerHeld = false
local triggerLastShot = 0
local menuOpen = true

-- ============ GUI ROOT ============
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "SWILL_SUITE"
ScreenGui.ResetOnSpawn = false
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ScreenGui.DisplayOrder = 9999
ScreenGui.IgnoreGuiInset = true
ScreenGui.Parent = LocalPlayer:WaitForChild("PlayerGui")

-- ============ HELPERS ============
local function isAlive(plr)
    local char = plr.Character
    if not char then return false end
    local hum = char:FindFirstChildOfClass("Humanoid")
    return hum ~= nil and hum.Health > 0
end

local function isSameTeam(plr)
    if not LocalPlayer.Team then return false end
    return plr.Team == LocalPlayer.Team
end

local function getPart(plr, name)
    local char = plr.Character
    if not char then return nil end
    return char:FindFirstChild(name)
end

local function isVisible(part)
    if not part then return false end
    local origin = Camera.CFrame.Position
    local dir = part.Position - origin
    local rp = RaycastParams.new()
    rp.FilterType = Enum.RaycastFilterType.Exclude
    rp.FilterDescendantsInstances = {LocalPlayer.Character, part.Parent}
    local res = Workspace:Raycast(origin, dir, rp)
    return res == nil
end

-- ============ ESP ============
local function createESP(plr)
    if plr == LocalPlayer or espObjects[plr] then return end
    local char = plr.Character
    if not char then return end

    local hl = Instance.new("Highlight")
    hl.Name = "SWILL_HL"
    hl.Adornee = char
    hl.FillColor = Config.ESP_Color
    hl.FillTransparency = 0.7
    hl.OutlineColor = Config.ESP_Color
    hl.OutlineTransparency = 0
    hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
    hl.Parent = ScreenGui

    local bb = Instance.new("BillboardGui")
    bb.Name = "SWILL_BB"
    bb.Size = UDim2.new(0, 130, 0, 54)
    bb.StudsOffset = Vector3.new(0, 2.7, 0)
    bb.AlwaysOnTop = true
    bb.Adornee = char
    bb.Parent = ScreenGui

    local nameL = Instance.new("TextLabel")
    nameL.Size = UDim2.new(1, 0, 0, 18)
    nameL.BackgroundTransparency = 1
    nameL.Text = plr.Name
    nameL.TextColor3 = Config.ESP_Color
    nameL.TextStrokeTransparency = 0.3
    nameL.TextScaled = true
    nameL.Font = Enum.Font.GothamBold
    nameL.Parent = bb

    local distL = Instance.new("TextLabel")
    distL.Size = UDim2.new(1, 0, 0, 14)
    distL.Position = UDim2.new(0, 0, 0, 18)
    distL.BackgroundTransparency = 1
    distL.Text = ""
    distL.TextColor3 = Color3.fromRGB(255, 255, 255)
    distL.TextStrokeTransparency = 0.3
    distL.TextScaled = true
    distL.Font = Enum.Font.Gotham
    distL.Parent = bb

    local hpBg = Instance.new("Frame")
    hpBg.Size = UDim2.new(1, 0, 0, 6)
    hpBg.Position = UDim2.new(0, 0, 0, 36)
    hpBg.BackgroundColor3 = Color3.fromRGB(35, 35, 35)
    hpBg.BorderSizePixel = 0
    hpBg.Parent = bb

    local hp = Instance.new("Frame")
    hp.Size = UDim2.new(1, 0, 1, 0)
    hp.BackgroundColor3 = Color3.fromRGB(60, 220, 60)
    hp.BorderSizePixel = 0
    hp.Parent = hpBg

    espObjects[plr] = {hl = hl, bb = bb, nameL = nameL, distL = distL, hp = hp, hpBg = hpBg}
end

local function removeESP(plr)
    local o = espObjects[plr]
    if not o then return end
    for _, v in pairs(o) do
        if v and v.Destroy then v:Destroy() end
    end
    espObjects[plr] = nil
end

local function clearAllESP()
    for plr in pairs(espObjects) do removeESP(plr) end
end

local function refreshESP()
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer and isAlive(plr) and Config.ESP_Enabled then
            createESP(plr)
        else
            removeESP(plr)
        end
    end
end

local function updateESP()
    if not Config.ESP_Enabled then return end
    for plr, o in pairs(espObjects) do
        local char = plr.Character
        if not char or not isAlive(plr) then
            removeESP(plr)
            continue
        end
        local root = getPart(plr, "HumanoidRootPart")
        local hum = char:FindFirstChildOfClass("Humanoid")
        if root and hum and o.hp then
            local ratio = math.clamp(hum.Health / math.max(hum.MaxHealth, 1), 0, 1)
            o.hp.Size = UDim2.new(ratio, 0, 1, 0)
            o.hp.BackgroundColor3 = Color3.fromRGB(
                math.floor(255 - ratio * 195),
                math.floor(60 + ratio * 160),
                60
            )
        end
        if root and o.distL then
            local dist = (root.Position - Camera.CFrame.Position).Magnitude
            o.distL.Text = string.format("%d studs", math.floor(dist))
            o.bb.Enabled = dist <= Config.ESP_MaxDistance
        end
    end
end

-- ============ AIMBOT ============
local function findTarget(partName, maxDist, fov, visibleOnly, teamCheck)
    local best, bestScore = nil, math.huge
    local center = Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y / 2)
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer and isAlive(plr) then
            if not (teamCheck and isSameTeam(plr)) then
                local part = getPart(plr, partName)
                if part then
                    local dist = (part.Position - Camera.CFrame.Position).Magnitude
                    if dist <= maxDist then
                        local sp, on = Camera:WorldToViewportPoint(part.Position)
                        if on then
                            local sd = (Vector2.new(sp.X, sp.Y) - center).Magnitude
                            if sd <= fov then
                                if not visibleOnly or isVisible(part) then
                                    local score = sd + dist * 0.02
                                    if score < bestScore then
                                        best = {player = plr, part = part}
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

local function aimAt(target, smoothness, humanize)
    if not target or not target.part then return end
    local sp, on = Camera:WorldToViewportPoint(target.part.Position)
    if not on then return end
    local center = Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y / 2)
    local delta = Vector2.new(sp.X, sp.Y) - center

    local factor = 1
    if smoothness > 0 then
        factor = 1 / (1 + smoothness * 10)
        if humanize then
            factor = factor * (0.7 + math.random() * 0.6)
        end
    end

    local mx, my = delta.X * factor, delta.Y * factor
    if mousemoverel then
        mousemoverel(mx, my)
    else
        local VIM = game:GetService("VirtualInputManager")
        VIM:SendMouseMovementEvent(mx, my, game)
    end
end

-- ============ TRIGGERBOT ============
local function fireWeapon()
    if mouse1click then
        mouse1click()
    else
        local VIM = game:GetService("VirtualInputManager")
        VIM:SendMouseButtonEvent(0, 0, 0, true, game, 0)
        VIM:SendMouseButtonEvent(0, 0, 0, false, game, 0)
    end
end

local function triggerShouldFire()
    local t = findTarget(
        "Head",
        Config.Trigger_MaxDistance,
        Config.Trigger_FOV,
        Config.Trigger_VisibleOnly,
        Config.Trigger_TeamCheck
    )
    if not t then return false end
    local now = tick()
    local delay = Config.Trigger_Delay
    if Config.Trigger_Randomize then
        delay = math.max(0, delay + (math.random() - 0.5) * 0.04)
    end
    if (now - triggerLastShot) < delay then return false end
    triggerLastShot = now
    return true
end

-- ============ INFINITE AMMO ============
local function applyInfiniteAmmo()
    if not Config.InfiniteAmmo_Enabled then return end
    local char = LocalPlayer.Character
    if not char then return end
    for _, tool in ipairs(char:GetChildren()) do
        if tool:IsA("Tool") then
            for _, v in ipairs(tool:GetDescendants()) do
                if v:IsA("IntValue") and (v.Name:lower():find("ammo") or v.Name:lower():find("bullet")) then
                    pcall(function() v.Value = 9999 end)
                end
            end
        end
    end
end

-- ============ CS2-STYLE HUD ============
local HUD = Instance.new("Frame")
HUD.Name = "SWILL_HUD"
HUD.Size = UDim2.new(1, 0, 1, 0)
HUD.BackgroundTransparency = 1
HUD.Active = false
HUD.ZIndex = 50
HUD.Parent = ScreenGui

local AimCircle = Instance.new("Frame")
AimCircle.Name = "AimFOV"
AimCircle.AnchorPoint = Vector2.new(0.5, 0.5)
AimCircle.Position = UDim2.new(0.5, 0, 0.5, 0)
AimCircle.BackgroundTransparency = 1
AimCircle.BorderSizePixel = 0
AimCircle.Active = false
AimCircle.ZIndex = 51
AimCircle.Parent = HUD

local AimCircleCorner = Instance.new("UICorner")
AimCircleCorner.CornerRadius = UDim.new(1, 0)
AimCircleCorner.Parent = AimCircle

local AimCircleStroke = Instance.new("UIStroke")
AimCircleStroke.Color = Config.HUD_AimbotColor
AimCircleStroke.Thickness = 1.5
AimCircleStroke.Transparency = 0.2
AimCircleStroke.Parent = AimCircle

local TriggerCircle = Instance.new("Frame")
TriggerCircle.Name = "TriggerFOV"
TriggerCircle.AnchorPoint = Vector2.new(0.5, 0.5)
TriggerCircle.Position = UDim2.new(0.5, 0, 0.5, 0)
TriggerCircle.BackgroundTransparency = 1
TriggerCircle.BorderSizePixel = 0
TriggerCircle.Active = false
TriggerCircle.ZIndex = 52
TriggerCircle.Parent = HUD

local TriggerCircleCorner = Instance.new("UICorner")
TriggerCircleCorner.CornerRadius = UDim.new(1, 0)
TriggerCircleCorner.Parent = TriggerCircle

local TriggerCircleStroke = Instance.new("UIStroke")
TriggerCircleStroke.Color = Config.HUD_TriggerColor
TriggerCircleStroke.Thickness = 1.5
TriggerCircleStroke.Transparency = 0.2
TriggerCircleStroke.Parent = TriggerCircle

local Crosshair = Instance.new("Frame")
Crosshair.Name = "Crosshair"
Crosshair.AnchorPoint = Vector2.new(0.5, 0.5)
Crosshair.Position = UDim2.new(0.5, 0, 0.5, 0)
Crosshair.Size = UDim2.new(0, 14, 0, 14)
Crosshair.BackgroundTransparency = 1
Crosshair.Active = false
Crosshair.ZIndex = 53
Crosshair.Parent = HUD

local function makeLine(size, pos)
    local f = Instance.new("Frame")
    f.Size = size
    f.Position = pos
    f.BackgroundColor3 = Config.HUD_CrosshairColor
    f.BackgroundTransparency = 0.1
    f.BorderSizePixel = 0
    f.Active = false
    f.ZIndex = 54
    f.Parent = Crosshair
    return f
end
makeLine(UDim2.new(0, 2, 0, 6), UDim2.new(0.5, -1, 0, 0))
makeLine(UDim2.new(0, 2, 0, 6), UDim2.new(0.5, -1, 1, -6))
makeLine(UDim2.new(0, 6, 0, 2), UDim2.new(0, 0, 0.5, -1))
makeLine(UDim2.new(0, 6, 0, 2), UDim2.new(1, -6, 0.5, -1))

local AimLabel = Instance.new("TextLabel")
AimLabel.Name = "AimLabel"
AimLabel.AnchorPoint = Vector2.new(0.5, 1)
AimLabel.Position = UDim2.new(0.5, 0, 0.5, 0)
AimLabel.BackgroundTransparency = 1
AimLabel.Text = "AIM FOV"
AimLabel.TextColor3 = Config.HUD_AimbotColor
AimLabel.TextStrokeTransparency = 0.4
AimLabel.TextScaled = false
AimLabel.TextSize = 12
AimLabel.Font = Enum.Font.GothamBold
AimLabel.ZIndex = 55
AimLabel.Parent = HUD

local TriggerLabel = Instance.new("TextLabel")
TriggerLabel.Name = "TriggerLabel"
TriggerLabel.AnchorPoint = Vector2.new(0.5, 1)
TriggerLabel.Position = UDim2.new(0.5, 0, 0.5, 0)
TriggerLabel.BackgroundTransparency = 1
TriggerLabel.Text = "TRG FOV"
TriggerLabel.TextColor3 = Config.HUD_TriggerColor
TriggerLabel.TextStrokeTransparency = 0.4
TriggerLabel.TextScaled = false
TriggerLabel.TextSize = 12
TriggerLabel.Font = Enum.Font.GothamBold
TriggerLabel.ZIndex = 55
TriggerLabel.Parent = HUD

local function updateHUD()
    if not Config.HUD_Enabled then
        HUD.Visible = false
        return
    end
    HUD.Visible = true

    if Config.Aimbot_Enabled then
        local d = Config.Aimbot_FOV * 2
        AimCircle.Visible = true
        AimCircle.Size = UDim2.new(0, d, 0, d)
        AimCircleStroke.Color = Config.HUD_AimbotColor
        AimLabel.Visible = true
        AimLabel.Text = string.format("AIM FOV %d", math.floor(Config.Aimbot_FOV))
        AimLabel.Position = UDim2.new(0.5, 0, 0.5, -Config.Aimbot_FOV - 4)
    else
        AimCircle.Visible = false
        AimLabel.Visible = false
    end

    if Config.Trigger_Enabled then
        local d = Config.Trigger_FOV * 2
        TriggerCircle.Visible = true
        TriggerCircle.Size = UDim2.new(0, d, 0, d)
        TriggerCircleStroke.Color = Config.HUD_TriggerColor
        TriggerLabel.Visible = true
        TriggerLabel.Text = string.format("TRG FOV %d", math.floor(Config.Trigger_FOV))
        TriggerLabel.Position = UDim2.new(0.5, 0, 0.5, -Config.Trigger_FOV - 4)
    else
        TriggerCircle.Visible = false
        TriggerLabel.Visible = false
    end
end

-- ============ MENU ============
local MenuFrame = Instance.new("Frame")
MenuFrame.Name = "Menu"
MenuFrame.Size = UDim2.new(0, 520, 0, 380)
MenuFrame.Position = UDim2.new(0, 60, 0, 60)
MenuFrame.BackgroundColor3 = Color3.fromRGB(18, 14, 34)
MenuFrame.BackgroundTransparency = 0.08
MenuFrame.BorderSizePixel = 0
MenuFrame.Active = true
MenuFrame.Draggable = true
MenuFrame.ZIndex = 100
MenuFrame.Parent = ScreenGui

local MC = Instance.new("UICorner"); MC.CornerRadius = UDim.new(0, 10); MC.Parent = MenuFrame
local MS = Instance.new("UIStroke"); MS.Color = Color3.fromRGB(90, 60, 170); MS.Thickness = 1; MS.Transparency = 0.3; MS.Parent = MenuFrame

local Header = Instance.new("Frame")
Header.Size = UDim2.new(1, 0, 0, 32)
Header.BackgroundTransparency = 1
Header.Parent = MenuFrame

local Logo = Instance.new("TextLabel")
Logo.Size = UDim2.new(0, 70, 1, 0)
Logo.Position = UDim2.new(0, 12, 0, 0)
Logo.BackgroundTransparency = 1
Logo.Text = "Z3US"
Logo.TextColor3 = Color3.fromRGB(180, 140, 255)
Logo.TextScaled = true
Logo.Font = Enum.Font.GothamBlack
Logo.TextXAlignment = Enum.TextXAlignment.Left
Logo.Parent = Header

local Sub = Instance.new("TextLabel")
Sub.Size = UDim2.new(0, 140, 1, 0)
Sub.Position = UDim2.new(0, 90, 0, 0)
Sub.BackgroundTransparency = 1
Sub.Text = "v1.1 | Arsenal"
Sub.TextColor3 = Color3.fromRGB(140, 140, 160)
Sub.TextScaled = true
Sub.Font = Enum.Font.Gotham
Sub.TextXAlignment = Enum.TextXAlignment.Left
Sub.Parent = Header

local Sidebar = Instance.new("Frame")
Sidebar.Size = UDim2.new(0, 130, 1, -40)
Sidebar.Position = UDim2.new(0, 8, 0, 36)
Sidebar.BackgroundColor3 = Color3.fromRGB(25, 20, 45)
Sidebar.BackgroundTransparency = 0.2
Sidebar.BorderSizePixel = 0
Sidebar.Parent = MenuFrame
local SC = Instance.new("UICorner"); SC.CornerRadius = UDim.new(0, 8); SC.Parent = Sidebar

local SideLayout = Instance.new("UIListLayout")
SideLayout.Padding = UDim.new(0, 4)
SideLayout.SortOrder = Enum.SortOrder.LayoutOrder
SideLayout.Parent = Sidebar

local Content = Instance.new("Frame")
Content.Size = UDim2.new(1, -150, 1, -40)
Content.Position = UDim2.new(0, 142, 0, 36)
Content.BackgroundColor3 = Color3.fromRGB(25, 20, 45)
Content.BackgroundTransparency = 0.25
Content.BorderSizePixel = 0
Content.Parent = MenuFrame
local CC = Instance.new("UICorner"); CC.CornerRadius = UDim.new(0, 8); CC.Parent = Content

local ContentScroll = Instance.new("ScrollingFrame")
ContentScroll.Size = UDim2.new(1, -12, 1, -12)
ContentScroll.Position = UDim2.new(0, 6, 0, 6)
ContentScroll.BackgroundTransparency = 1
ContentScroll.BorderSizePixel = 0
ContentScroll.ScrollBarThickness = 3
ContentScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
ContentScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
ContentScroll.Parent = Content

local CLL = Instance.new("UIListLayout")
CLL.Padding = UDim.new(0, 6)
CLL.SortOrder = Enum.SortOrder.LayoutOrder
CLL.Parent = ContentScroll

local Pages = {}
local function makePage(name)
    local page = Instance.new("Frame")
    page.Name = name
    page.Size = UDim2.new(1, -10, 0, 0)
    page.BackgroundTransparency = 1
    page.AutomaticSize = Enum.AutomaticSize.Y
    page.Visible = false
    page.Parent = ContentScroll
    local ll = Instance.new("UIListLayout")
    ll.Padding = UDim.new(0, 6)
    ll.SortOrder = Enum.SortOrder.LayoutOrder
    ll.Parent = page
    Pages[name] = page
    return page
end

local function sidebarButton(name)
    local b = Instance.new("TextButton")
    b.Size = UDim2.new(1, -8, 0, 26)
    b.BackgroundColor3 = Color3.fromRGB(40, 30, 70)
    b.BackgroundTransparency = 0.4
    b.Text = "  " .. name
    b.TextColor3 = Color3.fromRGB(220, 210, 255)
    b.TextScaled = true
    b.Font = Enum.Font.GothamBold
    b.TextXAlignment = Enum.TextXAlignment.Left
    b.BorderSizePixel = 0
    b.Parent = Sidebar
    local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, 6); c.Parent = b
    b.MouseButton1Click:Connect(function()
        for n, p in pairs(Pages) do p.Visible = (n == name) end
        for _, child in ipairs(Sidebar:GetChildren()) do
            if child:IsA("TextButton") then
                child.BackgroundColor3 = (child == b) and Color3.fromRGB(70, 45, 140) or Color3.fromRGB(40, 30, 70)
            end
        end
    end)
    return b
end

local function addToggle(parent, text, getValue, setValue)
    local row = Instance.new("Frame")
    row.Size = UDim2.new(1, -8, 0, 26)
    row.BackgroundColor3 = Color3.fromRGB(35, 28, 60)
    row.BackgroundTransparency = 0.3
    row.BorderSizePixel = 0
    row.Parent = parent
    local rc = Instance.new("UICorner"); rc.CornerRadius = UDim.new(0, 5); rc.Parent = row

    local l = Instance.new("TextLabel")
    l.Size = UDim2.new(1, -60, 1, 0)
    l.Position = UDim2.new(0, 8, 0, 0)
    l.BackgroundTransparency = 1
    l.Text = text
    l.TextColor3 = Color3.fromRGB(225, 220, 245)
    l.TextScaled = true
    l.Font = Enum.Font.Gotham
    l.TextXAlignment = Enum.TextXAlignment.Left
    l.Parent = row

    local sw = Instance.new("TextButton")
    sw.Size = UDim2.new(0, 40, 0, 18)
    sw.Position = UDim2.new(1, -46, 0.5, -9)
    sw.BackgroundColor3 = getValue() and Color3.fromRGB(120, 80, 220) or Color3.fromRGB(60, 50, 90)
    sw.Text = ""
    sw.BorderSizePixel = 0
    sw.AutoButtonColor = false
    sw.Parent = row
    local swc = Instance.new("UICorner"); swc.CornerRadius = UDim.new(0, 9); swc.Parent = sw

    local knob = Instance.new("Frame")
    knob.Size = UDim2.new(0, 14, 0, 14)
    knob.Position = getValue() and UDim2.new(1, -16, 0.5, -7) or UDim2.new(0, 2, 0.5, -7)
    knob.BackgroundColor3 = Color3.fromRGB(240, 240, 255)
    knob.BorderSizePixel = 0
    knob.Parent = sw
    local kc = Instance.new("UICorner"); kc.CornerRadius = UDim.new(0, 7); kc.Parent = knob

    sw.MouseButton1Click:Connect(function()
        setValue(not getValue())
        sw.BackgroundColor3 = getValue() and Color3.fromRGB(120, 80, 220) or Color3.fromRGB(60, 50, 90)
        knob.Position = getValue() and UDim2.new(1, -16, 0.5, -7) or UDim2.new(0, 2, 0.5, -7)
    end)
end

local function addSlider(parent, text, min, max, getValue, setValue, step)
    step = step or 1
    local row = Instance.new("Frame")
    row.Size = UDim2.new(1, -8, 0, 40)
    row.BackgroundColor3 = Color3.fromRGB(35, 28, 60)
    row.BackgroundTransparency = 0.3
    row.BorderSizePixel = 0
    row.Parent = parent
    local rc = Instance.new("UICorner"); rc.CornerRadius = UDim.new(0, 5); rc.Parent = row

    local l = Instance.new("TextLabel")
    l.Size = UDim2.new(1, -10, 0, 18)
    l.Position = UDim2.new(0, 8, 0, 2)
    l.BackgroundTransparency = 1
    l.Text = text .. ": " .. tostring(getValue())
    l.TextColor3 = Color3.fromRGB(225, 220, 245)
    l.TextScaled = true
    l.Font = Enum.Font.Gotham
    l.TextXAlignment = Enum.TextXAlignment.Left
    l.Parent = row

    local bar = Instance.new("Frame")
    bar.Size = UDim2.new(1, -16, 0, 8)
    bar.Position = UDim2.new(0, 8, 0, 24)
    bar.BackgroundColor3 = Color3.fromRGB(60, 50, 90)
    bar.BorderSizePixel = 0
    bar.Parent = row
    local bc = Instance.new("UICorner"); bc.CornerRadius = UDim.new(0, 4); bc.Parent = bar

    local fill = Instance.new("Frame")
    fill.Size = UDim2.new((getValue() - min) / math.max(max - min, 1), 0, 1, 0)
    fill.BackgroundColor3 = Color3.fromRGB(150, 110, 240)
    fill.BorderSizePixel = 0
    fill.Parent = bar
    local fc = Instance.new("UICorner"); fc.CornerRadius = UDim.new(0, 4); fc.Parent = fill

    local dragging = false
    local function update(x)
        local absPos = bar.AbsolutePosition.X
        local absSize = bar.AbsoluteSize.X
        local pct = math.clamp((x - absPos) / absSize, 0, 1)
        local v = min + (max - min) * pct
        if step > 0 then v = math.floor(v / step + 0.5) * step end
        setValue(v)
        fill.Size = UDim2.new((v - min) / math.max(max - min, 1), 0, 1, 0)
        l.Text = text .. ": " .. (step >= 1 and tostring(math.floor(v)) or string.format("%.2f", v))
        updateHUD()
    end

    bar.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 then
            dragging = true
            update(input.Position.X)
        end
    end)
    UserInputService.InputChanged:Connect(function(input)
        if dragging and input.UserInputType == Enum.UserInputType.MouseMovement then
            update(input.Position.X)
        end
    end)
    UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 then
            dragging = false
        end
    end)
end

local function addDropdown(parent, text, options, getValue, setValue)
    local row = Instance.new("Frame")
    row.Size = UDim2.new(1, -8, 0, 28)
    row.BackgroundColor3 = Color3.fromRGB(35, 28, 60)
    row.BackgroundTransparency = 0.3
    row.BorderSizePixel = 0
    row.Parent = parent
    local rc = Instance.new("UICorner"); rc.CornerRadius = UDim.new(0, 5); rc.Parent = row

    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, 0, 1, 0)
    btn.BackgroundTransparency = 1
    btn.Text = text .. ": " .. tostring(getValue())
    btn.TextColor3 = Color3.fromRGB(225, 220, 245)
    btn.TextScaled = true
    btn.Font = Enum.Font.Gotham
    btn.Parent = row

    local idx = 1
    for i, v in ipairs(options) do
        if v == getValue() then
            idx = i
            break
        end
    end

    btn.MouseButton1Click:Connect(function()
        idx = idx % #options + 1
        setValue(options[idx])
        btn.Text = text .. ": " .. tostring(options[idx])
    end)
end

local function addKeybind(parent, text, getValue, setValue)
    local row = Instance.new("Frame")
    row.Size = UDim2.new(1, -8, 0, 26)
    row.BackgroundColor3 = Color3.fromRGB(35, 28, 60)
    row.BackgroundTransparency = 0.3
    row.BorderSizePixel = 0
    row.Parent = parent
    local rc = Instance.new("UICorner"); rc.CornerRadius = UDim.new(0, 5); rc.Parent = row

    local l = Instance.new("TextLabel")
    l.Size = UDim2.new(1, -100, 1, 0)
    l.Position = UDim2.new(0, 8, 0, 0)
    l.BackgroundTransparency = 1
    l.Text = text
    l.TextColor3 = Color3.fromRGB(225, 220, 245)
    l.TextScaled = true
    l.Font = Enum.Font.Gotham
    l.TextXAlignment = Enum.TextXAlignment.Left
    l.Parent = row

    local keyBtn = Instance.new("TextButton")
    keyBtn.Size = UDim2.new(0, 90, 0, 20)
    keyBtn.Position = UDim2.new(1, -95, 0.5, -10)
    keyBtn.BackgroundColor3 = Color3.fromRGB(70, 45, 140)
    keyBtn.Text = getValue().Name
    keyBtn.TextColor3 = Color3.fromRGB(240, 240, 255)
    keyBtn.TextScaled = true
    keyBtn.Font = Enum.Font.GothamBold
    keyBtn.BorderSizePixel = 0
    keyBtn.Parent = row
    local kc = Instance.new("UICorner"); kc.CornerRadius = UDim.new(0, 4); kc.Parent = keyBtn

    local listening = false
    keyBtn.MouseButton1Click:Connect(function()
        listening = true
        keyBtn.Text = "Press key..."
    end)
    UserInputService.InputBegan:Connect(function(input, gpe)
        if listening and not gpe then
            if input.KeyCode ~= Enum.KeyCode.Unknown then
                setValue(input.KeyCode)
                keyBtn.Text = input.KeyCode.Name
                listening = false
            end
        end
    end)
end

-- ============ PAGES ============
local CombatPage = makePage("Combat")
local VisualsPage = makePage("Visuals")
local MiscPage = makePage("Misc")

sidebarButton("Combat")
sidebarButton("Visuals")
sidebarButton("Misc")

addToggle(CombatPage, "Enable Aimbot", function() return Config.Aimbot_Enabled end, function(v) Config.Aimbot_Enabled = v end)
addSlider(CombatPage, "Smoothness", 0, 1, function() return Config.Aimbot_Smoothness end, function(v) Config.Aimbot_Smoothness = v end, 0.05)
addSlider(CombatPage, "FOV Radius", 10, 400, function() return Config.Aimbot_FOV end, function(v) Config.Aimbot_FOV = v end, 5)
addDropdown(CombatPage, "Aim Part", {"Head", "Torso", "HumanoidRootPart"}, function() return Config.Aimbot_Part end, function(v) Config.Aimbot_Part = v end)
addKeybind(CombatPage, "Aim Key", function() return Config.Aimbot_Key end, function(v) Config.Aimbot_Key = v end)
addToggle(CombatPage, "Team Check (Aimbot)", function() return Config.Aimbot_TeamCheck end, function(v) Config.Aimbot_TeamCheck = v end)
addToggle(CombatPage, "Visible Only (Aimbot)", function() return Config.Aimbot_VisibleOnly end, function(v) Config.Aimbot_VisibleOnly = v end)
addToggle(CombatPage, "Sticky Head", function() return Config.Aimbot_StickyHead end, function(v) Config.Aimbot_StickyHead = v end)

addToggle(CombatPage, "Enable TriggerBot", function() return Config.Trigger_Enabled end, function(v) Config.Trigger_Enabled = v end)
addSlider(CombatPage, "Trigger Delay", 0, 0.5, function() return Config.Trigger_Delay end, function(v) Config.Trigger_Delay = v end, 0.01)
addSlider(CombatPage, "Trigger FOV", 1, 50, function() return Config.Trigger_FOV end, function(v) Config.Trigger_FOV = v end, 1)
addKeybind(CombatPage, "Trigger Key", function() return Config.Trigger_Key end, function(v) Config.Trigger_Key = v end)
addToggle(CombatPage, "Trigger Team Check", function() return Config.Trigger_TeamCheck end, function(v) Config.Trigger_TeamCheck = v end)
addToggle(CombatPage, "Trigger Visible Only", function() return Config.Trigger_VisibleOnly end, function(v) Config.Trigger_VisibleOnly = v end)

addToggle(VisualsPage, "Enable ESP", function() return Config.ESP_Enabled end, function(v)
    Config.ESP_Enabled = v
    if not v then clearAllESP() end
end)
addSlider(VisualsPage, "ESP Distance", 50, 1000, function() return Config.ESP_MaxDistance end, function(v) Config.ESP_MaxDistance = v end, 10)

addToggle(MiscPage, "Infinite Ammo (client)", function() return Config.InfiniteAmmo_Enabled end, function(v) Config.InfiniteAmmo_Enabled = v end)
addToggle(MiscPage, "HUD Enabled", function() return Config.HUD_Enabled end, function(v)
    Config.HUD_Enabled = v
    updateHUD()
end)

-- ============ MAIN LOOP ============
RunService.Heartbeat:Connect(function()
    if Config.ESP_Enabled then
        refreshESP()
        updateESP()
    end

    local aimActive = Config.Aimbot_Enabled and (aimbotHeld or aimbotToggled)
    local isShooting = UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1)

    if Config.Aimbot_StickyHead and isShooting and Config.Aimbot_Enabled then
        local t = findTarget(
            "Head",
            Config.Aimbot_MaxDistance,
            Config.Aimbot_FOV,
            Config.Aimbot_VisibleOnly,
            Config.Aimbot_TeamCheck
        )
        if t then
            aimAt(t, math.min(Config.Aimbot_Smoothness, 0.15), false)
            aimActive = false
        end
    end

    if aimActive then
        local t = findTarget(
            Config.Aimbot_Part,
            Config.Aimbot_MaxDistance,
            Config.Aimbot_FOV,
            Config.Aimbot_VisibleOnly,
            Config.Aimbot_TeamCheck
        )
        if t then
            aimAt(t, Config.Aimbot_Smoothness, Config.Trigger_Randomize)
        end
    end

    if Config.Trigger_Enabled and triggerHeld then
        if triggerShouldFire() then
            fireWeapon()
        end
    end

    if Config.InfiniteAmmo_Enabled then
        applyInfiniteAmmo()
    end
end)

-- ============ INPUT ============
UserInputService.InputBegan:Connect(function(input, gpe)
    if gpe then return end
    if input.KeyCode == Config.Aimbot_Key then
        if Config.Aimbot_ToggleMode then
            aimbotToggled = not aimbotToggled
        else
            aimbotHeld = true
        end
    elseif input.KeyCode == Config.Trigger_Key then
        triggerHeld = true
    elseif input.KeyCode == Config.MenuKey then
        menuOpen = not menuOpen
        MenuFrame.Visible = menuOpen
    end
end)

UserInputService.InputEnded:Connect(function(input)
    if input.KeyCode == Config.Aimbot_Key then
        aimbotHeld = false
    elseif input.KeyCode == Config.Trigger_Key then
        triggerHeld = false
    end
end)

-- ============ PLAYER EVENTS ============
Players.PlayerAdded:Connect(function(plr)
    if Config.ESP_Enabled then createESP(plr) end
end)
Players.PlayerRemoving:Connect(function(plr) removeESP(plr) end)

updateHUD()
print("[SWILL] Arsenal Suite загружен. RightShift — скрыть/показать меню.")
