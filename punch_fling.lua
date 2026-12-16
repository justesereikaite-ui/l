-- Punch Fling: small "Punch" button. Press it and you throw a punch: for a short window your
-- fists fling anyone they touch, and you lunge at the nearest player in range.
-- Client-side Roblox script, meant to run through an executor's loadstring.
-- Plain Lua 5.1 / Luau compatible syntax.

local CONFIG = {
	POWER = 450,          -- studs/s launched at the target. UNCALIBRATED: tune per game.
	UP_BIAS = 0.45,       -- 0..1, how much of the launch is upward.
	BURST_TIME = 0.12,    -- seconds your root is driven into the target so the contact transfers momentum.
	PER_TARGET_COOLDOWN = 0.6,
	PUNCH_KEY = Enum.KeyCode.P,
	PUNCH_WINDOW = 0.5,   -- seconds after pressing during which a fist touch flings.
	LUNGE_RANGE = 14,     -- studs; nearest player within this gets lunged at.
	LUNGE_SPEED = 60,     -- studs/s toward the target. UNCALIBRATED.
	LUNGE_TIME = 0.15,
}

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local LocalPlayer = Players.LocalPlayer

-- Re-execution guard: tear down the previous instance.
local ENV_KEY = "__PunchFlingCleanup"
local genv = (getgenv and getgenv()) or _G
if genv[ENV_KEY] then
	pcall(genv[ENV_KEY])
end

local connections = {}
local gui
local punchUntil = 0
local lastHit = {}      -- [Model] = os.clock() of last fling
local bursting = false

