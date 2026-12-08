-- RIVALS (Roblox): custom wall texture + hide first-person hands. Client-side only.
-- Delta: put spider.png in Delta's "workspace" folder, then execute this script.
-- If getcustomasset is not available, set DECAL_ID to an uploaded decal's asset id.

local CONFIG = {
	IMAGE_FILE   = "spider.png",
	DECAL_ID     = nil,          -- e.g. 1234567890 (fallback when no getcustomasset)
	TILE_STUDS   = 12,           -- size of one image tile on the wall, in studs
	MIN_HEIGHT   = 6,            -- a part counts as a wall if it is at least this tall...
	MIN_WIDTH    = 4,            -- ...and at least this wide on its longest horizontal side
	MAX_THICK_RATIO = 0.5,       -- thinnest side / longest side must be below this (slab-like)
	HIDE_HANDS   = true,
	RESCAN_SEC   = 5,            -- rescan for newly loaded map parts
}

local Players    = game:GetService("Players")
local RunService = game:GetService("RunService")
local LocalPlayer = Players.LocalPlayer
local Camera = workspace.CurrentCamera

local function resolveImage()
	if getcustomasset and isfile and isfile(CONFIG.IMAGE_FILE) then
		local ok, id = pcall(getcustomasset, CONFIG.IMAGE_FILE)
		if ok and id then return id end
	end
	if CONFIG.DECAL_ID then
		return "rbxassetid://" .. tostring(CONFIG.DECAL_ID)
	end
	return nil
end

local IMAGE = resolveImage()
if not IMAGE then
	warn("[walls] no image: put " .. CONFIG.IMAGE_FILE .. " in the executor workspace folder or set DECAL_ID")
	return
end

local TAG = "SpiderWallTex"
local FACES = { Enum.NormalId.Front, Enum.NormalId.Back, Enum.NormalId.Left,
                Enum.NormalId.Right, Enum.NormalId.Top, Enum.NormalId.Bottom }

local function isCharacterPart(part)
	local model = part:FindFirstAncestorOfClass("Model")
	while model do
		if model:FindFirstChildOfClass("Humanoid") then return true end
		model = model:FindFirstAncestorOfClass("Model")
	end
	return false
end

-- Heuristic: RIVALS map part names are not known, so walls are detected by shape.
local function isWall(part)
	if not part:IsA("BasePart") or part:IsA("Terrain") then return false end
	if not part.Anchored or part.Transparency >= 0.9 then return false end
	if part:IsDescendantOf(Camera) or isCharacterPart(part) then return false end
	local s = part.Size
	-- world-space up extent, so rotated walls still count
	local up = part.CFrame:VectorToObjectSpace(Vector3.yAxis)
	local height = math.abs(up.X) * s.X + math.abs(up.Y) * s.Y + math.abs(up.Z) * s.Z
	local dims = { s.X, s.Y, s.Z }
	table.sort(dims)
	local thinnest, longest = dims[1], dims[3]
	if height < CONFIG.MIN_HEIGHT or longest < CONFIG.MIN_WIDTH then return false end
	if thinnest / longest > CONFIG.MAX_THICK_RATIO then return false end
	-- skip floors/ceilings: the thin axis must be horizontal
	return height > thinnest * 1.5
end

local function applyTexture(part)
	if part:FindFirstChild(TAG) then return end
	local folder = Instance.new("Folder")
	folder.Name = TAG
	for _, face in ipairs(FACES) do
		local tex = Instance.new("Texture")
		tex.Texture = IMAGE
		tex.Face = face
		tex.StudsPerTileU = CONFIG.TILE_STUDS
		tex.StudsPerTileV = CONFIG.TILE_STUDS
		tex.Parent = part
		local ref = Instance.new("ObjectValue")
		ref.Value = tex
		ref.Parent = folder
	end
	folder.Parent = part
end

local function scanWalls()
	local n = 0
	for _, d in ipairs(workspace:GetDescendants()) do
		if d:IsA("BasePart") and not d:FindFirstChild(TAG) and isWall(d) then
			applyTexture(d)
			n += 1
		end
	end
	return n
end

-- Hands: first-person viewmodels in Roblox FPS games live under the camera.
-- Anything rendered there (arms, gloves, and the held weapon) is hidden; the
-- weapon cannot be separated without knowing RIVALS' viewmodel names.
local HAND_WORDS = { "arm", "hand", "glove", "sleeve" }
local hiddenOriginal = {}

local function looksLikeHand(name)
	name = name:lower()
	for _, w in ipairs(HAND_WORDS) do
		if name:find(w, 1, true) then return true end
	end
	return false
end

local function hidePart(p)
	if hiddenOriginal[p] == nil then hiddenOriginal[p] = p.LocalTransparencyModifier end
	p.LocalTransparencyModifier = 1
end

local function hideHands()
	for _, d in ipairs(Camera:GetDescendants()) do
		if d:IsA("BasePart") then
			-- hand-named part, or part inside a hand-named model
			local m = d:FindFirstAncestorOfClass("Model")
			if looksLikeHand(d.Name) or (m and looksLikeHand(m.Name)) then hidePart(d) end
		elseif d:IsA("Decal") or d:IsA("Texture") then
			if d.Parent and looksLikeHand(d.Parent.Name) then d.Transparency = 1 end
		end
	end
	local char = LocalPlayer.Character
	if char then
		for _, d in ipairs(char:GetDescendants()) do
			if d:IsA("BasePart") and looksLikeHand(d.Name) then hidePart(d) end
		end
	end
end

print(("[walls] textured %d wall parts"):format(scanWalls()))

local handConn
if CONFIG.HIDE_HANDS then
	-- every frame: games reset transparency when the viewmodel is rebuilt
	handConn = RunService.RenderStepped:Connect(hideHands)
end

local running = true
task.spawn(function()
	while running do
		task.wait(CONFIG.RESCAN_SEC)
		Camera = workspace.CurrentCamera
		scanWalls()
	end
end)

-- Run getgenv().SpiderWallsStop() to undo everything.
getgenv().SpiderWallsStop = function()
	running = false
	if handConn then handConn:Disconnect() end
	for p, v in pairs(hiddenOriginal) do
		if p.Parent then p.LocalTransparencyModifier = v end
	end
	table.clear(hiddenOriginal)
	for _, d in ipairs(workspace:GetDescendants()) do
		if d.Name == TAG and d:IsA("Folder") then
			for _, ref in ipairs(d:GetChildren()) do
				if ref.Value then ref.Value:Destroy() end
			end
			d:Destroy()
		end
	end
	print("[walls] stopped")
end
