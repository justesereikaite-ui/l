-- FPS menu (LinoriaLib, mainly for PC; fps_menu.lua is the touch UI). Executor needs: writefile/readfile/isfile/makefolder, setfpscap,
-- sethiddenproperty (grass), queue_on_teleport (auto-run after rejoin).

local SCRIPT_URL = "https://raw.githubusercontent.com/justesereikaite-ui/l/chatclaude/dreamy-hopper-sh1srq/linoria_menu.lua"
local FOLDER, CFG = "AdeleFPS", "AdeleFPS/config.json"

local Players     = game:GetService("Players")
local Lighting    = game:GetService("Lighting")
local RunService  = game:GetService("RunService")
local Http        = game:GetService("HttpService")
local Teleport    = game:GetService("TeleportService")
local CoreGui     = game:GetService("CoreGui")
local LP          = Players.LocalPlayer

-- a previous copy is still running: unload it instead of silently exiting
if type(getgenv().AdeleFPSUnload) == "function" then pcall(getgenv().AdeleFPSUnload) end

local queueTp = queue_on_teleport or (syn and syn.queue_on_teleport) or (fluxus and fluxus.queue_on_teleport)
local hiddenSet = sethiddenproperty or set_hidden_property

---------------------------------------------------------------- settings
local Settings = {
    FpsUnlock = false, FpsCap = 240,
    NoGrass = false, GraySky = false,
    Stretch = false, StretchY = 0.65,
    NoTextures = false,
}

local function loadSettings()
    if not (isfile and isfile(CFG)) then return false end
    local ok, data = pcall(function() return Http:JSONDecode(readfile(CFG)) end)
    if not ok or type(data) ~= "table" then return false end
    for k, v in pairs(data) do
        if Settings[k] ~= nil and type(v) == type(Settings[k]) then Settings[k] = v end
    end
    return true
end

local function saveSettings()
    if not writefile then return false end
    if makefolder and not (isfolder and isfolder(FOLDER)) then pcall(makefolder, FOLDER) end
    return pcall(writefile, CFG, Http:JSONEncode(Settings))
end

---------------------------------------------------------------- features
local function applyFps()
    if not setfpscap then return end
    setfpscap(Settings.FpsUnlock and Settings.FpsCap or 60)
end

local function applyGrass()
    local terrain = workspace:FindFirstChildOfClass("Terrain")
    if terrain and hiddenSet then pcall(hiddenSet, terrain, "Decoration", not Settings.NoGrass) end
end

-- gray sky: remove sky/clouds, flat gray atmosphere + fog
local skyBackup, skyAtmo = {}, nil
local savedLighting
local function applyGraySky()
    if Settings.GraySky then
        if not savedLighting then
            savedLighting = { Ambient = Lighting.Ambient, OutdoorAmbient = Lighting.OutdoorAmbient,
                FogColor = Lighting.FogColor, FogEnd = Lighting.FogEnd, FogStart = Lighting.FogStart }
        end
        for _, o in ipairs(Lighting:GetChildren()) do
            if o:IsA("Sky") or o:IsA("Atmosphere") then table.insert(skyBackup, o); o.Parent = nil end
        end
        local clouds = workspace.Terrain:FindFirstChildOfClass("Clouds")
        if clouds then table.insert(skyBackup, {clouds, workspace.Terrain}); clouds.Parent = nil end
        if not skyAtmo then
            skyAtmo = Instance.new("Atmosphere")
            skyAtmo.Density, skyAtmo.Offset, skyAtmo.Haze, skyAtmo.Glare = 0.35, 0, 0, 0
            skyAtmo.Color, skyAtmo.Decay = Color3.fromRGB(128, 128, 128), Color3.fromRGB(128, 128, 128)
        end
        skyAtmo.Parent = Lighting
        Lighting.FogColor = Color3.fromRGB(128, 128, 128)
        Lighting.Ambient = Color3.fromRGB(128, 128, 128)
        Lighting.OutdoorAmbient = Color3.fromRGB(128, 128, 128)
    else
        if skyAtmo then skyAtmo.Parent = nil end
        for _, o in ipairs(skyBackup) do
            if typeof(o) == "table" then o[1].Parent = o[2] else o.Parent = Lighting end
        end
        table.clear(skyBackup)
        if savedLighting then
            for k, v in pairs(savedLighting) do Lighting[k] = v end
            savedLighting = nil
        end
    end
