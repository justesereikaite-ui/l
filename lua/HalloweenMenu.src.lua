--[[
    Halloween menu on LinoriaLib (violin-suzutsuki/LinoriaLib, main).
    Executor needs: loadstring, game:HttpGet, getgenv, CoreGui access.
    For the eye button image and the sounds it also needs: writefile, makefolder and getcustomasset (or getsynasset).
    Without those the button shows a skull glyph and the menu is silent; everything else still works.
]]

local Config = {
    Repo = 'https://raw.githubusercontent.com/violin-suzutsuki/LinoriaLib/main/',
    Folder = 'HalloweenMenu',
    Title = 'HALLOWEEN.menu',
    EyeAssetId = nil, -- optional 'rbxassetid://<id>' to use instead of the embedded eye image
}

local EMBEDDED = {} --@EMBEDDED@

local Players = game:GetService('Players')
local RunService = game:GetService('RunService')
local TweenService = game:GetService('TweenService')
local CoreGui = game:GetService('CoreGui')
local LocalPlayer = Players.LocalPlayer

local env = getgenv()
if type(env.HalloweenMenuUnload) == 'function' then pcall(env.HalloweenMenuUnload) end

local Library = loadstring(game:HttpGet(Config.Repo .. 'Library.lua'))()
local SaveManager = loadstring(game:HttpGet(Config.Repo .. 'addons/SaveManager.lua'))()

local Alive = true
local Ready = false

---------------------------------------------------------------- pure helpers
local B64 = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/'
local B64Index = {}
for i = 1, 64 do B64Index[B64:byte(i)] = i - 1 end

