-- SLATE: status bar (FPS / average FPS / ping / clock) + animated near-fullscreen menu with ranked tabs.
-- Target: Roblox executors (written for Delta). Plain Luau, no external dependencies.
-- Optional executor APIs used if present: gethui, cloneref, writefile/isfile/getcustomasset (tab icon images only).

-- Optional tab icon images. Key = tab name, value = direct URL of a PNG. Empty = letter badges are used.
-- Roblox cannot load a local image by itself; with writefile + getcustomasset the script downloads and shows it.
local TAB_ICON_URLS = {
    -- Pawn = "https://example.invalid/pawn.png",
}

local env = (getgenv and getgenv()) or _G
if env.SlateUI and type(env.SlateUI.Unload) == "function" then pcall(env.SlateUI.Unload) end

local cloneref = cloneref or function(o) return o end
local function svc(n) return cloneref(game:GetService(n)) end
local Players          = svc("Players")
local RunService       = svc("RunService")
local TweenService     = svc("TweenService")
local UserInputService = svc("UserInputService")
local Stats            = svc("Stats")
local CoreGui          = svc("CoreGui")
local LocalPlayer      = Players.LocalPlayer

---------------------------------------------------------------- theme
local C = {
    side   = Color3.fromRGB(11, 11, 13),
    bar    = Color3.fromRGB(30, 30, 34),
    card   = Color3.fromRGB(17, 17, 20),
    line   = Color3.fromRGB(40, 40, 46),
    hover  = Color3.fromRGB(26, 26, 30),
    off    = Color3.fromRGB(56, 56, 62),
    text   = Color3.fromRGB(245, 245, 247),
    muted  = Color3.fromRGB(140, 140, 150),
    dark   = Color3.fromRGB(10, 10, 12),
    good   = Color3.fromRGB(110, 225, 150),
    warn   = Color3.fromRGB(255, 200, 90),
    bad    = Color3.fromRGB(255, 100, 110),
}
local accent = Color3.fromRGB(235, 235, 240)
local accentFns = {}
local function bindAccent(fn) fn(accent); accentFns[#accentFns + 1] = fn end
local function setAccent(c)
    accent = c
    for _, fn in ipairs(accentFns) do fn(c) end
end

---------------------------------------------------------------- helpers
local conns = {}
local function track(c) conns[#conns + 1] = c; return c end

local function new(class, props, children)
    local o = Instance.new(class)
    if o:IsA("GuiObject") then o.BorderSizePixel = 0 end
    for k, v in pairs(props or {}) do
        if k ~= "Parent" then o[k] = v end
    end
    for _, ch in ipairs(children or {}) do ch.Parent = o end
    if props and props.Parent then o.Parent = props.Parent end
    return o
end

local function corner(r) return new("UICorner", { CornerRadius = UDim.new(0, r) }) end
local function stroke(color, th, tr)
    return new("UIStroke", { Color = color, Thickness = th or 1, Transparency = tr or 0,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
end

local function text(p)
    p.BackgroundTransparency = 1
    p.Font = p.Font or Enum.Font.Gotham
    p.TextColor3 = p.TextColor3 or C.text
    p.TextSize = p.TextSize or 14
    p.TextXAlignment = p.TextXAlignment or Enum.TextXAlignment.Left
    return new("TextLabel", p)
end

local function tw(obj, t, props, style, dir)
    local tween = TweenService:Create(obj,
        TweenInfo.new(t, style or Enum.EasingStyle.Quint, dir or Enum.EasingDirection.Out), props)
    tween:Play()
    return tween
end

local function rgb(c)
    return string.format("rgb(%d,%d,%d)", math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5))
end

---------------------------------------------------------------- gui root
local gui = new("ScreenGui", { Name = "SlateUI", ResetOnSpawn = false, IgnoreGuiInset = true,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 999 })
do
    local parented = false
    if gethui then
        local ok, root = pcall(gethui)
        if ok and root then parented = pcall(function() gui.Parent = root end) end
    end
    if not parented then parented = pcall(function() gui.Parent = CoreGui end) end
    if not parented then gui.Parent = LocalPlayer:WaitForChild("PlayerGui") end
end

local function Unload()
    for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
    table.clear(conns)
    if gui then gui:Destroy() end
    env.SlateUI = nil
end
env.SlateUI = { Unload = Unload }

---------------------------------------------------------------- live stats
local HISTORY_LEN, AVG_WINDOW = 60, 40       -- 60 samples * 0.25 s = 15 s graph, 40 samples = 10 s average
local history = {}
local cur, avg, mn, mx = 0, 0, 0, 0
local pingMs = nil

local pingItem
pcall(function() pingItem = Stats.Network.ServerStatsItem["Data Ping"] end)
local function readPing()
    if not pingItem then return nil end
    local ok, v = pcall(function() return pingItem:GetValue() end)
    if ok and type(v) == "number" and v >= 0 then return v end
    return nil
end

local function fpsColor(v) return v >= 55 and C.good or (v >= 30 and C.warn or C.bad) end
local function pingColor(v) return v <= 80 and C.good or (v <= 150 and C.warn or C.bad) end

---------------------------------------------------------------- status bar
local Bar = new("Frame", { Name = "Bar", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, -70),
    Size = UDim2.fromOffset(0, 38), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = C.bar,
    ZIndex = 20, Parent = gui }, {
    corner(12), stroke(C.line, 1),
    new("UIPadding", { PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 6) }),
    new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center,
        Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder }),
})

