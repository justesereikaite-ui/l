-- Executor script. Downloads the image from GitHub and loads it as a custom asset.
-- Needs: game:HttpGet, writefile, getcustomasset (or getsynasset).
local URL = "https://raw.githubusercontent.com/justesereikaite-ui/l/claude/admiring-turing-2jljxv/assets/button_image.png"
local FILE = "hair_button.png"
local SOUND_URL = "https://raw.githubusercontent.com/justesereikaite-ui/l/claude/admiring-turing-2jljxv/assets/click.mp3"
local SOUND_FILE = "hair_button_click.mp3"

local parent = (gethui and gethui()) or game:GetService("CoreGui")
if getgenv().HairLibrary then
	pcall(getgenv().HairLibrary.Unload, getgenv().HairLibrary)
	getgenv().HairLibrary = nil
end
for _, p in { parent, game:GetService("CoreGui") } do
	local old = p:FindFirstChild("HairButtonGui")
	if old then old:Destroy() end
end

local getasset = getcustomasset or getsynasset
local function fetchAsset(url, file, check)
	if not (writefile and getasset) then
		warn("[HairButton] executor lacks writefile/getcustomasset")
		return ""
	end
	local ok, body = pcall(game.HttpGet, game, url)
	if not ok or type(body) ~= "string" or not check(body) then
		warn("[HairButton] download failed: " .. url)
		return ""
	end
	writefile(file, body)
	local aok, id = pcall(getasset, file)
	return aok and id or ""
end
local imageId = fetchAsset(URL, FILE, function(b) return b:sub(2, 4) == "PNG" end)
local soundId = fetchAsset(SOUND_URL, SOUND_FILE, function(b) return #b > 1000 end)

local gui = Instance.new("ScreenGui")
gui.Name = "HairButtonGui"
gui.ResetOnSpawn = false
gui.Parent = parent

local button = Instance.new("ImageButton")
button.Image = imageId
button.ScaleType = Enum.ScaleType.Crop
button.Size = UDim2.fromOffset(64, 64)
button.AnchorPoint = Vector2.new(1, 0.5)
button.Position = UDim2.new(1, -10, 0.3, 0)
button.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
button.BorderSizePixel = 0
button.Parent = gui

local clickSound = Instance.new("Sound")
clickSound.SoundId = soundId
clickSound.Volume = 1
clickSound.Parent = button
task.spawn(function()
	pcall(game:GetService("ContentProvider").PreloadAsync, game:GetService("ContentProvider"), { clickSound })
end)

local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 10)
corner.Parent = button

local scale = Instance.new("UIScale")
scale.Parent = button

local stroke = Instance.new("UIStroke")
stroke.Color = Color3.fromRGB(255, 255, 255)
stroke.Thickness = 1
stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
stroke.Parent = button

local TweenService = game:GetService("TweenService")
local function tween(obj, t, props)
	TweenService:Create(obj, TweenInfo.new(t, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), props):Play()
end

button.AutoButtonColor = false
button.MouseEnter:Connect(function()
	tween(scale, 0.12, { Scale = 1.06 })
	tween(stroke, 0.12, { Thickness = 2 })
end)
button.MouseLeave:Connect(function()
	tween(scale, 0.12, { Scale = 1 })
	tween(stroke, 0.12, { Thickness = 1 })
	tween(button, 0.12, { ImageColor3 = Color3.new(1, 1, 1) })
end)
button.MouseButton1Down:Connect(function()
	clickSound.TimePosition = 0
	clickSound:Play()
	tween(scale, 0.08, { Scale = 0.9 })
	tween(button, 0.08, { ImageColor3 = Color3.fromRGB(180, 180, 180) })
end)
button.MouseButton1Up:Connect(function()
	TweenService:Create(scale, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1.06 }):Play()
	tween(button, 0.15, { ImageColor3 = Color3.new(1, 1, 1) })
end)

