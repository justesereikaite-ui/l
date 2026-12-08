-- RIVALS (Roblox) visual-only. One draggable "ah" button: every wall turns black with the picture
-- fitted to each face, your arms vanish, the sky changes, and kills play a sound.
-- Everything uses Roblox asset ids typed into the boxes under the button (or set here).

local IDS = {
	wall  = nil, -- image or decal id for the walls
	sky   = nil, -- image id for the sky (all 6 faces)
	sound = nil, -- audio id for the kill sound
}
local WALL_COLOR  = Color3.new(0, 0, 0)
local KILL_VOLUME = 2
local MIN_FACE    = 3 -- skip faces smaller than this many studs on either side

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

-- Decal ids and image ids both resolve through the thumbnail url (walls only;
-- Sky faces need a real image id).
local function wallImage(id) return ("rbxthumb://type=Asset&id=%d&w=420&h=420"):format(id) end
local function assetUrl(id) return "rbxassetid://" .. tostring(id) end


-- ===== Sky =====
local Lighting = game:GetService("Lighting")
local savedSkies, mySky = {}, nil
local function applySky()
	if not IDS.sky then return "no id" end
	local tex = assetUrl(IDS.sky)
	if mySky and mySky.SkyboxUp ~= tex then mySky:Destroy(); mySky = nil end
	for _, c in ipairs(Lighting:GetChildren()) do
		if c:IsA("Sky") and c ~= mySky then savedSkies[c] = true; c.Parent = nil end
	end
	if not mySky then
		mySky = Instance.new("Sky")
		mySky.Name = "AhSky"
		for _, f in ipairs({ "Bk", "Dn", "Ft", "Lf", "Rt", "Up" }) do mySky["Skybox" .. f] = tex end
		mySky.CelestialBodiesShown = false
	end
	mySky.Parent = Lighting
	return "ok"
end
local function restoreSky()
	if mySky then mySky.Parent = nil end
	for sky in pairs(savedSkies) do sky.Parent = Lighting end
	table.clear(savedSkies)
end

-- ===== Kill sound =====
-- RIVALS' kill counter location is not known; these are the common Roblox places.
-- Whichever exists and increases triggers the sound.
local killSound
local function playKill()
	if not IDS.sound then return "no id" end
	if killSound and killSound.SoundId ~= assetUrl(IDS.sound) then killSound:Destroy(); killSound = nil end
	if not killSound then
		killSound = Instance.new("Sound")
		killSound.SoundId, killSound.Volume = assetUrl(IDS.sound), KILL_VOLUME
		killSound.Parent = game:GetService("SoundService")
	end
	killSound.TimePosition = 0
	killSound:Play()
	task.delay(1.5, function()
		if killSound and not killSound.IsLoaded then warn("[ah] sound id did not load (private audio?)") end
	end)
	return killSound.IsLoaded and "ok" or "loading..."
end

local KILL_NAMES = { kills = true, kos = true, ko = true, eliminations = true, elims = true, kill = true }
local function watchKillValue(v)
	if not (v:IsA("IntValue") or v:IsA("NumberValue")) or not KILL_NAMES[v.Name:lower()] then return end
	local last = v.Value
	return v.Changed:Connect(function(new)
		if new > last and enabled then playKill() end
		last = new
	end)
end
local function watchKillAttrs(inst)
	local last = {}
	for k, val in pairs(inst:GetAttributes()) do last[k] = val end
	return inst.AttributeChanged:Connect(function(k)
		if not KILL_NAMES[k:lower()] then return end
		local new = inst:GetAttribute(k)
		if type(new) == "number" and type(last[k]) == "number" and new > last[k] and enabled then playKill() end
		last[k] = new
	end)
end

local function isCharacterPart(part)
	local m = part:FindFirstAncestorOfClass("Model")
	while m do
		if m:FindFirstChildOfClass("Humanoid") then return true end
		m = m:FindFirstAncestorOfClass("Model")
	end
	return false
end

local wallColors = {}

-- Every side face (normal roughly horizontal) of any anchored map part counts as wall.
local function faceSize(part, face)
	local s = part.Size
	if face == Enum.NormalId.Front or face == Enum.NormalId.Back then return s.X, s.Y end
	if face == Enum.NormalId.Left or face == Enum.NormalId.Right then return s.Z, s.Y end
	return s.X, s.Z
end

local function texturePart(part)
	if part:FindFirstChild(TAG) then return 0 end
	if not part.Anchored or part.Transparency >= 0.9 then return 0 end
	if part:IsDescendantOf(workspace.CurrentCamera) or isCharacterPart(part) then return 0 end
	local folder, n = nil, 0
	for _, face in ipairs(FACES) do
		local normal = part.CFrame:VectorToWorldSpace(Vector3.FromNormalId(face))
		local w, h = faceSize(part, face)
		if math.abs(normal.Y) < 0.5 and w >= MIN_FACE and h >= MIN_FACE then
			if not folder then
				folder = Instance.new("Folder"); folder.Name = TAG
			end
			-- Decal stretches to exactly fill the face: one picture per wall face.
			local decal = Instance.new("Decal")
			decal.Texture, decal.Face = image, face
			decal.Parent = part
			local ref = Instance.new("ObjectValue")
			ref.Value, ref.Parent = decal, folder
			n += 1
		end
	end
	if folder then
		wallColors[part] = part.Color
		part.Color = WALL_COLOR
		folder.Parent = part
	end
	return n
