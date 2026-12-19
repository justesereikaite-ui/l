-- FPS menu (own touch+mouse UI in Linoria style). Executor needs: writefile/readfile/isfile/makefolder, setfpscap,
-- sethiddenproperty (grass), queue_on_teleport (auto-run after rejoin).

local SCRIPT_URL = "https://raw.githubusercontent.com/justesereikaite-ui/l/main/fps_menu.lua"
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


---------------------------------------------------------------- UI (touch + mouse)
local UIS          = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")

local RED      = Color3.fromRGB(220, 30, 45)
local RED_DARK = Color3.fromRGB(120, 12, 20)
local BG       = Color3.fromRGB(14, 14, 16)
local MAIN     = Color3.fromRGB(22, 22, 26)
local ITEM     = Color3.fromRGB(32, 32, 38)
local OFF      = Color3.fromRGB(55, 55, 62)
local OUTLINE  = Color3.fromRGB(70, 24, 30)
local TEXT     = Color3.fromRGB(240, 240, 240)
local SUBTEXT  = Color3.fromRGB(165, 165, 175)
local FONT, FONT2 = Enum.Font.GothamBold, Enum.Font.Gotham

local conns = {}
local function keep(c) table.insert(conns, c); return c end
local function isPress(i)
    return i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch
end

local function new(class, props, children)
    local o = Instance.new(class)
    local parent
    for k, v in pairs(props or {}) do
        if k == "Parent" then parent = v else o[k] = v end
    end
    for _, c in ipairs(children or {}) do c.Parent = o end
    if parent then o.Parent = parent end
    return o
end
local function corner(r) return new("UICorner", { CornerRadius = UDim.new(0, r) }) end
local function stroke(c, t)
    return new("UIStroke", { Color = c, Thickness = t or 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
end
local function pad(p)
    return new("UIPadding", { PaddingLeft = UDim.new(0, p), PaddingRight = UDim.new(0, p),
        PaddingTop = UDim.new(0, p), PaddingBottom = UDim.new(0, p) })
end
local function list(padding, horizontal)
    return new("UIListLayout", { Padding = UDim.new(0, padding), SortOrder = Enum.SortOrder.LayoutOrder,
        FillDirection = horizontal and Enum.FillDirection.Horizontal or Enum.FillDirection.Vertical })
end
local function tween(o, t, p) TweenService:Create(o, TweenInfo.new(t, Enum.EasingStyle.Quad), p):Play() end

-- press feedback that works for finger and mouse
local function pressFx(b, base)
    b.InputBegan:Connect(function(i)
        if isPress(i) then tween(b, 0.08, { BackgroundColor3 = RED_DARK })
        elseif i.UserInputType == Enum.UserInputType.MouseMovement then tween(b, 0.12, { BackgroundColor3 = base:Lerp(RED_DARK, 0.4) }) end
    end)
    b.InputEnded:Connect(function(i)
        if isPress(i) or i.UserInputType == Enum.UserInputType.MouseMovement then tween(b, 0.15, { BackgroundColor3 = base }) end
    end)
end

local gui = new("ScreenGui", { Name = "AdeleFPSMenu", ResetOnSpawn = false, IgnoreGuiInset = true,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 999 })
pcall(function() if syn and syn.protect_gui then syn.protect_gui(gui) end end)
if not pcall(function() gui.Parent = (gethui and gethui()) or CoreGui end) or not gui.Parent then
    gui.Parent = LP:WaitForChild("PlayerGui")
end

-- notifications (top right)
local toastHolder = new("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0),
    Position = UDim2.new(1, -12, 0, 44), Size = UDim2.fromOffset(280, 0), AutomaticSize = Enum.AutomaticSize.Y,
    Parent = gui }, { list(6) })
local function notify(text, time)
    local t = new("TextLabel", { BackgroundColor3 = MAIN, TextColor3 = TEXT, Font = FONT2, TextSize = 14,
        TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, Text = text,
        Size = UDim2.fromOffset(280, 0), AutomaticSize = Enum.AutomaticSize.Y, Parent = toastHolder },
        { corner(6), stroke(RED, 1.5), pad(8) })
    task.delay(time or 3, function() if t.Parent then t:Destroy() end end)
end
local function safe(f, ...)
    local ok, err = pcall(f, ...)
    if not ok then notify("Error: " .. tostring(err), 8) end
end

-- window size: big, but always fits the screen (phones included)
local vp = (workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize) or Vector2.new(1280, 720)
local winW = math.floor(math.clamp(vp.X * 0.92, 300, 840))
local winH = math.floor(math.clamp(vp.Y * 0.88, 240, 680))
local twoCol = winW >= 560

local Window = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
    Size = UDim2.fromOffset(winW, winH), BackgroundColor3 = BG, Active = true, Visible = false, Parent = gui },
    { corner(10), stroke(RED, 2) })