end

-- no textures: parts -> SmoothPlastic, hide decals/textures/surface appearances
local texBackup = setmetatable({}, { __mode = "k" })
local texConn
local function stripOne(o)
    if texBackup[o] then return end
    if o:IsA("BasePart") then
        texBackup[o] = { "Material", o.Material }
        o.Material = Enum.Material.SmoothPlastic
        if o:IsA("MeshPart") then pcall(function() texBackup[o][3] = o.TextureID; o.TextureID = "" end) end
    elseif o:IsA("Decal") or o:IsA("Texture") then
        texBackup[o] = { "Transparency", o.Transparency }
        o.Transparency = 1
    elseif o:IsA("SurfaceAppearance") then
        texBackup[o] = { "Parent", o.Parent }
        o.Parent = nil
    end
end
local function applyNoTextures()
    if Settings.NoTextures then
        for _, o in ipairs(workspace:GetDescendants()) do stripOne(o) end
        if not texConn then
            texConn = workspace.DescendantAdded:Connect(function(o) task.defer(stripOne, o) end)
        end
    else
        if texConn then texConn:Disconnect(); texConn = nil end
        for o, b in pairs(texBackup) do
            pcall(function()
                o[b[1]] = b[2]
                if b[3] then o.TextureID = b[3] end
            end)
        end
        table.clear(texBackup)
    end
end

-- stretched resolution: squash camera vertical axis every frame
local STRETCH_BIND = "AdeleStretch"
local function applyStretch()
    pcall(RunService.UnbindFromRenderStep, RunService, STRETCH_BIND)
    if not Settings.Stretch then return end
    RunService:BindToRenderStep(STRETCH_BIND, Enum.RenderPriority.Camera.Value + 1, function()
        local cam = workspace.CurrentCamera
        if cam then cam.CFrame = cam.CFrame * CFrame.new(0, 0, 0, 1, 0, 0, 0, Settings.StretchY, 0, 0, 0, 1) end
    end)
end

local function applyAll()
    applyFps(); applyGrass(); applyGraySky(); applyNoTextures(); applyStretch()
end

local function rejoin()
    if queueTp then queueTp(('loadstring(game:HttpGet("%s"))()'):format(SCRIPT_URL)) end
    if #Players:GetPlayers() <= 1 then
        Teleport:Teleport(game.PlaceId, LP)
    else
        Teleport:TeleportToPlaceInstance(game.PlaceId, game.JobId, LP)
    end
end

---------------------------------------------------------------- UI
-- Linoria only reacts to MouseButton1, so taps on mobile do nothing.
-- Patch its source so Touch counts as a click and a held finger counts as a held mouse button.
local UIS = game:GetService("UserInputService")
local touchCount = 0
getgenv().AdeleTouchHeld = false
local touchConns = {
    UIS.TouchStarted:Connect(function() touchCount += 1; getgenv().AdeleTouchHeld = true end),
    UIS.TouchEnded:Connect(function()
        touchCount = math.max(touchCount - 1, 0)
        getgenv().AdeleTouchHeld = touchCount > 0
    end),
}

local libSrc = game:HttpGet("https://raw.githubusercontent.com/violin-suzutsuki/LinoriaLib/main/Library.lua")
local n1, n2, n3
libSrc, n1 = libSrc:gsub("Input%.UserInputType == Enum%.UserInputType%.MouseButton1",
    "(Input.UserInputType == Enum.UserInputType.MouseButton1 or Input.UserInputType == Enum.UserInputType.Touch)")
