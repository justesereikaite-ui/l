--!nocheck
-- Rivals HvH menu (LinoriaLib). Executor script, client-side.
local Players     = game:GetService("Players")
local RunService  = game:GetService("RunService")
local LocalPlayer = Players.LocalPlayer

-- ===== Config: values exactly as requested =====
local Config = {
    VoidY               = -999877627,
    VoidSwayStuds       = -98288278,      -- left/right amplitude
    VoidSwayInterval    = 0.0001,         -- 0.1 ms requested; real rate is capped at one step per Heartbeat
    UnhittablePos       = 92822387363927272727628, -- used for X, Y and Z
    UnhittableCircle    = 29272828272827282772,    -- circle radius
    OrbitCircle = { Offset = 5, Radius = 5, SpinDegPerSec = 1000, Follow = 1029828282828 },
    OrbitRound  = { Height = 5, Radius = 2, SpinDegPerSec = 1000, Follow = 29282828288282 },
    TpBehind    = { Offset = 5, Follow = 1028282828 },
    TpUnder     = { Offset = 2, Follow = 9999999999 },
    TpUp        = { Offset = 2, Follow = 9999999999 }, -- no speed given for Up; reuses Under's
}

-- ===== Linoria =====
local repo = "https://raw.githubusercontent.com/violin-suzutsuki/LinoriaLib/main/"
-- Linoria only listens for MouseButton1, so taps on phones/tablets never toggle anything.
-- Patch the source so Touch counts as a click before loading it.
local libSrc = game:HttpGet(repo .. "Library.lua")
local MB1   = "Input%.UserInputType == Enum%.UserInputType%.MouseButton1"
local NMB1  = "Input%.UserInputType ~= Enum%.UserInputType%.MouseButton1"
local CLICK = "(Input.UserInputType == Enum.UserInputType.MouseButton1 or Input.UserInputType == Enum.UserInputType.Touch)"
libSrc = libSrc:gsub(NMB1, "not " .. CLICK):gsub(MB1, CLICK)
local Library = loadstring(libSrc)()
local ThemeManager = loadstring(game:HttpGet(repo .. "addons/ThemeManager.lua"))()
local SaveManager  = loadstring(game:HttpGet(repo .. "addons/SaveManager.lua"))()
local Toggles, Options = getgenv().Toggles, getgenv().Options
local UIS          = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")

-- ===== Assets (button image + click sound), cached through the executor's file API =====
local ASSET_URL = "https://raw.githubusercontent.com/justesereikaite-ui/l/claude/loving-einstein-q0y96t/rivals/assets/"
local ASSET_DIR = "RivalsHalloween/assets"
local function loadAsset(name)
    if not (writefile and isfile and getcustomasset) then return nil end
    local ok, id = pcall(function()
        if isfolder and not isfolder("RivalsHalloween") then makefolder("RivalsHalloween") end
        if isfolder and not isfolder(ASSET_DIR) then makefolder(ASSET_DIR) end
        local path = ASSET_DIR .. "/" .. name
        if not isfile(path) then writefile(path, game:HttpGet(ASSET_URL .. name)) end
        return getcustomasset(path)
    end)
    return ok and id or nil
end
local ButtonImage = loadAsset("button.png")
local ClickSound  = loadAsset("click.mp3")

local sfx = Instance.new("Sound")
sfx.Volume = 0.8
if ClickSound then sfx.SoundId = ClickSound end
sfx.Parent = game:GetService("SoundService")
local function playClick()
    if ClickSound then sfx.TimePosition = 0 sfx:Play() end
end

-- Linoria's window drag only follows the mouse; this one also follows a finger.
function Library:MakeDraggable(inst, cutoff)
    inst.Active = true
    local dragInput, startPos, startInputPos
    inst.InputBegan:Connect(function(input)
        local t = input.UserInputType
        if t ~= Enum.UserInputType.MouseButton1 and t ~= Enum.UserInputType.Touch then return end
        local relY = input.Position.Y - inst.AbsolutePosition.Y
        if relY > (cutoff or 40) + 40 then return end -- +40 tolerates the topbar inset
        dragInput, startPos, startInputPos = input, inst.Position, input.Position
        local c; c = input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End then dragInput = nil c:Disconnect() end
        end)
    end)
    UIS.InputChanged:Connect(function(input)
        if not dragInput then return end
        if input ~= dragInput and input.UserInputType ~= Enum.UserInputType.MouseMovement then return end
        local d = input.Position - startInputPos
        inst.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
    end)
end