local function b64decode(s)
    local out, chunk, n = {}, {}, 0
    local acc, bits = 0, 0
    for i = 1, #s do
        local v = B64Index[s:byte(i)]
        if v then
            acc = acc * 64 + v
            bits = bits + 6
            if bits >= 8 then
                bits = bits - 8
                local p = 2 ^ bits
                local byte = math.floor(acc / p)
                acc = acc - byte * p
                n = n + 1
                chunk[n] = string.char(byte)
                if n == 4096 then
                    out[#out + 1] = table.concat(chunk, '', 1, n)
                    n = 0
                end
            end
        end
    end
    out[#out + 1] = table.concat(chunk, '', 1, n)
    return table.concat(out)
end

local function wrapUnit(v, period)
    return (math.abs(v) % period) / period
end

local function formatCoord(v)
    return string.format('%.2f', v)
end

local function isFiniteVector(v)
    local function ok(n) return n == n and n > -1e7 and n < 1e7 end
    return ok(v.X) and ok(v.Y) and ok(v.Z)
end

local function glitchTitle(title)
    local pool = '#@%&$?'
    local chars = {}
    for i = 1, #title do
        local c = title:sub(i, i)
        if c ~= '.' and math.random() < 0.18 then
            local k = math.random(1, #pool)
            c = pool:sub(k, k)
        end
        chars[i] = c
    end
    return table.concat(chars)
end

---------------------------------------------------------------- executor assets
local getAsset = getcustomasset or getsynasset
local canAssets = type(writefile) == 'function' and type(makefolder) == 'function' and type(getAsset) == 'function'

local function materialize(name)
    local entry = EMBEDDED[name]
    if not canAssets or not entry then return nil end
    local ok, result = pcall(function()
        if type(isfolder) ~= 'function' or not isfolder(Config.Folder) then makefolder(Config.Folder) end
        local path = Config.Folder .. '/' .. name .. '.' .. entry[1]
        writefile(path, b64decode(entry[2]))
        return getAsset(path)
    end)
    if ok and type(result) == 'string' and result ~= '' then return result end
    return nil
end

---------------------------------------------------------------- window
local Window = Library:CreateWindow({
    Title = Config.Title,
    Center = true,
    AutoShow = false,
    TabPadding = 8,
    MenuFadeTime = 0.2,
    Size = UDim2.fromOffset(560, 470),
})

local Tabs = {
    HvH = Window:AddTab('HvH'),
    Combat = Window:AddTab('Combat'),
    Visuals = Window:AddTab('Visuals'),
    Settings = Window:AddTab('Settings'),
}

local AA = Tabs.HvH:AddLeftGroupbox('Anti-Aim')
AA:AddToggle('AntiAimEnabled', { Text = 'Enable anti-aim', Default = false })
AA:AddDropdown('AntiAimPitch', { Text = 'Pitch', Values = { 'Down', 'Up', 'Zero', 'Jitter' }, Default = 1 })
AA:AddDropdown('AntiAimYaw', { Text = 'Yaw', Values = { 'Static', 'Spin', 'Jitter', 'Backward' }, Default = 2 })
AA:AddSlider('AntiAimSpinSpeed', { Text = 'Spin speed', Default = 35, Min = 1, Max = 100, Rounding = 0 })
AA:AddToggle('AntiAimDesync', { Text = 'Desync', Default = false })

local EX = Tabs.HvH:AddRightGroupbox('Exploits')
EX:AddToggle('DoubleTap', { Text = 'Double tap', Default = false })
EX:AddToggle('FakeLag', { Text = 'Fake lag', Default = false })
EX:AddSlider('FakeLagLimit', { Text = 'Fake lag limit', Default = 6, Min = 1, Max = 14, Rounding = 0 })
EX:AddToggle('Resolver', { Text = 'Resolver', Default = false })
EX:AddLabel('Ragebot key'):AddKeyPicker('RageKey', { Default = 'E', Mode = 'Hold', Text = 'Ragebot key', NoUI = false })

local AIM = Tabs.Combat:AddLeftGroupbox('Aim assist')
AIM:AddToggle('AimEnabled', { Text = 'Enable', Default = false })
AIM:AddSlider('AimFov', { Text = 'FOV', Default = 60, Min = 1, Max = 180, Rounding = 0, Suffix = '°' })
AIM:AddSlider('AimSmoothing', { Text = 'Smoothing', Default = 40, Min = 0, Max = 100, Rounding = 0, Suffix = '%' })
AIM:AddDropdown('AimPart', { Text = 'Target part', Values = { 'Head', 'Torso', 'Nearest' }, Default = 1 })
AIM:AddToggle('AimVisibleCheck', { Text = 'Visible check', Default = true })
AIM:AddLabel('Aim key'):AddKeyPicker('AimKey', { Default = 'MB2', Mode = 'Hold', Text = 'Aim key', NoUI = false })

local TRG = Tabs.Combat:AddRightGroupbox('Trigger / Recoil')
TRG:AddToggle('TriggerEnabled', { Text = 'Triggerbot', Default = false })
TRG:AddSlider('TriggerDelay', { Text = 'Delay', Default = 40, Min = 0, Max = 300, Rounding = 0, Suffix = ' ms' })
TRG:AddToggle('RecoilComp', { Text = 'Recoil compensation', Default = false })
TRG:AddSlider('RecoilStrength', { Text = 'Strength', Default = 50, Min = 0, Max = 100, Rounding = 0, Suffix = '%' })

local ESP = Tabs.Visuals:AddLeftGroupbox('ESP')
ESP:AddToggle('EspBox', { Text = 'Box', Default = true })
ESP:AddToggle('EspName', { Text = 'Name', Default = true })
ESP:AddToggle('EspHealth', { Text = 'Health bar', Default = true })
ESP:AddToggle('EspDistance', { Text = 'Distance', Default = false })
ESP:AddToggle('EspSkeleton', { Text = 'Skeleton', Default = false })
ESP:AddToggle('EspChams', { Text = 'Chams', Default = false })

local WORLD = Tabs.Visuals:AddRightGroupbox('World')
WORLD:AddSlider('CameraFov', { Text = 'Camera FOV', Default = 70, Min = 30, Max = 120, Rounding = 0, Suffix = '°' })
WORLD:AddToggle('SpookyFog', { Text = 'Spooky fog', Default = true })
WORLD:AddToggle('Bats', { Text = 'Bats on open', Default = true })

local MENU = Tabs.Settings:AddLeftGroupbox('Menu')
MENU:AddButton('Unload', function() Library:Unload() end)
MENU:AddLabel('Menu bind'):AddKeyPicker('MenuKeybind', { Default = 'RightShift', NoUI = true, Text = 'Menu keybind' })
MENU:AddToggle('SfxEnabled', { Text = 'Sound effects', Default = true })
MENU:AddSlider('SfxVolume', { Text = 'Volume', Default = 60, Min = 0, Max = 100, Rounding = 0, Suffix = '%' })
MENU:AddDropdown('AccentPreset', { Text = 'Accent', Values = { 'Pumpkin', 'Violet', 'Blood', 'Toxic' }, Default = 1 })
MENU:AddToggle('AccentPulse', { Text = 'Accent pulse', Default = true })
MENU:AddToggle('AnimEnabled', { Text = 'Animations', Default = true })
MENU:AddToggle('ParticlesEnabled', { Text = 'Particles', Default = true })

Library.ToggleKeybind = Options.MenuKeybind

local AccentPresets = {
    Pumpkin = Color3.fromRGB(255, 122, 26),
    Violet = Color3.fromRGB(150, 80, 255),
    Blood = Color3.fromRGB(220, 30, 50),
    Toxic = Color3.fromRGB(120, 230, 40),
}
local BaseAccent = AccentPresets.Pumpkin

local function setAccent(color)
    Library.AccentColor = color
    Library.AccentColorDark = Library:GetDarkerColor(color)
    Library:UpdateColorsUsingRegistry()
end
setAccent(BaseAccent)

Options.AccentPreset:OnChanged(function()
    BaseAccent = AccentPresets[Options.AccentPreset.Value] or BaseAccent
    setAccent(BaseAccent)
end)

local saveOk, saveErr = pcall(function()
    SaveManager:SetLibrary(Library)
    SaveManager:IgnoreThemeSettings()
    SaveManager:SetIgnoreIndexes({ 'MenuKeybind' })
    SaveManager:SetFolder(Config.Folder)
    SaveManager:BuildConfigSection(Tabs.Settings)
end)

---------------------------------------------------------------- own gui (button, position box, effects)
local Gui = Instance.new('ScreenGui')
Gui.Name = 'HalloweenMenuExtras'
Gui.ResetOnSpawn = false
Gui.IgnoreGuiInset = true
Gui.DisplayOrder = 10
Gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
local protect = protectgui or (syn and syn.protect_gui)
if protect then pcall(protect, Gui) end
Gui.Parent = CoreGui

local function new(class, props)
    local inst = Instance.new(class)
    for k, v in pairs(props) do
        if k ~= 'Parent' then inst[k] = v end
    end
    inst.Parent = props.Parent
    return inst
end

local function tagAccent(inst, prop)
    Library:AddToRegistry(inst, { [prop] = 'AccentColor' })
end

local function tween(inst, seconds, props, style, dir)
    local t = TweenService:Create(inst, TweenInfo.new(seconds, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
    t:Play()
    return t
end

local function animOn() return Toggles.AnimEnabled.Value end
local function particlesOn() return Toggles.ParticlesEnabled.Value and animOn() end

local FxLayer = new('Frame', { Name = 'Fx', BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Active = false, ClipsDescendants = true, Parent = Gui })

---------------------------------------------------------------- sounds
local Sounds = {}
for _, name in ipairs({ 'click', 'open', 'close', 'tab', 'on', 'off' }) do
    local id = materialize(name)
    if id then
        Sounds[name] = new('Sound', { Name = name, SoundId = id, Volume = 0.6, Parent = Gui })
    end
end

local function playSound(name)
    local snd = Sounds[name]
    if not snd or not Toggles.SfxEnabled.Value then return end
    snd.Volume = Options.SfxVolume.Value / 100
    snd.TimePosition = 0
    snd:Play()
end

---------------------------------------------------------------- particles
local particleCount = 0
local PARTICLE_CAP = 160

local function emitParticle(x, y, dx, dy, seconds, size, color)
    if particleCount >= PARTICLE_CAP then return end
    particleCount = particleCount + 1
    local p = new('Frame', {
        BackgroundColor3 = color or Library.AccentColor,
        BorderSizePixel = 0,
        Size = UDim2.fromOffset(size, size),
        Position = UDim2.fromOffset(x, y),
        Active = false,
        Parent = FxLayer,
    })
    local t = tween(p, seconds, { Position = UDim2.fromOffset(x + dx, y + dy), BackgroundTransparency = 1 })
    t.Completed:Connect(function()
        particleCount = particleCount - 1
        p:Destroy()
    end)
end

local function burst(cx, cy, count)
    if not particlesOn() then return end
    for _ = 1, count do
        local a = math.random() * math.pi * 2
        local d = 40 + math.random() * 110
        local violet = math.random() < 0.25
        emitParticle(cx, cy, math.cos(a) * d, math.sin(a) * d + 30, 0.5 + math.random() * 0.5, math.random(2, 5), violet and Color3.fromRGB(150, 80, 255) or nil)
    end
end

local function flyBat(delaySeconds)
    task.wait(delaySeconds)
    if not Alive then return end
    local dir = math.random() < 0.5 and 1 or -1
    local x0 = dir == 1 and -0.05 or 1.05
    local y = 0.1 + math.random() * 0.7
    local bat = new('TextLabel', {
        BackgroundTransparency = 1, Text = '🦇', TextSize = 24, TextColor3 = Color3.fromRGB(20, 20, 20),
        Size = UDim2.fromOffset(30, 30), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(x0, y), Active = false, Parent = FxLayer,
    })
    local segments = 4
    local seg = (2.2 + math.random() * 1.5) / segments
    for i = 1, segments do
        if not Alive then break end
        local ny = math.clamp(y + (math.random() - 0.5) * 0.25, 0.05, 0.9)
        local t = tween(bat, seg, { Position = UDim2.fromScale(x0 + dir * 1.1 * (i / segments), ny), Rotation = (math.random() - 0.5) * 30 }, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
        t.Completed:Wait()
    end
    bat:Destroy()
end

local function spawnBats()
    if not Toggles.Bats.Value or not animOn() then return end
    for i = 1, 5 do task.spawn(flyBat, (i - 1) * 0.2) end
end

---------------------------------------------------------------- fog
local function makeFog(color, yScale, phase)
    local fog = new('Frame', {
        BackgroundColor3 = color, BorderSizePixel = 0, Active = false, Visible = false,
        AnchorPoint = Vector2.new(0, 1), Size = UDim2.fromScale(1.4, 0.3), Position = UDim2.new(-0.2, 0, 1, 0), Parent = FxLayer,
    })
    new('UIGradient', { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0.82) }), Parent = fog })
    task.delay(phase, function()
        if Alive then
            TweenService:Create(fog, TweenInfo.new(7, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Position = UDim2.new(0, 0, 1, 0) }):Play()
        end
    end)
    return fog
end
local FogViolet = makeFog(Color3.fromRGB(110, 70, 170), 1, 0)
local FogOrange = makeFog(Color3.fromRGB(255, 122, 26), 1, 3.5)

local function updateFog(open)
    local show = open and animOn() and Toggles.SpookyFog.Value
    FogViolet.Visible = show
    FogOrange.Visible = show
end

---------------------------------------------------------------- eye button
local BTN = 72
local ButtonHolder = new('Frame', {
    Name = 'EyeButtonHolder', BackgroundTransparency = 1, Size = UDim2.fromOffset(BTN, BTN),
    AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 16 + BTN / 2, 0.5, 0), Parent = Gui,
})
local EyeButton = new('ImageButton', {
    Name = 'EyeButton', AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1),
    BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, AutoButtonColor = false, ScaleType = Enum.ScaleType.Crop,
    Image = Config.EyeAssetId or materialize('eye') or '', Parent = ButtonHolder,
})
new('UICorner', { CornerRadius = UDim.new(0, 5), Parent = EyeButton })
local ButtonStroke = new('UIStroke', { Thickness = 2, Color = Color3.fromRGB(58, 26, 26), ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = EyeButton })
if EyeButton.Image == '' then
    new('TextLabel', { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Text = '☠', TextSize = 40, TextColor3 = Color3.fromRGB(200, 40, 40), Font = Enum.Font.Code, Active = false, Parent = EyeButton })
end
local Flash = new('Frame', { BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), Active = false, ZIndex = 5, Parent = EyeButton })
new('UICorner', { CornerRadius = UDim.new(0, 5), Parent = Flash })

