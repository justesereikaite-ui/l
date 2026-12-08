-- RIVALS (Roblox) visual-only: custom wall texture + hide your arms. Delta executor.
-- Menu: press APPLY WALLS (built-in spider image), or paste an asset id first. Toggle arms with HIDE ARMS.

local Players    = game:GetService("Players")
local RunService = game:GetService("RunService")
local LocalPlayer = Players.LocalPlayer

if getgenv().SpiderWallsStop then pcall(getgenv().SpiderWallsStop) end

local TAG = "SpiderWallTex"
local FACES = { Enum.NormalId.Front, Enum.NormalId.Back, Enum.NormalId.Left,
                Enum.NormalId.Right, Enum.NormalId.Top, Enum.NormalId.Bottom }
local state = {
	image = nil, tile = 12, wallsOn = false, armsMode = 0, -- 0 off, 1 arms only, 2 whole viewmodel
	hidden = {}, conns = {}, running = true,
}

-- Decal ids and image ids both work through the thumbnail URL.
local function imageFromId(id)
	return ("rbxthumb://type=Asset&id=%d&w=420&h=420"):format(id)
end

-- No asset id needed: download the picture, save it, load it as a local asset.
local IMAGE_URL  = "https://raw.githubusercontent.com/justesereikaite-ui/l/ccr-e835f8c1-4lc2b8/spider_512.png"
local IMAGE_FILE = "spider_walls.png"
local function builtInImage()
	if not (getcustomasset and writefile) then return nil, "executor has no getcustomasset" end
	if not (isfile and isfile(IMAGE_FILE)) then
		local ok, data = pcall(game.HttpGet, game, IMAGE_URL)
		if not ok or type(data) ~= "string" or data:sub(2, 4) ~= "PNG" then
			return nil, "download failed"
		end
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
	local folder = part:FindFirstChild(TAG)
	if folder then
		for _, ref in ipairs(folder:GetChildren()) do
			if ref.Value then ref.Value.Texture = state.image end
		end
		return
	end
	folder = Instance.new("Folder")
	folder.Name = TAG
	for _, face in ipairs(FACES) do
		local tex = Instance.new("Texture")
		tex.Texture, tex.Face = state.image, face
		tex.StudsPerTileU, tex.StudsPerTileV = state.tile, state.tile
		tex.Parent = part
		local ref = Instance.new("ObjectValue")
		ref.Value, ref.Parent = tex, folder
	end
	folder.Parent = part
end

local function scanWalls()
	local n = 0
	for _, d in ipairs(workspace:GetDescendants()) do
		if d:IsA("BasePart") and not d:IsA("Terrain") and isWall(d) then
			texturePart(d); n += 1
		end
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

local ARM_WORDS = { "arm", "hand", "glove", "sleeve", "finger", "wrist" }
local function isArmName(name)
	name = name:lower()
	for _, w in ipairs(ARM_WORDS) do
		if name:find(w, 1, true) then return true end
	end
	return false
end

local function hide(part)
	if state.hidden[part] == nil then state.hidden[part] = part.LocalTransparencyModifier end
	part.LocalTransparencyModifier = 1
end

local function hideArmsStep()
	if state.armsMode == 0 then return end
	local cam = workspace.CurrentCamera
	for _, d in ipairs(cam:GetDescendants()) do
		if d:IsA("BasePart") then
			if state.armsMode == 2 then
				hide(d)
			else
				local m = d:FindFirstAncestorOfClass("Model")
				if isArmName(d.Name) or (m and m ~= cam and isArmName(m.Name)) then hide(d) end
			end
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
	for p, v in pairs(state.hidden) do
		if p.Parent then p.LocalTransparencyModifier = v end
	end
	table.clear(state.hidden)
end

table.insert(state.conns, RunService.RenderStepped:Connect(hideArmsStep))
task.spawn(function()
	while state.running do
		task.wait(4)
		if state.wallsOn and state.image then scanWalls() end
	end
end)

-- ===== Menu =====
local gui = Instance.new("ScreenGui")
gui.Name, gui.ResetOnSpawn, gui.ZIndexBehavior = "SpiderWalls", false, Enum.ZIndexBehavior.Sibling
local okParent = pcall(function() gui.Parent = (gethui and gethui()) or game:GetService("CoreGui") end)
if not okParent then gui.Parent = LocalPlayer:WaitForChild("PlayerGui") end

