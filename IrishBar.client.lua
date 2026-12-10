--[[ irish.lol bar - voxel edition (executor)
     RightShift  = hide/show
     Drag the bar to move it (snaps to a 2px grid)
]]

local cloneref = cloneref or function(o) return o end
local Players = cloneref(game:GetService("Players"))
local RunService = cloneref(game:GetService("RunService"))
local Stats = cloneref(game:GetService("Stats"))
local UIS = cloneref(game:GetService("UserInputService"))
local CoreGui = cloneref(game:GetService("CoreGui"))

local CFG = {
	Px = 2,                         -- voxel size in pixels; everything snaps to it
	Width = 440, Height = 36,
	ToggleKey = Enum.KeyCode.RightShift,
	Font = Enum.Font.Arcade,
	SpinSpeed = 2.4,                -- clover Y-axis turns, radians per second
}

local C = {
	Face    = Color3.fromRGB(16, 58, 26),
	Top     = Color3.fromRGB(38, 110, 52),   -- lit top edge
	Left    = Color3.fromRGB(28, 88, 42),
	Bottom  = Color3.fromRGB(6, 26, 11),     -- shaded bottom edge
	Right   = Color3.fromRGB(9, 36, 15),
	Depth   = Color3.fromRGB(3, 14, 6),      -- block extrusion
	Outline = Color3.fromRGB(0, 0, 0),
	Text    = Color3.fromRGB(90, 255, 120),
	Good    = Color3.fromRGB(90, 255, 120),
	Mid     = Color3.fromRGB(255, 214, 60),
	Bad     = Color3.fromRGB(255, 70, 70),
}

local lp = Players.LocalPlayer

local function guiParent()
	if gethui then return gethui() end
	local ok = pcall(function() return CoreGui.Name end)
	if ok then return CoreGui end
	return lp:WaitForChild("PlayerGui")
end

local root = guiParent()
local prev = root:FindFirstChild("IrishBar")
if prev then prev:Destroy() end
if getgenv and getgenv().IrishBarConns then
	for _, c in ipairs(getgenv().IrishBarConns) do pcall(function() c:Disconnect() end) end
end
local conns = {}
if getgenv then getgenv().IrishBarConns = conns end

local function new(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props) do o[k] = v end
	o.Parent = parent
	return o
end

local function block(parent, x, y, w, h, color, z)
	return new("Frame", {
		Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h),
		BackgroundColor3 = color, BorderSizePixel = 0, ZIndex = z or 1,
	}, parent)
end

local gui = new("ScreenGui", {
	Name = "IrishBar", ResetOnSpawn = false, IgnoreGuiInset = true,
	DisplayOrder = 1e4, ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, nil)
if syn and syn.protect_gui then pcall(syn.protect_gui, gui) end
gui.Parent = root

local P, W, H = CFG.Px, CFG.Width, CFG.Height
local D = P * 2 -- extrusion depth

-- holder includes extrusion so the block reads as a 3D voxel slab
local holder = new("Frame", {
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 10),
	Size = UDim2.fromOffset(W + D + P * 2, H + D + P * 2),
	BackgroundTransparency = 1, Active = true,
}, gui)

-- black pixel outline + extrusion (down-right)
block(holder, D, D, W + P * 2, H + P * 2, C.Outline, 1)
block(holder, D + P, D + P, W, H, C.Depth, 2)
block(holder, 0, 0, W + P * 2, H + P * 2, C.Outline, 3)

local bar = block(holder, P, P, W, H, C.Face, 4)
-- bevels: lit top/left, shaded bottom/right
block(bar, 0, 0, W, P, C.Top, 5)
block(bar, 0, 0, P, H, C.Left, 5)
block(bar, 0, H - P, W, P, C.Bottom, 5)
block(bar, W - P, 0, P, H, C.Right, 5)
-- dither row under the top bevel for texture
for x = P * 2, W - P * 3, P * 4 do block(bar, x, P, P, P, C.Left, 5) end
for x = P * 4, W - P * 3, P * 8 do block(bar, x, H - P * 2, P, P, C.Right, 5) end

