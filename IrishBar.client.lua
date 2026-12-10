--[[ irish.lol bar (executor)
     RightShift = hide/show (animated)
     Drag the bar to move it (smoothed)
]]

local cloneref = cloneref or function(o) return o end
local Players      = cloneref(game:GetService("Players"))
local RunService   = cloneref(game:GetService("RunService"))
local Stats        = cloneref(game:GetService("Stats"))
local UIS          = cloneref(game:GetService("UserInputService"))
local TweenService = cloneref(game:GetService("TweenService"))
local CoreGui      = cloneref(game:GetService("CoreGui"))

local CFG = {
	Width = 580, Height = 38, TopOffset = 10,
	ToggleKey = Enum.KeyCode.RightShift,
	-- Decal 135944190617047 "four-leaf-clover-emoji" (transparent PNG)
	CloverImage = "rbxthumb://type=Asset&id=135944190617047&w=150&h=150",
	SpinSpeed = 120,        -- degrees per second
	TitleFont = Enum.Font.GothamBlack,
	StatFont = Enum.Font.GothamBold,
}

local C = {
	BgTop    = Color3.fromRGB(14, 46, 24),
	BgBottom = Color3.fromRGB(6, 22, 11),
	Border   = Color3.fromRGB(34, 110, 56),
	Accent   = Color3.fromRGB(70, 235, 110),
	AccentHi = Color3.fromRGB(180, 255, 195),
	Muted    = Color3.fromRGB(150, 190, 160),
	Good     = Color3.fromRGB(80, 245, 120),
	Mid      = Color3.fromRGB(255, 205, 70),
	Bad      = Color3.fromRGB(255, 80, 80),
}

local lp = Players.LocalPlayer

local function guiParent()
	if gethui then return gethui() end
	if pcall(function() return CoreGui.Name end) then return CoreGui end
	return lp:WaitForChild("PlayerGui")
end

local root = guiParent()
local prev = root:FindFirstChild("IrishBar")
if prev then prev:Destroy() end
local env = getgenv and getgenv() or _G
if env.IrishBarConns then
	for _, c in ipairs(env.IrishBarConns) do pcall(function() c:Disconnect() end) end
end
local conns = {}
env.IrishBarConns = conns

local function new(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props) do o[k] = v end
	if parent then o.Parent = parent end
	return o
end

local W, H = CFG.Width, CFG.Height

local gui = new("ScreenGui", {
	Name = "IrishBar", ResetOnSpawn = false, IgnoreGuiInset = true,
	DisplayOrder = 1e4, ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
})
if syn and syn.protect_gui then pcall(syn.protect_gui, gui) end
gui.Parent = root

-- holder carries position/drag; bar inside it fades and slides on toggle
local holder = new("Frame", {
	AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, -H - 30),
	Size = UDim2.fromOffset(W, H), BackgroundTransparency = 1, Active = true,
}, gui)

-- soft glow: stacked translucent frames behind the bar
for i = 1, 4 do
	new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(1, i * 4, 1, i * 4), BackgroundColor3 = C.Accent,
		BackgroundTransparency = 0.86 + i * 0.03, BorderSizePixel = 0, ZIndex = 1,
	}, holder)
end

local bar = new("Frame", {
	Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1),
	BorderSizePixel = 0, ClipsDescendants = true, ZIndex = 2,
}, holder)
new("UIGradient", {
	Color = ColorSequence.new(C.BgTop, C.BgBottom), Rotation = 90,
}, bar)
local border = new("UIStroke", {
	Color = C.Border, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
}, bar)

-- animated accent line along the top
local accent = new("Frame", {
	Size = UDim2.new(1, 0, 0, 2), BackgroundColor3 = Color3.new(1, 1, 1),
	BorderSizePixel = 0, ZIndex = 5,
}, bar)
local accentGrad = new("UIGradient", {
	Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, C.BgTop),
		ColorSequenceKeypoint.new(0.5, C.Accent),
		ColorSequenceKeypoint.new(1, C.BgTop),
	}),
}, accent)