local frame = Instance.new("Frame")
frame.Size, frame.Position = UDim2.fromOffset(240, 214), UDim2.fromOffset(20, 120)
frame.BackgroundColor3, frame.BorderSizePixel = Color3.fromRGB(20, 20, 24), 0
frame.Active, frame.Draggable = true, true
frame.Parent = gui
Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 8)

local function label(text, y)
	local l = Instance.new("TextLabel")
	l.Size, l.Position = UDim2.new(1, -20, 0, 20), UDim2.fromOffset(10, y)
	l.BackgroundTransparency, l.TextColor3 = 1, Color3.new(1, 1, 1)
	l.Font, l.TextSize, l.Text = Enum.Font.GothamBold, 14, text
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.Parent = frame
	return l
end

local function button(text, y)
	local b = Instance.new("TextButton")
	b.Size, b.Position = UDim2.new(1, -20, 0, 30), UDim2.fromOffset(10, y)
	b.BackgroundColor3, b.TextColor3 = Color3.fromRGB(45, 45, 55), Color3.new(1, 1, 1)
	b.Font, b.TextSize, b.Text, b.AutoButtonColor = Enum.Font.GothamBold, 14, text, true
	b.Parent = frame
	Instance.new("UICorner", b).CornerRadius = UDim.new(0, 6)
	return b
end

label("Spider Walls", 6)
local box = Instance.new("TextBox")
box.Size, box.Position = UDim2.new(1, -20, 0, 30), UDim2.fromOffset(10, 30)
box.BackgroundColor3, box.TextColor3 = Color3.fromRGB(35, 35, 42), Color3.new(1, 1, 1)
box.PlaceholderText, box.Text, box.ClearTextOnFocus = "Asset ID (empty = spider)", "", false
box.Font, box.TextSize = Enum.Font.Gotham, 14
box.Parent = frame
Instance.new("UICorner", box).CornerRadius = UDim.new(0, 6)

local applyBtn = button("APPLY WALLS", 66)
local wallsBtn = button("WALLS: OFF", 100)
local armsBtn  = button("HIDE ARMS: OFF", 134)
local status   = label("", 172)
status.Font, status.TextSize, status.TextColor3 = Enum.Font.Gotham, 12, Color3.fromRGB(180, 180, 190)
local closeBtn = Instance.new("TextButton")
closeBtn.Size, closeBtn.Position = UDim2.fromOffset(24, 20), UDim2.new(1, -30, 0, 6)
closeBtn.BackgroundTransparency, closeBtn.Text = 1, "X"
closeBtn.TextColor3, closeBtn.Font, closeBtn.TextSize = Color3.fromRGB(255, 90, 90), Enum.Font.GothamBold, 14
closeBtn.Parent = frame

applyBtn.MouseButton1Click:Connect(function()
	local id = tonumber((box.Text:gsub("%D", "")))
	if id and id > 0 then
		state.image = imageFromId(id)
	else
		local img, err = builtInImage()
		if not img then status.Text = "Built-in image: " .. err; return end
		state.image = img
	end
	state.wallsOn = true
	wallsBtn.Text = "WALLS: ON"
	status.Text = ("Textured %d walls"):format(scanWalls())
end)

wallsBtn.MouseButton1Click:Connect(function()
	if not state.image then status.Text = "Apply an asset id first"; return end
	state.wallsOn = not state.wallsOn
	if state.wallsOn then
		wallsBtn.Text = "WALLS: ON"
		status.Text = ("Textured %d walls"):format(scanWalls())
	else
		wallsBtn.Text = "WALLS: OFF"; clearWalls(); status.Text = "Walls restored"
	end
end)

local ARM_LABELS = { [0] = "HIDE ARMS: OFF", [1] = "HIDE ARMS: ARMS", [2] = "HIDE ARMS: ALL VIEWMODEL" }
armsBtn.MouseButton1Click:Connect(function()
	state.armsMode = (state.armsMode + 1) % 3
	restoreArms()
	armsBtn.Text = ARM_LABELS[state.armsMode]
	status.Text = state.armsMode == 2 and "Hides arms + gun model" or ""
end)

getgenv().SpiderWallsStop = function()
	state.running = false
	for _, c in ipairs(state.conns) do c:Disconnect() end
	restoreArms(); clearWalls()
	if gui.Parent then gui:Destroy() end
	getgenv().SpiderWallsStop = nil
end
closeBtn.MouseButton1Click:Connect(getgenv().SpiderWallsStop)
