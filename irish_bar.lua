-- load guard: any error while the script starts is caught, printed to the console with the
-- line number, and shown on screen, instead of the script silently not loading
local __irishOk, __irishErr = xpcall(function()
-- irish.lol bar v11 — executor script (made for Delta).
-- Fixed at the top center. Tap the clover for a spin burst,
-- tap the bar to open/close the menu, RightShift hides it on PC. Running the script again plays the old bar out.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local TextService = game:GetService("TextService")
local UserInputService = game:GetService("UserInputService")
local Stats = game:GetService("Stats")

local env = (type(getgenv) == "function" and getgenv()) or shared

local GUI_NAME = "irish_lol_bar"
local TITLE = "irish.lol"
local SCRAMBLE = "abcdefghijklmnopqrstuvwxyz0123456789#$%&@"

-- decal 16488654069 "4 leaf clover by Xistra", drawn through its thumbnail
local CLOVER_IMAGE = "rbxthumb://type=Asset&id=16488654069&w=150&h=150"
local CLOVER_FALLBACK = "🍀"

local TOGGLE_KEY = Enum.KeyCode.RightShift

local BAR_WIDTH = 300
local BAR_HEIGHT = 28
local TILE_WIDTH = 30
local STRIP_HEIGHT = 18
local STRIP_GAP = 3
local TOP_OFFSET = 8
local DRAG_THRESHOLD = 6

local TITLE_FONT = Enum.Font.GothamBold
local TITLE_SIZE = 16
local LETTER_SPACING = 1
local STAT_FONT = Enum.Font.Code
local STAT_SIZE = 12

local GRAPH_BARS = 24
local GRAPH_HEIGHT = 10
local SAMPLE_INTERVAL = 0.5

local SPIN_INTRO = 900 -- degrees per second
local SPIN_IDLE = 110
local SPIN_BURST = 1500

local FPS_GOOD, FPS_OK = 50, 30
local PING_GOOD, PING_OK = 100, 200

local C = {
	bg = Color3.fromRGB(2, 8, 4),
	bgTop = Color3.fromRGB(6, 20, 10),
	tile = Color3.fromRGB(4, 14, 7),
	edge = Color3.fromRGB(12, 42, 21),
	edgeHot = Color3.fromRGB(24, 84, 42),
	line = Color3.fromRGB(10, 46, 22),
	lineHot = Color3.fromRGB(60, 220, 110),
	text = Color3.fromRGB(22, 96, 46),
	textHot = Color3.fromRGB(80, 230, 125),
	ghostA = Color3.fromRGB(60, 220, 110),
	ghostB = Color3.fromRGB(20, 140, 120),
	dim = Color3.fromRGB(18, 66, 33),
	mote = Color3.fromRGB(45, 170, 80),
	good = Color3.fromRGB(55, 200, 95),
	warn = Color3.fromRGB(215, 170, 45),
	bad = Color3.fromRGB(220, 65, 55),
}

local function make(className: string, props: { [string]: any }, parent: Instance?): any
	local inst: any = Instance.new(className)
	for key, value in pairs(props) do
		inst[key] = value
	end
	if parent then
		inst.Parent = parent
	end
	return inst
end

local function tween(inst: Instance, seconds: number, props: { [string]: any }, style: Enum.EasingStyle?, direction: Enum.EasingDirection?, repeats: number?, reverses: boolean?): Tween
	local tw = TweenService:Create(
		inst,
		TweenInfo.new(seconds, style or Enum.EasingStyle.Quint, direction or Enum.EasingDirection.Out, repeats or 0, reverses or false),
		props
	)
	tw:Play()
	return tw
end

local function randomGlyph(): string
	local i = math.random(1, #SCRAMBLE)
	return string.sub(SCRAMBLE, i, i)
end

local function mount(gui: ScreenGui): boolean
	local parents = {
		function() return gethui() end,
		function() return game:GetService("CoreGui") end,
		function() return Players.LocalPlayer:WaitForChild("PlayerGui") end,
	}
	for _, getParent in ipairs(parents) do
		local ok, parent = pcall(getParent)
		if ok and typeof(parent) == "Instance" then
			pcall(function()
				local old = parent:FindFirstChild(GUI_NAME)
				if old then
					old:Destroy()
				end
			end)
			if pcall(function() gui.Parent = parent end) then
				return true
			end
		end
	end
	return false
end

-- let a previous run play its exit animation
local previous = env.__irishLol
if type(previous) == "table" and type(previous.close) == "function" then
	pcall(previous.close)
end

-- ── build ──────────────────────────────────────────────────────────────

local homePos = UDim2.new(0.5, 0, 0, TOP_OFFSET)
local restPos = homePos

local gui = make("ScreenGui", {
	Name = GUI_NAME,
	ResetOnSpawn = false,
	IgnoreGuiInset = true,
	DisplayOrder = 999999,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
})

local root = make("Frame", {
	Name = "Root",
	AnchorPoint = Vector2.new(0.5, 0),
	Position = restPos - UDim2.fromOffset(0, 70),
	Size = UDim2.fromOffset(BAR_WIDTH, BAR_HEIGHT + STRIP_GAP + STRIP_HEIGHT),
	BackgroundTransparency = 1,
}, gui)

local bar = make("Frame", {
	Name = "Bar",
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.fromScale(0.5, 0),
	Size = UDim2.fromOffset(TILE_WIDTH, BAR_HEIGHT),
	BackgroundColor3 = C.bg,
	BorderSizePixel = 0,
	Active = true,
	ZIndex = 2,
}, root)
local barStroke = make("UIStroke", { Color = C.edge, Thickness = 1 }, bar)

-- HUD corner brackets just outside the bar
type Bracket = { frame: Frame, home: UDim2, out: UDim2 }
local brackets: { Bracket } = {}
for _, corner in ipairs({ Vector2.new(0, 0), Vector2.new(1, 0), Vector2.new(0, 1), Vector2.new(1, 1) }) do
	local sx = if corner.X == 0 then -1 else 1
	local sy = if corner.Y == 0 then -1 else 1
	local home = UDim2.new(corner.X, sx * 4, corner.Y, sy * 4)
	local holder = make("Frame", {
		AnchorPoint = corner,
		Position = home,
		Size = UDim2.fromOffset(7, 7),
		BackgroundTransparency = 1,
		ZIndex = 3,
	}, bar)
	make("Frame", {
		AnchorPoint = Vector2.new(0, corner.Y),
		Position = UDim2.fromScale(0, corner.Y),
		Size = UDim2.new(1, 0, 0, 1),
		BackgroundColor3 = C.edgeHot,
		BorderSizePixel = 0,
	}, holder)
	make("Frame", {
		AnchorPoint = Vector2.new(corner.X, 0),
		Position = UDim2.fromScale(corner.X, 0),
		Size = UDim2.new(0, 1, 1, 0),
		BackgroundColor3 = C.edgeHot,
		BorderSizePixel = 0,
	}, holder)
	table.insert(brackets, { frame = holder, home = home, out = home + UDim2.fromOffset(sx * 2, sy * 2) })
end

-- everything inside the bar is clipped by this frame
local content = make("Frame", {
	Name = "Content",
	Size = UDim2.fromScale(1, 1),
	BackgroundTransparency = 1,
	ClipsDescendants = true,
	ZIndex = 2,
}, bar)

local fill = make("Frame", {
	Name = "Fill",
	Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = Color3.new(1, 1, 1),
	BorderSizePixel = 0,
	ZIndex = 1,
}, content)
make("UIGradient", { Rotation = 90, Color = ColorSequence.new(C.bgTop, C.bg) }, fill)

local shine = make("Frame", {
	Name = "Shine",
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0, -40, 0, 0),
	Size = UDim2.new(0, 60, 1, 0),
	BackgroundColor3 = C.lineHot,
	BorderSizePixel = 0,
	ZIndex = 2,
}, content)
make("UIGradient", {
	Rotation = 15,
	Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.5, 0.88),
		NumberSequenceKeypoint.new(1, 1),
	}),
}, shine)

local scanline = make("Frame", {
	Name = "Scanline",
	Size = UDim2.new(1, 0, 0, 1),
	BackgroundColor3 = C.lineHot,
	BackgroundTransparency = 0.92,
	BorderSizePixel = 0,
	ZIndex = 3,
}, content)

local topLine = make("Frame", {
	Name = "TopLine",
	Size = UDim2.new(1, 0, 0, 2),
	BackgroundColor3 = Color3.new(1, 1, 1),
	BorderSizePixel = 0,
	ZIndex = 8,
}, content)
local topLineGradient = make("UIGradient", {
	Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, C.line),
		ColorSequenceKeypoint.new(0.4, C.line),
		ColorSequenceKeypoint.new(0.5, C.lineHot),
		ColorSequenceKeypoint.new(0.6, C.line),
		ColorSequenceKeypoint.new(1, C.line),
	}),
}, topLine)

-- clover tile at the left end
local tile = make("Frame", {
	Name = "CloverTile",
	Size = UDim2.new(0, TILE_WIDTH, 1, 0),
	BackgroundColor3 = C.tile,
	BorderSizePixel = 0,
	ZIndex = 5,
}, content)
make("Frame", {
	Name = "Divider",
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, 0, 0, 5),
	Size = UDim2.new(0, 1, 1, -10),
	BackgroundColor3 = C.edge,
	BorderSizePixel = 0,
	ZIndex = 2,
}, tile)

-- the pivot rotates; glow and clover ride along with it
local pivot = make("Frame", {
	Name = "CloverPivot",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(20, 20),
	BackgroundTransparency = 1,
	ZIndex = 3,
}, tile)
local pivotScale = make("UIScale", { Scale = 0 }, pivot)
local cloverGlow = make("ImageLabel", {
	Name = "Glow",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(26, 26),
	BackgroundTransparency = 1,
	Image = CLOVER_IMAGE,
	ImageColor3 = C.lineHot,
	ImageTransparency = 0.8,
	ScaleType = Enum.ScaleType.Fit,
	ZIndex = 1,
}, pivot)
local clover = make("ImageLabel", {
	Name = "Clover",
	Size = UDim2.fromScale(1, 1),
	BackgroundTransparency = 1,
	Image = CLOVER_IMAGE,
	ScaleType = Enum.ScaleType.Fit,
	ZIndex = 2,
}, pivot)

-- title: one slot per letter, each with two ghost copies for the glitch
local titleHome = UDim2.new(0.5, TILE_WIDTH / 2, 0.5, 0)
local titleHolder = make("Frame", {
	Name = "Title",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = titleHome,
	BackgroundTransparency = 1,
	ZIndex = 4,
}, content)

type Letter = {
	char: string,
	slot: Frame,
	label: TextLabel,
	ghostA: TextLabel,
	ghostB: TextLabel,
	glow: UIStroke,
	shown: boolean,
	scrambleUntil: number,
}
local letters: { Letter } = {}
local cursorX = 0
for i = 1, #TITLE do
	local ch = string.sub(TITLE, i, i)
	local width = TextService:GetTextSize(ch, TITLE_SIZE, TITLE_FONT, Vector2.new(200, 200)).X
	local slot = make("Frame", {
		Position = UDim2.fromOffset(cursorX, 8),
		Size = UDim2.new(0, width, 1, 0),
		BackgroundTransparency = 1,
	}, titleHolder)
	local function glyph(color: Color3, z: number): TextLabel
		return make("TextLabel", {
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.fromScale(0, 0.5),
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			Font = TITLE_FONT,
			Text = ch,
			TextSize = TITLE_SIZE,
			TextColor3 = color,
			TextTransparency = 1,
			ZIndex = z,
		}, slot)
	end
	local ghostA = glyph(C.ghostA, 1)
	local ghostB = glyph(C.ghostB, 1)
	local label = glyph(C.text, 2)
	letters[i] = {
		char = ch,
		slot = slot,
		label = label,
		ghostA = ghostA,
		ghostB = ghostB,
		glow = make("UIStroke", { Color = C.textHot, Thickness = 1, Transparency = 1 }, label),
		shown = false,
		scrambleUntil = 0,
	}
	cursorX += width + LETTER_SPACING
end
titleHolder.Size = UDim2.fromOffset(cursorX - LETTER_SPACING, BAR_HEIGHT)

-- small square sparks drifting up behind the title
type Mote = { frame: Frame, x: number, y: number, vy: number, drift: number, age: number, life: number }
local motes: { Mote } = {}
for i = 1, 10 do
	motes[i] = {
		frame = make("Frame", {
			Size = UDim2.fromOffset(2, 2),
			BackgroundColor3 = C.mote,
			BorderSizePixel = 0,
			Visible = false,
			ZIndex = 2,
		}, content),
		x = 0, y = 0, vy = 0, drift = 0,
		age = -math.random() * 3,
		life = 0,
	}
end

-- stats strip under the bar
local stripHidden = UDim2.new(0.5, 0, 0, BAR_HEIGHT - STRIP_HEIGHT)
local stripShown = UDim2.new(0.5, 0, 0, BAR_HEIGHT + STRIP_GAP)
local strip = make("Frame", {
	Name = "Stats",
	AnchorPoint = Vector2.new(0.5, 0),
	Position = stripHidden,
	Size = UDim2.fromOffset(BAR_WIDTH, STRIP_HEIGHT),
	BackgroundColor3 = C.bg,
	BackgroundTransparency = 0.08,
	BorderSizePixel = 0,
	Visible = false,
	ZIndex = 1,
}, root)
local stripStroke = make("UIStroke", { Color = C.edge, Thickness = 1 }, strip)

local function statText(props: { [string]: any }): TextLabel
	props.BackgroundTransparency = 1
	props.Font = STAT_FONT
	props.TextSize = STAT_SIZE
	props.TextTransparency = 1
	props.ZIndex = 2
	return make("TextLabel", props, strip)
end

local fpsName = statText({
	AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 8, 0.5, 0), Size = UDim2.new(0, 24, 1, 0),
	Text = "fps", TextColor3 = C.dim, TextXAlignment = Enum.TextXAlignment.Left,
})
local fpsValue = statText({
	AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 34, 0.5, 0), Size = UDim2.new(0, 40, 1, 0),
	Text = "--", TextColor3 = C.good, TextXAlignment = Enum.TextXAlignment.Left,
})
local pingValue = statText({
	AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Size = UDim2.new(0, 52, 1, 0),
	Text = "--", TextColor3 = C.good, TextXAlignment = Enum.TextXAlignment.Right,
})
local pingName = statText({
	AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -62, 0.5, 0), Size = UDim2.new(0, 30, 1, 0),
	Text = "ping", TextColor3 = C.dim, TextXAlignment = Enum.TextXAlignment.Right,
})
local statLabels = { fpsName, fpsValue, pingName, pingValue }

local graph = make("Frame", {
	Name = "FpsGraph",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(GRAPH_BARS * 4 - 1, GRAPH_HEIGHT),
	BackgroundTransparency = 1,
	ZIndex = 2,
}, strip)
local columns: { Frame } = {}
for i = 1, GRAPH_BARS do
	columns[i] = make("Frame", {
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, (i - 1) * 4, 1, 0),
		Size = UDim2.fromOffset(3, 1),
		BackgroundColor3 = C.dim,
		BackgroundTransparency = 0.5,
		BorderSizePixel = 0,
		ZIndex = 2,
	}, graph)