-- position box (bottom-left)
do
	local box = Instance.new("Frame")
	box.Name = "PositionBox"
	box.AnchorPoint = Vector2.new(0, 1)
	box.Position = UDim2.new(0, 10, 1, -10)
	box.Size = UDim2.fromOffset(170, 74)
	box.BackgroundColor3 = Color3.fromRGB(20, 10, 24)
	box.BackgroundTransparency = 0.1
	box.BorderSizePixel = 0
	box.Parent = gui

	local boxCorner = Instance.new("UICorner")
	boxCorner.CornerRadius = UDim.new(0, 8)
	boxCorner.Parent = box

	local boxStroke = Instance.new("UIStroke")
	boxStroke.Color = Color3.fromRGB(255, 117, 24)
	boxStroke.Thickness = 1.5
	boxStroke.Parent = box

	local grad = Instance.new("UIGradient")
	grad.Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(150, 110, 170))
	grad.Rotation = 90
	grad.Parent = box

	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 8)
	pad.PaddingTop = UDim.new(0, 4)
	pad.Parent = box

	local list = Instance.new("UIListLayout")
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Parent = box

	local colors = {
		Color3.fromRGB(255, 140, 40),
		Color3.fromRGB(170, 255, 60),
		Color3.fromRGB(190, 110, 255),
	}
	local labels = {}
	for i, axis in { "X", "Y", "Z" } do
		local l = Instance.new("TextLabel")
		l.BackgroundTransparency = 1
		l.Size = UDim2.new(1, 0, 0, 22)
		l.Font = Enum.Font.Code
		l.TextSize = 15
		l.TextXAlignment = Enum.TextXAlignment.Left
		l.TextColor3 = colors[i]
		l.TextStrokeTransparency = 0.6
		l.LayoutOrder = i
		l.Text = axis .. ": -"
		l.Parent = box
		labels[axis] = l
	end

	local LocalPlayer = game:GetService("Players").LocalPlayer
	local conn
	conn = game:GetService("RunService").RenderStepped:Connect(function()
		if not box.Parent or not gui.Parent then
			conn:Disconnect()
			return
		end
		local char = LocalPlayer.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if root then
			local p = root.Position
			labels.X.Text = ("X: %.1f"):format(p.X)
			labels.Y.Text = ("Y: %.1f"):format(p.Y)
			labels.Z.Text = ("Z: %.1f"):format(p.Z)
		else
			labels.X.Text, labels.Y.Text, labels.Z.Text = "X: -", "Y: -", "Z: -"
		end
	end)
end