-- moving shine (a voxel column that sweeps across)
local shine = block(bar, -P * 6, P, P * 3, H - P * 2, Color3.new(1, 1, 1), 6)
shine.BackgroundTransparency = 0.88
bar.ClipsDescendants = true

---------------------------------------------------------------- pixel clover
-- 11x11 grid; '#' leaf, 'h' highlight, 'd' leaf shade, 's' stem
local CLOVER = {
	"..##...##..",
	".#hh#.#hh#.",
	".#h##.##d#.",
	"..#d#.#d#..",
	"...#.#.#...",
	".##.#s#.##.",
	"#hh#.s.#hd#",
	"#h#d#s#d#d#",
	".##d.s.##..",
	".....s.....",
	"....s......",
}
local LEAF = { ["#"] = Color3.fromRGB(40, 190, 70), h = Color3.fromRGB(130, 255, 140),
	d = Color3.fromRGB(20, 120, 45), s = Color3.fromRGB(60, 150, 50) }
local BACK = { ["#"] = Color3.fromRGB(20, 110, 40), h = Color3.fromRGB(60, 170, 80),
	d = Color3.fromRGB(12, 70, 28), s = Color3.fromRGB(35, 90, 30) }

local G = #CLOVER
local cloverSize = G * P
local cloverSlot = new("Frame", {
	Position = UDim2.fromOffset(P * 5, math.floor((H - cloverSize) / 2 / P) * P),
	Size = UDim2.fromOffset(cloverSize, cloverSize),
	BackgroundTransparency = 1, ZIndex = 7,
}, bar)
local cloverShadow = new("Frame", {
	AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, P, 0, P),
	Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 7,
}, cloverSlot)
local cloverFace = new("Frame", {
	AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0),
	Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 8,
}, cloverSlot)

local pixels = {}
for y, row in ipairs(CLOVER) do
	for x = 1, G do
		local ch = row:sub(x, x)
		if ch ~= "." then
			local pos = UDim2.fromScale((x - 1) / G, (y - 1) / G)
			local size = UDim2.fromScale(1 / G, 1 / G)
			new("Frame", { Position = pos, Size = size, BorderSizePixel = 0,
				BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.45, ZIndex = 7 }, cloverShadow)
			local px = new("Frame", { Position = pos, Size = size, BorderSizePixel = 0,
				BackgroundColor3 = LEAF[ch], ZIndex = 8 }, cloverFace)
			pixels[#pixels + 1] = { f = px, ch = ch }
		end
	end
end

---------------------------------------------------------------- text
local function pixelText(text, x, color, size, align, width)
	local holderT = new("Frame", {
		Position = UDim2.fromOffset(x, 0), Size = UDim2.fromOffset(width, H),
		BackgroundTransparency = 1, ZIndex = 9,
	}, bar)
	local shadow = new("TextLabel", {
		Position = UDim2.fromOffset(P, P), Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1, Font = CFG.Font, Text = text, RichText = true,
		TextSize = size, TextColor3 = C.Depth, TextXAlignment = align, ZIndex = 9,
	}, holderT)
	local main = new("TextLabel", {
		Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Font = CFG.Font,
		Text = text, RichText = true, TextSize = size, TextColor3 = color,
		TextStrokeTransparency = 0, TextStrokeColor3 = C.Outline,
		TextXAlignment = align, ZIndex = 10,
	}, holderT)
	return holderT, main, shadow
end

local titleX = P * 5 + cloverSize + P * 4
local titleHolder, title = pixelText("irish.lol", titleX, C.Text, 22, Enum.TextXAlignment.Left, 150)
local _, statsMain, statsShadow = pixelText("FPS --  PING --", W - P * 6 - 220, Color3.fromRGB(200, 240, 205), 16,
	Enum.TextXAlignment.Right, 220)

-- separator voxels between title and stats
for y = P * 3, H - P * 5, P * 4 do block(bar, W - P * 6 - 232, y, P, P * 2, C.Left, 6) end

---------------------------------------------------------------- stats
local function pingMs()
	local ok, v = pcall(function() return Stats.Network.ServerStatsItem["Data Ping"]:GetValue() end)
	if ok and type(v) == "number" and v == v and v >= 0 and v < 1e5 then return v end
	ok, v = pcall(function() return lp:GetNetworkPing() * 1000 end)
	if ok and type(v) == "number" and v == v then return v end
	return nil
end

local function hex(c)
	return string.format("#%02X%02X%02X", c.R * 255, c.G * 255, c.B * 255)
end
local function grade(v, good, mid, invert)
	if invert then
		return v <= good and C.Good or v <= mid and C.Mid or C.Bad
	end
	return v >= good and C.Good or v >= mid and C.Mid or C.Bad
end

---------------------------------------------------------------- drag (grid-snapped)
local dragging, dragStart, startPos
conns[#conns + 1] = holder.InputBegan:Connect(function(i)
	if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
		dragging, dragStart, startPos = true, i.Position, holder.Position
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
		local snap = function(n) return math.floor(n / P + 0.5) * P end
		holder.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + snap(d.X),
			startPos.Y.Scale, startPos.Y.Offset + snap(d.Y))
	end
end)

