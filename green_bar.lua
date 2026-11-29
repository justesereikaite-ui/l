-- Luau, green_bar.lua, Roblox client, executor (Delta): dark green bar, top-center, shimmer + glow + drag + toggle
local Players = game:GetService("Players")
local CoreGui = game:GetService("CoreGui")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")

local CFG = {
	width = 420,
	height = 12,
	top_offset = 40,
	color = Color3.fromRGB(0, 100, 30),
	color_dark = Color3.fromRGB(0, 55, 18),
	color_light = Color3.fromRGB(40, 170, 70),
	stroke_color = Color3.fromRGB(0, 35, 12),
	glow_color = Color3.fromRGB(0, 140, 45),
	shimmer_speed = 0.6,
	pulse_speed = 1.5,
	toggle_key = Enum.KeyCode.RightShift,
	draggable = true,
}

local env = getgenv and getgenv() or _G
if env.GreenBar then
	pcall(env.GreenBar.destroy)
	env.GreenBar = nil
end

local connections = {}
local function connect(signal, fn)
	local c = signal:Connect(fn)
	table.insert(connections, c)
	return c
end

local function pick_parent()
	if gethui then
		local ok, hui = pcall(gethui)
		if ok and hui then return hui end
	end
	if pcall(function() return CoreGui.Name end) then return CoreGui end
	return Players.LocalPlayer:WaitForChild("PlayerGui")
end

local gui = Instance.new("ScreenGui")
gui.Name = "GreenBar"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 999999
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

local holder = Instance.new("Frame")
holder.Name = "Holder"
holder.AnchorPoint = Vector2.new(0.5, 0)
holder.Position = UDim2.new(0.5, 0, 0, CFG.top_offset - 20)
holder.Size = UDim2.fromOffset(CFG.width, CFG.height)
holder.BackgroundTransparency = 1
holder.Active = CFG.draggable
holder.Parent = gui

local glow = Instance.new("ImageLabel")
glow.Name = "Glow"
glow.AnchorPoint = Vector2.new(0.5, 0.5)
glow.Position = UDim2.fromScale(0.5, 0.5)
glow.Size = UDim2.new(1, 40, 1, 40)
glow.BackgroundTransparency = 1
glow.Image = "rbxassetid://5028857084"
glow.ImageColor3 = CFG.glow_color
glow.ImageTransparency = 1
glow.ScaleType = Enum.ScaleType.Slice
glow.SliceCenter = Rect.new(24, 24, 276, 276)
glow.ZIndex = 1
glow.Parent = holder

local bar = Instance.new("Frame")
bar.Name = "Bar"
bar.Size = UDim2.fromScale(1, 1)
bar.BackgroundColor3 = Color3.new(1, 1, 1)
bar.BackgroundTransparency = 1
bar.BorderSizePixel = 0
bar.ClipsDescendants = true
bar.ZIndex = 2
bar.Parent = holder

local base_gradient = Instance.new("UIGradient")
base_gradient.Rotation = 90
base_gradient.Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, CFG.color_light),
	ColorSequenceKeypoint.new(0.45, CFG.color),
	ColorSequenceKeypoint.new(1, CFG.color_dark),
})
base_gradient.Parent = bar

local stroke = Instance.new("UIStroke")
stroke.Color = CFG.stroke_color
stroke.Thickness = 1
stroke.Transparency = 1
stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
stroke.Parent = bar

local shimmer = Instance.new("Frame")
shimmer.Name = "Shimmer"
shimmer.Size = UDim2.fromScale(1, 1)
shimmer.BackgroundColor3 = Color3.new(1, 1, 1)
shimmer.BackgroundTransparency = 1
shimmer.BorderSizePixel = 0
shimmer.ZIndex = 3
shimmer.Parent = bar

local shimmer_gradient = Instance.new("UIGradient")
shimmer_gradient.Transparency = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 1),
	NumberSequenceKeypoint.new(0.4, 1),
	NumberSequenceKeypoint.new(0.5, 0.75),
	NumberSequenceKeypoint.new(0.6, 1),
	NumberSequenceKeypoint.new(1, 1),
})
shimmer_gradient.Offset = Vector2.new(-1, 0)
shimmer_gradient.Parent = shimmer

local highlight = Instance.new("Frame")
highlight.Name = "TopLine"
highlight.Size = UDim2.new(1, 0, 0, 1)
highlight.BackgroundColor3 = CFG.color_light
highlight.BackgroundTransparency = 1
highlight.BorderSizePixel = 0
highlight.ZIndex = 4
highlight.Parent = bar

gui.Parent = pick_parent()

local intro = TweenInfo.new(0.5, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
TweenService:Create(holder, intro, { Position = UDim2.new(0.5, 0, 0, CFG.top_offset) }):Play()
TweenService:Create(bar, intro, { BackgroundTransparency = 0 }):Play()
TweenService:Create(stroke, intro, { Transparency = 0 }):Play()
TweenService:Create(highlight, intro, { BackgroundTransparency = 0.6 }):Play()

local visible = true
local t = 0
connect(RunService.RenderStepped, function(dt)
	t += dt
	local phase = (t * CFG.shimmer_speed) % 1.6
	shimmer_gradient.Offset = Vector2.new(phase * 2 - 1.6, 0)
	if visible then
		local pulse = (math.sin(t * CFG.pulse_speed * math.pi) + 1) * 0.5
		glow.ImageTransparency = 0.55 + pulse * 0.3
	end
end)

local function set_visible(state)
	visible = state
	local info = TweenInfo.new(0.25, Enum.EasingStyle.Quad)
	TweenService:Create(bar, info, { BackgroundTransparency = state and 0 or 1 }):Play()
	TweenService:Create(stroke, info, { Transparency = state and 0 or 1 }):Play()
	TweenService:Create(highlight, info, { BackgroundTransparency = state and 0.6 or 1 }):Play()
	shimmer.Visible = state
	if not state then
		TweenService:Create(glow, info, { ImageTransparency = 1 }):Play()
	end
end

connect(UserInputService.InputBegan, function(input, processed)
	if processed then return end
	if input.KeyCode == CFG.toggle_key then
		set_visible(not visible)
	end
end)

if CFG.draggable then
	local dragging, drag_input, drag_start, start_pos
	connect(holder.InputBegan, function(input)
		local kind = input.UserInputType
		if kind == Enum.UserInputType.MouseButton1 or kind == Enum.UserInputType.Touch then
			dragging = true
			drag_start = input.Position
			start_pos = holder.Position
			local ended
			ended = input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then
					dragging = false
					ended:Disconnect()
				end
			end)
		end
	end)
	connect(holder.InputChanged, function(input)
		local kind = input.UserInputType
		if kind == Enum.UserInputType.MouseMovement or kind == Enum.UserInputType.Touch then
			drag_input = input
		end
	end)
	connect(UserInputService.InputChanged, function(input)
		if dragging and input == drag_input then
			local delta = input.Position - drag_start
			holder.Position = UDim2.new(
				start_pos.X.Scale, start_pos.X.Offset + delta.X,
				start_pos.Y.Scale, start_pos.Y.Offset + delta.Y
			)
		end
	end)
end

local function destroy()
	for _, c in ipairs(connections) do
		pcall(function() c:Disconnect() end)
	end
	table.clear(connections)
	pcall(function() gui:Destroy() end)
end

env.GreenBar = {
	gui = gui,
	destroy = destroy,
	set_visible = set_visible,
}
