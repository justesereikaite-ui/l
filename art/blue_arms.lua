-- Blue tactical arms recolor for first-person viewmodels (client-side Luau).
-- Rivals' viewmodel hierarchy is NOT measured: ARM_NAME_PATTERNS are guesses.
-- Run once, then print the viewmodel tree (DEBUG_DUMP = true) and adjust patterns.

local Players = game:GetService("Players")
local camera = workspace.CurrentCamera

local CONFIG = {
	DEBUG_DUMP = true,
	-- Lowercase substrings matched against part names. UNVERIFIED for Rivals.
	ARM_NAME_PATTERNS = { "arm", "hand", "sleeve", "glove" },
	SKIN_PATTERNS = { "hand" },        -- parts that get glove color
	TRIM_PATTERNS = { "glove", "wrist", "cuff" },
	SLEEVE_COLOR = Color3.fromRGB(40, 90, 200),
	GLOVE_COLOR  = Color3.fromRGB(22, 26, 34),
	TRIM_COLOR   = Color3.fromRGB(95, 242, 208),
	MATERIAL     = Enum.Material.SmoothPlastic,
	STRIP_TEXTURES = true,
}

local function matches(name, patterns)
	name = string.lower(name)
	for _, p in ipairs(patterns) do
		if string.find(name, p, 1, true) then return true end
	end
	return false
end

local function colorFor(name)
	if matches(name, CONFIG.TRIM_PATTERNS) then return CONFIG.TRIM_COLOR end
	if matches(name, CONFIG.SKIN_PATTERNS) then return CONFIG.GLOVE_COLOR end
	return CONFIG.SLEEVE_COLOR
end

local function isLocalCharacter(inst)
	local char = Players.LocalPlayer and Players.LocalPlayer.Character
	return char ~= nil and inst:IsDescendantOf(char)
end

local function applyPart(part)
	if not part:IsA("BasePart") or not matches(part.Name, CONFIG.ARM_NAME_PATTERNS) then return end
	local color = colorFor(part.Name)
	part.Color = color
	part.Material = CONFIG.MATERIAL
	if part:IsA("MeshPart") then part.TextureID = "" end
	if CONFIG.STRIP_TEXTURES then
		for _, c in ipairs(part:GetChildren()) do
			if c:IsA("Decal") or c:IsA("Texture") or c:IsA("SurfaceAppearance") then
				c:Destroy()
			elseif c:IsA("SpecialMesh") then
				c.TextureId = ""
				c.VertexColor = Vector3.new(color.R, color.G, color.B)
			end
		end
	end
end

local function dump(inst, depth)
	depth = depth or 0
	if depth > 6 then return end
	print(string.rep("  ", depth) .. inst.ClassName .. " " .. inst:GetFullName())
	for _, c in ipairs(inst:GetChildren()) do dump(c, depth + 1) end
end

local function applyModel(model)
	if isLocalCharacter(model) then return end
	if CONFIG.DEBUG_DUMP then dump(model) end
	for _, d in ipairs(model:GetDescendants()) do applyPart(d) end
	model.DescendantAdded:Connect(applyPart)
	-- Re-apply if the game resets colors.
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") and matches(d.Name, CONFIG.ARM_NAME_PATTERNS) then
			d:GetPropertyChangedSignal("Color"):Connect(function()
				local want = colorFor(d.Name)
				if d.Color ~= want then d.Color = want end
			end)
		end
	end
end

-- Viewmodels in most Roblox FPS games are parented to the camera; assumed here.
for _, child in ipairs(camera:GetChildren()) do
	if child:IsA("Model") then applyModel(child) end
end
camera.ChildAdded:Connect(function(child)
	if child:IsA("Model") then task.defer(applyModel, child) end
end)
workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
	camera = workspace.CurrentCamera
end)
