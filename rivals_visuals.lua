-- Rivals client-side visuals: wall texture, custom skybox, kill sound.
-- Needs an executor with: game:HttpGet, writefile, isfile, makefolder, getcustomasset.

local BASE = "https://raw.githubusercontent.com/justesereikaite-ui/l/ccr-6ad0417d-fjbqnt/"
local WALL_URL = "https://raw.githubusercontent.com/justesereikaite-ui/l/ccr-9c98b811-zzzy0y/void.png"
local SKY_URL = BASE .. "assets/sky.jpg"
local KILL_URL = BASE .. "assets/killsound.mp3"

local CONFIG = {
    WallMinSize = 6,        -- a part counts as a wall if its largest axis is at least this many studs
    TextureStuds = 12,      -- texture tile size in studs
    KillVolume = 2,
    ShotWindow = 1.5,       -- seconds after your last shot a death still counts as yours (heuristic)
    CrosshairRadius = 200,  -- px from screen center the victim must be when you shot (heuristic)
}

local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local UserInputService = game:GetService("UserInputService")
local SoundService = game:GetService("SoundService")
local LocalPlayer = Players.LocalPlayer
local Camera = workspace.CurrentCamera

assert(getcustomasset and writefile and isfile and makefolder, "executor lacks getcustomasset/writefile")

local FOLDER = "rivals_visuals"
if not isfolder(FOLDER) then makefolder(FOLDER) end