local menuOpen = false
local hovering = false

local function refreshButton()
    local size = hovering and 1.06 or 1
    tween(EyeButton, 0.12, { Size = UDim2.fromScale(size, size) })
    if menuOpen then
        ButtonStroke.Color = Library.AccentColor
    else
        tween(ButtonStroke, 0.12, { Color = hovering and Color3.fromRGB(139, 42, 42) or Color3.fromRGB(58, 26, 26) })
    end
end

EyeButton.MouseEnter:Connect(function() hovering = true; refreshButton() end)
EyeButton.MouseLeave:Connect(function() hovering = false; refreshButton() end)
EyeButton.MouseButton1Down:Connect(function() tween(EyeButton, 0.08, { Size = UDim2.fromScale(0.94, 0.94) }) end)

local function buttonCenter()
    return EyeButton.AbsolutePosition.X + EyeButton.AbsoluteSize.X / 2, EyeButton.AbsolutePosition.Y + EyeButton.AbsoluteSize.Y / 2
end

EyeButton.MouseButton1Click:Connect(function()
    refreshButton()
    playSound('click')
    local cx, cy = buttonCenter()
    if animOn() then
        Flash.BackgroundTransparency = 0.3
        tween(Flash, 0.45, { BackgroundTransparency = 1 })
        local ring = new('Frame', { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(BTN, BTN), Position = UDim2.fromOffset(cx, cy), Active = false, Parent = FxLayer })
        new('UICorner', { CornerRadius = UDim.new(0, 5), Parent = ring })
        local stroke = new('UIStroke', { Thickness = 2, Color = Library.AccentColor, Parent = ring })
        tween(ring, 0.7, { Size = UDim2.fromOffset(BTN * 2.6, BTN * 2.6) })
        tween(stroke, 0.7, { Transparency = 1 }).Completed:Connect(function() ring:Destroy() end)
    end
    burst(cx, cy, 40)
    Library:Toggle()
end)