local WinScale = new("UIScale", { Scale = 1, Parent = Window })

local TitleBar = new("Frame", { Size = UDim2.new(1, 0, 0, 40), BackgroundColor3 = MAIN, Active = true, Parent = Window },
    { corner(10) })
new("Frame", { BackgroundColor3 = MAIN, BorderSizePixel = 0, Position = UDim2.new(0, 0, 1, -10),
    Size = UDim2.new(1, 0, 0, 10), Parent = TitleBar })
new("Frame", { BackgroundColor3 = RED, BorderSizePixel = 0, Position = UDim2.new(0, 0, 1, 0),
    Size = UDim2.new(1, 0, 0, 2), Parent = TitleBar })
new("TextLabel", { BackgroundTransparency = 1, Position = UDim2.fromOffset(14, 0), Size = UDim2.new(1, -70, 1, 0),
    Font = FONT, TextSize = 17, TextColor3 = TEXT, TextXAlignment = Enum.TextXAlignment.Left, RichText = true,
    Text = '<font color="#DC1E2D">FPS</font> Menu  <font color="#8C8C96" size="13">drag here to move</font>',
    Parent = TitleBar })
local CloseBtn = new("TextButton", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0),
    Size = UDim2.fromOffset(30, 30), BackgroundColor3 = ITEM, Text = "X", TextColor3 = TEXT, Font = FONT,
    TextSize = 15, AutoButtonColor = false, Parent = TitleBar }, { corner(6), stroke(RED, 1) })
pressFx(CloseBtn, ITEM)

-- drag window by title bar (finger or mouse)
do
    local dragging, dragInput, startInput, startPos
    TitleBar.InputBegan:Connect(function(i)
        if isPress(i) then dragging, dragInput, startInput, startPos = true, i, i.Position, Window.Position end
    end)
    keep(UIS.InputChanged:Connect(function(i)
        if not dragging then return end
        if i == dragInput or (dragInput.UserInputType == Enum.UserInputType.MouseButton1
            and i.UserInputType == Enum.UserInputType.MouseMovement) then
            local d = i.Position - startInput
            Window.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
        end
    end))
    keep(UIS.InputEnded:Connect(function(i)
        if dragging and (i == dragInput or i.UserInputType == Enum.UserInputType.MouseButton1) then dragging = false end
    end))
end

local menuOpen = false
local function setMenu(v)
    menuOpen = v
    if v then
        Window.Visible = true
        WinScale.Scale = 0.9
        tween(WinScale, 0.15, { Scale = 1 })
    else
        Window.Visible = false
    end
end
CloseBtn.Activated:Connect(function() setMenu(false) end)

local TabBar = new("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(10, 50),
    Size = UDim2.new(1, -20, 0, 34), Parent = Window }, { list(6, true) })
local Pages = new("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(10, 92),
    Size = UDim2.new(1, -20, 1, -100), Parent = Window })

local Options = {}
local tabs = {}
local order = 0
local function nextOrder() order += 1; return order end

local function selectTab(t)
    for _, x in ipairs(tabs) do
        local on = x == t
        x.Page.Visible = on
        x.Base = on and RED or ITEM
        tween(x.Btn, 0.15, { BackgroundColor3 = x.Base })
    end
end

