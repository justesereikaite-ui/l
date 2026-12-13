-- Lapse Productions | Christmas menu (Linoria-style) for Delta
-- Tap/click the green top bar to open/close the menu. RightShift also toggles on PC.

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")

local CONFIG = {
	ClickSound = "rbxasset://sounds/electronicpingshort.wav", -- ships with the Roblox client
	ToggleSound = "rbxasset://sounds/electronicpingshort.wav",
	ToggleKey = Enum.KeyCode.RightShift,
	Title = "Lapse Productions",
}

local Theme = {
	Bg = Color3.fromRGB(18, 22, 20),
	Panel = Color3.fromRGB(24, 30, 27),
	Outline = Color3.fromRGB(40, 50, 45),
	Accent = Color3.fromRGB(200, 30, 45),
	Green = Color3.fromRGB(14, 64, 34),
	Gold = Color3.fromRGB(255, 205, 80),
	Text = Color3.fromRGB(235, 235, 235),
	SubText = Color3.fromRGB(160, 170, 165),
}

local function guiParent()
	local ok, h = pcall(function() return gethui and gethui() end)
	if ok and h then return h end
	ok, h = pcall(function() return game:GetService("CoreGui") end)
	if ok and h then return h end
	return Players.LocalPlayer:WaitForChild("PlayerGui")
end

local parent = guiParent()
local old = parent:FindFirstChild("LapseXmas")
if old then old:Destroy() end

local gui = Instance.new("ScreenGui")
gui.Name = "LapseXmas"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = parent

local function new(class, props, children)
	local o = Instance.new(class)
	for k, v in pairs(props or {}) do o[k] = v end
	for _, c in ipairs(children or {}) do c.Parent = o end
	return o
end
local function corner(r) return new("UICorner", { CornerRadius = UDim.new(0, r) }) end
local function stroke(c, t) return new("UIStroke", { Color = c, Thickness = t or 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }) end
local function tween(o, t, p) TweenService:Create(o, TweenInfo.new(t, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), p):Play() end

-- SFX
local function playSound(id, vol)
	local s = new("Sound", { SoundId = id, Volume = vol or 0.5, Parent = gui })
	s:Play()
	s.Ended:Connect(function() s:Destroy() end)
	task.delay(3, function() if s.Parent then s:Destroy() end end)
end

-- VFX: click ripple at a point inside a frame
local function ripple(target, pos)
	local p = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(pos.X - target.AbsolutePosition.X, pos.Y - target.AbsolutePosition.Y),
		Size = UDim2.fromOffset(0, 0),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 0.6,
		ZIndex = target.ZIndex + 5,
		Parent = target,
	}, { corner(999) })
	target.ClipsDescendants = true
	local size = math.max(target.AbsoluteSize.X, target.AbsoluteSize.Y) * 2
	tween(p, 0.45, { Size = UDim2.fromOffset(size, size), BackgroundTransparency = 1 })
	task.delay(0.5, function() p:Destroy() end)
end

local function clickFx(target, input)
	playSound(CONFIG.ClickSound, 0.4)
	local pos = input and input.Position or (target.AbsolutePosition + target.AbsoluteSize / 2)
	ripple(target, Vector2.new(pos.X, pos.Y))
end

local function isPress(input)
	return input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
end

-- Dragging (mouse + touch)
local function makeDraggable(handle, frame)
	local dragging, startPos, startInput
	handle.InputBegan:Connect(function(input)
		if isPress(input) then
			dragging, startPos, startInput = true, frame.Position, input.Position
			input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then dragging = false end
			end)
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			local d = input.Position - startInput
			frame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
		end
	end)
end

-- Animated candy-cane gradient for Christmas text
local function candyGradient(parentObj)
	local g = new("UIGradient", {
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(230, 40, 50)),
			ColorSequenceKeypoint.new(0.25, Color3.fromRGB(255, 255, 255)),
			ColorSequenceKeypoint.new(0.5, Color3.fromRGB(40, 200, 90)),
			ColorSequenceKeypoint.new(0.75, Color3.fromRGB(255, 215, 90)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(230, 40, 50)),
		}),
		Parent = parentObj,
	})
	return g