libSrc, n2 = libSrc:gsub("Input%.UserInputType ~= Enum%.UserInputType%.MouseButton1",
    "(Input.UserInputType ~= Enum.UserInputType.MouseButton1 and Input.UserInputType ~= Enum.UserInputType.Touch)")
libSrc, n3 = libSrc:gsub("InputService:IsMouseButtonPressed%(Enum%.UserInputType%.MouseButton1%)",
    "(InputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) or getgenv().AdeleTouchHeld)")
local Library = loadstring(libSrc)()
local Options, Toggles = getgenv().Options, getgenv().Toggles

-- red theme
local RED       = Color3.fromRGB(220, 30, 45)
local RED_DARK  = Color3.fromRGB(120, 12, 20)
local BG        = Color3.fromRGB(14, 14, 16)
local MAIN      = Color3.fromRGB(22, 22, 26)
local OUTLINE   = Color3.fromRGB(48, 20, 24)
local TEXT      = Color3.fromRGB(240, 240, 240)
Library.FontColor       = TEXT
Library.MainColor       = MAIN
Library.BackgroundColor = BG
Library.AccentColor     = RED
Library.OutlineColor    = OUTLINE
Library.AccentColorDark = Library:GetDarkerColor(RED)
Library:UpdateColorsUsingRegistry()

-- 2x bigger window, clamped so it always fits the screen
local vp = (workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize) or Vector2.new(1280, 720)
local winW = math.floor(math.min(840, vp.X - 40))
local winH = math.floor(math.min(680, vp.Y - 40))

local Window = Library:CreateWindow({
    Title = "FPS Menu  |  Performance & Visuals", Center = true, AutoShow = false,
    Size = UDim2.fromOffset(winW, winH), TabPadding = 10, MenuFadeTime = 0.15,
})
local Tab = Window:AddTab("FPS")
local MenuTab = Window:AddTab("Menu")

loadSettings()

-- FPS tab ------------------------------------------------------------
local Perf = Tab:AddLeftGroupbox("Performance")
Perf:AddToggle("FpsUnlock", { Text = "FPS Unlocker", Default = Settings.FpsUnlock,
    Tooltip = "Raises the frame cap to the value below",
    Callback = function(v) Settings.FpsUnlock = v; applyFps() end })
Perf:AddSlider("FpsCap", { Text = "FPS Cap", Default = Settings.FpsCap, Min = 30, Max = 999, Rounding = 0, Suffix = " fps",
    Callback = function(v) Settings.FpsCap = v; applyFps() end })
Perf:AddDivider()
Perf:AddButton("60", function() Options.FpsCap:SetValue(60) end)
    :AddButton("144", function() Options.FpsCap:SetValue(144) end)
Perf:AddButton("240", function() Options.FpsCap:SetValue(240) end)
    :AddButton("Max", function() Options.FpsCap:SetValue(999) end)

local Render = Tab:AddLeftGroupbox("Rendering")
Render:AddToggle("NoGrass", { Text = "Grass Remover", Default = Settings.NoGrass,
    Tooltip = "Turns off terrain grass decoration",
    Callback = function(v) Settings.NoGrass = v; applyGrass() end })
Render:AddToggle("NoTextures", { Text = "No Textures", Default = Settings.NoTextures,
    Tooltip = "SmoothPlastic parts, hides decals and textures",
    Callback = function(v) Settings.NoTextures = v; applyNoTextures() end })

local Vis = Tab:AddRightGroupbox("Visuals")
Vis:AddToggle("GraySky", { Text = "Gray Sky", Default = Settings.GraySky,
    Tooltip = "Removes skybox and clouds, flat gray sky",
    Callback = function(v) Settings.GraySky = v; applyGraySky() end })
Vis:AddDivider()
Vis:AddToggle("Stretch", { Text = "Stretch Axis", Default = Settings.Stretch,
    Tooltip = "Stretched resolution",
    Callback = function(v) Settings.Stretch = v; applyStretch() end })