local function makeGroupbox(page, column, title)
    local box = new("Frame", { BackgroundColor3 = MAIN, Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = nextOrder(), Parent = column },
        { corner(8), stroke(OUTLINE, 1), pad(10), list(8) })
    new("TextLabel", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 18), Font = FONT, TextSize = 15,
        TextColor3 = RED, TextXAlignment = Enum.TextXAlignment.Left, Text = title, LayoutOrder = -2, Parent = box })
    new("Frame", { BackgroundColor3 = RED, BackgroundTransparency = 0.5, BorderSizePixel = 0,
        Size = UDim2.new(1, 0, 0, 1), LayoutOrder = -1, Parent = box })

    local G, n = {}, 0
    local function o() n += 1; return n end

    function G:Toggle(id, text, default, cb)
        local btn = new("TextButton", { Size = UDim2.new(1, 0, 0, 38), BackgroundColor3 = ITEM, Text = "",
            AutoButtonColor = false, LayoutOrder = o(), Parent = box }, { corner(6), stroke(OUTLINE, 1) })
        pressFx(btn, ITEM)
        new("TextLabel", { BackgroundTransparency = 1, Position = UDim2.fromOffset(10, 0), Size = UDim2.new(1, -70, 1, 0),
            Font = FONT2, TextSize = 15, TextColor3 = TEXT, TextXAlignment = Enum.TextXAlignment.Left, Text = text,
            Parent = btn })
        local pill = new("Frame", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0),
            Size = UDim2.fromOffset(46, 24), BackgroundColor3 = OFF, Parent = btn }, { corner(12) })
        local knob = new("Frame", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 3, 0.5, 0),
            Size = UDim2.fromOffset(18, 18), BackgroundColor3 = TEXT, Parent = pill }, { corner(9) })
        local T = { Value = false }
        function T:Set(v, silent)
            T.Value = v and true or false
            tween(pill, 0.15, { BackgroundColor3 = T.Value and RED or OFF })
            tween(knob, 0.15, { Position = T.Value and UDim2.new(1, -21, 0.5, 0) or UDim2.new(0, 3, 0.5, 0) })
            if not silent and cb then safe(cb, T.Value) end
        end
        btn.Activated:Connect(function() T:Set(not T.Value) end)
        T:Set(default, true)
        Options[id] = T
        return T
    end

    function G:Slider(id, text, min, max, default, decimals, suffix, cb)
        local holder = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 48), LayoutOrder = o(), Parent = box })
        local label = new("TextLabel", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 18), Font = FONT2,
            TextSize = 14, TextColor3 = TEXT, TextXAlignment = Enum.TextXAlignment.Left, Parent = holder })
        local bar = new("TextButton", { Text = "", AutoButtonColor = false, Position = UDim2.fromOffset(0, 24),
            Size = UDim2.new(1, 0, 0, 20), BackgroundColor3 = ITEM, Parent = holder }, { corner(10), stroke(OUTLINE, 1) })
        local fill = new("Frame", { BackgroundColor3 = RED, BorderSizePixel = 0, Size = UDim2.fromScale(0, 1), Parent = bar },
            { corner(10) })
        local mult = 10 ^ (decimals or 0)
        local S = { Value = default }
        function S:Set(v, silent)
            v = math.clamp(math.floor(v * mult + 0.5) / mult, min, max)
            S.Value = v
            fill.Size = UDim2.fromScale((v - min) / (max - min), 1)
            label.Text = text .. ": " .. (decimals and decimals > 0 and string.format("%." .. decimals .. "f", v)
                or tostring(math.floor(v + 0.5))) .. (suffix or "")
            if not silent and cb then safe(cb, v) end
        end
        local dragging, dragInput
        local function fromX(x)
            local r = math.clamp((x - bar.AbsolutePosition.X) / math.max(bar.AbsoluteSize.X, 1), 0, 1)
            S:Set(min + (max - min) * r)
        end
        bar.InputBegan:Connect(function(i)
            if isPress(i) then
                dragging, dragInput = true, i
                page.ScrollingEnabled = false -- so sliding the bar doesn't scroll the page
                fromX(i.Position.X)
            end
        end)
        keep(UIS.InputChanged:Connect(function(i)
            if not dragging then return end
            if i == dragInput or (dragInput.UserInputType == Enum.UserInputType.MouseButton1
                and i.UserInputType == Enum.UserInputType.MouseMovement) then
                fromX(i.Position.X)
            end
        end))
        keep(UIS.InputEnded:Connect(function(i)
            if dragging and (i == dragInput or i.UserInputType == Enum.UserInputType.MouseButton1) then
                dragging = false
                page.ScrollingEnabled = true
            end
        end))
        S:Set(default, true)
        Options[id] = S
        return S
    end

    local function mkBtn(text, size, order_, parent, cb)
        local b = new("TextButton", { Size = size, BackgroundColor3 = ITEM, Text = text, Font = FONT, TextSize = 14,
            TextColor3 = TEXT, AutoButtonColor = false, LayoutOrder = order_, Parent = parent },
            { corner(6), stroke(RED, 1) })
        pressFx(b, ITEM)
        b.Activated:Connect(function() safe(cb) end)
        return b
    end

    function G:Button(text, cb)
        return mkBtn(text, UDim2.new(1, 0, 0, 36), o(), box, cb)
    end

    -- several buttons in one row: { {"60", fn}, {"144", fn} }
    function G:Buttons(items)
        local row = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 34), LayoutOrder = o(), Parent = box },
            { list(6, true) })
        local count = #items
        for i, it in ipairs(items) do
            mkBtn(it[1], UDim2.new(1 / count, -6 * (count - 1) / count, 1, 0), i, row, it[2])
        end
    end

    function G:Label(text)
        return new("TextLabel", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y, TextWrapped = true, Font = FONT2, TextSize = 14, TextColor3 = SUBTEXT,
            TextXAlignment = Enum.TextXAlignment.Left, Text = text, LayoutOrder = o(), Parent = box })
    end

    return G