end

--==================== TOP BAR ====================
local bar = new("TextButton", {
	Name = "TopBar",
	AutoButtonColor = false,
	Text = "",
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 8),
	Size = UDim2.fromOffset(320, 30),
	BackgroundColor3 = Theme.Green,
	Parent = gui,
}, { corner(6), stroke(Color3.fromRGB(30, 110, 60), 1) })

local tree = new("TextLabel", {
	BackgroundTransparency = 1,
	Text = "🎄",
	TextScaled = true,
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.new(0, 18, 0.5, 0),
	Size = UDim2.fromOffset(24, 24),
	Parent = bar,
})

local barText = new("TextLabel", {
	BackgroundTransparency = 1,
	Text = "❄ " .. CONFIG.Title .. " ❄",
	Font = Enum.Font.FredokaOne,
	TextSize = 17,
	TextColor3 = Color3.new(1, 1, 1),
	TextXAlignment = Enum.TextXAlignment.Left,
	Position = UDim2.fromOffset(38, 0),
	Size = UDim2.new(1, -44, 1, 0),
	Parent = bar,
}, { new("UIStroke", { Color = Color3.fromRGB(60, 0, 0), Thickness = 1 }) })
local barGrad = candyGradient(barText)

--==================== MENU WINDOW ====================
local win = new("Frame", {
	Name = "Window",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(480, 320),
	BackgroundColor3 = Theme.Bg,
	Visible = false,
	Parent = gui,
}, { corner(4), stroke(Theme.Accent, 1) })
local winScale = new("UIScale", { Scale = 1, Parent = win })

-- accent line (Linoria-style)
new("Frame", { BackgroundColor3 = Theme.Accent, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 2), Parent = win })

local titleBar = new("TextLabel", {
	BackgroundTransparency = 1,
	Text = "🎅  " .. CONFIG.Title .. "  |  Christmas Edition",
	Font = Enum.Font.FredokaOne,
	TextSize = 15,
	TextColor3 = Color3.new(1, 1, 1),
	TextXAlignment = Enum.TextXAlignment.Left,
	Position = UDim2.fromOffset(10, 4),
	Size = UDim2.new(1, -20, 0, 24),
	Parent = win,
})
local titleGrad = candyGradient(titleBar)
makeDraggable(titleBar, win)
titleBar.Active = true

-- snow VFX layer inside window
local snowLayer = new("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ClipsDescendants = true, ZIndex = 50, Parent = win })

local tabBar = new("Frame", {
	BackgroundColor3 = Theme.Panel,
	Position = UDim2.fromOffset(8, 32),
	Size = UDim2.new(1, -16, 0, 26),
	Parent = win,
}, { corner(3), stroke(Theme.Outline), new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 2) }) })

local pages = new("Frame", {
	BackgroundColor3 = Theme.Panel,
	Position = UDim2.fromOffset(8, 64),
	Size = UDim2.new(1, -16, 1, -72),
	Parent = win,
}, { corner(3), stroke(Theme.Outline) })

local Library = { Toggles = {}, Options = {} }
local tabs, currentTab = {}, nil

local function selectTab(t)
	for _, o in ipairs(tabs) do
		o.page.Visible = (o == t)
		tween(o.btn, 0.15, { TextColor3 = (o == t) and Theme.Gold or Theme.SubText })
	end
	currentTab = t
end

