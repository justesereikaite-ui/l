--[[
    antiware.femy  -  Rivals (Roblox) menu shell for Delta
    UI: Linoria, mstudio45/LinoriaLib fork (touch/mobile input). Tabs: Main, Combat, HVH, Settings.
    No features yet: tabs are empty except Settings (menu, themes, configs).
    "Toggle UI" button: the fork creates it on phones; on PC an identical one is created here.
    Optional before loading:  getgenv().AntiwareScale = 120   -- UI scale in percent, overrides the auto fit.
]]

local Workspace = game:GetService("Workspace")

local env = (getgenv and getgenv()) or _G
if env.AntiwareFemy and type(env.AntiwareFemy.Unload) == "function" then
    pcall(env.AntiwareFemy.Unload)
end

------------------------------------------------------------------ libraries
local REPO = "https://raw.githubusercontent.com/mstudio45/LinoriaLib/main/"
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

local Toggles = Library.Toggles
local Options = Library.Options
local IS_MOBILE = Library.IsMobile == true

------------------------------------------------------------------ theme (black + dark red)
Library.FontColor       = Color3.fromRGB(235, 225, 225)
Library.MainColor       = Color3.fromRGB(16, 16, 16)
Library.BackgroundColor = Color3.fromRGB(9, 9, 9)
Library.AccentColor     = Color3.fromRGB(168, 22, 28)
Library.OutlineColor    = Color3.fromRGB(42, 18, 19)
Library.AccentColorDark = Library:GetDarkerColor(Library.AccentColor)

ThemeManager.BuiltInThemes["Antiware"] = { 0, { FontColor = "ebe1e1", MainColor = "101010", AccentColor = "a8161c",
    BackgroundColor = "090909", OutlineColor = "2a1213" } }
ThemeManager.DefaultTheme = "Antiware"

------------------------------------------------------------------ scale to screen
local BASE_W, BASE_H = 560, 460
do
    local cam = Workspace.CurrentCamera
    local vp = (cam and cam.ViewportSize.X > 5) and cam.ViewportSize or Vector2.new(1280, 720)
    local scale
    if IS_MOBILE then
        -- phones: normal text size, window stretched to fill most of the screen
        scale = 1
        BASE_W = math.floor(math.clamp(vp.X * 0.82, 550, 860))
        BASE_H = math.floor(math.max(vp.Y * 0.88, 200))
    else
        scale = math.clamp(math.min(0.92 * vp.X / BASE_W, 0.88 * vp.Y / BASE_H), 0.7, 1.3)
    end
    if type(env.AntiwareScale) == "number" then scale = math.clamp(env.AntiwareScale / 100, 0.5, 2) end
    Library:SetDPIScale(math.floor(scale * 100 + 0.5))
end

------------------------------------------------------------------ window
local Window = Library:CreateWindow({
    Title = "antiware.femy  |  rivals",
    Center = true,
    AutoShow = false,
    TabPadding = 8,
    MenuFadeTime = 0.15,
    Size = UDim2.fromOffset(BASE_W, BASE_H),
    UnlockMouseWhileOpen = true,
})

local Tabs = {
    Main     = Window:AddTab("Main"),
    Combat   = Window:AddTab("Combat"),
    HVH      = Window:AddTab("HVH"),
    Settings = Window:AddTab("Settings"),
}

-- groupboxes so each tab shows content when opened (features go here later)
for _, name in ipairs({ "Main", "Combat" }) do
    local left = Tabs[name]:AddLeftGroupbox(name)
    left:AddLabel(name .. " tab")
    left:AddLabel("Nothing here yet.")
    Tabs[name]:AddRightGroupbox("Info"):AddLabel("antiware.femy")
end

------------------------------------------------------------------ HVH : orbit + void (move own HumanoidRootPart)
--[[
    These move YOUR OWN character by CFrame, once per Heartbeat. Effect on other players depends on
    network ownership of your character (assumption: the client owns it, as in most Roblox games).
    Limits that are physics, not choices:
      * Roblox part positions are float32. Anything past ~3.4e38 studs cannot be stored, so the huge
        void coordinates you gave are clamped to +/- 1e37 (still a finite, assignable CFrame).
      * The loop runs at frame rate (~60-240 Hz), never at "0.1 ms". A speed far above what one frame
        can show just reads as jitter, because the angle wraps many times between frames.
    Orbit team check uses Player.Team (assumption A2); if Rivals tracks teams elsewhere it hits everyone.
]]
local Players    = game:GetService("Players")
local RunService = game:GetService("RunService")
local LocalPlayer = Players.LocalPlayer