local order = 0
local function nextOrder() order = order + 1; return order end

local dot = new("Frame", { Size = UDim2.fromOffset(8, 8), BackgroundColor3 = accent, LayoutOrder = nextOrder(), Parent = Bar }, { corner(4) })
bindAccent(function(c) dot.BackgroundColor3 = c end)
TweenService:Create(dot, TweenInfo.new(1.1, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
    { BackgroundTransparency = 0.75 }):Play()

local brand = text({ Size = UDim2.fromOffset(46, 38), Text = "SLATE", Font = Enum.Font.GothamBold, TextSize = 13,
    LayoutOrder = nextOrder(), Parent = Bar })
bindAccent(function(c) brand.TextColor3 = c end)

local function barItem(width)
    local sep = new("Frame", { Size = UDim2.fromOffset(1, 16), BackgroundColor3 = C.line, LayoutOrder = nextOrder(), Parent = Bar })
    local lbl = text({ Size = UDim2.fromOffset(width, 38), RichText = true, Font = Enum.Font.GothamMedium, TextSize = 13,
        Text = "", LayoutOrder = nextOrder(), Parent = Bar })
    return { sep = sep, lbl = lbl }
end
local fpsItem, avgItem, pingItemUi, timeItem = barItem(64), barItem(72), barItem(94), barItem(52)

local function richStat(name, value, color)
    return string.format('<font color="%s">%s</font> <font color="%s"><b>%s</b></font>', rgb(C.muted), name, rgb(color), value)
end

local menuBtn = new("TextButton", { Size = UDim2.fromOffset(30, 26), BackgroundColor3 = Color3.fromRGB(46, 46, 52),
    Text = "", AutoButtonColor = false, LayoutOrder = nextOrder(), Parent = Bar }, { corner(8) })
local menuLines = {}
for i = 0, 2 do
    menuLines[#menuLines + 1] = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, (i - 1) * 5),
        Size = UDim2.fromOffset(14, 2), BackgroundColor3 = C.text, Parent = menuBtn }, { corner(1) })
end

local menuOpen = false
local function paintMenuBtn(hover)
    local bg = menuOpen and accent or (hover and Color3.fromRGB(66, 66, 74) or Color3.fromRGB(46, 46, 52))
    tw(menuBtn, 0.18, { BackgroundColor3 = bg })
    for _, l in ipairs(menuLines) do tw(l, 0.18, { BackgroundColor3 = menuOpen and C.dark or C.text }) end
end
track(menuBtn.MouseEnter:Connect(function() paintMenuBtn(true) end))
track(menuBtn.MouseLeave:Connect(function() paintMenuBtn(false) end))
bindAccent(function() paintMenuBtn(false) end)

-- drag the bar by its body
local barDraggable = true
do
    local dragging, dragStart, startPos
    track(Bar.InputBegan:Connect(function(input)
        if not barDraggable then return end
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging, dragStart, startPos = true, input.Position, Bar.Position
            local ch; ch = input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then dragging = false; ch:Disconnect() end
            end)
        end
    end))
    track(UserInputService.InputChanged:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            local d = input.Position - dragStart
            Bar.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
        end
    end))
end
local BAR_HOME = UDim2.new(0.5, 0, 0, 12)
tw(Bar, 0.7, { Position = BAR_HOME }, Enum.EasingStyle.Back)