end

local function AddTab(name)
    local btn = new("TextButton", { Size = UDim2.fromOffset(120, 34), BackgroundColor3 = ITEM, Text = name, Font = FONT,
        TextSize = 15, TextColor3 = TEXT, AutoButtonColor = false, LayoutOrder = #tabs + 1, Parent = TabBar },
        { corner(6), stroke(OUTLINE, 1) })
    -- swipe up/down to scroll
    local page = new("ScrollingFrame", { BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1),
        CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 5,
        ScrollBarImageColor3 = RED, ScrollingDirection = Enum.ScrollingDirection.Y,
        ElasticBehavior = Enum.ElasticBehavior.Always, Visible = false, Parent = Pages },
        { list(10, true), new("UIPadding", { PaddingRight = UDim.new(0, 8), PaddingBottom = UDim.new(0, 10) }) })
    local colSize = twoCol and UDim2.new(0.5, -5, 0, 0) or UDim2.new(1, 0, 0, 0)
    local left = new("Frame", { BackgroundTransparency = 1, Size = colSize, AutomaticSize = Enum.AutomaticSize.Y,
        LayoutOrder = 1, Parent = page }, { list(10) })
    local right = twoCol and new("Frame", { BackgroundTransparency = 1, Size = colSize,
        AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 2, Parent = page }, { list(10) }) or left

    local tab = { Btn = btn, Page = page, Base = ITEM }
    table.insert(tabs, tab)
    btn.Activated:Connect(function() selectTab(tab) end)
    function tab:Left(title) return makeGroupbox(page, left, title) end
    function tab:Right(title) return makeGroupbox(page, right, title) end
    return tab
end

---------------------------------------------------------------- menu content
loadSettings()

local FpsTab  = AddTab("FPS")
local MenuTab = AddTab("Menu")

local Perf = FpsTab:Left("Performance")
Perf:Toggle("FpsUnlock", "FPS Unlocker", Settings.FpsUnlock, function(v) Settings.FpsUnlock = v; applyFps() end)
Perf:Slider("FpsCap", "FPS Cap", 30, 999, Settings.FpsCap, 0, " fps", function(v) Settings.FpsCap = v; applyFps() end)
Perf:Buttons({
    { "60",  function() Options.FpsCap:Set(60) end },
    { "144", function() Options.FpsCap:Set(144) end },
    { "240", function() Options.FpsCap:Set(240) end },
    { "Max", function() Options.FpsCap:Set(999) end },
})

local Render = FpsTab:Left("Rendering")
Render:Toggle("NoGrass", "Grass Remover", Settings.NoGrass, function(v) Settings.NoGrass = v; applyGrass() end)
Render:Toggle("NoTextures", "No Textures", Settings.NoTextures, function(v) Settings.NoTextures = v; applyNoTextures() end)

local Vis = FpsTab:Right("Visuals")
Vis:Toggle("GraySky", "Gray Sky", Settings.GraySky, function(v) Settings.GraySky = v; applyGraySky() end)
Vis:Toggle("Stretch", "Stretch Axis", Settings.Stretch, function(v) Settings.Stretch = v; applyStretch() end)
Vis:Slider("StretchY", "Stretch Amount", 0.3, 1, Settings.StretchY, 2, "", function(v) Settings.StretchY = v end)
Vis:Buttons({
    { "4:3",   function() Options.StretchY:Set(0.75) end },
    { "Reset", function() Options.StretchY:Set(1) end },
})

