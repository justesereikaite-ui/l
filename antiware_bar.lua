-- Antiware bar: top status bar (FPS + ping), auto-optimize on load, FPS unlock.
-- Roblox executor script (client side). RightShift hides/shows the bar.

if getgenv then
	if getgenv().__ANTIWARE_LOADED then return end
	getgenv().__ANTIWARE_LOADED = true
end

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Lighting = game:GetService("Lighting")
local Stats = game:GetService("Stats")

if not game:IsLoaded() then game.Loaded:Wait() end

-- ====== settings ======
local CFG = {
	AutoOptimize = true,
	UnlockFPS = true,
	FpsCap = 9999,          -- 0 also works on most executors; a big number is safer
	ToggleKey = Enum.KeyCode.RightShift,
	BarColor = Color3.fromRGB(38, 38, 40),      -- dark grey
	TextColor = Color3.fromRGB(235, 235, 232),  -- dark white
	MutedColor = Color3.fromRGB(150, 150, 152),
}

-- ====== FPS unlock ======
local function unlockFps()
	local setter = (getgenv and (getgenv().setfpscap or getgenv().set_fps_cap))
		or setfpscap or set_fps_cap
		or (syn and syn.set_fps_cap)
	if not setter then return false end
	return pcall(setter, CFG.FpsCap)
end

-- ====== optimize ======
local FX_DISABLE = {
	ParticleEmitter = true, Trail = true, Smoke = true, Fire = true,
	Sparkles = true, Beam = true,
}
local POST_DISABLE = {
	BlurEffect = true, SunRaysEffect = true, BloomEffect = true,
	DepthOfFieldEffect = true, ColorCorrectionEffect = false,
}

local function optimizeInstance(obj)
	if obj:IsA("BasePart") then
		obj.CastShadow = false
		obj.Reflectance = 0
		if not obj:IsA("Terrain") and obj.Material ~= Enum.Material.Plastic then
			obj.Material = Enum.Material.SmoothPlastic
		end
	elseif FX_DISABLE[obj.ClassName] then
		obj.Enabled = false
	elseif POST_DISABLE[obj.ClassName] then
		obj.Enabled = false
	elseif obj:IsA("Atmosphere") then
		obj.Density = 0
		obj.Haze = 0
	end
end

local function optimizeGame()
	pcall(function() settings().Rendering.QualityLevel = Enum.QualityLevel.Level01 end)
	pcall(function() settings().Rendering.MeshPartDetailLevel = Enum.MeshPartDetailLevel.Level01 end)

	pcall(function()
		Lighting.GlobalShadows = false
		Lighting.FogEnd = 9e9
		Lighting.FogStart = 9e9
	end)
	pcall(function()
		local t = workspace:FindFirstChildOfClass("Terrain")
		if t then
			t.WaterWaveSize = 0
			t.WaterWaveSpeed = 0
			t.WaterReflectance = 0
			t.WaterTransparency = 1
			t.Decoration = false
		end
	end)

	for _, child in ipairs(Lighting:GetChildren()) do
		pcall(optimizeInstance, child)
	end

	-- workspace pass, yielding so the game doesn't freeze on big maps
	task.spawn(function()
		local n = 0
		for _, obj in ipairs(workspace:GetDescendants()) do
			pcall(optimizeInstance, obj)
			n += 1
			if n % 400 == 0 then task.wait() end
		end
	end)

	-- keep new stuff optimized
	workspace.DescendantAdded:Connect(function(obj)
		pcall(optimizeInstance, obj)
	end)
end

-- ====== UI ======
local function getGuiParent()
	if gethui then
		local ok, h = pcall(gethui)
		if ok and h then return h end
	end
	local ok, core = pcall(function() return game:GetService("CoreGui") end)
	if ok and core then return core end
	return Players.LocalPlayer:WaitForChild("PlayerGui")
end

local gui = Instance.new("ScreenGui")
gui.Name = "AntiwareBar"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
if syn and syn.protect_gui then pcall(syn.protect_gui, gui) end
gui.Parent = getGuiParent()

local bar = Instance.new("Frame")
bar.Name = "Bar"
bar.AnchorPoint = Vector2.new(0.5, 0)
bar.Position = UDim2.new(0.5, 0, 0, 6)
bar.Size = UDim2.new(0.6, 0, 0, 30)
bar.BackgroundColor3 = CFG.BarColor
bar.BackgroundTransparency = 0.08
bar.BorderSizePixel = 0
bar.Parent = gui

local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 8)
corner.Parent = bar

local stroke = Instance.new("UIStroke")
stroke.Color = Color3.fromRGB(70, 70, 74)
stroke.Thickness = 1
stroke.Parent = bar

local function makeLabel(name, text, anchorX, posX, size, color, bold)
	local l = Instance.new("TextLabel")
	l.Name = name
	l.BackgroundTransparency = 1
	l.AnchorPoint = Vector2.new(anchorX, 0.5)
	l.Position = UDim2.new(posX, anchorX == 0 and 14 or (anchorX == 1 and -14 or 0), 0.5, 0)
	l.Size = size
	l.Font = bold and Enum.Font.GothamBold or Enum.Font.Gotham
	l.TextSize = 14
	l.TextColor3 = color
	l.TextXAlignment = anchorX == 0 and Enum.TextXAlignment.Left
		or (anchorX == 1 and Enum.TextXAlignment.Right or Enum.TextXAlignment.Center)
	l.Text = text
	l.Parent = bar
	return l
end

makeLabel("Title", "Antiware", 0, 0, UDim2.new(0.3, 0, 1, 0), CFG.TextColor, true)
local fpsLabel = makeLabel("Fps", "FPS: --", 0.5, 0.5, UDim2.new(0.3, 0, 1, 0), CFG.TextColor, false)
local pingLabel = makeLabel("Ping", "Ping: -- ms", 1, 1, UDim2.new(0.3, 0, 1, 0), CFG.TextColor, false)

-- ====== stats ======
local function getPing()
	local ok, v = pcall(function()
		return Stats.Network.ServerStatsItem["Data Ping"]:GetValue()
	end)
	if ok and type(v) == "number" then return v end
	return nil
end

local frames, acc = 0, 0
RunService.RenderStepped:Connect(function(dt)
	frames += 1
	acc += dt
	if acc >= 0.5 then
		local fps = math.floor(frames / acc + 0.5)
		frames, acc = 0, 0
		fpsLabel.Text = "FPS: " .. fps
		local ping = getPing()
		pingLabel.Text = ping and ("Ping: " .. math.floor(ping + 0.5) .. " ms") or "Ping: -- ms"
	end
end)

UserInputService.InputBegan:Connect(function(input, processed)
	if processed then return end
	if input.KeyCode == CFG.ToggleKey then
		bar.Visible = not bar.Visible
	end
end)

-- ====== run on load ======
if CFG.UnlockFPS then
	if not unlockFps() then
		warn("[Antiware] setfpscap not found in this executor; FPS not unlocked.")
	end
end
if CFG.AutoOptimize then
	optimizeGame()
end
