-- antiware: LinoriaLib menu with a red theme.
-- Open/close: End, or the on-screen "AW" button.
-- Needs game:HttpGet and loadstring. Configs and themes also need the executor file functions.

local LINORIA_COMMIT = "1be38aa599bb1f6a7c28f47e6fc13ade52dd0acd"
local LINORIA = "https://raw.githubusercontent.com/violin-suzutsuki/LinoriaLib/" .. LINORIA_COMMIT .. "/"

local RED_THEME = {
    FontColor = "ffffff", MainColor = "1a1a1a", AccentColor = "e01e2d",
    BackgroundColor = "121212", OutlineColor = "3a1d20",
}

local Players          = game:GetService("Players")
local RunService       = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local CoreGui          = game:GetService("CoreGui")
local LocalPlayer      = Players.LocalPlayer

if type(getgenv().antiwareUnload) == "function" then pcall(getgenv().antiwareUnload) end

---------------------------------------------------------------- touch support
-- Linoria only reacts to MouseButton1, so its source is patched before loading:
-- a touch counts as a click and a held finger counts as a held mouse button.
local touchCount = 0
getgenv().antiwareTouchHeld = false
local touchConns = {
    UserInputService.TouchStarted:Connect(function()
        touchCount += 1
        getgenv().antiwareTouchHeld = true
    end),
    UserInputService.TouchEnded:Connect(function()
        touchCount = math.max(touchCount - 1, 0)
        getgenv().antiwareTouchHeld = touchCount > 0
    end),
}

local function loadLibrary()
    local source = game:HttpGet(LINORIA .. "Library.lua")
    local clicks, notClicks, holds
    source, clicks = source:gsub("Input%.UserInputType == Enum%.UserInputType%.MouseButton1",
        "(Input.UserInputType == Enum.UserInputType.MouseButton1 or Input.UserInputType == Enum.UserInputType.Touch)")
    source, notClicks = source:gsub("Input%.UserInputType ~= Enum%.UserInputType%.MouseButton1",
        "(Input.UserInputType ~= Enum.UserInputType.MouseButton1 and Input.UserInputType ~= Enum.UserInputType.Touch)")
    source, holds = source:gsub("InputService:IsMouseButtonPressed%(Enum%.UserInputType%.MouseButton1%)",
        "(InputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) or getgenv().antiwareTouchHeld)")
    assert(clicks > 0 and notClicks > 0 and holds > 0, "antiware: touch patch did not match Library.lua")
    return loadstring(source)()
end

local Library = loadLibrary()
local Options, Toggles = getgenv().Options, getgenv().Toggles

local function hex(name) return Color3.fromHex(RED_THEME[name]) end
for name in pairs(RED_THEME) do Library[name] = hex(name) end
Library.AccentColorDark = Library:GetDarkerColor(Library.AccentColor)

---------------------------------------------------------------- window
local Window = Library:CreateWindow({
    Title = "antiware",
    Center = true,
    AutoShow = true,
    TabPadding = 8,
    MenuFadeTime = 0.2,
})

local Tabs = {
    Main = Window:AddTab("Main"),
    Settings = Window:AddTab("UI Settings"),
}

-- Example controls: they hold a value in Toggles/Options but drive nothing yet.
local Controls = Tabs.Main:AddLeftGroupbox("Examples")
Controls:AddToggle("ExampleToggle", { Text = "Toggle", Default = true })
    :AddKeyPicker("ExampleKey", { Default = "MB2", Mode = "Hold", Text = "Toggle key" })
Controls:AddToggle("ExampleToggle2", { Text = "Second toggle", Default = false })
Controls:AddSlider("ExampleSlider", { Text = "Slider", Default = 90, Min = 0, Max = 360, Rounding = 0 })
Controls:AddDivider()
Controls:AddButton("Button", function() Library:Notify("antiware: button pressed", 3) end)

local Pickers = Tabs.Main:AddRightGroupbox("Pickers")
Pickers:AddDropdown("ExampleDropdown", { Text = "Dropdown", Values = { "Head", "Torso", "Closest" }, Default = 1 })
Pickers:AddDropdown("ExampleMulti", { Text = "Multi dropdown", Values = { "Box", "Name", "Health", "Distance" }, Multi = true, Default = 1 })
Pickers:AddInput("ExampleInput", { Text = "Text box", Placeholder = "type here" })
Pickers:AddLabel("Color"):AddColorPicker("ExampleColor", { Default = hex("AccentColor"), Title = "Color" })

