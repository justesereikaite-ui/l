-- Performance menu: FPS unlock, render optimizations, draggable UI.
-- RightShift toggles visibility. "Unload" restores everything it changed.

local Players          = game:GetService("Players")
local RunService       = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Lighting         = game:GetService("Lighting")
local Workspace        = game:GetService("Workspace")

if getgenv and getgenv().__PerfMenu then getgenv().__PerfMenu.Unload() end

local LocalPlayer = Players.LocalPlayer
local Terrain     = Workspace:FindFirstChildOfClass("Terrain")

local connections = {}
local function bind(signal, fn)
	local c = signal:Connect(fn)
	table.insert(connections, c)
	return c
end

---------------------------------------------------------------------------
-- Property snapshot/restore: every change goes through set() so Unload and
-- toggle-off can put back exactly the original values.
---------------------------------------------------------------------------
local originals = setmetatable({}, { __mode = "k" })

local function set(inst, prop, value)
	local saved = originals[inst]
	if not saved then saved = {}; originals[inst] = saved end
	if saved[prop] == nil then
		local ok, cur = pcall(function() return inst[prop] end)
		if not ok then return end
		saved[prop] = cur
	end
	pcall(function() inst[prop] = value end)
end

local function restoreWhere(pred)
	for inst, props in pairs(originals) do
		if pred(inst) then
			for prop, value in pairs(props) do
				pcall(function() inst[prop] = value end)
			end
			originals[inst] = nil
		end
	end
end

---------------------------------------------------------------------------
-- Features
---------------------------------------------------------------------------
local state = {
	fpsCap      = 240,
	unlocked    = false,
	lighting    = false,
	parts       = false,
	effects     = false,
	render3d    = true,
}

local hasFpsCap = type(setfpscap) == "function"

local function applyFps()
	if not hasFpsCap then return end
	setfpscap(state.unlocked and (state.fpsCap == math.huge and 0 or state.fpsCap) or 60)  -- 0 = uncapped
end

local POST_FX = { BloomEffect = true, BlurEffect = true, ColorCorrectionEffect = true,
	DepthOfFieldEffect = true, SunRaysEffect = true, Atmosphere = false }

local function applyLighting(on)
	if on then
		set(Lighting, "GlobalShadows", false)
		set(Lighting, "FogEnd", 1e9)
		set(Lighting, "ShadowSoftness", 0)
		pcall(function() sethiddenproperty(Lighting, "Technology", Enum.Technology.Compatibility) end)
		for _, fx in ipairs(Lighting:GetChildren()) do
			if POST_FX[fx.ClassName] then set(fx, "Enabled", false) end
		end
		if Terrain then
			set(Terrain, "WaterWaveSize", 0)
			set(Terrain, "WaterWaveSpeed", 0)
			set(Terrain, "WaterReflectance", 0)
			set(Terrain, "WaterTransparency", 0)
			pcall(function() sethiddenproperty(Terrain, "Decoration", false) end)
		end
		pcall(function() settings().Rendering.QualityLevel = Enum.QualityLevel.Level01 end)
	else
		restoreWhere(function(i) return i == Lighting or i == Terrain or i.Parent == Lighting end)
		pcall(function() settings().Rendering.QualityLevel = Enum.QualityLevel.Automatic end)
	end
end

local function optimizePart(inst)
	if inst:IsA("BasePart") then
		set(inst, "CastShadow", false)
		if inst.Material ~= Enum.Material.SmoothPlastic and inst.Material ~= Enum.Material.Glass then
			set(inst, "Material", Enum.Material.SmoothPlastic)
		end
		set(inst, "Reflectance", 0)
	elseif inst:IsA("Decal") or inst:IsA("Texture") then
		set(inst, "Transparency", 1)
	end
end

local function optimizeEffect(inst)
	if inst:IsA("ParticleEmitter") or inst:IsA("Trail") or inst:IsA("Beam")
		or inst:IsA("Smoke") or inst:IsA("Fire") or inst:IsA("Sparkles") then
		set(inst, "Enabled", false)
	elseif inst:IsA("Explosion") then
		set(inst, "Visible", false)
	end
end

local function isOwnCharacter(inst)
	local char = LocalPlayer.Character
	return char ~= nil and inst:IsDescendantOf(char)
end

-- Spread the initial sweep across frames so big maps don't freeze the client.
local sweepToken = 0
local function sweep(fn)
	sweepToken += 1
	local token = sweepToken
	task.spawn(function()
		local list = Workspace:GetDescendants()
		for i, inst in ipairs(list) do
			if token ~= sweepToken then return end
			if not isOwnCharacter(inst) then fn(inst) end
			if i % 2000 == 0 then task.wait() end
		end
	end)
end

local function refreshSweep()
	if state.parts or state.effects then
		sweep(function(inst)
			if state.parts then optimizePart(inst) end
			if state.effects then optimizeEffect(inst) end
		end)
	end
end

bind(Workspace.DescendantAdded, function(inst)
	if isOwnCharacter(inst) then return end
	if state.parts then optimizePart(inst) end
	if state.effects then optimizeEffect(inst) end
end)

