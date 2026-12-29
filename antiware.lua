-- antiware: restyled LinoriaLib menu, red theme.
-- Open/close: End, the on-screen "Toggle UI" button, or the x in the title bar.
-- "Lock UI" stops the menu being dragged.
-- Needs game:HttpGet and loadstring. Configs, themes and the background art also need the executor file functions.

local LINORIA = "https://raw.githubusercontent.com/violin-suzutsuki/LinoriaLib/1be38aa599bb1f6a7c28f47e6fc13ade52dd0acd/"
local ART_URL = "https://raw.githubusercontent.com/justesereikaite-ui/l/eb94fb9b6507ec37ccd28d5ccc34ead3d7d7562a/snaptik-app-7634330055375621406-slide-17.jpg"
local FOLDER = "antiware"
local ART_FILE = FOLDER .. "/background.jpg"

local RED_THEME = {
    FontColor = "f4f1f2", MainColor = "19181b", AccentColor = "f0263a",
    BackgroundColor = "0f0e10", OutlineColor = "33262a",
}

local Players          = game:GetService("Players")
local RunService       = game:GetService("RunService")
local TweenService     = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local CoreGui          = game:GetService("CoreGui")
local LocalPlayer      = Players.LocalPlayer

if type(getgenv().antiwareUnload) == "function" then pcall(getgenv().antiwareUnload) end

local hasFiles = isfile and isfolder and makefolder and writefile and readfile and listfiles
local customAsset = getcustomasset or getsynasset

---------------------------------------------------------------- pointer (mouse and touch)
-- Linoria only reacts to MouseButton1 and reads Player:GetMouse(). Its source is patched on load
-- to call this bridge, so taps count as clicks and the pointer position follows the finger.
local finger        -- InputObject of the touch driving the menu, nil after a mouse click
local fingerDown = false
local menuScale = 1 -- Linoria works in unscaled pixels, so positions it reads are divided by this
local locked = false
local TAP_SLOP = 12 -- pixels a finger may travel and still count as a tap

-- claim: the input landed on a menu element, so it takes over from any other finger
-- (for example one already resting on the movement stick).
local function pointer(input, claim)
    if input.UserInputType == Enum.UserInputType.Touch then
        if claim or not fingerDown then finger, fingerDown = input, true end
    elseif input.UserInputType == Enum.UserInputType.MouseButton1 then
        finger, fingerDown = nil, false
    end
end

local realMouse = LocalPlayer:GetMouse()
local bridge = {
    claim = function(input) pointer(input, true) end,
    seen = function(input) pointer(input, false) end,
    held = function() return fingerDown end,
    locked = function() return locked end,
    -- phones have no cursor to draw, and some executors have no Drawing library
    noCursor = function() return not Drawing or not UserInputService.MouseEnabled end,
    -- waits for the finger to lift; false when it moved, so swiping to scroll presses nothing
    tap = function(input)
        if input.UserInputType ~= Enum.UserInputType.Touch then return true end
        local x, y = input.Position.X, input.Position.Y
        while fingerDown and finger == input do RunService.Heartbeat:Wait() end
        if finger ~= input then return false end
        return math.abs(input.Position.X - x) < TAP_SLOP and math.abs(input.Position.Y - y) < TAP_SLOP
    end,
    abs = function(object, property)
        local value = object[property]
        return Vector2.new(value.X / menuScale, value.Y / menuScale)
    end,
    mouse = setmetatable({}, { __index = function(_, key)
        if key ~= "X" and key ~= "Y" then return realMouse[key] end
        return (finger and finger.Position[key] or realMouse[key]) / menuScale
    end }),
}

local touchEnded = UserInputService.TouchEnded:Connect(function(input)
    if input == finger then fingerDown = false end
end)

-- elements that act on a click; everything else (sliders, color maps, dragging) reacts at once
local TAP_OWNERS = {
    ["Button"] = true, ["Button.Outer"] = true, ["ButtonLabel"] = true, ["DisplayFrame"] = true,
    ["DropdownOuter"] = true, ["Label"] = true, ["PickOuter"] = true, ["ToggleRegion"] = true,
}