function Library:AddTab(name)
	local btn = new("TextButton", {
		AutoButtonColor = false,
		BackgroundTransparency = 1,
		Text = name,
		Font = Enum.Font.Code,
		TextSize = 14,
		TextColor3 = Theme.SubText,
		Size = UDim2.new(0, 100, 1, 0),
		Parent = tabBar,
	})
	local page = new("ScrollingFrame", {
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 3,
		ScrollBarImageColor3 = Theme.Accent,
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		CanvasSize = UDim2.new(),
		Size = UDim2.fromScale(1, 1),
		Visible = false,
		Parent = pages,
	}, {
		new("UIListLayout", { Padding = UDim.new(0, 6) }),
		new("UIPadding", { PaddingTop = UDim.new(0, 8), PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }),
	})
	local tab = { btn = btn, page = page }
	table.insert(tabs, tab)
	btn.InputBegan:Connect(function(i) if isPress(i) then clickFx(btn, i); selectTab(tab) end end)
	if not currentTab then selectTab(tab) end

	function tab:AddToggle(id, text, default, callback)
		local state = default and true or false
		local row = new("TextButton", { AutoButtonColor = false, Text = "", BackgroundColor3 = Theme.Bg, Size = UDim2.new(1, 0, 0, 26), Parent = page }, { corner(3), stroke(Theme.Outline) })
		local box = new("Frame", { Position = UDim2.fromOffset(6, 6), Size = UDim2.fromOffset(14, 14), BackgroundColor3 = state and Theme.Accent or Theme.Panel, Parent = row }, { corner(3), stroke(Theme.Outline) })
		new("TextLabel", { BackgroundTransparency = 1, Text = text, Font = Enum.Font.Code, TextSize = 14, TextColor3 = Theme.Text, TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.fromOffset(28, 0), Size = UDim2.new(1, -32, 1, 0), Parent = row })
		local obj = { Value = state }
		function obj:SetValue(v)
			obj.Value = v
			tween(box, 0.15, { BackgroundColor3 = v and Theme.Accent or Theme.Panel })
			if callback then task.spawn(callback, v) end
		end
		row.InputBegan:Connect(function(i) if isPress(i) then clickFx(row, i); obj:SetValue(not obj.Value) end end)
		Library.Toggles[id] = obj
		return obj
	end

	function tab:AddSlider(id, text, min, max, default, callback)
		local row = new("Frame", { BackgroundColor3 = Theme.Bg, Size = UDim2.new(1, 0, 0, 40), Parent = page }, { corner(3), stroke(Theme.Outline) })
		local label = new("TextLabel", { BackgroundTransparency = 1, Font = Enum.Font.Code, TextSize = 14, TextColor3 = Theme.Text, TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.fromOffset(6, 2), Size = UDim2.new(1, -12, 0, 18), Parent = row })
		local track = new("TextButton", { AutoButtonColor = false, Text = "", BackgroundColor3 = Theme.Panel, Position = UDim2.fromOffset(6, 24), Size = UDim2.new(1, -12, 0, 10), Parent = row }, { corner(3), stroke(Theme.Outline) })
		local fill = new("Frame", { BackgroundColor3 = Theme.Accent, Size = UDim2.fromScale(0, 1), Parent = track }, { corner(3) })
		local obj = { Value = default }
		function obj:SetValue(v)
			v = math.clamp(math.floor(v + 0.5), min, max)
			obj.Value = v
			fill.Size = UDim2.fromScale((v - min) / (max - min), 1)
			label.Text = string.format("%s: %d", text, v)
			if callback then task.spawn(callback, v) end
		end
		obj:SetValue(default)
		local sliding = false
		local function update(x)
			local a = math.clamp((x - track.AbsolutePosition.X) / track.AbsoluteSize.X, 0, 1)
			obj:SetValue(min + (max - min) * a)
		end
		track.InputBegan:Connect(function(i)
			if isPress(i) then sliding = true; playSound(CONFIG.ClickSound, 0.3); update(i.Position.X) end
		end)
		UserInputService.InputChanged:Connect(function(i)
			if sliding and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then update(i.Position.X) end
		end)
		UserInputService.InputEnded:Connect(function(i) if isPress(i) then sliding = false end end)
		Library.Options[id] = obj
		return obj
	end

	function tab:AddButton(text, callback)
		local b = new("TextButton", { AutoButtonColor = false, Text = text, Font = Enum.Font.Code, TextSize = 14, TextColor3 = Theme.Text, BackgroundColor3 = Theme.Bg, Size = UDim2.new(1, 0, 0, 26), Parent = page }, { corner(3), stroke(Theme.Outline) })
		b.MouseEnter:Connect(function() tween(b, 0.12, { BackgroundColor3 = Theme.Green }) end)
		b.MouseLeave:Connect(function() tween(b, 0.12, { BackgroundColor3 = Theme.Bg }) end)
		b.InputBegan:Connect(function(i) if isPress(i) then clickFx(b, i); if callback then task.spawn(callback) end end end)
		return b
	end

	return tab
