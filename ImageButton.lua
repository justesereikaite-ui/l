-- Executor script. Downloads the image from GitHub and loads it as a custom asset.
-- Needs: game:HttpGet, writefile, getcustomasset (or getsynasset).
-- re-execute safety: shut down the previous run (its drivers, menu, ragebot)
pcall(function()
	local prev = getgenv().HairShutdown
	if type(prev) == "function" then prev() end
end)
getgenv().HairShutdown = nil
pcall(function()
	if getgenv().HairRBConn then getgenv().HairRBConn:Disconnect() end
end)
getgenv().HairRBConn = nil
getgenv().HairRBBound = nil

local URL = "https://raw.githubusercontent.com/justesereikaite-ui/l/claude/admiring-turing-2jljxv/assets/button_image.png"
local FILE = "hair_button.png"
local SOUND_URL = "https://raw.githubusercontent.com/justesereikaite-ui/l/claude/admiring-turing-2jljxv/assets/click.mp3"
local SOUND_FILE = "hair_button_click.mp3"

-- ===== shared team check (used by TP, Orbit, Ragebot) =====
-- Rivals' team marker is NOT measured. This tries every common marker in order
-- and uses the first one both players have. If none is found, everyone counts
-- as an enemy (old behaviour). Use "Log teams" in the Combat tab to see which
-- marker your build actually uses.
-- Every team-ish signal a player carries: real Team, TeamColor, every attribute
-- on the player and character, and leaderstats. We don't guess the field name;
-- we read them all and let the resolver find which one splits the teams.
local function hairSignals(p)
	local t = {}
	pcall(function()
		if typeof(p) ~= "Instance" or not p:IsA("Player") then return end
		if p.Team then t["Team"] = p.Team.Name end
		if p.Neutral == false then t["TeamColor"] = tostring(p.TeamColor) end
		for k, v in pairs(p:GetAttributes()) do t["a:" .. k] = tostring(v) end
		local char = p.Character
		if char then
			for k, v in pairs(char:GetAttributes()) do t["c:" .. k] = tostring(v) end
		end
		local ls = p:FindFirstChild("leaderstats")
		if ls then
			for _, c in ipairs(ls:GetChildren()) do
				pcall(function() t["l:" .. c.Name] = tostring(c.Value) end)
			end
		end
	end)
	return t
end

-- single readable key for logging/fallback
local function hairTeamKey(p)
	local s = hairSignals(p)
	return s["Team"] and ("Team=" .. s["Team"]) or (s["TeamColor"] and ("Color=" .. s["TeamColor"])) or nil
end

-- LIVE auto-resolver: finds the field that splits the current players into
-- teams. In a team mode (4+ players) the real team field has exactly 2 values
-- and your value is shared with a teammate; junk fields (names, ids) don't.
-- Cached ~1s so it re-checks as the match changes. Returns the field name or nil.
local hairField, hairFieldAt = nil, 0
local function hairPickField()
	local Players = game:GetService("Players")
	local lp = Players.LocalPlayer
	local players = Players:GetPlayers()
	if not lp or #players < 3 then return nil end -- need teammates to tell teams apart
	local data = {}
	for _, p in ipairs(players) do data[p] = hairSignals(p) end
	local lpSig = data[lp]
	if not lpSig then return nil end
	for field, lpVal in pairs(lpSig) do
		local groups, ok = {}, true
		for _, p in ipairs(players) do
			local v = data[p][field]
			if v == nil then ok = false break end
			groups[v] = (groups[v] or 0) + 1
		end
		if ok then
			local distinct = 0
			for _ in pairs(groups) do distinct += 1 end
			-- real team field: 2 sides, and your side has at least one teammate
			if distinct == 2 and groups[lpVal] and groups[lpVal] >= 2 then
				return field
			end
		end
	end
	return nil
end

-- ===== map / arena detection =====
-- Raycast straight down from a player's body; the floor it hits belongs to a map.
-- The map is that floor's top-level ancestor under workspace. Players standing on
-- a different map are in a different match and are never targeted. Last known map
-- is kept per player, so it still works while you are teleported into the void.
local hairArenaCache = {} -- [player] = { map = Instance, at = os.clock() }
local function hairTopModel(inst)
	-- chain from workspace down to the floor part
	local chain = {}
	local cur = inst
	while cur and cur ~= workspace do
		table.insert(chain, 1, cur)
		cur = cur.Parent
	end
	if cur ~= workspace then return nil end
	-- skip container folders (workspace.Maps / Arenas …): the arena is the first
	-- ancestor that is not a Folder
	for _, a in chain do
		if not a:IsA("Folder") then return a end
	end
	return chain[1]
