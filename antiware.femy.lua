--[[
    antiware.femy  -  Rivals (Roblox) script for Delta
    UI: Linoria (violin-suzutsuki/LinoriaLib) + a dark-red launcher bar at the bottom centre.
    Written against the LinoriaLib source as fetched on 2026-12-18 (main branch).
    NOT tested inside Rivals. Game-specific facts (teams, rig part names) are assumptions, see ASSUMPTIONS below.

    ASSUMPTIONS (unverified on a live Rivals build):
      A1. Opponents are Players with a normal Character (Humanoid + HumanoidRootPart) in Workspace.
      A2. Team membership is exposed through Player.Team. If Rivals uses something else, "Team check" does nothing useful.
      A3. Rig parts are named Head / HumanoidRootPart / UpperTorso|Torso. Missing parts fall back to HumanoidRootPart.
      A4. The camera can be written from a RenderStep after the game's camera script (Camera method), or
          mousemoverel exists in the executor (Mouse method).
    NOT IMPLEMENTED (needs game-specific remotes / hooks that were not measured): silent aim, hitbox expander, gun mods.
]]

------------------------------------------------------------------ services
local Players          = game:GetService("Players")
local RunService       = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService     = game:GetService("TweenService")
local Workspace        = game:GetService("Workspace")
local Lighting         = game:GetService("Lighting")
local CoreGui          = game:GetService("CoreGui")
local HttpService      = game:GetService("HttpService")

local LocalPlayer = Players.LocalPlayer

------------------------------------------------------------------ single instance
local env = (getgenv and getgenv()) or _G
if env.AntiwareFemy and type(env.AntiwareFemy.Unload) == "function" then
    pcall(env.AntiwareFemy.Unload)
end