local MAX_COORD = 1e37
local function finite(n) return n == n and n ~= math.huge and n ~= -math.huge end
local function cc(n) if not finite(n) then return 0 end return math.clamp(n, -MAX_COORD, MAX_COORD) end
local function safeVec(x, y, z) return Vector3.new(cc(x), cc(y), cc(z)) end
-- advance an angle without ever producing inf/NaN, even for absurd speeds
local function stepAngle(a, speedDeg, dt)
    local inc = math.min(math.abs(speedDeg), 1e7) * dt * math.pi / 180
    return (a + inc) % (2 * math.pi)
end

local function myParts()
    local char = LocalPlayer.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    return char, hrp
end

local function nearestEnemy()
    local _, mh = myParts()
    if not mh then return nil end
    local teamCheck = Toggles.OrbitTeamCheck and Toggles.OrbitTeamCheck.Value
    local best, bestDist
    for _, pl in ipairs(Players:GetPlayers()) do
        if pl ~= LocalPlayer then
            local sameTeam = teamCheck and pl.Team ~= nil and pl.Team == LocalPlayer.Team
            if not sameTeam then
                local c = pl.Character
                local h = c and c:FindFirstChild("HumanoidRootPart")
                local hum = c and c:FindFirstChildOfClass("Humanoid")
                if h and hum and hum.Health > 0 then
                    local d = (h.Position - mh.Position).Magnitude
                    if not bestDist or d < bestDist then best, bestDist = h, d end
                end
            end
        end
    end
    return best
end

local gOrbit = Tabs.HVH:AddLeftGroupbox("Orbit")
gOrbit:AddToggle("OrbitEnabled", { Text = "Enable orbit", Default = false })
    :AddKeyPicker("OrbitKey", { Default = "G", Mode = "Toggle", SyncToggleState = true, Text = "Orbit" })
gOrbit:AddToggle("OrbitTeamCheck", { Text = "Team check", Default = true })
gOrbit:AddDropdown("OrbitMethod", { Text = "Method", Values = { "Circle", "Roundy" }, Default = "Circle",
    Tooltip = "Circle: snap to enemy, ring around them. Roundy: up above enemy, 2-stud vertical sway." })
gOrbit:AddSlider("OrbitSpeed", { Text = "Orbit speed", Default = 720, Min = 0, Max = 3600, Rounding = 0, Suffix = " deg/s" })
gOrbit:AddSlider("OrbitRadius", { Text = "Radius", Default = 4, Min = 0, Max = 40, Rounding = 1, Suffix = " st" })

local gVoid = Tabs.HVH:AddRightGroupbox("Void")
gVoid:AddToggle("VoidEnabled", { Text = "Enable void", Default = false })
    :AddKeyPicker("VoidKey", { Default = "V", Mode = "Toggle", SyncToggleState = true, Text = "Void" })
gVoid:AddDropdown("VoidMethod", { Text = "Method", Values = { "Circle", "Counter", "Extreme", "Custom" }, Default = "Circle",
    Tooltip = "Circle/Counter/Extreme use the preset constants. Custom uses the sliders below." })
gVoid:AddSlider("VoidDepth",  { Text = "Custom depth", Default = -5000, Min = -1000000000, Max = 0, Rounding = 0, Suffix = " st" })
gVoid:AddSlider("VoidSway",   { Text = "Custom sway",  Default = 50, Min = 0, Max = 1000000, Rounding = 0, Suffix = " st" })
gVoid:AddSlider("VoidSpeed",  { Text = "Custom speed", Default = 720, Min = 0, Max = 1000000, Rounding = 0, Suffix = " deg/s" })

-- preset constants, exactly as requested (clamped only when written to a CFrame)
local VOID_PRESETS = {
    Circle  = { depth = -999999999999,  sway = 99999999999,  speed = 2928282828298282, mode = "circle" },
    Counter = { depth = -88888877788,   sway = 88888877788,  speed = 1e7,              mode = "counter" },
    Extreme = { depth = -2.928282828288e63, sway = 2.928282828288e63, speed = math.huge, mode = "circle" },
}

local orbitAngle, voidAngle = 0, 0
local voidActive, voidSavedCF = false, nil

