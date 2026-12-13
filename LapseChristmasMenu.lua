-- Lapse Productions | Christmas menu (Linoria look) for Delta
-- Tap the green bar at the top to open/close. RightShift also toggles on PC.

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local LocalPlayer = Players.LocalPlayer

local CONFIG = {
	ClickSound = "rbxasset://sounds/electronicpingshort.wav",
	OpenSound = "rbxasset://sounds/electronicpingshort.wav",
	ToggleKey = Enum.KeyCode.RightShift,
}

-- Linoria palette, accent swapped for Christmas red
local C = {
	Main = Color3.fromRGB(28, 28, 28),
	Back = Color3.fromRGB(20, 20, 20),
	Outline = Color3.fromRGB(50, 50, 50),
	Black = Color3.fromRGB(0, 0, 0),
	Accent = Color3.fromRGB(196, 32, 44),
	Green = Color3.fromRGB(22, 120, 58),
	BarBg = Color3.fromRGB(11, 36, 21),
	BarIn = Color3.fromRGB(20, 58, 35),
	Text = Color3.fromRGB(255, 255, 255),
	Dim = Color3.fromRGB(150, 150, 150),
	Gold = Color3.fromRGB(255, 210, 90),
}
local FONT = Enum.Font.Code

local function getParent()
	local ok, h = pcall(function() return gethui() end)
	if ok and h then return h end
	ok, h = pcall(function() return game:GetService("CoreGui") end)
	if ok and h then return h end
	return LocalPlayer:WaitForChild("PlayerGui")
end

local root = getParent()
local old = root:FindFirstChild("LapseXmas")
if old then old:Destroy() end

local gui = Instance.new("ScreenGui")
gui.Name = "LapseXmas"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.DisplayOrder = 999
gui.Parent = root

local function new(class, props, kids)
	local o = Instance.new(class)
	for k, v in pairs(props) do
		if k ~= "Parent" then o[k] = v end
	end
	for _, c in ipairs(kids or {}) do c.Parent = o end
	if props.Parent then o.Parent = props.Parent end
	return o
end

local function tw(o, t, p)
	TweenService:Create(o, TweenInfo.new(t, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), p):Play()
end

-- Linoria boxes: 1px black outer border, 1px grey inner border, filled body
local function box(props)
	local outer = new("Frame", {
		BackgroundColor3 = C.Black, BorderSizePixel = 0,
		Position = props.Position or UDim2.new(), Size = props.Size or UDim2.new(),
		AnchorPoint = props.AnchorPoint or Vector2.zero,
		ZIndex = props.ZIndex or 1, Parent = props.Parent,
	})
	local inner = new("Frame", {
		BackgroundColor3 = props.Color or C.Main, BorderSizePixel = 0,
		BorderColor3 = props.InnerOutline or C.Outline, BorderMode = Enum.BorderMode.Inset,
		Position = UDim2.fromOffset(1, 1), Size = UDim2.new(1, -2, 1, -2),
		ZIndex = (props.ZIndex or 1) + 1, Parent = outer,
	})
	inner.BorderSizePixel = 1
	return outer, inner
end

local function label(props)
	return new("TextLabel", {
		BackgroundTransparency = 1, Font = FONT, TextSize = props.TextSize or 14,
		TextColor3 = props.Color or C.Text, Text = props.Text or "",
		TextXAlignment = props.X or Enum.TextXAlignment.Left,
		TextStrokeTransparency = 0, TextStrokeColor3 = C.Black,
		Position = props.Position or UDim2.new(), Size = props.Size or UDim2.fromScale(1, 1),
		ZIndex = props.ZIndex or 5, RichText = props.RichText or false, Parent = props.Parent,
	})
end

local function sound(id, vol)
	local s = new("Sound", { SoundId = id, Volume = vol or 0.45, Parent = gui })
	s:Play()
	task.delay(2, function() s:Destroy() end)
end

local function isPress(i)
	return i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch
end
local function isMove(i)
	return i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch
end

