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
for _, name in ipairs({ "Main", "Combat", "HVH" }) do
    local left = Tabs[name]:AddLeftGroupbox(name)
    left:AddLabel(name .. " tab")
    left:AddLabel("Nothing here yet.")
    Tabs[name]:AddRightGroupbox("Info"):AddLabel("antiware.femy")
end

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