local function fetchAsset(url, name)
    local path = FOLDER .. "/" .. name
    if not isfile(path) then
        local ok, body = pcall(game.HttpGet, game, url)
        assert(ok and type(body) == "string" and #body > 100, "download failed: " .. url)
        writefile(path, body)
    end
    return getcustomasset(path)
end

local WallAsset = fetchAsset(WALL_URL, "wall.png")
local SkyAsset = fetchAsset(SKY_URL, "sky.jpg")
local KillAsset = fetchAsset(KILL_URL, "killsound.mp3")

-- Sky
for _, v in ipairs(Lighting:GetChildren()) do
    if v:IsA("Sky") or v:IsA("Atmosphere") then v:Destroy() end
end
local sky = Instance.new("Sky")
sky.SkyboxBk, sky.SkyboxDn, sky.SkyboxFt = SkyAsset, SkyAsset, SkyAsset
sky.SkyboxLf, sky.SkyboxRt, sky.SkyboxUp = SkyAsset, SkyAsset, SkyAsset
sky.CelestialBodiesShown = false
sky.StarCount = 0
sky.Parent = Lighting
-- Games sometimes re-insert their sky on map change; keep ours.
Lighting.ChildAdded:Connect(function(c)
    if (c:IsA("Sky") and c ~= sky) or c:IsA("Atmosphere") then
        task.defer(function() c:Destroy() end)
    end
end)

-- Walls
local FACES = { Enum.NormalId.Front, Enum.NormalId.Back, Enum.NormalId.Left,
                Enum.NormalId.Right, Enum.NormalId.Top, Enum.NormalId.Bottom }

local function isCharacterPart(part)
    local model = part:FindFirstAncestorOfClass("Model")
    return model ~= nil and model:FindFirstChildOfClass("Humanoid") ~= nil
end

local WHITE = Color3.new(1, 1, 1)

-- Rivals' own Texture/Decal objects: keep their face, tiling and offsets, swap only the image and tint.
local function swapImage(obj)
    if obj.Name == "RV_Tex" then return end
    local part = obj.Parent
    if not (part and part:IsA("BasePart")) or isCharacterPart(part) then return end
    obj.Texture = WallAsset
    obj.Color3 = WHITE
    obj.Transparency = 0
    part.Color = WHITE
end

local function texturePart(part)
    if not part:IsA("BasePart") or not part.Anchored or part.Transparency >= 0.9 then return end
    if isCharacterPart(part) or part:FindFirstChild("RV_Tex") then return end

    local hasOwn = part:FindFirstChildWhichIsA("Decal") ~= nil -- Texture inherits Decal
    if hasOwn then
        for _, c in ipairs(part:GetChildren()) do
            if c:IsA("Decal") then swapImage(c) end
        end
        return
    end

    local s = part.Size
    if math.max(s.X, s.Y, s.Z) < CONFIG.WallMinSize then return end

    part.Color = WHITE
    if part:IsA("MeshPart") then
        local sa = part:FindFirstChildOfClass("SurfaceAppearance")
        if sa then sa:Destroy() end
        part.Material = Enum.Material.SmoothPlastic
        part.TextureID = WallAsset
        local tag = Instance.new("BoolValue"); tag.Name = "RV_Tex"; tag.Parent = part
        return
    end

    part.Material = Enum.Material.SmoothPlastic
    for _, face in ipairs(FACES) do
        local t = Instance.new("Texture")
        t.Name = "RV_Tex"
        t.Texture = WallAsset
        t.Color3 = WHITE
        t.Face = face
        t.StudsPerTileU = CONFIG.TextureStuds
        t.StudsPerTileV = CONFIG.TextureStuds
        t.Parent = part
    end
end

for _, d in ipairs(workspace:GetDescendants()) do texturePart(d) end
workspace.DescendantAdded:Connect(function(d)
    if d:IsA("BasePart") then
        task.defer(texturePart, d)
    elseif d:IsA("Decal") then
        task.defer(swapImage, d)
    end
end)

-- Kill sound
local killSound = Instance.new("Sound")
killSound.SoundId = KillAsset
killSound.Volume = CONFIG.KillVolume
killSound.Parent = SoundService

local function playKill()
    local s = killSound:Clone()
    s.Parent = SoundService
    s:Play()
    s.Ended:Once(function() s:Destroy() end)
end

local lastShot = 0
local nearCrosshairAtShot = {}

UserInputService.InputBegan:Connect(function(input, gp)
    if gp or input.UserInputType ~= Enum.UserInputType.MouseButton1 then return end
    lastShot = os.clock()
    table.clear(nearCrosshairAtShot)
    local center = Camera.ViewportSize / 2
    for _, plr in ipairs(Players:GetPlayers()) do
        local root = plr ~= LocalPlayer and plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
        if root then
            local pos, onScreen = Camera:WorldToViewportPoint(root.Position)
            if onScreen and (Vector2.new(pos.X, pos.Y) - center).Magnitude <= CONFIG.CrosshairRadius then
                nearCrosshairAtShot[plr] = true
            end
        end
    end
end)

local useStatCounter = false
local recentlyCredited = {}
local function credit(victim)
    if useStatCounter or recentlyCredited[victim] then return end
    recentlyCredited[victim] = true
    task.delay(3, function() recentlyCredited[victim] = nil end)
    playKill()
end

local function hookCharacter(plr, char)
    local hum = char:WaitForChild("Humanoid", 10)
    if not hum then return end
    hum.Died:Connect(function()
        local creator = hum:FindFirstChild("creator")
        if creator and creator:IsA("ObjectValue") then
            if creator.Value == LocalPlayer then credit(plr) end
            return
        end
        if os.clock() - lastShot <= CONFIG.ShotWindow and nearCrosshairAtShot[plr] then
            credit(plr)
        end
    end)
end

local function hookPlayer(plr)
    if plr == LocalPlayer then return end
    if plr.Character then task.spawn(hookCharacter, plr, plr.Character) end
    plr.CharacterAdded:Connect(function(c) hookCharacter(plr, c) end)
end
for _, p in ipairs(Players:GetPlayers()) do hookPlayer(p) end
Players.PlayerAdded:Connect(hookPlayer)

-- If the game exposes a kill counter in leaderstats, that is the most reliable signal.
task.spawn(function()
    local ls = LocalPlayer:WaitForChild("leaderstats", 10)
    local kills = ls and (ls:FindFirstChild("Kills") or ls:FindFirstChild("KOs") or ls:FindFirstChild("Eliminations"))
    if kills and (kills:IsA("IntValue") or kills:IsA("NumberValue")) then
        useStatCounter = true
        local last = kills.Value
        kills.Changed:Connect(function(v)
            if v > last then playKill() end
            last = v
        end)
    end
end)

print("[rivals_visuals] loaded")