local function loadLibrary()
    local source = game:HttpGet(LINORIA .. "Library.lua")
    local function patch(pattern, replacement)
        local patched, count = source:gsub(pattern, replacement)
        assert(count > 0, "antiware: patch did not match Library.lua: " .. pattern)
        source = patched
    end

    patch("([%w_%.]+)%.(Absolute%w+)", 'antiware.abs(%1, "%2")')
    patch("local Mouse = LocalPlayer:GetMouse%(%);", "local Mouse = antiware.mouse;")
    patch("Font = Enum%.Font%.Code", "Font = Enum.Font.GothamMedium")
    patch("Library:MakeDraggable%(Outer, 25%)", "Library:MakeDraggable(Outer, 38)")
    -- every draggable Linoria frame goes through this check, so "Lock UI" covers all of them
    patch("if ObjPos%.Y > %(Cutoff or 40%) then", "if antiware.locked() or ObjPos.Y > (Cutoff or 40) then")
    patch("local State = InputService%.MouseIconEnabled;", "if antiware.noCursor() then return end; %0")
    patch("Window%.Tabs%[Name%] = Tab;",
        "%0 Tab.Button, Tab.ButtonLabel, Tab.Frame, Tab.Blocker = TabButton, TabButtonLabel, TabFrame, Blocker;")
    patch("Input%.UserInputType == Enum%.UserInputType%.MouseButton1",
        "(Input.UserInputType == Enum.UserInputType.MouseButton1 or Input.UserInputType == Enum.UserInputType.Touch)")
    patch("Input%.UserInputType ~= Enum%.UserInputType%.MouseButton1",
        "(Input.UserInputType ~= Enum.UserInputType.MouseButton1 and Input.UserInputType ~= Enum.UserInputType.Touch)")
    patch("InputService:IsMouseButtonPressed%(Enum%.UserInputType%.MouseButton1%)",
        "(InputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) or antiware.held())")
    -- every InputBegan handler records the finger first: elements claim it, global listeners only watch
    patch("(([%w_%.]+)%.InputBegan:Connect%(function%(Input[%w_, ]*%))", function(handler, owner)
        if owner == "InputService" then return handler .. " antiware.seen(Input);" end
        return handler .. " antiware.claim(Input);"
            .. (TAP_OWNERS[owner] and " if not antiware.tap(Input) then return end;" or "")
    end)

    getgenv().antiwareBridge = bridge
    return loadstring("local antiware = getgenv().antiwareBridge;" .. source)()
end

local Library = loadLibrary()
local Options, Toggles = getgenv().Options, getgenv().Toggles
Library.NotifyOnError = true

---------------------------------------------------------------- styling
local BLACK = Color3.new(0, 0, 0)

local function make(class, properties, parent)
    local instance = Instance.new(class)
    for name, value in pairs(properties) do instance[name] = value end
    instance.Parent = parent
    return instance
end

local function round(instance, radius) make("UICorner", { CornerRadius = UDim.new(0, radius) }, instance) end

local function tween(instance, duration, goal)
    TweenService:Create(instance, TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), goal):Play()
end

-- fades a line out towards both ends
local function shine(line)
    make("UIGradient", { Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(1, 1),
    }) }, line)
end

-- Linoria draws controls as a black frame ("shell") around a bordered one. The shell is hidden and the
-- border becomes a rounded UIStroke named Edge that follows BorderColor3, so hover and themes keep working.
local shells = setmetatable({}, { __mode = "k" })
local dividers = setmetatable({}, { __mode = "k" })

local function followBorder(frame)
    local edge = frame:FindFirstChild("Edge")
    if not edge then return end
    edge.Color = frame.BorderColor3
    frame:GetPropertyChangedSignal("BorderColor3"):Connect(function() edge.Color = frame.BorderColor3 end)
