-- Antiware bar v3
-- Top status bar: FPS (with live graph), ping, optimize progress, FPS unlock.
-- Animated intro/outro, color-coded stats, draggable. Tap the bar for the menu.
-- RightShift hides/shows the bar.
-- Re-executing the script replaces the old instance.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local Stats = game:GetService("Stats")

if not game:IsLoaded() then game.Loaded:Wait() end

-- ====== settings ======
local CFG = {
	AutoOptimize = true,
	UnlockFPS = true,
	FpsCap = 9999,
	ToggleKey = Enum.KeyCode.RightShift,
	TopOffset = 28,        -- distance from the top of the screen
	GraphSamples = 28,

	Bar = Color3.fromRGB(34, 34, 37),          -- dark grey
	BarHover = Color3.fromRGB(44, 44, 48),
	Stroke = Color3.fromRGB(66, 66, 72),
	StrokeHover = Color3.fromRGB(120, 120, 128),
	Text = Color3.fromRGB(236, 236, 232),      -- dark white
	Muted = Color3.fromRGB(144, 144, 150),
	Good = Color3.fromRGB(118, 222, 146),
	Warn = Color3.fromRGB(240, 202, 98),
	Bad = Color3.fromRGB(236, 104, 104),
}

-- ====== single instance ======
local env = (getgenv and getgenv()) or _G
if env.__ANTIWARE then
	pcall(function()
		for _, c in ipairs(env.__ANTIWARE.conns) do c:Disconnect() end
		env.__ANTIWARE.gui:Destroy()
	end)
end
local conns = {}
env.__ANTIWARE = { conns = conns }
local function track(c) conns[#conns + 1] = c return c end

local function tween(obj, t, props, style, dir)
	local tw = TweenService:Create(obj, TweenInfo.new(t,
		style or Enum.EasingStyle.Quint, dir or Enum.EasingDirection.Out), props)
	tw:Play()
	return tw
end

-- ====== FPS unlock ======
local function unlockFps(cap)
	local g = (getgenv and getgenv()) or {}
	local setter = g.setfpscap or g.set_fps_cap or setfpscap or set_fps_cap
		or (syn and syn.set_fps_cap)
	if not setter then return false end
	return (pcall(setter, cap or CFG.FpsCap))
end

-- ====== UI ======
local function getGuiParent()
	if gethui then
		local ok, h = pcall(gethui)
		if ok and h then return h end
	end
	local ok, core = pcall(function() return game:GetService("CoreGui") end)
	if ok and core then return core end
	return Players.LocalPlayer:WaitForChild("PlayerGui")
end

local gui = Instance.new("ScreenGui")
gui.Name = "AntiwareBar"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 999
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
if syn and syn.protect_gui then pcall(syn.protect_gui, gui) end
gui.Parent = getGuiParent()
env.__ANTIWARE.gui = gui

local restY = CFG.TopOffset
local bar = Instance.new("CanvasGroup")
bar.Name = "Bar"
bar.AnchorPoint = Vector2.new(0.5, 0)
bar.Position = UDim2.new(0.5, 0, 0, -70)       -- starts off screen, slides in
bar.Size = UDim2.new(0.62, 0, 0, 38)
bar.BackgroundColor3 = CFG.Bar
bar.BorderSizePixel = 0
bar.GroupTransparency = 1
bar.Parent = gui

local sizeLimit = Instance.new("UISizeConstraint")
sizeLimit.MinSize = Vector2.new(520, 38)
sizeLimit.MaxSize = Vector2.new(900, 38)
sizeLimit.Parent = bar

local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 10)
corner.Parent = bar

local stroke = Instance.new("UIStroke")
stroke.Color = CFG.Stroke
stroke.Thickness = 1
stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
stroke.Parent = bar

-- subtle vertical sheen
local sheen = Instance.new("UIGradient")
sheen.Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(200, 200, 205))
sheen.Rotation = 90
sheen.Parent = bar

local function label(parent, text, size, color, font)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.AutomaticSize = Enum.AutomaticSize.X
	l.Size = UDim2.new(0, 0, 1, 0)
	l.Font = font or Enum.Font.Gotham
	l.TextSize = size
	l.TextColor3 = color
	l.Text = text
	l.Parent = parent
	return l
end

local function row(parent, name, alignX, anchorX, posX)
	local f = Instance.new("Frame")
	f.Name = name
	f.BackgroundTransparency = 1
	f.AnchorPoint = Vector2.new(anchorX, 0.5)
	f.Position = posX
	f.Size = UDim2.new(0, 0, 1, -2)
	f.AutomaticSize = Enum.AutomaticSize.X
	f.Parent = parent
	local lay = Instance.new("UIListLayout")
	lay.FillDirection = Enum.FillDirection.Horizontal
	lay.HorizontalAlignment = alignX
	lay.VerticalAlignment = Enum.VerticalAlignment.Center
	lay.Padding = UDim.new(0, 7)
	lay.SortOrder = Enum.SortOrder.LayoutOrder
	lay.Parent = f
	return f
end