local PART_CLASS   = function(i) return i:IsA("BasePart") or i:IsA("Decal") or i:IsA("Texture") end
local EFFECT_CLASS = function(i)
	return i:IsA("ParticleEmitter") or i:IsA("Trail") or i:IsA("Beam") or i:IsA("Smoke")
		or i:IsA("Fire") or i:IsA("Sparkles") or i:IsA("Explosion")
end

local function setParts(on)
	state.parts = on
	if on then refreshSweep() else
		sweepToken += 1
		restoreWhere(function(i) return i.Parent ~= nil and PART_CLASS(i) end)
		refreshSweep()
	end
end

local function setEffects(on)
	state.effects = on
	if on then refreshSweep() else
		sweepToken += 1
		restoreWhere(function(i) return i.Parent ~= nil and EFFECT_CLASS(i) end)
		refreshSweep()
	end
end

local function setRender3d(on)
	state.render3d = on
	RunService:Set3dRenderingEnabled(on)
end

---------------------------------------------------------------------------
-- UI
---------------------------------------------------------------------------
local BG, PANEL, FG, DIM, ACCENT =
	Color3.fromRGB(8, 8, 10), Color3.fromRGB(20, 20, 24),
	Color3.fromRGB(240, 240, 240), Color3.fromRGB(130, 130, 140), Color3.fromRGB(255, 255, 255)

local function new(class, props, children)
	local i = Instance.new(class)
	for k, v in pairs(props) do i[k] = v end
	for _, c in ipairs(children or {}) do c.Parent = i end
	return i
end

local guiParent = (gethui and gethui()) or (pcall(function() return game:GetService("CoreGui").Name end)
	and game:GetService("CoreGui")) or LocalPlayer:WaitForChild("PlayerGui")

local gui = new("ScreenGui", { Name = "PerfMenu", ResetOnSpawn = false, IgnoreGuiInset = true,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling })
pcall(function() if syn and syn.protect_gui then syn.protect_gui(gui) end end)

local frame = new("Frame", {
	Size = UDim2.fromOffset(260, 0), AutomaticSize = Enum.AutomaticSize.Y,
	Position = UDim2.fromOffset(80, 120), BackgroundColor3 = BG, BorderSizePixel = 0, Parent = gui,
}, {
	new("UICorner", { CornerRadius = UDim.new(0, 8) }),
	new("UIStroke", { Color = Color3.fromRGB(60, 60, 66), Thickness = 1 }),
})

local header = new("Frame", { Size = UDim2.new(1, 0, 0, 34), BackgroundColor3 = PANEL,
	BorderSizePixel = 0, Parent = frame }, {
	new("UICorner", { CornerRadius = UDim.new(0, 8) }),
	new("TextLabel", { Size = UDim2.new(1, -90, 1, 0), Position = UDim2.fromOffset(12, 0),
		BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextSize = 14, TextColor3 = FG,
		TextXAlignment = Enum.TextXAlignment.Left, Text = "PERF" }),
})
local fpsLabel = new("TextLabel", { Size = UDim2.fromOffset(80, 34), Position = UDim2.new(1, -88, 0, 0),
	BackgroundTransparency = 1, Font = Enum.Font.GothamMedium, TextSize = 13, TextColor3 = DIM,
	TextXAlignment = Enum.TextXAlignment.Right, Text = "-- fps", Parent = header })

local body = new("Frame", { Size = UDim2.new(1, 0, 0, 0), Position = UDim2.fromOffset(0, 34),
	AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Parent = frame }, {
	new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }),
	new("UIPadding", { PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 10),
		PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) }),
})

local order = 0
local function row(text)
	order += 1
	return new("Frame", { Size = UDim2.new(1, 0, 0, 30), BackgroundColor3 = PANEL,
		BorderSizePixel = 0, LayoutOrder = order, Parent = body }, {
		new("UICorner", { CornerRadius = UDim.new(0, 6) }),
		new("TextLabel", { Size = UDim2.new(1, -70, 1, 0), Position = UDim2.fromOffset(10, 0),
			BackgroundTransparency = 1, Font = Enum.Font.Gotham, TextSize = 13, TextColor3 = FG,
			TextXAlignment = Enum.TextXAlignment.Left, Text = text, Name = "Label" }),
	})
end

local function toggle(text, initial, onChange, disabledReason)
	local r = row(text)
	local value = initial
	local btn = new("TextButton", { Size = UDim2.fromOffset(44, 20), Position = UDim2.new(1, -54, 0.5, -10),
		BorderSizePixel = 0, AutoButtonColor = false, Text = "", Parent = r },
		{ new("UICorner", { CornerRadius = UDim.new(1, 0) }) })
	local knob = new("Frame", { Size = UDim2.fromOffset(16, 16), BorderSizePixel = 0, Parent = btn },
		{ new("UICorner", { CornerRadius = UDim.new(1, 0) }) })
	local function paint()
		btn.BackgroundColor3 = value and ACCENT or Color3.fromRGB(50, 50, 56)
		knob.BackgroundColor3 = value and BG or DIM
		knob.Position = value and UDim2.fromOffset(26, 2) or UDim2.fromOffset(2, 2)
	end
	paint()
	if disabledReason then
		r.Label.Text = text .. "  (" .. disabledReason .. ")"
		r.Label.TextColor3 = DIM
		btn.Active = false
		return
	end
	bind(btn.MouseButton1Click, function()
		value = not value
		paint()
		onChange(value)
	end)
