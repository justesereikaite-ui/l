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

-- ============================================================
-- Silent Aim (ragebot) — rewrites your outgoing shot to the
-- selected enemy's head. Hits through walls (no line-of-sight
-- check is done, matching the Rivals build the guy reported).
--
-- UNKNOWN GAME VALUES: the gun's fire remote and its argument
-- layout are NOT measured. Two ways to make it exact:
--   1. Turn on "Log remotes" in the Combat tab, fire your gun
--      once, open F9 console, read the printed remote name and
--      arg types, then fill SA_CONFIG below.
--   2. Leave it on auto: any FireServer whose arguments already
--      point at a real player's character is retargeted by type
--      (Instance->target part, world Vector3->head pos, unit
--      Vector3->aim direction). This is a heuristic, not proven
--      on your build; verify before trusting it.
-- ============================================================
local SA_CONFIG = {
	remoteName = nil,    -- exact gun fire-remote name (string). nil = auto by argument shape.
	targetSlot = nil,    -- 1-based arg index holding the target player/character/part. nil = auto.
	positionSlot = nil,  -- 1-based arg index holding the hit Vector3 position. nil = auto.
	directionSlot = nil, -- 1-based arg index holding the unit aim direction. nil = auto.
	originMode = "Character", -- "Character" or "Camera": where the shot is treated as coming from (uncalibrated).
}