-- left: pulsing dot, title, status
local left = row(bar, "Left", Enum.HorizontalAlignment.Left, 0, UDim2.new(0, 16, 0.5, -1))

local dot = Instance.new("Frame")
dot.Size = UDim2.new(0, 9, 0, 9)
dot.BackgroundColor3 = CFG.Good
dot.BorderSizePixel = 0
dot.LayoutOrder = 1
dot.Parent = left
Instance.new("UICorner", dot).CornerRadius = UDim.new(1, 0)

local title = label(left, "Antiware", 15, CFG.Text, Enum.Font.GothamBold)
title.LayoutOrder = 2
local status = label(left, "starting", 12, CFG.Muted)
status.LayoutOrder = 3

-- center: FPS value + graph
local center = row(bar, "Center", Enum.HorizontalAlignment.Center, 0.5, UDim2.new(0.5, 0, 0.5, -1))
local fpsCap = label(center, "FPS", 11, CFG.Muted, Enum.Font.GothamMedium)
fpsCap.LayoutOrder = 1
local fpsVal = label(center, "--", 16, CFG.Good, Enum.Font.GothamBold)
fpsVal.LayoutOrder = 2

local graph = Instance.new("Frame")
graph.BackgroundTransparency = 1
graph.Size = UDim2.new(0, CFG.GraphSamples * 4, 0, 18)
graph.LayoutOrder = 3
graph.Parent = center

local bars = {}
for i = 1, CFG.GraphSamples do
	local b = Instance.new("Frame")
	b.AnchorPoint = Vector2.new(0, 1)
	b.Position = UDim2.new(0, (i - 1) * 4, 1, 0)
	b.Size = UDim2.new(0, 3, 0, 2)
	b.BackgroundColor3 = CFG.Muted
	b.BackgroundTransparency = 0.35
	b.BorderSizePixel = 0
	b.Parent = graph
	Instance.new("UICorner", b).CornerRadius = UDim.new(0, 1)
	bars[i] = b
end

-- right: ping
local right = row(bar, "Right", Enum.HorizontalAlignment.Right, 1, UDim2.new(1, -16, 0.5, -1))
local pingCap = label(right, "PING", 11, CFG.Muted, Enum.Font.GothamMedium)
pingCap.LayoutOrder = 1
local pingVal = label(right, "--", 16, CFG.Good, Enum.Font.GothamBold)
pingVal.LayoutOrder = 2
local pingUnit = label(right, "ms", 11, CFG.Muted, Enum.Font.GothamMedium)
pingUnit.LayoutOrder = 3

-- bottom accent: animated sweep + optimize progress
local accent = Instance.new("Frame")
accent.AnchorPoint = Vector2.new(0, 1)
accent.Position = UDim2.new(0, 0, 1, 0)
accent.Size = UDim2.new(1, 0, 0, 2)
accent.BackgroundColor3 = Color3.fromRGB(70, 70, 76)
accent.BorderSizePixel = 0
accent.Parent = bar

local sweep = Instance.new("Frame")
sweep.Size = UDim2.new(1, 0, 1, 0)
sweep.BackgroundColor3 = Color3.new(1, 1, 1)
sweep.BorderSizePixel = 0
sweep.Parent = accent
local sweepGrad = Instance.new("UIGradient")
sweepGrad.Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(70, 70, 76)),
	ColorSequenceKeypoint.new(0.5, Color3.fromRGB(236, 236, 232)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(70, 70, 76)),
})
sweepGrad.Offset = Vector2.new(-1, 0)
sweepGrad.Parent = sweep

local progress = Instance.new("Frame")
progress.Size = UDim2.new(0, 0, 1, 0)
progress.BackgroundColor3 = CFG.Good
progress.BorderSizePixel = 0
progress.ZIndex = 2
progress.Parent = accent