local Library
local function buildMenu()
	local LINORIA_URL = "https://raw.githubusercontent.com/justesereikaite-ui/l/10c7fe105872fa9ff7e2ead3f6acd35225842d15/lib/Linoria.lua"
	local lok, Library = pcall(function()
		return loadstring(game:HttpGet(LINORIA_URL))()
	end)
	assert(lok and type(Library) == "table", "Linoria load failed: " .. tostring(Library))
	getgenv().HairLibrary = Library

	-- Halloween theme
	Library.FontColor = Color3.fromRGB(255, 220, 180)
	Library.MainColor = Color3.fromRGB(26, 16, 30)
	Library.BackgroundColor = Color3.fromRGB(14, 8, 16)
	Library.AccentColor = Color3.fromRGB(255, 117, 24)
	Library.OutlineColor = Color3.fromRGB(70, 30, 80)
	Library.RiskColor = Color3.fromRGB(170, 255, 60)
	Library:UpdateColorsUsingRegistry()

	local Window = Library:CreateWindow({
		Title = "antiware.win",
		Center = true,
		Size = UDim2.fromOffset(520, 540),
		AutoShow = false,
		MenuFadeTime = 0.15,
	})
	local HvHTab = Window:AddTab("HvH")
	local CombatTab = Window:AddTab("Combat")
	local MainTab = Window:AddTab("Main")
	local SettingsTab = Window:AddTab("Settings")
	-- Void: hold the character far away, circling fast
	local VOID_Y = -192827287
	local VOID_RADIUS = 927373937377383737
	local VOID_PERIOD = 0.2 -- seconds per full circle
	local RunService = game:GetService("RunService")
	local LocalPlayer = game:GetService("Players").LocalPlayer
	local voidConn, voidReturn

	local function rootPart()
		local char = LocalPlayer.Character
		return char and char:FindFirstChild("HumanoidRootPart")
	end

	local function stopVoid()
		if voidConn then
			voidConn:Disconnect()
			voidConn = nil
		end
		local root = rootPart()
		if root and voidReturn then
			root.AssemblyLinearVelocity = Vector3.zero
			root.CFrame = voidReturn
		end
		voidReturn = nil
		workspace.FallenPartsDestroyHeight = getgenv().HairOldFPDH or workspace.FallenPartsDestroyHeight
	end

	local function startVoid()
		local root = rootPart()
		if not root then return false end
		voidReturn = root.CFrame
		getgenv().HairOldFPDH = getgenv().HairOldFPDH or workspace.FallenPartsDestroyHeight
		pcall(function() workspace.FallenPartsDestroyHeight = 0 / 0 end)
		local t0 = os.clock()
		voidConn = RunService.Heartbeat:Connect(function()
			local r = rootPart()
			if not r then return end
			local a = ((os.clock() - t0) / VOID_PERIOD) * math.pi * 2
			r.AssemblyLinearVelocity = Vector3.zero
			r.CFrame = CFrame.new(math.cos(a) * VOID_RADIUS, VOID_Y, math.sin(a) * VOID_RADIUS)
		end)
		return true
	end

	local HvHBox = HvHTab:AddLeftGroupbox("HvH")
	HvHBox:AddToggle("HairVoid", {
		Text = "Void",
		Default = false,
		Callback = function(on)
			if on then
				if not voidConn and not startVoid() then
					warn("[HairButton] Void: no character")
				end
			else
				stopVoid()
			end
		end,
	})
	Library:OnUnload(stopVoid)
	LocalPlayer.CharacterAdded:Connect(function()
		if voidConn then
			voidConn:Disconnect()
			voidConn = nil
			voidReturn = nil
			task.wait(0.5)
			if getgenv().Toggles.HairVoid and getgenv().Toggles.HairVoid.Value then startVoid() end
		end
	end)
	CombatTab:AddLeftGroupbox("Combat"):AddLabel("Empty")
	MainTab:AddLeftGroupbox("Main"):AddLabel("Empty")

	local THEMES = {
		Halloween = { FontColor = Color3.fromRGB(255, 220, 180), MainColor = Color3.fromRGB(26, 16, 30), BackgroundColor = Color3.fromRGB(14, 8, 16), AccentColor = Color3.fromRGB(255, 117, 24), OutlineColor = Color3.fromRGB(70, 30, 80) },
		Witch = { FontColor = Color3.fromRGB(230, 210, 255), MainColor = Color3.fromRGB(24, 14, 36), BackgroundColor = Color3.fromRGB(12, 6, 20), AccentColor = Color3.fromRGB(160, 60, 255), OutlineColor = Color3.fromRGB(60, 30, 90) },
		Toxic = { FontColor = Color3.fromRGB(220, 255, 200), MainColor = Color3.fromRGB(16, 24, 14), BackgroundColor = Color3.fromRGB(8, 14, 8), AccentColor = Color3.fromRGB(140, 255, 40), OutlineColor = Color3.fromRGB(40, 70, 30) },
		Blood = { FontColor = Color3.fromRGB(255, 210, 210), MainColor = Color3.fromRGB(30, 12, 12), BackgroundColor = Color3.fromRGB(16, 6, 6), AccentColor = Color3.fromRGB(200, 20, 30), OutlineColor = Color3.fromRGB(80, 25, 25) },
		Pumpkin = { FontColor = Color3.fromRGB(255, 240, 210), MainColor = Color3.fromRGB(34, 22, 12), BackgroundColor = Color3.fromRGB(20, 12, 6), AccentColor = Color3.fromRGB(255, 160, 0), OutlineColor = Color3.fromRGB(90, 50, 20) },
		Ghost = { FontColor = Color3.fromRGB(240, 240, 255), MainColor = Color3.fromRGB(30, 32, 40), BackgroundColor = Color3.fromRGB(18, 18, 24), AccentColor = Color3.fromRGB(150, 220, 255), OutlineColor = Color3.fromRGB(70, 75, 90) },
	}
	local SLOTS = { "AccentColor", "FontColor", "MainColor", "BackgroundColor", "OutlineColor" }

	local ThemeBox = SettingsTab:AddLeftGroupbox("Theme")
	local function setColor(slot, color)
		Library[slot] = color
		Library.AccentColorDark = Library:GetDarkerColor(Library.AccentColor)
		Library:UpdateColorsUsingRegistry()
	end
	ThemeBox:AddDropdown("HairTheme", {
		Text = "Preset",
		Values = { "Halloween", "Witch", "Toxic", "Blood", "Pumpkin", "Ghost" },
		Default = 1,
		Callback = function(name)
			local t = THEMES[name]
			if not t then return end
			for _, slot in SLOTS do
				setColor(slot, t[slot])
				local picker = getgenv().Options["Hair" .. slot]
				if picker then picker:SetValueRGB(t[slot]) end
			end
		end,
	})
	for _, slot in SLOTS do
		ThemeBox:AddLabel((slot:gsub("Color", ""))):AddColorPicker("Hair" .. slot, {
			Default = Library[slot],
			Title = slot,
			Callback = function(c) setColor(slot, c) end,
		})
	end

	SettingsTab:AddRightGroupbox("Menu"):AddButton("Unload", function()
		Library:Unload()
		local g = parent:FindFirstChild("HairButtonGui")
		if g then g:Destroy() end
	end)

	return Library
end

local mok, merr = pcall(function()
	Library = buildMenu()
end)
if not mok then
	warn("[HairButton] menu failed: " .. tostring(merr))
	Library = nil
end

button.MouseButton1Click:Connect(function()
	if Library then
		Library:Toggle()
	end
end)

-- crosshair
task.spawn(function()
	local ok, err = pcall(function()
		loadstring(game:HttpGet("https://raw.githubusercontent.com/justesereikaite-ui/l/82f775a42153aa1b72588b58a9a91f2cabd7939a/crosshair.lua"))()
	end)
	if not ok then
		warn("[HairButton] crosshair failed: " .. tostring(err))
	end
end)