local Cleanup = {}            -- functions run on unload
local Connections = {}
local function connect(signal, fn)
    local c = signal:Connect(fn)
    Connections[#Connections + 1] = c
    return c
end

------------------------------------------------------------------ libraries
local REPO = "https://raw.githubusercontent.com/violin-suzutsuki/LinoriaLib/main/"
local function fetch(path)
    local ok, src = pcall(game.HttpGet, game, REPO .. path)
    if not ok or type(src) ~= "string" or #src < 100 then
        error("antiware.femy: failed to download " .. path .. " (" .. tostring(src) .. ")")
    end
    local fn, err = loadstring(src)
    if not fn then error("antiware.femy: " .. path .. " does not compile: " .. tostring(err)) end
    return fn()
end

local Library      = fetch("Library.lua")
local ThemeManager = fetch("addons/ThemeManager.lua")
local SaveManager  = fetch("addons/SaveManager.lua")

local Toggles = env.Toggles
local Options = env.Options

-- black + dark red palette (set before the window is created so the registry picks it up)
local PALETTE = {
    FontColor       = Color3.fromRGB(235, 225, 225),
    MainColor       = Color3.fromRGB(16, 16, 16),
    BackgroundColor = Color3.fromRGB(9, 9, 9),
    AccentColor     = Color3.fromRGB(168, 22, 28),
    OutlineColor    = Color3.fromRGB(42, 18, 19),
}
for k, v in pairs(PALETTE) do Library[k] = v end
Library.AccentColorDark = Library:GetDarkerColor(Library.AccentColor)

-- custom built-in theme, becomes the default one in ThemeManager
ThemeManager.BuiltInThemes["Antiware"] = { 0, HttpService:JSONDecode(
    '{"FontColor":"ebe1e1","MainColor":"101010","AccentColor":"a8161c","BackgroundColor":"090909","OutlineColor":"2a1213"}') }
ThemeManager.DefaultTheme = "Antiware"

------------------------------------------------------------------ capability probes
local HAS_DRAWING   = typeof(Drawing) == "table" or typeof(Drawing) == "userdata"
local HAS_MOUSEMOVE = typeof(mousemoverel) == "function"
local HAS_CLICK     = typeof(mouse1click) == "function"

------------------------------------------------------------------ helpers
local function getCamera() return Workspace.CurrentCamera end

local function aliveParts(player)
    local char = player.Character
    if not char then return nil end
    local hum = char:FindFirstChildOfClass("Humanoid")
    local hrp = char:FindFirstChild("HumanoidRootPart")
    if hum and hrp and hum.Health > 0 then return char, hum, hrp end
    return nil
end

local function isFinite3(v)
    return v.X == v.X and v.Y == v.Y and v.Z == v.Z
        and math.abs(v.X) < 1e6 and math.abs(v.Y) < 1e6 and math.abs(v.Z) < 1e6
end

local function isEnemy(player)
    if player == LocalPlayer then return false end
    if Toggles.TeamCheck and Toggles.TeamCheck.Value then
        if player.Team ~= nil and player.Team == LocalPlayer.Team then return false end
    end
    return true
end

local function pickPart(char, name)
    if name == "Head" then return char:FindFirstChild("Head") end
    if name == "Torso" then
        return char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso")
    end
    return char:FindFirstChild("HumanoidRootPart")
end

local function mouseLocation() return UserInputService:GetMouseLocation() end

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
rayParams.IgnoreWater = true

local function isVisible(targetPart, targetChar)
    local cam = getCamera()
    if not cam then return false end
    local ignore = { targetChar }
    if LocalPlayer.Character then ignore[#ignore + 1] = LocalPlayer.Character end
    rayParams.FilterDescendantsInstances = ignore
    local origin = cam.CFrame.Position
    local hit = Workspace:Raycast(origin, targetPart.Position - origin, rayParams)
    return hit == nil
end

------------------------------------------------------------------ launcher bar (bottom centre)
local BarGui
local BarApi = {}
do
    local parent = (typeof(gethui) == "function" and gethui()) or CoreGui
    BarGui = Instance.new("ScreenGui")
    BarGui.Name = HttpService:GenerateGUID(false)
    BarGui.ResetOnSpawn = false
    BarGui.IgnoreGuiInset = true
    BarGui.DisplayOrder = 50
    BarGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    if typeof(syn) == "table" and syn.protect_gui then pcall(syn.protect_gui, BarGui) end
    BarGui.Parent = parent

    local BAR_W, BAR_H = 340, 30
    local RED_DARK  = Color3.fromRGB(88, 8, 12)
    local RED_HOVER = Color3.fromRGB(122, 12, 18)
    local LINE_IDLE = Color3.fromRGB(150, 20, 26)
    local LINE_HOT  = Color3.fromRGB(235, 50, 55)

    local holder = Instance.new("Frame")
    holder.Name = "Holder"
    holder.AnchorPoint = Vector2.new(0.5, 1)
    holder.Position = UDim2.new(0.5, 0, 1, -18)
    holder.Size = UDim2.fromOffset(BAR_W, BAR_H)
    holder.BackgroundTransparency = 1
    holder.Parent = BarGui

    local bar = Instance.new("Frame")      -- square corners on purpose, no UICorner
    bar.Name = "Bar"
    bar.AnchorPoint = Vector2.new(0.5, 0.5)
    bar.Position = UDim2.fromScale(0.5, 0.5)
    bar.Size = UDim2.fromScale(1, 1)
    bar.BackgroundColor3 = RED_DARK
    bar.BorderSizePixel = 0
    bar.Parent = holder

    local grad = Instance.new("UIGradient")
    grad.Rotation = 90
    grad.Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(150, 150, 150))
    grad.Parent = bar

    local topLine = Instance.new("Frame")  -- thin highlight on the top edge
    topLine.Size = UDim2.new(1, 0, 0, 1)
    topLine.BackgroundColor3 = Color3.fromRGB(190, 40, 46)
    topLine.BackgroundTransparency = 0.45
    topLine.BorderSizePixel = 0
    topLine.Parent = bar

    local label = Instance.new("TextLabel")
    label.BackgroundTransparency = 1
    label.Size = UDim2.fromScale(1, 1)
    label.Font = Enum.Font.Code
    label.Text = "antiware.femy"
    label.TextSize = 15
    label.TextColor3 = Color3.fromRGB(225, 190, 190)
    label.Parent = bar

    -- side posts (vertical) + side lines (horizontal) that grow outwards on hover
    local function makePost(side)
        local post = Instance.new("Frame")
        post.AnchorPoint = Vector2.new(side == "L" and 1 or 0, 0.5)
        post.Position = UDim2.new(side == "L" and 0 or 1, side == "L" and -5 or 5, 0.5, 0)
        post.Size = UDim2.fromOffset(2, 8)
        post.BackgroundColor3 = LINE_IDLE
        post.BorderSizePixel = 0
        post.Parent = holder
        local line = Instance.new("Frame")
        line.AnchorPoint = Vector2.new(side == "L" and 1 or 0, 0.5)
        line.Position = UDim2.new(side == "L" and 0 or 1, side == "L" and -13 or 13, 0.5, 0)
        line.Size = UDim2.fromOffset(0, 2)
        line.BackgroundColor3 = LINE_IDLE
        line.BorderSizePixel = 0
        line.Parent = holder
        return post, line
    end
    local postL, lineL = makePost("L")
    local postR, lineR = makePost("R")

    local button = Instance.new("TextButton")
    button.BackgroundTransparency = 1
    button.Size = UDim2.fromScale(1, 1)
    button.Text = ""
    button.AutoButtonColor = false
    button.ZIndex = 5
    button.Parent = holder

    local active = {}
    local function tween(obj, time, props, style)
        local t = TweenService:Create(obj, TweenInfo.new(time, style or Enum.EasingStyle.Quart, Enum.EasingDirection.Out), props)
        t:Play()
        active[#active + 1] = t
        return t
    end

    local hovering = false
    local function applyHover(on)
        hovering = on
        tween(bar, 0.25, { BackgroundColor3 = on and RED_HOVER or RED_DARK })
        tween(label, 0.25, { TextColor3 = on and Color3.fromRGB(255, 235, 235) or Color3.fromRGB(225, 190, 190) })
        for _, post in ipairs({ postL, postR }) do
            tween(post, 0.3, { Size = UDim2.fromOffset(2, on and (BAR_H + 10) or 8),
                               BackgroundColor3 = on and LINE_HOT or LINE_IDLE })
        end
        for _, line in ipairs({ lineL, lineR }) do
            tween(line, 0.4, { Size = UDim2.fromOffset(on and 90 or 0, 2),
                               BackgroundColor3 = on and LINE_HOT or LINE_IDLE })
        end
    end

    connect(button.MouseEnter, function() applyHover(true) end)
    connect(button.MouseLeave, function() applyHover(false) end)

    connect(button.MouseButton1Down, function()
        tween(bar, 0.08, { Size = UDim2.fromScale(0.95, 0.8) })
        for _, line in ipairs({ lineL, lineR }) do
            tween(line, 0.08, { BackgroundColor3 = Color3.fromRGB(255, 255, 255) })
        end
    end)
    connect(button.MouseButton1Up, function()
        tween(bar, 0.25, { Size = UDim2.fromScale(1, 1) }, Enum.EasingStyle.Back)
        for _, line in ipairs({ lineL, lineR }) do
            tween(line, 0.25, { BackgroundColor3 = hovering and LINE_HOT or LINE_IDLE })
        end
    end)
    connect(button.MouseButton1Click, function()
        local ok, err = pcall(function() Library:Toggle() end)
        if not ok then warn("antiware.femy: Library:Toggle failed: " .. tostring(err)) end
    end)

    function BarApi.SetVisible(v) BarGui.Enabled = v end
end

------------------------------------------------------------------ window
local vp = (getCamera() and getCamera().ViewportSize) or Vector2.new(1280, 720)
local winW = math.clamp(vp.X - 40, 320, 500)
local winH = math.clamp(vp.Y - 120, 260, 400)

local Window = Library:CreateWindow({
    Title = "antiware.femy  |  rivals",
    Center = true,
    AutoShow = false,           -- opened from the bar (or the menu keybind)
    TabPadding = 8,
    MenuFadeTime = 0.15,
    Size = UDim2.fromOffset(winW, winH),
})

local Tabs = {
    Main     = Window:AddTab("Main"),
    Combat   = Window:AddTab("Combat"),
    HVH      = Window:AddTab("HVH"),
    Settings = Window:AddTab("Settings"),
}

------------------------------------------------------------------ MAIN tab: targets, ESP, movement, world
local gTargets = Tabs.Main:AddLeftGroupbox("Targets")
gTargets:AddToggle("TeamCheck", { Text = "Team check", Default = true,
    Tooltip = "Skips players on your Player.Team (assumption A2)." })

local gEsp = Tabs.Main:AddLeftGroupbox("ESP")
gEsp:AddToggle("EspEnabled", { Text = "Enable ESP", Default = false })
gEsp:AddToggle("EspBox", { Text = "Box", Default = true }):AddColorPicker("EspBoxColor", { Default = Color3.fromRGB(220, 40, 45), Title = "Box color" })
gEsp:AddToggle("EspName", { Text = "Name", Default = true }):AddColorPicker("EspNameColor", { Default = Color3.fromRGB(255, 255, 255), Title = "Name color" })
gEsp:AddToggle("EspHealth", { Text = "Health bar", Default = true })
gEsp:AddToggle("EspDistance", { Text = "Distance", Default = true })
gEsp:AddToggle("EspTracer", { Text = "Tracers", Default = false }):AddColorPicker("EspTracerColor", { Default = Color3.fromRGB(220, 40, 45), Title = "Tracer color" })
gEsp:AddToggle("EspChams", { Text = "Chams (Highlight)", Default = false }):AddColorPicker("EspChamsColor", { Default = Color3.fromRGB(190, 25, 30), Title = "Chams color" })
gEsp:AddSlider("EspMaxDist", { Text = "Max distance", Default = 1000, Min = 50, Max = 3000, Rounding = 0, Suffix = " st" })

local gMove = Tabs.Main:AddRightGroupbox("Movement")
gMove:AddToggle("SpeedEnabled", { Text = "Speed (CFrame)", Default = false })
gMove:AddSlider("SpeedValue", { Text = "Speed", Default = 24, Min = 1, Max = 100, Rounding = 0, Suffix = " st/s",
    Tooltip = "Extra studs per second added along MoveDirection. Uncalibrated for Rivals." })
gMove:AddToggle("InfJump", { Text = "Infinite jump", Default = false })
gMove:AddToggle("Noclip", { Text = "Noclip", Default = false })

local gWorld = Tabs.Main:AddRightGroupbox("World")
gWorld:AddToggle("FovEnabled", { Text = "Camera FOV", Default = false })
gWorld:AddSlider("FovValue", { Text = "FOV", Default = 100, Min = 40, Max = 120, Rounding = 0 })
gWorld:AddToggle("Fullbright", { Text = "Fullbright", Default = false })

------------------------------------------------------------------ COMBAT tab
local gAim = Tabs.Combat:AddLeftGroupbox("Aimbot")
gAim:AddToggle("AimEnabled", { Text = "Enable aimbot", Default = false })
    :AddKeyPicker("AimKey", { Default = "MB2", Mode = "Hold", SyncToggleState = false, Text = "Aim key", NoUI = false })
gAim:AddDropdown("AimMethod", { Text = "Method", Values = { "Camera", "Mouse" }, Default = "Camera",
    Tooltip = "Mouse needs mousemoverel in your executor." })
gAim:AddDropdown("AimPart", { Text = "Target part", Values = { "Head", "Torso", "HumanoidRootPart" }, Default = "Head" })
gAim:AddDropdown("AimSort", { Text = "Target priority", Values = { "Closest to crosshair", "Closest distance", "Lowest health" }, Default = "Closest to crosshair" })
gAim:AddSlider("AimSmooth", { Text = "Smoothing", Default = 6, Min = 1, Max = 30, Rounding = 1,
    Tooltip = "1 = instant. Higher = slower. Uncalibrated." })
gAim:AddSlider("AimPredict", { Text = "Prediction", Default = 0, Min = 0, Max = 0.3, Rounding = 3, Suffix = " s",
    Tooltip = "Adds target velocity * this many seconds. Uncalibrated." })
gAim:AddToggle("AimWallCheck", { Text = "Visible check (wall)", Default = true })
gAim:AddToggle("AimSticky", { Text = "Sticky target", Default = false })

local gFov = Tabs.Combat:AddRightGroupbox("FOV")
gFov:AddToggle("FovCircle", { Text = "Show FOV circle", Default = true })
    :AddColorPicker("FovCircleColor", { Default = Color3.fromRGB(200, 30, 36), Title = "FOV circle color" })
gFov:AddSlider("AimFov", { Text = "FOV radius", Default = 140, Min = 20, Max = 800, Rounding = 0, Suffix = " px" })

local gTrig = Tabs.Combat:AddRightGroupbox("Triggerbot")
gTrig:AddToggle("TrigEnabled", { Text = "Triggerbot", Default = false,
    Tooltip = HAS_CLICK and "Clicks when an enemy is under the crosshair." or "mouse1click is missing in this executor: disabled." })
gTrig:AddSlider("TrigDelay", { Text = "Delay", Default = 40, Min = 0, Max = 400, Rounding = 0, Suffix = " ms" })

------------------------------------------------------------------ HVH tab
local gRage = Tabs.HVH:AddLeftGroupbox("Rage aim")
gRage:AddToggle("RageEnabled", { Text = "Rage mode", Default = false,
    Tooltip = "Forces infinite FOV, 1.0 smoothing, ignores the aim key, no wall check." })
gRage:AddToggle("RageAutoFire", { Text = "Auto fire", Default = false,
    Tooltip = HAS_CLICK and "Clicks while a rage target is locked." or "mouse1click is missing: disabled." })
gRage:AddSlider("RageFireRate", { Text = "Fire interval", Default = 90, Min = 20, Max = 500, Rounding = 0, Suffix = " ms" })

local gAA = Tabs.HVH:AddRightGroupbox("Anti-aim")
gAA:AddDropdown("AAMode", { Text = "Mode", Values = { "Off", "Spin", "Jitter", "Backwards" }, Default = "Off",
    Tooltip = "Rotates your HumanoidRootPart on the client. Whether the server/other clients see it depends on the game." })
gAA:AddSlider("AASpin", { Text = "Spin speed", Default = 720, Min = 30, Max = 3600, Rounding = 0, Suffix = " deg/s" })
gAA:AddSlider("AAJitter", { Text = "Jitter range", Default = 90, Min = 5, Max = 180, Rounding = 0, Suffix = " deg" })
gAA:AddSlider("AAJitterRate", { Text = "Jitter interval", Default = 60, Min = 10, Max = 500, Rounding = 0, Suffix = " ms" })

------------------------------------------------------------------ SETTINGS tab
local gMenu = Tabs.Settings:AddLeftGroupbox("Menu")
gMenu:AddToggle("ShowBar", { Text = "Show launcher bar", Default = true })
gMenu:AddToggle("ShowWatermark", { Text = "Watermark", Default = true })
gMenu:AddToggle("ShowKeybinds", { Text = "Keybind list", Default = false })
gMenu:AddLabel("Menu key"):AddKeyPicker("MenuKeybind", { Default = "RightShift", NoUI = true, Text = "Menu key" })
gMenu:AddToggle("UnloadScript", { Text = "Unload script", Default = false })

Library.ToggleKeybind = Options.MenuKeybind

ThemeManager:SetLibrary(Library)
SaveManager:SetLibrary(Library)
SaveManager:IgnoreThemeSettings()
SaveManager:SetIgnoreIndexes({ "MenuKeybind", "UnloadScript" })
ThemeManager:SetFolder("antiware.femy")
SaveManager:SetFolder("antiware.femy/rivals")
SaveManager:BuildConfigSection(Tabs.Settings)
ThemeManager:ApplyToTab(Tabs.Settings)

------------------------------------------------------------------ menu wiring
Toggles.ShowBar:OnChanged(function() BarApi.SetVisible(Toggles.ShowBar.Value) end)
Toggles.ShowWatermark:OnChanged(function() Library:SetWatermarkVisibility(Toggles.ShowWatermark.Value) end)
Toggles.ShowKeybinds:OnChanged(function() Library.KeybindFrame.Visible = Toggles.ShowKeybinds.Value end)

local fpsFrames, fpsAcc, fpsText = 0, 0, "-- fps"
connect(RunService.RenderStepped, function(dt)
    fpsFrames = fpsFrames + 1
    fpsAcc = fpsAcc + dt
    if fpsAcc >= 0.5 then
        fpsText = string.format("%d fps", math.floor(fpsFrames / fpsAcc + 0.5))
        fpsFrames, fpsAcc = 0, 0
        Library:SetWatermark("antiware.femy | " .. fpsText)
    end
end)

------------------------------------------------------------------ ESP
local Esp = {}                  -- [Player] = { drawings..., highlight }

local function newDrawing(class, props)
    local d = Drawing.new(class)
    for k, v in pairs(props) do d[k] = v end
    return d
end

local function espCreate(player)
    local e = {
        BoxOutline = newDrawing("Square", { Thickness = 3, Filled = false, Color = Color3.new(0, 0, 0), Visible = false }),
        Box        = newDrawing("Square", { Thickness = 1, Filled = false, Visible = false }),
        HealthBg   = newDrawing("Line",   { Thickness = 4, Color = Color3.new(0, 0, 0), Visible = false }),
        Health     = newDrawing("Line",   { Thickness = 2, Visible = false }),
        Name       = newDrawing("Text",   { Size = 13, Center = true, Outline = true, Visible = false }),
        Dist       = newDrawing("Text",   { Size = 12, Center = true, Outline = true, Color = Color3.fromRGB(210, 210, 210), Visible = false }),
        Tracer     = newDrawing("Line",   { Thickness = 1, Visible = false }),
    }
    Esp[player] = e
    return e
end

local function espHide(e)
    for k, v in pairs(e) do
        if k ~= "Highlight" then v.Visible = false end
    end
    if e.Highlight then e.Highlight.Enabled = false end
end

local function espDestroy(player)
    local e = Esp[player]
    if not e then return end
    for k, v in pairs(e) do
        if k == "Highlight" then v:Destroy() else v:Remove() end
    end
    Esp[player] = nil
end

local function espUpdate()
    local cam = getCamera()
    if not cam then return end
    local enabled = Toggles.EspEnabled.Value
    local vpSize = cam.ViewportSize
    local maxDist = Options.EspMaxDist.Value

    for _, player in ipairs(Players:GetPlayers()) do
        local e = Esp[player]
        local char, hum, hrp
        if enabled and isEnemy(player) then char, hum, hrp = aliveParts(player) end

        if not char then
            if e then espHide(e) end
        else
            if not e and HAS_DRAWING then e = espCreate(player) end
            local camPos = cam.CFrame.Position
            local dist = (hrp.Position - camPos).Magnitude
            local cf, size = char:GetBoundingBox()

            local top, topOn = cam:WorldToViewportPoint(cf.Position + Vector3.new(0, size.Y / 2, 0))
            local bot, botOn = cam:WorldToViewportPoint(cf.Position - Vector3.new(0, size.Y / 2, 0))
            local visible = dist <= maxDist and top.Z > 0 and bot.Z > 0 and isFinite3(top) and isFinite3(bot)

            if e then
                if not visible then
                    espHide(e)
                else
                    local height = math.abs(bot.Y - top.Y)
                    local width = height * 0.55
                    local x = top.X - width / 2
                    local y = math.min(top.Y, bot.Y)

                    local showBox = Toggles.EspBox.Value
                    e.Box.Visible = showBox
                    e.BoxOutline.Visible = showBox
                    if showBox then
                        e.Box.Position = Vector2.new(x, y); e.Box.Size = Vector2.new(width, height)
                        e.Box.Color = Options.EspBoxColor.Value
                        e.BoxOutline.Position = e.Box.Position; e.BoxOutline.Size = e.Box.Size
                    end

                    local showHp = Toggles.EspHealth.Value
                    e.Health.Visible = showHp
                    e.HealthBg.Visible = showHp
                    if showHp then
                        local frac = math.clamp(hum.Health / math.max(hum.MaxHealth, 1), 0, 1)
                        local bx = x - 5
                        e.HealthBg.From = Vector2.new(bx, y + height); e.HealthBg.To = Vector2.new(bx, y)
                        e.Health.From = Vector2.new(bx, y + height); e.Health.To = Vector2.new(bx, y + height - height * frac)
                        e.Health.Color = Color3.fromRGB(255 * (1 - frac), 255 * frac, 40)
                    end

                    local showName = Toggles.EspName.Value
                    e.Name.Visible = showName
                    if showName then
                        e.Name.Text = player.DisplayName
                        e.Name.Position = Vector2.new(top.X, y - 16)
                        e.Name.Color = Options.EspNameColor.Value
                    end

                    local showDist = Toggles.EspDistance.Value
                    e.Dist.Visible = showDist
                    if showDist then
                        e.Dist.Text = string.format("%d st", dist)
                        e.Dist.Position = Vector2.new(top.X, y + height + 2)
                    end

                    local showTr = Toggles.EspTracer.Value
                    e.Tracer.Visible = showTr
                    if showTr then
                        e.Tracer.From = Vector2.new(vpSize.X / 2, vpSize.Y)
                        e.Tracer.To = Vector2.new(top.X, y + height)
                        e.Tracer.Color = Options.EspTracerColor.Value
                    end
                end
            end

            -- chams do not need Drawing
            e = Esp[player] or (function() local t = {}; Esp[player] = t; return t end)()
            if Toggles.EspChams.Value and dist <= maxDist then
                if not e.Highlight or e.Highlight.Parent == nil then
                    local h = Instance.new("Highlight")
                    h.FillTransparency = 0.5
                    h.OutlineTransparency = 0
                    h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
                    e.Highlight = h
                end
                e.Highlight.Adornee = char
                e.Highlight.FillColor = Options.EspChamsColor.Value
                e.Highlight.OutlineColor = Options.EspChamsColor.Value
                e.Highlight.Parent = (typeof(gethui) == "function" and gethui()) or CoreGui
                e.Highlight.Enabled = true
            elseif e.Highlight then
                e.Highlight.Enabled = false
            end
        end
    end
end

connect(Players.PlayerRemoving, espDestroy)
Cleanup[#Cleanup + 1] = function()
    for player in pairs(Esp) do espDestroy(player) end
end

------------------------------------------------------------------ aimbot / triggerbot / rage
local fovCircle
if HAS_DRAWING then
    fovCircle = Drawing.new("Circle")
    fovCircle.Thickness = 1
    fovCircle.NumSides = 64
    fovCircle.Filled = false
    fovCircle.Visible = false
    Cleanup[#Cleanup + 1] = function() fovCircle:Remove() end
end

local currentTarget            -- { player, char, part }

local function rageOn() return Toggles.RageEnabled.Value end

local function findTarget()
    local cam = getCamera()
    if not cam then return nil end
    local mouse = mouseLocation()
    local fov = rageOn() and math.huge or Options.AimFov.Value
    local wall = Toggles.AimWallCheck.Value and not rageOn()
    local partName = Options.AimPart.Value
    local sort = Options.AimSort.Value

    local best, bestScore
    for _, player in ipairs(Players:GetPlayers()) do
        if isEnemy(player) then
            local char, hum, hrp = aliveParts(player)
            if char then
                local part = pickPart(char, partName) or hrp
                local sp, on = cam:WorldToViewportPoint(part.Position)
                if sp.Z > 0 and isFinite3(sp) then
                    local d2 = (Vector2.new(sp.X, sp.Y) - mouse).Magnitude
                    if d2 <= fov and (not wall or isVisible(part, char)) then
                        local score
                        if sort == "Closest distance" then
                            score = (part.Position - cam.CFrame.Position).Magnitude
                        elseif sort == "Lowest health" then
                            score = hum.Health
                        else
                            score = d2
                        end
                        if not bestScore or score < bestScore then
                            best, bestScore = { player = player, char = char, part = part }, score
                        end
                    end
                end
            end
        end
    end
    return best
end

local function targetStillValid(t)
    if not t or not t.player.Parent then return false end
    local char, hum = aliveParts(t.player)
    if not char or char ~= t.char or not t.part.Parent then return false end
    if Toggles.AimWallCheck.Value and not rageOn() and not isVisible(t.part, char) then return false end
    return true
end

local function aimActive()
    if not Toggles.AimEnabled.Value then return false end
    if rageOn() then return true end
    return Options.AimKey:GetState()
end

local lastFire = 0
local function fire(intervalMs)
    if not HAS_CLICK then return end
    local now = os.clock()
    if (now - lastFire) * 1000 >= intervalMs then
        lastFire = now
        pcall(mouse1click)
    end
end

local function aimStep()
    local cam = getCamera()
    if not cam then return end

    if not aimActive() then currentTarget = nil; return end

    if not (Toggles.AimSticky.Value and targetStillValid(currentTarget)) then
        currentTarget = findTarget()
    end
    local t = currentTarget
    if not t then return end

    local pos = t.part.Position + t.part.AssemblyLinearVelocity * Options.AimPredict.Value
    if not isFinite3(pos) then return end
    local smooth = rageOn() and 1 or Options.AimSmooth.Value

    if Options.AimMethod.Value == "Mouse" and HAS_MOUSEMOVE then
        local sp = cam:WorldToViewportPoint(pos)
        if sp.Z > 0 then
            local m = mouseLocation()
            local dx, dy = (sp.X - m.X) / smooth, (sp.Y - m.Y) / smooth
            pcall(mousemoverel, dx, dy)
        end
    else
        local want = CFrame.lookAt(cam.CFrame.Position, pos)
        cam.CFrame = (smooth <= 1) and want or cam.CFrame:Lerp(want, 1 / smooth)
    end

    if rageOn() and Toggles.RageAutoFire.Value then fire(Options.RageFireRate.Value) end
end

local trigSince
local function triggerStep()
    if not (Toggles.TrigEnabled.Value and HAS_CLICK) then trigSince = nil; return end
    local cam = getCamera()
    if not cam then return end
    local m = mouseLocation()
    local ray = cam:ViewportPointToRay(m.X, m.Y)
    rayParams.FilterDescendantsInstances = LocalPlayer.Character and { LocalPlayer.Character } or {}
    local hit = Workspace:Raycast(ray.Origin, ray.Direction * 2000, rayParams)

    local onEnemy = false
    if hit then
        local model = hit.Instance:FindFirstAncestorOfClass("Model")
        local player = model and Players:GetPlayerFromCharacter(model)
        onEnemy = player ~= nil and isEnemy(player) and aliveParts(player) ~= nil
    end
    if not onEnemy then trigSince = nil; return end
    trigSince = trigSince or os.clock()
    if (os.clock() - trigSince) * 1000 >= Options.TrigDelay.Value then fire(60) end
end

------------------------------------------------------------------ movement / world / anti-aim
local lastJitter, jitterYaw = 0, 0
local savedAutoRotate

local function charStep(dt)
    local char, hum, hrp = aliveParts(LocalPlayer)
    if not char then return end

    if Toggles.SpeedEnabled.Value and hum.MoveDirection.Magnitude > 0 then
        hrp.CFrame = hrp.CFrame + hum.MoveDirection * (Options.SpeedValue.Value * dt)
    end

    local mode = Options.AAMode.Value
    local cam = getCamera()
    if mode ~= "Off" and cam then
        if savedAutoRotate == nil then savedAutoRotate = hum.AutoRotate end
        hum.AutoRotate = false
        local pos = hrp.Position
        if mode == "Spin" then
            hrp.CFrame = hrp.CFrame * CFrame.Angles(0, math.rad(Options.AASpin.Value * dt), 0)
        else
            local _, camYaw = cam.CFrame:ToOrientation()
            if mode == "Backwards" then
                hrp.CFrame = CFrame.new(pos) * CFrame.Angles(0, camYaw + math.pi, 0)
            else -- Jitter
                local now = os.clock()
                if (now - lastJitter) * 1000 >= Options.AAJitterRate.Value then
                    lastJitter = now
                    local r = math.rad(Options.AAJitter.Value)
                    jitterYaw = (math.random() * 2 - 1) * r
                end
                hrp.CFrame = CFrame.new(pos) * CFrame.Angles(0, camYaw + math.pi + jitterYaw, 0)
            end
        end
    elseif savedAutoRotate ~= nil then
        hum.AutoRotate = savedAutoRotate
        savedAutoRotate = nil
    end
end

local noclipWas = false
local function noclipStep()
    local char = LocalPlayer.Character
    if not char then return end
    if Toggles.Noclip.Value then
        noclipWas = true
        for _, p in ipairs(char:GetDescendants()) do
            if p:IsA("BasePart") and p.CanCollide then p.CanCollide = false end
        end
    elseif noclipWas then
        noclipWas = false
        for _, name in ipairs({ "HumanoidRootPart", "Torso", "UpperTorso", "LowerTorso" }) do
            local p = char:FindFirstChild(name)
            if p then p.CanCollide = true end
        end
    end
end

connect(UserInputService.JumpRequest, function()
    if not Toggles.InfJump.Value then return end
    local _, hum = aliveParts(LocalPlayer)
    if hum then hum:ChangeState(Enum.HumanoidStateType.Jumping) end
end)

local savedLighting
local function worldStep()
    local cam = getCamera()
    if cam and Toggles.FovEnabled.Value then cam.FieldOfView = Options.FovValue.Value end

    if Toggles.Fullbright.Value then
        if not savedLighting then
            savedLighting = { Brightness = Lighting.Brightness, ClockTime = Lighting.ClockTime,
                              GlobalShadows = Lighting.GlobalShadows, Ambient = Lighting.Ambient }
        end
        Lighting.Brightness = 2; Lighting.ClockTime = 14
        Lighting.GlobalShadows = false; Lighting.Ambient = Color3.fromRGB(190, 190, 190)
    elseif savedLighting then
        for k, v in pairs(savedLighting) do Lighting[k] = v end
        savedLighting = nil
    end
end

------------------------------------------------------------------ main loops
local RENDER_NAME = "antiware_femy_aim"
RunService:BindToRenderStep(RENDER_NAME, Enum.RenderPriority.Camera.Value + 1, function()
    local ok, err = pcall(function()
        worldStep()
        aimStep()
        triggerStep()
        if HAS_DRAWING then
            espUpdate()
            if fovCircle then
                local show = Toggles.FovCircle.Value and Toggles.AimEnabled.Value and not rageOn()
                fovCircle.Visible = show
                if show then
                    fovCircle.Position = mouseLocation()
                    fovCircle.Radius = Options.AimFov.Value
                    fovCircle.Color = Options.FovCircleColor.Value
                end
            end
        else
            espUpdate() -- chams still work without Drawing
        end
    end)
    if not ok then warn("antiware.femy render step: " .. tostring(err)) end
end)
Cleanup[#Cleanup + 1] = function() pcall(RunService.UnbindFromRenderStep, RunService, RENDER_NAME) end

connect(RunService.Heartbeat, function(dt)
    local ok, err = pcall(charStep, dt)
    if not ok then warn("antiware.femy heartbeat: " .. tostring(err)) end
end)
connect(RunService.Stepped, function() pcall(noclipStep) end)

------------------------------------------------------------------ unload
local unloading = false
local function Unload()
    if unloading then return end
    unloading = true
    for _, fn in ipairs(Cleanup) do pcall(fn) end
    for _, c in ipairs(Connections) do pcall(function() c:Disconnect() end) end
    -- restore client state we touched
    local _, hum = aliveParts(LocalPlayer)
    if hum and savedAutoRotate ~= nil then hum.AutoRotate = savedAutoRotate end
    if savedLighting then for k, v in pairs(savedLighting) do Lighting[k] = v end end
    if BarGui then BarGui:Destroy() end
    env.AntiwareFemy = nil
    pcall(function() Library:Unload() end)
end

Library:OnUnload(function() end)
env.AntiwareFemy = { Unload = Unload }

Toggles.UnloadScript:OnChanged(function()
    if Toggles.UnloadScript.Value then task.defer(Unload) end
end)

Library:SetWatermark("antiware.femy | -- fps")
Library:SetWatermarkVisibility(true)
Library.KeybindFrame.Visible = false
pcall(function() SaveManager:LoadAutoloadConfig() end)

Library:Notify("antiware.femy loaded - click the bar or press RightShift", 5)
if not HAS_DRAWING then Library:Notify("Drawing API missing: box/name/tracer ESP and FOV circle disabled (chams still work)", 8) end