end

if not mount(gui) then
	warn("[irish.lol] could not find a gui container to parent to")
	return
end

-- ── stats ──────────────────────────────────────────────────────────────

local pingItem: any = nil
pcall(function()
	pingItem = (Stats :: any).Network.ServerStatsItem["Data Ping"]
end)

local function readPingMs(): number?
	if pingItem then
		local ok, value = pcall(function() return pingItem:GetValue() end)
		if ok and type(value) == "number" and value == value and value >= 0 and value < 100000 then
			return value
		end
	end
	local ok, seconds = pcall(function() return Players.LocalPlayer:GetNetworkPing() end)
	if ok and type(seconds) == "number" and seconds == seconds and seconds >= 0 and seconds < 100 then
		return seconds * 1000
	end
	return nil
end

local function rate(value: number, good: number, okay: number, higherIsBetter: boolean): Color3
	if higherIsBetter then
		return if value >= good then C.good elseif value >= okay then C.warn else C.bad
	end
	return if value <= good then C.good elseif value <= okay then C.warn else C.bad
end

local fpsHistory: { number } = table.create(GRAPH_BARS, 0)

local function redrawGraph()
	local peak = 60
	for _, v in ipairs(fpsHistory) do
		if v > peak then
			peak = v
		end
	end
	for i, column in ipairs(columns) do
		local v = fpsHistory[i]
		local height = if v > 0 then math.max(2, math.floor(GRAPH_HEIGHT * v / peak + 0.5)) else 1
		column.Size = UDim2.fromOffset(3, height)
		column.BackgroundColor3 = if v > 0 then rate(v, FPS_GOOD, FPS_OK, true) else C.dim
		column.BackgroundTransparency = 0.1 + 0.65 * (1 - i / GRAPH_BARS)
	end
end

-- ── state shared by animations and input ──────────────────────────────

local connections: { RBXScriptConnection } = {}
local closing = false
local introDone = false
local collapsed = false
local stripReady = false
local spinSpeed = SPIN_INTRO
local glitchUntil, nextGlitch = 0, os.clock() + 4
local ghostsVisible = false
local FLIP_TIME = 0.6
local flipStart, nextFlip = -10, os.clock() + 4
local fx = { sparkles = true, glitch = true, streaks = true, spinIdle = SPIN_IDLE }

local function showStrip(visible: boolean)
	if visible then
		strip.Visible = true
		tween(strip, 0.45, { Position = stripShown })
		for _, label in ipairs(statLabels) do
			tween(label, 0.4, { TextTransparency = 0 }, Enum.EasingStyle.Quad)
		end
	else
		local tw = tween(strip, 0.3, { Position = stripHidden }, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
		for _, label in ipairs(statLabels) do
			tween(label, 0.2, { TextTransparency = 1 }, Enum.EasingStyle.Quad)
		end
		tw.Completed:Connect(function(state)
			if state == Enum.PlaybackState.Completed and collapsed then
				strip.Visible = false
			end
		end)
	end
end

local function setCollapsed(state: boolean)
	collapsed = state
	local now = os.clock()
	if state then
		showStrip(false)
		for _, letter in ipairs(letters) do
			letter.shown = false
			tween(letter.label, 0.2, { TextTransparency = 1 }, Enum.EasingStyle.Quad)
		end
		tween(bar, 0.45, { Size = UDim2.fromOffset(TILE_WIDTH, BAR_HEIGHT) }, Enum.EasingStyle.Quint, Enum.EasingDirection.InOut)
	else
		tween(bar, 0.5, { Size = UDim2.fromOffset(BAR_WIDTH, BAR_HEIGHT) })
		for i, letter in ipairs(letters) do
			letter.shown = true
			letter.scrambleUntil = now + 0.25 + i * 0.04
			tween(letter.label, 0.3, { TextTransparency = 0 }, Enum.EasingStyle.Quad)
		end
		task.delay(0.25, function()
			if not collapsed and not closing then
				showStrip(true)
			end
		end)
	end
end

local function burstRing()
	local center = pivot.AbsolutePosition + pivot.AbsoluteSize / 2
	local ring = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(center.X, center.Y),
		Size = UDim2.fromOffset(18, 18),
		Rotation = pivot.Rotation,
		BackgroundTransparency = 1,
		ZIndex = 20,
	}, gui)
	local ringStroke = make("UIStroke", { Color = C.lineHot, Thickness = 2 }, ring)
	tween(ring, 0.5, { Size = UDim2.fromOffset(56, 56), Rotation = pivot.Rotation + 90 })
	tween(ringStroke, 0.5, { Transparency = 1 })
	task.delay(0.55, function()
		ring:Destroy()
	end)
end

local toggleMenu: () -> ()

local function onTap(position: Vector3)
	if not introDone or closing then
		return
	end
	local tileRight = tile.AbsolutePosition.X + tile.AbsoluteSize.X
	if collapsed then
		setCollapsed(false)
	elseif position.X <= tileRight + 4 then
		spinSpeed = SPIN_BURST
		burstRing()
	else
		toggleMenu()
	end
end

local function close()
	if closing then
		return
	end
	closing = true
	gui.Name = GUI_NAME .. "_closing"
	for _, connection in ipairs(connections) do
		connection:Disconnect()
	end
	tween(root, 0.35, { Position = root.Position - UDim2.fromOffset(0, 70) }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
	task.delay(0.4, function()
		gui:Destroy()
	end)
end
env.__irishLol = { close = close }

-- ── input: tap, hide key ─────────────────────────────────────────

local dragInput: InputObject? = nil
local dragStart = Vector3.zero

table.insert(connections, bar.InputBegan:Connect(function(input: InputObject)
	local kind = input.UserInputType
	if kind == Enum.UserInputType.MouseButton1 or kind == Enum.UserInputType.Touch then
		dragInput = input
		dragStart = input.Position
	end
end))

table.insert(connections, UserInputService.InputEnded:Connect(function(input: InputObject)
	local active = dragInput
	if not active then
		return
	end
	local isMouseRelease = active.UserInputType == Enum.UserInputType.MouseButton1
		and input.UserInputType == Enum.UserInputType.MouseButton1
	if input ~= active and not isMouseRelease then
		return
	end
	dragInput = nil
	onTap(dragStart)
end))

table.insert(connections, UserInputService.InputBegan:Connect(function(input: InputObject, processed: boolean)
	if not processed and input.KeyCode == TOGGLE_KEY then
		gui.Enabled = not gui.Enabled
	end
end))

-- ── intro ──────────────────────────────────────────────────────────────

tween(root, 0.5, { Position = restPos }, Enum.EasingStyle.Back)
tween(pivotScale, 0.6, { Scale = 1 }, Enum.EasingStyle.Back)

task.delay(0.65, function()
	tween(pivotScale, 1.4, { Scale = 1.1 }, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
	tween(cloverGlow, 1.4, { ImageTransparency = 0.55 }, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
end)

task.delay(0.4, function()
	tween(bar, 0.55, { Size = UDim2.fromOffset(BAR_WIDTH, BAR_HEIGHT) })
end)

task.delay(0.75, function()
	for _, letter in ipairs(letters) do
		if closing then
			return
		end
		letter.shown = true
		letter.scrambleUntil = os.clock() + 0.35
		tween(letter.slot, 0.4, { Position = UDim2.fromOffset(letter.slot.Position.X.Offset, 0) }, Enum.EasingStyle.Back)
		tween(letter.label, 0.3, { TextTransparency = 0 }, Enum.EasingStyle.Quad)
		task.wait(0.06)
	end
end)

task.delay(1.15, function()
	if closing then
		return
	end
	showStrip(true)
	stripReady = true
	redrawGraph()
end)

task.delay(1.2, function()
	tween(barStroke, 1.6, { Color = C.edgeHot }, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
	for _, bracket in ipairs(brackets) do
		tween(bracket.frame, 1.6, { Position = bracket.out }, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
	end
end)

task.delay(1.6, function()
	introDone = true
end)

task.spawn(function()
	task.wait(1.6)
	while gui.Parent and not closing do
		shine.Position = UDim2.new(0, -40, 0, 0)
		tween(shine, 1.1, { Position = UDim2.new(0, BAR_WIDTH + 40, 0, 0) }, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
		task.wait(4.5)
	end
end)

task.delay(5, function()
	if gui.Parent and not clover.IsLoaded then
		clover.Visible = false
		cloverGlow.Visible = false
		make("TextLabel", {
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			Font = Enum.Font.SourceSans,
			Text = CLOVER_FALLBACK,
			TextScaled = true,
			ZIndex = 3,
		}, pivot)
	end
end)

-- ── shine: bloom, rays, sparkles, streaks ──────────────────────────────

local GLINT_COLOR = Color3.fromRGB(205, 255, 220)

local function halo(pad: number, thickness: number, from: number, to: number)
	local frame = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(1, pad, 1, pad),
		BackgroundTransparency = 1,
		ZIndex = 1,
	}, bar)
	local stroke = make("UIStroke", { Color = C.lineHot, Thickness = thickness, Transparency = from }, frame)
	tween(stroke, 1.6, { Transparency = to }, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
end
halo(6, 2, 0.92, 0.72)
halo(14, 4, 0.97, 0.88)

local underGlow = make("Frame", {
	Position = UDim2.new(0, 0, 1, 1),
	Size = UDim2.new(1, 0, 0, 10),
	BackgroundColor3 = C.lineHot,
	BorderSizePixel = 0,
	ZIndex = 1,
}, bar)
local underGradient = make("UIGradient", {
	Rotation = 90,
	Transparency = NumberSequence.new(0.86, 1),
}, underGlow)

local rays = make("Frame", {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(28, 28),
	BackgroundTransparency = 1,
	ZIndex = 2,
}, tile)
for _, angle in ipairs({ 0, 45, 90, 135 }) do
	local ray = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(0, 1, 1, 0),
		Rotation = angle,
		BackgroundColor3 = C.lineHot,
		BorderSizePixel = 0,
		ZIndex = 2,
	}, rays)
	make("UIGradient", {
		Rotation = 90,
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.5, 0.55),
			NumberSequenceKeypoint.new(1, 1),
		}),
	}, ray)
end

local function sparkle(parent: Instance, x: number, y: number, size: number, color: Color3)
	local star = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(size, size),
		Rotation = math.random(0, 45),
		BackgroundTransparency = 1,
		ZIndex = 9,
	}, parent)
	local scale = make("UIScale", { Scale = 0 }, star)
	for _, horizontal in ipairs({ true, false }) do
		local arm = make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = if horizontal then UDim2.new(1, 0, 0, 1) else UDim2.new(0, 1, 1, 0),
			BackgroundColor3 = color,
			BorderSizePixel = 0,
			ZIndex = 9,
		}, star)
		make("UIGradient", {
			Rotation = if horizontal then 0 else 90,
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 1),
				NumberSequenceKeypoint.new(0.5, 0),
				NumberSequenceKeypoint.new(1, 1),
			}),
		}, arm)
	end
	tween(star, 0.6, { Rotation = star.Rotation + 90 }, Enum.EasingStyle.Sine)
	local grow = tween(scale, 0.25, { Scale = 1 }, Enum.EasingStyle.Back)
	grow.Completed:Connect(function()
		tween(scale, 0.35, { Scale = 0 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	end)
	task.delay(0.65, function()
		star:Destroy()
	end)
end

task.spawn(function()
	task.wait(1.6)
	while gui.Parent and not closing do
		if not fx.sparkles then
			-- paused from the menu
		elseif math.random() < 0.45 or collapsed then
			sparkle(content, math.random(4, TILE_WIDTH - 4), math.random(4, BAR_HEIGHT - 4), math.random(6, 9), GLINT_COLOR)
		else
			local x = titleHolder.AbsolutePosition.X - content.AbsolutePosition.X + math.random() * titleHolder.AbsoluteSize.X
			sparkle(content, x, math.random(5, BAR_HEIGHT - 5), math.random(5, 8), C.textHot)
		end
		task.wait(0.25 + math.random() * 0.35)
	end
end)

task.spawn(function()
	task.wait(2.5)
	while gui.Parent and not closing do
		if fx.streaks and not collapsed then
			local streak = make("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.new(0.5, 0, 0, math.random(6, BAR_HEIGHT - 6)),
				Size = UDim2.new(0, 0, 0, 1),
				BackgroundColor3 = GLINT_COLOR,
				BackgroundTransparency = 0.2,
				BorderSizePixel = 0,
				ZIndex = 7,
			}, content)
			make("UIGradient", {
				Transparency = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 1),
					NumberSequenceKeypoint.new(0.5, 0),
					NumberSequenceKeypoint.new(1, 1),
				}),
			}, streak)
			tween(streak, 0.5, { Size = UDim2.new(1, 0, 0, 1), BackgroundTransparency = 1 }, Enum.EasingStyle.Quart)
			task.delay(0.55, function()
				streak:Destroy()
			end)
		end
		task.wait(3 + math.random() * 3)
	end
end)

table.insert(connections, bar.InputEnded:Connect(function(input: InputObject)
	local kind = input.UserInputType
	if (kind == Enum.UserInputType.MouseButton1 or kind == Enum.UserInputType.Touch)
		and introDone and not collapsed
		and input.Position.X <= tile.AbsolutePosition.X + tile.AbsoluteSize.X + 4 then
		for _ = 1, 6 do
			sparkle(content, math.random(2, TILE_WIDTH + 10), math.random(3, BAR_HEIGHT - 3), math.random(6, 10), GLINT_COLOR)
		end
	end
end))

-- ── menu ───────────────────────────────────────────────────────────────

local viewport = if workspace.CurrentCamera then workspace.CurrentCamera.ViewportSize else Vector2.new(1280, 720)
local MENU_WIDTH = math.floor(math.min(900, viewport.X * 0.96))
local MENU_HEIGHT = math.floor(math.max(200, math.min(440, viewport.Y - (TOP_OFFSET + BAR_HEIGHT + STRIP_GAP + STRIP_HEIGHT + 24))))
local MENU_FONT_SIZE = 13
local TABS = { "main", "visuals", "player", "settings" }
local menuOpen = false
local menuClosedPos = UDim2.new(0.5, 0, 0, BAR_HEIGHT + STRIP_GAP + STRIP_HEIGHT + 2)
local menuShownPos = UDim2.new(0.5, 0, 0, BAR_HEIGHT + STRIP_GAP + STRIP_HEIGHT + 10)