end

local function followHover(shell)
    shell:GetPropertyChangedSignal("BorderColor3"):Connect(function()
        for _, child in ipairs(shell:GetChildren()) do
            local edge = child:FindFirstChild("Edge")
            if edge then
                tween(edge, 0.12, { Color = shell.BorderColor3 == BLACK and child.BorderColor3 or shell.BorderColor3 })
            end
        end
    end)
end

local function styleFrame(frame)
    local size = frame.Size
    local openList = frame.BorderMode == Enum.BorderMode.Inset -- dropdown lists are Inset with no border
    if frame.BorderSizePixel == 0 and not openList then
        if size == UDim2.new(1, 0, 0, 2) then shine(frame)                  -- accent line on top of a box
        elseif size == UDim2.new(0, 1, 1, 0) then frame.Size = UDim2.new()  -- slider seam, needs square corners
        elseif size == UDim2.new(1, -2, 1, -2) then round(frame, 5) end     -- watermark and notification fill
        return
    end
    if frame.BackgroundTransparency == 1 then return end
    local thin = (size.X.Scale == 0 and size.X.Offset == 1) or (size.Y.Scale == 0 and size.Y.Offset == 1)
    if thin then return end                                                 -- color picker cursors

    frame.BorderSizePixel = 0
    if frame.BorderMode == Enum.BorderMode.Middle then                      -- dropdown row
        round(frame, 4)
        frame:GetPropertyChangedSignal("BorderColor3"):Connect(function()
            frame.BackgroundColor3 = frame.BorderColor3 == Library.AccentColor and Library.OutlineColor or Library.MainColor
        end)
        return
    end
    if frame.BorderColor3 == BLACK then
        if frame.BackgroundColor3 == Library.MainColor or frame.BackgroundColor3 == Library.BackgroundColor then
            round(frame, 6)
            return
        end
        frame.BackgroundTransparency = 1
        shells[frame] = true
        followHover(frame)
        return
    end
    if frame.Parent and shells[frame.Parent] and frame.Parent.Size.Y.Offset == 5 and frame.Parent.Size.Y.Scale == 0 then
        frame.Size, frame.Position = UDim2.new(1, 0, 0, 1), UDim2.new(0, 0, 0.5, 0)
        frame.BackgroundColor3 = Library.OutlineColor
        dividers[frame] = true
        return
    end

    local smallBox = frame.Parent and frame.Parent.Size.Y.Scale == 0 and frame.Parent.Size.Y.Offset <= 13
    round(frame, smallBox and 4 or 5)
    if frame.BorderColor3 == Library.AccentColorDark then return end        -- slider fill
    make("UIStroke", {
        Name = "Edge", Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
    }, frame)
    followBorder(frame)
    if frame.Parent and frame.Parent.ClipsDescendants then
        frame.Size, frame.Position = UDim2.new(1, -2, 1, -2), UDim2.new(0, 1, 0, 1)
    end
end

function Library:ApplyTextStroke(instance) instance.TextStrokeTransparency = 1 end

for _, instance in ipairs(Library.ScreenGui:GetDescendants()) do -- watermark and keybind list already exist
    if instance:IsA("Frame") then
        styleFrame(instance)
    elseif instance:IsA("UIStroke") and instance.Name ~= "Edge" then
        instance.Enabled = false
    end
end

local createInstance = Library.Create
function Library:Create(class, properties)
    local instance = createInstance(self, class, properties)
    if type(class) == "string" then
        if class == "Frame" then styleFrame(instance) end
    elseif instance:IsA("Frame") then -- a clone keeps its look but loses its connections
        shells[instance] = true
        followHover(instance)
        for _, child in ipairs(instance:GetDescendants()) do
            if child:IsA("Frame") then followBorder(child) end
        end
    end
    return instance
end

local addToRegistry = Library.AddToRegistry
function Library:AddToRegistry(instance, properties, isHud)
    if dividers[instance] then properties = { BackgroundColor3 = "OutlineColor" } end
    return addToRegistry(self, instance, properties, isHud)