-- subtle sheen sweep
local sheen = new("Frame", {
	Size = UDim2.new(0, 70, 1, 0), BackgroundColor3 = Color3.new(1, 1, 1),
	BackgroundTransparency = 0, BorderSizePixel = 0, ZIndex = 3,
}, bar)
new("UIGradient", {
	Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.93), NumberSequenceKeypoint.new(1, 1),
	}), Rotation = 15,
}, sheen)

-- clover + glow
local cloverGlow = new("ImageLabel", {
	AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 24, 0.5, 0),
	Size = UDim2.fromOffset(34, 34), BackgroundTransparency = 1,
	Image = CFG.CloverImage, ImageColor3 = C.Accent, ImageTransparency = 0.75, ZIndex = 6,
}, bar)
local clover = new("ImageLabel", {
	AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 24, 0.5, 0),
	Size = UDim2.fromOffset(24, 24), BackgroundTransparency = 1,
	Image = CFG.CloverImage, ZIndex = 7,
}, bar)

-- title
local TITLE_X = 44
local titleShadow = new("TextLabel", {
	Position = UDim2.fromOffset(TITLE_X + 1, 1), Size = UDim2.new(0, 160, 1, 0),
	BackgroundTransparency = 1, Font = CFG.TitleFont, Text = "", TextSize = 19,
	TextColor3 = Color3.new(0, 0, 0), TextTransparency = 0.5,
	TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 7,
}, bar)
local title = new("TextLabel", {
	Position = UDim2.fromOffset(TITLE_X, 0), Size = UDim2.new(0, 160, 1, 0),
	BackgroundTransparency = 1, Font = CFG.TitleFont, Text = "", TextSize = 19,
	TextColor3 = Color3.new(1, 1, 1), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 8,
}, bar)
local titleGrad = new("UIGradient", {
	Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, C.Accent),
		ColorSequenceKeypoint.new(0.5, C.AccentHi),
		ColorSequenceKeypoint.new(1, C.Accent),
	}),
}, title)

-- stats (right side): two pills
local statsRow = new("Frame", {
	AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0),
	Size = UDim2.fromOffset(290, 24), BackgroundTransparency = 1, ZIndex = 6,
}, bar)
new("UIListLayout", {
	FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Right,
	VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 6),
	SortOrder = Enum.SortOrder.LayoutOrder,
}, statsRow)

local function pill(order, label)
	local f = new("Frame", {
		Size = UDim2.fromOffset(88, 22), BackgroundColor3 = Color3.fromRGB(4, 16, 8),
		BackgroundTransparency = 0.25, BorderSizePixel = 0, LayoutOrder = order, ZIndex = 6,
	}, statsRow)
	new("UIStroke", { Color = C.Border, Thickness = 1, Transparency = 0.3 }, f)
	local dot = new("Frame", {
		AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 7, 0.5, 0),
		Size = UDim2.fromOffset(4, 4), BackgroundColor3 = C.Good, BorderSizePixel = 0, ZIndex = 7,
	}, f)
	new("TextLabel", {
		Position = UDim2.fromOffset(15, 0), Size = UDim2.new(0, 34, 1, 0), BackgroundTransparency = 1,
		Font = CFG.StatFont, Text = label, TextSize = 11, TextColor3 = C.Muted,
		TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 7,
	}, f)
	local value = new("TextLabel", {
		AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -7, 0, 0), Size = UDim2.new(0, 44, 1, 0),
		BackgroundTransparency = 1, Font = CFG.StatFont, Text = "--", TextSize = 13,
		TextColor3 = C.Good, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 7,
	}, f)
	return value, dot
end
local fpsValue, fpsDot = pill(1, "FPS")
local pingValue, pingDot = pill(2, "PING")
local timeValue, timeDot = pill(3, "TIME")
timeDot.BackgroundColor3 = C.Accent

local function grade(v, good, mid, lowerIsBetter)
	if lowerIsBetter then return v <= good and C.Good or v <= mid and C.Mid or C.Bad end
	return v >= good and C.Good or v >= mid and C.Mid or C.Bad
end

