--[[
    RedMenu.lua — Roblox executor script
    Draggable image button (starts top-left); clicking it toggles a Linoria window.
    Tabs: Main, Combat, Visuals, Settings. Red theme.

    Needs executor functions: loadstring, game:HttpGet. Optional: gethui, writefile/readfile/isfile/getcustomasset
    (only for the button image; without them the button falls back to a plain red square with text).
]]

local Config = {
    -- Linoria sources (violin-suzutsuki/LinoriaLib, branch "main"). Not fetched from this sandbox, so unverified here.
    LibraryUrl = "https://raw.githubusercontent.com/violin-suzutsuki/LinoriaLib/main/",

    -- Button image. Set ImageUrl to a direct link to assets/button.jpg (e.g. its raw GitHub URL once pushed).
    -- nil = unset. Alternatively drop button.jpg into your executor's workspace folder; it is used if present.
    ImageUrl  = "https://raw.githubusercontent.com/justesereikaite-ui/l/claude/bold-rubin-qitpyk/assets/button.jpg",
    ImageFile = "RedMenu_button.jpg",

    ButtonSize     = 56,
    ButtonPosition = UDim2.fromOffset(10, 10), -- below Roblox's own top bar (inset respected)
    WindowTitle    = "Red Menu",
    MenuKeybind    = "RightShift",
}

local Players          = game:GetService("Players")
local RunService       = game:GetService("RunService")
local CoreGui          = game:GetService("CoreGui")
local LocalPlayer      = Players.LocalPlayer

if getgenv then
    local env = getgenv()
    if env.__RedMenuUnload then pcall(env.__RedMenuUnload) end
end