-- Halloween palette. Registered as a ThemeManager theme too, otherwise its
-- LoadDefault() replaces it with Linoria's blue "Default" theme.
local Halloween = {
    FontColor = "ffe1c8", MainColor = "160e0a", AccentColor = "ff7518",
    BackgroundColor = "0c0806", OutlineColor = "46230f",
}
Library.FontColor       = Color3.fromHex(Halloween.FontColor)
Library.MainColor       = Color3.fromHex(Halloween.MainColor)
Library.BackgroundColor = Color3.fromHex(Halloween.BackgroundColor)
Library.AccentColor     = Color3.fromHex(Halloween.AccentColor)
Library.OutlineColor    = Color3.fromHex(Halloween.OutlineColor)
Library.AccentColorDark = Library:GetDarkerColor(Library.AccentColor)
Library:UpdateColorsUsingRegistry()
ThemeManager.BuiltInThemes["Halloween"] = { 0, Halloween }
ThemeManager.DefaultTheme = "Halloween"

local Window = Library:CreateWindow({
    Title = "Rivals | Halloween", Center = true, AutoShow = true,
    Size = UDim2.fromOffset(440, 360), TabPadding = 4, MenuFadeTime = 0.15,
})
local Tabs = {
    HvH      = Window:AddTab("HvH"),
    Combat   = Window:AddTab("Combat"),
    Settings = Window:AddTab("Settings"),
}

-- ===== Character helpers =====
local function getRoot(plr)
    local char = plr and plr.Character
    local hum  = char and char:FindFirstChildOfClass("Humanoid")
    local root = char and char:FindFirstChild("HumanoidRootPart")
    if hum and root and hum.Health > 0 then return root, hum end
end

-- Team check. Unverified for Rivals: uses Roblox Teams if the match sets them,
-- otherwise TeamColor; if neither differs, everyone else counts as an enemy (1v1 duels).
local function isEnemy(plr)
    if plr == LocalPlayer then return false end
    if LocalPlayer.Team and plr.Team then return plr.Team ~= LocalPlayer.Team end
    if LocalPlayer.Neutral == false and plr.Neutral == false then
        return plr.TeamColor ~= LocalPlayer.TeamColor
    end
    return true
end

local function nearestEnemy()
    local myRoot = getRoot(LocalPlayer)
    if not myRoot then return end
    local best, bestDist
    for _, plr in ipairs(Players:GetPlayers()) do
        if isEnemy(plr) then
            local r = getRoot(plr)
            if r then
                local d = (r.Position - myRoot.Position).Magnitude
                if d == d and (not bestDist or d < bestDist) then best, bestDist = r, d end
            end
        end
    end
    return best
end

-- Move toward goal at `speed` studs/s; huge speeds just snap.
local function moveTo(root, goal, speed, dt)
    local delta = goal.Position - root.Position
    local dist  = delta.Magnitude
    local step  = speed * dt
    local pos   = (dist <= step or dist == 0) and goal.Position or root.Position + delta.Unit * step
    root.CFrame = CFrame.new(pos) * goal.Rotation
    root.AssemblyLinearVelocity  = Vector3.zero
    root.AssemblyAngularVelocity = Vector3.zero
end

local BELLY = CFrame.Angles(math.rad(-90), 0, 0) -- face down

-- ===== Mode state (only one movement mode at a time) =====
local ModeToggles = { "VoidToggle", "UnhittableToggle", "OrbitToggle", "TpToggle" }
local savedCFrame, angle, swayDir, swayClock = nil, 0, 1, 0

local function setExclusive(name, on)
    if on then
        for _, t in ipairs(ModeToggles) do
            if t ~= name and Toggles[t] and Toggles[t].Value then Toggles[t]:SetValue(false) end
        end
        local root = getRoot(LocalPlayer)
        if root and not savedCFrame then savedCFrame = root.CFrame end
        pcall(function() workspace.FallenPartsDestroyHeight = 0/0 end) -- try to stop void kill; may be ignored
    else
        for _, t in ipairs(ModeToggles) do if Toggles[t] and Toggles[t].Value then return end end
        local root, hum = getRoot(LocalPlayer)
        if hum then hum.PlatformStand = false end
        if root and savedCFrame then
            root.CFrame = savedCFrame
            root.AssemblyLinearVelocity = Vector3.zero
        end
        savedCFrame = nil
    end
end

-- ===== UI =====
Tabs.Combat:AddLeftGroupbox("Combat"):AddLabel("Empty: no combat features\nwere requested yet.", true)

local VoidBox = Tabs.HvH:AddLeftGroupbox("Void")
VoidBox:AddToggle("VoidToggle", { Text = "Void", Default = false,
    Tooltip = "TP to Y -999877627, sways left/right 98288278 studs",
    Callback = function(v) playClick() setExclusive("VoidToggle", v) end })