local menu = make("Frame", {
	Name = "Menu",
	AnchorPoint = Vector2.new(0.5, 0),
	Position = menuClosedPos,
	Size = UDim2.fromOffset(MENU_WIDTH, MENU_HEIGHT),
	BackgroundColor3 = C.bg,
	BorderSizePixel = 0,
	Active = true,
	Visible = false,
	ClipsDescendants = true,
	ZIndex = 10,
}, root)
make("UIStroke", { Color = C.edgeHot, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, menu)
local menuScale = make("UIScale", { Scale = 0.92 }, menu)
local menuFill = make("Frame", {
	Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = Color3.new(1, 1, 1),
	BorderSizePixel = 0,
	ZIndex = 1,
}, menu)
make("UIGradient", { Rotation = 90, Color = ColorSequence.new(C.bgTop, C.bg) }, menuFill)
local menuLine = make("Frame", {
	Size = UDim2.new(1, 0, 0, 2),
	BackgroundColor3 = Color3.new(1, 1, 1),
	BorderSizePixel = 0,
	ZIndex = 20,
}, menu)
local menuLineGradient = make("UIGradient", { Color = topLineGradient.Color }, menuLine)

-- wipe that uncovers the menu top to bottom when it opens
local menuWipe = make("Frame", {
	AnchorPoint = Vector2.new(0, 1),
	Position = UDim2.fromScale(0, 1),
	Size = UDim2.fromScale(1, 0),
	BackgroundColor3 = C.bg,
	BorderSizePixel = 0,
	ZIndex = 40,
}, menu)
make("Frame", { -- bright edge riding on top of the wipe
	Size = UDim2.new(1, 0, 0, 1),
	BackgroundColor3 = C.lineHot,
	BorderSizePixel = 0,
	ZIndex = 41,
}, menuWipe)

;(function() local ok, err = pcall(function() -- menu effects: an error here must not stop the script
	-- faint grid behind everything
	local grid = make("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		ZIndex = 2,
	}, menu)
	for x = 24, MENU_WIDTH, 24 do
		make("Frame", {
			Position = UDim2.fromOffset(x, 0),
			Size = UDim2.new(0, 1, 1, 0),
			BackgroundColor3 = C.edge,
			BackgroundTransparency = 0.7,
			BorderSizePixel = 0,
			ZIndex = 2,
		}, grid)
	end
	for y = 24, MENU_HEIGHT, 24 do
		make("Frame", {
			Position = UDim2.fromOffset(0, y),
			Size = UDim2.new(1, 0, 0, 1),
			BackgroundColor3 = C.edge,
			BackgroundTransparency = 0.7,
			BorderSizePixel = 0,
			ZIndex = 2,
		}, grid)
	end
	make("UIGradient", { -- grid fades out toward the bottom
		Rotation = 90,
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.2),
			NumberSequenceKeypoint.new(1, 1),
		}),
	}, grid)

	-- green glow along the top edge
	local topGlow = make("Frame", {
		Size = UDim2.new(1, 0, 0, 40),
		BackgroundColor3 = C.lineHot,
		BorderSizePixel = 0,
		ZIndex = 2,
	}, menu)
	make("UIGradient", { Rotation = 90, Transparency = NumberSequence.new(0.88, 1) }, topGlow)

	-- light band sweeping across every few seconds
	local band = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0, -120, 0.5, 0),
		Size = UDim2.new(0, 90, 2, 0),
		Rotation = 20,
		BackgroundColor3 = C.lineHot,
		BorderSizePixel = 0,
		ZIndex = 3,
	}, menu)
	make("UIGradient", {
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.5, 0.93),
			NumberSequenceKeypoint.new(1, 1),
		}),
	}, band)
	task.spawn(function()
		while gui.Parent and not closing do
			if menu.Visible then
				band.Position = UDim2.new(0, -120, 0.5, 0)
				tween(band, 1.6, { Position = UDim2.new(1, 120, 0.5, 0) }, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
			end
			task.wait(4)
		end
	end)

	-- clovers drifting up through the menu, spinning and fading
	task.spawn(function()
		while gui.Parent and not closing do
			if menu.Visible then
				local size = math.random(10, 20)
				local floater = make("ImageLabel", {
					AnchorPoint = Vector2.new(0.5, 0.5),
					Position = UDim2.new(math.random(), 0, 1, size),
					Size = UDim2.fromOffset(size, size),
					Rotation = math.random(0, 360),
					BackgroundTransparency = 1,
					Image = CLOVER_IMAGE,
					ImageTransparency = 1,
					ScaleType = Enum.ScaleType.Fit,
					ZIndex = 3,
				}, menu)
				local rise = 3.5 + math.random() * 3
				tween(floater, rise, {
					Position = UDim2.new(floater.Position.X.Scale + (math.random() - 0.5) * 0.15, 0, 0, -size),
					Rotation = floater.Rotation + math.random(-220, 220),
				}, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
				tween(floater, rise * 0.3, { ImageTransparency = 0.55 }, Enum.EasingStyle.Quad)
				task.delay(rise * 0.6, function()
					tween(floater, rise * 0.4, { ImageTransparency = 1 }, Enum.EasingStyle.Quad)
				end)
				task.delay(rise + 0.1, function()
					floater:Destroy()
				end)
			end
			task.wait(0.35)
		end
	end)

	-- HUD corner brackets
	for _, corner in ipairs({ Vector2.new(0, 0), Vector2.new(1, 0), Vector2.new(0, 1), Vector2.new(1, 1) }) do
		local holder = make("Frame", {
			AnchorPoint = corner,
			Position = UDim2.new(corner.X, if corner.X == 0 then 3 else -3, corner.Y, if corner.Y == 0 then 3 else -3),
			Size = UDim2.fromOffset(12, 12),
			BackgroundTransparency = 1,
			ZIndex = 21,
		}, menu)
		make("Frame", {
			AnchorPoint = Vector2.new(0, corner.Y),
			Position = UDim2.fromScale(0, corner.Y),
			Size = UDim2.new(1, 0, 0, 2),
			BackgroundColor3 = C.lineHot,
			BorderSizePixel = 0,
			ZIndex = 21,
		}, holder)
		make("Frame", {
			AnchorPoint = Vector2.new(corner.X, 0),
			Position = UDim2.fromScale(corner.X, 0),
			Size = UDim2.new(0, 2, 1, 0),
			BackgroundColor3 = C.lineHot,
			BorderSizePixel = 0,
			ZIndex = 21,
		}, holder)
	end
end) if not ok then warn("[irish.lol] menu effects failed: " .. tostring(err)) end end)()