---------------------------------------------------------------- UI settings
local Menu = Tabs.Settings:AddLeftGroupbox("Menu")
Menu:AddButton("Unload", function() Library:Unload() end)
Menu:AddLabel("Menu key"):AddKeyPicker("MenuKeybind", { Default = "End", NoUI = true, Text = "Menu key" })
Menu:AddToggle("ShowWatermark", { Text = "Watermark", Default = true })
Menu:AddToggle("ShowKeybinds", { Text = "Keybind list", Default = false })
Library.ToggleKeybind = Options.MenuKeybind

Toggles.ShowWatermark:OnChanged(function() Library:SetWatermarkVisibility(Toggles.ShowWatermark.Value) end)
Toggles.ShowKeybinds:OnChanged(function() Library.KeybindFrame.Visible = Toggles.ShowKeybinds.Value end)

local hasFiles = isfile and isfolder and makefolder and writefile and readfile and listfiles
if hasFiles then
    local ThemeManager = loadstring(game:HttpGet(LINORIA .. "addons/ThemeManager.lua"))()
    local SaveManager = loadstring(game:HttpGet(LINORIA .. "addons/SaveManager.lua"))()

    ThemeManager:SetLibrary(Library)
    SaveManager:SetLibrary(Library)
    -- without this ThemeManager applies its blue "Default" theme on load
    ThemeManager.BuiltInThemes["antiware"] = { 0, RED_THEME }
    ThemeManager.DefaultTheme = "antiware"
    SaveManager:IgnoreThemeSettings()
    SaveManager:SetIgnoreIndexes({ "MenuKeybind" })
    ThemeManager:SetFolder("antiware")
    SaveManager:SetFolder("antiware/" .. tostring(game.PlaceId))
    SaveManager:BuildConfigSection(Tabs.Settings)
    ThemeManager:ApplyToTab(Tabs.Settings)
    SaveManager:LoadAutoloadConfig()
else
    Library:Notify("antiware: executor has no file functions, configs and themes are off", 8)
end

Library:SetWatermarkVisibility(Toggles.ShowWatermark.Value)

---------------------------------------------------------------- watermark
Library:SetWatermark("antiware | -- fps")
local frames, last = 0, os.clock()
local watermarkConn = RunService.RenderStepped:Connect(function()
    frames += 1
    local now = os.clock()
    if now - last >= 0.5 then
        local fps = math.floor(frames / (now - last) + 0.5)
        local ok, ping = pcall(function() return LocalPlayer:GetNetworkPing() * 1000 end)
        Library:SetWatermark(("antiware | %d fps | %s ms"):format(fps, ok and tostring(math.floor(ping + 0.5)) or "?"))
        frames, last = 0, now
    end
end)

---------------------------------------------------------------- on-screen open/close button
local buttonGui = Instance.new("ScreenGui")
buttonGui.Name = "antiwareButton"
buttonGui.ResetOnSpawn = false
local protect = protectgui or (syn and syn.protect_gui)
if protect then protect(buttonGui) end

local openButton = Instance.new("TextButton")
openButton.AnchorPoint = Vector2.new(0, 0.5)
openButton.Position = UDim2.new(0, 10, 0.3, 0) -- the keybind list owns (10, 0.5)
openButton.Size = UDim2.fromOffset(46, 46)
openButton.BackgroundColor3 = hex("MainColor")
openButton.BorderColor3 = hex("AccentColor")
openButton.Font = Enum.Font.Code
openButton.TextSize = 18
openButton.TextColor3 = hex("AccentColor")
openButton.Text = "AW"
openButton.Parent = buttonGui
buttonGui.Parent = CoreGui
openButton.MouseButton1Click:Connect(function() task.spawn(Library.Toggle) end)

---------------------------------------------------------------- unload
Library:OnUnload(function()
    watermarkConn:Disconnect()
    for _, c in ipairs(touchConns) do c:Disconnect() end
    buttonGui:Destroy()
    Library.Unloaded = true
    getgenv().antiwareUnload = nil
end)
getgenv().antiwareUnload = function() Library:Unload() end