end
local function hairMapOf(p)
	local c = hairArenaCache[p]
	local now = os.clock()
	if c and now - c.at < 0.5 then return c.map end
	local map = c and c.map or nil
	local char = p.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if root then
		local pos = root.Position
		if pos.Magnitude < 1e6 then -- skip while in the void; keep last known map
			local params = RaycastParams.new()
			params.FilterType = Enum.RaycastFilterType.Exclude
			local ex = {}
			for _, pl in game:GetService("Players"):GetPlayers() do
				if pl.Character then ex[#ex + 1] = pl.Character end
			end
			params.FilterDescendantsInstances = ex
			local hit = workspace:Raycast(pos, Vector3.new(0, -500, 0), params)
			if hit and hit.Instance then
				local top = hit.Instance == workspace.Terrain and workspace.Terrain or hairTopModel(hit.Instance)
				if top then map = top end
			end
		end
	end
	hairArenaCache[p] = { map = map, at = now }
	return map
end
game:GetService("Players").PlayerRemoving:Connect(function(p) hairArenaCache[p] = nil end)
local function hairSameMap(p)
	local lp = game:GetService("Players").LocalPlayer
	local a, b = hairMapOf(lp), hairMapOf(p)
	if not a or not b then return true end -- unknown: don't block
	return a == b
end
getgenv().HairMapOf = hairMapOf

local function hairIsEnemy(p)
	local lp = game:GetService("Players").LocalPlayer
	if not lp or p == lp then return false end
	local okMap, same = pcall(hairSameMap, p)
	if okMap and not same then return false end -- other map = other match
	-- 1) Roblox Teams are authoritative (the dumped mod for this game reads them):
	--    same Team = teammate, different Team = enemy.
	if lp.Team then
		-- you are on a team: only players on a DIFFERENT team are enemies;
		-- players with no team are not in your match
		return p.Team ~= nil and p.Team ~= lp.Team
	end
	-- 2) else the live resolver: find the field that splits players into sides.
	local now = os.clock()
	if now - hairFieldAt > 1 then
		hairField = hairPickField()
		hairFieldAt = now
	end
	if hairField then
		local a = hairSignals(lp)[hairField]
		local b = hairSignals(p)[hairField]
		if a ~= nil and b ~= nil then return a ~= b end
	end
	-- 3) TeamColor if set
	local ka, kb = hairTeamKey(lp), hairTeamKey(p)
	if ka and kb then return ka ~= kb end
	-- 4) no team data at all: every other player is an enemy (range limit keeps
	--    it to your own arena)
	return true
end
getgenv().HairIsEnemy = hairIsEnemy
getgenv().HairTeamField = function() return hairField end
warn("[HAIR] 1 team ok")

getgenv().HairLogTeams = function()
	local Players = game:GetService("Players")
	local lp = Players.LocalPlayer
	hairField = hairPickField()
	hairFieldAt = os.clock()
	print(("[TEAM] detected team field: %s"):format(tostring(hairField)))
	local mine = hairField and hairSignals(lp)[hairField] or nil
	print(("[TEAM] you (%s): %s"):format(lp.Name, tostring(mine)))
	for _, p in Players:GetPlayers() do
		if p ~= lp then
			local v = hairField and hairSignals(p)[hairField] or nil
			print(("[TEAM] %s: value=%s  enemy=%s"):format(p.Name, tostring(v), tostring(hairIsEnemy(p))))
		end
	end
	print("[TEAM] If enemy is wrong, paste this whole block to Adele.")
end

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
warn("[HAIR] 2 button ok")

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
pcall(function()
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
		pcall(function()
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
	end)
end)