-- search, always at the top
local searchBox = make("TextBox", {
	Position = UDim2.fromOffset(10, 10),
	Size = UDim2.new(1, -20, 0, 26),
	BackgroundColor3 = C.tile,
	BorderSizePixel = 0,
	ClearTextOnFocus = false,
	Font = STAT_FONT,
	TextSize = MENU_FONT_SIZE,
	Text = "",
	PlaceholderText = "search...",
	PlaceholderColor3 = C.dim,
	TextColor3 = C.textHot,
	TextXAlignment = Enum.TextXAlignment.Left,
	ZIndex = 11,
}, menu)
make("UIPadding", { PaddingLeft = UDim.new(0, 22), PaddingRight = UDim.new(0, 8) }, searchBox)
make("TextLabel", {
	Position = UDim2.fromOffset(-14, 0),
	Size = UDim2.new(0, 10, 1, 0),
	BackgroundTransparency = 1,
	Font = STAT_FONT,
	TextSize = MENU_FONT_SIZE,
	Text = ">",
	TextColor3 = C.lineHot,
	ZIndex = 12,
}, searchBox)
local searchStroke = make("UIStroke", { Color = C.edge, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, searchBox)
searchBox.Focused:Connect(function()
	tween(searchStroke, 0.2, { Color = C.lineHot })
	tween(searchBox, 0.2, { BackgroundColor3 = C.bgTop })
end)
searchBox.FocusLost:Connect(function()
	tween(searchStroke, 0.2, { Color = C.edge })
	tween(searchBox, 0.2, { BackgroundColor3 = C.tile })
end)

-- tab row under the search
local tabBar = make("Frame", {
	Position = UDim2.fromOffset(10, 42),
	Size = UDim2.new(1, -20, 0, 24),
	BackgroundTransparency = 1,
	ZIndex = 11,
}, menu)
make("UIListLayout", {
	FillDirection = Enum.FillDirection.Horizontal,
	Padding = UDim.new(0, 4),
	SortOrder = Enum.SortOrder.LayoutOrder,
}, tabBar)
local underline = make("Frame", {
	Position = UDim2.fromOffset(10, 66),
	Size = UDim2.fromOffset(0, 2),
	BackgroundColor3 = C.lineHot,
	BorderSizePixel = 0,
	ZIndex = 12,
}, menu)
make("UIGradient", { -- glow rising off the underline
	Rotation = 90,
	Transparency = NumberSequence.new(0.6, 1),
}, make("Frame", {
	AnchorPoint = Vector2.new(0, 1),
	Position = UDim2.fromScale(0, 0),
	Size = UDim2.new(1, 0, 0, 10),
	BackgroundColor3 = C.lineHot,
	BorderSizePixel = 0,
	ZIndex = 11,
}, underline))

local list = make("ScrollingFrame", {
	Position = UDim2.fromOffset(10, 76),
	Size = UDim2.new(1, -20, 1, -86),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ScrollBarThickness = 2,
	ScrollBarImageColor3 = C.edgeHot,
	CanvasSize = UDim2.new(),
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	ScrollingDirection = Enum.ScrollingDirection.Y,
	ZIndex = 11,
}, menu)
make("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, list)
make("UIPadding", {
	PaddingTop = UDim.new(0, 1),
	PaddingLeft = UDim.new(0, 1),
	PaddingRight = UDim.new(0, 7),
	PaddingBottom = UDim.new(0, 1),
}, list)

type Element = { frame: Frame, name: string, tab: string, searchable: boolean }
local elements: { Element } = {}
local currentTab = TABS[1]
local layoutCounter = 0

local function refreshList()
	local query = string.lower(searchBox.Text)
	local shown = 0
	for _, element in ipairs(elements) do
		local visible = if query == ""
			then element.tab == currentTab
			else element.searchable and string.find(string.lower(element.name), query, 1, true) ~= nil
		element.frame.Visible = visible
		if visible then
			shown += 1
			local pop = element.frame:FindFirstChild("PopScale") or make("UIScale", { Name = "PopScale" }, element.frame)
			pop.Scale = 0.86
			tween(pop, 0.35, { Scale = 1 }, Enum.EasingStyle.Back)
			local _ = shown
		end
	end
	list.CanvasPosition = Vector2.zero
end
searchBox:GetPropertyChangedSignal("Text"):Connect(refreshList)

type TabButton = { button: TextButton, x: number, width: number }
local tabButtons: { [string]: TabButton } = {}

local function selectTab(name: string, animated: boolean)
	currentTab = name
	local seconds = if animated then 0.25 else 0
	for tabName, entry in pairs(tabButtons) do
		local active = tabName == name
		tween(entry.button, seconds, {
			TextColor3 = if active then C.textHot else C.dim,
			BackgroundColor3 = if active then C.edge else C.bg,
		})
		local stroke = entry.button:FindFirstChildOfClass("UIStroke")
		if stroke then
			tween(stroke, seconds, { Color = if active then C.lineHot else C.edge })
		end
	end
	local entry = tabButtons[name]
	tween(underline, seconds, { Position = UDim2.fromOffset(10 + entry.x, 66), Size = UDim2.fromOffset(entry.width, 2) }, Enum.EasingStyle.Back)
	if searchBox.Text ~= "" then
		searchBox.Text = ""
	end
	refreshList()
end

local tabX = 0
for i, name in ipairs(TABS) do
	local width = TextService:GetTextSize(name, MENU_FONT_SIZE, STAT_FONT, Vector2.new(400, 100)).X + 28
	local button = make("TextButton", {
		Size = UDim2.new(0, width, 1, 0),
		BackgroundColor3 = C.bg,
		BorderSizePixel = 0,
		AutoButtonColor = false,
		Font = STAT_FONT,
		TextSize = MENU_FONT_SIZE,
		Text = name,
		TextColor3 = C.dim,
		LayoutOrder = i,
		ZIndex = 12,
	}, tabBar)
	make("UIStroke", { Color = C.edge, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, button)
	make("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(150, 150, 150)) }, button)
	local press = make("UIScale", { Scale = 1 }, button)
	tabButtons[name] = { button = button, x = tabX, width = width }
	tabX += width + 4
	button.MouseEnter:Connect(function()
		if currentTab ~= name then
			tween(button, 0.15, { TextColor3 = C.text, BackgroundColor3 = C.tile })
		end
		tween(press, 0.15, { Scale = 1.06 }, Enum.EasingStyle.Quad)
	end)
	button.MouseLeave:Connect(function()
		if currentTab ~= name then
			tween(button, 0.15, { TextColor3 = C.dim, BackgroundColor3 = C.bg })
		end
		tween(press, 0.15, { Scale = 1 }, Enum.EasingStyle.Quad)
	end)
	button.Activated:Connect(function()
		press.Scale = 0.88
		tween(press, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
		selectTab(name, true)
	end)
end

local function row(tab: string, name: string, height: number, searchable: boolean): Frame
	layoutCounter += 1
	local frame = make("Frame", {
		Size = UDim2.new(1, 0, 0, height),
		BackgroundColor3 = C.tile,
		BorderSizePixel = 0,
		LayoutOrder = layoutCounter,
		Visible = tab == currentTab,
		ZIndex = 12,
	}, list)
	make("UIStroke", { Color = C.edge, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, frame)
	make("TextLabel", {
		Position = UDim2.fromOffset(10, 0),
		Size = UDim2.new(1, -90, 0, if height > 30 then 24 else height),
		BackgroundTransparency = 1,
		Font = STAT_FONT,
		TextSize = MENU_FONT_SIZE,
		Text = name,
		TextColor3 = if searchable then C.text else C.dim,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 13,
	}, frame)
	table.insert(elements, { frame = frame, name = name, tab = tab, searchable = searchable })
	return frame
end

local function addNote(tab: string, text: string)
	row(tab, text, 30, false)
end

local function addToggle(tab: string, name: string, default: boolean, callback: (boolean) -> ())
	local frame = row(tab, name, 30, true)
	local state = default
	local switch = make("Frame", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -10, 0.5, 0),
		Size = UDim2.fromOffset(30, 14),
		BackgroundColor3 = C.bg,
		BorderSizePixel = 0,
		ZIndex = 13,
	}, frame)
	local switchStroke = make("UIStroke", { Color = C.edge, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, switch)
	local knob = make("Frame", {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 2, 0.5, 0),
		Size = UDim2.fromOffset(10, 10),
		BackgroundColor3 = C.dim,
		BorderSizePixel = 0,
		ZIndex = 14,
	}, switch)
	local function render(seconds: number)
		tween(knob, seconds, {
			Position = if state then UDim2.new(1, -12, 0.5, 0) else UDim2.new(0, 2, 0.5, 0),
			BackgroundColor3 = if state then C.lineHot else C.dim,
		})
		tween(switchStroke, seconds, { Color = if state then C.edgeHot else C.edge })
	end
	render(0)
	local hit = make("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 15 }, frame)
	hit.Activated:Connect(function()
		state = not state
		render(0.2)
		callback(state)
	end)
end

local sliderSetter: ((number) -> ())? = nil
local sliderInput: InputObject? = nil

local function addSlider(tab: string, name: string, min: number, max: number, step: number, default: number, callback: (number) -> ())
	local frame = row(tab, name, 40, true)
	local valueLabel = make("TextLabel", {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -10, 0, 0),
		Size = UDim2.fromOffset(70, 24),
		BackgroundTransparency = 1,
		Font = STAT_FONT,
		TextSize = MENU_FONT_SIZE,
		TextColor3 = C.textHot,
		TextXAlignment = Enum.TextXAlignment.Right,
		ZIndex = 13,
	}, frame)
	local track = make("Frame", {
		Position = UDim2.new(0, 10, 0, 28),
		Size = UDim2.new(1, -20, 0, 4),
		BackgroundColor3 = C.bg,
		BorderSizePixel = 0,
		ZIndex = 13,
	}, frame)
	local trackFill = make("Frame", {
		Size = UDim2.fromScale(0, 1),
		BackgroundColor3 = C.lineHot,
		BorderSizePixel = 0,
		ZIndex = 14,
	}, track)
	local function set(raw: number)
		local value = math.clamp(math.floor((raw - min) / step + 0.5) * step + min, min, max)
		trackFill.Size = UDim2.fromScale((value - min) / (max - min), 1)
		valueLabel.Text = tostring(value)
		callback(value)
	end
	local function setFromX(x: number)
		local width = track.AbsoluteSize.X
		if width > 0 then
			set(min + (max - min) * math.clamp((x - track.AbsolutePosition.X) / width, 0, 1))
		end
	end
	set(default)
	local hit = make("TextButton", {
		Position = UDim2.fromOffset(0, 18),
		Size = UDim2.new(1, 0, 0, 22),
		BackgroundTransparency = 1,
		Text = "",
		ZIndex = 15,
	}, frame)
	hit.InputBegan:Connect(function(input: InputObject)
		local kind = input.UserInputType
		if kind == Enum.UserInputType.MouseButton1 or kind == Enum.UserInputType.Touch then
			sliderSetter = setFromX
			sliderInput = input
			setFromX(input.Position.X)
		end
	end)
end

table.insert(connections, UserInputService.InputChanged:Connect(function(input: InputObject)
	local setter, active = sliderSetter, sliderInput
	if not setter or not active then
		return
	end
	local isMouseDrag = active.UserInputType == Enum.UserInputType.MouseButton1
		and input.UserInputType == Enum.UserInputType.MouseMovement
	if input == active or isMouseDrag then
		setter(input.Position.X)
	end
end))

table.insert(connections, UserInputService.InputEnded:Connect(function(input: InputObject)
	local active = sliderInput
	if active and (input == active or input.UserInputType == active.UserInputType) then
		sliderSetter = nil
		sliderInput = nil
	end
end))

local function addButton(tab: string, name: string, callback: () -> ())
	local frame = row(tab, name, 30, true)
	make("TextLabel", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -10, 0.5, 0),
		Size = UDim2.fromOffset(20, 20),
		BackgroundTransparency = 1,
		Font = STAT_FONT,
		TextSize = MENU_FONT_SIZE,
		Text = ">",
		TextColor3 = C.edgeHot,
		ZIndex = 13,
	}, frame)
	local hit = make("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 15 }, frame)
	hit.Activated:Connect(function()
		frame.BackgroundColor3 = C.edgeHot
		tween(frame, 0.35, { BackgroundColor3 = C.tile }, Enum.EasingStyle.Quad)
		callback()
	end)
end

local CHECK_OFF = Color3.fromRGB(255, 255, 255)
local CHECK_ON = Color3.fromRGB(40, 120, 255)

-- compact card: name, a down arrow, and a square checkbox (white = off, blue = on);
-- the arrow opens/closes a panel for the option's customizations
local CARD_WIDTH = 230
local CHECK_GLOW = Color3.fromRGB(110, 170, 255)

local function addExpandableToggle(tab: string, name: string, default: boolean, callback: (boolean) -> (), noPanel: boolean?): Frame
	layoutCounter += 1
	local HEADER = 30
	local outer = make("Frame", {
		Size = UDim2.fromOffset(CARD_WIDTH, HEADER),
		BackgroundColor3 = C.tile,
		BorderSizePixel = 0,
		ClipsDescendants = true,
		LayoutOrder = layoutCounter,
		Visible = tab == currentTab,
		ZIndex = 12,
	}, list)
	local outerStroke = make("UIStroke", { Color = C.edge, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, outer)
	make("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(170, 170, 170)) }, outer)
	table.insert(elements, { frame = outer, name = name, tab = tab, searchable = true })

	local hoverShine = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0, -30, 0, 0),
		Size = UDim2.fromOffset(40, HEADER),
		BackgroundColor3 = C.lineHot,
		BackgroundTransparency = 0,
		BorderSizePixel = 0,
		ZIndex = 13,
	}, outer)
	make("UIGradient", {
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.5, 0.85),
			NumberSequenceKeypoint.new(1, 1),
		}),
	}, hoverShine)
	outer.MouseEnter:Connect(function()
		hoverShine.Position = UDim2.new(0, -30, 0, 0)
		tween(hoverShine, 0.45, { Position = UDim2.new(1, 30, 0, 0) }, Enum.EasingStyle.Quad)
		tween(outer, 0.15, { BackgroundColor3 = C.edge })
	end)
	outer.MouseLeave:Connect(function()
		tween(outer, 0.2, { BackgroundColor3 = C.tile })
	end)

	local accent = make("Frame", {
		Size = UDim2.fromOffset(2, HEADER),
		BackgroundColor3 = C.edge,
		BorderSizePixel = 0,
		ZIndex = 14,
	}, outer)
	local label = make("TextLabel", {
		Position = UDim2.fromOffset(12, 0),
		Size = UDim2.new(1, -80, 0, HEADER),
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamBold,
		TextSize = MENU_FONT_SIZE,
		Text = name,
		TextColor3 = C.text,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 13,
	}, outer)

	-- checkbox
	local state = default
	local box = make("Frame", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -9, 0, HEADER / 2),
		Size = UDim2.fromOffset(16, 16),
		BackgroundColor3 = CHECK_OFF,
		BorderSizePixel = 0,
		ZIndex = 13,
	}, outer)
	local boxStroke = make("UIStroke", { Color = C.edgeHot, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, box)
	local boxScale = make("UIScale", { Scale = 1 }, box)
	local tick = make("TextLabel", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamBold,
		TextSize = 13,
		Text = "✓",
		TextColor3 = Color3.new(1, 1, 1),
		TextTransparency = 1,
		ZIndex = 14,
	}, box)
	local tickScale = make("UIScale", { Scale = 0.4 }, tick)
	local glowTween: Tween? = nil

	local function render(seconds: number)
		tween(box, seconds, { BackgroundColor3 = if state then CHECK_ON else CHECK_OFF }, Enum.EasingStyle.Quad)
		tween(tick, seconds, { TextTransparency = if state then 0 else 1 }, Enum.EasingStyle.Quad)
		tween(tickScale, seconds * 1.5, { Scale = if state then 1 else 0.4 }, Enum.EasingStyle.Back)
		tween(accent, seconds, { BackgroundColor3 = if state then CHECK_ON else C.edge }, Enum.EasingStyle.Quad)
		tween(label, seconds, { TextColor3 = if state then C.textHot else C.text }, Enum.EasingStyle.Quad)
		tween(outerStroke, seconds, { Color = if state then CHECK_ON else C.edge }, Enum.EasingStyle.Quad)
		if glowTween then
			glowTween:Cancel()
			glowTween = nil
		end
		if state then
			boxStroke.Color = CHECK_GLOW
			boxStroke.Thickness = 1
			glowTween = tween(boxStroke, 0.9, { Thickness = 2.5 }, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
		else
			boxStroke.Thickness = 1
			tween(boxStroke, seconds, { Color = C.edgeHot })
		end
	end
	render(0)

	local function pulseRing()
		local center = box.AbsolutePosition + box.AbsoluteSize / 2
		local ring = make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(center.X, center.Y),
			Size = UDim2.fromOffset(16, 16),
			BackgroundTransparency = 1,
			ZIndex = 30,
		}, gui)
		local ringStroke = make("UIStroke", { Color = CHECK_GLOW, Thickness = 2 }, ring)
		tween(ring, 0.4, { Size = UDim2.fromOffset(38, 38) })
		tween(ringStroke, 0.4, { Transparency = 1 })
		task.delay(0.45, function()
			ring:Destroy()
		end)
	end

	local boxHit = make("TextButton", {
		AnchorPoint = Vector2.new(1, 0),
		Size = UDim2.fromOffset(32, HEADER),
		Position = UDim2.new(1, 0, 0, 0),
		BackgroundTransparency = 1,
		Text = "",
		ZIndex = 15,
	}, outer)
	boxHit.Activated:Connect(function()
		state = not state
		boxScale.Scale = 0.7
		tween(boxScale, 0.35, { Scale = 1 }, Enum.EasingStyle.Back)
		render(0.2)
		if state then
			pulseRing()
		end
		callback(state)
	end)

	-- customization panel under the header
	local panel = make("Frame", {
		Position = UDim2.fromOffset(0, HEADER),
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		ZIndex = 13,
	}, outer)
	local panelLayout = make("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, panel)
	make("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10), PaddingBottom = UDim.new(0, 8) }, panel)
	-- divider that grows out from the center with a light running along it
	local dividerSlot = make("Frame", {
		Size = UDim2.new(1, 0, 0, 1),
		BackgroundTransparency = 1,
		LayoutOrder = -1,
		ZIndex = 13,
	}, panel)
	local divider = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0),
		Size = UDim2.fromScale(0, 1),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		ZIndex = 13,
	}, dividerSlot)
	local dividerGradient = make("UIGradient", {
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, C.edge),
			ColorSequenceKeypoint.new(0.5, CHECK_GLOW),
			ColorSequenceKeypoint.new(1, C.edge),
		}),
	}, divider)

	-- recessed backdrop for the options, with a slow sweep of light
	local well = make("Frame", {
		Position = UDim2.fromOffset(6, HEADER + 6),
		Size = UDim2.new(1, -12, 1, -(HEADER + 12)),
		BackgroundColor3 = C.bg,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = 12,
	}, outer)
	local wellStroke = make("UIStroke", { Color = C.edge, Thickness = 1, Transparency = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, well)
	local wellSweep = make("Frame", {
		Size = UDim2.new(0, 40, 1, 0),
		Position = UDim2.new(0, -40, 0, 0),
		BackgroundColor3 = CHECK_GLOW,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = 12,
	}, well)
	make("UIGradient", {
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.5, 0.9),
			NumberSequenceKeypoint.new(1, 1),
		}),
	}, wellSweep)

	local expanded = false
	local function openHeight(): number
		return HEADER + math.max(80, panelLayout.AbsoluteContentSize.Y + 20)
	end
	local function playOpenFx(open: boolean)
		tween(divider, if open then 0.45 else 0.2, { Size = UDim2.fromScale(if open then 1 else 0, 1) })
		tween(well, 0.3, { BackgroundTransparency = if open then 0.3 else 1 }, Enum.EasingStyle.Quad)
		tween(wellStroke, 0.3, { Transparency = if open then 0 else 1 }, Enum.EasingStyle.Quad)
		if open then
			dividerGradient.Offset = Vector2.new(-1, 0)
			tween(dividerGradient, 0.8, { Offset = Vector2.new(1, 0) }, Enum.EasingStyle.Sine)
			wellSweep.BackgroundTransparency = 0
			wellSweep.Position = UDim2.new(0, -40, 0, 0)
			tween(wellSweep, 0.7, { Position = UDim2.new(1, 40, 0, 0) }, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
		end
	end
	local arrow = make("TextButton", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -30, 0, HEADER / 2),
		Size = UDim2.fromOffset(22, 22),
		BackgroundTransparency = 1,
		Font = Enum.Font.SourceSansBold,
		TextSize = 13,
		Text = "▼",
		TextColor3 = C.dim,
		ZIndex = 15,
	}, outer)
	arrow.Activated:Connect(function()
		expanded = not expanded
		tween(arrow, 0.35, { Rotation = if expanded then 180 else 0, TextColor3 = if expanded then C.textHot else C.dim }, Enum.EasingStyle.Back)
		tween(outer, 0.45, { Size = UDim2.fromOffset(CARD_WIDTH, if expanded then openHeight() else HEADER) }, Enum.EasingStyle.Back)
		playOpenFx(expanded)
	end)
	panelLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
		if expanded then
			outer.Size = UDim2.fromOffset(CARD_WIDTH, openHeight())
		end
	end)
	if noPanel then
		arrow:Destroy()
	end
	return panel
end

local features = { void = false, orbit = false }
-- with void and orbit both on: orbit works out its spot each frame, void puts you in the void
-- after physics (that is the position that gets sent out), and on the next render step you are
-- put back on the orbit spot, so locally you keep orbiting the enemy while void keeps running
local orbitGoal: CFrame? = nil
local voidPosition: Vector3? = nil -- where void last put you (shown on the glass panel)

