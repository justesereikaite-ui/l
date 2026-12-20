-- Antiware bar v2
-- Top status bar: FPS (with live graph), ping, optimize progress, FPS unlock.
-- Animated intro/outro, color-coded stats, draggable. RightShift hides/shows.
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
local function unlockFps()
	local g = (getgenv and getgenv()) or {}
	local setter = g.setfpscap or g.set_fps_cap or setfpscap or set_fps_cap
		or (syn and syn.set_fps_cap)
	if not setter then return false end
	return (pcall(setter, CFG.FpsCap))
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

-- drag the bar by holding it
local dragging, dragStart, dragBase = false, nil, nil
track(bar.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1
		or input.UserInputType == Enum.UserInputType.Touch then
		dragging = true
		dragStart = input.Position
		dragBase = dragOffset
	end
end))
track(UserInputService.InputChanged:Connect(function(input)
	if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement
		or input.UserInputType == Enum.UserInputType.Touch) then
		local d = input.Position - dragStart
		dragOffset = Vector2.new(dragBase.X + d.X, math.max(dragBase.Y + d.Y, -restY))
		bar.Position = restPos()
	end
end))
track(UserInputService.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1
		or input.UserInputType == Enum.UserInputType.Touch then
		dragging = false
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

track(RunService.RenderStepped:Connect(function(dt)
	frames += 1
	acc += dt
	if acc >= 0.5 then
		targetFps = frames / acc
		frames, acc = 0, 0
		pushSample(math.floor(targetFps + 0.5))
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
local FX = {
	ParticleEmitter = true, Trail = true, Smoke = true, Fire = true,
	Sparkles = true, Beam = true,
	BlurEffect = true, SunRaysEffect = true, BloomEffect = true, DepthOfFieldEffect = true,
}

local function optimizeInstance(obj)
	if obj:IsA("BasePart") then
		obj.CastShadow = false
		obj.Reflectance = 0
		if obj.Material ~= Enum.Material.Plastic then
			obj.Material = Enum.Material.SmoothPlastic
		end
	elseif FX[obj.ClassName] then
		obj.Enabled = false
	elseif obj:IsA("Atmosphere") then
		obj.Density = 0
		obj.Haze = 0
	end
end

local function optimizeGame()
	pcall(function() settings().Rendering.QualityLevel = Enum.QualityLevel.Level01 end)
	pcall(function() settings().Rendering.MeshPartDetailLevel = Enum.MeshPartDetailLevel.Level01 end)
	pcall(function()
		Lighting.GlobalShadows = false
		Lighting.FogEnd = 9e9
		Lighting.FogStart = 9e9
	end)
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

	track(workspace.DescendantAdded:Connect(function(obj) pcall(optimizeInstance, obj) end))
end

-- ====== run ======
show()

task.spawn(function()
	task.wait(0.8)
	if CFG.UnlockFPS then
		if unlockFps() then
			setStatus("fps unlocked", CFG.Good)
		else
			setStatus("fps cap unavailable", CFG.Warn)
			warn("[Antiware] setfpscap not found in this executor; FPS not unlocked.")
		end
		task.wait(1.4)
	end
	if CFG.AutoOptimize then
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
	end
	setStatus("ready", CFG.Muted)
end)
