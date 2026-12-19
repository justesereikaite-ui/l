-- FPS menu (LinoriaLib). Executor needs: writefile/readfile/isfile/makefolder, setfpscap,
-- sethiddenproperty (grass), queue_on_teleport (auto-run after rejoin).

local SCRIPT_URL = "https://raw.githubusercontent.com/justesereikaite-ui/l/claude/happy-thompson-qpjdlp/fps_menu.lua"
local FOLDER, CFG = "AdeleFPS", "AdeleFPS/config.json"

local Players     = game:GetService("Players")
local Lighting    = game:GetService("Lighting")
local RunService  = game:GetService("RunService")
local Http        = game:GetService("HttpService")
local Teleport    = game:GetService("TeleportService")
local CoreGui     = game:GetService("CoreGui")
local LP          = Players.LocalPlayer

if getgenv().AdeleFPSLoaded then return end
getgenv().AdeleFPSLoaded = true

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
local Library = loadstring(game:HttpGet("https://raw.githubusercontent.com/violin-suzutsuki/LinoriaLib/main/Library.lua"))()

local Window = Library:CreateWindow({
    Title = "FPS Menu", Center = true, AutoShow = false,
    Size = UDim2.fromOffset(420, 300), TabPadding = 6, MenuFadeTime = 0.15,
})
local Tab = Window:AddTab("FPS")
local L = Tab:AddLeftGroupbox("Performance")
local R = Tab:AddRightGroupbox("Visuals")

loadSettings()

L:AddToggle("FpsUnlock", { Text = "FPS Unlocker", Default = Settings.FpsUnlock,
    Callback = function(v) Settings.FpsUnlock = v; applyFps() end })
L:AddSlider("FpsCap", { Text = "FPS Cap", Default = Settings.FpsCap, Min = 30, Max = 999, Rounding = 0,
    Callback = function(v) Settings.FpsCap = v; applyFps() end })
L:AddToggle("NoGrass", { Text = "Grass Remover", Default = Settings.NoGrass,
    Callback = function(v) Settings.NoGrass = v; applyGrass() end })
L:AddToggle("NoTextures", { Text = "No Textures", Default = Settings.NoTextures,
    Callback = function(v) Settings.NoTextures = v; applyNoTextures() end })

R:AddToggle("GraySky", { Text = "Gray Sky", Default = Settings.GraySky,
    Callback = function(v) Settings.GraySky = v; applyGraySky() end })
R:AddToggle("Stretch", { Text = "Stretch Axis", Default = Settings.Stretch,
    Callback = function(v) Settings.Stretch = v; applyStretch() end })
R:AddSlider("StretchY", { Text = "Stretch Amount", Default = Settings.StretchY, Min = 0.3, Max = 1, Rounding = 2,
    Callback = function(v) Settings.StretchY = v end })

-- screen buttons
local gui = Instance.new("ScreenGui")
gui.Name, gui.ResetOnSpawn, gui.ZIndexBehavior = "AdeleFPSButtons", false, Enum.ZIndexBehavior.Sibling
gui.Parent = (gethui and gethui()) or CoreGui

local function mkButton(text, anchor, pos, size)
    local b = Instance.new("TextButton")
    b.Text, b.AnchorPoint, b.Position, b.Size = text, anchor, pos, size
    b.BackgroundColor3, b.TextColor3 = Color3.fromRGB(28, 28, 28), Color3.new(1, 1, 1)
    b.BorderColor3, b.Font, b.TextSize = Color3.fromRGB(0, 85, 255), Enum.Font.Code, 14
    b.Parent = gui
    return b
end

local fpsBtn = mkButton("FPS", Vector2.new(0, 0.5), UDim2.new(0, 8, 0.5, 0), UDim2.fromOffset(46, 46))
fpsBtn.MouseButton1Click:Connect(function() Library:Toggle() end)

local saveBtn = mkButton("Save Settings", Vector2.new(1, 1), UDim2.new(1, -8, 1, -44), UDim2.fromOffset(120, 30))
saveBtn.MouseButton1Click:Connect(function()
    local ok = saveSettings()
    Library:Notify(ok and "Settings saved" or "Save failed (no writefile)", 3)
end)

local rejoinBtn = mkButton("Rejoin Roblox", Vector2.new(1, 1), UDim2.new(1, -8, 1, -8), UDim2.fromOffset(120, 30))
rejoinBtn.MouseButton1Click:Connect(function()
    saveSettings()
    Library:Notify("Rejoining...", 3)
    rejoin()
end)

Library:OnUnload(function()
    Settings.NoTextures, Settings.GraySky, Settings.Stretch, Settings.NoGrass, Settings.FpsUnlock = false, false, false, false, false
    applyAll()
    gui:Destroy()
    getgenv().AdeleFPSLoaded = nil
end)

applyAll()