---------------------------------------------------------------- position box
local BOX_W, BOX_H = 220, 98
local Box = new('Frame', {
    Name = 'PositionBox', BackgroundColor3 = Color3.fromRGB(18, 18, 18), BorderSizePixel = 0, ClipsDescendants = true,
    AnchorPoint = Vector2.new(0, 1), Size = UDim2.fromOffset(BOX_W, BOX_H), Position = UDim2.new(0, 16, 1, 120), Parent = Gui,
})
local BoxStroke = new('UIStroke', { Thickness = 1, Color = Library.AccentColor, Transparency = 0.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = Box })
tagAccent(BoxStroke, 'Color')
local TopLine = new('Frame', { BackgroundColor3 = Library.AccentColor, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 2), Parent = Box })
tagAccent(TopLine, 'BackgroundColor3')
local Scan = new('Frame', { BackgroundColor3 = Library.AccentColor, BackgroundTransparency = 0.88, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 14), Position = UDim2.new(0, 0, 0, -14), Active = false, Parent = Box })
tagAccent(Scan, 'BackgroundColor3')

local Header = new('TextLabel', { BackgroundTransparency = 1, Position = UDim2.fromOffset(10, 6), Size = UDim2.fromOffset(120, 14), Text = '☠ POSITION', Font = Enum.Font.Code, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = Library.AccentColor, Parent = Box })
tagAccent(Header, 'TextColor3')
local StateLabel = new('TextLabel', { BackgroundTransparency = 1, Position = UDim2.new(1, -90, 0, 6), Size = UDim2.fromOffset(80, 14), Text = 'IDLE', Font = Enum.Font.Code, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = Color3.fromRGB(138, 132, 128), Parent = Box })