Vis:AddSlider("StretchY", { Text = "Stretch Amount", Default = Settings.StretchY, Min = 0.3, Max = 1, Rounding = 2,
    Callback = function(v) Settings.StretchY = v end })
Vis:AddButton("4:3 preset", function() Options.StretchY:SetValue(0.75) end)
    :AddButton("Reset", function() Options.StretchY:SetValue(1) end)

local Cfg = Tab:AddRightGroupbox("Config")
local statusLabel = Cfg:AddLabel(isfile and isfile(CFG) and "Saved config loaded" or "No saved config yet", true)
Cfg:AddButton("Save Settings", function()
    local ok = saveSettings()
    statusLabel:SetText(ok and ("Saved at " .. os.date("%H:%M:%S")) or "Save failed (no writefile)")
    Library:Notify(ok and "Settings saved" or "Save failed", 3)
end)
Cfg:AddButton("Rejoin Roblox", function()
    saveSettings(); Library:Notify("Rejoining...", 3); rejoin()
end)

-- Menu tab -----------------------------------------------------------
local MenuBox = MenuTab:AddLeftGroupbox("Menu")
MenuBox:AddLabel("Menu keybind"):AddKeyPicker("MenuKeybind", { Default = "RightShift", NoUI = true, Text = "Menu keybind" })
Library.ToggleKeybind = Options.MenuKeybind
MenuBox:AddToggle("ShowWatermark", { Text = "FPS Watermark", Default = true,
    Callback = function(v) Library:SetWatermarkVisibility(v) end })
MenuBox:AddButton("Unload", function() Library:Unload() end)

local ColorBox = MenuTab:AddRightGroupbox("Accent")
ColorBox:AddLabel("Accent color"):AddColorPicker("AccentPick", { Default = RED, Title = "Accent color",
    Callback = function(c)
        Library.AccentColor = c
        Library.AccentColorDark = Library:GetDarkerColor(c)
        Library:UpdateColorsUsingRegistry()
    end })

-- live FPS watermark
Library:SetWatermarkVisibility(true)
Library:SetWatermark("FPS Menu  |  -- fps")
local fpsLabel
local frames, last = 0, os.clock()
local wmConn = RunService.RenderStepped:Connect(function()
    frames += 1
    local now = os.clock()
    if now - last >= 0.5 then
        local fps = math.floor(frames / (now - last) + 0.5)
        local okPing, ping = pcall(function() return LP:GetNetworkPing() * 1000 end)
        ping = okPing and math.floor(ping + 0.5) or 0
        Library:SetWatermark(("FPS Menu  |  %d fps  |  %d ms"):format(fps, ping))
        if fpsLabel then fpsLabel.Text = fps .. " FPS" end
        frames, last = 0, now
    end
end)

-- screen buttons -----------------------------------------------------
local TweenService = game:GetService("TweenService")
local gui = Instance.new("ScreenGui")
gui.Name, gui.ResetOnSpawn, gui.ZIndexBehavior = "AdeleFPSButtons", false, Enum.ZIndexBehavior.Sibling
gui.Parent = (gethui and gethui()) or CoreGui

