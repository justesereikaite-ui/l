-- 3D blue tactical viewmodel arms built from Parts, locked to the camera (client-side Luau).
-- Original design: blue sleeves, long navy fingerless gloves with an angular shard pattern.
-- HIDE_GAME_ARMS uses name guesses; Rivals' real viewmodel part names are NOT measured.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local CONFIG = {
	TOGGLE_KEY = Enum.KeyCode.F6,
	HIDE_GAME_ARMS = true,
	GAME_ARM_PATTERNS = { "arm", "hand", "sleeve", "glove" }, -- UNVERIFIED for Rivals
	ARM_SPREAD = 1.15,   -- studs from screen center to each shoulder
	ARM_DROP   = 1.35,   -- studs below the camera
	ARM_PITCH  = 14,     -- degrees, arms angled up toward center
	ARM_YAW    = 6,      -- degrees, arms angled inward
	SLEEVE = Color3.fromRGB(40, 90, 200),
	SLEEVE_DARK = Color3.fromRGB(26, 58, 140),
	TRIM   = Color3.fromRGB(95, 242, 208),
	SKIN   = Color3.fromRGB(232, 181, 146),
	GLOVE_NAVY = Color3.fromRGB(20, 24, 52),
	PALM   = Color3.fromRGB(70, 170, 235),
	STUD   = Color3.fromRGB(225, 230, 240),
}

-- Angular shard pattern on the top of the glove (original layout).
local B, C, P, W = Color3.fromRGB(40, 110, 230), Color3.fromRGB(80, 200, 245), Color3.fromRGB(240, 90, 130), Color3.fromRGB(230, 235, 245)
local SHARDS = {
	{ -0.06, 0.163, -1.98, 30, 0.07, 0.2, B },
	{ 0.06, 0.163, -2.02, -40, 0.05, 0.16, C },
	{ 0.0, 0.163, -2.17, 65, 0.04, 0.22, P },
	{ -0.07, 0.163, -2.3, -20, 0.06, 0.14, W },
	{ 0.07, 0.163, -2.28, 15, 0.06, 0.18, B },
	{ -0.1, 0.088, -2.45, 50, 0.08, 0.16, C },
	{ 0.05, 0.088, -2.47, -30, 0.1, 0.12, B },
	{ -0.02, 0.088, -2.6, 75, 0.04, 0.24, P },
	{ 0.11, 0.088, -2.62, 25, 0.06, 0.12, C },
	{ -0.1, 0.088, -2.68, -55, 0.05, 0.12, W },
	{ 0.03, 0.088, -2.7, 10, 0.08, 0.06, B },
}

local camera = workspace.CurrentCamera
local model = Instance.new("Model")
model.Name = "BlueTacticalArms"
local parts = {} -- { part, offset }

local function addPart(size, offset, color, material, shape)
	local p = Instance.new("Part")
	p.Size = size
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	if shape then p.Shape = shape end
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Parent = model
	table.insert(parts, { p, offset })
end

local CYL_Z = CFrame.Angles(0, math.rad(90), 0) -- Cylinder axis is X; turn it to run along Z