---------------------------------------------------------------- menu shell
local Backdrop = new("TextButton", { Name = "Backdrop", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0),
    BackgroundTransparency = 1, Text = "", AutoButtonColor = false, Visible = false, ZIndex = 5, Parent = gui })

local Menu = new("CanvasGroup", { Name = "Menu", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 22),
    Size = UDim2.new(0.94, 0, 0.9, -30), BackgroundColor3 = Color3.new(0, 0, 0), GroupTransparency = 1, Visible = false,
    ZIndex = 10, Parent = gui }, { corner(16), stroke(C.line, 1) })
local menuScale = new("UIScale", { Scale = 0.92, Parent = Menu })

local Sidebar = new("Frame", { Size = UDim2.new(0, 230, 1, 0), BackgroundColor3 = C.side, Parent = Menu })
new("Frame", { Position = UDim2.new(1, -1, 0, 0), Size = UDim2.new(0, 1, 1, 0), BackgroundColor3 = C.line, Parent = Sidebar })
local sideTitle = text({ Position = UDim2.fromOffset(22, 16), Size = UDim2.new(1, -44, 0, 26), Text = "SLATE",
    Font = Enum.Font.GothamBold, TextSize = 22, Parent = Sidebar })
text({ Position = UDim2.fromOffset(22, 42), Size = UDim2.new(1, -44, 0, 16), Text = "tabs  -  baddest to goodest",
    TextSize = 11, TextColor3 = C.muted, Parent = Sidebar })

local TAB_H, TAB_GAP = 58, 8
local function tabY(i) return 8 + (i - 1) * (TAB_H + TAB_GAP) end
local tabScroll = new("ScrollingFrame", { Position = UDim2.fromOffset(0, 72), Size = UDim2.new(1, -1, 1, -72),
    BackgroundTransparency = 1, ScrollBarThickness = 0, CanvasSize = UDim2.fromOffset(0, tabY(5)), Parent = Sidebar })

local Content = new("CanvasGroup", { Position = UDim2.fromOffset(231, 0), Size = UDim2.new(1, -231, 1, 0),
    BackgroundTransparency = 1, Parent = Menu })
local eyebrow = text({ Position = UDim2.fromOffset(24, 18), Size = UDim2.new(1, -90, 0, 14), Text = "", TextSize = 11,
    Font = Enum.Font.GothamBold, TextColor3 = C.muted, Parent = Content })
local title = text({ Position = UDim2.fromOffset(24, 34), Size = UDim2.new(1, -90, 0, 34), Text = "", TextSize = 28,
    Font = Enum.Font.GothamBold, Parent = Content })
local desc = text({ Position = UDim2.fromOffset(24, 68), Size = UDim2.new(1, -90, 0, 18), Text = "", TextSize = 13,
    TextColor3 = C.muted, Parent = Content })
local pagesFrame = new("Frame", { Position = UDim2.fromOffset(0, 100), Size = UDim2.new(1, 0, 1, -100),
    BackgroundTransparency = 1, Parent = Content })

local closeBtn = new("TextButton", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -18, 0, 16), Size = UDim2.fromOffset(36, 36),
    BackgroundColor3 = C.hover, Text = "X", Font = Enum.Font.GothamBold, TextSize = 14, TextColor3 = C.text,
    AutoButtonColor = false, ZIndex = 12, Parent = Menu }, { corner(10) })
track(closeBtn.MouseEnter:Connect(function() tw(closeBtn, 0.15, { BackgroundColor3 = C.bad }) end))
track(closeBtn.MouseLeave:Connect(function() tw(closeBtn, 0.15, { BackgroundColor3 = C.hover }) end))

---------------------------------------------------------------- reusable components
local function newPage()
    return new("ScrollingFrame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ScrollBarThickness = 3,
        ScrollBarImageColor3 = C.off, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
        Visible = false, Parent = pagesFrame }, {
        new("UIListLayout", { Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder }),
        new("UIPadding", { PaddingLeft = UDim.new(0, 24), PaddingRight = UDim.new(0, 24), PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 24) }),
    })
end

local function Row(parent, ord, height)
    return new("Frame", { Size = UDim2.new(1, 0, 0, height or 56), BackgroundColor3 = C.card, LayoutOrder = ord, Parent = parent },
        { corner(10), stroke(C.line, 1) })