local function orbitStep(dt)
    local _, hrp = myParts()
    if not hrp then return end
    local enemy = nearestEnemy()
    if not enemy then return end
    local center = enemy.Position
    local speed = Options.OrbitSpeed.Value
    local r = Options.OrbitRadius.Value
    orbitAngle = stepAngle(orbitAngle, speed, dt)
    local cosv, sinv = math.cos(orbitAngle), math.sin(orbitAngle)
    local pos
    if Options.OrbitMethod.Value == "Roundy" then
        -- teleport up above the enemy, 2-stud vertical sway, circle at selected speed
        local sway = math.sin(orbitAngle * 2) * 2
        pos = center + Vector3.new(cosv * r, 3 + sway, sinv * r)
    else -- Circle
        pos = center + Vector3.new(cosv * r, 0, sinv * r)
    end
    hrp.CFrame = CFrame.lookAt(safeVec(pos.X, pos.Y, pos.Z), center)
    hrp.AssemblyLinearVelocity = Vector3.zero
end

local function voidStep(dt)
    local _, hrp = myParts()
    if not hrp then return end
    local method = Options.VoidMethod.Value
    local depth, sway, speed, mode
    if method == "Custom" then
        depth, sway, speed, mode = Options.VoidDepth.Value, Options.VoidSway.Value, Options.VoidSpeed.Value, "circle"
    else
        local p = VOID_PRESETS[method] or VOID_PRESETS.Circle
        depth, sway, speed, mode = p.depth, p.sway, p.speed, p.mode
    end
    local base = hrp.Position
    voidAngle = stepAngle(voidAngle, speed, dt)
    local pos
    if mode == "counter" then
        -- up/down oscillation of amplitude = sway around depth
        pos = Vector3.new(base.X, depth + math.sin(voidAngle) * sway, base.Z)
    else
        local cosv, sinv = math.cos(voidAngle), math.sin(voidAngle)
        pos = Vector3.new(base.X + cosv * sway, depth + math.sin(voidAngle * 2) * sway, base.Z + sinv * sway)
    end
    hrp.CFrame = CFrame.new(safeVec(pos.X, pos.Y, pos.Z))
    hrp.AssemblyLinearVelocity = Vector3.zero
end

Library:GiveSignal(RunService.Heartbeat:Connect(function(dt)
    local ok, err = pcall(function()
        if Toggles.VoidEnabled.Value then
            if not voidActive then
                voidActive = true
                local _, hrp = myParts()
                voidSavedCF = hrp and hrp.CFrame or nil
            end
            voidStep(dt)
        else
            if voidActive then
                voidActive = false
                local _, hrp = myParts()
                if hrp and voidSavedCF then hrp.CFrame = voidSavedCF end
            end
            if Toggles.OrbitEnabled.Value then orbitStep(dt) end
        end
    end)
    if not ok then warn("antiware.femy HVH: " .. tostring(err)) end
end))
Library:OnUnload(function()
    if voidActive then
        local _, hrp = myParts()
        if hrp and voidSavedCF then pcall(function() hrp.CFrame = voidSavedCF end) end
    end
end)

------------------------------------------------------------------ "Toggle UI" button on PC (same look as the fork's mobile one)
if not IS_MOBILE then
    local Outer = Library:Create("Frame", {
        BorderColor3 = Color3.new(0, 0, 0),
        Position = UDim2.new(0.008, 0, 0.018, 0),
        Size = UDim2.new(0, 77, 0, 30),
        ZIndex = 200,
        Parent = Library.ScreenGui,
    })
    local Inner = Library:Create("Frame", {
        BackgroundColor3 = Library.MainColor,
        BorderColor3 = Library.AccentColor,
        BorderMode = Enum.BorderMode.Inset,
        Size = UDim2.new(1, 0, 1, 0),
        ZIndex = 201,
        Parent = Outer,
    })
    Library:AddToRegistry(Inner, { BorderColor3 = "AccentColor" })
    local InnerFrame = Library:Create("Frame", {
        BackgroundColor3 = Color3.new(1, 1, 1),
        BorderSizePixel = 0,
        Position = UDim2.new(0, 1, 0, 1),
        Size = UDim2.new(1, -2, 1, -2),
        ZIndex = 202,
        Parent = Inner,
    })
    local Gradient = Library:Create("UIGradient", {
        Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, Library:GetDarkerColor(Library.MainColor)),
            ColorSequenceKeypoint.new(1, Library.MainColor),
        }),
        Rotation = -90,
        Parent = InnerFrame,
    })
    Library:AddToRegistry(Gradient, {
        Color = function()
            return ColorSequence.new({
                ColorSequenceKeypoint.new(0, Library:GetDarkerColor(Library.MainColor)),
                ColorSequenceKeypoint.new(1, Library.MainColor),
            })
        end,
    })
    local Button = Library:Create("TextButton", {
        BackgroundTransparency = 1,
        Position = UDim2.new(0, 5, 0, 0),
        Size = UDim2.new(1, -4, 1, 0),
        Font = Library.Font,
        Text = "Toggle UI",
        TextColor3 = Library.FontColor,
        TextSize = 14,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 203,
        Parent = InnerFrame,
    })
    Library:AddToRegistry(Button, { TextColor3 = "FontColor" })
    if Library.MakeDraggableUsingParent then pcall(Library.MakeDraggableUsingParent, Library, Button, Outer) end
    Button.MouseButton1Down:Connect(function() task.spawn(Library.Toggle) end)