-- ============================================================
-- Ragebot — picks the best enemy, void-spams to stay unhittable,
-- and fires at the head through walls. No metamethod hook.
--
-- UNKNOWN GAME VALUE: the gun's fire remote and its argument
-- layout are NOT measured. Everything else works now; the actual
-- trigger pull is gated below. To enable firing:
--   1. Press "List remotes" in the Ragebot box, read F9, find the
--      gun's RemoteEvent/RemoteFunction path.
--   2. Fill RAGE_CONFIG.firePath and RAGE_CONFIG.buildArgs.
-- Until then the ragebot aims + void-spams but cannot shoot, and
-- warns once in the console.
-- ============================================================
local RAGE_CONFIG = {
	firePath = nil,   -- path to the fire remote under ReplicatedStorage, e.g. {"Remotes","FireGun"}
	method = "FireServer", -- "FireServer" or "InvokeServer"
	-- returns the arguments to send, aimed at the head. headPart is a BasePart,
	-- originPos is your shot origin (Vector3). Shape this to your gun's remote.
	buildArgs = nil,  -- function(headPart, originPos) return headPart, headPart.Position end
}

pcall(function()
	local Players = game:GetService("Players")
	local RunService = game:GetService("RunService")
	local ReplicatedStorage = game:GetService("ReplicatedStorage")
	local LocalPlayer = Players.LocalPlayer

	local RB = getgenv().HairRB or {}
	RB.enabled = RB.enabled or false
	RB.method = RB.method or "Closest"  -- "Closest" | "Low HP"
	RB.part = RB.part or "Head"
	RB.attempts = RB.attempts or 1      -- ragebot_shoot_attempts
	RB.fireRate = RB.fireRate or 15     -- shots/second cap (uncalibrated)
	RB.voidSpam = RB.voidSpam or false  -- hide in the void while firing
	RB.config = RAGE_CONFIG
	RB.warned = false
	getgenv().HairRB = RB

	local function isEnemy(p)
		return getgenv().HairIsEnemy(p)
	end

	local function myRoot()
		local char = LocalPlayer.Character
		return char and char:FindFirstChild("HumanoidRootPart")
	end

	local function partOf(char, want)
		if want == "Torso" then
			return char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso") or char:FindFirstChild("HumanoidRootPart")
		end
		return char:FindFirstChild("Head") or char:FindFirstChild("HumanoidRootPart")
	end

	-- best enemy by priority mode; through walls (no LOS)
	local function getTarget()
		local root = myRoot()
		local fromPos = root and root.Position or Vector3.zero
		local maxR = tonumber(getgenv().HairMaxRange) or 0
		local best, bestScore, bestPart
		for _, p in Players:GetPlayers() do
			if isEnemy(p) then
				local char = p.Character
				local hum = char and char:FindFirstChildOfClass("Humanoid")
				local part = char and partOf(char, RB.part)
				if hum and part and hum.Health > 0 then
					local dist = (part.Position - fromPos).Magnitude
					if true then
						local score = (RB.method == "Low HP") and hum.Health or dist
						if score == score and (not bestScore or score < bestScore) then
							best, bestScore, bestPart = p, score, part
						end
					end
				end
			end
		end
		if best then return { player = best, part = bestPart } end
	end

	local function resolveRemote()
		local cfg = RB.config
		if not cfg.firePath or not cfg.buildArgs then return nil end
		local node = ReplicatedStorage
		for _, name in ipairs(cfg.firePath) do
			node = node and node:FindFirstChild(name)
		end
		return node
	end

	local lastFire = 0
	local function tryFire(target)
		local remote = resolveRemote()
		if not remote then
			if not RB.warned then
				RB.warned = true
				warn("[HairButton] ragebot: set RAGE_CONFIG.firePath and buildArgs to fire (use List remotes)")
			end
			return
		end
		local cd = 1 / math.max(RB.fireRate, 1)
		if os.clock() - lastFire < cd then return end
		lastFire = os.clock()
		local root = myRoot()
		local origin = root and root.Position or target.part.Position
		for _ = 1, math.max(RB.attempts, 1) do
			local okA, args = pcall(function() return table.pack(RB.config.buildArgs(target.part, origin)) end)
			if okA and args then
				pcall(function()
					if RB.config.method == "InvokeServer" then
						remote:InvokeServer(table.unpack(args, 1, args.n))
					else
						remote:FireServer(table.unpack(args, 1, args.n))
					end
				end)
			end
		end
	end

	-- void-spam hide: teleport body far away while the ragebot fires
	local VOID_Y = -500000
	local returnCF
	local function hide()
		local root = myRoot()
		if not root then return end
		if not returnCF then returnCF = root.CFrame end
		root.AssemblyLinearVelocity = Vector3.zero
		root.CFrame = CFrame.new(0, VOID_Y, 0)
	end
	local function unhide()
		local root = myRoot()
		if root and returnCF then
			root.AssemblyLinearVelocity = Vector3.zero
			root.CFrame = returnCF
		end
		returnCF = nil
	end

	if not getgenv().HairRBBound then
		local okBind = pcall(function()
			getgenv().HairRBConn = RunService.Heartbeat:Connect(function()
				pcall(function()
					local st = getgenv().HairRB
					if not st or not st.enabled then
						if returnCF then unhide() end
						return
					end
					local okT, target = pcall(getTarget)
					if not okT or not target then
						if st.voidSpam and returnCF then unhide() end
						return
					end
					pcall(tryFire, target)
					if st.voidSpam then hide() elseif returnCF then unhide() end
				end)
			end)
		end)
		if okBind then getgenv().HairRBBound = true end
	end

	-- no-hook helper: list every remote under ReplicatedStorage to find the gun
	getgenv().HairListRemotes = function()
		local n = 0
		for _, obj in ipairs(ReplicatedStorage:GetDescendants()) do
			if obj:IsA("RemoteEvent") or obj:IsA("RemoteFunction") then
				n += 1
				print(("[REMOTE] %s  (%s)"):format(obj:GetFullName(), obj.ClassName))
			end
		end
		print(("[REMOTE] %d remotes under ReplicatedStorage"):format(n))
	end
end)
warn("[HAIR] 3 ragebot ok")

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
	-- Team check lives at file scope (getgenv().HairIsEnemy): tries every common
	-- team marker so teammates are not targeted. "Log teams" prints what it finds.
	local function isEnemy(p)
		return getgenv().HairIsEnemy(p)
	end
	local function aliveRoot(p)
		local char = p.Character
		if not char then return end
		local hum = char:FindFirstChildOfClass("Humanoid")
		local root = char:FindFirstChild("HumanoidRootPart")
		if not hum or not root or hum.Health <= 0 then return end
		return root
	end
	local function nearestEnemy()
		-- not closest: every valid enemy in your match; lowest HP wins (1v1 = your opponent)
		local best, bestRoot, bestHP
		for _, p in Players:GetPlayers() do
			if p ~= LocalPlayer then
				local okE, en = pcall(isEnemy, p)
				if okE and en then
					local root = aliveRoot(p)
					local hum = root and p.Character:FindFirstChildOfClass("Humanoid")
					if hum and (not bestHP or hum.Health < bestHP) then
						best, bestRoot, bestHP = p, root, hum.Health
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
		local p, r = nearestEnemy()
		state.target = p
		getgenv().HairCurTarget = p and p.Name or nil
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

	-- Stable reference point for target picking. When a teleport mode (UE Counter,
	-- Void, …) has moved your body far away, "closest enemy" measured from your
	-- current position is meaningless, so Orbit/TP pick from aimFrom instead: the
	-- position you were at before any teleport mode moved you (the driver sets it).
	local aimFrom
	local function pickFrom(root)
		return aimFrom or (root and root.Position) or Vector3.zero
	end

	local MODES = {
		HairVoid = { -- Void: Y 102829282887, sways left/right 292728373877
			void = true,
			start = function(s) s.side = 1 end,
			step = function(s)
				s.side = -s.side
				return CFrame.new(s.side * 292728373877, 102829282887, 0)
			end,
		},
		HairUV = { -- Unhittable Void: Y 29287282828292872927282728, sways up/down 28272828272828283722872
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
				local tRoot, fresh = trackTarget(s, pickFrom(root))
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
				local tRoot = trackTarget(s, pickFrom(root))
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
			pcall(function() workspace.FallenPartsDestroyHeight = -2e6 end) -- finite, below our clamped void (NaN here crashes mobile)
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
		-- never let a bad frame escape: one pcall around the whole body
		pcall(function()
			local root = rootPart()
			if not root then return end
			frame += 1

			-- stable aim origin: where you'd be without any teleport mode.
			-- home is set when the first position mode turns on; if nothing has
			-- teleported you yet, use your live position.
			aimFrom = (home and home.Position) or root.Position

			local results = {}
			for _, id in MODE_ORDER do
				if active[id] then
					local okStep, cf, lay = pcall(MODES[id].step, states[id], dt, root)
					if okStep and cf then table.insert(results, { cf = cf, lay = lay }) end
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
				-- CRASH GUARD: Roblox's engine hard-crashes on huge positions (well before
				-- float32 overflow) and on NaN/inf; no pcall catches it. Cap every
				-- teleport at 1e9 and drop non-finite values.
				local pow = 6
				pcall(function() pow = tonumber(getgenv().Options.HairVoidPow.Value) or 6 end)
				if pow ~= pow then pow = 6 end
				local MAX = 10 ^ math.clamp(pow, 3, 26)
				local function sane(x)
					if x ~= x or x == math.huge or x == -math.huge then return 0 end
					return math.clamp(x, -MAX, MAX)
				end
				local p = cf.Position
				cf = cf - p + Vector3.new(sane(p.X), sane(p.Y), sane(p.Z))
				root.AssemblyLinearVelocity = Vector3.zero
				root.CFrame = cf
			end
		end)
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
	HvHBox:AddSlider("HairVoidPow", {
		Text = "Void max distance (10^x)",
		Default = 6, Min = 3, Max = 26, Rounding = 0,
		Callback = function(v) getgenv().HairVoidPow = v end,
	})
	getgenv().HairVoidPow = 6 -- reset each run; the slider is the only source
	HvHBox:AddLabel("6 = safe. Higher = farther; crashes = too high")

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
			-- show which marker the shared check is using, via the local player's key
			local key = select(2, pcall(function()
				return (LocalPlayer.Team and ("team:" .. LocalPlayer.Team.Name)) or "none (all = enemy)"
			end))
			pcall(teamLabel.SetText, teamLabel, "Teams: " .. tostring(key))
			task.wait(1)
		end
	end)
	getgenv().HairMaxRange = 0
	getgenv().HairCurTarget = nil
	local tgtLabel = CombatBox:AddLabel("Target: -")
	task.spawn(function()
		while not menuUnloaded do
			pcall(tgtLabel.SetText, tgtLabel, "Target: " .. tostring(getgenv().HairCurTarget or "none"))
			task.wait(0.3)
		end
	end)


	local RageBox = CombatTab:AddLeftGroupbox("Ragebot")
	RageBox:AddToggle("HairRage", {
		Text = "Ragebot",
		Default = false,
		Callback = function(on) getgenv().HairRB.enabled = on end,
	})
	RageBox:AddDropdown("HairRageTarget", {
		Text = "Priority",
		Values = { "Closest", "Low HP" },
		Default = 1,
		Callback = function(v) getgenv().HairRB.method = v end,
	})
	RageBox:AddDropdown("HairRagePart", {
		Text = "Hit part",
		Values = { "Head", "Torso" },
		Default = 1,
		Callback = function(v) getgenv().HairRB.part = v end,
	})
	RageBox:AddSlider("HairRageAttempts", {
		Text = "Shoot attempts",
		Default = 1, Min = 1, Max = 10, Rounding = 0,
		Callback = function(v) getgenv().HairRB.attempts = v end,
	})
	RageBox:AddSlider("HairRageRate", {
		Text = "Fire rate (uncalibrated)",
		Default = 15, Min = 1, Max = 60, Rounding = 0,
		Callback = function(v) getgenv().HairRB.fireRate = v end,
	})
	RageBox:AddToggle("HairRageVoid", {
		Text = "Void spam (hide while firing)",
		Default = false,
		Callback = function(on) getgenv().HairRB.voidSpam = on end,
	})
	RageBox:AddButton("List remotes", function()
		if type(getgenv().HairListRemotes) == "function" then getgenv().HairListRemotes() end
	end)
	RageBox:AddLabel("Gun remote not measured.")
	RageBox:AddLabel("Set RAGE_CONFIG to fire.")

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

	getgenv().HairShutdown = function()
		pcall(function() Library:Unload() end)
	end
	Library:OnUnload(function()
		menuUnloaded = true
		aaOn = false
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
warn("[HAIR] 4 menu ok")

button.MouseButton1Click:Connect(function()
	if Library then
		Library:Toggle()
	end
end)

warn("[HAIR] 5 before crosshair")
-- crosshair
task.spawn(function()
	local ok, err = pcall(function()
		loadstring(game:HttpGet("https://raw.githubusercontent.com/justesereikaite-ui/l/82f775a42153aa1b72588b58a9a91f2cabd7939a/crosshair.lua"))()
	end)
	if not ok then
		warn("[HairButton] crosshair failed: " .. tostring(err))
	end
end)
warn("[HAIR] 6 all loaded")