-- click VFX: small square flash + a few sparkles at the press point
local fxLayer = new("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 200, Parent = gui })
local SPARK_COLORS = { C.Accent, C.Gold, Color3.new(1, 1, 1), Color3.fromRGB(60, 200, 110) }
local function clickFx(pos)
	sound(CONFIG.ClickSound, 0.35)
	local ring = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(pos.X, pos.Y),
		Size = UDim2.fromOffset(4, 4), BackgroundTransparency = 1, ZIndex = 200, Parent = fxLayer,
	}, { new("UIStroke", { Color = C.Accent, Thickness = 1 }) })
	tw(ring, 0.3, { Size = UDim2.fromOffset(26, 26), Rotation = 45 })
	tw(ring.UIStroke, 0.3, { Transparency = 1 })
	task.delay(0.32, function() ring:Destroy() end)
	for _ = 1, 5 do
		local a = math.random() * math.pi * 2
		local d = math.random(10, 22)
		local p = new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(pos.X, pos.Y),
			Size = UDim2.fromOffset(2, 2), BorderSizePixel = 0,
			BackgroundColor3 = SPARK_COLORS[math.random(#SPARK_COLORS)], ZIndex = 201, Parent = fxLayer,
		})
		tw(p, 0.35, { Position = UDim2.fromOffset(pos.X + math.cos(a) * d, pos.Y + math.sin(a) * d), BackgroundTransparency = 1 })
		task.delay(0.36, function() p:Destroy() end)
	end
end

local function onPress(obj, fn)
	obj.InputBegan:Connect(function(i)
		if isPress(i) then
			clickFx(i.Position)
			fn(i)
		end
	end)
end

local function draggable(handle, frame)
	local dragging, startPos, startIn
	handle.InputBegan:Connect(function(i)
		if isPress(i) then
			dragging, startPos, startIn = true, frame.Position, i.Position
			i.Changed:Connect(function()
				if i.UserInputState == Enum.UserInputState.End then dragging = false end
			end)
		end
	end)
	UserInputService.InputChanged:Connect(function(i)
		if dragging and isMove(i) then
			local d = i.Position - startIn
			frame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
		end
	end)
end

-- candy-cane stripe line (red/white)
local stripes = {}
local function candyLine(parent, height, z)
	local holder = new("Frame", {
		BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ClipsDescendants = true,
		Size = UDim2.new(1, 0, 0, height), ZIndex = z, Parent = parent,
	})
	local g = new("UIGradient", { Parent = holder })
	local kp = {}
	local n = 8
	for k = 0, n do
		local col = (k % 2 == 0) and Color3.fromRGB(205, 30, 40) or Color3.fromRGB(245, 245, 245)
		local t = k / n
		table.insert(kp, ColorSequenceKeypoint.new(t, col))
		if k < n then table.insert(kp, ColorSequenceKeypoint.new(math.min(t + 1 / n - 0.001, 1), col)) end
	end
	g.Color = ColorSequence.new(kp)
	g.Rotation = 0
	table.insert(stripes, g)
	return holder
end

-- "Lapse Productions" Christmas text: alternating red / white letters, gold initials
local function xmasRich(text)
	local out, idx = {}, 0
	for ch in text:gmatch(".") do
		if ch == " " then
			table.insert(out, " ")
		else
			idx += 1
			local col
			if idx == 1 or (out[#out] == " ") then col = "#FFD25A"
			elseif idx % 2 == 0 then col = "#E8323C"
			else col = "#FFFFFF" end
			table.insert(out, string.format('<font color="%s">%s</font>', col, ch))
		end
	end
	return table.concat(out)
end

--==================== TOP BAR (Linoria watermark style) ====================
local barOuter, barInner = box({
	AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 6),
	Size = UDim2.fromOffset(196, 22), Color = C.BarBg, InnerOutline = C.BarIn, ZIndex = 50, Parent = gui,
})
candyLine(barInner, 1, 53)

local treeHolder = new("Frame", {
	BackgroundTransparency = 1, Position = UDim2.fromOffset(3, 1), Size = UDim2.fromOffset(18, 18), ZIndex = 53, Parent = barInner,
})
local tree = new("TextLabel", {
	BackgroundTransparency = 1, Text = "🎄", TextScaled = true,
	AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1),
	ZIndex = 54, Parent = treeHolder,
})
new("Frame", {
	BackgroundColor3 = C.BarIn, BorderSizePixel = 0, Position = UDim2.fromOffset(23, 4),
	Size = UDim2.new(0, 1, 1, -8), ZIndex = 53, Parent = barInner,
})
local barText = label({
	Text = xmasRich("Lapse Productions"), RichText = true, TextSize = 14,
	Position = UDim2.fromOffset(29, 1), Size = UDim2.new(1, -33, 1, 0), ZIndex = 54, Parent = barInner,
})
barText.Font = Enum.Font.SourceSansBold
barText.TextSize = 15

