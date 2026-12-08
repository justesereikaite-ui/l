-- RIVALS (Roblox) visual-only. One draggable "ah" button: walls get the picture + your arms vanish.
-- Picture: CUSTOM_ASSET_ID if set, otherwise the spider image downloaded from GitHub.

local CUSTOM_ASSET_ID = nil -- e.g. 1234567890 (decal or image id); nil = GitHub spider
local IMAGE_URL  = "https://raw.githubusercontent.com/justesereikaite-ui/l/ccr-e835f8c1-4lc2b8/spider_512.png"
local IMAGE_FILE = "spider_walls.png"
local TILE_STUDS = 12

local Players          = game:GetService("Players")
local RunService       = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local LocalPlayer = Players.LocalPlayer

if getgenv().SpiderWallsStop then pcall(getgenv().SpiderWallsStop) end

local TAG = "SpiderWallTex"
local FACES = { Enum.NormalId.Front, Enum.NormalId.Back, Enum.NormalId.Left,
                Enum.NormalId.Right, Enum.NormalId.Top, Enum.NormalId.Bottom }
local ARM_WORDS = { "arm", "hand", "glove", "sleeve", "finger", "wrist" }
local enabled, image, alive = false, nil, true
local hidden, conns = {}, {}

local function getImage()
	if CUSTOM_ASSET_ID then
		return ("rbxthumb://type=Asset&id=%d&w=420&h=420"):format(CUSTOM_ASSET_ID)
	end
	if not (getcustomasset and writefile) then return nil, "no getcustomasset" end
	if not (isfile and isfile(IMAGE_FILE)) then
		local ok, data = pcall(game.HttpGet, game, IMAGE_URL)
		if not ok or type(data) ~= "string" or data:sub(2, 4) ~= "PNG" then return nil, "download failed" end
		writefile(IMAGE_FILE, data)
	end
	local ok, asset = pcall(getcustomasset, IMAGE_FILE)
	if ok and asset then return asset end
	return nil, "getcustomasset failed"
end

local function isCharacterPart(part)
	local m = part:FindFirstAncestorOfClass("Model")
	while m do
		if m:FindFirstChildOfClass("Humanoid") then return true end
		m = m:FindFirstAncestorOfClass("Model")
	end
	return false
end

-- Shape heuristic: anchored, visible, upright slab at least 5 studs tall.
local function isWall(part)
	if not part.Anchored or part.Transparency >= 0.9 then return false end
	if part:IsDescendantOf(workspace.CurrentCamera) or isCharacterPart(part) then return false end
	local s = part.Size
	local up = part.CFrame:VectorToObjectSpace(Vector3.yAxis)
	local height = math.abs(up.X) * s.X + math.abs(up.Y) * s.Y + math.abs(up.Z) * s.Z
	local d = { s.X, s.Y, s.Z }
	table.sort(d)
	return height >= 5 and d[3] >= 4 and height > d[1] * 1.5
end

local function texturePart(part)
	if part:FindFirstChild(TAG) then return end
	local folder = Instance.new("Folder")
	folder.Name = TAG
	for _, face in ipairs(FACES) do
		local tex = Instance.new("Texture")
		tex.Texture, tex.Face = image, face
		tex.StudsPerTileU, tex.StudsPerTileV = TILE_STUDS, TILE_STUDS
		tex.Parent = part
		local ref = Instance.new("ObjectValue")
		ref.Value, ref.Parent = tex, folder
	end
	folder.Parent = part
end

local function scanWalls()
	local n = 0
	for _, d in ipairs(workspace:GetDescendants()) do
		if d:IsA("BasePart") and not d:IsA("Terrain") and isWall(d) then texturePart(d); n += 1 end
	end
	return n
end

local function clearWalls()
	for _, d in ipairs(workspace:GetDescendants()) do
		if d.Name == TAG and d:IsA("Folder") then
			for _, ref in ipairs(d:GetChildren()) do
				if ref.Value then ref.Value:Destroy() end
			end
			d:Destroy()
		end
	end