end

--==================== OPEN / CLOSE ====================
local open = false
local function setOpen(v)
	open = v
	playSound(CONFIG.ToggleSound, 0.5)
	if v then
		win.Visible = true
		winScale.Scale = 0.85
		tween(winScale, 0.2, { Scale = 1 })
	else
		tween(winScale, 0.15, { Scale = 0.85 })
		task.delay(0.15, function() if not open then win.Visible = false end end)
	end
end
function Library:Toggle() setOpen(not open) end

bar.InputBegan:Connect(function(i)
	if isPress(i) then clickFx(bar, i); setOpen(not open) end
end)
UserInputService.InputBegan:Connect(function(i, gp)
	if not gp and i.KeyCode == CONFIG.ToggleKey then setOpen(not open) end
end)

--==================== ANIMATION LOOP ====================
local snowEnabled, snowRate, acc = true, 6, 0
local flakes = {}
local conn = RunService.RenderStepped:Connect(function(dt)
	tree.Rotation = (tree.Rotation + 180 * dt) % 360
	local shift = (os.clock() * 0.25) % 2 - 1
	barGrad.Offset = Vector2.new(shift, 0)
	titleGrad.Offset = Vector2.new(shift, 0)

	if win.Visible and snowEnabled then
		acc += dt * snowRate
		while acc >= 1 and #flakes < 120 do
			acc -= 1
			local f = new("TextLabel", {
				BackgroundTransparency = 1, Text = "❄", TextColor3 = Color3.new(1, 1, 1),
				TextTransparency = math.random() * 0.5, TextSize = math.random(8, 14),
				Position = UDim2.new(math.random(), 0, 0, -12), Size = UDim2.fromOffset(12, 12),
				ZIndex = 50, Parent = snowLayer,
			})
			table.insert(flakes, { f = f, vy = math.random(25, 55), vx = math.random(-10, 10) })
		end
	end
	for i = #flakes, 1, -1 do
		local s = flakes[i]
		local p = s.f.Position
		local y = p.Y.Offset + s.vy * dt
		s.f.Position = UDim2.new(p.X.Scale, p.X.Offset + s.vx * dt, 0, y)
		if y > snowLayer.AbsoluteSize.Y + 12 then s.f:Destroy(); table.remove(flakes, i) end
	end
end)

--==================== CONTENT ====================
local main = Library:AddTab("Main")
local fx = Library:AddTab("Effects")
local settings = Library:AddTab("Settings")

main:AddToggle("ExampleToggle", "Example toggle", false, function(v) print("[Lapse] toggle", v) end)
main:AddSlider("WalkSpeed", "WalkSpeed", 16, 100, 16, function(v)
	local h = Players.LocalPlayer.Character and Players.LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
	if h then h.WalkSpeed = v end
end)
main:AddButton("Merry Christmas! 🎁", function() print("[Lapse] Merry Christmas") end)

fx:AddToggle("Snow", "Snow in menu", true, function(v) snowEnabled = v end)
fx:AddSlider("SnowRate", "Snow amount", 1, 30, 6, function(v) snowRate = v end)

settings:AddButton("Unload", function()
	conn:Disconnect()
	gui:Destroy()
end)

return Library