local barButton = new("TextButton", {
	BackgroundTransparency = 1, Text = "", Size = UDim2.fromScale(1, 1), ZIndex = 60, Parent = barOuter,
})

--==================== WINDOW ====================
local W, H = 520, 380
local winOuter, win = box({
	AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(W, H), Color = C.Main, ZIndex = 10, Parent = gui,
})
winOuter.Visible = false
local winScale = new("UIScale", { Parent = winOuter })
candyLine(win, 2, 12)

local title = label({
	Text = 'Lapse Productions <font color="#9a9a9a">|</font> <font color="#E8323C">Christmas</font>',
	RichText = true, Position = UDim2.fromOffset(7, 3), Size = UDim2.new(1, -14, 0, 20), ZIndex = 12, Parent = win,
})
local dragHandle = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 24), ZIndex = 12, Parent = win })
draggable(dragHandle, winOuter)

-- body
local _, body = box({
	Position = UDim2.fromOffset(6, 24), Size = UDim2.new(1, -12, 1, -30), Color = C.Back, ZIndex = 12, Parent = win,
})

local tabRow = new("Frame", {
	BackgroundTransparency = 1, Position = UDim2.fromOffset(6, 6), Size = UDim2.new(1, -12, 0, 21), ZIndex = 14, Parent = body,
}, { new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 0) }) })

local _, pageArea = box({
	Position = UDim2.fromOffset(6, 26), Size = UDim2.new(1, -12, 1, -32), Color = C.Main, ZIndex = 14, Parent = body,
})

-- snow behind content
local snowLayer = new("Frame", { BackgroundTransparency = 1, ClipsDescendants = true, Size = UDim2.fromScale(1, 1), ZIndex = 15, Parent = pageArea })

local Library = { Toggles = {}, Options = {} }
local tabs = {}

local function selectTab(t)
	for _, o in ipairs(tabs) do
		local on = o == t
		o.page.Visible = on
		o.inner.BackgroundColor3 = on and C.Main or C.Back
		o.cover.Visible = on
		o.text.TextColor3 = on and C.Text or C.Dim
	end
end