-- looping sweep animation
task.spawn(function()
	while gui.Parent do
		sweepGrad.Offset = Vector2.new(-1, 0)
		local tw = tween(sweepGrad, 2.2, { Offset = Vector2.new(1, 0) }, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
		tw.Completed:Wait()
		task.wait(0.8)
	end
end)

-- dot pulse
task.spawn(function()
	while gui.Parent do
		local a = tween(dot, 0.9, { BackgroundTransparency = 0.65 }, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
		a.Completed:Wait()
		local b = tween(dot, 0.9, { BackgroundTransparency = 0 }, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
		b.Completed:Wait()
	end
end)

-- ====== show / hide / hover / drag ======
local menuApi = {}
local shown = false
local restX = 0.5
local dragOffset = Vector2.zero   -- accumulated drag, applied to the rest position

local function restPos()
	return UDim2.new(restX, dragOffset.X, 0, restY + dragOffset.Y)
end

local function show()
	shown = true
	bar.Visible = true
	tween(bar, 0.7, { Position = restPos(), GroupTransparency = 0 }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
end

local function hide()
	shown = false
	if menuApi.isOpen and menuApi.isOpen() then menuApi.set(false) end
	local tw = tween(bar, 0.45, { Position = UDim2.new(restX, dragOffset.X, 0, -70), GroupTransparency = 1 },
		Enum.EasingStyle.Quint, Enum.EasingDirection.In)
	tw.Completed:Connect(function()
		if not shown then bar.Visible = false end
	end)
end

track(UserInputService.InputBegan:Connect(function(input, processed)
	if processed then return end
	if input.KeyCode == CFG.ToggleKey then
		if shown then hide() else show() end
	end
end))

track(bar.MouseEnter:Connect(function()
	tween(bar, 0.2, { BackgroundColor3 = CFG.BarHover })
	tween(stroke, 0.2, { Color = CFG.StrokeHover })
end))
track(bar.MouseLeave:Connect(function()
	tween(bar, 0.25, { BackgroundColor3 = CFG.Bar })
	tween(stroke, 0.25, { Color = CFG.Stroke })
end))

-- drag the bar by holding it; a short tap opens the menu
local dragging, dragStart, dragBase, dragMoved = false, nil, nil, false
track(bar.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1
		or input.UserInputType == Enum.UserInputType.Touch then
		dragging = true
		dragMoved = false
		dragStart = input.Position
		dragBase = dragOffset
	end
end))
track(UserInputService.InputChanged:Connect(function(input)
	if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement
		or input.UserInputType == Enum.UserInputType.Touch) then
		local d = input.Position - dragStart
		if not dragMoved and Vector2.new(d.X, d.Y).Magnitude < 8 then return end
		dragMoved = true
		dragOffset = Vector2.new(dragBase.X + d.X, math.max(dragBase.Y + d.Y, -restY))
		bar.Position = restPos()
	end
end))
track(UserInputService.InputEnded:Connect(function(input)
	if dragging and (input.UserInputType == Enum.UserInputType.MouseButton1
		or input.UserInputType == Enum.UserInputType.Touch) then
		dragging = false
		if not dragMoved and menuApi.set then
			menuApi.set(not menuApi.isOpen())
		end
	end
end))

-- ====== status helper ======
local function setStatus(text, color)
	tween(status, 0.15, { TextTransparency = 1 })
	task.delay(0.15, function()
		status.Text = text
		status.TextColor3 = color or CFG.Muted
		tween(status, 0.2, { TextTransparency = 0 })
	end)
end

-- ====== stats ======
local function fpsColor(v) return v >= 55 and CFG.Good or (v >= 30 and CFG.Warn or CFG.Bad) end
local function pingColor(v) return v < 90 and CFG.Good or (v < 170 and CFG.Warn or CFG.Bad) end

local function getPing()
	local ok, v = pcall(function()
		return Stats.Network.ServerStatsItem["Data Ping"]:GetValue()
	end)
	if ok and type(v) == "number" then return v end
	return nil
end

local samples = table.create(CFG.GraphSamples, 0)
local function pushSample(v)
	table.remove(samples, 1)
	samples[#samples + 1] = v
	local top = 60
	for _, s in ipairs(samples) do if s > top then top = s end end
	for i, b in ipairs(bars) do
		local s = samples[i]
		local h = s <= 0 and 2 or math.clamp(math.floor(s / top * 18 + 0.5), 2, 18)
		tween(b, 0.3, { Size = UDim2.new(0, 3, 0, h), BackgroundColor3 = s <= 0 and CFG.Muted or fpsColor(s) })
	end
end

local shownFps, targetFps = 0, 0
local shownPing, targetPing = 0, nil
local lastFpsCol, lastPingCol = nil, nil
local frames, acc = 0, 0
local statN, statSum, statMin = 0, 0, math.huge

track(RunService.RenderStepped:Connect(function(dt)
	frames += 1
	acc += dt
	if acc >= 0.5 then
		targetFps = frames / acc
		frames, acc = 0, 0
		pushSample(math.floor(targetFps + 0.5))
		statN += 1
		statSum += targetFps
		if targetFps < statMin then statMin = math.floor(targetFps + 0.5) end
		targetPing = getPing()
	end
	-- smooth number counting
	local k = math.min(1, dt * 9)
	shownFps += (targetFps - shownFps) * k
	fpsVal.Text = tostring(math.floor(shownFps + 0.5))
	local fc = fpsColor(shownFps)
	if fc ~= lastFpsCol then
		lastFpsCol = fc
		tween(fpsVal, 0.35, { TextColor3 = fc })
	end

	if targetPing then
		shownPing += (targetPing - shownPing) * k
		pingVal.Text = tostring(math.floor(shownPing + 0.5))
		local pc = pingColor(shownPing)
		if pc ~= lastPingCol then
			lastPingCol = pc
			tween(pingVal, 0.35, { TextColor3 = pc })
		end
	else
		pingVal.Text = "--"
	end
end))

-- ====== optimize ======
local OPT = { Quality = true, Shadows = true, Materials = true, Effects = true, Water = true }

local FX = {
	ParticleEmitter = true, Trail = true, Smoke = true, Fire = true,
	Sparkles = true, Beam = true,
	BlurEffect = true, SunRaysEffect = true, BloomEffect = true, DepthOfFieldEffect = true,
}

local function optimizeInstance(obj)
	if obj:IsA("BasePart") then
		if OPT.Shadows then obj.CastShadow = false end
		if OPT.Materials then
			obj.Reflectance = 0
			if obj.Material ~= Enum.Material.Plastic then
				obj.Material = Enum.Material.SmoothPlastic
			end
		end
	elseif OPT.Effects and FX[obj.ClassName] then
		obj.Enabled = false
	elseif OPT.Effects and obj:IsA("Atmosphere") then
		obj.Density = 0
		obj.Haze = 0
	end
end

local descConn
local optimizing = false

local function optimizeGame()
	if OPT.Quality then
		pcall(function() settings().Rendering.QualityLevel = Enum.QualityLevel.Level01 end)
		pcall(function() settings().Rendering.MeshPartDetailLevel = Enum.MeshPartDetailLevel.Level01 end)
	end
	pcall(function()
		if OPT.Shadows then Lighting.GlobalShadows = false end
		if OPT.Effects then
			Lighting.FogEnd = 9e9
			Lighting.FogStart = 9e9
		end
	end)
	if OPT.Water then
		pcall(function()
			local t = workspace:FindFirstChildOfClass("Terrain")
			if t then
				t.WaterWaveSize = 0
				t.WaterWaveSpeed = 0
				t.WaterReflectance = 0
				t.WaterTransparency = 1
				t.Decoration = false
			end
		end)
	end
	for _, child in ipairs(Lighting:GetChildren()) do pcall(optimizeInstance, child) end

	local list = workspace:GetDescendants()
	local total = math.max(#list, 1)
	for i, obj in ipairs(list) do
		pcall(optimizeInstance, obj)
		if i % 300 == 0 then
			local p = i / total
			tween(progress, 0.2, { Size = UDim2.new(p, 0, 1, 0) }, Enum.EasingStyle.Linear)
			status.Text = ("optimizing %d%%"):format(math.floor(p * 100))
			task.wait()
		end
	end
	tween(progress, 0.25, { Size = UDim2.new(1, 0, 1, 0) })

	if not descConn then
		descConn = track(workspace.DescendantAdded:Connect(function(obj) pcall(optimizeInstance, obj) end))
	end
end

local function runOptimize()
	if optimizing then return end
	optimizing = true
	progress.Size = UDim2.new(0, 0, 1, 0)
	progress.BackgroundTransparency = 0
	setStatus("optimizing 0%", CFG.Muted)
	task.wait(0.4)
	local ok, err = pcall(optimizeGame)
	if ok then
		setStatus("optimized", CFG.Good)
	else
		setStatus("optimize error", CFG.Bad)
		warn("[Antiware] optimize failed: " .. tostring(err))
	end
	task.wait(1.6)
	tween(progress, 0.6, { BackgroundTransparency = 1 })
	setStatus("ready", CFG.Muted)
	optimizing = false
end

-- ====== icons (background-removed PNGs embedded as base64) ======
local B64 = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
local function b64decode(data)
	local lookup = {}
	for i = 1, 64 do lookup[B64:byte(i)] = i - 1 end
	local chars, n, buf, bits = {}, 0, 0, 0
	for i = 1, #data do
		local v = lookup[data:byte(i)]
		if v then
			buf = buf * 64 + v
			bits += 6
			if bits >= 8 then
				bits -= 8
				n += 1
				chars[n] = string.char(bit32.rshift(buf, bits))
				buf = bit32.band(buf, bit32.lshift(1, bits) - 1)
			end
		end
	end
	return table.concat(chars)
end

local ICON_B64 = {
	pawn = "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",
	knight = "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",
	king = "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",
	queen = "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",
}


local iconAsset = {}
do
	local getAsset = getcustomasset or getsynasset
	if writefile and getAsset then
		pcall(function()
			if makefolder and isfolder and not isfolder("antiware") then makefolder("antiware") end
		end)
		for name, data in pairs(ICON_B64) do
			pcall(function()
				local path = "antiware/" .. name .. ".png"
				writefile(path, b64decode(data))
				iconAsset[name] = getAsset(path)
			end)
		end
	end
end

-- ====== menu ======
local PANEL = Color3.fromRGB(30, 30, 33)
local SIDE = Color3.fromRGB(22, 22, 25)
local CARD = Color3.fromRGB(42, 42, 46)
local CARD_HOVER = Color3.fromRGB(54, 54, 59)
local TILE_OFF = Color3.fromRGB(122, 122, 128)
local TILE_ON = Color3.fromRGB(230, 230, 226)
local DARK = Color3.fromRGB(24, 24, 27)
local SIDE_W = 88
local HEAD_H = 56
local R4 = UDim.new(0, 4)

local menuStart = UDim2.new(0.47, 0, 0.45, 0)   -- ~0.5x of the final size
local menuEnd = UDim2.new(0.94, 0, 0.9, 0)       -- almost full screen

local TAB_DEFS = {
	{ icon = "pawn", glyph = "♟", title = "Home" },
	{ icon = "knight", glyph = "♞", title = "Optimize" },
	{ icon = "king", glyph = "♚", title = "Settings" },
	{ icon = "queen", glyph = "♛", title = "Extras" },
}

local function mk(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props) do o[k] = v end
	o.Parent = parent
	return o
end

local order = 0
local function nextOrder() order += 1 return order end

local dim = mk("Frame", {
	Name = "MenuDim", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0),
	BackgroundTransparency = 1, BorderSizePixel = 0, Active = true, Visible = false, ZIndex = 5,
}, gui)

local panel = mk("CanvasGroup", {
	Name = "Menu", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
	Size = menuStart, BackgroundColor3 = PANEL, BorderSizePixel = 0,
	GroupTransparency = 1, Visible = false, ZIndex = 6, Active = true,
}, gui)
mk("UICorner", { CornerRadius = R4 }, panel)
mk("UIStroke", { Color = CFG.Stroke, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, panel)
mk("UISizeConstraint", { MaxSize = Vector2.new(1180, 760) }, panel)

-- side column with the four piece tabs
local side = mk("Frame", { BackgroundColor3 = SIDE, BorderSizePixel = 0, Size = UDim2.new(0, SIDE_W, 1, 0) }, panel)
mk("UIListLayout", {
	Padding = UDim.new(0, 10), HorizontalAlignment = Enum.HorizontalAlignment.Center,
	SortOrder = Enum.SortOrder.LayoutOrder,
}, side)
mk("UIPadding", { PaddingTop = UDim.new(0, 14) }, side)

-- header + content
local pageTitle = mk("TextLabel", {
	BackgroundTransparency = 1, Position = UDim2.new(0, SIDE_W + 20, 0, 0), Size = UDim2.new(1, -(SIDE_W + 84), 0, HEAD_H),
	Font = Enum.Font.GothamBold, TextSize = 20, TextColor3 = CFG.Text, TextXAlignment = Enum.TextXAlignment.Left, Text = "",
}, panel)

local closeBtn = mk("TextButton", {
	AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 6), Size = UDim2.fromOffset(44, 44),
	BackgroundColor3 = CARD, AutoButtonColor = false, BorderSizePixel = 0,
	Font = Enum.Font.GothamBold, TextSize = 18, TextColor3 = CFG.Text, Text = "X",
}, panel)
mk("UICorner", { CornerRadius = R4 }, closeBtn)

local content = mk("Frame", {
	BackgroundTransparency = 1, ClipsDescendants = true,
	Position = UDim2.new(0, SIDE_W, 0, HEAD_H), Size = UDim2.new(1, -SIDE_W, 1, -HEAD_H),
}, panel)

local pageHolders, tabUI = {}, {}

local function newPage()
	local holder = mk("CanvasGroup", {
		BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Visible = false, GroupTransparency = 1,
	}, content)
	local scroll = mk("ScrollingFrame", {
		BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1),
		CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollBarThickness = 3, ScrollBarImageColor3 = CFG.Muted, ScrollingDirection = Enum.ScrollingDirection.Y,
	}, holder)
	mk("UIListLayout", { Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder }, scroll)
	mk("UIPadding", {
		PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 24),
		PaddingLeft = UDim.new(0, 16), PaddingRight = UDim.new(0, 16),
	}, scroll)
	pageHolders[#pageHolders + 1] = holder
	return scroll
end

-- ---- widgets ----
local function card(parent, h)
	local f = mk("Frame", { BackgroundColor3 = CARD, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, h), LayoutOrder = nextOrder() }, parent)
	mk("UICorner", { CornerRadius = R4 }, f)
	return f
end

local function heading(parent, text)
	mk("TextLabel", {
		BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 22), Font = Enum.Font.GothamBold, TextSize = 12,
		TextColor3 = CFG.Muted, TextXAlignment = Enum.TextXAlignment.Left, Text = string.upper(text), LayoutOrder = nextOrder(),
	}, parent)
