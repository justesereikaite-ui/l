-- ANTWARE button (executor script)
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local parentGui = (gethui and gethui())
	or (pcall(function() return game:GetService("CoreGui").Name end) and game:GetService("CoreGui"))
	or Players.LocalPlayer:WaitForChild("PlayerGui")

local old = parentGui:FindFirstChild("AntwareGui")
if old then old:Destroy() end

local gui = Instance.new("ScreenGui")
gui.Name = "AntwareGui"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = parentGui

local BLUE = Color3.fromRGB(59, 79, 255)
local SIZE = 150

local btn = Instance.new("TextButton")
btn.Name = "Antware"
btn.AnchorPoint = Vector2.new(0, 0.5)
btn.Position = UDim2.new(0, 24, 0.5, 0)
btn.Size = UDim2.fromOffset(SIZE, SIZE)
btn.BackgroundColor3 = Color3.fromRGB(5, 5, 12)
btn.AutoButtonColor = false
btn.Text = "ANTWARE"
btn.Font = Enum.Font.Creepster
btn.TextScaled = true
btn.TextColor3 = BLUE
btn.Parent = gui

Instance.new("UICorner", btn).CornerRadius = UDim.new(1, 0) -- full circle

local pad = Instance.new("UIPadding", btn)
for _, p in ipairs({"PaddingLeft", "PaddingRight", "PaddingTop", "PaddingBottom"}) do
	pad[p] = UDim.new(0, 20)
end

local stroke = Instance.new("UIStroke")
stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
stroke.Color = BLUE
stroke.Thickness = 3
stroke.Parent = btn

local scale = Instance.new("UIScale", btn)

local function tween(obj, t, props, style)
	local tw = TweenService:Create(obj, TweenInfo.new(t, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out), props)
	tw:Play()
	return tw
end

-- idle glow pulse
task.spawn(function()
	while btn.Parent do
		tween(stroke, 1, {Thickness = 5, Transparency = 0.2}, Enum.EasingStyle.Sine).Completed:Wait()
		tween(stroke, 1, {Thickness = 3, Transparency = 0}, Enum.EasingStyle.Sine).Completed:Wait()
	end
end)

-- idle flicker
task.spawn(function()
	while btn.Parent do
		task.wait(math.random(25, 50) / 10)
		btn.TextTransparency = 0.5; task.wait(0.05)
		btn.TextTransparency = 0;   task.wait(0.08)
		btn.TextTransparency = 0.3; task.wait(0.05)
		btn.TextTransparency = 0
	end
end)

btn.MouseEnter:Connect(function()
	tween(scale, 0.15, {Scale = 1.08})
	tween(btn, 0.15, {TextColor3 = Color3.fromRGB(110, 125, 255), BackgroundColor3 = Color3.fromRGB(12, 12, 30)})
end)

btn.MouseLeave:Connect(function()
	tween(scale, 0.15, {Scale = 1})
	tween(btn, 0.15, {TextColor3 = BLUE, BackgroundColor3 = Color3.fromRGB(5, 5, 12)})
end)

local function ripple()
	local r = Instance.new("Frame")
	r.AnchorPoint = Vector2.new(0.5, 0.5)
	r.Position = btn.Position + UDim2.fromOffset(SIZE / 2, 0)
	r.Size = UDim2.fromOffset(SIZE, SIZE)
	r.BackgroundTransparency = 1
	r.ZIndex = btn.ZIndex - 1
	r.Parent = gui
	Instance.new("UICorner", r).CornerRadius = UDim.new(1, 0)
	local s = Instance.new("UIStroke", r)
	s.Color = BLUE
	s.Thickness = 3
	tween(r, 0.5, {Size = UDim2.fromOffset(SIZE * 1.8, SIZE * 1.8)})
	tween(s, 0.5, {Transparency = 1}).Completed:Connect(function() r:Destroy() end)
end

btn.MouseButton1Down:Connect(function()
	tween(scale, 0.08, {Scale = 0.88})
	tween(btn, 0.08, {TextColor3 = Color3.fromRGB(190, 200, 255)})
end)

btn.MouseButton1Up:Connect(function()
	tween(scale, 0.25, {Scale = 1.08}, Enum.EasingStyle.Back)
	tween(btn, 0.2, {TextColor3 = Color3.fromRGB(110, 125, 255)})
end)

btn.Activated:Connect(function()
	ripple()
	-- your action here
end)