local function track(conn)
	connections[#connections + 1] = conn
	return conn
end

local function getRoot(model)
	return model and (model:FindFirstChild("HumanoidRootPart") or model:FindFirstChild("Torso"))
end

-- R15 hands and R6 arms.
local FIST_NAMES = { "LeftHand", "RightHand", "Left Arm", "Right Arm" }

local function fling(targetModel, targetRoot)
	local myChar = LocalPlayer.Character
	local myRoot = getRoot(myChar)
	if not myRoot or bursting then return end

	local flat = Vector3.new(targetRoot.Position.X - myRoot.Position.X, 0, targetRoot.Position.Z - myRoot.Position.Z)
	if flat.Magnitude < 0.01 then
		flat = myRoot.CFrame.LookVector
	end
	local dir = (flat.Unit * (1 - CONFIG.UP_BIAS) + Vector3.new(0, CONFIG.UP_BIAS, 0)).Unit
	local velocity = dir * CONFIG.POWER

	-- Direct write: takes effect when the target part is simulated by us (network ownership).
	pcall(function()
		targetRoot.AssemblyLinearVelocity = velocity
	end)

	-- Contact transfer: drive our own root through the target for a moment, then stop.
	-- Our character is client-simulated, so this replicates to the server and to the target.
	bursting = true
	local endTime = os.clock() + CONFIG.BURST_TIME
	local conn
	conn = RunService.Heartbeat:Connect(function()
		if os.clock() >= endTime or not myRoot.Parent or not targetRoot.Parent then
			conn:Disconnect()
			if myRoot.Parent then
				myRoot.AssemblyLinearVelocity = Vector3.new()
				myRoot.AssemblyAngularVelocity = Vector3.new()
			end
			bursting = false
			return
		end
		myRoot.AssemblyLinearVelocity = velocity
	end)
	track(conn)
end

local function onFistTouched(hit)
	if os.clock() > punchUntil then return end
	local model = hit:FindFirstAncestorOfClass("Model")
	if not model or model == LocalPlayer.Character then return end
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then return end
	local root = getRoot(model)
	if not root then return end

	local now = os.clock()
	if lastHit[model] and now - lastHit[model] < CONFIG.PER_TARGET_COOLDOWN then return end
	lastHit[model] = now
	fling(model, root)
end

local fistConns = {}
local function bindFists(char)
	for _, c in ipairs(fistConns) do c:Disconnect() end
	fistConns = {}
	lastHit = {}
	for _, name in ipairs(FIST_NAMES) do
		local part = char:WaitForChild(name, 5)
		if part then
			fistConns[#fistConns + 1] = part.Touched:Connect(onFistTouched)
		end
	end
end

-- GUI
local function parentGui(g)
	local ok = pcall(function()
		if gethui then g.Parent = gethui() else g.Parent = game:GetService("CoreGui") end
	end)
	if not ok or not g.Parent then
		g.Parent = LocalPlayer:WaitForChild("PlayerGui")
	end
end

local function nearestTarget(myRoot)
	local best, bestDist
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= LocalPlayer and plr.Character then
			local hum = plr.Character:FindFirstChildOfClass("Humanoid")
			local root = getRoot(plr.Character)
			if hum and hum.Health > 0 and root then
				local d = (root.Position - myRoot.Position).Magnitude
				if d <= CONFIG.LUNGE_RANGE and (not bestDist or d < bestDist) then
					best, bestDist = root, d
				end
			end
		end
	end
	return best
end

local function punch()
	local myRoot = getRoot(LocalPlayer.Character)
	if not myRoot then return end
	punchUntil = os.clock() + CONFIG.PUNCH_WINDOW
	local target = nearestTarget(myRoot)
	if not target then return end
	local endTime = os.clock() + CONFIG.LUNGE_TIME
	local conn
	conn = RunService.Heartbeat:Connect(function()
		if bursting or os.clock() >= endTime or not myRoot.Parent or not target.Parent then
			conn:Disconnect()
			return
		end
		local flat = Vector3.new(target.Position.X - myRoot.Position.X, 0, target.Position.Z - myRoot.Position.Z)
		if flat.Magnitude > 0.01 then
			local v = flat.Unit * CONFIG.LUNGE_SPEED
			myRoot.AssemblyLinearVelocity = Vector3.new(v.X, myRoot.AssemblyLinearVelocity.Y, v.Z)
		end
	end)
	track(conn)
end

gui = Instance.new("ScreenGui")
gui.Name = "PunchFling"
gui.ResetOnSpawn = false
parentGui(gui)

local btn = Instance.new("TextButton")
btn.Name = "Punch"
btn.Size = UDim2.fromOffset(86, 24)
btn.Position = UDim2.new(1, -96, 0, 10)
btn.BackgroundColor3 = Color3.fromRGB(35, 35, 40)
btn.BorderSizePixel = 0
btn.TextColor3 = Color3.new(1, 1, 1)
btn.Font = Enum.Font.GothamBold
btn.TextSize = 12
btn.Text = "Punch"
btn.AutoButtonColor = true
btn.Parent = gui
local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 5)
corner.Parent = btn

-- Drag the button to move it; a press that barely moves counts as a click and punches.
local DRAG_THRESHOLD = 5 -- pixels
local dragging, dragStart, startPos, moved = false, nil, nil, false

local function isPointer(input)
	return input.UserInputType == Enum.UserInputType.MouseButton1
		or input.UserInputType == Enum.UserInputType.Touch
end

track(btn.InputBegan:Connect(function(input)
	if isPointer(input) then
		dragging, moved = true, false
		dragStart, startPos = input.Position, btn.Position
	end
end))

track(UserInputService.InputChanged:Connect(function(input)
	if not dragging then return end
	if input.UserInputType ~= Enum.UserInputType.MouseMovement
		and input.UserInputType ~= Enum.UserInputType.Touch then return end
	local delta = input.Position - dragStart
	if not moved and delta.Magnitude < DRAG_THRESHOLD then return end
	moved = true
	btn.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X,
		startPos.Y.Scale, startPos.Y.Offset + delta.Y)
end))

track(UserInputService.InputEnded:Connect(function(input)
	if dragging and isPointer(input) then
		dragging = false
		if not moved then punch() end
	end
end))
track(UserInputService.InputBegan:Connect(function(input, processed)
	if not processed and input.KeyCode == CONFIG.PUNCH_KEY then
		punch()
	end
end))

track(LocalPlayer.CharacterAdded:Connect(bindFists))
if LocalPlayer.Character then
	task.spawn(bindFists, LocalPlayer.Character)
end

genv[ENV_KEY] = function()
	punchUntil = 0
	for _, c in ipairs(connections) do pcall(function() c:Disconnect() end) end
	for _, c in ipairs(fistConns) do pcall(function() c:Disconnect() end) end
	if gui then gui:Destroy() end
	genv[ENV_KEY] = nil
end