-- features live in their own function so the main chunk stays under Luau's 200-local limit
;(function() local ok, err = pcall(function() -- features: an error here must not stop the script
-- main tab
-- void: teleports the character far out and keeps moving it every frame
local VOID_START = Vector3.new(88888888, -27899000, -98768928)
local VOID_STEP = 100000          -- added to x and y every VOID_STEP_TIME
local voidStepTime = 0.0001       -- seconds per +VOID_STEP (tp speed slider, shown in ms)
local VOID_RADIUS = 88888888      -- circle radius in studs (x/z plane)
local voidCircleTime = 0.0001     -- seconds per full circle (sway slider, shown in ms)

local voidConnection: RBXScriptConnection? = nil
local voidReturn: CFrame? = nil
local savedDestroyHeight: number? = nil

-- stop Roblox from deleting the character below FallenPartsDestroyHeight while void runs
local function bypassVoidKill()
	if savedDestroyHeight == nil then
		local ok, current = pcall(function() return workspace.FallenPartsDestroyHeight end)
		if ok then
			savedDestroyHeight = current
		end
	end
	pcall(function()
		workspace.FallenPartsDestroyHeight = 0 / 0
	end)
end

local function restoreVoidKill()
	local saved = savedDestroyHeight
	if saved ~= nil then
		pcall(function()
			workspace.FallenPartsDestroyHeight = saved
		end)
		savedDestroyHeight = nil
	end
end

local function getRootPart(): BasePart?
	local character = Players.LocalPlayer.Character
	local rootPart = character and character:FindFirstChild("HumanoidRootPart")
	if rootPart and rootPart:IsA("BasePart") then
		return rootPart
	end
	return nil
end

local function stopVoid()
	if voidConnection then
		voidConnection:Disconnect()
		voidConnection = nil
	end
	local rootPart = getRootPart()
	if rootPart and voidReturn then
		rootPart.AssemblyLinearVelocity = Vector3.zero
		rootPart.CFrame = voidReturn
	end
	voidReturn = nil
	voidPosition = nil
	restoreVoidKill()
end

local function startVoid()
	stopVoid()
	local rootPart = getRootPart()
	voidReturn = if rootPart then rootPart.CFrame else nil
	bypassVoidKill()
	local elapsed = 0
	voidConnection = RunService.Heartbeat:Connect(function(dt: number)
		local part = getRootPart()
		if not part then
			return
		end
		elapsed += dt
		local climbed = math.floor(elapsed / voidStepTime) * VOID_STEP
		local angle = (elapsed / voidCircleTime) % 1 * math.pi * 2
		local target = VOID_START + Vector3.new(
			climbed + math.cos(angle) * VOID_RADIUS,
			climbed,
			math.sin(angle) * VOID_RADIUS
		)
		part.AssemblyLinearVelocity = Vector3.zero
		part.CFrame = CFrame.new(target) * part.CFrame.Rotation
		voidPosition = target
	end)
	table.insert(connections, voidConnection :: RBXScriptConnection)
end

local voidOptions = addExpandableToggle("main", "void", false, function(on)
	features.void = on
	if on then
		startVoid()
	else
		stopVoid()
	end
end)

-- slider that lives inside a card's customization panel
local function addPanelSlider(panel: Frame, name: string, min: number, max: number, step: number, default: number, callback: (number) -> ())
	local frame = make("Frame", {
		Size = UDim2.new(1, 0, 0, 34),
		BackgroundTransparency = 1,
		ZIndex = 14,
	}, panel)
	make("TextLabel", {
		Size = UDim2.new(1, -50, 0, 18),
		BackgroundTransparency = 1,
		Font = STAT_FONT,
		TextSize = 12,
		Text = name,
		TextColor3 = C.text,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 14,
	}, frame)
	local valueLabel = make("TextLabel", {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.fromScale(1, 0),
		Size = UDim2.fromOffset(50, 18),
		BackgroundTransparency = 1,
		Font = STAT_FONT,
		TextSize = 12,
		TextColor3 = CHECK_GLOW,
		TextXAlignment = Enum.TextXAlignment.Right,
		ZIndex = 14,
	}, frame)
	local track = make("Frame", {
		Position = UDim2.fromOffset(0, 22),
		Size = UDim2.new(1, 0, 0, 4),
		BackgroundColor3 = C.bg,
		BorderSizePixel = 0,
		ZIndex = 14,
	}, frame)
	make("UIStroke", { Color = C.edge, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, track)
	local trackFill = make("Frame", {
		Size = UDim2.fromScale(0, 1),
		BackgroundColor3 = CHECK_ON,
		BorderSizePixel = 0,
		ZIndex = 15,
	}, track)
	local knob = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0, 0.5),
		Size = UDim2.fromOffset(8, 8),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		ZIndex = 16,
	}, track)
	local function set(raw: number)
		local value = math.clamp(math.floor((raw - min) / step + 0.5) * step + min, min, max)
		local alpha = (value - min) / (max - min)
		tween(trackFill, 0.08, { Size = UDim2.fromScale(alpha, 1) }, Enum.EasingStyle.Quad)
		tween(knob, 0.08, { Position = UDim2.fromScale(alpha, 0.5) }, Enum.EasingStyle.Quad)
		valueLabel.Text = string.format("%.1fms", value)
		callback(value)
	end
	local function setFromX(x: number)
		local width = track.AbsoluteSize.X
		if width > 0 then
			set(min + (max - min) * math.clamp((x - track.AbsolutePosition.X) / width, 0, 1))
		end
	end
	set(default)
	local hit = make("TextButton", {
		Position = UDim2.fromOffset(0, 14),
		Size = UDim2.new(1, 0, 0, 20),
		BackgroundTransparency = 1,
		Text = "",
		ZIndex = 17,
	}, frame)
	hit.InputBegan:Connect(function(input: InputObject)
		local kind = input.UserInputType
		if kind == Enum.UserInputType.MouseButton1 or kind == Enum.UserInputType.Touch then
			sliderSetter = setFromX
			sliderInput = input
			setFromX(input.Position.X)
		end
	end)
end

addPanelSlider(voidOptions, "tp speed", 0.1, 1, 0.1, voidStepTime * 1000, function(ms)
	voidStepTime = ms / 1000
end)
addPanelSlider(voidOptions, "sway", 0.1, 1, 0.1, voidCircleTime * 1000, function(ms)
	voidCircleTime = ms / 1000
end)