end

local function rowText(parent, text, desc)
	mk("TextLabel", {
		BackgroundTransparency = 1, Position = UDim2.fromOffset(16, desc and 10 or 0),
		Size = UDim2.new(1, -96, 0, desc and 22 or 1), Font = Enum.Font.GothamMedium, TextSize = 15,
		TextColor3 = CFG.Text, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Text = text,
	}, parent)
	if desc then
		mk("TextLabel", {
			BackgroundTransparency = 1, Position = UDim2.fromOffset(16, 32), Size = UDim2.new(1, -96, 0, 18),
			Font = Enum.Font.Gotham, TextSize = 12, TextColor3 = CFG.Muted, TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd, Text = desc,
		}, parent)
	end
end

local function pressable(btn, frame)
	track(btn.MouseEnter:Connect(function() tween(frame, 0.15, { BackgroundColor3 = CARD_HOVER }) end))
	track(btn.MouseLeave:Connect(function() tween(frame, 0.2, { BackgroundColor3 = CARD }) end))
end

local function toggleRow(parent, text, desc, get, set)
	local row = card(parent, 64)
	rowText(row, text, desc)
	local trackF = mk("Frame", {
		AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -16, 0.5, 0), Size = UDim2.fromOffset(52, 28),
		BorderSizePixel = 0, BackgroundColor3 = Color3.fromRGB(70, 70, 76),
	}, row)
	mk("UICorner", { CornerRadius = R4 }, trackF)
	local knob = mk("Frame", {
		AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 3, 0.5, 0), Size = UDim2.fromOffset(22, 22),
		BorderSizePixel = 0, BackgroundColor3 = CFG.Muted,
	}, trackF)
	mk("UICorner", { CornerRadius = UDim.new(0, 3) }, knob)
	local btn = mk("TextButton", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Text = "", AutoButtonColor = false }, row)
	local function render(animate)
		local on = get()
		local t = animate and 0.2 or 0
		tween(trackF, t, { BackgroundColor3 = on and TILE_ON or Color3.fromRGB(70, 70, 76) })
		tween(knob, t, { Position = on and UDim2.new(1, -25, 0.5, 0) or UDim2.new(0, 3, 0.5, 0), BackgroundColor3 = on and DARK or CFG.Muted })
	end
	track(btn.Activated:Connect(function() set(not get()) render(true) end))
	pressable(btn, row)
	render(false)