local function groupbox(column, name)
	local outer, inner = box({ Size = UDim2.new(1, 0, 0, 30), Color = C.Back, ZIndex = 17, Parent = column })
	new("Frame", { BackgroundColor3 = C.Accent, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 2), ZIndex = 19, Parent = inner })
	label({ Text = name, Position = UDim2.fromOffset(4, 3), Size = UDim2.new(1, -8, 0, 16), ZIndex = 19, Parent = inner })
	local list = new("Frame", {
		BackgroundTransparency = 1, Position = UDim2.fromOffset(4, 22), Size = UDim2.new(1, -8, 0, 0), ZIndex = 19, Parent = inner,
	})
	local layout = new("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder, Parent = list })
	layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
		outer.Size = UDim2.new(1, 0, 0, layout.AbsoluteContentSize.Y + 30)
	end)

	local g = {}

	function g:AddToggle(id, text, default, cb)
		local row = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 15), ZIndex = 20, Parent = list })
		local _, check = box({ Size = UDim2.fromOffset(13, 13), Position = UDim2.fromOffset(0, 1), Color = C.Main, ZIndex = 20, Parent = row })
		local lbl = label({ Text = text, Color = C.Dim, Position = UDim2.fromOffset(19, 0), Size = UDim2.new(1, -19, 1, 0), ZIndex = 21, Parent = row })
		local hit = new("TextButton", { BackgroundTransparency = 1, Text = "", Size = UDim2.fromScale(1, 1), ZIndex = 25, Parent = row })
		local obj = { Value = false }
		function obj:SetValue(v)
			obj.Value = v
			tw(check, 0.12, { BackgroundColor3 = v and C.Accent or C.Main })
			check.BorderColor3 = v and Color3.fromRGB(120, 18, 26) or C.Outline
			lbl.TextColor3 = v and C.Text or C.Dim
			if cb then task.spawn(cb, v) end
		end
		onPress(hit, function() obj:SetValue(not obj.Value) end)
		obj:SetValue(default and true or false)
		Library.Toggles[id] = obj
		return obj
	end

	function g:AddSlider(id, text, min, max, default, cb)
		local row = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 32), ZIndex = 20, Parent = list })
		label({ Text = text, Position = UDim2.fromOffset(0, 0), Size = UDim2.new(1, 0, 0, 14), ZIndex = 21, Parent = row })
		local bOuter, bar = box({ Position = UDim2.fromOffset(0, 16), Size = UDim2.new(1, 0, 0, 15), Color = C.Main, ZIndex = 20, Parent = row })
		local fill = new("Frame", { BackgroundColor3 = C.Accent, BorderSizePixel = 0, Size = UDim2.fromScale(0, 1), ZIndex = 22, Parent = bar })
		local val = label({ Text = "", X = Enum.TextXAlignment.Center, ZIndex = 23, Parent = bar })
		val.TextSize = 13
		local obj = { Value = default }
		function obj:SetValue(v)
			v = math.clamp(math.floor(v + 0.5), min, max)
			obj.Value = v
			fill.Size = UDim2.fromScale((v - min) / (max - min), 1)
			val.Text = string.format("%d/%d", v, max)
			if cb then task.spawn(cb, v) end
		end
		local sliding = false
		local function set(x)
			obj:SetValue(min + (max - min) * math.clamp((x - bar.AbsolutePosition.X) / bar.AbsoluteSize.X, 0, 1))
		end
		bOuter.InputBegan:Connect(function(i)
			if isPress(i) then sliding = true; sound(CONFIG.ClickSound, 0.25); set(i.Position.X) end
		end)
		UserInputService.InputChanged:Connect(function(i) if sliding and isMove(i) then set(i.Position.X) end end)
		UserInputService.InputEnded:Connect(function(i) if isPress(i) then sliding = false end end)
		obj:SetValue(default)
		Library.Options[id] = obj
		return obj
	end

	function g:AddButton(text, cb)
		local bOuter, b = box({ Size = UDim2.new(1, 0, 0, 20), Color = C.Main, ZIndex = 20, Parent = list })
		label({ Text = text, X = Enum.TextXAlignment.Center, ZIndex = 22, Parent = b })
		local hit = new("TextButton", { BackgroundTransparency = 1, Text = "", Size = UDim2.fromScale(1, 1), ZIndex = 25, Parent = bOuter })
		hit.MouseEnter:Connect(function() b.BorderColor3 = C.Accent end)
		hit.MouseLeave:Connect(function() b.BorderColor3 = C.Outline end)
		onPress(hit, function()
			b.BackgroundColor3 = C.Accent
			tw(b, 0.25, { BackgroundColor3 = C.Main })
			if cb then task.spawn(cb) end
		end)
	end

	function g:AddLabel(text)
		label({ Text = text, Color = C.Dim, Size = UDim2.new(1, 0, 0, 14), ZIndex = 21, Parent = list })
	end

	return g
end

function Library:AddTab(name)
	local width = #name * 8 + 20
	local tOuter, tInner = box({ Size = UDim2.fromOffset(width, 21), Color = C.Back, ZIndex = 15, Parent = tabRow })
	local text = label({ Text = name, X = Enum.TextXAlignment.Center, ZIndex = 17, Parent = tInner })
	-- hides the seam between the active tab and the page box, like Linoria
	local cover = new("Frame", {
		BackgroundColor3 = C.Main, BorderSizePixel = 0, Position = UDim2.new(0, 0, 1, 0),
		Size = UDim2.new(1, 0, 0, 3), ZIndex = 18, Visible = false, Parent = tInner,
	})
	local hit = new("TextButton", { BackgroundTransparency = 1, Text = "", Size = UDim2.fromScale(1, 1), ZIndex = 19, Parent = tOuter })

	local page = new("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Visible = false, ZIndex = 16, Parent = pageArea })
	local function column(x)
		return new("ScrollingFrame", {
			BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 0,
			AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(),
			Position = UDim2.new(x, x == 0 and 7 or 3, 0, 7), Size = UDim2.new(0.5, -10, 1, -14),
			ZIndex = 16, Parent = page,
		}, { new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }) })
	end
	local left, right = column(0), column(0.5)

	local t = { page = page, inner = tInner, cover = cover, text = text }
	table.insert(tabs, t)
	onPress(hit, function() selectTab(t) end)
	if #tabs == 1 then selectTab(t) end

	function t:AddLeftGroupbox(n) return groupbox(left, n) end
	function t:AddRightGroupbox(n) return groupbox(right, n) end
	return t
