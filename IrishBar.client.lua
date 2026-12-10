-- irish.lol top bar: dark green bar at top-center, spinning clover, hovering title, FPS + ping on the right.
-- Put in StarterPlayer > StarterPlayerScripts (LocalScript), or run from an executor.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Stats = game:GetService("Stats")

-- Decal 135944190617047 "four-leaf-clover-emoji" (transparent PNG, found via toolbox search).
-- rbxthumb renders a decal asset directly, so no decal->image id conversion is needed.
local CLOVER_IMAGE = "rbxthumb://type=Asset&id=135944190617047&w=150&h=150"

local BAR_WIDTH, BAR_HEIGHT = 420, 34
local GREEN = Color3.fromRGB(60, 220, 90)

local player = Players.LocalPlayer
local parent = (gethui and gethui()) or player:WaitForChild("PlayerGui")

local old = parent:FindFirstChild("IrishBar")
if old then old:Destroy() end

local gui = Instance.new("ScreenGui")
gui.Name = "IrishBar"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 999
gui.Parent = parent

local bar = Instance.new("Frame")
bar.AnchorPoint = Vector2.new(0.5, 0)
bar.Position = UDim2.new(0.5, 0, 0, 8)
bar.Size = UDim2.fromOffset(BAR_WIDTH, BAR_HEIGHT)
bar.BackgroundColor3 = Color3.fromRGB(12, 48, 22)
bar.BackgroundTransparency = 0.05
bar.BorderSizePixel = 0
bar.Parent = gui
Instance.new("UICorner", bar).CornerRadius = UDim.new(0, 8)

local stroke = Instance.new("UIStroke", bar)
stroke.Color = Color3.fromRGB(30, 120, 50)
stroke.Thickness = 1.5

local gradient = Instance.new("UIGradient", bar)
gradient.Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(170, 170, 170))
gradient.Rotation = 90

local clover = Instance.new("ImageLabel")
clover.AnchorPoint = Vector2.new(0, 0.5)
clover.Position = UDim2.new(0, 8, 0.5, 0)
clover.Size = UDim2.fromOffset(24, 24)
clover.BackgroundTransparency = 1
clover.Image = CLOVER_IMAGE
clover.Parent = bar

local title = Instance.new("TextLabel")
title.AnchorPoint = Vector2.new(0, 0.5)
title.Position = UDim2.new(0, 40, 0.5, 0)
title.Size = UDim2.fromOffset(120, 24)
title.BackgroundTransparency = 1
title.Font = Enum.Font.GothamBold
title.Text = "irish.lol"
title.TextColor3 = GREEN
title.TextSize = 18
title.TextXAlignment = Enum.TextXAlignment.Left
title.Parent = bar

local titleStroke = Instance.new("UIStroke", title)
titleStroke.Color = Color3.fromRGB(0, 60, 15)
titleStroke.Thickness = 1

local stats = Instance.new("TextLabel")
stats.AnchorPoint = Vector2.new(1, 0.5)
stats.Position = UDim2.new(1, -10, 0.5, 0)
stats.Size = UDim2.fromOffset(180, 24)
stats.BackgroundTransparency = 1
stats.Font = Enum.Font.GothamMedium
stats.RichText = true
stats.Text = "FPS -- | Ping --"
stats.TextColor3 = Color3.fromRGB(220, 255, 225)
stats.TextSize = 14
stats.TextXAlignment = Enum.TextXAlignment.Right
stats.Parent = bar

local function readPingMs()
	local ok, ms = pcall(function()
		return Stats.Network.ServerStatsItem["Data Ping"]:GetValue()
	end)
	if ok and typeof(ms) == "number" and ms == ms then return ms end
	local ok2, sec = pcall(function() return player:GetNetworkPing() end)
	if ok2 and typeof(sec) == "number" then return sec * 1000 end
	return nil
end

local frames, accum, clock = 0, 0, 0
local conn
conn = RunService.RenderStepped:Connect(function(dt)
	if not gui.Parent then conn:Disconnect() return end
	clock += dt

	clover.Rotation = (clover.Rotation + 180 * dt) % 360
	title.Position = UDim2.new(0, 40, 0.5, math.sin(clock * 3) * 3)
	title.TextTransparency = 0.1 + 0.1 * math.sin(clock * 3)

	frames += 1
	accum += dt
	if accum >= 0.5 then
		local fps = math.floor(frames / accum + 0.5)
		local ping = readPingMs()
		local pingText = ping and string.format("%d ms", math.floor(ping + 0.5)) or "--"
		stats.Text = string.format('FPS <font color="#4CFF7A">%d</font>  |  Ping <font color="#4CFF7A">%s</font>', fps, pingText)
		frames, accum = 0, 0
	end
end)