end

local function rowText(row, titleText, subText)
    text({ Position = UDim2.fromOffset(16, subText and 10 or 18), Size = UDim2.new(1, -190, 0, 18), Text = titleText,
        Font = Enum.Font.GothamMedium, TextSize = 14, Parent = row })
    if subText then
        text({ Position = UDim2.fromOffset(16, 29), Size = UDim2.new(1, -190, 0, 16), Text = subText, TextSize = 11,
            TextColor3 = C.muted, Parent = row })
    end
end

local function Toggle(parent, ord, titleText, subText, default, cb)
    local row = Row(parent, ord)
    rowText(row, titleText, subText)
    local sw = new("TextButton", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -16, 0.5, 0), Size = UDim2.fromOffset(46, 24),
        Text = "", AutoButtonColor = false, BackgroundColor3 = C.off, Parent = row }, { corner(12) })
    local knob = new("Frame", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 3, 0.5, 0), Size = UDim2.fromOffset(18, 18),
        BackgroundColor3 = C.text, Parent = sw }, { corner(9) })
    local state = default
    local function render(animate)
        local pos = state and UDim2.new(1, -21, 0.5, 0) or UDim2.new(0, 3, 0.5, 0)
        local col = state and accent or C.off
        if animate then
            tw(knob, 0.2, { Position = pos }, Enum.EasingStyle.Back)
            tw(sw, 0.2, { BackgroundColor3 = col })
        else
            knob.Position, sw.BackgroundColor3 = pos, col
        end
    end
    render(false)
    bindAccent(function() render(false) end)
    track(sw.Activated:Connect(function() state = not state; render(true); cb(state) end))
    cb(state)
end

local function Action(parent, ord, titleText, subText, chipText, danger, cb)
    local row = Row(parent, ord)
    rowText(row, titleText, subText)
    local chip = new("TextButton", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -16, 0.5, 0), Size = UDim2.fromOffset(132, 30),
        Text = chipText, Font = Enum.Font.GothamBold, TextSize = 12, AutoButtonColor = false, Parent = row }, { corner(8) })
    local function paint(h)
        if danger then
            chip.BackgroundColor3 = h and C.bad or Color3.fromRGB(150, 60, 68); chip.TextColor3 = C.text
        else
            chip.BackgroundColor3 = accent; chip.TextColor3 = C.dark; chip.BackgroundTransparency = h and 0.15 or 0
        end
    end
    paint(false)
    bindAccent(function() paint(false) end)
    track(chip.MouseEnter:Connect(function() paint(true) end))
    track(chip.MouseLeave:Connect(function() paint(false) end))
    track(chip.Activated:Connect(function() cb(chip) end))
    return chip
end

---------------------------------------------------------------- pages
-- Pawn: live stats
local pawnPage = newPage()
local statValues = {}
do
    local grid = new("Frame", { Size = UDim2.new(1, 0, 0, 84), BackgroundTransparency = 1, LayoutOrder = 1, Parent = pawnPage },
        { new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder }) })
    for i, name in ipairs({ "FPS", "AVERAGE (10 s)", "MIN / MAX (15 s)", "PING" }) do
        local card = new("Frame", { Size = UDim2.new(0.25, -8, 1, 0), BackgroundColor3 = C.card, LayoutOrder = i, Parent = grid },
            { corner(10), stroke(C.line, 1) })
        text({ Position = UDim2.fromOffset(14, 12), Size = UDim2.new(1, -28, 0, 14), Text = name, TextSize = 10,
            Font = Enum.Font.GothamBold, TextColor3 = C.muted, Parent = card })
        statValues[i] = text({ Position = UDim2.fromOffset(14, 34), Size = UDim2.new(1, -28, 0, 36), Text = "--", TextSize = 24,
            Font = Enum.Font.GothamBold, TextScaled = false, Parent = card })
    end
end