end

-- creates an instance whose color properties follow the active theme
local function themed(class, properties, colors, parent)
    local instance = make(class, properties, parent)
    for property, color in pairs(colors) do
        instance[property] = type(color) == "function" and color() or Library[color]
    end
    Library:AddToRegistry(instance, colors)
    return instance
end

for name, value in pairs(RED_THEME) do Library[name] = Color3.fromHex(value) end
Library.AccentColorDark = Library:GetDarkerColor(Library.AccentColor)
Library:UpdateColorsUsingRegistry()

local function dimText() return Library.FontColor:Lerp(Library.BackgroundColor, 0.45) end
local function wordmark() return ('anti<font color="#%s">ware</font>'):format(Library.AccentColor:ToHex()) end

---------------------------------------------------------------- window
local WINDOW_WIDTH, WINDOW_HEIGHT = 550, 600
local TITLE_HEIGHT, EDGE = 38, 12

local Window = Library:CreateWindow({
    Title = "antiware",
    Center = true,
    AutoShow = false, -- opened at the end, once everything is styled
    Size = UDim2.fromOffset(WINDOW_WIDTH, WINDOW_HEIGHT),
    TabPadding = 0,
    MenuFadeTime = 0.18,
})

local Tabs = {
    Main = Window:AddTab("Main"),
    HvH = Window:AddTab("HvH"),
    Settings = Window:AddTab("Settings"),
}
local tabOrder = { Tabs.Main, Tabs.HvH, Tabs.Settings }

local outer = Window.Holder
local tabContainer = Tabs.Main.Frame.Parent
local tabArea = Tabs.Main.Button.Parent
local body = tabArea.Parent            -- Linoria's MainSectionInner
local section = body.Parent            -- Linoria's MainSectionOuter
local inner = section.Parent

round(outer, 10)
inner.UICorner.CornerRadius = UDim.new(0, 9)
Library.RegistryMap[inner].Properties.BackgroundColor3 = "BackgroundColor"
Library.RegistryMap[tabContainer].Properties.BackgroundColor3 = "BackgroundColor"
inner.BackgroundColor3, tabContainer.BackgroundColor3 = Library.BackgroundColor, Library.BackgroundColor
tabContainer.ZIndex = 1                 -- the background art sits between it and the groupboxes

for spread = 3, 15, 3 do
    round(themed("Frame", {
        Name = "Glow", BorderSizePixel = 0, BackgroundTransparency = 0.94, ZIndex = 0,
        Position = UDim2.fromOffset(-spread, -spread), Size = UDim2.new(1, spread * 2, 1, spread * 2),
    }, { BackgroundColor3 = "AccentColor" }, outer), 10 + spread)
end

section.BackgroundTransparency, body.BackgroundTransparency = 1, 1
section.Edge.Enabled = false
section.Position, section.Size = UDim2.fromOffset(0, TITLE_HEIGHT), UDim2.new(1, 0, 1, -TITLE_HEIGHT)
tabArea.Position, tabArea.Size = UDim2.fromOffset(EDGE, 2), UDim2.new(1, -EDGE * 2, 0, 28)
tabContainer.Position, tabContainer.Size = UDim2.fromOffset(EDGE, 40), UDim2.new(1, -EDGE * 2, 1, -40 - EDGE)

local title = inner:FindFirstChildOfClass("TextLabel")
title.RichText, title.Font, title.TextSize = true, Enum.Font.GothamBold, 20
title.Position, title.Size = UDim2.fromOffset(EDGE + 2, 0), UDim2.new(0, 200, 0, TITLE_HEIGHT)
title.Text = wordmark()
Library.RegistryMap[title].Properties.Text = wordmark

shine(themed("Frame", { BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 2), ZIndex = 2 },
    { BackgroundColor3 = "AccentColor" }, inner))