end

local function buttonRow(parent, text, desc, cb)
	local row = card(parent, desc and 64 or 52)
	rowText(row, text, desc)
	mk("TextLabel", {
		AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -16, 0.5, 0), Size = UDim2.fromOffset(60, 20),
		BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextSize = 13, TextColor3 = CFG.Muted,
		TextXAlignment = Enum.TextXAlignment.Right, Text = "RUN >",
	}, row)
	local btn = mk("TextButton", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Text = "", AutoButtonColor = false }, row)
	track(btn.Activated:Connect(function()
		row.BackgroundColor3 = TILE_ON
		tween(row, 0.35, { BackgroundColor3 = CARD })
		task.spawn(cb)
	end))
	pressable(btn, row)
end

local function chips(parent, items, isActive, onPick)
	local rowF = mk("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 48), LayoutOrder = nextOrder() }, parent)
	mk("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, rowF)
	local btns = {}
	local n = #items
	local function refresh()
		for i, it in ipairs(items) do
			local on = isActive(it)
			tween(btns[i], 0.2, { BackgroundColor3 = on and TILE_ON or CARD, TextColor3 = on and DARK or CFG.Text })
		end
	end
	for i, it in ipairs(items) do
		local b = mk("TextButton", {
			AutoButtonColor = false, BorderSizePixel = 0, LayoutOrder = i,
			Size = UDim2.new(1 / n, -8 * (n - 1) / n, 1, 0), Font = Enum.Font.GothamBold, TextSize = 14,
			BackgroundColor3 = CARD, TextColor3 = CFG.Text, Text = it.label,
		}, rowF)
		mk("UICorner", { CornerRadius = R4 }, b)
		btns[i] = b
		track(b.Activated:Connect(function() onPick(it) refresh() end))
	end
	refresh()
	return refresh
end

local function infoRow(parent, label, value, color)
	local row = card(parent, 44)
	mk("TextLabel", {
		BackgroundTransparency = 1, Position = UDim2.fromOffset(16, 0), Size = UDim2.new(0.55, -16, 1, 0),
		Font = Enum.Font.GothamMedium, TextSize = 14, TextColor3 = CFG.Text, TextXAlignment = Enum.TextXAlignment.Left, Text = label,
	}, row)
	mk("TextLabel", {
		BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -16, 0, 0), Size = UDim2.new(0.45, -16, 1, 0),
		Font = Enum.Font.GothamBold, TextSize = 14, TextColor3 = color or CFG.Muted, TextXAlignment = Enum.TextXAlignment.Right, Text = value,
	}, row)
end

local function statCard(parent, caption)
	local c = mk("Frame", { BackgroundColor3 = CARD, BorderSizePixel = 0, LayoutOrder = nextOrder() }, parent)
	mk("UICorner", { CornerRadius = R4 }, c)
	mk("TextLabel", {
		BackgroundTransparency = 1, Position = UDim2.fromOffset(14, 10), Size = UDim2.new(1, -28, 0, 16),
		Font = Enum.Font.GothamMedium, TextSize = 12, TextColor3 = CFG.Muted, TextXAlignment = Enum.TextXAlignment.Left, Text = caption,
	}, c)
	return mk("TextLabel", {
		BackgroundTransparency = 1, Position = UDim2.fromOffset(14, 34), Size = UDim2.new(1, -28, 0, 44),
		Font = Enum.Font.GothamBold, TextSize = 34, TextColor3 = CFG.Text, TextXAlignment = Enum.TextXAlignment.Left, Text = "--",
	}, c)
end

-- ---- pages ----
local curCap = nil
local avgOrDash = function() return statN > 0 and math.floor(statSum / statN + 0.5) or nil end

-- 1: Home (pawn)
local home = newPage()
heading(home, "Live")
local grid = mk("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 194), LayoutOrder = nextOrder() }, home)
mk("UIGridLayout", {
	CellSize = UDim2.new(0.5, -5, 0, 92), CellPadding = UDim2.fromOffset(10, 10), SortOrder = Enum.SortOrder.LayoutOrder,
}, grid)
local hFps = statCard(grid, "FPS")
local hPing = statCard(grid, "PING (ms)")
local hAvg = statCard(grid, "AVERAGE FPS")
local hMin = statCard(grid, "LOWEST FPS")
heading(home, "This executor")
local function yesNo(ok) return ok and "available" or "missing", ok and CFG.Good or CFG.Warn end
do
	local s1, c1 = yesNo((getgenv and (getgenv().setfpscap or getgenv().set_fps_cap)) or setfpscap or set_fps_cap or (syn and syn.set_fps_cap))
	infoRow(home, "FPS cap function", s1, c1)
	local s2, c2 = yesNo(gethui)
	infoRow(home, "gethui (hidden GUI)", s2, c2)
	local hasIcons = next(iconAsset) ~= nil
	infoRow(home, "Piece icons", hasIcons and "loaded" or "glyph fallback", hasIcons and CFG.Good or CFG.Warn)
end

-- 2: Optimize (knight)
local optimizePage = newPage()
heading(optimizePage, "Automatic")
toggleRow(optimizePage, "Optimize on load", "Runs once when the script starts", function() return CFG.AutoOptimize end, function(v) CFG.AutoOptimize = v end)
toggleRow(optimizePage, "Unlock FPS on load", "Sets the FPS cap when the script starts", function() return CFG.UnlockFPS end, function(v) CFG.UnlockFPS = v end)
heading(optimizePage, "What optimize does")
toggleRow(optimizePage, "Lower render quality", "Quality level 1, low mesh detail", function() return OPT.Quality end, function(v) OPT.Quality = v end)
toggleRow(optimizePage, "Turn off shadows", "Global and per-part shadows", function() return OPT.Shadows end, function(v) OPT.Shadows = v end)
toggleRow(optimizePage, "Smooth materials", "Plastic material, no reflections", function() return OPT.Materials end, function(v) OPT.Materials = v end)
toggleRow(optimizePage, "Disable effects", "Particles, trails, blur, bloom, fog", function() return OPT.Effects end, function(v) OPT.Effects = v end)
toggleRow(optimizePage, "Simplify water", "No waves or reflections on terrain", function() return OPT.Water end, function(v) OPT.Water = v end)
buttonRow(optimizePage, "Optimize now", "Applies the options above", runOptimize)
heading(optimizePage, "FPS cap")
local capItems = {
	{ label = "30", value = 30 }, { label = "60", value = 60 }, { label = "120", value = 120 },
	{ label = "240", value = 240 }, { label = "MAX", value = CFG.FpsCap },
}
chips(optimizePage, capItems, function(it) return curCap == it.value end, function(it)
	if unlockFps(it.value) then
		curCap = it.value
		setStatus("fps cap " .. it.label, CFG.Good)
	else
		setStatus("fps cap unavailable", CFG.Warn)
	end
end)

-- 3: Settings (king)
local settingsPage = newPage()
heading(settingsPage, "Bar")
toggleRow(settingsPage, "Show FPS graph", "The mini graph on the bar", function() return graph.Visible end, function(v) graph.Visible = v end)
buttonRow(settingsPage, "Reset bar position", "Puts the bar back at the top", function()
	dragOffset = Vector2.zero
	tween(bar, 0.45, { Position = restPos() }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
end)
heading(settingsPage, "Controls")
infoRow(settingsPage, "Open or close menu", "tap the bar", CFG.Text)
infoRow(settingsPage, "Hide or show bar", CFG.ToggleKey.Name, CFG.Text)
infoRow(settingsPage, "Move the bar", "drag it", CFG.Text)
heading(settingsPage, "Script")
buttonRow(settingsPage, "Unload Antiware", "Removes the bar and menu", function()
	for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
	env.__ANTIWARE = nil
	gui:Destroy()
end)

-- 4: Extras (queen)
local extras = newPage()
heading(extras, "Session")
local afkConn
toggleRow(extras, "Anti-AFK", "Stops the idle kick (20 min)", function() return afkConn ~= nil end, function(v)
	if afkConn then afkConn:Disconnect() afkConn = nil end
	if v then
		afkConn = track(Players.LocalPlayer.Idled:Connect(function()
			pcall(function()
				local vu = game:GetService("VirtualUser")
				vu:CaptureController()
				vu:ClickButton2(Vector2.new())
			end)
		end))
	end
end)
buttonRow(extras, "Rejoin this server", "Teleports back to the same server", function()
	local TeleportService = game:GetService("TeleportService")
	local ok = pcall(function()
		TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, Players.LocalPlayer)
	end)
	if not ok then pcall(function() TeleportService:Teleport(game.PlaceId, Players.LocalPlayer) end) end
end)
buttonRow(extras, "Copy server JobId", "Puts the server id in your clipboard", function()
	local clip = setclipboard or toclipboard
	if clip then
		pcall(clip, game.JobId)
		setStatus("jobid copied", CFG.Good)
	else
		setStatus("clipboard unavailable", CFG.Warn)
	end
end)

-- ---- tabs ----
local currentTab = 0

local function pick(i, force)
	if i == currentTab and not force then return end
	local oldIdx = currentTab
	local old = pageHolders[oldIdx]
	currentTab = i
	for idx, t in ipairs(tabUI) do
		local on = idx == i
		tween(t.tile, 0.25, { BackgroundColor3 = on and TILE_ON or TILE_OFF })
		tween(t.marker, 0.25, { BackgroundTransparency = on and 0 or 1 })
		tween(t.label, 0.25, { TextColor3 = on and CFG.Text or CFG.Muted })
	end
	pageTitle.Text = TAB_DEFS[i].title
	if old and oldIdx ~= i then
		tween(old, 0.18, { GroupTransparency = 1, Position = UDim2.new(0, -24, 0, 0) })
		task.delay(0.2, function() if currentTab ~= oldIdx then old.Visible = false end end)
	end
	local new = pageHolders[i]
	new.Position = UDim2.new(0, 24, 0, 0)
	new.GroupTransparency = 1
	new.Visible = true
	tween(new, 0.35, { GroupTransparency = 0, Position = UDim2.new(0, 0, 0, 0) })
end

for i, def in ipairs(TAB_DEFS) do
	local b = mk("TextButton", {
		BackgroundTransparency = 1, AutoButtonColor = false, Text = "", LayoutOrder = i,
		Size = UDim2.new(1, 0, 0, 78),
	}, side)
	local marker = mk("Frame", {
		BackgroundColor3 = CFG.Text, BackgroundTransparency = 1, BorderSizePixel = 0,
		Size = UDim2.new(0, 3, 0, 56), Position = UDim2.fromOffset(0, 0),
	}, b)
	local tile = mk("Frame", {
		AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 0), Size = UDim2.fromOffset(56, 56),
		BackgroundColor3 = TILE_OFF, BorderSizePixel = 0,
	}, b)
	mk("UICorner", { CornerRadius = R4 }, tile)
	if iconAsset[def.icon] then
		mk("ImageLabel", {
			BackgroundTransparency = 1, Image = iconAsset[def.icon], ScaleType = Enum.ScaleType.Fit,
			Position = UDim2.fromOffset(5, 5), Size = UDim2.new(1, -10, 1, -10),
		}, tile)
	else
		mk("TextLabel", {
			BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Font = Enum.Font.GothamBold,
			TextSize = 32, TextColor3 = DARK, Text = def.glyph,
		}, tile)
	end
	local lab = mk("TextLabel", {
		BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 58), Size = UDim2.new(1, 0, 0, 16),
		Font = Enum.Font.GothamMedium, TextSize = 11, TextColor3 = CFG.Muted, Text = def.title,
	}, b)
	tabUI[i] = { tile = tile, marker = marker, label = lab }
	track(b.Activated:Connect(function() pick(i) end))
