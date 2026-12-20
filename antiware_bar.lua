--[[
    antiware bar  |  Roblox / Delta (Luau)
    Long, thin HUD bar: brand, FPS, ping, clock. Dark grey + white, animated.
    Drag it with mouse or finger. RightShift toggles it (PC).
    Re-executing the script replaces the old bar.
]]

local CONFIG = {
	Brand      = "antiware",
	ToggleKey  = Enum.KeyCode.RightShift,
	TopOffset  = 14,      -- pixels from the top edge
	Width      = 380,
	Height     = 30,
	ShowClock  = true,

	Background = Color3.fromRGB(24, 24, 27),
	Panel      = Color3.fromRGB(34, 34, 38),
	Stroke     = Color3.fromRGB(62, 62, 68),
	White      = Color3.fromRGB(245, 245, 245),
	Dim        = Color3.fromRGB(150, 150, 158),
}

local Players          = game:GetService("Players")
local RunService       = game:GetService("RunService")
local TweenService     = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Stats            = game:GetService("Stats")
local CoreGui          = game:GetService("CoreGui")

local env = (getgenv and getgenv()) or _G
if env.AntiwareBar then
	pcall(env.AntiwareBar.Destroy)
end

local connections = {}
local function connect(signal, fn)
	local c = signal:Connect(fn)
	connections[#connections + 1] = c
	return c
end

local function pickParent()
	if gethui then
		local ok, ui = pcall(gethui)
		if ok and ui then return ui end
	end
	local ok = pcall(function() return CoreGui.Name end)
	if ok then return CoreGui end
	return Players.LocalPlayer:WaitForChild("PlayerGui")
end

local gui = Instance.new("ScreenGui")
gui.Name = "AntiwareBar"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.DisplayOrder = 999
if syn and syn.protect_gui then pcall(syn.protect_gui, gui) end
gui.Parent = pickParent()

local shownPos  = UDim2.new(0.5, 0, 0, CONFIG.TopOffset)
local hiddenPos = UDim2.new(0.5, 0, 0, -CONFIG.Height - 20)

local bar = Instance.new("Frame")
bar.Name = "Bar"
bar.AnchorPoint = Vector2.new(0.5, 0)
bar.Size = UDim2.fromOffset(CONFIG.Width, CONFIG.Height)
bar.Position = hiddenPos
bar.BackgroundColor3 = CONFIG.Background
bar.BackgroundTransparency = 1
bar.BorderSizePixel = 0
bar.ClipsDescendants = true
bar.Parent = gui

Instance.new("UICorner", bar).CornerRadius = UDim.new(0, 8)

local stroke = Instance.new("UIStroke")
stroke.Color = CONFIG.Stroke
stroke.Thickness = 1
stroke.Transparency = 1
stroke.Parent = bar

-- animated accent line along the bottom edge
local accent = Instance.new("Frame")
accent.Name = "Accent"
accent.AnchorPoint = Vector2.new(0, 1)
accent.Position = UDim2.new(0, 0, 1, 0)
accent.Size = UDim2.new(1, 0, 0, 2)
accent.BackgroundColor3 = CONFIG.White
accent.BackgroundTransparency = 1
accent.BorderSizePixel = 0
accent.Parent = bar

local accentGradient = Instance.new("UIGradient")
accentGradient.Color = ColorSequence.new(CONFIG.White)
accentGradient.Transparency = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 1),
	NumberSequenceKeypoint.new(0.5, 0),
	NumberSequenceKeypoint.new(1, 1),
})
accentGradient.Offset = Vector2.new(-1, 0)
accentGradient.Parent = accent

local content = Instance.new("Frame")
content.Name = "Content"
content.BackgroundTransparency = 1
content.Size = UDim2.fromScale(1, 1)
content.Parent = bar

local list = Instance.new("UIListLayout")
list.FillDirection = Enum.FillDirection.Horizontal
list.VerticalAlignment = Enum.VerticalAlignment.Center
list.HorizontalAlignment = Enum.HorizontalAlignment.Center
list.SortOrder = Enum.SortOrder.LayoutOrder
list.Padding = UDim.new(0, 10)
list.Parent = content

local textLabels = {}
local order = 0