local graphBars, graphScale = {}, nil
do
    local card = Row(pawnPage, 2, 220)
    text({ Position = UDim2.fromOffset(16, 12), Size = UDim2.new(0.5, 0, 0, 16), Text = "FPS history (15 s)", Font = Enum.Font.GothamMedium,
        TextSize = 13, Parent = card })
    graphScale = text({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -16, 0, 12), Size = UDim2.new(0.5, 0, 0, 16), Text = "",
        TextSize = 11, TextColor3 = C.muted, TextXAlignment = Enum.TextXAlignment.Right, Parent = card })
    local plot = new("Frame", { Position = UDim2.fromOffset(16, 40), Size = UDim2.new(1, -32, 1, -56), BackgroundTransparency = 1,
        ClipsDescendants = true, Parent = card })
    for i = 1, HISTORY_LEN do
        local b = new("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new((i - 1) / HISTORY_LEN, 1, 1, 0),
            Size = UDim2.new(1 / HISTORY_LEN, -2, 0.02, 0), Visible = false, Parent = plot }, { corner(2) })
        bindAccent(function(c) b.BackgroundColor3 = c end)
        graphBars[i] = b
    end
end

-- Knight: bar options
local knightPage = newPage()
Toggle(knightPage, 1, "FPS", "Current frames per second", true, function(v) fpsItem.lbl.Visible = v; fpsItem.sep.Visible = v end)
Toggle(knightPage, 2, "Average FPS", "Mean of the last 10 seconds", true, function(v) avgItem.lbl.Visible = v; avgItem.sep.Visible = v end)
Toggle(knightPage, 3, "Ping", "Roblox 'Data Ping' in milliseconds", true, function(v) pingItemUi.lbl.Visible = v; pingItemUi.sep.Visible = v end)
Toggle(knightPage, 4, "Clock", "Local time, 24 h", true, function(v) timeItem.lbl.Visible = v; timeItem.sep.Visible = v end)
Toggle(knightPage, 5, "Draggable bar", "Drag the bar anywhere on screen", true, function(v) barDraggable = v end)

-- Queen: theme
local queenPage = newPage()
do
    local presets = {
        { "Frost",  Color3.fromRGB(235, 235, 240) }, { "Ice",    Color3.fromRGB(120, 180, 255) },
        { "Mint",   Color3.fromRGB(110, 225, 170) }, { "Gold",   Color3.fromRGB(255, 200, 90) },
        { "Rose",   Color3.fromRGB(255, 110, 140) }, { "Violet", Color3.fromRGB(170, 130, 255) },
    }
    local row = Row(queenPage, 1, 96)
    text({ Position = UDim2.fromOffset(16, 10), Size = UDim2.new(1, -32, 0, 18), Text = "Accent color", Font = Enum.Font.GothamMedium, TextSize = 14, Parent = row })
    text({ Position = UDim2.fromOffset(16, 29), Size = UDim2.new(1, -32, 0, 16), Text = "Used by the bar, toggles, graph and tab indicator", TextSize = 11, TextColor3 = C.muted, Parent = row })
    local swatches = {}
    for i, p in ipairs(presets) do
        local s = new("TextButton", { Position = UDim2.fromOffset(16 + (i - 1) * 46, 52), Size = UDim2.fromOffset(34, 34), Text = "",
            AutoButtonColor = false, BackgroundColor3 = p[2], Parent = row }, { corner(17) })
        local ring = stroke(C.text, 2, i == 1 and 0 or 1); ring.Parent = s
        swatches[i] = ring
        track(s.Activated:Connect(function()
            for j, r in ipairs(swatches) do tw(r, 0.2, { Transparency = j == i and 0 or 1 }) end
            setAccent(p[2])
        end))
    end
end

-- King: settings
local kingPage = newPage()
local menuKey = Enum.KeyCode.RightShift
local rebinding = false
local keyChip
keyChip = Action(kingPage, 1, "Menu key", "Click, then press the key you want (Esc cancels)", menuKey.Name, false, function(chip)
    rebinding = true
    chip.Text = "press a key..."
end)
Action(kingPage, 2, "Reset bar position", "Put the bar back at the top center", "Reset", false, function()
    tw(Bar, 0.5, { Position = BAR_HOME }, Enum.EasingStyle.Back)
end)
Action(kingPage, 3, "Unload SLATE", "Removes the bar and the menu completely", "Unload", true, function() Unload() end)