end

------------------------------------------------------------------ press animations (tabs + Toggle UI)
local TweenService = game:GetService("TweenService")
local function isPress(input)
    return input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
end
local function flash(textObj, scaleObj)
    TweenService:Create(textObj, TweenInfo.new(0.08), { TextColor3 = Library.AccentColor }):Play()
    task.delay(0.12, function()
        TweenService:Create(textObj, TweenInfo.new(0.3, Enum.EasingStyle.Quart), { TextColor3 = Library.FontColor }):Play()
    end)
    if scaleObj then
        local scale = scaleObj:FindFirstChild("AwPressScale") or Instance.new("UIScale")
        scale.Name = "AwPressScale"
        scale.Parent = scaleObj
        scale.Scale = 0.9
        TweenService:Create(scale, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
    end
end
task.defer(function()
    local gui = Library.ScreenGui
    if not gui then return end
    local tabNames = { Main = true, Combat = true, HVH = true, Settings = true }
    for _, d in ipairs(gui:GetDescendants()) do
        if d:IsA("TextLabel") and tabNames[d.Text] and d.Parent and d.Parent:IsA("Frame") then
            local label = d
            d.Parent.InputBegan:Connect(function(input) if isPress(input) then flash(label, label) end end)
        elseif d:IsA("TextButton") and d.Text == "Toggle UI" then
            local btn = d
            local outer = btn.Parent and btn.Parent.Parent and btn.Parent.Parent.Parent
            btn.InputBegan:Connect(function(input) if isPress(input) then flash(btn, outer) end end)
        end
    end
end)

------------------------------------------------------------------ drag by the title bar (touch + mouse)
do
    local UIS = game:GetService("UserInputService")
    local outer = (Library.Window and Library.Window.Holder) or (Library.ScreenGui and Library.ScreenGui:FindFirstChild("Window"))
    if outer then
        local grip = Instance.new("Frame")
        grip.Name = "AwDragGrip"
        grip.BackgroundTransparency = 1
        grip.Size = UDim2.new(1, 0, 0, 25 * (Library.DPIScale or 1))
        grip.ZIndex = 50
        grip.Active = true
        grip.Parent = outer

        local dragInput, startPos, startFramePos
        grip.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                dragInput, startPos, startFramePos = input, input.Position, outer.Position
                local conn
                conn = input.Changed:Connect(function()
                    if input.UserInputState == Enum.UserInputState.End then
                        dragInput = nil
                        conn:Disconnect()
                    end
                end)
            end
        end)
        Library:GiveSignal(UIS.InputChanged:Connect(function(input)
            if not dragInput then return end
            local okType = input == dragInput or input.UserInputType == Enum.UserInputType.MouseMovement
            if not okType then return end
            local delta = input.Position - startPos
            outer.Position = UDim2.new(startFramePos.X.Scale, startFramePos.X.Offset + delta.X,
                                       startFramePos.Y.Scale, startFramePos.Y.Offset + delta.Y)
        end))
    end
end

------------------------------------------------------------------ SETTINGS tab
local gMenu = Tabs.Settings:AddLeftGroupbox("Menu")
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

Toggles.ShowWatermark:OnChanged(function() Library:SetWatermarkVisibility(Toggles.ShowWatermark.Value) end)
Toggles.ShowKeybinds:OnChanged(function() Library.KeybindFrame.Visible = Toggles.ShowKeybinds.Value end)

------------------------------------------------------------------ unload
local unloading = false
local function Unload()
    if unloading then return end
    unloading = true
    env.AntiwareFemy = nil
    pcall(function() Library:Unload() end)
end
Library:OnUnload(Unload)
env.AntiwareFemy = { Unload = Unload }

Toggles.UnloadScript:OnChanged(function()
    if Toggles.UnloadScript.Value then task.defer(Unload) end
end)

Library:SetWatermark("antiware.femy")
Library.KeybindFrame.Visible = false
pcall(function() SaveManager:LoadAutoloadConfig() end)

Library:Notify("antiware.femy loaded - tap Toggle UI or press RightShift", 5)
