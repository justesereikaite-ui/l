local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Input = game:GetService("UserInputService")
local ContentProvider = game:GetService("ContentProvider")
local HttpService = game:GetService("HttpService")
local Debris = game:GetService("Debris")
local Workspace = game:GetService("Workspace")
local TweenService = game:GetService("TweenService")
local player = assert(Players.LocalPlayer, "Run on the client.")
local playerGui = player:WaitForChild("PlayerGui")
local old = playerGui:FindFirstChild("VoidsLuaRebuilt")
if old then
    old:Destroy()
end
local MAX_DISTANCE = 1e21
local CONFIG_ROOT = "voids_lua"
local CONFIG_FOLDER = CONFIG_ROOT .. "/configs"
local AUDIO_URL = "https://raw.githubusercontent.com/lozkse/ksjsnzjzizlajs/main/Screen_Recording_20261031_143757_Roblox.mp3"
local settings = {
    distance = MAX_DISTANCE,
    axis = "Y",
    method = "position",
    orbitSpeed = 1,
    orbitMethod = "normal",
    undergroundDepth = 5.6,
    velocitySpeed = 16,
    flySpeed = 50,
    espNames = true,
    espDistance = true,
    espTeamCheck = true,
    textVisible = true,
    soundEnabled = true
}
local flags = {
    void = false,
    orbit = false,
    kick = false,
    silent = false,
    tp = false,
    baiting = false,
    underground = false,
    translocate = false,
    esp = false,
    velocity = false,
    fly = false,
    desync = false,
    ragebot = false
}
local labels = {
    void = "void",
    orbit = "orbit",
    kick = "kick",
    silent = "silent aim",
    tp = "tp enemy",
    baiting = "baiting",
    underground = "underground",
    translocate = "translocate",
    esp = "esp",
    velocity = "velocity",
    fly = "fly",
    desync = "desync",
    ragebot = "ragebot"
}
local featureOrder = {
    "void",
    "orbit",
    "kick",
    "silent",
    "tp",
    "baiting",
    "underground",
    "translocate",
    "esp",
    "velocity",
    "fly",
    "desync",
    "ragebot"
}
local movementNames = {"void", "orbit", "tp", "baiting", "desync", "ragebot"}
local connections, rainbowButtons, sections, pages, tabs, sliders = {}, {}, {}, {}, {}, {}
local sliderFills = {}
local controllerCache, espEntries = {}, {}
local alive, activeSlider = true, nil
local trackedCharacter, characterOrigin, verticalOrigin
local phase, motionTime, translocateTime, movementRevision = 0, 0, 0, 0
local modePhases = {void = 0, orbit = 0, tp = 0, baiting = 0, desync = 0, ragebot = 0}
local orbitAngle = 0
local voidSwayAngle = 0
local VOID_SWAY_PERIOD = 0.1
local ORBIT_RADIUS = 8
local silentOwner, silentWrapper, silentPrior
local speedHumanoid, originalWalkSpeed
local flightRoot, flightHumanoid, flightAutoRotate, flightAttachment, flightVelocity, flightOrientation
local heldFlight = {}
local setEnabled, refresh, clearESP, stopFlight, stopSpeed
local function connect(signal, callback)
    local connection = signal:Connect(callback)
    connections[#connections + 1] = connection
    return connection
end
local function create(className, properties, parent)
    local instance = Instance.new(className)
    for key, value in pairs(properties) do
        instance[key] = value
    end
    instance.Parent = parent
    return instance
end
local function corners(parent, radius)
    create("UICorner", {CornerRadius = UDim.new(0, radius)}, parent)
end
local function finite(value)
    return type(value) == "number" and value == value and math.abs(value) < math.huge
end
local function livingCharacter()
    local character = player.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    local root = character and character:FindFirstChild("HumanoidRootPart")
    if not humanoid or humanoid.Health <= 0 or not root or not root:IsA("BasePart") then
        return nil
    end
    return character, root, humanoid
end
local rageCollisions = {}
local rageCameraAnchor, rageCamera, ragePreviousSubject
local function restoreRageCamera()
    if rageCamera and rageCamera.CameraSubject == rageCameraAnchor then
        local _, _, humanoid = livingCharacter()
        rageCamera.CameraSubject = humanoid or ragePreviousSubject
    end
    if rageCameraAnchor then
        rageCameraAnchor:Destroy()
    end
    rageCameraAnchor, rageCamera, ragePreviousSubject = nil, nil, nil
end
local function ensureRageCamera(root)
    local camera = Workspace.CurrentCamera
    if not camera then
        return
    end
    if rageCamera ~= camera or not rageCameraAnchor or not rageCameraAnchor.Parent then
        restoreRageCamera()
        rageCamera, ragePreviousSubject = camera, camera.CameraSubject
        rageCameraAnchor = Instance.new("Part")
        rageCameraAnchor.Name = "VoidsCameraAnchor"
        rageCameraAnchor.Anchored = true
        rageCameraAnchor.CanCollide = false
        rageCameraAnchor.CanTouch = false
        rageCameraAnchor.CanQuery = false
        rageCameraAnchor.Transparency = 1
        rageCameraAnchor.Size = Vector3.new(1, 1, 1)
        rageCameraAnchor.CFrame = root.CFrame
        rageCameraAnchor.Parent = Workspace
    end
    if camera.CameraSubject ~= rageCameraAnchor then
        camera.CameraSubject = rageCameraAnchor
    end
end
local function restoreRageCollisions()
    for part, original in pairs(rageCollisions) do
        if part.Parent then
            part.CanCollide = original
        end
        rageCollisions[part] = nil
    end
end
local gui = create("ScreenGui", {
    Name = "VoidsLuaRebuilt",
    ResetOnSpawn = false,
    IgnoreGuiInset = true,
    DisplayOrder = 100,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling
}, playerGui)
local soundFolder = create("Folder", {Name = "ClickSounds"}, gui)
local espFolder = create("Folder", {Name = "PlayerESP"}, gui)
local hoveringText = create("TextLabel", {
    AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromScale(0.5, 0.5),
    Size = UDim2.new(0.95, 0, 0, 30),
    BackgroundTransparency = 1,
    Text = "void_infinite1 on tt",
    Font = Enum.Font.GothamBold,
    TextSize = 20,
    TextColor3 = Color3.new(1, 1, 1),
    TextStrokeTransparency = 0.2,
    ZIndex = 20
}, gui)
local logo = create("ImageButton", {
    AnchorPoint = Vector2.new(0.5, 0),
    Position = UDim2.new(0.5, 0, 0, 16),
    Size = UDim2.fromOffset(64, 64),
    BackgroundColor3 = Color3.new(0, 0, 0),
    Image = "rbxassetid://83296191282520",
    ScaleType = Enum.ScaleType.Fit
}, gui)
corners(logo, 14)
logo.ClipsDescendants = true
local logoScale = create("UIScale", {Scale = 1}, logo)
local logoStroke = create("UIStroke", {Thickness = 2, Transparency = 0.15}, logo)
local menu = create("Frame", {
    AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromScale(0.5, 0.55),
    Size = UDim2.fromScale(0.92, 0.76),
    BackgroundColor3 = Color3.fromRGB(19, 19, 25),
    BorderSizePixel = 0,
    Visible = false
}, gui)
corners(menu, 12)
create("UISizeConstraint", {MaxSize = Vector2.new(880, 520)}, menu)
local menuScale = create("UIScale", {Scale = 0.94}, menu)
create("UIGradient", {Color = ColorSequence.new(Color3.fromRGB(36, 34, 48), Color3.fromRGB(15, 15, 20)), Rotation = 110}, menu)
local menuStroke = create("UIStroke", {Thickness = 1.5, Transparency = 0.25}, menu)
local menuArtwork = create("ImageLabel", {
    Name = "MenuArtwork",
    Size = UDim2.fromScale(1, 1),
    BackgroundTransparency = 1,
    Image = "rbxassetid://83296191282520",
    ScaleType = Enum.ScaleType.Stretch,
    ImageTransparency = 0.42,
    ImageColor3 = Color3.fromRGB(255, 255, 255),
    ZIndex = 1
}, menu)
corners(menuArtwork, 12)
local artworkStyles = {
    {name = "balanced", transparency = 0.42, panel = 0.6},
    {name = "bright", transparency = 0.15, panel = 0.75},
    {name = "dim", transparency = 0.7, panel = 0.35}
}
local artworkStyle = 1
local headerImage = create("ImageLabel", {
    AnchorPoint = Vector2.new(1, 0.5),
    Position = UDim2.new(1, -50, 0, 20),
    Size = UDim2.fromOffset(28, 28),
    BackgroundColor3 = Color3.fromRGB(12, 12, 17),
    Image = "rbxassetid://83296191282520",
    ScaleType = Enum.ScaleType.Fit,
    BorderSizePixel = 0
}, menu)
corners(headerImage, 7)
create("TextLabel", {
    Position = UDim2.fromOffset(12, 5),
    Size = UDim2.new(1, -100, 0, 30),
    BackgroundTransparency = 1,
    Text = "voids lua!",
    TextXAlignment = Enum.TextXAlignment.Left,
    TextColor3 = Color3.new(1, 1, 1),
    Font = Enum.Font.GothamBold,
    TextSize = 21
}, menu)
create("Frame", {
    Position = UDim2.new(0, 12, 0, 38),
    Size = UDim2.new(1, -24, 0, 1),
    BackgroundColor3 = Color3.fromRGB(110, 100, 150),
    BackgroundTransparency = 0.55,
    BorderSizePixel = 0
}, menu)
local status = create("TextLabel", {
    Position = UDim2.new(0, 12, 1, -27),
    Size = UDim2.new(1, -120, 0, 22),
    BackgroundTransparency = 1,
    Text = "Ready",
    TextTruncate = Enum.TextTruncate.AtEnd,
    TextXAlignment = Enum.TextXAlignment.Left,
    TextColor3 = Color3.fromRGB(190, 190, 200),
    Font = Enum.Font.Code,
    TextSize = 12
}, menu)
local activeCount = create("TextLabel", {
    AnchorPoint = Vector2.new(1, 0),
    Position = UDim2.new(1, -12, 1, -26),
    Size = UDim2.fromOffset(96, 20),
    BackgroundColor3 = Color3.fromRGB(39, 37, 52),
    BorderSizePixel = 0,
    Text = "0 ACTIVE",
    Font = Enum.Font.GothamBold,
    TextSize = 11,
    TextColor3 = Color3.fromRGB(220, 213, 245)
}, menu)
corners(activeCount, 6)
local function report(message)
    if alive then
        status.Text = tostring(message)
    end
end
local audioStatus = create("TextLabel", {
    AnchorPoint = Vector2.new(0.5, 1),
    Position = UDim2.new(0.5, 0, 1, -8),
    Size = UDim2.new(0.94, 0, 0, 36),
    BackgroundColor3 = Color3.fromRGB(18, 18, 22),
    BackgroundTransparency = 0.15,
    BorderSizePixel = 0,
    Font = Enum.Font.Code,
    TextSize = 13,
    TextColor3 = Color3.fromRGB(230, 230, 240),
    TextWrapped = true,
    ZIndex = 100,
    Text = "Loading original click sound..."
}, gui)
local audioLoading, audioReady, audioPendingClick = false, false, false
local audioNextAttempt, audioTemplate, playingSounds = 0, nil, {}
local function playLoadedClick()
    if not alive or not settings.soundEnabled or not audioReady or not audioTemplate then
        return
    end
    for index = #playingSounds, 1, -1 do
        if not playingSounds[index].Parent then
            table.remove(playingSounds, index)
        end
    end
    if #playingSounds >= 24 then
        table.remove(playingSounds, 1):Destroy()
    end
    local sound = audioTemplate:Clone()
    sound.Name, sound.Volume, sound.TimePosition, sound.Parent = "Click", 1, 0, soundFolder
    playingSounds[#playingSounds + 1] = sound
    sound.Ended:Once(function()
        sound:Destroy()
    end)
    sound:Play()
    Debris:AddItem(sound, 30)
end
local function looksLikeMP3(bytes)
    if type(bytes) ~= "string" or #bytes < 16 then
        return false
    end
    if bytes:sub(1, 3) == "ID3" then
        return true
    end
    for index = 1, math.min(#bytes - 3, 4096) do
        local first, second, third = bytes:byte(index, index + 2)
        if first == 255 and bit32.band(second, 224) == 224 and bit32.band(second, 24) ~= 8 and bit32.band(second, 6) ~= 0 and bit32.band(third, 240) ~= 0 and bit32.band(third, 240) ~= 240 and bit32.band(third, 12) ~= 12 then
            return true
        end
    end
    return false
end
local function downloadAudio()
    local requestFunction = (type(request) == "function" and request) or (type(http_request) == "function" and http_request)
    if requestFunction then
        local ok, response = pcall(requestFunction, {Url = AUDIO_URL, Method = "GET"})
        if ok and type(response) == "table" then
            local code = tonumber(response.StatusCode)
            if code and code >= 200 and code < 300 and type(response.Body) == "string" then
                return response.Body
            end
        end
    end
    return game:HttpGet(AUDIO_URL)
end
local function loadAudio()
    if not alive or audioReady or audioLoading or os.clock() < audioNextAttempt then
        return
    end
    audioLoading = true
    audioStatus.Text, audioStatus.Visible = "Loading original click sound...", true
    task.spawn(function()
        local candidate
        local ok, failure = pcall(function()
            assert(type(writefile) == "function", "Local audio needs writefile.")
            local registerAsset = (type(getcustomasset) == "function" and getcustomasset) or (type(getsynasset) == "function" and getsynasset)
            assert(registerAsset, "Local audio asset loading is unavailable.")
            local bytes = downloadAudio()
            assert(looksLikeMP3(bytes), "Downloaded file was not a recognizable MP3.")
            if not alive then
                return
            end
            local path = "voids_original_click_refreshed.mp3"
            writefile(path, bytes)
            local assetId = registerAsset(path)
            assert(type(assetId) == "string" and #assetId > 0, "Invalid audio asset returned.")
            candidate = create("Sound", {Name = "OriginalClickTemplate", SoundId = assetId, Volume = 1, Looped = false}, soundFolder)
            task.spawn(function()
                pcall(function()
                    ContentProvider:PreloadAsync({candidate})
                end)
            end)
            local deadline = os.clock() + 15
            while alive and not candidate.IsLoaded and os.clock() < deadline do
                task.wait(0.05)
            end
            if not alive then
                return
            end
            assert(candidate.IsLoaded, "Local MP3 did not load within 15 seconds.")
            audioTemplate, audioReady = candidate, true
        end)
        audioLoading = false
        if not alive then
            if candidate then
                candidate:Destroy()
            end
            return
        end
        if not ok then
            if candidate then
                candidate:Destroy()
            end
            audioNextAttempt = os.clock() + 3
            audioStatus.Text, audioStatus.Visible = "Audio error: " .. tostring(failure), true
            return
        end
        audioStatus.Visible = false
        if audioPendingClick then
            audioPendingClick = false
            playLoadedClick()
        end
    end)
end
local function clickSound()
    if not settings.soundEnabled then
        return
    end
    if audioReady then
        playLoadedClick()
    else
        audioPendingClick = true
        loadAudio()
    end
end
local function animate(instance, duration, properties, style, direction)
    local tween = TweenService:Create(instance, TweenInfo.new(duration, style or Enum.EasingStyle.Quad, direction or Enum.EasingDirection.Out), properties)
    tween:Play()
    return tween
end
local function button(parent, caption, size, position, callback)
    local control = create("TextButton", {
        Size = size,
        Position = position or UDim2.new(),
        BackgroundColor3 = Color3.fromRGB(31, 31, 39),
        BorderSizePixel = 0,
        BackgroundTransparency = 0.12,
        Text = caption,
        Font = Enum.Font.Code,
        TextSize = 15,
        TextColor3 = Color3.new(1, 1, 1),
        TextStrokeTransparency = 0.55,
        AutoButtonColor = false
    }, parent)
    corners(control, 7)
    local scale = create("UIScale", {Scale = 1}, control)
    local outline = create("UIStroke", {Thickness = 1, Transparency = 0.52}, control)
    rainbowButtons[#rainbowButtons + 1] = {control = control, outline = outline}
    connect(control.InputBegan, function(input)
        if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
            animate(scale, 0.08, {Scale = 0.96})
        end
    end)
    connect(control.InputEnded, function(input)
        if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
            animate(scale, 0.16, {Scale = 1}, Enum.EasingStyle.Back)
        end
    end)
    connect(control.MouseLeave, function()
        animate(scale, 0.12, {Scale = 1})
    end)
    connect(control.Activated, function()
        pcall(clickSound)
        local ok, failure = pcall(callback)
        if not ok then
            report(failure)
            warn(failure)
        end
    end)
    return control
end
local function stopSliderDrag()
    if not activeSlider then
        return
    end
    local drag = activeSlider
    activeSlider = nil
    if drag.scroller.Parent then
        drag.scroller.ScrollingEnabled = drag.wasScrolling
    end
end
local menuOpen = false
local menuAnimation = 0
local function setMenuOpen(open)
    if menuOpen == open then
        return
    end
    menuOpen = open
    menuAnimation = menuAnimation + 1
    local generation = menuAnimation
    if open then
        menu.Visible = true
        animate(menuScale, 0.24, {Scale = 1}, Enum.EasingStyle.Back)
        animate(menu, 0.24, {Position = UDim2.fromScale(0.5, 0.55)})
    else
        stopSliderDrag()
        animate(menuScale, 0.15, {Scale = 0.94})
        animate(menu, 0.15, {Position = UDim2.fromScale(0.5, 0.57)})
        task.delay(0.15, function()
            if alive and menuAnimation == generation and not menuOpen then
                menu.Visible = false
            end
        end)
    end
    animate(logoScale, 0.18, {Scale = open and 1.07 or 1}, Enum.EasingStyle.Back)
end
button(menu, "×", UDim2.fromOffset(34, 28), UDim2.new(1, -44, 0, 7), function()
    setMenuOpen(false)
end)
connect(menu:GetPropertyChangedSignal("Visible"), function()
    if not menu.Visible then
        stopSliderDrag()
    end
end)
connect(logo.Activated, function()
    pcall(clickSound)
    setMenuOpen(not menuOpen)
end)
local tabBar = create("ScrollingFrame", {
    Position = UDim2.fromOffset(12, 42),
    Size = UDim2.new(1, -24, 0, 38),
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
    ScrollBarThickness = 0,
    CanvasSize = UDim2.new(),
    AutomaticCanvasSize = Enum.AutomaticSize.X,
    ScrollingDirection = Enum.ScrollingDirection.X
}, menu)
create("UIListLayout", {
    FillDirection = Enum.FillDirection.Horizontal,
    Padding = UDim.new(0, 5),
    SortOrder = Enum.SortOrder.LayoutOrder
}, tabBar)
local pageHost = create("Frame", {
    Position = UDim2.fromOffset(12, 88),
    Size = UDim2.new(1, -24, 1, -120),
    BackgroundColor3 = Color3.fromRGB(15, 15, 18),
    BackgroundTransparency = 0.6,
    BorderSizePixel = 0,
    ClipsDescendants = true
}, menu)
corners(pageHost, 8)
local function selectTab(name)
    stopSliderDrag()
    for pageName, page in pairs(pages) do
        page.Visible = pageName == name
        animate(tabs[pageName], 0.16, {BackgroundColor3 = pageName == name and Color3.fromRGB(64, 57, 84) or Color3.fromRGB(31, 31, 39)})
        if pageName == name then
            local pageScale = page:FindFirstChild("PageScale")
            if pageScale then
                pageScale.Scale = 0.985
                animate(pageScale, 0.18, {Scale = 1})
            end
        end
    end
end
for order, name in ipairs({"main", "esp", "character", "misc", "settings"}) do
    local page = create("ScrollingFrame", {
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ScrollBarThickness = 3,
        CanvasSize = UDim2.new(),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        ScrollingDirection = Enum.ScrollingDirection.Y,
        Visible = name == "main"
    }, pageHost)
    create("UIScale", {Name = "PageScale", Scale = 1}, page)
    create("UIPadding", {
        PaddingTop = UDim.new(0, 8),
        PaddingBottom = UDim.new(0, 8),
        PaddingLeft = UDim.new(0, 8),
        PaddingRight = UDim.new(0, 8)
    }, page)
    create("UIListLayout", {Padding = UDim.new(0, 7), SortOrder = Enum.SortOrder.LayoutOrder}, page)
    pages[name] = page
    tabs[name] = button(tabBar, name, UDim2.fromOffset(math.max(65, #name * 9 + 18), 34), nil, function()
        selectTab(name)
    end)
    tabs[name].LayoutOrder = order
end
local function controller(name)
    if controllerCache[name] then
        return controllerCache[name]
    end
    local scripts = player:FindFirstChild("PlayerScripts")
    local folder = scripts and scripts:FindFirstChild("Controllers")
    local module = folder and folder:FindFirstChild(name)
    assert(module and module:IsA("ModuleScript"), "Unavailable controller: " .. name)
    local loaded = require(module)
    assert(type(loaded) == "table", "Unsupported controller: " .. name)
    controllerCache[name] = loaded
    return loaded
end
local function activeDuel()
    local duel = controller("SpectateController").CurrentDuelSubject
    if type(duel) ~= "table" or type(duel.Data) ~= "table" or duel.Data.Status ~= "RoundStarted" or type(duel._duelers_by_player) ~= "table" then
        return nil
    end
    return duel
end
local function duelEnemies()
    local duel = activeDuel()
    if not duel then
        return {}
    end
    local enemies = {}
    for opponent, membership in pairs(duel._duelers_by_player) do
        if typeof(opponent) == "Instance" and opponent:IsA("Player") and opponent ~= player and type(membership) == "table" and not membership._is_ally then
            local body = opponent.Character
            local humanoid = body and body:FindFirstChildOfClass("Humanoid")
            local root = body and body:FindFirstChild("HumanoidRootPart")
            if humanoid and humanoid.Health > 0 and root and root:IsA("BasePart") then
                enemies[#enemies + 1] = {character = body, root = root}
            end
        end
    end
    return enemies
end
local function stableDistance(a, b)
    local dx, dy, dz = a.X - b.X, a.Y - b.Y, a.Z - b.Z
    local scale = math.max(math.abs(dx), math.abs(dy), math.abs(dz))
    if scale == 0 then
        return 0
    end
    return scale * math.sqrt((dx / scale) ^ 2 + (dy / scale) ^ 2 + (dz / scale) ^ 2)
end
local function nearestEnemy(position)
    local nearest, best = nil, math.huge
    local ok, enemies = pcall(duelEnemies)
    if not ok then
        report("Enemy TP waiting: " .. tostring(enemies))
        return nil
    end
    for _, enemy in ipairs(enemies) do
        local distance = stableDistance(enemy.root.Position, position)
        if distance < best then
            best, nearest = distance, enemy
        end
    end
    return nearest
end
local function nearestOrbitEnemy(position)
    local ok, duel = pcall(activeDuel)
    if not ok then
        duel = nil
    end
    local selected, best = nil, math.huge
    for _, opponent in ipairs(Players:GetPlayers()) do
        local allowed = opponent ~= player
        if duel then
            local membership = duel._duelers_by_player[opponent]
            allowed = allowed and type(membership) == "table" and not membership._is_ally
        elseif not player.Neutral and not opponent.Neutral and player.Team ~= nil then
            allowed = allowed and opponent.Team ~= player.Team
        end
        local body = opponent.Character
        local humanoid = body and body:FindFirstChildOfClass("Humanoid")
        local root = body and body:FindFirstChild("HumanoidRootPart")
        if allowed and humanoid and humanoid.Health > 0 and root and root:IsA("BasePart") then
            local distance = stableDistance(root.Position, position)
            if distance < best then
                best = distance
                selected = {character = body, root = root}
            end
        end
    end
    return selected
end
local function restoreSilent()
    if silentOwner and rawget(silentOwner, "GetCameraData") == silentWrapper then
        rawset(silentOwner, "GetCameraData", silentPrior)
    end
    silentOwner, silentWrapper, silentPrior = nil, nil, nil
end
local function packetOrigin(packet)
    assert(type(packet) == "table", "Unsupported camera packet")
    for index = 0, 5 do
        assert(finite(packet[string.char(index)]), "Unsupported camera coordinates")
    end
    return Vector3.new(packet[string.char(0)], packet[string.char(1)], packet[string.char(2)])
end
local function packFrame(frame)
    local pitch, yaw, roll = frame:ToOrientation()
    return {
        [string.char(0)] = frame.Position.X,
        [string.char(1)] = frame.Position.Y,
        [string.char(2)] = frame.Position.Z,
        [string.char(3)] = pitch,
        [string.char(4)] = yaw,
        [string.char(5)] = roll
    }
end
local function redirectPacket(packet)
    assert(type(packet) == "table", "Unsupported camera return")
    local cameraOrigin, muzzleOrigin = packetOrigin(packet[string.char(0)]), packetOrigin(packet[string.char(1)])
    local camera, character = Workspace.CurrentCamera, livingCharacter()
    if not camera or not character then
        return packet
    end
    local exclusions = {character}
    local viewModels = Workspace:FindFirstChild("ViewModels")
    if viewModels then
        exclusions[#exclusions + 1] = viewModels
    end
    local params = RaycastParams.new()
    params.FilterType, params.FilterDescendantsInstances = Enum.RaycastFilterType.Exclude, exclusions
    local function visible(origin, part, body)
        local direction = part.Position - origin
        if direction.Magnitude < 0.001 then
            return false
        end
        local hit = Workspace:Raycast(origin, direction, params)
        return not hit or hit.Instance:IsDescendantOf(body)
    end
    local center, bestSquared, selected = camera.ViewportSize / 2, 240 * 240, nil
    for _, enemy in ipairs(duelEnemies()) do
        local head = enemy.character:FindFirstChild("HitboxHead") or enemy.character:FindFirstChild("Head")
        if head and head:IsA("BasePart") then
            local screen, onScreen = camera:WorldToViewportPoint(head.Position)
            local offset = Vector2.new(screen.X, screen.Y) - center
            local squared = offset:Dot(offset)
            if onScreen and screen.Z > 0 and squared <= bestSquared and visible(cameraOrigin, head, enemy.character) and visible(muzzleOrigin, head, enemy.character) then
                bestSquared, selected = squared, head
            end
        end
    end
    if not selected then
        return packet
    end
    local rewritten = table.clone(packet)
    rewritten[string.char(0)] = packFrame(CFrame.lookAt(cameraOrigin, selected.Position))
    rewritten[string.char(1)] = packFrame(CFrame.lookAt(muzzleOrigin, selected.Position))
    rewritten[string.char(2)], rewritten[string.char(3)] = selected, packFrame(CFrame.new())
    return rewritten
end
local function synchronizeSilent()
    if not alive or not flags.silent then
        restoreSilent()
        return
    end
    local fighters = controller("FighterController")
    if not alive or not flags.silent then
        return
    end
    local fighter = fighters.LocalFighter
    if fighter and fighter == silentOwner then
        assert(rawget(fighter, "GetCameraData") == silentWrapper, "Another script changed GetCameraData")
        return
    end
    restoreSilent()
    if type(fighter) ~= "table" then
        return
    end
    local original = fighter.GetCameraData
    assert(type(original) == "function", "GetCameraData unavailable")
    silentOwner, silentPrior = fighter, rawget(fighter, "GetCameraData")
    silentWrapper = function(self, ...)
        local results = table.pack(original(self, ...))
        local weapon = fighter.EquippedItem
        if alive and flags.silent and self == fighter and fighter == fighters.LocalFighter and select("#", ...) == 0 and type(weapon) == "table" and type(weapon.Info) == "table" and weapon.Info.Type == "Gun" then
            local ok, replacement = pcall(redirectPacket, results[1])
            if ok then
                results[1] = replacement
            else
                flags.silent = false
                restoreSilent()
                if alive then
                    refresh()
                    report(replacement)
                end
            end
        end
        return table.unpack(results, 1, results.n)
    end
    rawset(fighter, "GetCameraData", silentWrapper)
end
clearESP = function()
    for opponent, entry in pairs(espEntries) do
        entry.highlight:Destroy()
        entry.billboard:Destroy()
        espEntries[opponent] = nil
    end
end
local function updateESP()
    if not flags.esp then
        clearESP()
        return
    end
    local ok, duel = pcall(activeDuel)
    if not alive or not flags.esp then
        return
    end
    if not ok then
        duel = nil
    end
    local _, ownRoot = livingCharacter()
    local camera = Workspace.CurrentCamera
    local origin = ownRoot and ownRoot.Position or (camera and camera.CFrame.Position)
    local seen = {}
    for _, opponent in ipairs(Players:GetPlayers()) do
        local body = opponent.Character
        local humanoid = body and body:FindFirstChildOfClass("Humanoid")
        local root = body and body:FindFirstChild("HumanoidRootPart")
        local allowed = opponent ~= player and humanoid and humanoid.Health > 0 and root and root:IsA("BasePart")
        if allowed and settings.espTeamCheck then
            if duel then
                local membership = duel._duelers_by_player[opponent]
                allowed = type(membership) == "table" and not membership._is_ally
            else
                allowed = not (not player.Neutral and not opponent.Neutral and player.Team ~= nil and player.Team == opponent.Team)
            end
        end
        if allowed then
            seen[opponent] = true
            local entry = espEntries[opponent]
            if not entry or entry.body ~= body then
                if entry then
                    entry.highlight:Destroy()
                    entry.billboard:Destroy()
                end
                local highlight = create("Highlight", {
                    Name = "PlayerHighlight",
                    Adornee = body,
                    DepthMode = Enum.HighlightDepthMode.AlwaysOnTop,
                    FillColor = Color3.fromRGB(235, 75, 110),
                    OutlineColor = Color3.new(1, 1, 1),
                    FillTransparency = 0.75,
                    OutlineTransparency = 0
                }, espFolder)
                local billboard = create("BillboardGui", {
                    Name = "PlayerLabel",
                    Adornee = root,
                    AlwaysOnTop = true,
                    Size = UDim2.fromOffset(200, 44),
                    StudsOffsetWorldSpace = Vector3.new(0, 3.5, 0)
                }, espFolder)
                local text = create("TextLabel", {
                    Size = UDim2.fromScale(1, 1),
                    BackgroundTransparency = 1,
                    Font = Enum.Font.GothamBold,
                    TextSize = 13,
                    TextColor3 = Color3.new(1, 1, 1),
                    TextStrokeTransparency = 0.2
                }, billboard)
                entry = {body = body, highlight = highlight, billboard = billboard, text = text}
                espEntries[opponent] = entry
            end
            entry.billboard.Adornee = root
            local lines = {}
            if settings.espNames then
                lines[#lines + 1] = opponent.DisplayName .. " (@" .. opponent.Name .. ")"
            end
            if settings.espDistance and origin then
                lines[#lines + 1] = string.format("%.0f studs", (root.Position - origin).Magnitude)
            end
            entry.text.Text = table.concat(lines, "\n")
            entry.billboard.Enabled = #lines > 0
        end
    end
    for opponent, entry in pairs(espEntries) do
        if not seen[opponent] then
            entry.highlight:Destroy()
            entry.billboard:Destroy()
            espEntries[opponent] = nil
        end
    end
end
stopSpeed = function()
    if speedHumanoid and speedHumanoid.Parent and originalWalkSpeed then
        speedHumanoid.WalkSpeed = originalWalkSpeed
    end
    speedHumanoid, originalWalkSpeed = nil, nil
end
local function updateSpeed(humanoid)
    if not flags.velocity then
        stopSpeed()
        return
    end
    if speedHumanoid ~= humanoid then
        stopSpeed()
        speedHumanoid, originalWalkSpeed = humanoid, humanoid.WalkSpeed
    end
    humanoid.WalkSpeed = settings.velocitySpeed
end
stopFlight = function()
    if flightVelocity then
        flightVelocity:Destroy()
    end
    if flightOrientation then
        flightOrientation:Destroy()
    end
    if flightAttachment then
        flightAttachment:Destroy()
    end
    if flightHumanoid and flightHumanoid.Parent then
        flightHumanoid.AutoRotate = flightAutoRotate
    end
    if flightRoot and flightRoot.Parent then
        flightRoot.AssemblyLinearVelocity = Vector3.zero
    end
    flightRoot, flightHumanoid, flightAutoRotate = nil, nil, nil
    flightAttachment, flightVelocity, flightOrientation = nil, nil, nil
end
local function updateFlight(root, humanoid)
    if flightRoot ~= root then
        stopFlight()
        flightRoot, flightHumanoid, flightAutoRotate = root, humanoid, humanoid.AutoRotate
        humanoid.AutoRotate = false
        flightAttachment = create("Attachment", {Name = "VoidsFlyAttachment"}, root)
        flightVelocity = create("LinearVelocity", {
            Name = "VoidsFlyVelocity",
            Attachment0 = flightAttachment,
            RelativeTo = Enum.ActuatorRelativeTo.World,
            VelocityConstraintMode = Enum.VelocityConstraintMode.Vector,
            ForceLimitsEnabled = false,
            VectorVelocity = Vector3.zero
        }, root)
        flightOrientation = create("AlignOrientation", {
            Name = "VoidsFlyOrientation",
            Attachment0 = flightAttachment,
            Mode = Enum.OrientationAlignmentMode.OneAttachment,
            MaxTorque = 1000000000,
            MaxAngularVelocity = 100,
            Responsiveness = 30
        }, root)
    end
    local camera = Workspace.CurrentCamera
    local movement = humanoid.MoveDirection
    local direction = movement
    if camera then
        local look = camera.CFrame.LookVector
        local right = camera.CFrame.RightVector
        local flatForward = Vector3.new(look.X, 0, look.Z)
        local flatRight = Vector3.new(right.X, 0, right.Z)
        if flatForward.Magnitude < 0.001 then
            flatForward = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
        end
        if flatForward.Magnitude < 0.001 then
            flatForward = Vector3.new(0, 0, -1)
        end
        if flatRight.Magnitude < 0.001 then
            flatRight = flatForward.Unit:Cross(Vector3.yAxis)
        end
        local forwardAmount = movement:Dot(flatForward.Unit)
        local sideAmount = movement:Dot(flatRight.Unit)
        direction = look * forwardAmount + right * sideAmount
        flightOrientation.CFrame = camera.CFrame.Rotation
    end
    if direction.Magnitude > 1 then
        direction = direction.Unit
    end
    flightVelocity.VectorVelocity = direction * settings.flySpeed
end
local function verticalFrame(frame, offset)
    return CFrame.new(frame.Position.X, verticalOrigin + offset, frame.Position.Z) * frame.Rotation
end
local function translocateOffset(elapsed)
    local cycle = elapsed % 2.5
    if cycle < 2 then
        return -5.80
    end
    local travel = cycle - 2
    local first, last, alpha
    if travel < 0.25 then
        first, last, alpha = -5.80, 100, travel / 0.25
    else
        first, last, alpha = 100, -5.80, (travel - 0.25) / 0.25
    end
    alpha = math.clamp(alpha, 0, 1)
    local eased = alpha * alpha * (3 - 2 * alpha)
    return first + (last - first) * eased
end
setEnabled = function(name, enabling)
    assert(flags[name] ~= nil and type(enabling) == "boolean", "Unknown feature")
    if flags[name] == enabling then
        return
    end
    movementRevision = movementRevision + 1
    if table.find(movementNames, name) then
        characterOrigin = nil
        phase, motionTime = 0, 0
    end
    flags[name] = enabling
    if name == "ragebot" and not enabling then
        restoreRageCamera()
        restoreRageCollisions()
    end
    if name == "underground" or name == "translocate" then
        local character, root = livingCharacter()
        if enabling and root then
            if trackedCharacter ~= character then
                trackedCharacter, characterOrigin, verticalOrigin = character, nil, nil
            end
            characterOrigin = characterOrigin or root.CFrame
            verticalOrigin = verticalOrigin or root.Position.Y
        end
        if name == "translocate" then
            translocateTime = 0
        end
        if root and verticalOrigin then
            local offset = flags.translocate and translocateOffset(translocateTime) or (flags.underground and -settings.undergroundDepth or 0)
            root.CFrame = verticalFrame(root.CFrame, offset)
            root.AssemblyLinearVelocity, root.AssemblyAngularVelocity = Vector3.zero, Vector3.zero
        end
        if not flags.underground and not flags.translocate then
            verticalOrigin = nil
        end
    end
    if name == "silent" then
        local ok, failure = pcall(synchronizeSilent)
        if not ok then
            flags.silent = false
            restoreSilent()
            report(failure)
        end
    elseif name == "esp" and not enabling then
        clearESP()
    elseif name == "velocity" and not enabling then
        stopSpeed()
    elseif name == "fly" and not enabling then
        stopFlight()
        table.clear(heldFlight)
    end
    if alive then
        refresh()
    end
end
local preferenceButtons = {}
refresh = function()
    local count = 0
    for name, section in pairs(sections) do
        local enabled = flags[name]
        if enabled then
            count = count + 1
        end
        section.toggle.Text = labels[name] .. (enabled and ": on" or ": off")
        section.toggle.BackgroundColor3 = enabled and Color3.fromRGB(54, 49, 73) or Color3.fromRGB(31, 31, 39)
    end
    activeCount.Text = tostring(count) .. " ACTIVE"
    for name, entry in pairs(preferenceButtons) do
        entry.control.Text = entry.caption .. (settings[name] and ": on" or ": off")
    end
    hoveringText.Visible = settings.textVisible
end
local function makeSection(name, pageName, order)
    local container = create("Frame", {Size = UDim2.new(1, -4, 0, 44), BackgroundTransparency = 1, LayoutOrder = order}, pages[pageName])
    local toggle = button(container, labels[name] .. ": off", UDim2.new(1, -50, 0, 42), nil, function()
        setEnabled(name, not flags[name])
    end)
    local options = create("Frame", {
        Position = UDim2.fromOffset(0, 50),
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        Visible = false
    }, container)
    local layout = create("UIListLayout", {Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder}, options)
    local function resize()
        container.Size = UDim2.new(1, -4, 0, options.Visible and 56 + layout.AbsoluteContentSize.Y or 44)
    end
    local arrow
    arrow = button(container, "v", UDim2.fromOffset(42, 42), UDim2.new(1, -42, 0, 0), function()
        stopSliderDrag()
        options.Visible = not options.Visible
        arrow.Text = options.Visible and "^" or "v"
        resize()
    end)
    connect(layout:GetPropertyChangedSignal("AbsoluteContentSize"), resize)
    sections[name] = {toggle = toggle, options = options, page = pages[pageName]}
end
for order, name in ipairs({
    "void",
    "orbit",
    "kick",
    "silent",
    "tp",
    "baiting",
    "underground",
    "translocate",
    "desync",
    "ragebot"
}) do
    makeSection(name, "main", order)
end
makeSection("esp", "esp", 1)
makeSection("velocity", "character", 1)
makeSection("fly", "character", 2)
local function addSlider(sectionName, key, caption, minimum, maximum, step, logarithmic)
    local section = sections[sectionName]
    local row = create("Frame", {Size = UDim2.new(1, 0, 0, 72), BackgroundTransparency = 1}, section.options)
    create("TextLabel", {
        Size = UDim2.new(0.4, 0, 0, 26),
        BackgroundTransparency = 1,
        Text = caption,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextColor3 = Color3.fromRGB(220, 220, 230),
        Font = Enum.Font.Code,
        TextSize = 14
    }, row)
    local valueBox = create("TextBox", {
        Position = UDim2.fromScale(0.4, 0),
        Size = UDim2.new(0.6, 0, 0, 26),
        BackgroundColor3 = Color3.fromRGB(30, 30, 36),
        BorderSizePixel = 0,
        TextColor3 = Color3.new(1, 1, 1),
        ClearTextOnFocus = false,
        Font = Enum.Font.Code,
        TextSize = 13
    }, row)
    corners(valueBox, 4)
    local hitArea = create("Frame", {
        Position = UDim2.fromOffset(0, 29),
        Size = UDim2.new(1, 0, 0, 40),
        BackgroundTransparency = 1,
        Active = true
    }, row)
    local track = create("Frame", {
        Position = UDim2.new(0, 12, 0.5, -4),
        Size = UDim2.new(1, -24, 0, 8),
        BackgroundColor3 = Color3.fromRGB(49, 49, 60),
        BorderSizePixel = 0
    }, hitArea)
    corners(track, 4)
    local fill = create("Frame", {
        Size = UDim2.fromScale(0, 1),
        BackgroundColor3 = Color3.fromRGB(100, 145, 255),
        BorderSizePixel = 0
    }, track)
    corners(fill, 4)
    sliderFills[#sliderFills + 1] = fill
    local knob = create("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0, 0.5),
        Size = UDim2.fromOffset(22, 22),
        BackgroundColor3 = Color3.fromRGB(235, 240, 255),
        BorderSizePixel = 0
    }, track)
    corners(knob, 11)
    local function showValue()
        local value = settings[key]
        local alpha = logarithmic and math.log(value / minimum) / math.log(maximum / minimum) or (value - minimum) / (maximum - minimum)
        alpha = math.clamp(alpha, 0, 1)
        fill.Size, knob.Position = UDim2.fromScale(alpha, 1), UDim2.fromScale(alpha, 0.5)
        valueBox.Text = string.format(step < 1 and "%.2f" or "%.0f", value)
    end
    local function setValue(value)
        if finite(value) then
            value = math.clamp(value, minimum, maximum)
            if value > minimum and value < maximum then
                value = minimum + math.floor((value - minimum) / step + 0.5) * step
            end
            settings[key] = math.clamp(value, minimum, maximum)
        end
        showValue()
    end
    local function updateFromX(screenX)
        if track.AbsoluteSize.X <= 0 then
            return
        end
        local alpha = math.clamp((screenX - track.AbsolutePosition.X) / track.AbsoluteSize.X, 0, 1)
        if alpha == 0 then
            setValue(minimum)
        elseif alpha == 1 then
            setValue(maximum)
        elseif logarithmic then
            setValue(minimum * (maximum / minimum) ^ alpha)
        else
            setValue(minimum + (maximum - minimum) * alpha)
        end
    end
    connect(hitArea.InputBegan, function(input)
        local kind = input.UserInputType
        if kind ~= Enum.UserInputType.Touch and kind ~= Enum.UserInputType.MouseButton1 then
            return
        end
        stopSliderDrag()
        valueBox:ReleaseFocus()
        activeSlider = {
            input = input,
            isTouch = kind == Enum.UserInputType.Touch,
            update = updateFromX,
            scroller = section.page,
            wasScrolling = section.page.ScrollingEnabled
        }
        section.page.ScrollingEnabled = false
        updateFromX(input.Position.X)
    end)
    connect(valueBox.FocusLost, function()
        setValue(tonumber(valueBox.Text))
    end)
    sliders[key] = showValue
    showValue()
end
connect(Input.InputChanged, function(input)
    local drag = activeSlider
    if not drag then
        return
    end
    if drag.isTouch then
        if input == drag.input then
            drag.update(input.Position.X)
        end
    elseif input.UserInputType == Enum.UserInputType.MouseMovement then
        drag.update(input.Position.X)
    end
end)
connect(Input.InputEnded, function(input)
    heldFlight[input] = nil
    local drag = activeSlider
    if drag and ((drag.isTouch and input == drag.input) or (not drag.isTouch and input.UserInputType == Enum.UserInputType.MouseButton1)) then
        stopSliderDrag()
    end
end)
connect(Input.WindowFocusReleased, function()
    stopSliderDrag()
    table.clear(heldFlight)
end)
local axisRow = create("Frame", {Size = UDim2.new(1, 0, 0, 32), BackgroundTransparency = 1}, sections.void.options)
local axisX, axisY, methodButton
local function refreshVoid()
    axisX.Text, axisY.Text = settings.axis == "X" and "[X]" or "X", settings.axis == "Y" and "[Y]" or "Y"
    methodButton.Text = "method: " .. settings.method
end
axisX = button(axisRow, "X", UDim2.fromOffset(44, 30), nil, function()
    settings.axis = "X"
    refreshVoid()
end)
axisY = button(axisRow, "Y", UDim2.fromOffset(44, 30), UDim2.fromOffset(50, 0), function()
    settings.axis = "Y"
    refreshVoid()
end)
methodButton = button(sections.void.options, "method: position", UDim2.new(1, 0, 0, 32), nil, function()
    local methods = {"position", "normal", "tp", "sway"}
    settings.method = methods[(table.find(methods, settings.method) or 1) % #methods + 1]
    refreshVoid()
end)
refreshVoid()
local orbitMethodButton
local function refreshOrbitMethod()
    orbitMethodButton.Text = "method: " .. settings.orbitMethod
end
orbitMethodButton = button(sections.orbit.options, "method: normal", UDim2.new(1, 0, 0, 32), nil, function()
    settings.orbitMethod = settings.orbitMethod == "normal" and "roundy" or "normal"
    orbitAngle = 0
    refreshOrbitMethod()
end)
refreshOrbitMethod()
addSlider("void", "distance", "distance", 1, MAX_DISTANCE, 1, true)
addSlider("orbit", "orbitSpeed", "speed (studs/sec)", 0, 100, 0.1, false)
addSlider("underground", "undergroundDepth", "depth", 0, 7, 0.01, false)
addSlider("velocity", "velocitySpeed", "speed", 0, 100, 1, false)
addSlider("fly", "flySpeed", "speed", 0, 500, 1, false)
local function optionText(parent, text, order)
    return create("TextLabel", {
        Size = UDim2.new(1, 0, 0, 38),
        BackgroundTransparency = 1,
        Text = text,
        TextWrapped = true,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextColor3 = Color3.fromRGB(185, 185, 195),
        Font = Enum.Font.Code,
        TextSize = 12,
        LayoutOrder = order or 0
    }, parent)
end
optionText(sections.void.options, "Sway radius follows distance • Maximum: 1 sextillion studs")
optionText(sections.silent.options, "Head target • 240px FOV • visible enemies")
optionText(sections.tp.options, "Active duel enemies • 5 studs behind")
optionText(sections.baiting.options, "500 studs back • alternating ±400 studs")
optionText(sections.translocate.options, "-5.80 studs • hold 2 seconds • rise +100 • return • repeat")
optionText(sections.kick.options, "Client-side reposition only; does not kick players.")
optionText(sections.desync.options, "Rapid local displacement; server damage and hits still apply.")
optionText(sections.ragebot.options, "Follows living opponents in an active duel; excludes allies.")
optionText(sections.velocity.options, "Walk speed up to 100. Turning off restores the previous speed.")
optionText(sections.fly.options, "Move with the stick; aim the camera up or down to climb or descend. Fly stays active with other modes.")
local function preference(parent, key, caption)
    local control = button(parent, caption, UDim2.new(1, -4, 0, 36), nil, function()
        settings[key] = not settings[key]
        if key == "soundEnabled" and not settings[key] then
            for _, sound in ipairs(playingSounds) do
                if sound.Parent then
                    sound:Stop()
                end
            end
        end
        refresh()
    end)
    preferenceButtons[key] = {control = control, caption = caption}
    return control
end
preference(sections.esp.options, "espNames", "names")
preference(sections.esp.options, "espDistance", "distance labels")
preference(sections.esp.options, "espTeamCheck", "enemy team check")
preference(pages.settings, "textVisible", "hovering text")
preference(pages.settings, "soundEnabled", "click sound")
local artworkButton
artworkButton = button(pages.settings, "background: balanced", UDim2.new(1, -4, 0, 42), nil, function()
    artworkStyle = artworkStyle % #artworkStyles + 1
    local style = artworkStyles[artworkStyle]
    artworkButton.Text = "background: " .. style.name
    animate(pageHost, 0.2, {BackgroundTransparency = style.panel})
    report("Background: " .. style.name)
end)
button(pages.settings, "test / retry original click sound", UDim2.new(1, -4, 0, 36), nil, function()
    if audioReady then
        report("Original click sound loaded")
    else
        audioNextAttempt = 0
        audioPendingClick = true
        loadAudio()
    end
end)
local function stopAll(restorePosition)
    movementRevision = movementRevision + 1
    for name in pairs(flags) do
        flags[name] = false
    end
    restoreSilent()
    clearESP()
    stopSpeed()
    stopFlight()
    restoreRageCamera()
    restoreRageCollisions()
    table.clear(heldFlight)
    local character, root = livingCharacter()
    if restorePosition and character and character == trackedCharacter and characterOrigin then
        root.CFrame = characterOrigin
        root.AssemblyLinearVelocity, root.AssemblyAngularVelocity = Vector3.zero, Vector3.zero
    end
    characterOrigin, verticalOrigin = nil, nil
    phase, motionTime, translocateTime = 0, 0, 0
    refresh()
end
local configName = create("TextBox", {
    Size = UDim2.new(1, -4, 0, 38),
    BackgroundColor3 = Color3.fromRGB(30, 30, 36),
    BorderSizePixel = 0,
    Text = "default",
    PlaceholderText = "Config name",
    ClearTextOnFocus = false,
    TextColor3 = Color3.new(1, 1, 1),
    Font = Enum.Font.Code,
    TextSize = 15
}, pages.settings)
corners(configName, 5)
local configNames, selectedConfig = {}, 0
local configListButton
local configBusy = false
local function validConfigName(value)
    assert(type(value) == "string", "Enter a config name.")
    local name = value:match("^%s*(.-)%s*$")
    assert(#name >= 1 and #name <= 48 and name:match("^[%w _%-]+$"), "Name: 1–48 letters, numbers, spaces, _ or - only.")
    return name
end
local function ensureConfigFolder()
    assert(type(isfolder) == "function" and type(makefolder) == "function", "Executor folder APIs are unavailable.")
    if not isfolder(CONFIG_ROOT) then
        makefolder(CONFIG_ROOT)
    end
    if not isfolder(CONFIG_FOLDER) then
        makefolder(CONFIG_FOLDER)
    end
end
local function configPath(name)
    return CONFIG_FOLDER .. "/" .. validConfigName(name) .. ".json"
end
local function refreshConfigList()
    ensureConfigFolder()
    assert(type(listfiles) == "function", "Executor listfiles is unavailable.")
    local found, unique = {}, {}
    for _, path in ipairs(listfiles(CONFIG_FOLDER)) do
        if type(path) == "string" then
            local filename = path:gsub("\\", "/"):match("([^/]+)$")
            local name = filename and filename:match("^(.-)%.json$")
            if name then
                local ok, clean = pcall(validConfigName, name)
                if ok and clean == name and not unique[name] then
                    found[#found + 1], unique[name] = name, true
                end
            end
        end
    end
    table.sort(found, function(first, second)
        return first:lower() < second:lower()
    end)
    configNames = found
    selectedConfig = table.find(configNames, configName.Text) or 0
    configListButton.Text = #found == 0 and "saved configs: none" or "saved configs: " .. #found .. " (tap to select)"
end
local numberRanges = {
    distance = {1, MAX_DISTANCE},
    orbitSpeed = {0, 100},
    undergroundDepth = {0, 7},
    velocitySpeed = {0, 100},
    flySpeed = {0, 500}
}
local booleanSettings = {"espNames", "espDistance", "espTeamCheck", "textVisible", "soundEnabled"}
local function validateConfig(decoded)
    assert(type(decoded) == "table" and decoded.version == 1, "Unsupported config version.")
    assert(type(decoded.settings) == "table" and type(decoded.enabled) == "table", "Invalid config structure.")
    local result = {settings = {}, enabled = {}}
    for name, range in pairs(numberRanges) do
        local value = decoded.settings[name]
        assert(finite(value) and value >= range[1] and value <= range[2], "Invalid config value: " .. name)
        result.settings[name] = value
    end
    for _, name in ipairs(booleanSettings) do
        assert(type(decoded.settings[name]) == "boolean", "Invalid config option: " .. name)
        result.settings[name] = decoded.settings[name]
    end
    assert(decoded.settings.axis == "X" or decoded.settings.axis == "Y", "Invalid axis.")
    assert(table.find({"position", "normal", "tp", "sway"}, decoded.settings.method), "Invalid method.")
    result.settings.axis, result.settings.method = decoded.settings.axis, decoded.settings.method
    local orbitMethod = decoded.settings.orbitMethod or "normal"
    assert(orbitMethod == "normal" or orbitMethod == "roundy", "Invalid orbit method.")
    result.settings.orbitMethod = orbitMethod
    for _, name in ipairs(featureOrder) do
        local value = decoded.enabled[name]
        if (name == "desync" or name == "ragebot") and value == nil then
            value = false
        end
        assert(type(value) == "boolean", "Invalid feature state: " .. name)
        result.enabled[name] = value
    end
    return result
end
local function configAction(callback)
    if configBusy then
        report("Config operation already running.")
        return
    end
    configBusy = true
    local ok, failure = pcall(callback)
    configBusy = false
    if not ok then
        report("Config: " .. tostring(failure))
    end
end
button(pages.settings, "voids preset", UDim2.new(1, -4, 0, 42), nil, function()
    configAction(function()
        local preset = validateConfig({
            version = 1,
            settings = {
                method = "sway",
                axis = "Y",
                distance = 1e21,
                orbitSpeed = 100,
                flySpeed = 500,
                velocitySpeed = 82,
                undergroundDepth = 5.6,
                espNames = true,
                espDistance = true,
                espTeamCheck = true,
                soundEnabled = true,
                textVisible = true
            },
            enabled = {
                tp = false,
                underground = false,
                velocity = false,
                orbit = true,
                fly = true,
                silent = false,
                kick = true,
                void = true,
                baiting = false,
                esp = false,
                translocate = false
            }
        })
        stopSliderDrag()
        stopAll(true)
        for key, value in pairs(preset.settings) do
            settings[key] = value
        end
        for _, update in pairs(sliders) do
            update()
        end
        refreshVoid()
        refreshOrbitMethod()
        local failed = {}
        for _, feature in ipairs(featureOrder) do
            if not alive then
                return
            end
            if preset.enabled[feature] then
                local ok = pcall(setEnabled, feature, true)
                if not ok or not flags[feature] then
                    pcall(setEnabled, feature, false)
                    failed[#failed + 1] = labels[feature]
                end
            end
        end
        refresh()
        report(#failed == 0 and "Voids preset loaded" or "Preset unavailable: " .. table.concat(failed, ", "))
    end)
end)
configListButton = button(pages.settings, "saved configs: tap to refresh", UDim2.new(1, -4, 0, 36), nil, function()
    configAction(function()
        refreshConfigList()
        if #configNames > 0 then
            selectedConfig = selectedConfig % #configNames + 1
            configName.Text = configNames[selectedConfig]
            configListButton.Text = "selected: " .. configName.Text
        end
    end)
end)
button(pages.settings, "save config", UDim2.new(1, -4, 0, 36), nil, function()
    configAction(function()
        ensureConfigFolder()
        assert(type(writefile) == "function", "Executor writefile is unavailable.")
        local name = validConfigName(configName.Text)
        local encoded = HttpService:JSONEncode({version = 1, settings = settings, enabled = flags})
        writefile(configPath(name), encoded)
        configName.Text = name
        pcall(refreshConfigList)
        report("Saved: " .. name)
    end)
end)
button(pages.settings, "load config", UDim2.new(1, -4, 0, 36), nil, function()
    configAction(function()
        ensureConfigFolder()
        assert(type(readfile) == "function" and type(isfile) == "function", "Executor read APIs are unavailable.")
        local name = validConfigName(configName.Text)
        local path = configPath(name)
        assert(isfile(path), "Config does not exist: " .. name)
        local encoded = readfile(path)
        assert(type(encoded) == "string" and #encoded <= 65536, "Config exceeds 64 KiB.")
        local validated = validateConfig(HttpService:JSONDecode(encoded))
        stopSliderDrag()
        stopAll(true)
        for key, value in pairs(validated.settings) do
            settings[key] = value
        end
        for _, update in pairs(sliders) do
            update()
        end
        refreshVoid()
        refreshOrbitMethod()
        local failedFeatures = {}
        for _, feature in ipairs(featureOrder) do
            if not alive then
                return
            end
            if validated.enabled[feature] then
                local ok = pcall(setEnabled, feature, true)
                if not ok or not flags[feature] then
                    pcall(setEnabled, feature, false)
                    failedFeatures[#failedFeatures + 1] = labels[feature]
                end
            end
        end
        if not settings.soundEnabled then
            for _, sound in ipairs(playingSounds) do
                if sound.Parent then
                    sound:Stop()
                end
            end
        end
        refresh()
        configName.Text = name
        report(#failedFeatures == 0 and "Loaded: " .. name or "Loaded; unavailable: " .. table.concat(failedFeatures, ", "))
    end)
end)
button(pages.settings, "delete config", UDim2.new(1, -4, 0, 36), nil, function()
    configAction(function()
        ensureConfigFolder()
        assert(type(delfile) == "function" and type(isfile) == "function", "Executor delete APIs are unavailable.")
        local name = validConfigName(configName.Text)
        local path = configPath(name)
        assert(isfile(path), "Config does not exist: " .. name)
        delfile(path)
        pcall(refreshConfigList)
        report("Deleted: " .. name)
    end)
end)
button(pages.settings, "refresh configs", UDim2.new(1, -4, 0, 36), nil, function()
    configAction(function()
        refreshConfigList()
        report("Config list refreshed")
    end)
end)
optionText(pages.settings, "Folder: " .. CONFIG_FOLDER .. " • Save replaces the same name. Load restores settings and enabled buttons.")
button(pages.settings, "stop all", UDim2.new(1, -4, 0, 36), nil, function()
    stopAll(true)
    report("All features stopped")
end)
button(pages.settings, "close script", UDim2.new(1, -4, 0, 36), nil, function()
    stopAll(true)
    gui:Destroy()
end)
local elapsed = 0
connect(RunService.RenderStepped, function(deltaTime)
    elapsed = elapsed + deltaTime
    local color = Color3.fromHSV((elapsed * 0.15) % 1, 0.8, 1)
    hoveringText.TextColor3 = color
    hoveringText.Position = UDim2.new(0.5, 0, 0.5, math.sin(elapsed * 2) * 6)
    logoStroke.Color, menuStroke.Color = color, color
    if menuOpen then
        menuArtwork.ImageTransparency = math.clamp(artworkStyles[artworkStyle].transparency + 0.025 * math.sin(elapsed * 1.4), 0, 1)
        for _, fill in ipairs(sliderFills) do
            fill.BackgroundColor3 = color
        end
    end
    for index, entry in ipairs(rainbowButtons) do
        local buttonColor = Color3.fromHSV((elapsed * 0.15 + index * 0.025) % 1, 0.8, 1)
        entry.control.TextColor3, entry.outline.Color = buttonColor, buttonColor
    end
end)
local silentCheck, espCheck, movementBusy = 0, 0, false
connect(RunService.Heartbeat, function(deltaTime)
    if movementBusy or configBusy then
        return
    end
    movementBusy = true
    local ok, failure = pcall(function()
        silentCheck = silentCheck + deltaTime
        espCheck = espCheck + deltaTime
        if flags.silent and silentCheck >= 0.2 then
            silentCheck = 0
            local silentOk, silentFailure = pcall(synchronizeSilent)
            if not silentOk then
                flags.silent = false
                restoreSilent()
                if alive then
                    refresh()
                    report(silentFailure)
                end
            end
        end
        if flags.esp and espCheck >= 0.1 then
            espCheck = 0
            local espOk, espFailure = pcall(updateESP)
            if not espOk then
                flags.esp = false
                clearESP()
                if alive then
                    refresh()
                    report(espFailure)
                end
            end
        end
        if not alive then
            return
        end
        local character, root, humanoid = livingCharacter()
        if not character then
            restoreRageCamera()
            trackedCharacter, characterOrigin, verticalOrigin = nil, nil, nil
            translocateTime = 0
            stopSpeed()
            stopFlight()
            table.clear(heldFlight)
            return
        end
        if trackedCharacter ~= character then
            trackedCharacter, characterOrigin, verticalOrigin = character, nil, nil
            motionTime, phase, translocateTime = 0, 0, 0
        end
        updateSpeed(humanoid)
        local movementActive = flags.void or flags.orbit or flags.tp or flags.baiting or flags.desync or flags.ragebot
        if flags.ragebot then
            ensureRageCamera(root)
            for _, part in ipairs(character:GetDescendants()) do
                if part:IsA("BasePart") then
                    if rageCollisions[part] == nil then
                        rageCollisions[part] = part.CanCollide
                    end
                    part.CanCollide = false
                end
            end
        end
        local verticalActive = flags.underground or flags.translocate
        if flags.fly then
            updateFlight(root, humanoid)
        else
            stopFlight()
        end
        if not movementActive and not verticalActive and not flags.kick then
            return
        end
        characterOrigin = characterOrigin or root.CFrame
        local capturedVerticalOrigin = false
        if verticalActive and not verticalOrigin then
            verticalOrigin, translocateTime, capturedVerticalOrigin = root.Position.Y, 0, true
        end
        local revision = movementRevision
        motionTime = motionTime + deltaTime
        if flags.void then
            voidSwayAngle = (voidSwayAngle + deltaTime * 2 * math.pi / VOID_SWAY_PERIOD) % (2 * math.pi)
        end
        if flags.orbit then
            local radius = settings.orbitMethod == "roundy" and 5 or ORBIT_RADIUS
            orbitAngle = (orbitAngle + (settings.orbitSpeed / radius) * deltaTime) % (2 * math.pi)
        end
        phase = (phase + 1) % 1000000
        if flags.translocate and not capturedVerticalOrigin then
            translocateTime = translocateTime + deltaTime
        end
        local nextFrame, moving = root.CFrame, false
        local activeModes = {}
        for _, name in ipairs(movementNames) do
            if flags[name] then
                activeModes[#activeModes + 1] = name
            end
        end
        local selectedMode = #activeModes > 0 and activeModes[(phase % #activeModes) + 1] or nil
        if flags.ragebot then
            selectedMode = "ragebot"
        end
        if selectedMode then
            modePhases[selectedMode] = (modePhases[selectedMode] + 1) % 1000000
        end
        if selectedMode == "void" then
            local origin, distance = characterOrigin.Position, settings.distance
            local side = modePhases.void % 2 == 0 and 1 or -1
            local offset
            if settings.method == "sway" then
                local radius = distance
                offset = Vector3.new(math.cos(voidSwayAngle) * radius, -distance, math.sin(voidSwayAngle) * radius)
            elseif settings.method == "position" then
                offset = settings.axis == "X" and Vector3.new(side * distance, -distance, 0) or Vector3.new(0, -distance * (side == 1 and 1 or 1.5), 0)
            elseif settings.method == "normal" then
                offset = Vector3.new(side * distance, -distance, 0)
            else
                local offsets = {
                    Vector3.new(0, -distance, distance),
                    Vector3.new(-distance, -distance * 1.5, distance),
                    Vector3.new(distance, -distance, distance),
                    Vector3.new(0, -distance * 2, distance * 2)
                }
                offset = offsets[modePhases.void % 4 + 1]
            end
            nextFrame, moving = CFrame.new(origin + offset) * characterOrigin.Rotation, true
        elseif selectedMode == "orbit" or selectedMode == "tp" or selectedMode == "ragebot" then
            local enemy
            if selectedMode == "orbit" then
                enemy = nearestOrbitEnemy(root.Position)
            else
                enemy = nearestEnemy(root.Position)
            end
            if not alive or revision ~= movementRevision then
                return
            end
            if enemy and enemy.root.Parent then
                local target, position = enemy.root, nil
                if selectedMode == "orbit" then
                    local angle = orbitAngle
                    if settings.orbitMethod == "roundy" then
                        local forward = Vector3.new(target.CFrame.LookVector.X, 0, target.CFrame.LookVector.Z)
                        if forward.Magnitude < 0.001 then
                            forward = Vector3.new(0, 0, -1)
                        else
                            forward = forward.Unit
                        end
                        local right = forward:Cross(Vector3.yAxis)
                        position = target.Position + Vector3.new(0, 5, 0) - right * (math.cos(angle) * 5) + forward * (math.sin(angle) * 5)
                    else
                        position = target.Position + Vector3.new(math.cos(angle) * ORBIT_RADIUS, 0, math.sin(angle) * ORBIT_RADIUS)
                    end
                elseif selectedMode == "ragebot" then
                    position = target.Position
                else
                    position = target.Position - target.CFrame.LookVector * 5
                end
                if selectedMode == "ragebot" then
                    nextFrame = CFrame.new(position) * root.CFrame.Rotation
                else
                    nextFrame = CFrame.lookAt(position, target.Position)
                end
                moving = true
            end
        elseif selectedMode == "baiting" then
            local side = modePhases.baiting % 2 == 0 and 1 or -1
            nextFrame, moving = characterOrigin * CFrame.new(side * 400, 0, 500), true
        elseif selectedMode == "desync" then
            local side = modePhases.desync % 2 == 0 and 1 or -1
            nextFrame, moving = characterOrigin * CFrame.new(side * 12, 0, 0), true
        end
        if verticalActive and selectedMode ~= "ragebot" then
            local offset = flags.translocate and translocateOffset(translocateTime) or -settings.undergroundDepth
            nextFrame, moving = verticalFrame(nextFrame, offset), true
        end
        if not alive or revision ~= movementRevision or player.Character ~= character then
            return
        end
        if moving then
            local position = nextFrame.Position
            assert(finite(position.X) and finite(position.Y) and finite(position.Z), "Invalid movement coordinates")
            root.CFrame = nextFrame
            root.AssemblyLinearVelocity = flags.fly and flightVelocity and flightVelocity.VectorVelocity or Vector3.zero
            root.AssemblyAngularVelocity = Vector3.zero
        end
        if flags.kick then
            local targetPosition = CFrame.new(9000, 9000, 9000)
            for _, other in ipairs(Players:GetPlayers()) do
                if other ~= player and other.Character then
                    local otherRoot = other.Character:FindFirstChild("HumanoidRootPart")
                    if otherRoot and otherRoot:IsA("BasePart") then
                        otherRoot.CFrame = targetPosition
                        otherRoot.AssemblyLinearVelocity = Vector3.zero
                    end
                end
            end
        end
    end)
    movementBusy = false
    if not ok and alive then
        movementRevision = movementRevision + 1
        for _, name in ipairs(movementNames) do
            flags[name] = false
        end
        flags.underground, flags.translocate, flags.kick, flags.fly, flags.velocity = false, false, false, false, false
        translocateTime = 0
        stopFlight()
        stopSpeed()
        restoreRageCamera()
        restoreRageCollisions()
        refresh()
        report(failure)
    end
end)
gui.Destroying:Connect(function()
    alive = false
    movementRevision = movementRevision + 1
    stopSliderDrag()
    for name in pairs(flags) do
        flags[name] = false
    end
    restoreSilent()
    clearESP()
    stopFlight()
    stopSpeed()
    restoreRageCamera()
    restoreRageCollisions()
    for _, connection in ipairs(connections) do
        connection:Disconnect()
    end
end)
selectTab("main")
refresh()
local configOk, configFailure = pcall(refreshConfigList)
if not configOk then
    report("Configs unavailable: " .. tostring(configFailure))
end
loadAudio()