---------------------------------------------------------------- tabs
local tabs = {
    { name = "Pawn",   letter = "P", sub = "Baddest", shade = Color3.fromRGB(95, 95, 102),   eyebrow = "PAWN  -  BADDEST",
      title = "Stats", desc = "Live frame rate and latency.", page = pawnPage },
    { name = "Knight", letter = "N", sub = "Mid",     shade = Color3.fromRGB(140, 140, 148), eyebrow = "KNIGHT  -  MID",
      title = "Bar", desc = "Choose what the top bar shows.", page = knightPage },
    { name = "Queen",  letter = "Q", sub = "Strong",  shade = Color3.fromRGB(190, 190, 198), eyebrow = "QUEEN  -  STRONG",
      title = "Theme", desc = "Pick the accent color.", page = queenPage },
    { name = "King",   letter = "K", sub = "Goodest", shade = Color3.fromRGB(245, 245, 247), eyebrow = "KING  -  GOODEST",
      title = "Settings", desc = "Keybind and housekeeping.", page = kingPage },
}

local indicator = new("Frame", { Position = UDim2.fromOffset(0, tabY(1) + 14), Size = UDim2.fromOffset(3, 30), BackgroundColor3 = accent, Parent = tabScroll }, { corner(2) })
bindAccent(function(c) indicator.BackgroundColor3 = c end)

local current, switchToken = 0, 0
local function selectTab(i, instant)
    if i == current then return end
    current = i
    switchToken = switchToken + 1
    local tok = switchToken
    for j, t in ipairs(tabs) do
        local sel = j == i
        tw(t.btn, 0.2, { BackgroundTransparency = sel and 0 or 1 })
        tw(t.nameLbl, 0.2, { TextColor3 = sel and C.text or C.muted })
    end
    tw(indicator, 0.4, { Position = UDim2.fromOffset(0, tabY(i) + 14) }, Enum.EasingStyle.Back)
    local function show()
        for j, t in ipairs(tabs) do t.page.Visible = j == i end
        eyebrow.Text, title.Text, desc.Text = tabs[i].eyebrow, tabs[i].title, tabs[i].desc
        Content.Position = UDim2.fromOffset(255, 0)
        tw(Content, 0.35, { GroupTransparency = 0, Position = UDim2.fromOffset(231, 0) })
    end
    if instant then
        show()
    else
        tw(Content, 0.12, { GroupTransparency = 1 })
        task.delay(0.12, function() if switchToken == tok and gui.Parent then show() end end)
    end
end