-- method picker inside a card's customization panel
local function addPanelChoice(panel: Frame, name: string, options: { string }, default: string, callback: (string) -> ())
	local frame = make("Frame", {
		Size = UDim2.new(1, 0, 0, 44),
		BackgroundTransparency = 1,
		ZIndex = 14,
	}, panel)
	make("TextLabel", {
		Size = UDim2.new(1, 0, 0, 18),
		BackgroundTransparency = 1,
		Font = STAT_FONT,
		TextSize = 12,
		Text = name,
		TextColor3 = C.text,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 14,
	}, frame)
	local row = make("Frame", {
		Position = UDim2.fromOffset(0, 20),
		Size = UDim2.new(1, 0, 0, 22),
		BackgroundTransparency = 1,
		ZIndex = 14,
	}, frame)
	make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 4) }, row)
	local buttons: { [string]: TextButton } = {}
	local function render(selected: string)
		for option, button in pairs(buttons) do
			local on = option == selected
			tween(button, 0.18, {
				BackgroundColor3 = if on then CHECK_ON else C.bg,
				TextColor3 = if on then Color3.new(1, 1, 1) else C.dim,
			}, Enum.EasingStyle.Quad)
		end
	end
	for _, option in ipairs(options) do
		local button = make("TextButton", {
			Size = UDim2.new(1 / #options, -4, 1, 0),
			BackgroundColor3 = C.bg,
			BorderSizePixel = 0,
			AutoButtonColor = false,
			Font = STAT_FONT,
			TextSize = 12,
			Text = option,
			TextColor3 = C.dim,
			ZIndex = 15,
		}, row)
		make("UIStroke", { Color = C.edge, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, button)
		buttons[option] = button
		button.Activated:Connect(function()
			render(option)
			callback(option)
		end)
	end
	render(default)
	callback(default)
end

-- orbit (Rivals): stick to the nearest enemy and sway around them
-- circle: full circles around the enemy at 5 studs, follow speed 100000000000
-- round:  5 studs above them swaying in a 2 stud circle, follow speed 10000000
-- both turn at 10 rad/s
type OrbitMethod = { offset: CFrame, followSpeed: number, aroundRadius: number? }
local ORBIT_METHODS: { [string]: OrbitMethod } = {
	circle = { offset = CFrame.new(), followSpeed = 100000000000, aroundRadius = 5 },
	round = { offset = CFrame.new(0, 5, 0), followSpeed = 10000000 },
}
local ORBIT_SWAY_RADIUS = 2
local ORBIT_SWAY_SPEED = 10

local orbitMethod = "circle"
local orbitConnection: RBXScriptConnection? = nil
local orbitRenderConnection: RBXScriptConnection? = nil
local orbitTarget: Player? = nil

-- only players near your real spot count (skips people in the lobby / other matches)
local ORBIT_MAX_DISTANCE = 300

-- teammate check: Roblox teams first, then common team attributes on the player or character.
-- Which of these Rivals actually uses is not verified.
local TEAM_ATTRIBUTES = { "Team", "TeamName", "TeamId", "Side" }

local function teamKey(player: Player): any
	if player.Team ~= nil and not player.Neutral then
		return player.Team
	end
	for _, attribute in ipairs(TEAM_ATTRIBUTES) do
		local value = player:GetAttribute(attribute)
		if value == nil and player.Character then
			value = player.Character:GetAttribute(attribute)
		end
		if value ~= nil then
			return value
		end
	end
	return nil
end

local function isEnemy(player: Player): boolean
	local me = Players.LocalPlayer
	if player == me then
		return false
	end
	local mine, theirs = teamKey(me), teamKey(player)
	if mine ~= nil and theirs ~= nil and mine == theirs then
		return false
	end
	return true
end

local function aliveRoot(player: Player): BasePart?
	local character = player.Character
	if not character then
		return nil
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local rootPart = character:FindFirstChild("HumanoidRootPart")
	if humanoid and humanoid.Health > 0 and rootPart and rootPart:IsA("BasePart") then
		return rootPart
	end
	return nil
end

local function pickTarget(from: Vector3): Player?
	local best: Player? = nil
	local bestDistance = math.huge
	for _, player in ipairs(Players:GetPlayers()) do
		if isEnemy(player) then
			local rootPart = aliveRoot(player)
			if rootPart then
				local distance = (rootPart.Position - from).Magnitude
				if distance <= ORBIT_MAX_DISTANCE and distance < bestDistance then
					best, bestDistance = player, distance
				end
			end
		end
	end
	return best
end

local function stopOrbit()
	if orbitConnection then
		orbitConnection:Disconnect()
		orbitConnection = nil
	end
	if orbitRenderConnection then
		orbitRenderConnection:Disconnect()
		orbitRenderConnection = nil
	end
	orbitTarget = nil
	orbitGoal = nil
end

local function startOrbit()
	stopOrbit()
	local elapsed = 0
	orbitRenderConnection = RunService.RenderStepped:Connect(function()
		local goal = orbitGoal
		local me = getRootPart()
		if features.orbit and features.void and goal and me then
			me.AssemblyLinearVelocity = Vector3.zero
			me.CFrame = goal
		end
	end)
	table.insert(connections, orbitRenderConnection :: RBXScriptConnection)
	orbitConnection = RunService.Heartbeat:Connect(function(dt: number)
		local me = getRootPart()
		if not me then
			return
		end
		local target = orbitTarget
		local targetRoot = if target and isEnemy(target) then aliveRoot(target) else nil
		if not targetRoot then
			local from = me.Position
			if features.void then
				from = if orbitGoal then orbitGoal.Position elseif voidReturn then voidReturn.Position else from
			end
			orbitTarget = pickTarget(from)
			targetRoot = if orbitTarget then aliveRoot(orbitTarget) else nil
		end
		if not targetRoot then
			return
		end

		elapsed += dt
		local method = ORBIT_METHODS[orbitMethod]
		local angle = elapsed * ORBIT_SWAY_SPEED
		local anchor = targetRoot.CFrame * method.offset
		local radius = method.aroundRadius or ORBIT_SWAY_RADIUS
		local goal = anchor.Position + Vector3.new(math.cos(angle) * radius, 0, math.sin(angle) * radius)

		local from = if features.void and orbitGoal then orbitGoal.Position else me.Position
		local delta = goal - from
		local distance = delta.Magnitude
		local maxStep = method.followSpeed * dt
		local position = if distance <= maxStep or distance == 0 then goal else from + delta.Unit * maxStep
		if position.X ~= position.X or position.Y ~= position.Y or position.Z ~= position.Z then
			return
		end
		local look = Vector3.new(targetRoot.Position.X, position.Y, targetRoot.Position.Z)
		local goal = if (look - position).Magnitude > 0.01 then CFrame.lookAt(position, look) else CFrame.new(position)
		orbitGoal = goal
		if not features.void then
			me.AssemblyLinearVelocity = Vector3.zero
			me.CFrame = goal
		end
	end)
	table.insert(connections, orbitConnection :: RBXScriptConnection)
end

local orbitOptions = addExpandableToggle("main", "orbit", false, function(on)
	features.orbit = on
	if on then
		startOrbit()
	else
		stopOrbit()
	end
end)
addPanelChoice(orbitOptions, "method", { "circle", "round" }, "circle", function(method)
	orbitMethod = method
end)

-- kick (main): pulls every other player's root part (and tracked projectiles) to TargetPos,
-- 10 passes per frame
local KICK_PASSES = 10
local KICK_OFFSET = CFrame.new(0, 0, -5) -- TargetPos = 5 studs in front of you
local Projectiles: { [BasePart]: boolean } = {} -- fill with parts to also pull; nothing adds to it yet
local kickConnection: RBXScriptConnection? = nil

local function kickStep()
	local me = getRootPart()
	if not me then
		return
	end
	local TargetPos = me.CFrame * KICK_OFFSET
	pcall(function()
		for _ = 1, KICK_PASSES do
			for _, p in ipairs(Players:GetPlayers()) do
				if p ~= Players.LocalPlayer and p.Character then
					local hrp = p.Character:FindFirstChild("HumanoidRootPart")
					if hrp and hrp:IsA("BasePart") then
						hrp.CFrame = TargetPos
						hrp.AssemblyLinearVelocity = Vector3.zero
					end
				end
			end
			for p in pairs(Projectiles) do
				if p and p.Parent then
					p.CFrame = TargetPos
					p.AssemblyLinearVelocity = Vector3.zero
				else
					Projectiles[p] = nil
				end
			end
		end
	end)
end

-- riot (main): goes 1000 studs up from where you were, then jumps to a random spot up to
-- 1000 studs away in every direction each frame; turning it off puts you back
local RIOT_HEIGHT = 1000
local RIOT_RANGE = 1000
local riotConnection: RBXScriptConnection? = nil
local riotReturn: CFrame? = nil
local riotRandom = Random.new()

local function stopRiot()
	if riotConnection then
		riotConnection:Disconnect()
		riotConnection = nil
	end
	local rootPart = getRootPart()
	if rootPart and riotReturn then
		rootPart.AssemblyLinearVelocity = Vector3.zero
		rootPart.CFrame = riotReturn
	end
	riotReturn = nil
end

local function startRiot()
	stopRiot()
	local rootPart = getRootPart()
	if not rootPart then
		return
	end
	riotReturn = rootPart.CFrame
	local center = rootPart.Position + Vector3.new(0, RIOT_HEIGHT, 0)
	riotConnection = RunService.Heartbeat:Connect(function()
		local part = getRootPart()
		if not part then
			return
		end
		local offset = Vector3.new(
			riotRandom:NextNumber(-RIOT_RANGE, RIOT_RANGE),
			riotRandom:NextNumber(-RIOT_RANGE, RIOT_RANGE),
			riotRandom:NextNumber(-RIOT_RANGE, RIOT_RANGE)
		)
		part.AssemblyLinearVelocity = Vector3.zero
		part.CFrame = CFrame.new(center + offset) * part.CFrame.Rotation
	end)
	table.insert(connections, riotConnection :: RBXScriptConnection)
end

addExpandableToggle("main", "riot", false, function(on)
	if on then
		startRiot()
	else
		stopRiot()
	end
end, true)

-- translocate (main): cycle of a 300 stud up-and-down sway (0.2 ms), then 5.6 studs under the
-- ground for 0.3 ms, repeating; positions are relative to where you were, off puts you back
local TRANSLOCATE_HEIGHT = 300
local TRANSLOCATE_SWAY_TIME = 0.0002  -- 0.2 ms
local TRANSLOCATE_DEPTH = 5.6
local TRANSLOCATE_HOLD_TIME = 0.0003  -- 0.3 ms
local translocateConnection: RBXScriptConnection? = nil
local translocateReturn: CFrame? = nil

local function stopTranslocate()
	if translocateConnection then
		translocateConnection:Disconnect()
		translocateConnection = nil
	end
	local rootPart = getRootPart()
	if rootPart and translocateReturn then
		rootPart.AssemblyLinearVelocity = Vector3.zero
		rootPart.CFrame = translocateReturn
	end
	translocateReturn = nil
end

local function startTranslocate()
	stopTranslocate()
	local rootPart = getRootPart()
	if not rootPart then
		return
	end
	translocateReturn = rootPart.CFrame
	local base = rootPart.Position
	local cycle = TRANSLOCATE_SWAY_TIME + TRANSLOCATE_HOLD_TIME
	local elapsed = 0
	translocateConnection = RunService.Heartbeat:Connect(function(dt: number)
		local part = getRootPart()
		if not part then
			return
		end
		elapsed += dt
		local phase = elapsed % cycle
		local height = if phase < TRANSLOCATE_SWAY_TIME
			then math.sin(phase / TRANSLOCATE_SWAY_TIME * math.pi) * TRANSLOCATE_HEIGHT
			else -TRANSLOCATE_DEPTH
		part.AssemblyLinearVelocity = Vector3.zero
		part.CFrame = CFrame.new(base + Vector3.new(0, height, 0)) * part.CFrame.Rotation
	end)
	table.insert(connections, translocateConnection :: RBXScriptConnection)
end

addExpandableToggle("main", "translocate", false, function(on)
	if on then
		startTranslocate()
	else
		stopTranslocate()
	end
end, true)

-- evade (main): when a nearby enemy's head is pointed at you (aim check), drop underground
-- until nobody aims at you, then come back up where you were
local EVADE_ANGLE = math.rad(6)   -- how close to dead-on their aim must be
local EVADE_DEPTH = 8             -- studs under your spot while dodging
local EVADE_MIN_TIME = 0.2        -- stay down at least this long per dodge
local evadeConnection: RBXScriptConnection? = nil
local evadeHome: CFrame? = nil
local evadeUntil = 0

local function anyoneAimingAt(spot: Vector3): boolean
	for _, player in ipairs(Players:GetPlayers()) do
		if isEnemy(player) and aliveRoot(player) and player.Character then
			local head = player.Character:FindFirstChild("Head")
			if head and head:IsA("BasePart") then
				local toMe = spot - head.Position
				local distance = toMe.Magnitude
				if distance > 0 and distance <= ORBIT_MAX_DISTANCE then
					local cosine = head.CFrame.LookVector:Dot(toMe / distance)
					if cosine >= math.cos(EVADE_ANGLE) then
						return true
					end
				end
			end
		end
	end
	return false
end

local function surface()
	local home = evadeHome
	local rootPart = getRootPart()
	if home and rootPart then
		rootPart.AssemblyLinearVelocity = Vector3.zero
		rootPart.CFrame = home
	end
	evadeHome = nil
end

local function stopEvade()
	if evadeConnection then
		evadeConnection:Disconnect()
		evadeConnection = nil
	end
	surface()
end

local function startEvade()
	stopEvade()
	evadeConnection = RunService.Heartbeat:Connect(function()
		local me = getRootPart()
		if not me then
			evadeHome = nil
			return
		end
		local now = os.clock()
		local home = evadeHome
		-- aim is checked against your real spot, not the underground one
		if anyoneAimingAt(if home then home.Position else me.Position) then
			evadeUntil = now + EVADE_MIN_TIME
		end
		if now < evadeUntil then
			if not home then
				home = me.CFrame
				evadeHome = home
			end
			me.AssemblyLinearVelocity = Vector3.zero
			me.CFrame = (home :: CFrame) - Vector3.new(0, EVADE_DEPTH, 0)
		elseif home then
			surface()
		end
	end)
	table.insert(connections, evadeConnection :: RBXScriptConnection)
end

addExpandableToggle("main", "evade", false, function(on)
	if on then
		startEvade()
	else
		stopEvade()
	end
end, true)

-- aa (main): sends you to the void and keeps moving you there
-- y starts at -2098282629272928 and climbs +100,000,000 every 0.1 ms
-- x sways left/right around 30000: -1008282927829278 / +1008282927829278, flipping every 0.1 ms
-- z stays at -23837292920289
local AA_START = Vector3.new(30000, -2098282629272928, -23837292920289)
local AA_Y_STEP = 100000000
local AA_X_SWAY = 1008282927829278
local AA_STEP_TIME = 0.0001 -- 0.1 ms
local aaConnection: RBXScriptConnection? = nil
local aaReturn: CFrame? = nil

local function stopAA()
	if aaConnection then
		aaConnection:Disconnect()
		aaConnection = nil
	end
	local rootPart = getRootPart()
	if rootPart and aaReturn then
		rootPart.AssemblyLinearVelocity = Vector3.zero
		rootPart.CFrame = aaReturn
	end
	aaReturn = nil
	if not features.void then
		restoreVoidKill()
	end
end

local function startAA()
	stopAA()
	local rootPart = getRootPart()
	aaReturn = if rootPart then rootPart.CFrame else nil
	bypassVoidKill()
	local elapsed = 0
	aaConnection = RunService.Heartbeat:Connect(function(dt: number)
		local part = getRootPart()
		if not part then
			return
		end
		elapsed += dt
		local steps = math.floor(elapsed / AA_STEP_TIME)
		local sway = if steps % 2 == 0 then -AA_X_SWAY else AA_X_SWAY
		local target = AA_START + Vector3.new(sway, steps * AA_Y_STEP, 0)
		part.AssemblyLinearVelocity = Vector3.zero
		part.CFrame = CFrame.new(target) * part.CFrame.Rotation
		voidPosition = target
	end)
	table.insert(connections, aaConnection :: RBXScriptConnection)
end

addExpandableToggle("main", "aa", false, function(on)
	if on then
		startAA()
	else
		stopAA()
	end
end, true)

-- follow (main): sits 100000000000000 studs straight behind the nearest enemy and follows them,
-- moving toward that spot at 102839292829288993939393 studs/s; off puts you back
local FOLLOW_BACK = 100000000000000
local FOLLOW_SPEED = 102839292829288993939393
local followConnection: RBXScriptConnection? = nil
local followReturn: CFrame? = nil
local followTarget: Player? = nil

local function stopFollow()
	if followConnection then
		followConnection:Disconnect()
		followConnection = nil
	end
	local rootPart = getRootPart()
	if rootPart and followReturn then
		rootPart.AssemblyLinearVelocity = Vector3.zero
		rootPart.CFrame = followReturn
	end
	followReturn = nil
	followTarget = nil
end

local function startFollow()
	stopFollow()
	local rootPart = getRootPart()
	if not rootPart then
		return
	end
	followReturn = rootPart.CFrame
	followConnection = RunService.Heartbeat:Connect(function(dt: number)
		local me = getRootPart()
		local home = followReturn
		if not me or not home then
			return
		end
		local target = followTarget
		local targetRoot = if target and isEnemy(target) then aliveRoot(target) else nil
		if not targetRoot then
			-- pick from where you started, not from the far-away follow spot
			followTarget = pickTarget(home.Position)
			targetRoot = if followTarget then aliveRoot(followTarget) else nil
		end
		if not targetRoot then
			return
		end
		local goal = (targetRoot.CFrame * CFrame.new(0, 0, FOLLOW_BACK)).Position
		local delta = goal - me.Position
		local distance = delta.Magnitude
		local maxStep = FOLLOW_SPEED * dt
		local position = if distance <= maxStep or distance == 0 then goal else me.Position + delta.Unit * maxStep
		if position.X ~= position.X or position.Y ~= position.Y or position.Z ~= position.Z then
			return
		end
		me.AssemblyLinearVelocity = Vector3.zero
		me.CFrame = CFrame.new(position) * me.CFrame.Rotation
	end)
	table.insert(connections, followConnection :: RBXScriptConnection)
end

addExpandableToggle("main", "follow", false, function(on)
	if on then
		startFollow()
	else
		stopFollow()
	end
end, true)

addExpandableToggle("main", "kick", false, function(on)
	if kickConnection then
		kickConnection:Disconnect()
		kickConnection = nil
	end
	if on then
		kickConnection = RunService.Heartbeat:Connect(kickStep)
		table.insert(connections, kickConnection :: RBXScriptConnection)
	end
end, true)

-- hat (visuals): neon cone hat welded on your head, re-added on respawn
env.ChinaHatSettings = {
	enabled = false,
	hatColor = Color3.fromRGB(255, 105, 180),
	lightColor = Color3.fromRGB(255, 105, 180),
	lightBrightness = 0,
	lightRange = 12,
	scale = Vector3.new(1.7, 1.1, 1.7),
}
local HAT_NAME = "IrishChinaHat"
local hatConnection: RBXScriptConnection? = nil

local function createHat(character: Model)
	local head = character:FindFirstChild("Head")
	if not head or not head:IsA("BasePart") or character:FindFirstChild(HAT_NAME) then
		return
	end
	local settings = env.ChinaHatSettings

	local cone = Instance.new("Part")
	cone.Name = HAT_NAME
	cone.Size = Vector3.new(1, 1, 1)
	cone.Material = Enum.Material.Neon
	cone.Transparency = 0.2
	cone.Anchored = false
	cone.CanCollide = false
	cone.Massless = true
	cone.Color = settings.hatColor

	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.FileMesh
	mesh.MeshId = "rbxassetid://1033714"
	mesh.Scale = settings.scale
	mesh.Parent = cone

	local weld = Instance.new("Weld")
	weld.Part0 = head
	weld.Part1 = cone
	weld.C0 = CFrame.new(0, 0.9, 0)
	weld.Parent = cone

	local light = Instance.new("PointLight")
	light.Color = settings.lightColor
	light.Brightness = settings.lightBrightness
	light.Range = settings.lightRange
	light.Shadows = true
	light.Parent = cone

	cone.Parent = character
end

local function removeHat()
	local character = Players.LocalPlayer.Character
	local hat = character and character:FindFirstChild(HAT_NAME)
	if hat then
		hat:Destroy()
	end
end

local function setHat(on: boolean)
	env.ChinaHatSettings.enabled = on
	if hatConnection then
		hatConnection:Disconnect()
		hatConnection = nil
	end
	if not on then
		removeHat()
		return
	end
	hatConnection = Players.LocalPlayer.CharacterAdded:Connect(function(character)
		if env.ChinaHatSettings.enabled then
			character:WaitForChild("Head", 10)
			createHat(character)
		end
	end)
	table.insert(connections, hatConnection :: RBXScriptConnection)
	local character = Players.LocalPlayer.Character
	if character then
		task.spawn(function()
			character:WaitForChild("Head", 10)
			if env.ChinaHatSettings.enabled then
				createHat(character)
			end
		end)
	end
end

addExpandableToggle("visuals", "hat", false, setHat, true)

-- angel (visuals): Angel Aura — halo, wings, arm beams and floor rings on your character
-- (client-side only). Same tree and loader behaviour as the pasted aura_engine + aura_angel,
-- with the repeated emitter/beam props built by helpers.
local Angel = (function()
	local CYAN = ColorSequence.new(Color3.fromRGB(133, 220, 255))
	local function seq(points: { { number } }): NumberSequence
		local keys = {}
		for i, p in ipairs(points) do
			keys[i] = NumberSequenceKeypoint.new(p[1], p[2], p[3] or 0)
		end
		return NumberSequence.new(keys)
	end
	local function merge(base: { [string]: any }, extra: { [string]: any }): { [string]: any }
		local out = table.clone(base)
		for k, v in pairs(extra) do
			out[k] = v
		end
		return out
	end

	local EMITTER = {
		Acceleration = Vector3.zero, Brightness = 2, Color = CYAN, Drag = 0,
		EmissionDirection = Enum.NormalId.Top, Enabled = true,
		FlipbookFramerate = NumberRange.new(1, 1), FlipbookLayout = Enum.ParticleFlipbookLayout.None,
		FlipbookMode = Enum.ParticleFlipbookMode.Loop, FlipbookStartRandom = false,
		Lifetime = NumberRange.new(1, 1), LightEmission = 1, LightInfluence = 0, LockedToPart = true,
		Orientation = Enum.ParticleOrientation.VelocityPerpendicular, Rate = 7,
		RotSpeed = NumberRange.new(0, 0), Rotation = NumberRange.new(0, 360),
		Shape = Enum.ParticleEmitterShape.Box, ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward,
		ShapePartial = 1, ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
		SpreadAngle = Vector2.zero, Speed = NumberRange.new(0.001, 0.001),
		Squash = seq({ { 0, 0 }, { 1, 0 } }), TimeScale = 1, VelocityInheritance = 0,
		VelocitySpread = 0, WindAffectsDrag = false, ZOffset = 0,
	}
	local BEAM = {
		Brightness = 10, Color = CYAN, CurveSize0 = 0, CurveSize1 = 0, Enabled = true,
		FaceCamera = false, LightEmission = 1, LightInfluence = 0, Segments = 10,
		Texture = "http://www.roblox.com/asset/?id=5059527230", TextureLength = 0.1,
		TextureMode = Enum.TextureMode.Stretch, TextureSpeed = 1,
		Transparency = seq({ { 0, 1 }, { 0.5, 0.9 }, { 1, 1 } }),
		Width0 = 2, Width1 = 2, ZOffset = 0.1,
	}
	local RING = merge(EMITTER, {
		RotSpeed = NumberRange.new(-400, 400), SpreadAngle = Vector2.new(5, 5),
		Texture = "rbxassetid://8819682608", VelocitySpread = 5,
		Transparency = seq({ { 0, 1 }, { 0.2, 0 }, { 0.8, 0 }, { 1, 1 } }),
	})
	local WING = merge(EMITTER, {
		Brightness = 1, Rate = 4, Rotation = NumberRange.new(-15, -15),
		Size = seq({ { 0, 2.75 }, { 1, 3.5 } }), Speed = NumberRange.new(0.05, 0.05),
		Texture = "http://www.roblox.com/asset/?id=13267054240",
		Transparency = seq({ { 0, 0.944444 }, { 0.2, 0 }, { 0.8, 0 }, { 1, 1 } }),
	})
	local FLOOR = merge(EMITTER, {
		Lifetime = NumberRange.new(2, 2), Rate = 20,
		SpreadAngle = Vector2.new(0.001, 0.001), VelocitySpread = 0.001,
	})
	local GROW_SMALL = seq({ { 0, 0 }, { 0.3, 1 }, { 0.6, 2.5 }, { 0.8, 4 }, { 1, 6 } })
	local SQUASH_ENV = seq({ { 0, 0 }, { 1, 0, 0.2 } })

	-- root parts are proxies welded to these bones (R15 name first, R6 fallback)
	local BONES = {
		Head = { "Head" },
		UpperTorso = { "UpperTorso", "Torso" },
		RightUpperArm = { "RightUpperArm", "Right Arm" },
		LeftUpperArm = { "LeftUpperArm", "Left Arm" },
		RightUpperLeg = { "RightUpperLeg", "Right Leg" },
		LeftUpperLeg = { "LeftUpperLeg", "Left Leg" },
		HumanoidRootPart = { "HumanoidRootPart" },
	}
	local BEAM_ATTACHMENTS = {
		CFrame.new(0.5, -1, 0, 1, 0, 0, 0, 0, 1, 0, -1, 0),
		CFrame.new(0, -1, -0.5, 0, -1, 0, 0, 0, 1, -1, 0, 0),
		CFrame.new(-0.5, -1, 0, -1, 0, 0, 0, 0, 1, 0, 1, 0),
		CFrame.new(0, -1, 0.5, 0, 1, 0, 0, 0, 1, 1, 0, 0),
	}

	local live: { Instance } = {}

	local function new(className: string, props: { [string]: any }, parent: Instance): Instance
		local inst: any = Instance.new(className)
		for key, value in pairs(props) do
			pcall(function()
				inst[key] = value
			end)
		end
		inst.Parent = parent
		return inst
	end

	local function attachment(parent: Instance, name: string, cframe: CFrame): Attachment
		return new("Attachment", { Name = name, CFrame = cframe, Visible = false }, parent) :: Attachment
	end

	local function rootFor(character: Model, bone: string, size: Vector3): BasePart?
		for _, candidate in ipairs(BONES[bone]) do
			local found = character:FindFirstChild(candidate)
			if found and found:IsA("BasePart") then
				local part = Instance.new("Part")
				part.Name = "AuraRoot_" .. bone
				part.Size = size
				part.Transparency = 1
				part.CanCollide = false
				part.CanTouch = false
				part.CanQuery = false
				part.Massless = true
				part.CastShadow = false
				part.Anchored = false
				part.CFrame = found.CFrame
				part.Parent = found
				local weld = Instance.new("WeldConstraint")
				weld.Part0 = part
				weld.Part1 = found
				weld.Parent = part
				table.insert(live, part)
				return part
			end
		end
		return nil
	end

	-- four beams per arm; the far-end attachment sits on the part (as the original loader lifted it)
	local function armBeams(part: BasePart)
		for i, cframe in ipairs(BEAM_ATTACHMENTS) do
			local a0 = attachment(part, "Beam" .. i, cframe)
			local a1 = attachment(part, "Attachment", CFrame.new(0, 0, 2))
			new("Beam", merge(BEAM, { Name = "Beam", Attachment0 = a0, Attachment1 = a1 }), a0)
		end
	end

	local function unload()
		for _, inst in ipairs(live) do
			pcall(function()
				inst:Destroy()
			end)
		end
		table.clear(live)
	end

	local function load(character: Model)
		unload()
		local head = rootFor(character, "Head", Vector3.new(2, 1, 1))
		if head then
			local halo = attachment(head, "Halo", CFrame.new(-0.25, 0.933013, 0.25882,
				0.965932, -0.249973, 0.0670034, 0.258797, 0.933026, -0.249973, -2.93739e-05, 0.258797, 0.965932))
			new("ParticleEmitter", merge(RING, { Name = "Ring2", Size = seq({ { 0, 2 }, { 1, 3 } }) }), halo)
			new("ParticleEmitter", merge(RING, { Name = "Ring1", Size = seq({ { 0, 2.5 }, { 1, 3 } }) }), halo)
		end
		local rightArm = rootFor(character, "RightUpperArm", Vector3.new(1, 2, 1))
		if rightArm then
			armBeams(rightArm)
		end
		local torso = rootFor(character, "UpperTorso", Vector3.new(2, 2, 1))
		if torso then
			new("ParticleEmitter", merge(EMITTER, {
				Name = "Ambient", FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4,
				FlipbookMode = Enum.ParticleFlipbookMode.OneShot, Lifetime = NumberRange.new(2, 2),
				Orientation = Enum.ParticleOrientation.FacingCamera, Rate = 5,
				Size = seq({ { 0, 3 }, { 1, 4 } }), SpreadAngle = Vector2.new(180, 180),
				Speed = NumberRange.new(0.5, 0.5), Texture = "rbxassetid://11402221943",
				Transparency = seq({ { 0, 1 }, { 0.5, 0.3 }, { 1, 1 } }), VelocitySpread = 180,
			}), attachment(torso, "Center", CFrame.new()))
			new("ParticleEmitter", merge(WING, { Name = "Wing", EmissionDirection = Enum.NormalId.Back }),
				attachment(torso, "LeftWing", CFrame.new(-2, 0.5, 1, 0.96593, 0, 0.258805, 0, 1, 0, -0.258805, 0, 0.96593)))
			new("ParticleEmitter", merge(WING, { Name = "Wing", EmissionDirection = Enum.NormalId.Front }),
				attachment(torso, "RightWing", CFrame.new(2, 0.5, 1, 0.96593, 0, -0.258805, 0, 1, 0, 0.258805, 0, 0.96593)))
		end
		local leftArm = rootFor(character, "LeftUpperArm", Vector3.new(1, 2, 1))
		if leftArm then
			armBeams(leftArm)
		end
		rootFor(character, "RightUpperLeg", Vector3.new(1, 2, 1))
		local hrp = rootFor(character, "HumanoidRootPart", Vector3.new(2, 2, 1))
		if hrp then
			local floor = attachment(hrp, "Floor", CFrame.new(0, -2.75, 0))
			new("ParticleEmitter", merge(FLOOR, {
				Name = "Ambient1", RotSpeed = NumberRange.new(-40, 40),
				Size = seq({ { 0, 0 }, { 0.3, 2 }, { 0.6, 5 }, { 0.8, 8 }, { 1, 12 } }), Squash = SQUASH_ENV,
				Texture = "rbxassetid://7216855136", Transparency = seq({ { 0, 1 }, { 0.2, 0.3 }, { 1, 1 } }),
			}), floor)
			new("ParticleEmitter", merge(FLOOR, {
				Name = "Ambient2", RotSpeed = NumberRange.new(-600, 600), Size = GROW_SMALL, Squash = SQUASH_ENV,
				Texture = "https://assetgame.roblox.com/asset/?id=12713358087&assetName=crescent",
				Transparency = seq({ { 0, 0 }, { 1, 1 } }),
			}), floor)
			new("ParticleEmitter", merge(FLOOR, {
				Name = "Stars", RotSpeed = NumberRange.new(-30, 30), Size = GROW_SMALL,
				Squash = seq({ { 0, 0 }, { 1, 2 } }), Texture = "rbxassetid://7216849325",
				Transparency = seq({ { 0, 0 }, { 0.6, 0.2 }, { 1, 1 } }),
			}), floor)
		end
		rootFor(character, "LeftUpperLeg", Vector3.new(1, 2, 1))
	end

	return { load = load, unload = unload }
end)()

local angelConnection: RBXScriptConnection? = nil
local angelOn = false

local function applyAngel(character: Model)
	character:WaitForChild("HumanoidRootPart", 10)
	task.wait(0.25)
	if angelOn and character.Parent then
		local ok, err = pcall(Angel.load, character)
		if not ok then
			warn("[angel] load error: " .. tostring(err))
		end
	end
end

local function setAngel(on: boolean)
	angelOn = on
	if angelConnection then
		angelConnection:Disconnect()
		angelConnection = nil
	end
	if not on then
		Angel.unload()
		return
	end
	angelConnection = Players.LocalPlayer.CharacterAdded:Connect(applyAngel)
	table.insert(connections, angelConnection :: RBXScriptConnection)
	local character = Players.LocalPlayer.Character
	if character then
		task.spawn(applyAngel, character)
	end
end

addExpandableToggle("visuals", "angel", false, setAngel, true)

end) if not ok then warn("[irish.lol] features failed: " .. tostring(err)) end end)()

