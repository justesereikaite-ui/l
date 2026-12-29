-- antiware: LinoriaLib menu with a red theme.
-- Open/close: End, or the on-screen "Toggle UI" button. "Lock UI" stops the menu being dragged.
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
-- Linoria only reacts to MouseButton1 and reads Player:GetMouse(), so its source is patched
-- before loading: taps count as clicks and the pointer position follows the finger.
local finger        -- InputObject of the touch driving the menu, nil after a mouse click
local fingerDown = false

-- claim: the input landed on a menu element, so it takes over from any other finger
-- (for example one already resting on the movement stick).
local function pointer(input, claim)
    if input.UserInputType == Enum.UserInputType.Touch then
        if claim or not fingerDown then finger, fingerDown = input, true end
    elseif input.UserInputType == Enum.UserInputType.MouseButton1 then
        finger, fingerDown = nil, false
    end
end
getgenv().antiwareClaim = function(input) pointer(input, true) end
getgenv().antiwareSeen = function(input) pointer(input, false) end
getgenv().antiwareHeld = function() return fingerDown end

local realMouse = LocalPlayer:GetMouse()
getgenv().antiwareMouse = setmetatable({}, { __index = function(_, key)
    if finger and (key == "X" or key == "Y") then return finger.Position[key] end
    return realMouse[key]
end })

local touchEnded = UserInputService.TouchEnded:Connect(function(input)
    if input == finger then fingerDown = false end
end)

local function loadLibrary()
    local source = game:HttpGet(LINORIA .. "Library.lua")
    local function patch(pattern, replacement)
        local patched, count = source:gsub(pattern, replacement)
        assert(count > 0, "antiware: touch patch did not match Library.lua: " .. pattern)
        source = patched
    end

    patch("local Mouse = LocalPlayer:GetMouse%(%);", "local Mouse = getgenv().antiwareMouse;")
    -- every draggable Linoria frame goes through this check, so "Lock UI" covers all of them
    patch("if ObjPos%.Y > %(Cutoff or 40%) then", "if getgenv().antiwareLocked or ObjPos.Y > (Cutoff or 40) then")
    patch("Input%.UserInputType == Enum%.UserInputType%.MouseButton1",
        "(Input.UserInputType == Enum.UserInputType.MouseButton1 or Input.UserInputType == Enum.UserInputType.Touch)")
    patch("Input%.UserInputType ~= Enum%.UserInputType%.MouseButton1",
        "(Input.UserInputType ~= Enum.UserInputType.MouseButton1 and Input.UserInputType ~= Enum.UserInputType.Touch)")
    patch("InputService:IsMouseButtonPressed%(Enum%.UserInputType%.MouseButton1%)",
        "(InputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) or getgenv().antiwareHeld())")
    -- every InputBegan handler records the finger first: elements claim it, global listeners only watch
    patch("(([%w_%.]+)%.InputBegan:Connect%(function%(Input[%w_, ]*%))", function(handler, owner)
        local record = owner == "InputService" and "antiwareSeen" or "antiwareClaim"
        return handler .. " getgenv()." .. record .. "(Input);"
    end)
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
    HvH = Window:AddTab("HvH"),
    Settings = Window:AddTab("Settings"),
}

---------------------------------------------------------------- on-screen buttons
-- Built before the optional parts below, so an error there cannot leave the menu without them.
local buttonGui = Instance.new("ScreenGui")
buttonGui.Name = "antiwareButtons"
buttonGui.ResetOnSpawn = false
buttonGui.DisplayOrder = 999
local protect = protectgui or (syn and syn.protect_gui)
if protect then protect(buttonGui) end

local function screenButton(text, offsetY)
    local button = Instance.new("TextButton")
    button.AnchorPoint = Vector2.new(0, 0.5)
    button.Position = UDim2.new(0, 10, 0.3, offsetY) -- the keybind list owns (10, 0.5)
    button.Size = UDim2.fromOffset(96, 36)
    button.BackgroundColor3 = hex("MainColor")
    button.BorderColor3 = hex("AccentColor")
    button.Font = Enum.Font.Code
    button.TextSize = 16
    button.TextColor3 = hex("FontColor")
    button.Text = text
    button.Parent = buttonGui
    return button
end

local toggleButton = screenButton("Toggle UI", -22)
local lockButton = screenButton("Lock UI", 22)
buttonGui.Parent = CoreGui

getgenv().antiwareLocked = false
toggleButton.MouseButton1Click:Connect(function() task.spawn(Library.Toggle) end)
lockButton.MouseButton1Click:Connect(function()
    local locked = not getgenv().antiwareLocked
    getgenv().antiwareLocked = locked
    lockButton.Text = locked and "Unlock UI" or "Lock UI"
    lockButton.TextColor3 = hex(locked and "AccentColor" or "FontColor")
end)

---------------------------------------------------------------- unload
local watermarkConn
Library:OnUnload(function()
    if watermarkConn then watermarkConn:Disconnect() end
    touchEnded:Disconnect()
    buttonGui:Destroy()
    Library.Unloaded = true
    getgenv().antiwareUnload = nil
end)
getgenv().antiwareUnload = function() Library:Unload() end

---------------------------------------------------------------- UI settings
local Menu = Tabs.Settings:AddLeftGroupbox("Menu")
Menu:AddButton("Unload", function() Library:Unload() end)
Menu:AddLabel("Menu key"):AddKeyPicker("MenuKeybind", { Default = "End", NoUI = true, Text = "Menu key" })
Menu:AddToggle("ShowWatermark", { Text = "Watermark", Default = true })
Menu:AddToggle("ShowKeybinds", { Text = "Keybind list", Default = false })
Library.ToggleKeybind = Options.MenuKeybind

Toggles.ShowWatermark:OnChanged(function() Library:SetWatermarkVisibility(Toggles.ShowWatermark.Value) end)
Toggles.ShowKeybinds:OnChanged(function() Library.KeybindFrame.Visible = Toggles.ShowKeybinds.Value end)

local function setupManagers()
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
end

if isfile and isfolder and makefolder and writefile and readfile and listfiles then
    local ok, err = pcall(setupManagers)
    if not ok then Library:Notify("antiware: configs/themes failed: " .. tostring(err), 10) end
else
    Library:Notify("antiware: executor has no file functions, configs and themes are off", 8)
end

Library:SetWatermarkVisibility(Toggles.ShowWatermark.Value)

---------------------------------------------------------------- watermark
Library:SetWatermark("antiware | -- fps")
local frames, last = 0, os.clock()
watermarkConn = RunService.RenderStepped:Connect(function()
    frames += 1
    local now = os.clock()
    if now - last >= 0.5 then
        local fps = math.floor(frames / (now - last) + 0.5)
        local ok, ping = pcall(function() return LocalPlayer:GetNetworkPing() * 1000 end)
        Library:SetWatermark(("antiware | %d fps | %s ms"):format(fps, ok and tostring(math.floor(ping + 0.5)) or "?"))
        frames, last = 0, now
    end
end)