end

local function isArmName(name)
	name = name:lower()
	for _, w in ipairs(ARM_WORDS) do
		if name:find(w, 1, true) then return true end
	end
	return false
end

local function hide(part)
	if hidden[part] == nil then hidden[part] = part.LocalTransparencyModifier end
	part.LocalTransparencyModifier = 1
end

local function hideArms()
	if not enabled then return end
	local cam = workspace.CurrentCamera
	for _, d in ipairs(cam:GetDescendants()) do
		if d:IsA("BasePart") then
			local m = d:FindFirstAncestorOfClass("Model")
			if isArmName(d.Name) or (m and isArmName(m.Name)) then hide(d) end
		end
	end
	local char = LocalPlayer.Character
	if char then
		for _, d in ipairs(char:GetDescendants()) do
			if d:IsA("BasePart") and isArmName(d.Name) then hide(d) end
		end
	end
end

local function restoreArms()
	for p, v in pairs(hidden) do
		if p.Parent then p.LocalTransparencyModifier = v end
	end
	table.clear(hidden)
end

table.insert(conns, RunService.RenderStepped:Connect(hideArms))
task.spawn(function()
	while alive do
		task.wait(4)
		if enabled and image then scanWalls() end
	end
end)

-- ===== "ah" button =====
local gui = Instance.new("ScreenGui")
gui.Name, gui.ResetOnSpawn = "SpiderWalls", false
if not pcall(function() gui.Parent = (gethui and gethui()) or game:GetService("CoreGui") end) then
	gui.Parent = LocalPlayer:WaitForChild("PlayerGui")
end

local btn = Instance.new("TextButton")
btn.Size, btn.Position = UDim2.fromOffset(70, 70), UDim2.fromOffset(30, 150)
btn.BackgroundColor3, btn.TextColor3 = Color3.fromRGB(170, 40, 40), Color3.new(1, 1, 1)
btn.Font, btn.TextSize, btn.Text, btn.AutoButtonColor = Enum.Font.GothamBlack, 26, "ah", false
btn.Parent = gui
Instance.new("UICorner", btn).CornerRadius = UDim.new(1, 0)
local stroke = Instance.new("UIStroke", btn)
stroke.Thickness, stroke.Color = 2, Color3.new(1, 1, 1)

local function setEnabled(on)
	if on then
		if not image then
			local img, err = getImage()
			if not img then
				btn.Text = "ERR"; warn("[ah] " .. err)
				task.delay(1.5, function() if btn.Parent then btn.Text = "ah" end end)
				return
			end
			image = img
		end
		enabled = true
		print(("[ah] textured %d walls"):format(scanWalls()))
		btn.BackgroundColor3 = Color3.fromRGB(40, 160, 70)
	else
		enabled = false
		restoreArms(); clearWalls()
		btn.BackgroundColor3 = Color3.fromRGB(170, 40, 40)
	end
end

-- Drag with mouse or touch; a press that barely moves counts as a click.
local dragging, dragStart, startPos, moved
btn.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		dragging, moved = true, false
		dragStart, startPos = input.Position, btn.Position
	end
end)
table.insert(conns, UserInputService.InputChanged:Connect(function(input)
	if not dragging then return end
	if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
		local delta = input.Position - dragStart
		if delta.Magnitude > 6 then moved = true end
		btn.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
	end
end))
table.insert(conns, UserInputService.InputEnded:Connect(function(input)
	if not dragging then return end
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		dragging = false
		if not moved then setEnabled(not enabled) end
	end
end))

getgenv().SpiderWallsStop = function()
	alive = false
	for _, c in ipairs(conns) do c:Disconnect() end
	restoreArms(); clearWalls()
	if gui.Parent then gui:Destroy() end
	getgenv().SpiderWallsStop = nil
end