local Cfg = FpsTab:Right("Config")
local statusLabel = Cfg:Label(isfile and isfile(CFG) and "Saved config loaded" or "No saved config yet")
local function doSave()
    local ok = saveSettings()
    statusLabel.Text = ok and ("Saved at " .. os.date("%H:%M:%S")) or "Save failed (no writefile)"
    notify(ok and "Settings saved" or "Save failed (executor has no writefile)", 3)
end
local function doRejoin()
    saveSettings()
    notify("Rejoining...", 3)
    rejoin()
end
Cfg:Button("Save Settings", doSave)
Cfg:Button("Rejoin Roblox", doRejoin)

---------------------------------------------------------------- screen buttons + FPS counter
local function screenButton(text, anchor, pos, size, textSize, cb)
    local b = new("TextButton", { Text = text, AnchorPoint = anchor, Position = pos, Size = size,
        BackgroundColor3 = MAIN, TextColor3 = TEXT, Font = FONT, TextSize = textSize or 15, AutoButtonColor = false,
        Parent = gui }, { corner(8), stroke(RED, 2) })
    pressFx(b, MAIN)
    b.Activated:Connect(function() safe(cb) end)
    return b
end

screenButton("FPS", Vector2.new(0, 0.5), UDim2.new(0, 10, 0.5, 0), UDim2.fromOffset(60, 60), 18,
    function() setMenu(not menuOpen) end)
screenButton("Save Settings", Vector2.new(1, 1), UDim2.new(1, -12, 1, -58), UDim2.fromOffset(150, 40), 15, doSave)
screenButton("Rejoin Roblox", Vector2.new(1, 1), UDim2.new(1, -12, 1, -12), UDim2.fromOffset(150, 40), 15, doRejoin)

local fpsLabel = new("TextLabel", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 6),
    Size = UDim2.fromOffset(150, 26), BackgroundColor3 = BG, BackgroundTransparency = 0.15, TextColor3 = RED,
    Font = FONT, TextSize = 15, Text = "-- FPS", Parent = gui }, { corner(6), stroke(RED, 1.5) })

local frames, last = 0, os.clock()
keep(RunService.RenderStepped:Connect(function()
    frames += 1
    local now = os.clock()
    if now - last >= 0.5 then
        local fps = math.floor(frames / (now - last) + 0.5)
        local okPing, ping = pcall(function() return LP:GetNetworkPing() * 1000 end)
        fpsLabel.Text = ("%d FPS  |  %d ms"):format(fps, okPing and math.floor(ping + 0.5) or 0)
        frames, last = 0, now
    end
end))

-- PC: Right Shift also opens the menu
keep(UIS.InputBegan:Connect(function(i, processed)
    if not processed and i.KeyCode == Enum.KeyCode.RightShift then setMenu(not menuOpen) end
end))

---------------------------------------------------------------- Menu tab
local function unload()
    Settings.NoTextures, Settings.GraySky, Settings.Stretch, Settings.NoGrass, Settings.FpsUnlock = false, false, false, false, false
    pcall(applyAll)
    for _, c in ipairs(conns) do c:Disconnect() end
    gui:Destroy()
    getgenv().AdeleFPSUnload = nil
end
getgenv().AdeleFPSUnload = unload

local Iface = MenuTab:Left("Interface")
Iface:Toggle("ShowFps", "FPS Counter", true, function(v) fpsLabel.Visible = v end)
Iface:Toggle("ShowScreenBtns", "Save / Rejoin buttons", true, function(v)
    for _, c in ipairs(gui:GetChildren()) do
        if c:IsA("TextButton") and (c.Text == "Save Settings" or c.Text == "Rejoin Roblox") then c.Visible = v end
    end
end)
Iface:Label("PC: Right Shift opens the menu. Mobile: tap the FPS button on the left.")
local Danger = MenuTab:Right("Script")
Danger:Button("Unload Script", unload)

selectTab(tabs[1])

-- tell the user which features their executor can't run
local missing = {}
if not setfpscap then table.insert(missing, "setfpscap (FPS Unlocker)") end
if not hiddenSet then table.insert(missing, "sethiddenproperty (Grass Remover)") end
if not writefile then table.insert(missing, "writefile (Save Settings)") end
if not queueTp then table.insert(missing, "queue_on_teleport (auto-run on rejoin)") end
if #missing > 0 then notify("Executor is missing: " .. table.concat(missing, ", "), 10) end

safe(applyAll)
notify("FPS Menu loaded", 3)