end

local function scanWalls()
	local n = 0
	for _, d in ipairs(workspace:GetDescendants()) do
		if d:IsA("BasePart") and not d:IsA("Terrain") then n += texturePart(d) end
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
	for part, color in pairs(wallColors) do
		if part.Parent then part.Color = color end
	end
	table.clear(wallColors)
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

-- Viewmodel arms: arm-named parts under the camera, or anywhere within 8 studs of it
-- (some games keep the viewmodel in workspace). Rescanned twice a second, hidden every frame.
local armParts, lastArmScan = {}, 0
local function rescanArms()
	table.clear(armParts)
	local cam = workspace.CurrentCamera
	local camPos = cam.CFrame.Position
	local char = LocalPlayer.Character
	local function consider(d)
		if not d:IsA("BasePart") then return end
		local m = d:FindFirstAncestorOfClass("Model")
		if isArmName(d.Name) or (m and isArmName(m.Name)) then armParts[#armParts + 1] = d end
	end
	for _, d in ipairs(cam:GetDescendants()) do consider(d) end
	for _, d in ipairs(workspace:GetPartBoundsInRadius(camPos, 8)) do
		if not d:IsDescendantOf(cam) and not (char and d:IsDescendantOf(char)) then consider(d) end
	end
	if char then
		for _, d in ipairs(char:GetDescendants()) do
			if d:IsA("BasePart") and isArmName(d.Name) then armParts[#armParts + 1] = d end
		end
	end
end

local function hideArms()
	if not enabled then return end
	local now = os.clock()
	if now - lastArmScan > 0.5 then lastArmScan = now; rescanArms() end
	for _, d in ipairs(armParts) do
		if d.Parent then hide(d) end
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
local setEnabled -- defined below
local info = Instance.new("TextLabel")
info.Size, info.Position = UDim2.fromOffset(220, 60), UDim2.new(0, 0, 1, 4)
info.BackgroundTransparency, info.TextColor3 = 0.4, Color3.new(1, 1, 1)
info.BackgroundColor3, info.Font, info.TextSize = Color3.new(0, 0, 0), Enum.Font.Code, 12
info.TextXAlignment, info.TextYAlignment, info.TextWrapped = Enum.TextXAlignment.Left, Enum.TextYAlignment.Top, true
info.Text = "tap ah"
info.Parent = btn
info.Position = UDim2.new(0, 0, 1, 112)
local function idBox(key, label, y)
	local b = Instance.new("TextBox")
	b.Size, b.Position = UDim2.fromOffset(220, 30), UDim2.new(0, 0, 1, y)
	b.BackgroundColor3, b.TextColor3 = Color3.fromRGB(30, 30, 36), Color3.new(1, 1, 1)
	b.PlaceholderText, b.Text, b.ClearTextOnFocus = label, IDS[key] and tostring(IDS[key]) or "", false
	b.Font, b.TextSize = Enum.Font.Gotham, 13
	b.Parent = btn
	Instance.new("UICorner", b).CornerRadius = UDim.new(0, 6)
	b.FocusLost:Connect(function()
		local n = tonumber((b.Text:gsub("%D", "")))
		IDS[key] = (n and n > 0) and n or nil
		if enabled then setEnabled(true) end
	end)
end
idBox("wall", "Wall image/decal ID", 4)
idBox("sky", "Sky image ID", 40)
idBox("sound", "Kill sound audio ID", 76)
local status = { img = "-", sky = "-", snd = "-" }
local function showStatus()
	info.Text = ("img: %s\nsky: %s\nsnd: %s\narms hidden: %d"):format(status.img, status.sky, status.snd, #armParts)
end
task.spawn(function()
	while alive do task.wait(1); if enabled then showStatus() end end
end)

function setEnabled(on)
	if on then
		enabled = true
		local newImage = IDS.wall and wallImage(IDS.wall) or nil
		if newImage ~= image then clearWalls(); image = newImage end
		local faces = image and scanWalls() or 0
		status.img = image and ("ok, " .. faces .. " faces") or "no id"
		status.sky = applySky()
		status.snd = playKill() -- test play so you hear it works
		showStatus()
		btn.BackgroundColor3 = Color3.fromRGB(40, 160, 70)
	else
		enabled = false
		restoreArms(); clearWalls(); restoreSky()
		info.Text = "off"
		btn.BackgroundColor3 = Color3.fromRGB(170, 40, 40)
	end
end

table.insert(conns, watchKillAttrs(LocalPlayer))
local function hookKillValues(root)
	for _, v in ipairs(root:GetDescendants()) do
		local c = watchKillValue(v); if c then table.insert(conns, c) end
	end
	table.insert(conns, root.DescendantAdded:Connect(function(v)
		local c = watchKillValue(v); if c then table.insert(conns, c) end
	end))
end
hookKillValues(LocalPlayer)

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
	restoreArms(); clearWalls(); restoreSky()
	if killSound then killSound:Destroy() end
	if gui.Parent then gui:Destroy() end
	getgenv().SpiderWallsStop = nil
end