selectTab(TABS[1], false)

toggleMenu = function()
	flipStart = os.clock()
	menuOpen = not menuOpen
	if menuOpen then
		menu.Visible = true
		menu.Position = menuClosedPos
		menuScale.Scale = 0.9
		menuWipe.Size = UDim2.fromScale(1, 1)
		tween(menu, 0.4, { Position = menuShownPos }, Enum.EasingStyle.Back)
		tween(menuScale, 0.4, { Scale = 1 }, Enum.EasingStyle.Back)
		tween(menuWipe, 0.5, { Size = UDim2.fromScale(1, 0) }, Enum.EasingStyle.Quart)
		refreshList()
	else
		searchBox:ReleaseFocus()
		tween(menu, 0.2, { Position = menuClosedPos }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		local shrink = tween(menuScale, 0.2, { Scale = 0.92 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		shrink.Completed:Connect(function(state)
			if state == Enum.PlaybackState.Completed and not menuOpen then
				menu.Visible = false
			end
		end)
	end
end

-- clover sheds little leaves when it flips
local function shedLeaves()
	local center = pivot.AbsolutePosition + pivot.AbsoluteSize / 2
	for _ = 1, 4 do
		local leaf = make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(center.X, center.Y),
			Size = UDim2.fromOffset(3, 3),
			Rotation = math.random(0, 90),
			BackgroundColor3 = if math.random() < 0.5 then C.good else C.textHot,
			BorderSizePixel = 0,
			ZIndex = 20,
		}, gui)
		local angle = math.random() * math.pi * 2
		local distance = 14 + math.random() * 14
		tween(leaf, 0.7, {
			Position = UDim2.fromOffset(center.X + math.cos(angle) * distance, center.Y + math.sin(angle) * distance + 8),
			Rotation = leaf.Rotation + math.random(-180, 180),
			BackgroundTransparency = 1,
		}, Enum.EasingStyle.Quad)
		task.delay(0.75, function()
			leaf:Destroy()
		end)
	end
end

local updateCoords: () -> () = function() end
;(function() local ok, err = pcall(function() -- glass panel: an error here must not stop the script
-- ── glass square, bottom left of the screen ───────────────────────────

local GLASS_SIZE = 180
local GLASS_HEIGHT = 80
local glass = make("Frame", {
	Name = "GlassSquare",
	AnchorPoint = Vector2.new(0, 1),
	Position = UDim2.new(0, 14, 1, -90),
	Size = UDim2.fromOffset(GLASS_SIZE, GLASS_HEIGHT),
	BackgroundColor3 = Color3.fromRGB(8, 34, 18),
	BackgroundTransparency = 0.45,
	BorderSizePixel = 0,
	ClipsDescendants = true,
	ZIndex = 5,
}, gui)
local glassScale = make("UIScale", { Scale = 0 }, glass)
local glassStroke = make("UIStroke", {
	Color = Color3.fromRGB(120, 230, 160),
	Thickness = 1,
	Transparency = 0.6,
	ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
}, glass)
make("UIGradient", {
	Rotation = 135,
	Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(120, 120, 120)),
	Transparency = NumberSequence.new(0, 0.25),
}, glass)
-- top-edge reflection
local glassTop = make("Frame", {
	Size = UDim2.new(1, 0, 0.45, 0),
	BackgroundColor3 = Color3.fromRGB(180, 255, 210),
	BorderSizePixel = 0,
	ZIndex = 6,
}, glass)
make("UIGradient", { Rotation = 90, Transparency = NumberSequence.new(0.86, 1) }, glassTop)
-- inner rim highlight
local glassRim = make("Frame", {
	Position = UDim2.fromOffset(1, 1),
	Size = UDim2.new(1, -2, 0, 1),
	BackgroundColor3 = Color3.fromRGB(200, 255, 220),
	BackgroundTransparency = 0.55,
	BorderSizePixel = 0,
	ZIndex = 7,
}, glass)
-- diagonal glare that sweeps across
local glare = make("Frame", {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.new(0, -GLASS_SIZE, 0.5, 0),
	Size = UDim2.new(0, 18, 2, 0),
	Rotation = 30,
	BackgroundColor3 = Color3.fromRGB(220, 255, 235),
	BorderSizePixel = 0,
	ZIndex = 7,
}, glass)
make("UIGradient", {
	Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.5, 0.7),
		NumberSequenceKeypoint.new(1, 1),
	}),
}, glare)