local closeBox = make("Frame", {
    AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -EDGE, 0, TITLE_HEIGHT / 2),
    Size = UDim2.fromOffset(28, 26), BackgroundTransparency = 1, ZIndex = 2,
}, inner)
local closeLabel = themed("TextLabel", {
    BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Font = Enum.Font.GothamMedium,
    TextSize = 22, Text = "×", ZIndex = 3,
}, { TextColor3 = dimText }, closeBox)
closeBox.MouseEnter:Connect(function() tween(closeLabel, 0.12, { TextColor3 = Library.AccentColor }) end)
closeBox.MouseLeave:Connect(function() tween(closeLabel, 0.12, { TextColor3 = dimText() }) end)
closeBox.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        task.spawn(Library.Toggle)
    end
end)

---------------------------------------------------------------- tabs
local activeTab = Tabs.Main
local art -- background picture, set up at the end

-- darker behind a tab that has controls in it
local function artColor()
    return next(activeTab.Groupboxes) and Library.AccentColor:Lerp(BLACK, 0.7) or Library.AccentColor
end
local tabWidth = 1 / #tabOrder

local function pillPosition(index)
    return UDim2.new((index - 1) * tabWidth, EDGE - EDGE * 2 * (index - 1) * tabWidth + 2, 0, 3)
end
local pill = themed("Frame", {
    BorderSizePixel = 0, BackgroundTransparency = 0.84, ZIndex = 1,
    Position = pillPosition(1), Size = UDim2.new(tabWidth, -EDGE * 2 * tabWidth - 4, 0, 26),
}, { BackgroundColor3 = "AccentColor" }, body)
round(pill, 6)
themed("UIStroke", { Thickness = 1, Transparency = 0.45, ApplyStrokeMode = Enum.ApplyStrokeMode.Border },
    { Color = "AccentColor" }, pill)

local function closePopups()
    for frame in pairs(Library.OpenedFrames) do
        frame.Visible = false
        Library.OpenedFrames[frame] = nil
    end
end

local function styleGroupbox(groupbox)
    local container = groupbox.Container
    local boxOuter = container.Parent.Parent
    container.Position, container.Size = UDim2.fromOffset(6, 26), UDim2.new(1, -8, 1, -26)
    local label = container.Parent:FindFirstChildOfClass("TextLabel")
    label.Position, label.Font = UDim2.fromOffset(8, 5), Enum.Font.GothamBold

    local resize = groupbox.Resize
    function groupbox:Resize()
        resize(self)
        boxOuter.Size += UDim2.fromOffset(0, 10)
    end
    groupbox:Resize()
    return groupbox
end

for index, tab in ipairs(tabOrder) do
    local button, label = tab.Button, tab.ButtonLabel
    button.Edge.Enabled = false
    button.BackgroundTransparency = 1
    button.Size, button.ZIndex = UDim2.new(tabWidth, 0, 1, 0), 2
    label.Size, label.TextSize, label.ZIndex = UDim2.fromScale(1, 1), 15, 2
    tab.Blocker.Visible = false

    local function labelColor() return activeTab == tab and Library.FontColor or dimText() end
    label.TextColor3 = labelColor()
    Library.RegistryMap[label].Properties.TextColor3 = labelColor

    for sideIndex, side in ipairs({ tab.Frame:GetChildren()[1], tab.Frame:GetChildren()[2] }) do
        side.Position = UDim2.new(sideIndex == 1 and 0 or 0.5, sideIndex == 1 and 8 or 4, 0, 8)
        side.Size = UDim2.new(0.5, -12, 1, -16)
        local inset = UDim.new(0, 2) -- room for the outline, which the scrolling frame would clip
        make("UIPadding", { PaddingLeft = inset, PaddingRight = inset, PaddingTop = inset, PaddingBottom = inset }, side)
    end

    function tab:ShowTab()
        activeTab = tab
        closePopups()
        tween(pill, 0.18, { Position = pillPosition(index) })
        if art then tween(art, 0.18, { ImageColor3 = artColor() }) end
        for _, other in ipairs(tabOrder) do
            other.Frame.Visible = other == tab
            tween(other.ButtonLabel, 0.18, { TextColor3 = other == tab and Library.FontColor or dimText() })
        end
    end

    local addGroupbox = tab.AddGroupbox
    function tab:AddGroupbox(info) return styleGroupbox(addGroupbox(self, info)) end