do
	local Players = game:GetService("Players")
	local RunService = game:GetService("RunService")
	local LocalPlayer = Players.LocalPlayer

	-- shared live state (read by the hook, written by the menu); survives re-execute
	local SA = getgenv().HairSA or {}
	SA.enabled = SA.enabled or false
	SA.method = SA.method or "Closest"   -- "Closest" | "Low HP"
	SA.part = SA.part or "Head"          -- "Head" | "Torso"
	SA.log = false
	SA.camAim = SA.camAim or false   -- no-hook camera lock
	SA.camHold = (SA.camHold == nil) and true or SA.camHold -- only while holding fire
	SA.hitbox = SA.hitbox or false   -- no-hook, no-camera head hitbox expander
	SA.hitboxSize = SA.hitboxSize or 12
	SA.config = SA_CONFIG
	getgenv().HairSA = SA

	local function isEnemy(p)
		if p == LocalPlayer then return false end
		if LocalPlayer.Team and p.Team then return p.Team ~= LocalPlayer.Team end
		return true
	end

	local function partOf(char, want)
		if want == "Torso" then
			return char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso")
				or char:FindFirstChild("HumanoidRootPart")
		end
		return char:FindFirstChild("Head") or char:FindFirstChild("HumanoidRootPart")
	end

	-- current best enemy, as { player, char, hum, part } or nil
	local function getTarget()
		local myChar = LocalPlayer.Character
		local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
		local fromPos = myRoot and myRoot.Position or Vector3.zero
		local best, bestScore
		for _, p in Players:GetPlayers() do
			if isEnemy(p) then
				local char = p.Character
				local hum = char and char:FindFirstChildOfClass("Humanoid")
				local root = char and char:FindFirstChild("HumanoidRootPart")
				if hum and root and hum.Health > 0 then
					local score
					if SA.method == "Low HP" then
						score = hum.Health
					else
						score = (root.Position - fromPos).Magnitude
					end
					if score == score and (not bestScore or score < bestScore) then
						best, bestScore = { player = p, char = char, hum = hum }, score
					end
				end
			end
		end
		if best then
			best.part = partOf(best.char, SA.part)
			if not best.part then return nil end
		end
		return best
	end

	local function playerCharOf(inst)
		if typeof(inst) ~= "Instance" then return nil end
		if inst:IsA("Player") then return inst.Character end
		local model = inst:IsA("Model") and inst or inst:FindFirstAncestorOfClass("Model")
		if model and Players:GetPlayerFromCharacter(model) then return model end
		return nil
	end

	local function originPos(target)
		local myChar = LocalPlayer.Character
		if SA.config.originMode == "Camera" and workspace.CurrentCamera then
			return workspace.CurrentCamera.CFrame.Position
		end
		local root = myChar and myChar:FindFirstChild("HumanoidRootPart")
		return root and root.Position or target.part.Position
	end

	-- does this outgoing call look like a shot aimed at a player? (auto mode gate)
	local function looksLikeShot(args)
		for i = 1, args.n do
			if playerCharOf(args[i]) then return true end
		end
		return false
	end

	local function retarget(args, target)
		local cfg = SA.config
		local headPos = target.part.Position
		local dir = (headPos - originPos(target)).Unit

		if cfg.targetSlot or cfg.positionSlot or cfg.directionSlot then
			-- explicit layout (verified by the guy)
			if cfg.targetSlot then
				local cur = args[cfg.targetSlot]
				if typeof(cur) == "Instance" then
					if cur:IsA("Player") then args[cfg.targetSlot] = target.player
					elseif cur:IsA("Model") then args[cfg.targetSlot] = target.char
					elseif cur:IsA("Humanoid") then args[cfg.targetSlot] = target.hum
					else args[cfg.targetSlot] = target.part end
				end
			end
			if cfg.positionSlot then args[cfg.positionSlot] = headPos end
			if cfg.directionSlot then args[cfg.directionSlot] = dir end
			return
		end

		-- auto: rewrite by argument type
		for i = 1, args.n do
			local v = args[i]
			local tv = typeof(v)
			if tv == "Instance" then
				if v:IsA("BasePart") then args[i] = target.part
				elseif v:IsA("Player") then args[i] = target.player
				elseif v:IsA("Humanoid") then args[i] = target.hum
				elseif v:IsA("Model") and Players:GetPlayerFromCharacter(v) then args[i] = target.char end
			elseif tv == "Vector3" then
				if math.abs(v.Magnitude - 1) < 0.1 then
					args[i] = dir
				else
					args[i] = headPos
				end
			elseif tv == "CFrame" then
				args[i] = CFrame.new(headPos)
			end
		end
	end

	local function logCall(remoteName, args)
		local parts = {}
		for i = 1, args.n do
			local v = args[i]
			local tv = typeof(v)
			local extra = ""
			if tv == "Instance" then extra = "(" .. v.ClassName .. " " .. v.Name .. ")"
			elseif tv == "Vector3" then extra = string.format("(mag %.2f)", v.Magnitude)
			elseif tv == "number" or tv == "string" or tv == "boolean" then extra = "=" .. tostring(v) end
			parts[i] = string.format("[%d]%s%s", i, tv, extra)
		end
		print(("[SILENT] %s  %s"):format(tostring(remoteName), table.concat(parts, "  ")))
	end

	-- install the __namecall hook once; chain to whatever was there
	if not getgenv().HairSilentInstalled and type(hookmetamethod) == "function" then
		local newcc = (type(newcclosure) == "function" and newcclosure) or function(f) return f end
		local getmethod = (type(getnamecallmethod) == "function" and getnamecallmethod) or function() return "" end
		local old
		local ok = pcall(function()
			old = hookmetamethod(game, "__namecall", newcc(function(self, ...)
				-- ANTI-CRASH: check the method string FIRST. getnamecallmethod() is a
				-- plain call, not a namecall, so it can't re-enter this hook. Any :IsA /
				-- :FindFirstChild we do below is a namecall, but its method is not
				-- "FireServer", so it returns here immediately — no recursion. The whole
				-- body is also pcall-guarded so no error escapes the metamethod.
				local st = getgenv().HairSA
				if not st or not (st.enabled or st.log) then
					return old(self, ...)
				end
				local okm, method = pcall(getmethod)
				if not okm or method ~= "FireServer" then
					return old(self, ...)
				end
				local okRemote, isRemote = pcall(function()
					return typeof(self) == "Instance" and self:IsA("RemoteEvent")
				end)
				if not okRemote or not isRemote then
					return old(self, ...)
				end
				local wantName = st.config.remoteName
				if wantName and self.Name ~= wantName then
					return old(self, ...)
				end
				local args = table.pack(...)
				if st.log then pcall(logCall, self.Name, args) end
				if st.enabled then
					local okShot, shoot = pcall(function()
						return wantName ~= nil or looksLikeShot(args)
					end)
					if okShot and shoot then
						local okT, target = pcall(getTarget)
						if okT and target then
							pcall(retarget, args, target)
							return old(self, table.unpack(args, 1, args.n))
						end
					end
				end
				return old(self, ...)
			end))
		end)
		if ok and type(old) == "function" then
			getgenv().HairSilentInstalled = true
		else
			warn("[HairButton] silent aim: __namecall hook failed")
		end
	end

	-- NO-HOOK camera aim: locks the view to the target head every frame.
	-- Moves your real camera (not silent), but needs no hook, so it works on
	-- executors where the metamethod hook fails. Through walls, no LOS check.
	if not getgenv().HairCamBound then
		local UIS = game:GetService("UserInputService")
		local okBind = pcall(function()
			RunService:BindToRenderStep("HairCamAim", Enum.RenderPriority.Camera.Value + 1, function()
				local st = getgenv().HairSA
				if not st or not st.camAim then return end
				if st.camHold and not UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) then return end
				local okT, target = pcall(getTarget)
				if not okT or not target then return end
				local cam = workspace.CurrentCamera
				if cam then
					cam.CFrame = CFrame.new(cam.CFrame.Position, target.part.Position)
				end
			end)
		end)
		if okBind then getgenv().HairCamBound = true end
	end

	-- NO-HOOK, NO-CAMERA head hitbox expander: grows each enemy's head locally so
	-- normal shots register as headshots. Needs no hook and never moves your view.
	-- Works only if the gun resolves hits client-side (Rivals' through-walls
	-- behaviour suggests it does); not verified on your build. Ignores walls.
	if not getgenv().HairHitboxBound then
		local origSize = {}
		local function restoreAll()
			for part, sz in pairs(origSize) do
				if typeof(part) == "Instance" and part.Parent then
					pcall(function() part.Size = sz end)
				end
			end
			table.clear(origSize)
		end
		getgenv().HairHitboxRestore = restoreAll
		local okB = pcall(function()
			RunService.Heartbeat:Connect(function()
				local st = getgenv().HairSA
				if not st or not st.hitbox then
					if next(origSize) then restoreAll() end
					return
				end
				local n = math.clamp(st.hitboxSize or 12, 1, 100)
				local want = Vector3.new(n, n, n)
				for _, p in Players:GetPlayers() do
					if isEnemy(p) then
						local char = p.Character
						local head = char and char:FindFirstChild("Head")
						if head and head:IsA("BasePart") then
							if not origSize[head] then origSize[head] = head.Size end
							pcall(function()
								head.CanCollide = false
								head.Massless = true
								if head.Size ~= want then head.Size = want end
							end)
						end
					end
				end
			end)
		end)
		if okB then getgenv().HairHitboxBound = true end
	end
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
	local RunService = game:GetService("RunService")
	local Players = game:GetService("Players")
	local LocalPlayer = Players.LocalPlayer
	local menuUnloaded = false

	local function rootPart()
		local char = LocalPlayer.Character
		return char and char:FindFirstChild("HumanoidRootPart")
	end
	local function humanoid()
		local char = LocalPlayer.Character
		return char and char:FindFirstChildOfClass("Humanoid")
	end
	local function inMatch()
		local hum = humanoid()
		return rootPart() ~= nil and hum ~= nil and hum.Health > 0
	end

	-- ===== targeting =====
	-- Team check: uses Roblox Teams when both players have one.
	-- Rivals' own team marking is NOT measured; if no Team is set, everyone counts as enemy.
	local function isEnemy(p)
		if p == LocalPlayer then return false end
		if LocalPlayer.Team and p.Team then
			return p.Team ~= LocalPlayer.Team
		end
		return true
	end
	local function aliveRoot(p)
		local char = p.Character
		if not char then return end
		local hum = char:FindFirstChildOfClass("Humanoid")
		local root = char:FindFirstChild("HumanoidRootPart")
		if not hum or not root or hum.Health <= 0 then return end
		return root
	end
	local function nearestEnemy(fromPos)
		local best, bestRoot, bestDist
		for _, p in Players:GetPlayers() do
			if isEnemy(p) then
				local root = aliveRoot(p)
				if root then
					local d = (root.Position - fromPos).Magnitude
					if d == d and (not bestDist or d < bestDist) then
						best, bestRoot, bestDist = p, root, d
					end
				end
			end
		end
		return best, bestRoot
	end
	-- keeps the same target while it is a living enemy, else picks the nearest
	local function trackTarget(state, fromPos)
		if state.target then
			local r = aliveRoot(state.target)
			if r and isEnemy(state.target) then return r, false end
		end
		local p, r = nearestEnemy(fromPos)
		state.target = p
		return r, true
	end

	local BELLY = CFrame.Angles(-math.pi / 2, 0, 0) -- front faces the ground
	local function yawOf(cf)
		local lv = cf.LookVector
		return math.atan2(-lv.X, -lv.Z)
	end

	-- ===== position modes =====
	-- Each mode: start() resets its state, step(dt, root) returns CFrame[, layDown] or nil (nothing to do).
	-- Every active mode is stepped every frame; when several are on, the frames rotate between them.
	local ORBIT = {
		Circle = { radius = 5, height = 0, speed = 100 }, -- speed in studs/second along the circle
		Up = { radius = 2, height = 5, speed = 20 },
	}
	local orbitMethod, tpMethod = "Circle", "Behind"

	local MODES = {
		HairVoid = { -- Y 102829282887, sways left/right 292728373877 (flips every frame)
			void = true,
			start = function(s) s.side = 1 end,
			step = function(s)
				s.side = -s.side
				return CFrame.new(s.side * 292728373877, 102829282887, 0)
			end,
		},
		HairUV = { -- Y 29287282828292872927282728, sways up/down 28272828272828283722872 (flips every frame)
			void = true,
			start = function(s) s.side = 1 end,
			step = function(s)
				s.side = -s.side
				return CFrame.new(0, 29287282828292872927282728 + s.side * 28272828272828283722872, 0)
			end,
		},
		HairCounter = { -- X 73, Z 7, Y from 10000, +1000 every 0.9 ms
			start = function(s) s.y, s.acc = 10000, 0 end,
			step = function(s, dt)
				s.acc += dt
				local n = s.acc // 0.0009
				s.acc -= n * 0.0009
				s.y += n * 1000
				return CFrame.new(73, s.y, 7)
			end,
		},
		HairNebu = { -- Y from 10000, +1000 every 0.9 ms, Z -91 plus +3 -1 +4 -3 +6 repeating (0.4 s each)
			start = function(s, root) s.x, s.y, s.acc, s.t = root.Position.X, 10000, 0, 0 end,
			step = function(s, dt)
				local pattern = { 3, -1, 4, -3, 6 }
				s.acc += dt
				s.t += dt
				local n = s.acc // 0.0009
				s.acc -= n * 0.0009
				s.y += n * 1000
				local i = math.floor(s.t / 0.4) % #pattern + 1
				return CFrame.new(s.x, s.y, -91 + pattern[i])
			end,
		},
		HairOrbit = {
			start = function(s) s.target = nil end,
			step = function(s, dt, root)
				if not inMatch() then return end
				local tRoot, fresh = trackTarget(s, root.Position)
				if not tRoot then return end
				if fresh or not s.angle then
					local back = -tRoot.CFrame.LookVector -- start behind the enemy
					s.angle = math.atan2(back.Z, back.X)
				end
				local cfg = ORBIT[orbitMethod]
				s.angle += (cfg.speed / cfg.radius) * dt
				local c = tRoot.Position
				local pos = c + Vector3.new(math.cos(s.angle) * cfg.radius, cfg.height, math.sin(s.angle) * cfg.radius)
				if cfg.height > 0 then
					return CFrame.lookAt(pos, Vector3.new(c.X, pos.Y, c.Z))
				end
				return CFrame.lookAt(pos, c)
			end,
		},
		HairTP = {
			start = function(s) s.target = nil end,
			step = function(s, _, root)
				if not inMatch() then return end
				local tRoot = trackTarget(s, root.Position)
				if not tRoot then return end
				local ecf = tRoot.CFrame
				if tpMethod == "Behind" then
					return ecf * CFrame.new(0, 0, 5)
				elseif tpMethod == "Under" then
					return ecf * CFrame.new(0, -2, 0)
				end
				return CFrame.new(ecf.Position + Vector3.new(0, 5, 0)) * CFrame.Angles(0, yawOf(ecf), 0) * BELLY, true
			end,
		},
	}
	local MODE_ORDER = { "HairVoid", "HairUV", "HairCounter", "HairNebu", "HairOrbit", "HairTP" }
	local active, states = {}, {}

	-- ===== Anti Aim (rotation, combines with any position mode) =====
	local AA_SPIN_SPEED = 100 -- degrees per second
	local aaMethod, aaOn, spinYaw = "Jitter", false, 0
	local rayParams = RaycastParams.new()
	rayParams.FilterType = Enum.RaycastFilterType.Exclude

	-- ===== character state shared by all modes =====
	local home -- where to return when the last position mode turns off
	local savedHum
	local function setLay(on, spinning)
		local hum = humanoid()
		if not hum then return end
		if (on or spinning) and not (savedHum and savedHum.hum == hum) then
			savedHum = { hum = hum, ps = hum.PlatformStand, ar = hum.AutoRotate }
		end
		if on then
			hum.PlatformStand = true
			hum.AutoRotate = false
		elseif spinning then
			hum.PlatformStand = savedHum.ps
			hum.AutoRotate = false
		elseif savedHum and savedHum.hum == hum then
			hum.PlatformStand = savedHum.ps
			hum.AutoRotate = savedHum.ar
			savedHum = nil
		end
	end
	local function setVoidSafety(on)
		if on then
			getgenv().HairOldFPDH = getgenv().HairOldFPDH or workspace.FallenPartsDestroyHeight
			pcall(function() workspace.FallenPartsDestroyHeight = 0 / 0 end)
		elseif getgenv().HairOldFPDH then
			pcall(function() workspace.FallenPartsDestroyHeight = getgenv().HairOldFPDH end)
		end
	end

	local function anyPosition()
		for _, id in MODE_ORDER do
			if active[id] then return true end
		end
		return false
	end
	local function refreshVoidSafety()
		setVoidSafety(active.HairVoid or active.HairUV)
	end

	local frame = 0
	local driver = RunService.Heartbeat:Connect(function(dt)
		local root = rootPart()
		if not root then return end
		frame += 1

		local results = {}
		for _, id in MODE_ORDER do
			if active[id] then
				local cf, lay = MODES[id].step(states[id], dt, root)
				if cf then table.insert(results, { cf = cf, lay = lay }) end
			end
		end

		local pick = #results > 0 and results[frame % #results + 1] or nil
		local cf = pick and pick.cf
		local lay = pick and pick.lay or false

		if aaOn then
			local pos = cf and cf.Position or root.Position
			if aaMethod == "Spin" then
				spinYaw = (spinYaw + math.rad(AA_SPIN_SPEED) * dt) % (math.pi * 2)
				cf = CFrame.new(pos) * CFrame.Angles(0, spinYaw, 0)
			else -- Jitter: on belly, random direction; on the ground when there is ground below
				if not pick then
					rayParams.FilterDescendantsInstances = { LocalPlayer.Character }
					local hit = workspace:Raycast(pos, Vector3.new(0, -10, 0), rayParams)
					if hit then pos = hit.Position + Vector3.new(0, 0.6, 0) end
				end
				cf = CFrame.new(pos) * CFrame.Angles(0, math.rad(math.random(0, 359)), 0) * BELLY
				lay = true
			end
		end

		setLay(lay, aaOn and aaMethod == "Spin")
		if cf then
			root.AssemblyLinearVelocity = Vector3.zero
			root.CFrame = cf
		end
	end)

	local function setMode(id, on)
		local root = rootPart()
		if on then
			if active[id] then return end
			if not anyPosition() then home = root and root.CFrame end
			states[id] = {}
			MODES[id].start(states[id], root or { Position = Vector3.zero })
			active[id] = true
		else
			if not active[id] then return end
			active[id] = nil
			states[id] = nil
			if not anyPosition() and home then
				if root then
					root.AssemblyLinearVelocity = Vector3.zero
					root.CFrame = home
				end
				home = nil
			end
		end
		refreshVoidSafety()
	end

	LocalPlayer.CharacterAdded:Connect(function()
		home = nil
		savedHum = nil
		task.wait(0.5)
		local root = rootPart()
		if root and anyPosition() then home = root.CFrame end
	end)

	-- ===== UI =====
	local function modeToggle(box, id, text)
		box:AddToggle(id, {
			Text = text,
			Default = false,
			Callback = function(on) setMode(id, on) end,
		})
	end

	local HvHBox = HvHTab:AddLeftGroupbox("HvH")
	modeToggle(HvHBox, "HairVoid", "Void")
	modeToggle(HvHBox, "HairUV", "Unhittable Void")
	modeToggle(HvHBox, "HairCounter", "UE Counter")
	modeToggle(HvHBox, "HairNebu", "Nebu Counter")

	local CombatBox = CombatTab:AddLeftGroupbox("Orbit")
	CombatBox:AddDropdown("HairOrbitMethod", {
		Text = "Method",
		Values = { "Circle", "Up" },
		Default = 1,
		Callback = function(v) if ORBIT[v] then orbitMethod = v end end,
	})
	modeToggle(CombatBox, "HairOrbit", "Orbit enemy")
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

	-- Silent Aim (ragebot): writes to the shared getgenv().HairSA the hook reads
	local SABox = CombatTab:AddLeftGroupbox("Silent Aim")
	SABox:AddToggle("HairSilent", {
		Text = "Silent Aim (through walls)",
		Default = false,
		Callback = function(on) getgenv().HairSA.enabled = on end,
	})
	SABox:AddDropdown("HairSilentTarget", {
		Text = "Target",
		Values = { "Closest", "Low HP" },
		Default = 1,
		Callback = function(v) getgenv().HairSA.method = v end,
	})
	SABox:AddDropdown("HairSilentPart", {
		Text = "Hit part",
		Values = { "Head", "Torso" },
		Default = 1,
		Callback = function(v) getgenv().HairSA.part = v end,
	})
	SABox:AddToggle("HairSilentLog", {
		Text = "Log remotes (find gun remote)",
		Default = false,
		Tooltip = "Turn on, fire your gun once, read F9 console, then set SA_CONFIG in the script",
		Callback = function(on) getgenv().HairSA.log = on end,
	})
	SABox:AddToggle("HairCamAim", {
		Text = "Camera Aim (no hook)",
		Default = false,
		Callback = function(on) getgenv().HairSA.camAim = on end,
	})
	SABox:AddToggle("HairCamHold", {
		Text = "Camera Aim only while firing",
		Default = true,
		Callback = function(on) getgenv().HairSA.camHold = on end,
	})
	SABox:AddToggle("HairHitbox", {
		Text = "Hitbox Head (no hook, no camera)",
		Default = false,
		Callback = function(on) getgenv().HairSA.hitbox = on end,
	})
	SABox:AddSlider("HairHitboxSize", {
		Text = "Head hitbox size",
		Default = 12, Min = 3, Max = 40, Rounding = 0,
		Callback = function(v) getgenv().HairSA.hitboxSize = v end,
	})
	SABox:AddLabel("Gun remote/args not measured.")
	SABox:AddLabel("Auto mode or set SA_CONFIG.")

	local TPBox = CombatTab:AddRightGroupbox("TP")
	TPBox:AddDropdown("HairTPMethod", {
		Text = "Method",
		Values = { "Behind", "Under", "Up" },
		Default = 1,
		Callback = function(v) tpMethod = v end,
	})
	modeToggle(TPBox, "HairTP", "TP to enemy")
	TPBox:AddLabel("Behind: 5 studs behind back")
	TPBox:AddLabel("Under: 2 studs under")
	TPBox:AddLabel("Up: 5 studs above, on belly")

	local AABox = HvHTab:AddRightGroupbox("Anti Aim")
	AABox:AddDropdown("HairAAMethod", {
		Text = "Method",
		Values = { "Jitter", "Spin" },
		Default = 1,
		Callback = function(v) aaMethod = v end,
	})
	AABox:AddToggle("HairAA", {
		Text = "Anti Aim",
		Default = false,
		Callback = function(on) aaOn = on end,
	})
	HvHBox:AddLabel("All switches can be on together;")
	HvHBox:AddLabel("position modes take turns each frame")

	Library:OnUnload(function()
		menuUnloaded = true
		aaOn = false
		if getgenv().HairSA then getgenv().HairSA.hitbox = false end
		if type(getgenv().HairHitboxRestore) == "function" then pcall(getgenv().HairHitboxRestore) end
		for _, id in MODE_ORDER do setMode(id, false) end
		driver:Disconnect()
		setLay(false, false)
		setVoidSafety(false)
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
	-- paths are relative to the executor's workspace folder (Delta: Delta/Workspace, others: workspace)
	local canFiles = writefile and readfile and listfiles and isfile
	local function ensureFolder(path)
		local exists = false
		if isfolder then
			local ok, r = pcall(isfolder, path)
			exists = ok and r
		end
		if not exists and makefolder then
			pcall(makefolder, path)
		end
	end
	ensureFolder(CFG_ROOT)
	ensureFolder(CFG_DIR)

	local function listConfigs()
		local names = {}
		if not canFiles then return names end
		local ok, files = pcall(listfiles, CFG_DIR)
		if not ok or type(files) ~= "table" then return names end
		for _, path in files do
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
		ensureFolder(CFG_ROOT)
		ensureFolder(CFG_DIR)
		local ok, err = pcall(writefile, CFG_DIR .. "/" .. name .. ".json", HttpService:JSONEncode(data))
		if not ok then return false, tostring(err) end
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
	CfgBox:AddButton({
		Text = "Delete selected",
		DoubleClick = true,
		Tooltip = "Click twice to delete",
		Func = function()
			local name = getgenv().Options.HairCfgList.Value
			local path = CFG_DIR .. "/" .. tostring(name) .. ".json"
			if not canFiles or not delfile then
				Library:Notify("Delete failed: executor has no delfile")
			elseif not validName(name) or not isfile(path) then
				Library:Notify("Delete failed: config not found")
			else
				delfile(path)
				refresh()
				Library:Notify("Deleted " .. name)
			end
		end,
	})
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

-- rivals AC bypass
task.spawn(function()
	local ok, err = pcall(function()
		loadstring(game:HttpGet("https://raw.githubusercontent.com/justesereikaite-ui/l/7bf949bfdba1930993af38928ccf25b54884361c/bypass.lua"))()
	end)
	if not ok then
		warn("[HairButton] bypass failed: " .. tostring(err))
	end
end)