local Rows = {}
for i, axis in ipairs({ 'X', 'Y', 'Z' }) do
    local y = 28 + (i - 1) * 22
    local letter = new('TextLabel', { BackgroundTransparency = 1, Position = UDim2.fromOffset(10, y), Size = UDim2.fromOffset(16, 18), Text = axis, Font = Enum.Font.Code, TextSize = 15, TextColor3 = Library.AccentColor, Parent = Box })
    tagAccent(letter, 'TextColor3')
    local track = new('Frame', { BackgroundColor3 = Color3.fromRGB(35, 35, 35), BorderSizePixel = 0, Position = UDim2.fromOffset(30, y + 7), Size = UDim2.fromOffset(100, 4), Parent = Box })
    local fill = new('Frame', { BackgroundColor3 = Library.AccentColor, BorderSizePixel = 0, Size = UDim2.fromScale(0, 1), Parent = track })
    tagAccent(fill, 'BackgroundColor3')
    new('UIGradient', { Color = ColorSequence.new(Color3.fromRGB(123, 44, 255), Color3.new(1, 1, 1)), Parent = fill })
    local value = new('TextLabel', { BackgroundTransparency = 1, Position = UDim2.fromOffset(136, y), Size = UDim2.fromOffset(76, 18), Text = '0.00', Font = Enum.Font.Code, TextSize = 15, TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = Color3.new(1, 1, 1), Parent = Box })
    Rows[i] = { fill = fill, value = value, basePos = value.Position }