end

local function stepper(text, getter, setter, step, lo, hi)
	local r = row(text)
	local minus = new("TextButton", { Size = UDim2.fromOffset(20, 20), Position = UDim2.new(1, -98, 0.5, -10),
		BackgroundColor3 = Color3.fromRGB(40, 40, 46), BorderSizePixel = 0, Text = "-",
		TextColor3 = FG, Font = Enum.Font.GothamBold, TextSize = 14, Parent = r },
		{ new("UICorner", { CornerRadius = UDim.new(0, 4) }) })
	local val = new("TextLabel", { Size = UDim2.fromOffset(46, 20), Position = UDim2.new(1, -76, 0.5, -10),
		BackgroundTransparency = 1, TextColor3 = FG, Font = Enum.Font.GothamMedium, TextSize = 13, Parent = r })
	local plus = minus:Clone(); plus.Text = "+"; plus.Position = UDim2.new(1, -30, 0.5, -10); plus.Parent = r
	local function paint() val.Text = getter() == math.huge and "inf" or tostring(getter()) end
	paint()
	local function change(d)
		local v = getter()
		if v == math.huge then v = hi + step end
		v = v + d
		setter(v > hi and math.huge or math.clamp(v, lo, hi))
		paint()
	end
	bind(minus.MouseButton1Click, function() change(-step) end)
	bind(plus.MouseButton1Click, function() change(step) end)
end

local function button(text, onClick)
	order += 1
	local b = new("TextButton", { Size = UDim2.new(1, 0, 0, 28), BackgroundColor3 = Color3.fromRGB(40, 40, 46),
		BorderSizePixel = 0, Text = text, TextColor3 = FG, Font = Enum.Font.GothamMedium, TextSize = 13,
		LayoutOrder = order, Parent = body }, { new("UICorner", { CornerRadius = UDim.new(0, 6) }) })
	bind(b.MouseButton1Click, onClick)
end

toggle("Unlock FPS", false, function(v) state.unlocked = v; applyFps() end,
	not hasFpsCap and "no setfpscap" or nil)
if hasFpsCap then
	stepper("FPS cap", function() return state.fpsCap end, function(v)
		state.fpsCap = v
		applyFps()
	end, 30, 30, 360)
end
toggle("Low lighting / no fx", false, function(v) state.lighting = v; applyLighting(v) end)
toggle("Flat materials, no shadows", false, setParts)
toggle("Disable particles", false, setEffects)
toggle("3D rendering", true, setRender3d)

local Unload
button("Unload", function() Unload() end)

---------------------------------------------------------------------------
-- Dragging (mouse + touch), clamped to the viewport.
---------------------------------------------------------------------------
do
	local dragging, dragInput, startPos, startFrame
	bind(header.InputBegan, function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch then
			dragging, dragInput = true, input
			startPos, startFrame = input.Position, frame.AbsolutePosition
			local c; c = input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then dragging = false; c:Disconnect() end
			end)
		end
	end)
	bind(UserInputService.InputChanged, function(input)
		if not dragging then return end
		if input.UserInputType ~= Enum.UserInputType.MouseMovement and input ~= dragInput then return end
		local vp = Workspace.CurrentCamera and Workspace.CurrentCamera.ViewportSize or Vector2.new(1920, 1080)
		local delta = input.Position - startPos
		local size = frame.AbsoluteSize
		local x = math.clamp(startFrame.X + delta.X, 0, math.max(0, vp.X - size.X))
		local y = math.clamp(startFrame.Y + delta.Y, 0, math.max(0, vp.Y - size.Y))
		frame.Position = UDim2.fromOffset(x, y)
	end)
end

bind(UserInputService.InputBegan, function(input, processed)
	if not processed and input.KeyCode == Enum.KeyCode.RightShift then frame.Visible = not frame.Visible end
end)

-- FPS counter: averaged over 0.5 s, updates the label only twice a second.
do
	local frames, acc = 0, 0
	bind(RunService.RenderStepped, function(dt)
		frames += 1; acc += dt
		if acc >= 0.5 then
			fpsLabel.Text = string.format("%d fps", math.floor(frames / acc + 0.5))
			frames, acc = 0, 0
		end
	end)
end

gui.Parent = guiParent

---------------------------------------------------------------------------
Unload = function()
	sweepToken += 1
	for _, c in ipairs(connections) do c:Disconnect() end
	table.clear(connections)
	restoreWhere(function() return true end)
	pcall(function() settings().Rendering.QualityLevel = Enum.QualityLevel.Automatic end)
	RunService:Set3dRenderingEnabled(true)
	if hasFpsCap then setfpscap(60) end
	gui:Destroy()
	if getgenv then getgenv().__PerfMenu = nil end
end

if getgenv then getgenv().__PerfMenu = { Unload = Unload } end