conns[#conns + 1] = UIS.InputBegan:Connect(function(i, gp)
	if not gp and i.KeyCode == CFG.ToggleKey then gui.Enabled = not gui.Enabled end
end)

---------------------------------------------------------------- render loop
local frames, acc, t, backSide = 0, 0, 0, false
local introY = -60
holder.Position = UDim2.new(0.5, 0, 0, introY)

conns[#conns + 1] = RunService.RenderStepped:Connect(function(dt)
	if not gui.Parent then
		for _, c in ipairs(conns) do c:Disconnect() end
		return
	end
	t += dt

	-- intro drop, stepped in voxel units
	if introY < 10 and not dragging then
		introY = math.min(10, introY + dt * 180)
		holder.Position = UDim2.new(0.5, 0, 0, math.floor(introY / P) * P)
	end

	-- clover: Minecraft-style item spin around Y, width quantised to voxel steps
	local a = t * CFG.SpinSpeed
	local c = math.cos(a)
	local w = math.max(P, math.floor(math.abs(c) * cloverSize / P + 0.5) * P)
	cloverFace.Size = UDim2.new(0, w, 1, 0)
	cloverShadow.Size = UDim2.new(0, w, 1, 0)
	local back = c < 0
	if back ~= backSide then
		backSide = back
		local pal = back and BACK or LEAF
		for _, p in ipairs(pixels) do p.f.BackgroundColor3 = pal[p.ch] end
	end
	-- the clover bobs a voxel too
	cloverSlot.Position = UDim2.fromOffset(P * 5,
		math.floor((H - cloverSize) / 2 / P) * P + math.floor(math.sin(t * 2) * 1.5 + 0.5) * P)

	-- hovering title: whole-voxel steps + pulsing green
	titleHolder.Position = UDim2.fromOffset(titleX, math.floor(math.sin(t * 3) * 2 + 0.5) * P)
	local pulse = (math.sin(t * 4) + 1) / 2
	title.TextColor3 = C.Text:Lerp(Color3.fromRGB(190, 255, 200), pulse * 0.5)

	-- shine sweep every ~3s
	local sx = ((t * 260) % (W * 1.6)) - P * 6
	shine.Position = UDim2.fromOffset(math.floor(sx / P) * P, P)

	frames += 1
	acc += dt
	if acc >= 0.5 then
		local fps = math.floor(frames / acc + 0.5)
		local ping = pingMs()
		local pingStr = ping and tostring(math.floor(ping + 0.5)) or "--"
		local pc = ping and grade(ping, 80, 160, true) or C.Mid
		local txt = string.format('FPS <font color="%s">%d</font>  PING <font color="%s">%s</font>',
			hex(grade(fps, 55, 30)), fps, hex(pc), pingStr)
		statsMain.Text = txt
		statsShadow.Text = txt:gsub("<[^>]+>", "")
		frames, acc = 0, 0
	end
end)