end

---------------------------------------------------------------- size and position
local rootScale = make("UIScale", { Scale = 1 }, Library.ScreenGui)

local function layout()
    local screen = Library.ScreenGui.AbsoluteSize
    local choice = Options.MenuSize and Options.MenuSize.Value or "100%"
    local fit = math.min(1, (screen.X - 16) / WINDOW_WIDTH, (screen.Y - 16) / WINDOW_HEIGHT)
    menuScale = choice == "Fit screen" and math.max(fit, 0.4) or tonumber(choice:match("%d+")) / 100
    rootScale.Scale = menuScale
    -- centered, but never with the title bar above the top edge
    outer.Position = UDim2.fromOffset(screen.X / 2 / menuScale,
        math.max(screen.Y / 2 / menuScale, WINDOW_HEIGHT / 2 + 6))
end

---------------------------------------------------------------- open and close
local popScale = make("UIScale", { Scale = 1 }, outer) -- shrunk only while closed: controls measure themselves when added
local fadeMenu = Library.Toggle
local menuOpen, menuBusy = false, false
function Library.Toggle()
    if menuBusy then return end
    menuBusy = true
    menuOpen = not menuOpen
    if not menuOpen then closePopups() end
    tween(popScale, 0.18, { Scale = menuOpen and 1 or 0.95 })
    fadeMenu()
    menuBusy = false
end

---------------------------------------------------------------- on-screen buttons
-- Built before the optional parts below, so an error there cannot leave the menu without them.
local buttonGui = make("ScreenGui", { Name = "antiwareButtons", ResetOnSpawn = false, DisplayOrder = 999 })
local protect = protectgui or (syn and syn.protect_gui)
if protect then protect(buttonGui) end

local function screenButton(text, offsetY, textColor, onClick)
    local button = themed("TextButton", {
        AnchorPoint = Vector2.new(0, 0.5), Size = UDim2.fromOffset(104, 38), BorderSizePixel = 0,
        Position = UDim2.new(0, 10, 0.3, offsetY), -- the keybind list owns (10, 0.5)
        AutoButtonColor = false, BackgroundTransparency = 0.08,
        Font = Enum.Font.GothamBold, TextSize = 14, Text = text,
    }, { BackgroundColor3 = "BackgroundColor", TextColor3 = textColor }, buttonGui)
    round(button, 9)
    themed("UIStroke", { Thickness = 1.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border },
        { Color = "AccentColor" }, button)
    local press = make("UIScale", { Scale = 1 }, button)
    button.MouseButton1Down:Connect(function() tween(press, 0.08, { Scale = 0.94 }) end)
    button.InputEnded:Connect(function() tween(press, 0.12, { Scale = 1 }) end)
    button.MouseButton1Click:Connect(function() onClick(button) end)
    return button
end

screenButton("Toggle UI", -23, "FontColor", function() task.spawn(Library.Toggle) end)
local function lockColor() return locked and Library.AccentColor or Library.FontColor end
screenButton("Lock UI", 23, lockColor, function(button)
    locked = not locked
    button.Text = locked and "Unlock UI" or "Lock UI"
    button.TextColor3 = lockColor()
end)
buttonGui.Parent = CoreGui

---------------------------------------------------------------- unload
local connections = { touchEnded }
Library:OnUnload(function()
    for _, connection in ipairs(connections) do connection:Disconnect() end
    buttonGui:Destroy()
    Library.Unloaded = true
    getgenv().antiwareUnload = nil
    getgenv().antiwareBridge = nil
end)
getgenv().antiwareUnload = function() Library:Unload() end