VoidBox:AddLabel("TP deep under the map and\nshake left/right nonstop.", true)
VoidBox:AddDivider()
VoidBox:AddToggle("UnhittableToggle", { Text = "Unhittable Void", Default = false,
    Tooltip = "TP to X=Y=Z 9.28e22, spins in giant circles",
    Callback = function(v) playClick() setExclusive("UnhittableToggle", v) end })
VoidBox:AddLabel("TP super far away (x,y,z same)\nand spin in huge circles.", true)
VoidBox:AddDivider()
VoidBox:AddLabel("Turning a mode off puts you\nback where you started.", true)

local OrbitBox = Tabs.HvH:AddRightGroupbox("Orbit")
OrbitBox:AddDropdown("OrbitMethod", { Text = "Method", Values = { "Circle", "Round" }, Default = 1, Multi = false,
    Tooltip = "Circle = behind enemy 5 studs, Round = above enemy 5 studs" })
OrbitBox:AddToggle("OrbitToggle", { Text = "Orbit", Default = false,
    Tooltip = "Spins around the nearest enemy (not teammates)",
    Callback = function(v) playClick() setExclusive("OrbitToggle", v) end })
OrbitBox:AddLabel("Circle: 5 studs behind enemy,\nspins around them fast.\nRound: 5 studs above enemy,\nspins 2-stud circles.", true)

local TpBox = Tabs.HvH:AddRightGroupbox("Teleport")
TpBox:AddDropdown("TpMethod", { Text = "Method", Values = { "Behind", "Under", "Up" }, Default = 1, Multi = false,
    Tooltip = "Behind = 5 studs behind back, Under/Up = 2 studs, lying on belly" })
TpBox:AddToggle("TpToggle", { Text = "TP", Default = false,
    Tooltip = "Sticks to the nearest enemy (not teammates)",
    Callback = function(v) playClick() setExclusive("TpToggle", v) end })
TpBox:AddLabel("Behind: stick 5 studs behind\nenemy's back.\nUnder: 2 studs under, belly.\nUp: 2 studs above, belly.", true)

local MenuBox = Tabs.Settings:AddLeftGroupbox("Menu")
MenuBox:AddLabel("Menu bind"):AddKeyPicker("MenuKeybind", { Default = "RightShift", NoUI = true, Text = "Menu keybind" })
MenuBox:AddButton("Unload", function() Library:Unload() end)
Library.ToggleKeybind = Options.MenuKeybind

ThemeManager:SetLibrary(Library)
SaveManager:SetLibrary(Library)
SaveManager:IgnoreThemeSettings()
SaveManager:SetIgnoreIndexes({ "MenuKeybind" })
ThemeManager:SetFolder("RivalsHalloween")
SaveManager:SetFolder("RivalsHalloween/configs")
SaveManager:BuildConfigSection(Tabs.Settings)
ThemeManager:ApplyToTab(Tabs.Settings)

-- ===== Open button: right side, draggable, image + click sound =====
local gui = Instance.new("ScreenGui")
gui.Name, gui.ResetOnSpawn, gui.IgnoreGuiInset, gui.DisplayOrder = "RivalsMenuButton", false, true, 999
gui.Parent = (gethui and gethui()) or game:GetService("CoreGui")

local BTN = 64
local btn = Instance.new("ImageButton")
btn.Size, btn.AnchorPoint = UDim2.fromOffset(BTN, BTN), Vector2.new(1, 0.5)
btn.Position = UDim2.new(1, -14, 0.5, 0)
btn.BackgroundColor3 = Color3.new(0, 0, 0)
btn.AutoButtonColor = false
btn.ScaleType = Enum.ScaleType.Fit
btn.Image = ButtonImage or ""
btn.Parent = gui
Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 14)
local stroke = Instance.new("UIStroke", btn)
stroke.Thickness = 2
stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
local scale = Instance.new("UIScale", btn)

if not ButtonImage then -- executor has no getcustomasset: text fallback
    local lbl = Instance.new("TextLabel")
    lbl.Size, lbl.BackgroundTransparency = UDim2.fromScale(1, 1), 1
    lbl.Text, lbl.Font, lbl.TextSize, lbl.TextColor3 = "HvH", Enum.Font.GothamBlack, 20, Color3.new(1, 1, 1)
    lbl.Parent = btn
end

local function tween(obj, t, props)
    TweenService:Create(obj, TweenInfo.new(t, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), props):Play()
end
btn.MouseEnter:Connect(function() tween(scale, 0.15, { Scale = 1.08 }) end)
btn.MouseLeave:Connect(function() tween(scale, 0.15, { Scale = 1 }) end)