for i, t in ipairs(tabs) do
    local btn = new("TextButton", { Name = t.name, Position = UDim2.new(0, 12, 0, tabY(i)), Size = UDim2.new(1, -24, 0, TAB_H),
        BackgroundColor3 = C.hover, BackgroundTransparency = 1, Text = "", AutoButtonColor = false, Parent = tabScroll }, { corner(12) })
    local badge = new("Frame", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 10, 0.5, 0), Size = UDim2.fromOffset(38, 38),
        BackgroundColor3 = t.shade, Parent = btn }, { corner(19) })
    local letter = text({ Size = UDim2.fromScale(1, 1), Text = t.letter, Font = Enum.Font.GothamBold, TextSize = 16, TextColor3 = C.dark,
        TextXAlignment = Enum.TextXAlignment.Center, Parent = badge })
    t.nameLbl = text({ Position = UDim2.fromOffset(58, 10), Size = UDim2.new(1, -66, 0, 20), Text = t.name, Font = Enum.Font.GothamBold,
        TextSize = 15, TextColor3 = C.muted, Parent = btn })
    text({ Position = UDim2.fromOffset(58, 30), Size = UDim2.new(1, -66, 0, 16), Text = t.sub, TextSize = 11, TextColor3 = C.muted, Parent = btn })
    t.btn, t.badge, t.letter = btn, badge, letter

    track(btn.MouseEnter:Connect(function() if current ~= i then tw(btn, 0.15, { BackgroundTransparency = 0.6 }) end end))
    track(btn.MouseLeave:Connect(function() if current ~= i then tw(btn, 0.15, { BackgroundTransparency = 1 }) end end))
    track(btn.Activated:Connect(function() selectTab(i) end))

    local url = TAB_ICON_URLS[t.name]
    if url and writefile and isfile and getcustomasset then
        task.spawn(function()
            local file = "slate_" .. string.lower(t.name) .. ".png"
            local ok, asset = pcall(function()
                if not isfile(file) then writefile(file, game:HttpGet(url)) end
                return getcustomasset(file)
            end)
            if ok and asset and badge.Parent then
                letter.Visible = false
                new("ImageLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Image = asset, Parent = badge })
            end
        end)
    end
end

---------------------------------------------------------------- open / close
local openToken = 0
local function setMenu(open)
    if open == menuOpen then return end
    menuOpen = open
    openToken = openToken + 1
    local tok = openToken
    paintMenuBtn(false)
    if open then
        Backdrop.Visible, Menu.Visible = true, true
        menuScale.Scale, Menu.GroupTransparency = 0.92, 1
        tw(Backdrop, 0.3, { BackgroundTransparency = 0.45 })
        tw(menuScale, 0.45, { Scale = 1 }, Enum.EasingStyle.Back)
        tw(Menu, 0.25, { GroupTransparency = 0 })
        for i, t in ipairs(tabs) do
            t.btn.Position = UDim2.new(0, -40, 0, tabY(i))
            task.delay(0.08 + i * 0.06, function()
                if openToken == tok then tw(t.btn, 0.45, { Position = UDim2.new(0, 12, 0, tabY(i)) }, Enum.EasingStyle.Back) end
            end)
        end
    else
        tw(Backdrop, 0.25, { BackgroundTransparency = 1 })
        tw(menuScale, 0.25, { Scale = 0.94 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
        tw(Menu, 0.22, { GroupTransparency = 1 })
        task.delay(0.28, function()
            if openToken == tok and gui.Parent then Backdrop.Visible, Menu.Visible = false, false end
        end)
    end
end
local function toggleMenu() setMenu(not menuOpen) end

track(menuBtn.Activated:Connect(toggleMenu))
track(closeBtn.Activated:Connect(function() setMenu(false) end))
track(Backdrop.Activated:Connect(function() setMenu(false) end))

track(UserInputService.InputBegan:Connect(function(input, processed)
    if rebinding then
        if input.UserInputType == Enum.UserInputType.Keyboard then
            rebinding = false
            if input.KeyCode ~= Enum.KeyCode.Escape then menuKey = input.KeyCode end
            if keyChip then keyChip.Text = menuKey.Name end
        end
        return
    end
    if processed then return end
    if input.KeyCode == menuKey then toggleMenu() end
end))

selectTab(1, true)

---------------------------------------------------------------- stats loop
local function refresh()
    local n = #history
    local sum, cnt = 0, 0
    for i = math.max(1, n - AVG_WINDOW + 1), n do sum = sum + history[i]; cnt = cnt + 1 end
    avg = cnt > 0 and sum / cnt or 0
    mn, mx = math.huge, 0
    for i = 1, n do
        if history[i] < mn then mn = history[i] end
        if history[i] > mx then mx = history[i] end
    end
    if n == 0 then mn = 0 end
    pingMs = readPing()

    local fpsTxt = tostring(math.floor(cur + 0.5))
    local avgTxt = tostring(math.floor(avg + 0.5))
    local pingTxt = pingMs and (tostring(math.floor(pingMs + 0.5)) .. "ms") or "--"
    local pingCol = pingMs and pingColor(pingMs) or C.muted

    fpsItem.lbl.Text = richStat("FPS", fpsTxt, fpsColor(cur))
    avgItem.lbl.Text = richStat("AVG", avgTxt, fpsColor(avg))
    pingItemUi.lbl.Text = richStat("PING", pingTxt, pingCol)
    timeItem.lbl.Text = richStat("", os.date("%H:%M"), C.text)

    statValues[1].Text, statValues[1].TextColor3 = fpsTxt, fpsColor(cur)
    statValues[2].Text, statValues[2].TextColor3 = avgTxt, fpsColor(avg)
    statValues[3].Text = math.floor(mn + 0.5) .. " / " .. math.floor(mx + 0.5)
    statValues[4].Text, statValues[4].TextColor3 = pingTxt, pingCol

    local top = math.max(60, math.ceil(mx / 30) * 30)
    graphScale.Text = "0 - " .. top .. " fps"
    for i = 1, HISTORY_LEN do
        local v = history[n - HISTORY_LEN + i]
        local b = graphBars[i]
        if v then
            b.Visible = true
            b.Size = UDim2.new(1 / HISTORY_LEN, -2, math.clamp(v / top, 0.02, 1), 0)
        else
            b.Visible = false
        end
    end
end

local frames, acc = 0, 0
track(RunService.Heartbeat:Connect(function(dt)
    frames, acc = frames + 1, acc + dt
    if acc >= 0.25 then
        cur = frames / acc
        frames, acc = 0, 0
        history[#history + 1] = cur
        if #history > HISTORY_LEN then table.remove(history, 1) end
        refresh()
    end
end))
refresh()