---------------------------------------------------------------- settings
local Menu = Tabs.Settings:AddRightGroupbox("Menu")
Menu:AddLabel("Menu key"):AddKeyPicker("MenuKeybind", { Default = "End", NoUI = true, Text = "Menu key" })
Menu:AddToggle("ShowWatermark", { Text = "Watermark", Default = true })
Menu:AddToggle("ShowKeybinds", { Text = "Keybind list", Default = false })
if hasFiles and customAsset then Menu:AddToggle("ShowArt", { Text = "Background art", Default = true }) end
Menu:AddBlank(5)
Menu:AddDropdown("MenuSize", {
    Text = "Menu size", Default = "100%",
    Values = { "Fit screen", "50%", "60%", "70%", "80%", "90%", "100%", "125%" },
})
Menu:AddBlank(3)
Menu:AddButton("Unload", function() Library:Unload() end)
Library.ToggleKeybind = Options.MenuKeybind

Toggles.ShowWatermark:OnChanged(function() Library:SetWatermarkVisibility(Toggles.ShowWatermark.Value) end)
Toggles.ShowKeybinds:OnChanged(function() Library.KeybindFrame.Visible = Toggles.ShowKeybinds.Value end)
layout()
Options.MenuSize:OnChanged(layout)
table.insert(connections, Library.ScreenGui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout))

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
    ThemeManager:SetFolder(FOLDER)
    SaveManager:SetFolder(FOLDER .. "/" .. tostring(game.PlaceId))
    SaveManager:BuildConfigSection(Tabs.Settings)
    ThemeManager:ApplyToTab(Tabs.Settings)
    SaveManager:LoadAutoloadConfig()
end

if hasFiles then
    local ok, err = pcall(setupManagers)
    if not ok then Library:Notify("antiware: configs/themes failed: " .. tostring(err), 10) end
else
    Library:Notify("antiware: executor has no file functions, configs and themes are off", 8)
end

---------------------------------------------------------------- background art
if Toggles.ShowArt then
    art = themed("ImageLabel", {
        Name = "Art", BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1),
        ScaleType = Enum.ScaleType.Crop, ImageTransparency = 0.45, ZIndex = 1, Visible = false,
    }, { ImageColor3 = artColor }, tabContainer)
    round(art, 5)

    local function showArt() art.Visible = Toggles.ShowArt.Value and art.Image ~= "" end
    Toggles.ShowArt:OnChanged(showArt)
    task.spawn(function()
        local ok = pcall(function()
            if not isfile(ART_FILE) then
                local data = game:HttpGet(ART_URL)
                assert(data:sub(1, 2) == "\255\216", "not a JPEG")
                if not isfolder(FOLDER) then makefolder(FOLDER) end
                writefile(ART_FILE, data)
            end
            art.Image = customAsset(ART_FILE)
        end)
        if ok then showArt() end -- the menu simply stays plain when the picture cannot load
    end)
end

---------------------------------------------------------------- watermark
Library.WatermarkText.RichText = true
local function setWatermark(stats)
    if not Toggles.ShowWatermark.Value then return end -- SetWatermark always makes it visible again
    Library:SetWatermark("antiware   " .. stats)
    Library.WatermarkText.Text = wordmark() .. "   " .. stats
end
setWatermark("-- fps")
local frames, last = 0, os.clock()
table.insert(connections, RunService.RenderStepped:Connect(function()
    frames += 1
    local now = os.clock()
    if now - last >= 0.5 then
        local fps = math.floor(frames / (now - last) + 0.5)
        local ok, ping = pcall(function() return LocalPlayer:GetNetworkPing() * 1000 end)
        setWatermark(("%d fps   %s ms"):format(fps, ok and tostring(math.floor(ping + 0.5)) or "?"))
        frames, last = 0, now
    end
end))

popScale.Scale = 0.95
task.spawn(Library.Toggle)
