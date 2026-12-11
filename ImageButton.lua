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
			labels.X.Text = ("X: %.0f"):format(p.X)
			labels.Y.Text = ("Y: %.0f"):format(p.Y)
			labels.Z.Text = ("Z: %.0f"):format(p.Z)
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
	-- only one of these may move the character at a time
	local MOVE_IDS = { "HairVoid", "HairUV", "HairOrbit", "HairCounter", "HairTP", "HairAA", "HairNebu" }
	local function exclusive(me)
		for _, id in MOVE_IDS do
			local t = getgenv().Toggles[id]
			if id ~= me and t and t.Value then t:SetValue(false) end
		end
	end

	-- Void: hold the character far up, swaying left/right
	local VOID_Y = 102829282887
	local VOID_SWAY = 292728373877
	-- 0.1 ms sway is faster than any frame, so it flips side every frame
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
		local side = 1
		voidConn = RunService.Heartbeat:Connect(function()
			local r = rootPart()
			if not r then return end
			side = -side
			r.AssemblyLinearVelocity = Vector3.zero
			r.CFrame = CFrame.new(side * VOID_SWAY, VOID_Y, 0)
		end)
		return true
	end

	local HvHBox = HvHTab:AddLeftGroupbox("HvH")
	HvHBox:AddToggle("HairVoid", {
		Text = "Void",
		Default = false,
		Callback = function(on)
			if on then
				exclusive("HairVoid")
				if not voidConn and not startVoid() then
					warn("[HairButton] Void: no character")
				end
			else
				stopVoid()
			end
		end,
	})
	LocalPlayer.CharacterAdded:Connect(function()
		if voidConn then
			voidConn:Disconnect()
			voidConn = nil
			voidReturn = nil
			task.wait(0.5)
			if getgenv().Toggles.HairVoid and getgenv().Toggles.HairVoid.Value then startVoid() end
		end
	end)

	local menuUnloaded = false

	-- ===== targeting (used by Orbit) =====
	local Players = game:GetService("Players")
	local Camera = workspace.CurrentCamera

	-- Team check: uses Roblox Teams when both players have one.
	-- Rivals' own team marking is NOT measured; if no Team is set, everyone counts as enemy.
	local function isEnemy(p)
		if p == LocalPlayer then return false end
		if LocalPlayer.Team and p.Team then
			return p.Team ~= LocalPlayer.Team
		end
		return true
	end

	local function aliveParts(p)
		local char = p.Character
		if not char then return end
		local hum = char:FindFirstChildOfClass("Humanoid")
		local root = char:FindFirstChild("HumanoidRootPart")
		if not hum or not root or hum.Health <= 0 then return end
		return root, char:FindFirstChild("Head") or root
	end

	local function nearestEnemy(fromPos)
		local best, bestRoot, bestHead, bestDist
		for _, p in Players:GetPlayers() do
			if isEnemy(p) then
				local root, head = aliveParts(p)
				if root then
					local d = (root.Position - fromPos).Magnitude
					if d == d and (not bestDist or d < bestDist) then
						best, bestRoot, bestHead, bestDist = p, root, head, d
					end
				end
			end
		end
		return best, bestRoot, bestHead
	end

	local function inMatch()
		local root = rootPart()
		local hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
		return root ~= nil and hum ~= nil and hum.Health > 0
	end

	-- ===== Orbit =====
	local ORBIT = {
		Circle = { radius = 5, height = 0, speed = 100 }, -- speed in studs/second along the circle
		Up = { radius = 2, height = 5, speed = 20 },
	}
	local orbitMethod = "Circle"
	local orbitConn, orbitAngle, orbitTarget

	local function stopOrbit()
		if orbitConn then
			orbitConn:Disconnect()
			orbitConn = nil
		end
		orbitTarget = nil
	end

	local function startOrbit()
		stopOrbit()
		orbitConn = RunService.Heartbeat:Connect(function(dt)
			local me = rootPart()
			if not me or not inMatch() then return end
			local tRoot
			if orbitTarget then
				tRoot = aliveParts(orbitTarget)
				if not tRoot or not isEnemy(orbitTarget) then orbitTarget = nil end
			end
			if not orbitTarget then
				orbitTarget, tRoot = nearestEnemy(me.Position)
				if not orbitTarget then return end
				-- start behind the enemy: their back is +Z in their CFrame
				local back = tRoot.CFrame.LookVector * -1
				orbitAngle = math.atan2(back.Z, back.X)
			end
			local cfg = ORBIT[orbitMethod]
			orbitAngle += (cfg.speed / cfg.radius) * dt
			local center = tRoot.Position
			local pos = center + Vector3.new(math.cos(orbitAngle) * cfg.radius, cfg.height, math.sin(orbitAngle) * cfg.radius)
			me.AssemblyLinearVelocity = Vector3.zero
			if cfg.height > 0 then
				me.CFrame = CFrame.lookAt(pos, Vector3.new(center.X, pos.Y, center.Z))
			else
				me.CFrame = CFrame.lookAt(pos, center)
			end
		end)
	end

	local CombatBox = CombatTab:AddLeftGroupbox("Orbit")
	CombatBox:AddDropdown("HairOrbitMethod", {
		Text = "Method",
		Values = { "Circle", "Up" },
		Default = 1,
		Callback = function(v)
			if ORBIT[v] then orbitMethod = v end
		end,
	})
	CombatBox:AddToggle("HairOrbit", {
		Text = "Orbit enemy",
		Default = false,
		Callback = function(on)
			if on then
				exclusive("HairOrbit")
				startOrbit()
			else
				stopOrbit()
			end
		end,
	})
	CombatBox:AddLabel("Circle: 5 studs behind, 100 speed")
	CombatBox:AddLabel("Up: 5 studs above, 2 stud sway, 20 speed")
	local teamLabel = CombatBox:AddLabel("Teams: -")
	task.spawn(function()
		while not menuUnloaded do
			local mode = LocalPlayer.Team and "Roblox Teams" or "none (all = enemy)"
			pcall(teamLabel.SetText, teamLabel, "Teams: " .. mode)
			task.wait(1)
		end
	end)

	-- ===== UE Counter: X 73, Z 7, Y from 10000, +1000 every 0.9 ms =====
	local COUNTER_X, COUNTER_Z = 73, 7
	local COUNTER_START_Y = 10000
	local COUNTER_STEP = 1000
	local COUNTER_INTERVAL = 0.0009
	local counterConn, counterReturn

	local function stopCounter()
		if counterConn then
			counterConn:Disconnect()
			counterConn = nil
		end
		local root = rootPart()
		if root and counterReturn then
			root.AssemblyLinearVelocity = Vector3.zero
			root.CFrame = counterReturn
		end
		counterReturn = nil
	end

	local function startCounter()
		local root = rootPart()
		if not root then return false end
		counterReturn = root.CFrame
		local y, acc = COUNTER_START_Y, 0
		counterConn = RunService.Heartbeat:Connect(function(dt)
			local r = rootPart()
			if not r then return end
			acc += dt
			local steps = acc // COUNTER_INTERVAL
			acc -= steps * COUNTER_INTERVAL
			y += steps * COUNTER_STEP
			r.AssemblyLinearVelocity = Vector3.zero
			r.CFrame = CFrame.new(COUNTER_X, y, COUNTER_Z)
		end)
		return true
	end

	-- ===== Unhittable Void: Y 29287282828292872927282728, sway up/down 28272828272828283722872 =====
	local UV_Y = 29287282828292872927282728
	local UV_SWAY = 28272828272828283722872
	local uvConn, uvReturn

	local function stopUV()
		if uvConn then
			uvConn:Disconnect()
			uvConn = nil
		end
		local root = rootPart()
		if root and uvReturn then
			root.AssemblyLinearVelocity = Vector3.zero
			root.CFrame = uvReturn
		end
		uvReturn = nil
		workspace.FallenPartsDestroyHeight = getgenv().HairOldFPDH or workspace.FallenPartsDestroyHeight
	end

	local function startUV()
		local root = rootPart()
		if not root then return false end
		uvReturn = root.CFrame
		getgenv().HairOldFPDH = getgenv().HairOldFPDH or workspace.FallenPartsDestroyHeight
		pcall(function() workspace.FallenPartsDestroyHeight = 0 / 0 end)
		local side = 1
		-- 0.1 ms is faster than any frame, so it flips up/down every frame
		uvConn = RunService.Heartbeat:Connect(function()
			local r = rootPart()
			if not r then return end
			side = -side
			r.AssemblyLinearVelocity = Vector3.zero
			r.CFrame = CFrame.new(0, UV_Y + side * UV_SWAY, 0)
		end)
		return true
	end

	HvHBox:AddToggle("HairUV", {
		Text = "Unhittable Void",
		Default = false,
		Callback = function(on)
			if on then
				exclusive("HairUV")
				if not uvConn and not startUV() then
					warn("[HairButton] Unhittable Void: no character")
				end
			else
				stopUV()
			end
		end,
	})

	HvHBox:AddToggle("HairCounter", {
		Text = "UE Counter",
		Default = false,
		Callback = function(on)
			if on then
				exclusive("HairCounter")
				if not counterConn and not startCounter() then
					warn("[HairButton] UE Counter: no character")
				end
			else
				stopCounter()
			end
		end,
	})

	-- ===== shared helpers for TP / Anti Aim / Nebu =====
	local function humanoid()
		local char = LocalPlayer.Character
		return char and char:FindFirstChildOfClass("Humanoid")
	end
	local BELLY = CFrame.Angles(-math.pi / 2, 0, 0) -- front faces the ground
	local function yawOf(cf)
		local lv = cf.LookVector
		return math.atan2(-lv.X, -lv.Z)
	end
	local savedHum = {}
	local function layDown(on)
		local hum = humanoid()
		if not hum then return end
		if on then
			if savedHum.hum ~= hum then
				savedHum = { hum = hum, ps = hum.PlatformStand, ar = hum.AutoRotate }
			end
			hum.PlatformStand = true
			hum.AutoRotate = false
		elseif savedHum.hum == hum then
			hum.PlatformStand = savedHum.ps
			hum.AutoRotate = savedHum.ar
			savedHum = {}
		end
	end

	-- ===== TP to enemy (Combat) =====
	local tpMethod = "Behind"
	local tpConn, tpTarget
	local function stopTP()
		if tpConn then
			tpConn:Disconnect()
			tpConn = nil
		end
		tpTarget = nil
		layDown(false)
	end
	local function startTP()
		stopTP()
		tpConn = RunService.Heartbeat:Connect(function()
			local me = rootPart()
			if not me or not inMatch() then return end
			local tRoot
			if tpTarget then
				tRoot = aliveParts(tpTarget)
				if not tRoot or not isEnemy(tpTarget) then tpTarget = nil end
			end
			if not tpTarget then
				tpTarget, tRoot = nearestEnemy(me.Position)
				if not tpTarget then return end
			end
			local ecf = tRoot.CFrame
			me.AssemblyLinearVelocity = Vector3.zero
			if tpMethod == "Behind" then
				layDown(false)
				me.CFrame = ecf * CFrame.new(0, 0, 5)
			elseif tpMethod == "Under" then
				layDown(false)
				me.CFrame = ecf * CFrame.new(0, -2, 0)
			else -- Up
				layDown(true)
				me.CFrame = CFrame.new(ecf.Position + Vector3.new(0, 5, 0)) * CFrame.Angles(0, yawOf(ecf), 0) * BELLY
			end
		end)
	end

	local TPBox = CombatTab:AddRightGroupbox("TP")
	TPBox:AddDropdown("HairTPMethod", {
		Text = "Method",
		Values = { "Behind", "Under", "Up" },
		Default = 1,
		Callback = function(v) tpMethod = v end,
	})
	TPBox:AddToggle("HairTP", {
		Text = "TP to enemy",
		Default = false,
		Callback = function(on)
			if on then
				exclusive("HairTP")
				startTP()
			else
				stopTP()
			end
		end,
	})
	TPBox:AddLabel("Behind: 5 studs behind back")
	TPBox:AddLabel("Under: 2 studs under")
	TPBox:AddLabel("Up: 5 studs above, on belly")

	-- ===== Anti Aim (HvH) =====
	local AA_SPIN_SPEED = 100 -- degrees per second
	local aaMethod = "Jitter"
	local aaConn
	local function stopAA()
		if aaConn then
			aaConn:Disconnect()
			aaConn = nil
		end
		layDown(false)
	end
	local function startAA()
		stopAA()
		local spinYaw = 0
		local rayParams = RaycastParams.new()
		rayParams.FilterType = Enum.RaycastFilterType.Exclude
		aaConn = RunService.Heartbeat:Connect(function(dt)
			local me = rootPart()
			if not me then return end
			if aaMethod == "Spin" then
				layDown(false)
				local hum = humanoid()
				if hum then hum.AutoRotate = false end
				spinYaw = (spinYaw + math.rad(AA_SPIN_SPEED) * dt) % (math.pi * 2)
				me.CFrame = CFrame.new(me.Position) * CFrame.Angles(0, spinYaw, 0)
			else -- Jitter: on belly, on the ground if there is ground below, else where you are
				layDown(true)
				rayParams.FilterDescendantsInstances = { LocalPlayer.Character }
				local pos = me.Position
				local hit = workspace:Raycast(pos, Vector3.new(0, -10, 0), rayParams)
				if hit then pos = hit.Position + Vector3.new(0, 0.6, 0) end
				local yaw = math.rad(math.random(0, 359))
				me.AssemblyLinearVelocity = Vector3.zero
				me.CFrame = CFrame.new(pos) * CFrame.Angles(0, yaw, 0) * BELLY
			end
		end)
	end

	local AABox = HvHTab:AddRightGroupbox("Anti Aim")
	AABox:AddDropdown("HairAAMethod", {
		Text = "Method",
		Values = { "Jitter", "Spin" },
		Default = 1,
		Callback = function(v)
			aaMethod = v
			if v ~= "Spin" then
				local hum = humanoid()
				if hum and savedHum.hum ~= hum then hum.AutoRotate = true end
			end
		end,
	})
	AABox:AddToggle("HairAA", {
		Text = "Anti Aim",
		Default = false,
		Callback = function(on)
			if on then
				exclusive("HairAA")
				startAA()
			else
				stopAA()
				local hum = humanoid()
				if hum then hum.AutoRotate = true end
			end
		end,
	})

	-- ===== Nebu Counter (HvH) =====
	-- Y from 10000, +1000 every 0.9 ms, Z = -91 plus a repeating +3 -1 +4 -3 +6 pattern (0.4 s per step)
	local NEBU_START_Y = 10000
	local NEBU_STEP = 1000
	local NEBU_INTERVAL = 0.0009
	local NEBU_Z = -91
	local NEBU_PATTERN = { 3, -1, 4, -3, 6 }
	local NEBU_PATTERN_STEP = 0.4
	local nebuConn, nebuReturn
	local function stopNebu()
		if nebuConn then
			nebuConn:Disconnect()
			nebuConn = nil
		end
		local root = rootPart()
		if root and nebuReturn then
			root.AssemblyLinearVelocity = Vector3.zero
			root.CFrame = nebuReturn
		end
		nebuReturn = nil
	end
	local function startNebu()
		local root = rootPart()
		if not root then return false end
		nebuReturn = root.CFrame
		local x = root.Position.X
		local y, acc, t = NEBU_START_Y, 0, 0
		nebuConn = RunService.Heartbeat:Connect(function(dt)
			local r = rootPart()
			if not r then return end
			acc += dt
			t += dt
			local steps = acc // NEBU_INTERVAL
			acc -= steps * NEBU_INTERVAL
			y += steps * NEBU_STEP
			local i = math.floor(t / NEBU_PATTERN_STEP) % #NEBU_PATTERN + 1
			r.AssemblyLinearVelocity = Vector3.zero
			r.CFrame = CFrame.new(x, y, NEBU_Z + NEBU_PATTERN[i])
		end)
		return true
	end
	HvHBox:AddToggle("HairNebu", {
		Text = "Nebu Counter",
		Default = false,
		Callback = function(on)
			if on then
				exclusive("HairNebu")
				if not nebuConn and not startNebu() then
					warn("[HairButton] Nebu Counter: no character")
				end
			else
				stopNebu()
			end
		end,
	})

	Library:OnUnload(function()
		menuUnloaded = true
		stopVoid()
		stopOrbit()
		stopCounter()
		stopUV()
		stopTP()
		stopAA()
		stopNebu()
	end)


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

	-- ===== Configs: saved in "anti ware/configs" =====
	local HttpService = game:GetService("HttpService")
	local CFG_ROOT = "anti ware"
	local CFG_DIR = CFG_ROOT .. "/configs"
	local canFiles = writefile and readfile and isfolder and makefolder and listfiles and isfile
	if canFiles then
		if not isfolder(CFG_ROOT) then makefolder(CFG_ROOT) end
		if not isfolder(CFG_DIR) then makefolder(CFG_DIR) end
	end

	local function listConfigs()
		local names = {}
		if not canFiles then return names end
		for _, path in listfiles(CFG_DIR) do
			local name = path:gsub("\\", "/"):match("([^/]+)%.json$")
			if name then table.insert(names, name) end
		end
		table.sort(names)
		return names
	end

	local function validName(name)
		return type(name) == "string" and name ~= "" and #name <= 40 and not name:find("[^%w _%-]")
	end

	local function saveConfig(name)
		if not canFiles then return false, "executor has no file functions" end
		if not validName(name) then return false, "bad name (letters, numbers, space, _ -)" end
		local data = { toggles = {}, options = {} }
		for id, t in getgenv().Toggles do
			if type(id) == "string" and id:sub(1, 4) == "Hair" then data.toggles[id] = t.Value end
		end
		for id, o in getgenv().Options do
			if type(id) == "string" and id:sub(1, 4) == "Hair" and id ~= "HairCfgName" and id ~= "HairCfgList" and id ~= "HairTheme" then
				if o.Type == "Dropdown" then
					data.options[id] = { type = "Dropdown", value = o.Value }
				elseif o.Type == "ColorPicker" then
					data.options[id] = { type = "ColorPicker", value = o.Value:ToHex() }
				end
			end
		end
		writefile(CFG_DIR .. "/" .. name .. ".json", HttpService:JSONEncode(data))
		return true
	end

	local function loadConfig(name)
		if not canFiles then return false, "executor has no file functions" end
		local path = CFG_DIR .. "/" .. tostring(name) .. ".json"
		if not validName(name) or not isfile(path) then return false, "config not found" end
		local ok, data = pcall(HttpService.JSONDecode, HttpService, readfile(path))
		if not ok or type(data) ~= "table" then return false, "config file is broken" end
		for id, entry in data.options or {} do
			local o = getgenv().Options[id]
			if o and type(entry) == "table" then
				if entry.type == "Dropdown" and o.Type == "Dropdown" and table.find(o.Values, entry.value) then
					o:SetValue(entry.value)
				elseif entry.type == "ColorPicker" and o.Type == "ColorPicker" and type(entry.value) == "string" then
					local cok, c = pcall(Color3.fromHex, entry.value)
					if cok then o:SetValueRGB(c) end
				end
			end
		end
		-- movement switches last, so only the saved one ends up on
		for id, v in data.toggles or {} do
			local t = getgenv().Toggles[id]
			if t and type(v) == "boolean" and t.Value ~= v then t:SetValue(v) end
		end
		return true
	end

	local CfgBox = SettingsTab:AddRightGroupbox("Configs")
	CfgBox:AddInput("HairCfgName", { Text = "Config name", Default = "", Placeholder = "my config" })
	CfgBox:AddDropdown("HairCfgList", { Text = "Configs", Values = listConfigs(), AllowNull = true })
	local function refresh()
		local list = getgenv().Options.HairCfgList
		list:SetValues(listConfigs())
		list:SetValue(nil)
	end
	CfgBox:AddButton("Create config", function()
		local name = getgenv().Options.HairCfgName.Value
		local ok, err = saveConfig(name)
		if ok then refresh() Library:Notify("Created " .. name) else Library:Notify("Create failed: " .. err) end
	end)
	CfgBox:AddButton("Save selected", function()
		local name = getgenv().Options.HairCfgList.Value
		local ok, err = saveConfig(name)
		Library:Notify(ok and ("Saved " .. name) or ("Save failed: " .. tostring(err)))
	end)
	CfgBox:AddButton("Load selected", function()
		local name = getgenv().Options.HairCfgList.Value
		local ok, err = loadConfig(name)
		Library:Notify(ok and ("Loaded " .. name) or ("Load failed: " .. tostring(err)))
	end)
	CfgBox:AddButton("Refresh list", refresh)
	if not canFiles then CfgBox:AddLabel("Executor has no file functions") end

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