local function fetch(path)
    local ok, src = pcall(function() return game:HttpGet(Config.LibraryUrl .. path) end)
    assert(ok and type(src) == "string" and #src > 0, "RedMenu: failed to download " .. path)
    local chunk, err = loadstring(src)
    assert(chunk, "RedMenu: failed to compile " .. path .. ": " .. tostring(err))
    return chunk()
end

local Library      = fetch("Library.lua")
local ThemeManager = fetch("addons/ThemeManager.lua")
local SaveManager  = fetch("addons/SaveManager.lua")
local Options = Library.Options or getgenv().Options
local Toggles = Library.Toggles or getgenv().Toggles

---------------------------------------------------------------- red theme
local RedTheme = {
    FontColor       = Color3.fromRGB(255, 255, 255),
    MainColor       = Color3.fromRGB(28, 12, 12),
    BackgroundColor = Color3.fromRGB(18, 8, 8),
    AccentColor     = Color3.fromRGB(220, 30, 30),
    OutlineColor    = Color3.fromRGB(70, 20, 20),
}

local function applyRedTheme()
    for name, color in pairs(RedTheme) do Library[name] = color end
    Library.AccentColorDark = Library:GetDarkerColor(Library.AccentColor)
    Library:UpdateColorsUsingRegistry()
end

---------------------------------------------------------------- window + tabs
local Window = Library:CreateWindow({
    Title = Config.WindowTitle,
    Center = true,
    Size = UDim2.fromOffset(420, 340),
    AutoShow = false,
    TabPadding = 8,
    MenuFadeTime = 0.2,
})

local Tabs = {
    Main     = Window:AddTab("Main"),
    Combat   = Window:AddTab("Combat"),
    Visuals  = Window:AddTab("Visuals"),
    Settings = Window:AddTab("Settings"),
}

-- Main: nothing wired yet
local MainInfo = Tabs.Main:AddLeftGroupbox("Main")
MainInfo:AddLabel("No main features are wired yet.", true)

-- Combat: no game-specific logic exists yet (nothing measured for any game), so the tab is intentionally empty.
local CombatInfo = Tabs.Combat:AddLeftGroupbox("Combat")
CombatInfo:AddLabel("No combat features are wired yet.\nTell me the game and the feature.", true)

-- Visuals: camera field of view
local Camera = Tabs.Visuals:AddLeftGroupbox("Camera")
local defaultFov
Camera:AddToggle("FovOn", { Text = "Custom FOV", Default = false })
Camera:AddSlider("Fov", { Text = "Field of view", Default = 70, Min = 30, Max = 120, Rounding = 0 })

local fovConn = RunService.RenderStepped:Connect(function()
    local cam = workspace.CurrentCamera
    if not cam then return end
    if Toggles.FovOn.Value then
        defaultFov = defaultFov or cam.FieldOfView
        cam.FieldOfView = Options.Fov.Value
    elseif defaultFov then
        cam.FieldOfView, defaultFov = defaultFov, nil
    end
end)

-- Settings: menu keybind, unload, theme and config managers
local MenuGroup = Tabs.Settings:AddLeftGroupbox("Menu")
MenuGroup:AddButton("Unload", function() Library:Unload() end)
MenuGroup:AddLabel("Menu bind"):AddKeyPicker("MenuKeybind", { Default = Config.MenuKeybind, NoUI = true, Text = "Menu keybind" })
Library.ToggleKeybind = Options.MenuKeybind

ThemeManager:SetLibrary(Library)
SaveManager:SetLibrary(Library)
SaveManager:IgnoreThemeSettings()
SaveManager:SetIgnoreIndexes({ "MenuKeybind" })
ThemeManager:SetFolder("RedMenu")
SaveManager:SetFolder("RedMenu/configs")
SaveManager:BuildConfigSection(Tabs.Settings)
ThemeManager:ApplyToTab(Tabs.Settings)

applyRedTheme() -- after ThemeManager so its default theme does not override red

---------------------------------------------------------------- top-left button (fixed, not draggable)
local function resolveImage()
    if not (writefile and isfile and getcustomasset) then return nil end
    if not isfile(Config.ImageFile) and Config.ImageUrl then
        local ok, data = pcall(function() return game:HttpGet(Config.ImageUrl) end)
        if ok and type(data) == "string" and #data > 0 then pcall(writefile, Config.ImageFile, data) end
    end
    if not isfile(Config.ImageFile) then return nil end
    local ok, asset = pcall(getcustomasset, Config.ImageFile)
    return ok and asset or nil
end

local gui = Instance.new("ScreenGui")
gui.Name = "RedMenuButton"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
local okParent = pcall(function() gui.Parent = (gethui and gethui()) or CoreGui end)
if not okParent then gui.Parent = LocalPlayer:WaitForChild("PlayerGui") end
if syn and syn.protect_gui then pcall(syn.protect_gui, gui) end

local button = Instance.new("ImageButton")
button.Name = "Open"
button.Size = UDim2.fromOffset(Config.ButtonSize, Config.ButtonSize)
button.Position = Config.ButtonPosition
button.AnchorPoint = Vector2.zero
button.BackgroundColor3 = RedTheme.AccentColor
button.AutoButtonColor = false
button.Active = true
button.ScaleType = Enum.ScaleType.Crop
button.Parent = gui

local image = resolveImage()
if image then
    button.Image = image
else
    local fallback = Instance.new("TextLabel")
    fallback.Size = UDim2.fromScale(1, 1)
    fallback.BackgroundTransparency = 1
    fallback.Text = "MENU"
    fallback.TextColor3 = Color3.new(1, 1, 1)
    fallback.Font = Enum.Font.GothamBold
    fallback.TextSize = 14
    fallback.Parent = button
end

local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 10)
corner.Parent = button

local stroke = Instance.new("UIStroke")
stroke.Color = RedTheme.AccentColor
stroke.Thickness = 2
stroke.Parent = button

-- drag with mouse/touch; a press that moved less than DragThreshold px counts as a click
local UserInputService = game:GetService("UserInputService")
local DragThreshold = 6
local dragStart, startPos, dragged

button.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragStart, startPos, dragged = input.Position, button.Position, false
    end
end)

local dragConn = UserInputService.InputChanged:Connect(function(input)
    if not dragStart then return end
    if input.UserInputType ~= Enum.UserInputType.MouseMovement and input.UserInputType ~= Enum.UserInputType.Touch then return end
    local delta = input.Position - dragStart
    if dragged or delta.Magnitude >= DragThreshold then
        dragged = true
        button.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
    end
end)

local endConn = UserInputService.InputEnded:Connect(function(input)
    if not dragStart then return end
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        local wasDrag = dragged
        dragStart = nil
        if not wasDrag then Library:Toggle() end
    end
end)

---------------------------------------------------------------- cleanup (single path)
Library:OnUnload(function()
    fovConn:Disconnect()
    dragConn:Disconnect()
    endConn:Disconnect()
    local cam = workspace.CurrentCamera
    if cam and defaultFov then cam.FieldOfView = defaultFov end
    gui:Destroy()
    if getgenv then getgenv().__RedMenuUnload = nil end
end)
if getgenv then getgenv().__RedMenuUnload = function() Library:Unload() end end
