-- 3D blue tactical viewmodel arms built from Parts, locked to the camera (client-side Luau).
-- Original design: blue sleeves, teal-trimmed bracers, slim forearms, fingerless dark gloves.
-- HIDE_GAME_ARMS uses name guesses; Rivals' real viewmodel part names are NOT measured.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local CONFIG = {
	TOGGLE_KEY = Enum.KeyCode.F6,
	HIDE_GAME_ARMS = true,
	GAME_ARM_PATTERNS = { "arm", "hand", "sleeve", "glove" }, -- UNVERIFIED for Rivals
	ARM_SPREAD = 0.85,   -- studs from screen center to each shoulder
	ARM_DROP   = 1.05,   -- studs below the camera
	ARM_PITCH  = 22,     -- degrees, arms angled up toward center
	ARM_YAW    = 18,     -- degrees, arms angled inward
	SLEEVE = Color3.fromRGB(40, 90, 200),
	SLEEVE_DARK = Color3.fromRGB(26, 58, 140),
	TRIM   = Color3.fromRGB(95, 242, 208),
	SKIN   = Color3.fromRGB(232, 181, 146),
	GLOVE  = Color3.fromRGB(22, 26, 34),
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
	-- Bracer with teal trim rings
	addPart(Vector3.new(0.3, 0.52, 0.52), at(0, 0, -1.78) * CYL_Z, CONFIG.SLEEVE_DARK, Enum.Material.Metal, Enum.PartType.Cylinder)
	addPart(Vector3.new(0.05, 0.54, 0.54), at(0, 0, -1.66) * CYL_Z, CONFIG.TRIM, Enum.Material.Neon, Enum.PartType.Cylinder)
	addPart(Vector3.new(0.05, 0.54, 0.54), at(0, 0, -1.9) * CYL_Z, CONFIG.TRIM, Enum.Material.Neon, Enum.PartType.Cylinder)
	-- Slim forearm
	addPart(Vector3.new(0.45, 0.3, 0.3), at(0, 0, -2.15) * CYL_Z, CONFIG.SKIN, Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
	-- Glove palm + knuckle strip
	addPart(Vector3.new(0.36, 0.17, 0.4), at(0, 0, -2.55), CONFIG.GLOVE, Enum.Material.Fabric)
	addPart(Vector3.new(0.3, 0.03, 0.05), at(0, 0.09, -2.7), CONFIG.TRIM, Enum.Material.Neon)
	-- Fingers: dark glove base, exposed skin tips
	for i = 0, 3 do
		local x = -0.13 + i * 0.087
		addPart(Vector3.new(0.07, 0.07, 0.12), at(x, 0, -2.81), CONFIG.GLOVE, Enum.Material.Fabric)
		addPart(Vector3.new(0.065, 0.065, 0.14), at(x, -0.02, -2.93) * CFrame.Angles(math.rad(-25), 0, 0), CONFIG.SKIN)
	end
	-- Thumb, pointed inward
	addPart(Vector3.new(0.08, 0.08, 0.22), at(-0.2, -0.02, -2.5) * CFrame.Angles(0, side * math.rad(-35), 0), CONFIG.SKIN)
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