---------------------------------------------------------------- FPS graph (between title and stats)
local GRAPH_BARS, GRAPH_X, GRAPH_W, GRAPH_H = 30, 170, 116, 20
local graph = new("Frame", {
	AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, GRAPH_X, 0.5, 0),
	Size = UDim2.fromOffset(GRAPH_W, GRAPH_H), BackgroundColor3 = Color3.fromRGB(4, 16, 8),
	BackgroundTransparency = 0.4, BorderSizePixel = 0, ZIndex = 5,
}, bar)
new("UIStroke", { Color = C.Border, Thickness = 1, Transparency = 0.5 }, graph)
local graphBars, fpsHistory = {}, {}
local barW = (GRAPH_W - 4) / GRAPH_BARS
for i = 1, GRAPH_BARS do
	fpsHistory[i] = 0
	graphBars[i] = new("Frame", {
		AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 2 + (i - 1) * barW, 1, -2),
		Size = UDim2.fromOffset(math.max(1, barW - 1), 0), BackgroundColor3 = C.Good,
		BorderSizePixel = 0, ZIndex = 6,
	}, graph)
end
local function pushFps(fps)
	table.remove(fpsHistory, 1)
	fpsHistory[GRAPH_BARS] = fps
	local top = 60
	for _, v in ipairs(fpsHistory) do if v > top then top = v end end
	for i, v in ipairs(fpsHistory) do
		local b = graphBars[i]
		TweenService:Create(b, TweenInfo.new(0.3), {
			Size = UDim2.fromOffset(math.max(1, barW - 1), math.max(1, (v / top) * (GRAPH_H - 4))),
			BackgroundColor3 = grade(v, 55, 30),
		}):Play()
	end
end

---------------------------------------------------------------- clover sparkles + click boost
local sparkles = {}
for i = 1, 10 do
	sparkles[i] = { life = 0, img = new("ImageLabel", {
		AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(8, 8),
		BackgroundTransparency = 1, Image = CFG.CloverImage, ImageTransparency = 1, ZIndex = 6,
	}, bar) }