-- Tap = open/close menu; drag (> 8 px) = move button, no toggle.
local pressInput, pressPos, btnStart, moved
btn.InputBegan:Connect(function(input)
    local t = input.UserInputType
    if t ~= Enum.UserInputType.MouseButton1 and t ~= Enum.UserInputType.Touch then return end
    pressInput, pressPos, btnStart, moved = input, input.Position, btn.Position, false
    tween(scale, 0.08, { Scale = 0.88 })
    local c; c = input.Changed:Connect(function()
        if input.UserInputState ~= Enum.UserInputState.End then return end
        c:Disconnect()
        pressInput = nil
        tween(scale, 0.25, { Scale = 1 })
        if not moved then
            playClick()
            Library:Toggle()
        end
    end)
end)
UIS.InputChanged:Connect(function(input)
    if not pressInput then return end
    if input ~= pressInput and input.UserInputType ~= Enum.UserInputType.MouseMovement then return end
    local d = input.Position - pressPos
    if not moved and d.Magnitude < 8 then return end
    moved = true
    btn.Position = UDim2.new(btnStart.X.Scale, btnStart.X.Offset + d.X, btnStart.Y.Scale, btnStart.Y.Offset + d.Y)
end)

-- Border follows the menu accent color (change it in Settings > Themes) and pulses.
local pulse = RunService.RenderStepped:Connect(function()
    local a = (math.sin(os.clock() * 3) + 1) / 2
    stroke.Color = Library.AccentColor
    stroke.Transparency = 0.15 + a * 0.45
    stroke.Thickness = 2 + a * 1.5
end)

-- ===== Main loop =====
local conn = RunService.Heartbeat:Connect(function(dt)
    local root, hum = getRoot(LocalPlayer)
    if not root then return end

    if Toggles.VoidToggle.Value then
        swayClock += dt
        if swayClock >= Config.VoidSwayInterval then swayClock, swayDir = 0, -swayDir end
        local base = savedCFrame and savedCFrame.Position or root.Position
        root.CFrame = CFrame.new(base.X + Config.VoidSwayStuds * swayDir, Config.VoidY, base.Z)
        root.AssemblyLinearVelocity = Vector3.zero

    elseif Toggles.UnhittableToggle.Value then
        angle += dt * math.rad(Config.OrbitCircle.SpinDegPerSec)
        local p, r = Config.UnhittablePos, Config.UnhittableCircle
        root.CFrame = CFrame.new(p + math.cos(angle) * r, p, p + math.sin(angle) * r)
        root.AssemblyLinearVelocity = Vector3.zero

    elseif Toggles.OrbitToggle.Value then
        local target = nearestEnemy()
        if not target then return end
        local tc = target.CFrame
        if Options.OrbitMethod.Value == "Circle" then
            local c = Config.OrbitCircle
            angle += dt * math.rad(c.SpinDegPerSec)
            local center = (tc * CFrame.new(0, 0, c.Offset)).Position -- 5 studs behind back
            local pos = center + Vector3.new(math.cos(angle) * c.Radius, 0, math.sin(angle) * c.Radius)
            moveTo(root, CFrame.lookAt(pos, tc.Position), c.Follow, dt)
        else
            local c = Config.OrbitRound
            angle += dt * math.rad(c.SpinDegPerSec)
            local pos = tc.Position + Vector3.new(math.cos(angle) * c.Radius, c.Height, math.sin(angle) * c.Radius)
            moveTo(root, CFrame.lookAt(pos, tc.Position), c.Follow, dt)
        end

    elseif Toggles.TpToggle.Value then
        local target = nearestEnemy()
        if not target then hum.PlatformStand = false return end
        local tc, m = target.CFrame, Options.TpMethod.Value
        if m == "Behind" then
            hum.PlatformStand = false
            moveTo(root, tc * CFrame.new(0, 0, Config.TpBehind.Offset), Config.TpBehind.Follow, dt)
        elseif m == "Under" then
            hum.PlatformStand = true
            moveTo(root, CFrame.new(tc.Position - Vector3.new(0, Config.TpUnder.Offset, 0)) * tc.Rotation * BELLY, Config.TpUnder.Follow, dt)
        else
            hum.PlatformStand = true
            moveTo(root, CFrame.new(tc.Position + Vector3.new(0, Config.TpUp.Offset, 0)) * tc.Rotation * BELLY, Config.TpUp.Follow, dt)
        end
    end
end)

Library:OnUnload(function()
    conn:Disconnect()
    pulse:Disconnect()
    sfx:Destroy()
    for _, t in ipairs(ModeToggles) do if Toggles[t] then Toggles[t].Value = false end end
    setExclusive(nil, false)
    gui:Destroy()
    Library.Unloaded = true
end)