local function makeLabel(text, width, font, color)
	order += 1
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Size = UDim2.new(0, width, 1, 0)
	l.Font = font
	l.Text = text
	l.TextSize = 13
	l.TextColor3 = color
	l.TextTransparency = 1
	l.LayoutOrder = order
	l.Parent = content
	textLabels[#textLabels + 1] = { label = l, base = color }
	return l
end

local function makeDivider()
	order += 1
	local d = Instance.new("Frame")
	d.Size = UDim2.fromOffset(1, 14)
	d.BackgroundColor3 = CONFIG.Stroke
	d.BackgroundTransparency = 1
	d.BorderSizePixel = 0
	d.LayoutOrder = order
	d.Parent = content
	return d
end

-- brand: pulsing dot + name
order += 1
local brandHolder = Instance.new("Frame")
brandHolder.BackgroundTransparency = 1
brandHolder.Size = UDim2.new(0, 92, 1, 0)
brandHolder.LayoutOrder = order
brandHolder.Parent = content

local dot = Instance.new("Frame")
dot.AnchorPoint = Vector2.new(0, 0.5)
dot.Position = UDim2.new(0, 6, 0.5, 0)
dot.Size = UDim2.fromOffset(7, 7)
dot.BackgroundColor3 = CONFIG.White
dot.BackgroundTransparency = 1
dot.BorderSizePixel = 0
dot.Parent = brandHolder
Instance.new("UICorner", dot).CornerRadius = UDim.new(1, 0)

local brand = Instance.new("TextLabel")
brand.BackgroundTransparency = 1
brand.Position = UDim2.new(0, 20, 0, 0)
brand.Size = UDim2.new(1, -20, 1, 0)
brand.Font = Enum.Font.GothamBold
brand.Text = CONFIG.Brand
brand.TextSize = 13
brand.TextColor3 = CONFIG.White
brand.TextXAlignment = Enum.TextXAlignment.Left
brand.TextTransparency = 1
brand.Parent = brandHolder
textLabels[#textLabels + 1] = { label = brand, base = CONFIG.White }

local dividers = { makeDivider() }
local fpsLabel = makeLabel("FPS 0", 66, Enum.Font.GothamMedium, CONFIG.White)
dividers[#dividers + 1] = makeDivider()
local pingLabel = makeLabel("PING 0 ms", 86, Enum.Font.GothamMedium, CONFIG.White)

local clockLabel
if CONFIG.ShowClock then
	dividers[#dividers + 1] = makeDivider()
	clockLabel = makeLabel("00:00:00", 64, Enum.Font.GothamMedium, CONFIG.Dim)
end

-- entrance animation
local function showBar(visible)
	local info = TweenInfo.new(0.55, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
	local fade = visible and 0 or 1
	TweenService:Create(bar, info, {
		Position = visible and shownPos or hiddenPos,
		BackgroundTransparency = visible and 0.08 or 1,
	}):Play()
	TweenService:Create(stroke, info, { Transparency = visible and 0 or 1 }):Play()
	TweenService:Create(dot, info, { BackgroundTransparency = fade }):Play()
	for _, d in ipairs(dividers) do
		TweenService:Create(d, info, { BackgroundTransparency = visible and 0 or 1 }):Play()
	end
	for _, entry in ipairs(textLabels) do
		TweenService:Create(entry.label, info, { TextTransparency = fade }):Play()
	end
end

local visible = true
task.defer(function()
	task.wait(0.15)
	showBar(true)
end)

-- looping animations
local dotTween = TweenService:Create(dot,
	TweenInfo.new(1.1, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
	{ Size = UDim2.fromOffset(5, 5) })
dotTween:Play()

local sweepRunning = true
task.spawn(function()
	accent.BackgroundTransparency = 0
	while sweepRunning and gui.Parent do
		accentGradient.Offset = Vector2.new(-1, 0)
		local t = TweenService:Create(accentGradient,
			TweenInfo.new(2.4, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut),
			{ Offset = Vector2.new(1, 0) })
		t:Play()
		t.Completed:Wait()
		task.wait(0.4)
	end
end)

-- FPS (windowed average, then smoothed for display)
local frames, windowStart = 0, os.clock()
local fpsRaw, fpsShown = 60, 60
local pingShown = 0

connect(RunService.RenderStepped, function(dt)
	frames += 1
	local now = os.clock()
	if now - windowStart >= 0.25 then
		fpsRaw = frames / (now - windowStart)
		frames, windowStart = 0, now
	end
	fpsShown += (fpsRaw - fpsShown) * math.clamp(dt * 8, 0, 1)
	fpsLabel.Text = "FPS " .. math.floor(fpsShown + 0.5)
	-- low FPS dims the text instead of switching to a loud color
	fpsLabel.TextColor3 = CONFIG.White:Lerp(CONFIG.Dim, math.clamp((45 - fpsShown) / 30, 0, 1))
end)

local function readPing()
	local ok, value = pcall(function()
		return Stats.Network.ServerStatsItem["Data Ping"]:GetValue()
	end)
	if ok and typeof(value) == "number" then return value end
	return nil
end

local alive = true
task.spawn(function()
	while alive and gui.Parent do
		local p = readPing()
		if p then
			pingShown += (p - pingShown) * 0.5
			pingLabel.Text = "PING " .. math.floor(pingShown + 0.5) .. " ms"
			pingLabel.TextColor3 = CONFIG.White:Lerp(CONFIG.Dim, math.clamp((p - 100) / 200, 0, 1))
		else
			pingLabel.Text = "PING --"
		end
		if clockLabel then
			clockLabel.Text = os.date("%H:%M:%S")
		end
		task.wait(0.5)
	end
end)

-- dragging (mouse and touch)
local dragging, dragStart, startPos
connect(bar.InputBegan, function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1
		or input.UserInputType == Enum.UserInputType.Touch then
		dragging = true
		dragStart = input.Position
		startPos = bar.Position
		local c
		c = input.Changed:Connect(function()
			if input.UserInputState == Enum.UserInputState.End then
				dragging = false
				c:Disconnect()
			end
		end)
	end
end)

connect(UserInputService.InputChanged, function(input)
	if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement
		or input.UserInputType == Enum.UserInputType.Touch) then
		local delta = input.Position - dragStart
		bar.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X,
			startPos.Y.Scale, startPos.Y.Offset + delta.Y)
		shownPos = bar.Position
	end
end)

-- toggle
connect(UserInputService.InputBegan, function(input, processed)
	if processed then return end
	if input.KeyCode == CONFIG.ToggleKey then
		visible = not visible
		showBar(visible)
	end
end)

-- auto optimize on execute (no buttons)
task.spawn(function()
	local capFn = setfpscap or (getgenv and getgenv().setfpscap) or (syn and syn.set_fps_cap)
	if capFn then pcall(capFn, 0) pcall(capFn, 999) end
	if setfflag then
		pcall(setfflag, "TaskSchedulerTargetFps", "999")
		pcall(setfflag, "DFIntTaskSchedulerTargetFps", "999")
	end
	pcall(function() settings().Rendering.QualityLevel = Enum.QualityLevel.Level01 end)
	local Lighting = game:GetService("Lighting")
	pcall(function()
		Lighting.GlobalShadows = false
		Lighting.FogEnd = 9e9
		Lighting.Brightness = 2
	end)
	for _, v in ipairs(Lighting:GetChildren()) do
		if v:IsA("PostEffect") or v:IsA("Atmosphere") then pcall(function() v.Enabled = false end) end
	end
	pcall(function() workspace.Terrain.Decoration = false end)
	local n = 0
	for _, v in ipairs(workspace:GetDescendants()) do
		if v:IsA("ParticleEmitter") or v:IsA("Trail") or v:IsA("Smoke") or v:IsA("Fire") or v:IsA("Sparkles") then
			pcall(function() v.Enabled = false end)
		elseif v:IsA("BasePart") then
			pcall(function() v.Material = Enum.Material.SmoothPlastic; v.CastShadow = false end)
		elseif v:IsA("Decal") or v:IsA("Texture") then
			pcall(function() v.Transparency = 1 end)
		end
		n += 1
		if n % 2000 == 0 then task.wait() end
	end
end)

env.AntiwareBar = {
	Destroy = function()
		alive = false
		sweepRunning = false
		dotTween:Cancel()
		for _, c in ipairs(connections) do c:Disconnect() end
		table.clear(connections)
		if gui then gui:Destroy() end
		env.AntiwareBar = nil
	end,
	Toggle = function()
		visible = not visible
		showBar(visible)
	end,
}