end
local spinBoost = 0
local cloverBtn = new("TextButton", {
	AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 24, 0.5, 0),
	Size = UDim2.fromOffset(28, 28), BackgroundTransparency = 1, Text = "", ZIndex = 9,
}, bar)
conns[#conns + 1] = cloverBtn.MouseButton1Click:Connect(function() spinBoost = 1080 end)

---------------------------------------------------------------- data
local function pingMs()
	local ok, v = pcall(function() return Stats.Network.ServerStatsItem["Data Ping"]:GetValue() end)
	if ok and type(v) == "number" and v == v and v >= 0 and v < 1e5 then return v end
	ok, v = pcall(function() return lp:GetNetworkPing() * 1000 end)
	if ok and type(v) == "number" and v == v and v >= 0 then return v end
	return nil
end


local tweenFast = TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local function setStat(label, dot, text, color)
	label.Text = text
	TweenService:Create(label, tweenFast, { TextColor3 = color }):Play()
	TweenService:Create(dot, tweenFast, { BackgroundColor3 = color }):Play()
end

---------------------------------------------------------------- drag (smoothed)
local target = UDim2.new(0.5, 0, 0, CFG.TopOffset)
local dragging, dragStart, startTarget
conns[#conns + 1] = holder.InputBegan:Connect(function(i)
	if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
		dragging, dragStart, startTarget = true, i.Position, target
	end
end)
conns[#conns + 1] = UIS.InputEnded:Connect(function(i)
	if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
		dragging = false
	end
end)
conns[#conns + 1] = UIS.InputChanged:Connect(function(i)
	if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
		local d = i.Position - dragStart
		target = UDim2.new(startTarget.X.Scale, startTarget.X.Offset + d.X, startTarget.Y.Scale, startTarget.Y.Offset + d.Y)
	end
end)

---------------------------------------------------------------- toggle
local shown = true
local hiddenOffset = 0
conns[#conns + 1] = UIS.InputBegan:Connect(function(i, gp)
	if gp or i.KeyCode ~= CFG.ToggleKey then return end
	shown = not shown
	if shown then gui.Enabled = true end
end)

---------------------------------------------------------------- loop
local t, frames, acc = 0, 0, 0
local sessionStart = os.clock()
local TITLE = "irish.lol"
local nextSpark = 0
conns[#conns + 1] = RunService.RenderStepped:Connect(function(dt)
	if not gui.Parent then
		for _, c in ipairs(conns) do c:Disconnect() end
		return
	end
	dt = math.min(dt, 0.1)
	t += dt

	-- position: smooth follow (also does the intro drop) + hide slide
	hiddenOffset += ((shown and 0 or -(H + 40)) - hiddenOffset) * math.min(1, dt * 12)
	local goal = UDim2.new(target.X.Scale, target.X.Offset, target.Y.Scale, target.Y.Offset + hiddenOffset)
	holder.Position = holder.Position:Lerp(goal, math.min(1, dt * 14))
	if not shown and hiddenOffset < -(H + 35) then gui.Enabled = false end

	-- clover spin + breathing glow
	spinBoost = spinBoost * math.max(0, 1 - dt * 2.5)
	clover.Rotation = (clover.Rotation + (CFG.SpinSpeed + spinBoost) * dt) % 360

	-- typewriter intro, then a blinking cursor once
	local shownChars = math.clamp(math.floor((t - 0.4) * 14), 0, #TITLE)
	local cursor = (t < 2.2 and math.floor(t * 4) % 2 == 0) and "_" or ""
	local txt = TITLE:sub(1, shownChars) .. cursor
	title.Text, titleShadow.Text = txt, txt

	-- sparkles drift up out of the clover
	nextSpark -= dt
	if nextSpark <= 0 then
		nextSpark = spinBoost > 100 and 0.04 or 0.35
		for _, sp in ipairs(sparkles) do
			if sp.life <= 0 then
				sp.life, sp.vx = 1, (math.random() - 0.5) * 30
				sp.x, sp.y = 24, H / 2
				break
			end
		end
	end
	for _, sp in ipairs(sparkles) do
		if sp.life > 0 then
			sp.life -= dt * 1.2
			sp.x += sp.vx * dt
			sp.y -= 22 * dt
			sp.img.Position = UDim2.fromOffset(sp.x, sp.y)
			sp.img.Rotation += 200 * dt
			sp.img.ImageTransparency = 1 - math.max(0, sp.life) * 0.8
		end
	end
	cloverGlow.Rotation = clover.Rotation
	local breathe = (math.sin(t * 2.5) + 1) / 2
	cloverGlow.Size = UDim2.fromOffset(30 + breathe * 8, 30 + breathe * 8)
	cloverGlow.ImageTransparency = 0.65 + breathe * 0.2

	-- hovering title with shimmering gradient
	local bob = math.sin(t * 2.8) * 2.5
	title.Position = UDim2.new(0, TITLE_X, 0, bob)
	titleShadow.Position = UDim2.new(0, TITLE_X + 1, 0, bob + 2 - bob * 0.3)
	titleGrad.Offset = Vector2.new(math.sin(t * 1.5) * 0.6, 0)

	-- accent line + sheen
	accentGrad.Offset = Vector2.new(math.sin(t * 0.9) * 0.7, 0)
	sheen.Position = UDim2.new(0, ((t * 180) % (W * 2.5)) - 70, 0, 0)

	-- border glows when hovered
	local m = UIS:GetMouseLocation()
	local ap, as = holder.AbsolutePosition, holder.AbsoluteSize
	local inside = m.X >= ap.X and m.X <= ap.X + as.X and m.Y >= ap.Y and m.Y <= ap.Y + as.Y
	border.Color = border.Color:Lerp(inside and C.Accent or C.Border, math.min(1, dt * 10))

	frames += 1
	acc += dt
	if acc >= 0.5 then
		local fps = math.floor(frames / acc + 0.5)
		setStat(fpsValue, fpsDot, tostring(fps), grade(fps, 55, 30))
		local ping = pingMs()
		if ping then
			setStat(pingValue, pingDot, math.floor(ping + 0.5) .. "ms", grade(ping, 80, 160, true))
		else
			setStat(pingValue, pingDot, "--", C.Mid)
		end
		pushFps(fps)
		local secs = math.floor(os.clock() - sessionStart)
		timeValue.Text = secs >= 3600 and string.format("%d:%02d:%02d", secs // 3600, secs // 60 % 60, secs % 60)
			or string.format("%02d:%02d", secs // 60, secs % 60)
		frames, acc = 0, 0
	end
end)