end

task.delay(0.3, function()
    if not Alive then return end
    tween(Box, 0.8, { Position = UDim2.new(0, 16, 1, -16) }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
    TweenService:Create(BoxStroke, TweenInfo.new(1.5, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Transparency = 0.05 }):Play()
    TweenService:Create(Scan, TweenInfo.new(3.2, Enum.EasingStyle.Linear, Enum.EasingDirection.In, -1, false), { Position = UDim2.new(0, 0, 0, BOX_H) }):Play()
end)

local function getPosition()
    local char = LocalPlayer.Character
    local root = char and char:FindFirstChild('HumanoidRootPart')
    if root and root:IsA('BasePart') and isFiniteVector(root.Position) then return root.Position end
    return nil
end

local shown, target = Vector3.zero, Vector3.zero
local hasTarget = false
local coordConn = RunService.Heartbeat:Connect(function(dt)
    local pos = getPosition()
    if pos then
        if not hasTarget then shown = pos end
        target, hasTarget = pos, true
    end
    shown = shown:Lerp(target, math.min(1, dt * 12))
    local speed = (target - shown).Magnitude
    local comps = { shown.X, shown.Y, shown.Z }
    local glitch = speed > 6 and animOn()
    for i, row in ipairs(Rows) do
        row.value.Text = formatCoord(comps[i])
        row.fill.Size = UDim2.fromScale(wrapUnit(comps[i], 512), 1)
        if glitch then
            row.value.TextColor3 = (math.random() < 0.5) and Library.AccentColor or Color3.fromRGB(123, 44, 255)
            row.value.Position = row.basePos + UDim2.fromOffset(math.random(-1, 1), 0)
        else
            row.value.TextColor3 = Color3.new(1, 1, 1)
            row.value.Position = row.basePos
        end
    end
    if not pos then
        StateLabel.Text, StateLabel.TextColor3 = 'NO CHAR', Color3.fromRGB(220, 50, 50)
    elseif speed > 2 then
        StateLabel.Text, StateLabel.TextColor3 = 'MOVING', Library.AccentColor
    else
        StateLabel.Text, StateLabel.TextColor3 = 'IDLE', Color3.fromRGB(138, 132, 128)
    end
end)

---------------------------------------------------------------- open / close reactions
local Holder = Window.Holder
local WinScale = new('UIScale', { Scale = 1, Parent = Holder })

local function onOpen()
    menuOpen = true
    playSound('open')
    refreshButton()
    local cx, cy = buttonCenter()
    burst(cx, cy, 60)
    spawnBats()
    updateFog(true)
    if animOn() then
        WinScale.Scale = 0.8
        Holder.Rotation = -4
        tween(WinScale, 0.5, { Scale = 1 }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
        tween(Holder, 0.5, { Rotation = 0 }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
    end
end

local function onClose()
    menuOpen = false
    playSound('close')
    updateFog(false)
    WinScale.Scale = 1
    Holder.Rotation = 0
    refreshButton()
    if BaseAccent ~= Library.AccentColor then setAccent(BaseAccent) end
end

local lastVisible = Holder.Visible
Holder:GetPropertyChangedSignal('Visible'):Connect(function()
    local v = Holder.Visible
    if v == lastVisible then return end
    lastVisible = v
    if v then onOpen() else onClose() end
end)

-- OnChanged keeps a single callback per element, so sound and side effects share one handler per toggle
local ToggleEffects = {
    SpookyFog = function() updateFog(menuOpen) end,
    AnimEnabled = function() updateFog(menuOpen) end,
}
for idx, toggle in pairs(Toggles) do
    toggle:OnChanged(function(value)
        local effect = ToggleEffects[idx]
        if effect then effect(value) end
        if Ready then playSound(value and 'on' or 'off') end
    end)
end

-- tab switch: sound + slide-in of the shown tab's frame
local function slideInVisibleTab()
    if not animOn() then return end
    for _, d in ipairs(Holder:GetDescendants()) do
        if d.Name == 'TabFrame' and d.Visible then
            d.Position = UDim2.new(0, 0, 0, 18)
            tween(d, 0.28, { Position = UDim2.new(0, 0, 0, 0) })
            return
        end
    end
end
for _, tab in pairs(Window.Tabs) do
    local original = tab.ShowTab
    tab.ShowTab = function(self)
        original(self)
        if Ready then
            playSound('tab')
            slideInVisibleTab()
        end
    end
end

---------------------------------------------------------------- ambient loops
local function ambientLoop(interval, fn)
    task.spawn(function()
        while Alive do
            task.wait(interval)
            if Alive then fn() end
        end
    end)
end

ambientLoop(0.06, function() -- rising embers while the menu is open
    if menuOpen and particlesOn() then
        local w, h = FxLayer.AbsoluteSize.X, FxLayer.AbsoluteSize.Y
        emitParticle(math.random() * w, h + 4, (math.random() - 0.5) * 40, -(h * (0.3 + math.random() * 0.5)), 3 + math.random() * 3, math.random(2, 4), nil)
    end
end)

ambientLoop(0.05, function() -- accent pulse, throttled to ~20 Hz because it refreshes the whole registry
    if menuOpen and animOn() and Toggles.AccentPulse.Value then
        local k = (math.sin(os.clock() * 2) + 1) / 2
        setAccent(BaseAccent:Lerp(Color3.new(1, 1, 1), 0.35 * k))
        ButtonStroke.Color = Library.AccentColor
    end
end)

task.spawn(function() -- title glitch
    while Alive do
        task.wait(3 + math.random() * 3)
        if Alive and menuOpen and animOn() then
            for _ = 1, 4 do
                Window:SetWindowTitle(glitchTitle(Config.Title))
                task.wait(0.05)
            end
            Window:SetWindowTitle(Config.Title)
        end
    end
end)

---------------------------------------------------------------- lifecycle
local function cleanup()
    if not Alive then return end
    Alive = false
    coordConn:Disconnect()
    Gui:Destroy()
    env.HalloweenMenuUnload = nil
end
Library:OnUnload(cleanup)
env.HalloweenMenuUnload = function() Library:Unload() end

Ready = true
Library:Notify(string.format('Halloween menu loaded | image: %s | sounds: %s | configs: %s',
    EyeButton.Image ~= '' and 'ok' or 'fallback glyph',
    next(Sounds) and 'ok' or 'off (no file API)',
    saveOk and 'ok' or 'off'), 6)
if not saveOk then warn('[HalloweenMenu] SaveManager setup failed: ' .. tostring(saveErr)) end