local function buildArm(side) -- side: 1 = right, -1 = left
	local root = CFrame.new(side * CONFIG.ARM_SPREAD, -CONFIG.ARM_DROP, 0.3)
		* CFrame.Angles(math.rad(CONFIG.ARM_PITCH), side * math.rad(CONFIG.ARM_YAW), 0)
	local function at(x, y, z) return root * CFrame.new(x * side, y, z) end

	-- Sleeve with a darker seam panel
	addPart(Vector3.new(1.7, 0.46, 0.46), at(0, 0, -0.85) * CYL_Z, CONFIG.SLEEVE, Enum.Material.Fabric, Enum.PartType.Cylinder)
	addPart(Vector3.new(0.08, 0.06, 1.5), at(0.2, 0.17, -0.85), CONFIG.SLEEVE_DARK)
	-- Long fingerless glove: navy cuff with studs, covered forearm, shard pattern, light palm
	addPart(Vector3.new(0.3, 0.44, 0.44), at(0, 0, -1.78) * CYL_Z, CONFIG.GLOVE_NAVY, Enum.Material.Fabric, Enum.PartType.Cylinder)
	for i = -1, 1 do
		addPart(Vector3.new(0.05, 0.05, 0.05), at(i * 0.11, 0.215, -1.78) * CFrame.Angles(0, math.rad(45), 0), CONFIG.STUD, Enum.Material.Metal)
	end
	addPart(Vector3.new(0.5, 0.32, 0.32), at(0, 0, -2.15) * CYL_Z, CONFIG.GLOVE_NAVY, Enum.Material.Fabric, Enum.PartType.Cylinder)
	addPart(Vector3.new(0.36, 0.17, 0.4), at(0, 0, -2.55), CONFIG.GLOVE_NAVY, Enum.Material.Fabric)
	addPart(Vector3.new(0.34, 0.02, 0.38), at(0, -0.09, -2.55), CONFIG.PALM, Enum.Material.Fabric)
	for _, sh in ipairs(SHARDS) do -- { x, y, z, yawDeg, width, length, color }
		addPart(Vector3.new(sh[5], 0.012, sh[6]), at(sh[1], sh[2], sh[3]) * CFrame.Angles(0, math.rad(sh[4]) * side, 0), sh[7])
	end
	-- Fingers: navy glove base, exposed skin tips
	for i = 0, 3 do
		local x = -0.13 + i * 0.087
		addPart(Vector3.new(0.07, 0.07, 0.12), at(x, 0, -2.81), CONFIG.GLOVE_NAVY, Enum.Material.Fabric)
		addPart(Vector3.new(0.065, 0.065, 0.14), at(x, -0.02, -2.93) * CFrame.Angles(math.rad(-25), 0, 0), CONFIG.SKIN)
	end
	-- Thumb, pointed inward
	local thumb = at(-0.2, -0.02, -2.5) * CFrame.Angles(0, side * math.rad(-35), 0)
	addPart(Vector3.new(0.085, 0.085, 0.13), thumb * CFrame.new(0, 0, 0.04), CONFIG.GLOVE_NAVY, Enum.Material.Fabric)
	addPart(Vector3.new(0.075, 0.075, 0.1), thumb * CFrame.new(0, 0, -0.09), CONFIG.SKIN)
end

buildArm(1)
buildArm(-1)
model.Parent = camera

local enabled = true

local function matches(name)
	name = string.lower(name)
	for _, p in ipairs(CONFIG.GAME_ARM_PATTERNS) do
		if string.find(name, p, 1, true) then return true end
	end
	return false
end

local function hideGameArms()
	if not CONFIG.HIDE_GAME_ARMS then return end
	local char = Players.LocalPlayer.Character
	for _, child in ipairs(camera:GetChildren()) do
		if child ~= model and child:IsA("Model") and not (char and child:IsDescendantOf(char)) then
			for _, d in ipairs(child:GetDescendants()) do
				if d:IsA("BasePart") and matches(d.Name) then
					d.LocalTransparencyModifier = enabled and 1 or 0
				end
			end
		end
	end
end

RunService:BindToRenderStep("BlueTacticalArms", Enum.RenderPriority.Camera.Value + 1, function()
	if workspace.CurrentCamera ~= camera then
		camera = workspace.CurrentCamera
		model.Parent = camera
	end
	-- Only show in first person (camera close to the head).
	local char = Players.LocalPlayer.Character
	local head = char and char:FindFirstChild("Head")
	local firstPerson = head ~= nil and (camera.CFrame.Position - head.Position).Magnitude < 1.5
	local show = enabled and firstPerson
	local camCF = camera.CFrame
	for _, entry in ipairs(parts) do
		local p = entry[1]
		p.LocalTransparencyModifier = show and 0 or 1
		if show then p.CFrame = camCF * entry[2] end
	end
	if show then hideGameArms() end
end)

UserInputService.InputBegan:Connect(function(input, processed)
	if processed or input.KeyCode ~= CONFIG.TOGGLE_KEY then return end
	enabled = not enabled
	hideGameArms()
end)