task.delay(1.3, function()
	tween(glassScale, 0.5, { Scale = 1 }, Enum.EasingStyle.Back)
	tween(glassStroke, 2, { Transparency = 0.25 }, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
end)
task.spawn(function()
	task.wait(2)
	while gui.Parent and not closing do
		glare.Position = UDim2.new(0, -GLASS_SIZE / 2, 0.5, 0)
		tween(glare, 1.2, { Position = UDim2.new(1, GLASS_SIZE / 2, 0.5, 0) }, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
		task.wait(5)
	end
end)
local _ = glassRim

-- live position (studs) and speed (studs per second) of your character
local coordList = make("Frame", {
	Position = UDim2.fromOffset(10, 6),
	Size = UDim2.new(1, -20, 1, -12),
	BackgroundTransparency = 1,
	ZIndex = 8,
}, glass)
make("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, VerticalAlignment = Enum.VerticalAlignment.Center }, coordList)

local function coordLine(order: number, axis: string, axisColor: Color3): TextLabel
	local line = make("Frame", {
		Size = UDim2.new(1, 0, 0, 16),
		BackgroundTransparency = 1,
		LayoutOrder = order,
		ZIndex = 8,
	}, coordList)
	make("TextLabel", {
		Size = UDim2.new(0, 44, 1, 0),
		BackgroundTransparency = 1,
		Font = STAT_FONT,
		TextSize = STAT_SIZE,
		Text = axis,
		TextColor3 = axisColor,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 8,
	}, line)
	return make("TextLabel", {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.fromScale(1, 0),
		Size = UDim2.new(1, -44, 1, 0),
		BackgroundTransparency = 1,
		Font = STAT_FONT,
		TextSize = STAT_SIZE,
		Text = "--",
		TextColor3 = Color3.fromRGB(200, 255, 220),
		TextXAlignment = Enum.TextXAlignment.Right,
		ZIndex = 8,
	}, line)
end

local coordX = coordLine(1, "x", Color3.fromRGB(235, 90, 90))
local coordY = coordLine(2, "y", Color3.fromRGB(90, 220, 120))
local coordZ = coordLine(3, "z", Color3.fromRGB(90, 150, 255))
local coordSpeed = coordLine(4, "speed", C.dim)

local function setIfChanged(label: TextLabel, text: string)
	if label.Text ~= text then
		label.Text = text
	end
end

updateCoords = function()
	local character = Players.LocalPlayer.Character
	local rootPart = character and character:FindFirstChild("HumanoidRootPart")
	if not rootPart or not rootPart:IsA("BasePart") then
		setIfChanged(coordX, "--")
		setIfChanged(coordY, "--")
		setIfChanged(coordZ, "--")
		setIfChanged(coordSpeed, "--")
		return
	end
	local p = if features.void and voidPosition then voidPosition else rootPart.Position
	local v = rootPart.AssemblyLinearVelocity
	if p.X ~= p.X or p.Y ~= p.Y or p.Z ~= p.Z then
		return
	end
	setIfChanged(coordX, string.format("%.1f", p.X))
	setIfChanged(coordY, string.format("%.1f", p.Y))
	setIfChanged(coordZ, string.format("%.1f", p.Z))
	local speed = Vector3.new(v.X, 0, v.Z).Magnitude
	setIfChanged(coordSpeed, if speed == speed then string.format("%.1f st/s", speed) else "--")
end

end) if not ok then warn("[irish.lol] glass panel failed: " .. tostring(err)) end end)()

-- ── per frame ──────────────────────────────────────────────────────────

local frames, sampleClock = 0, 0
local targetFps, shownFps, hasSample = 0, 0, false
local targetPing: number?, shownPing: number? = nil, nil

table.insert(connections, RunService.RenderStepped:Connect(function(dt: number)
	if not gui.Parent then
		close()
		return
	end

	local t = os.clock()
	local step = math.min(dt, 0.1)
	local ease = 1 - math.exp(-step * 6)

	-- clover: bursts decay back to a steady idle spin
	spinSpeed += (fx.spinIdle - spinSpeed) * (1 - math.exp(-step * 1.6))
	pivot.Rotation = (pivot.Rotation + spinSpeed * step) % 360

	-- clover flip + hop: squashes edge-on twice like a coin, hops up, sheds leaves at the end
	if introDone and t >= nextFlip then
		flipStart = t
		nextFlip = t + 6 + math.random() * 4
	end
	local flip = (t - flipStart) / FLIP_TIME
	if flip >= 0 and flip <= 1 then
		local squash = math.max(0.08, math.abs(math.cos(flip * math.pi * 2)))
		pivot.Size = UDim2.fromOffset(20 * squash, 20)
		pivot.Position = UDim2.new(0.5, 0, 0.5, -math.sin(flip * math.pi) * 4)
		clover.ImageColor3 = Color3.new(1, 1, 1):Lerp(GLINT_COLOR, math.sin(flip * math.pi) * 0.6)
	elseif flip > 1 and pivot.Size.X.Offset ~= 20 then
		pivot.Size = UDim2.fromOffset(20, 20)
		pivot.Position = UDim2.fromScale(0.5, 0.5)
		clover.ImageColor3 = Color3.new(1, 1, 1)
		shedLeaves()
	end

	topLineGradient.Offset = Vector2.new(((t * 0.45) % 1) * 1.2 - 0.6, 0)
	menuLineGradient.Offset = topLineGradient.Offset
	scanline.Position = UDim2.new(0, 0, (t * 0.35) % 1, 0)

	-- glitch: a few letters scramble, chromatic ghosts split off, the title jitters
	if fx.glitch and introDone and not collapsed and t >= nextGlitch then
		glitchUntil = t + 0.18
		nextGlitch = t + 5 + math.random() * 4
		for _ = 1, math.random(1, 3) do
			letters[math.random(1, #letters)].scrambleUntil = t + 0.15
		end
	end
	local glitching = t < glitchUntil
	if glitching then
		titleHolder.Position = titleHome + UDim2.fromOffset(math.random(-1, 1), math.random(-1, 1))
	elseif ghostsVisible then
		titleHolder.Position = titleHome
	end

	for i, letter in ipairs(letters) do
		local label = letter.label
		local hot = math.max(0, math.sin(t * 2.4 - i * 0.55)) ^ 4
		label.TextColor3 = C.text:Lerp(C.textHot, hot)
		label.Position = UDim2.new(0, 0, 0.5, math.sin(t * 3 - i * 0.6) * 1.2)
		letter.glow.Transparency = if letter.shown then 1 - hot * 0.55 else 1

		if t < letter.scrambleUntil then
			label.Text = randomGlyph()
		elseif label.Text ~= letter.char then
			label.Text = letter.char
		end

		if glitching and letter.shown then
			letter.ghostA.Text = label.Text
			letter.ghostB.Text = label.Text
			letter.ghostA.TextTransparency = 0.45
			letter.ghostB.TextTransparency = 0.45
			letter.ghostA.Position = label.Position + UDim2.fromOffset(math.random(1, 2), 0)
			letter.ghostB.Position = label.Position - UDim2.fromOffset(math.random(1, 2), 0)
		elseif ghostsVisible then
			letter.ghostA.TextTransparency = 1
			letter.ghostB.TextTransparency = 1
		end
	end
	ghostsVisible = glitching

	-- shine: rays spin, under-glow breathes, the shine band lights up letters it passes
	rays.Rotation = (-t * 40) % 360
	underGradient.Offset = Vector2.new(0, math.sin(t * 2) * 0.15)
	local shineX = shine.AbsolutePosition.X + shine.AbsoluteSize.X / 2
	for _, letter in ipairs(letters) do
		if letter.shown then
			local center = letter.slot.AbsolutePosition.X + letter.slot.AbsoluteSize.X / 2
			local glint = math.max(0, 1 - math.abs(center - shineX) / 28)
			if glint > 0 then
				letter.label.TextColor3 = letter.label.TextColor3:Lerp(GLINT_COLOR, glint * 0.85)
				letter.glow.Transparency = math.min(letter.glow.Transparency, 1 - glint * 0.7)
			end
		end
	end

	-- sparks
	for _, mote in ipairs(motes) do
		mote.age += step
		if mote.age < 0 then
			continue
		end
		if mote.age >= mote.life then
			mote.life = 1.5 + math.random() * 1.8
			mote.age = 0
			mote.x = TILE_WIDTH + 6 + math.random() * (BAR_WIDTH - TILE_WIDTH - 12)
			mote.y = BAR_HEIGHT - 3
			mote.vy = 6 + math.random() * 10
			mote.drift = (math.random() - 0.5) * 6
			mote.frame.Visible = true
		end
		mote.y -= mote.vy * step
		mote.x += mote.drift * step
		mote.frame.Position = UDim2.fromOffset(mote.x, mote.y)
		mote.frame.BackgroundTransparency = 0.45 + 0.55 * (mote.age / mote.life)
	end

	updateCoords()

	-- fps / ping sampling
	frames += 1
	sampleClock += dt
	if sampleClock >= SAMPLE_INTERVAL then
		targetFps = frames / sampleClock
		frames, sampleClock = 0, 0
		targetPing = readPingMs()
		table.remove(fpsHistory, 1)
		table.insert(fpsHistory, targetFps)
		if not hasSample then
			shownFps = targetFps
			hasSample = true
		end
		if stripReady then
			redrawGraph()
		end
	end

	if hasSample then
		shownFps += (targetFps - shownFps) * ease
		local fpsText = tostring(math.floor(shownFps + 0.5))
		if fpsValue.Text ~= fpsText then
			fpsValue.Text = fpsText
		end
		fpsValue.TextColor3 = fpsValue.TextColor3:Lerp(rate(targetFps, FPS_GOOD, FPS_OK, true), ease)
	end

	local currentPing = targetPing
	if currentPing then
		local smoothed = if shownPing then shownPing + (currentPing - shownPing) * ease else currentPing
		shownPing = smoothed
		local pingText = tostring(math.floor(smoothed + 0.5)) .. "ms"
		if pingValue.Text ~= pingText then
			pingValue.Text = pingText
		end
		pingValue.TextColor3 = pingValue.TextColor3:Lerp(rate(currentPing, PING_GOOD, PING_OK, false), ease)
	elseif pingValue.Text ~= "--" then
		pingValue.Text = "--"
		shownPing = nil
	end

	-- strip outline turns red while fps or ping is bad
	local struggling = (hasSample and targetFps < FPS_OK) or (currentPing ~= nil and currentPing > PING_OK)
	stripStroke.Color = stripStroke.Color:Lerp(if struggling then C.bad else C.edge, ease)
end))

-- ── crosshair (WmX), runs alongside the bar in its own function ───────
task.spawn(function()
--[[ Crosshair rgb made by WmX
Performance: O(1) Per-Frame Interpolation | Fluid 10,000 FPS Render Loop
To change the text under it, edit WatermarkText in CFG below.
]]

local Players, RunService, UserInputService, GuiService =
    game:GetService("Players"),
    game:GetService("RunService"),
    game:GetService("UserInputService"),
    game:GetService("GuiService")

local TargetGui = game:GetService("CoreGui") or
    (Players.LocalPlayer:WaitForChild("PlayerGui", 5) :: PlayerGui)

if TargetGui:FindFirstChild("SleepyStaticCenterCrosshair") then
    TargetGui["SleepyStaticCenterCrosshair"]:Destroy()
end

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name, ScreenGui.ResetOnSpawn, ScreenGui.IgnoreGuiInset,
    ScreenGui.DisplayOrder, ScreenGui.Parent =
    "SleepyStaticCenterCrosshair", false, true, 9999, TargetGui

local CenterContainer = Instance.new("Frame")
CenterContainer.Name, CenterContainer.Size, CenterContainer.Position,
    CenterContainer.BackgroundTransparency, CenterContainer.Parent =
    "Centro", UDim2.fromOffset(0, 0), UDim2.fromScale(1, 1), 1, ScreenGui

-- =======================================================================
-- CONFIG
-- =======================================================================
local CFG = {
    WatermarkText = "void.win", -- change this text to whatever you want
    Length = 22,
    Thick = 1,
    Gap = 12,
    RotSpd = 100,
    PulseSpd = 3.5,
    SizeRng = 10,
    RGBSpeed = 0.5,
    GlowMult = 5
}

local Transparencies = {0.66, 0.75, 0.84, 0.91, 0.97}

-- direction vectors for the four arms [X, Y]
local DIRECTIONS = {
    Vector2.new(0, -1),
    Vector2.new(0, 1),
    Vector2.new(-1, 0),
    Vector2.new(1, 0)
}

local Components, RNG = {}, Random.new()

for i, dir in ipairs(DIRECTIONS) do
    local isHoriz = dir.X ~= 0

    local Outline = Instance.new("Frame")
    Outline.Name = string.format("Borde_%d", i)
    Outline.BorderSizePixel, Outline.BackgroundColor3,
        Outline.BackgroundTransparency, Outline.AnchorPoint, Outline.ZIndex,
        Outline.Parent =
        0, Color3.fromRGB(0, 0, 0), 0.5, Vector2.new(0.5, 0.5), 10,
        CenterContainer

    local Line = Instance.new("Frame")
    Line.Name = string.format("Linea_%d", i)
    Line.BorderSizePixel, Line.AnchorPoint, Line.ZIndex, Line.Parent =
        0, Vector2.new(0.5, 0.5), 11, CenterContainer

    local Layers = table.create(#Transparencies)
    for step, trans in ipairs(Transparencies) do
        local Glow = Instance.new("Frame")
        Glow.Name = string.format("GlowLayer_%d_%d", i, step)
        Glow.BorderSizePixel, Glow.AnchorPoint, Glow.BackgroundTransparency,
            Glow.ZIndex, Glow.Parent =
            0, Vector2.new(0.5, 0.5), trans, step, CenterContainer

        local Corner = Instance.new("UICorner")
        Corner.CornerRadius = UDim.new(1, 0)
        Corner.Parent = Glow

        table.insert(Layers, Glow)
    end

    table.insert(Components, {
        Line = Line,
        Outline = Outline,
        Glows = Layers,
        Dir = dir,
        IsHorizontal = isHoriz
    })
end

-- text under the crosshair
local Watermark = Instance.new("TextLabel")
Watermark.Name = "VoidWatermark"
Watermark.Text = CFG.WatermarkText
Watermark.Font = Enum.Font.Arcade
Watermark.TextSize = 19
Watermark.Size = UDim2.fromOffset(150, 20)
Watermark.AnchorPoint = Vector2.new(0.5, 0)
Watermark.BackgroundTransparency = 1
Watermark.ZIndex = 12

local TextStroke = Instance.new("UIStroke")
TextStroke.Thickness = 1
TextStroke.Color = Color3.fromRGB(0, 0, 0)
TextStroke.Transparency = 0.4
TextStroke.Parent = Watermark

Watermark.Parent = ScreenGui

local TickCounter, ModoMenu, SmoothRot = 100, false, 0

UserInputService.InputBegan:Connect(function(input)
    if input.KeyCode == Enum.KeyCode.M or input.KeyCode == Enum.KeyCode.ButtonSelect then
        ModoMenu = not ModoMenu
    end
end)

local Connection: RBXScriptConnection
Connection = RunService.PreRender:Connect(function(dt)
    if not CenterContainer or not CenterContainer.Parent then
        Connection:Disconnect()
        return
    end

    TickCounter += dt

    CenterContainer.Position = UDim2.fromScale(0.5, 0.5)

    -- rotation and size pulse
    local Pulse = math.sin(TickCounter * CFG.PulseSpd)
    local DynamicLength = CFG.Length + (Pulse * CFG.SizeRng)

    SmoothRot = (SmoothRot + (CFG.RotSpd * (0.35 + ((Pulse + 1) * 0.5 * (1.75 - 0.35)))) * dt) % 360
    CenterContainer.Rotation = SmoothRot

    local ColorA = Color3.fromRGB(255, 0, 0)
    local ColorB = Color3.fromRGB(0, 0, 0)

    local colorAlpha = (math.sin(TickCounter * 2) + 1) * 0.5
    local CurrentColor = ColorA:Lerp(ColorB, colorAlpha)
    local ScatX, ScatY = RNG:NextNumber(-0.35, 0.35), RNG:NextNumber(-0.5, 0.5)

    for _, comp in ipairs(Components) do
        local centerOffset = CFG.Gap + (DynamicLength * 0.5)
        local posX, posY = comp.Dir.X * centerOffset, comp.Dir.Y * centerOffset
        local sizeW, sizeH = comp.IsHorizontal and DynamicLength or CFG.Thick,
            comp.IsHorizontal and CFG.Thick or DynamicLength

        comp.Line.Size, comp.Line.Position, comp.Line.BackgroundColor3 =
            UDim2.fromOffset(sizeW, sizeH),
            UDim2.fromOffset(posX, posY),
            CurrentColor

        comp.Outline.Size, comp.Outline.Position =
            UDim2.fromOffset(sizeW + (comp.IsHorizontal and 0 or 2),
                sizeH + (comp.IsHorizontal and 2 or 0)),
            UDim2.fromOffset(posX, posY)

        for step, glow in ipairs(comp.Glows) do
            local spread = step * CFG.GlowMult
            local gW = sizeW + (comp.IsHorizontal and (spread * 0.2) or spread) +
                (comp.IsHorizontal and ScatY or ScatX)
            local gH = sizeH + (comp.IsHorizontal and spread or (spread * 0.2)) +
                (comp.IsHorizontal and ScatX or ScatY)

            glow.Size = UDim2.fromOffset(gW, gH)
            glow.Position = UDim2.fromOffset(
                posX + (comp.IsHorizontal and (ScatY * 0.2) or ScatX),
                posY + (comp.IsHorizontal and ScatX or (ScatY * 0.2))
            )
            glow.BackgroundColor3 = CurrentColor
        end
    end

    Watermark.Text = CFG.WatermarkText

    local MaxLineLength = CFG.Length + CFG.SizeRng
    local FixedBottomOffset = CFG.Gap + MaxLineLength
    Watermark.Position = UDim2.new(0.5, 0, 0.5, FixedBottomOffset)
    Watermark.TextColor3 = CurrentColor
end)
end)

end, debug.traceback)

if not __irishOk then
	warn("[irish.lol] failed to load:\n" .. tostring(__irishErr))
	pcall(function()
		local errorGui = Instance.new("ScreenGui")
		errorGui.Name = "irish_lol_error"
		errorGui.ResetOnSpawn = false
		errorGui.DisplayOrder = 1000000
		local label = Instance.new("TextLabel")
		label.AnchorPoint = Vector2.new(0.5, 0)
		label.Position = UDim2.new(0.5, 0, 0, 10)
		label.Size = UDim2.new(0.9, 0, 0, 120)
		label.BackgroundColor3 = Color3.fromRGB(20, 0, 0)
		label.BackgroundTransparency = 0.15
		label.TextColor3 = Color3.fromRGB(255, 90, 90)
		label.Font = Enum.Font.Code
		label.TextSize = 12
		label.TextWrapped = true
		label.TextXAlignment = Enum.TextXAlignment.Left
		label.TextYAlignment = Enum.TextYAlignment.Top
		label.Text = "[irish.lol] failed to load (screenshot this):\n" .. tostring(__irishErr)
		label.Parent = errorGui
		local ok = pcall(function() errorGui.Parent = gethui() end)
		if not ok then
			ok = pcall(function() errorGui.Parent = game:GetService("CoreGui") end)
		end
		if not ok then
			errorGui.Parent = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
		end
		task.delay(20, function() errorGui:Destroy() end)
	end)
end