local function mkButton(text, anchor, pos, size, textSize)
    local b = Instance.new("TextButton")
    b.Text, b.AnchorPoint, b.Position, b.Size = text, anchor, pos, size
    b.AutoButtonColor, b.BorderSizePixel = false, 0
    b.BackgroundColor3, b.TextColor3 = MAIN, TEXT
    b.Font, b.TextSize = Enum.Font.GothamBold, textSize or 15
    Instance.new("UICorner", b).CornerRadius = UDim.new(0, 8)
    local stroke = Instance.new("UIStroke", b)
    stroke.ApplyStrokeMode, stroke.Color, stroke.Thickness = Enum.ApplyStrokeMode.Border, RED, 2
    local grad = Instance.new("UIGradient", b)
    grad.Rotation = 90
    grad.Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(170, 170, 170))

    local info = TweenInfo.new(0.12, Enum.EasingStyle.Quad)
    b.MouseEnter:Connect(function()
        TweenService:Create(b, info, { BackgroundColor3 = RED_DARK }):Play()
        TweenService:Create(stroke, info, { Thickness = 3 }):Play()
    end)
    b.MouseLeave:Connect(function()
        TweenService:Create(b, info, { BackgroundColor3 = MAIN }):Play()
        TweenService:Create(stroke, info, { Thickness = 2 }):Play()
    end)
    b.MouseButton1Down:Connect(function() TweenService:Create(b, info, { BackgroundColor3 = RED }):Play() end)
    b.MouseButton1Up:Connect(function() TweenService:Create(b, info, { BackgroundColor3 = RED_DARK }):Play() end)
    b.Parent = gui
    return b
end

local fpsBtn = mkButton("FPS", Vector2.new(0, 0.5), UDim2.new(0, 10, 0.5, 0), UDim2.fromOffset(60, 60), 18)
fpsBtn.MouseButton1Click:Connect(function() Library:Toggle() end)

-- always-visible FPS counter (independent of Linoria), top center
fpsLabel = Instance.new("TextLabel")
fpsLabel.AnchorPoint, fpsLabel.Position, fpsLabel.Size = Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, 6), UDim2.fromOffset(110, 26)
fpsLabel.BackgroundColor3, fpsLabel.BackgroundTransparency = BG, 0.15
fpsLabel.TextColor3, fpsLabel.Font, fpsLabel.TextSize = RED, Enum.Font.GothamBold, 16
fpsLabel.Text = "-- FPS"
Instance.new("UICorner", fpsLabel).CornerRadius = UDim.new(0, 6)
local fpsStroke = Instance.new("UIStroke", fpsLabel)
fpsStroke.Color, fpsStroke.Thickness = RED, 1.5
fpsLabel.Parent = gui

local saveBtn = mkButton("Save Settings", Vector2.new(1, 1), UDim2.new(1, -12, 1, -58), UDim2.fromOffset(150, 38))
saveBtn.MouseButton1Click:Connect(function()
    local ok = saveSettings()
    statusLabel:SetText(ok and ("Saved at " .. os.date("%H:%M:%S")) or "Save failed (no writefile)")
    Library:Notify(ok and "Settings saved" or "Save failed (no writefile)", 3)
end)

local rejoinBtn = mkButton("Rejoin Roblox", Vector2.new(1, 1), UDim2.new(1, -12, 1, -12), UDim2.fromOffset(150, 38))
rejoinBtn.MouseButton1Click:Connect(function()
    saveSettings()
    Library:Notify("Rejoining...", 3)
    rejoin()
end)

Library:OnUnload(function()
    Settings.NoTextures, Settings.GraySky, Settings.Stretch, Settings.NoGrass, Settings.FpsUnlock = false, false, false, false, false
    applyAll()
    wmConn:Disconnect()
    for _, c in ipairs(touchConns) do c:Disconnect() end
    gui:Destroy()
    getgenv().AdeleFPSUnload = nil
end)
getgenv().AdeleFPSUnload = function() Library:Unload() end

-- tell the user which features their executor can't run
local missing = {}
if not setfpscap then table.insert(missing, "setfpscap (FPS Unlocker)") end
if not hiddenSet then table.insert(missing, "sethiddenproperty (Grass Remover)") end
if not writefile then table.insert(missing, "writefile (Save Settings)") end
if not queueTp then table.insert(missing, "queue_on_teleport (auto-run on rejoin)") end
if #missing > 0 then Library:Notify("Executor is missing: " .. table.concat(missing, ", "), 10) end
if n1 + n2 + n3 == 0 then Library:Notify("Touch patch did not apply (Linoria changed)", 10) end

applyAll()