end

--==================== OPEN / CLOSE ====================
local isOpen = false
local function setOpen(v)
	isOpen = v
	sound(CONFIG.OpenSound, 0.5)
	if v then
		winOuter.Visible = true
		winScale.Scale = 0.92
		tw(winScale, 0.18, { Scale = 1 })
	else
		tw(winScale, 0.12, { Scale = 0.92 })
		task.delay(0.12, function() if not isOpen then winOuter.Visible = false end end)
	end
end
function Library:Toggle() setOpen(not isOpen) end

onPress(barButton, function() setOpen(not isOpen) end)
barButton.MouseEnter:Connect(function() barInner.BorderColor3 = C.Green end)
barButton.MouseLeave:Connect(function() barInner.BorderColor3 = C.BarIn end)
UserInputService.InputBegan:Connect(function(i, gp)
	if not gp and i.KeyCode == CONFIG.ToggleKey then setOpen(not isOpen) end
end)

--==================== PER-FRAME ANIMATION ====================
local snowOn, snowRate, acc = true, 5, 0
local flakes = {}
local spin = 0
local conn = RunService.RenderStepped:Connect(function(dt)
	-- 3D-style spin around the vertical axis: squash X by cos(angle)
	spin = (spin + dt * 3) % (math.pi * 2)
	local c = math.cos(spin)
	tree.Size = UDim2.fromScale(math.max(math.abs(c), 0.08), 1)


	if winOuter.Visible and snowOn then
		acc += dt * snowRate
		while acc >= 1 and #flakes < 80 do
			acc -= 1
			local s = math.random(1, 2)
			local f = new("Frame", {
				BorderSizePixel = 0, BackgroundColor3 = Color3.new(1, 1, 1),
				BackgroundTransparency = 0.3 + math.random() * 0.5,
				Position = UDim2.new(math.random(), 0, 0, -4), Size = UDim2.fromOffset(s, s),
				ZIndex = 15, Parent = snowLayer,
			})
			table.insert(flakes, { f = f, vy = math.random(18, 40), phase = math.random() * 6, x = 0 })
		end
	end
	local hgt = snowLayer.AbsoluteSize.Y
	for i = #flakes, 1, -1 do
		local s = flakes[i]
		s.phase += dt * 2
		local p = s.f.Position
		local y = p.Y.Offset + s.vy * dt
		s.f.Position = UDim2.new(p.X.Scale, math.sin(s.phase) * 6, 0, y)
		if y > hgt + 4 then s.f:Destroy(); table.remove(flakes, i) end
	end
end)

--==================== CONTENT ====================
local Main = Library:AddTab("Main")
local Visuals = Library:AddTab("Visuals")
local Settings = Library:AddTab("Settings")

local player = Main:AddLeftGroupbox("Player")
player:AddSlider("WalkSpeed", "WalkSpeed", 16, 120, 16, function(v)
	local h = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
	if h then h.WalkSpeed = v end
end)
player:AddSlider("JumpPower", "JumpPower", 50, 200, 50, function(v)
	local h = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
	if h then h.UseJumpPower = true; h.JumpPower = v end
end)

local misc = Main:AddRightGroupbox("Misc")
misc:AddToggle("Example", "Example toggle", false, function(v) print("[Lapse] example", v) end)
misc:AddButton("Merry Christmas", function() print("[Lapse] Merry Christmas") end)

local fx = Visuals:AddLeftGroupbox("Menu effects")
fx:AddToggle("Snow", "Snowfall", true, function(v) snowOn = v end)
fx:AddSlider("SnowRate", "Snow amount", 1, 25, 5, function(v) snowRate = v end)

local info = Settings:AddLeftGroupbox("Menu")
info:AddLabel("Tap the top bar to toggle")
info:AddLabel("PC: RightShift")
info:AddButton("Unload", function()
	conn:Disconnect()
	gui:Destroy()
end)

local credits = Settings:AddRightGroupbox("Credits")
credits:AddLabel("Lapse Productions")

return Library