end

-- ---- open / close ----
local menuOpen = false
local function setMenu(open)
	if open == menuOpen then return end
	menuOpen = open
	if open then
		dim.Visible = true
		panel.Visible = true
		panel.Size = menuStart
		panel.GroupTransparency = 1
		tween(dim, 0.4, { BackgroundTransparency = 0.45 })
		tween(panel, 0.6, { Size = menuEnd, GroupTransparency = 0 }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
		pick(currentTab == 0 and 1 or currentTab, true)
	else
		tween(dim, 0.3, { BackgroundTransparency = 1 })
		local tw = tween(panel, 0.35, { Size = menuStart, GroupTransparency = 1 }, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
		tw.Completed:Connect(function()
			if not menuOpen then
				dim.Visible = false
				panel.Visible = false
			end
		end)
	end
end

menuApi.set = setMenu
menuApi.isOpen = function() return menuOpen end
track(closeBtn.Activated:Connect(function() setMenu(false) end))

-- live numbers in the Home tab (only while the menu is open)
track(RunService.Heartbeat:Connect(function()
	if not menuOpen or currentTab ~= 1 then return end
	hFps.Text = tostring(math.floor(shownFps + 0.5))
	hFps.TextColor3 = fpsColor(shownFps)
	if targetPing then
		hPing.Text = tostring(math.floor(shownPing + 0.5))
		hPing.TextColor3 = pingColor(shownPing)
	else
		hPing.Text = "--"
	end
	local avg = avgOrDash()
	hAvg.Text = avg and tostring(avg) or "--"
	hMin.Text = statMin < math.huge and tostring(statMin) or "--"
end))

-- ====== run ======
show()

task.spawn(function()
	task.wait(0.8)
	if CFG.UnlockFPS then
		if unlockFps() then
			curCap = CFG.FpsCap
			setStatus("fps unlocked", CFG.Good)
		else
			setStatus("fps cap unavailable", CFG.Warn)
			warn("[Antiware] setfpscap not found in this executor; FPS not unlocked.")
		end
		task.wait(1.4)
	end
	if CFG.AutoOptimize then
		runOptimize()
	else
		setStatus("ready", CFG.Muted)
	end
end)
