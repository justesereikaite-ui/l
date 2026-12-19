--[[
    Troll menu (Linoria) - Luau, for a Roblox executor.
    Draggable "Troll" button -> opens/closes the Linoria window.
    Tab "Troll": Fly, Noclip, Fling (selected / all), Speed + Jump power, Yaw, Size.

    Not tested in a live game. Fling constants (FLING table) are uncalibrated.
]]

local Players          = game:GetService("Players")
local RunService       = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace        = game:GetService("Workspace")

local LP = Players.LocalPlayer

-- Linoria source. Pin a fork/commit here if you want a fixed version.
local LINORIA_REPO = "https://raw.githubusercontent.com/violin-suzutsuki/LinoriaLib/main/"

if getgenv and getgenv().__TrollMenuUnload then
    pcall(getgenv().__TrollMenuUnload) -- re-execution replaces the old instance
end

-- Linoria only reacts to MouseButton1, so taps do nothing on mobile. Patch the source before
-- loading: accept Touch wherever it checks MouseButton1, and track touch-held state for its drag loops.
local function replacePlain(src, a, b)
    local out, i = {}, 1
    while true do
        local s, e = string.find(src, a, i, true)
        if not s then break end
        table.insert(out, string.sub(src, i, s - 1))
        table.insert(out, b)
        i = e + 1
    end
    table.insert(out, string.sub(src, i))
    return table.concat(out)
end

getgenv().__TrollTouchHeld = false

local linoriaSrc = game:HttpGet(LINORIA_REPO .. "Library.lua")
linoriaSrc = replacePlain(linoriaSrc,
    "Input.UserInputType == Enum.UserInputType.MouseButton1",
    "(Input.UserInputType == Enum.UserInputType.MouseButton1 or Input.UserInputType == Enum.UserInputType.Touch)")
linoriaSrc = replacePlain(linoriaSrc,
    "Input.UserInputType ~= Enum.UserInputType.MouseButton1",
    "(Input.UserInputType ~= Enum.UserInputType.MouseButton1 and Input.UserInputType ~= Enum.UserInputType.Touch)")
linoriaSrc = replacePlain(linoriaSrc,
    "InputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1)",
    "(InputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) or getgenv().__TrollTouchHeld == true)")
local Library = loadstring(linoriaSrc)()
local Toggles = Library.Toggles or getgenv().Toggles
local Options = Library.Options or getgenv().Options

---------------------------------------------------------------------------
-- Config (all tunables in one place)
---------------------------------------------------------------------------
local FLING = {
    Duration = 2.5,                                  -- seconds spent on one target
    Linear   = Vector3.new(9e7, 9e8, 9e7),           -- uncalibrated
    Angular  = Vector3.new(9e8, 9e8, 9e8),           -- uncalibrated
    Thrown   = 600,                                  -- target speed (studs/s) counted as "flung"
}
local SCALE_STEP = 1.25
local SCALE_VALUES = { "BodyHeightScale", "BodyWidthScale", "BodyDepthScale", "HeadScale" } -- R15 only

---------------------------------------------------------------------------
-- State / cleanup
---------------------------------------------------------------------------
local connections = {}
local function bind(signal, fn)
    local c = signal:Connect(fn)
    table.insert(connections, c)
    return c
end

bind(UserInputService.InputBegan, function(input)
    if input.UserInputType == Enum.UserInputType.Touch then getgenv().__TrollTouchHeld = true end
end)
bind(UserInputService.InputEnded, function(input)
    if input.UserInputType == Enum.UserInputType.Touch then getgenv().__TrollTouchHeld = false end
end)

local function getHum()
    local c = LP.Character
    return c and c:FindFirstChildOfClass("Humanoid")
end
-- Humanoid.RootPart can be nil (R6, odd rigs, mid-spawn), so fall back to the usual parts by name.
local function rootOf(char)
    if not char then return nil end
    local hum = char:FindFirstChildOfClass("Humanoid")
    return char:FindFirstChild("HumanoidRootPart")
        or (hum and hum.RootPart)
        or char.PrimaryPart
        or char:FindFirstChild("Torso")
        or char:FindFirstChild("UpperTorso")
        or char:FindFirstChildWhichIsA("BasePart", true)
end

-- Some games keep avatars outside Player.Character; fall back to a model named after the player.
local function charOf(pl)
    if pl.Character then return pl.Character end
    local m = Workspace:FindFirstChild(pl.Name) or Workspace:FindFirstChild(pl.Name, true)
    if m and m:IsA("Model") then return m end
    return nil
end
local function getRoot()
    return rootOf(LP.Character)
end
local function notify(text)
    pcall(function() Library:Notify(text, 3) end)
end

local flingBusy, flingCancel = false, false
local unloaded = false

---------------------------------------------------------------------------
-- Fly
---------------------------------------------------------------------------
local flyBV, flyBG

local function stopFly()
    if flyBV then flyBV:Destroy() flyBV = nil end
    if flyBG then flyBG:Destroy() flyBG = nil end
    local hum = getHum()
    if hum and not flingBusy then hum.PlatformStand = false end
end

local function startFly()
    stopFly()
    local root, hum = getRoot(), getHum()
    if not (root and hum) then return end
    flyBV = Instance.new("BodyVelocity")
    flyBV.MaxForce = Vector3.one * 1e9
    flyBV.Velocity = Vector3.zero
    flyBV.Parent = root
    flyBG = Instance.new("BodyGyro")
    flyBG.MaxTorque = Vector3.one * 1e9
    flyBG.P = 1e4
    flyBG.CFrame = root.CFrame
    flyBG.Parent = root
    hum.PlatformStand = true
end

local function pauseFly(paused)
    if flyBV then flyBV.MaxForce = paused and Vector3.zero or Vector3.one * 1e9 end
    if flyBG then flyBG.MaxTorque = paused and Vector3.zero or Vector3.one * 1e9 end
end

local function flyStep()
    if flingBusy or not (flyBV and flyBV.Parent and flyBG) then return end
    local hum, cam = getHum(), Workspace.CurrentCamera
    if not (hum and cam) then return end

    local look, right = cam.CFrame.LookVector, cam.CFrame.RightVector
    local flatLook = Vector3.new(look.X, 0, look.Z)
    local flatRight = Vector3.new(right.X, 0, right.Z)
    local move = hum.MoveDirection
    local dir = Vector3.zero
    if move.Magnitude > 0.01 and flatLook.Magnitude > 0.01 then
        -- project stick/WASD input onto the camera so looking up/down also climbs/descends
        local fwd = move:Dot(flatLook.Unit)
        local side = move:Dot(flatRight.Unit)
        dir = look * fwd + right * side
    end
    if UserInputService:IsKeyDown(Enum.KeyCode.Space) or UserInputService:IsKeyDown(Enum.KeyCode.E) then
        dir += Vector3.yAxis
    end
    if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) or UserInputService:IsKeyDown(Enum.KeyCode.Q) then
        dir -= Vector3.yAxis
    end
    if dir.Magnitude > 1 then dir = dir.Unit end
    flyBV.Velocity = dir * Options.FlySpeed.Value
    flyBG.CFrame = cam.CFrame
end

---------------------------------------------------------------------------
-- Noclip
---------------------------------------------------------------------------
local function noclipStep()
    if flingBusy or not Toggles.Noclip.Value then return end
    local char = LP.Character
    if not char then return end
    for _, p in ipairs(char:GetDescendants()) do
        if p:IsA("BasePart") and p.CanCollide then p.CanCollide = false end
    end
end

---------------------------------------------------------------------------
-- Speed / Jump power
---------------------------------------------------------------------------
local origWalk, origJump
local function movementStep()
    local hum = getHum()
    if not hum then return end
    if Toggles.Speed.Value then hum.WalkSpeed = Options.SpeedVal.Value end
    if Toggles.Jump.Value then
        hum.UseJumpPower = true
        hum.JumpPower = Options.JumpVal.Value
    end
end

---------------------------------------------------------------------------
-- God mode (client-side: health lock + hidden ForceField + Dead state off)
---------------------------------------------------------------------------
local function applyGod(on)
    local char, hum = LP.Character, getHum()
    if not (char and hum) then return end
    local ff = char:FindFirstChild("TrollGodFF")
    if on then
        if not ff then
            ff = Instance.new("ForceField")
            ff.Name = "TrollGodFF"
            ff.Visible = false
            ff.Parent = char
        end
        pcall(function() hum:SetStateEnabled(Enum.HumanoidStateType.Dead, false) end)
    else
        if ff then ff:Destroy() end
        pcall(function() hum:SetStateEnabled(Enum.HumanoidStateType.Dead, true) end)
    end
end

local function godStep()
    if not Toggles.God.Value then return end
    local hum = getHum()
    if hum and hum.Health > 0 and hum.Health < hum.MaxHealth then hum.Health = hum.MaxHealth end
end

-- Replaces the Humanoid with a clone; some games' damage code then targets the dead original.
local function swapHumanoid()
    local char, hum = LP.Character, getHum()
    if not (char and hum) then notify("No character") return end
    local clone = hum:Clone()
    hum:Destroy()
    clone.Parent = char
    local cam = Workspace.CurrentCamera
    if cam then cam.CameraSubject = clone end
    task.defer(applyGod, Toggles.God.Value)
    notify("Humanoid swapped")
end

---------------------------------------------------------------------------
-- Yaw (degrees about the world Y axis; 0 = facing -Z)
---------------------------------------------------------------------------
local function applyYaw(deg)
    local root = getRoot()
    if not root or flingBusy then return end
    root.CFrame = CFrame.new(root.Position) * CFrame.Angles(0, math.rad(deg), 0)
end

local function yawStep()
    if not Toggles.YawLock.Value then return end
    local hum = getHum()
    if hum then hum.AutoRotate = false end
    applyYaw(Options.Yaw.Value)
end

---------------------------------------------------------------------------
-- Size (R15 Humanoid scale values; client-side)
---------------------------------------------------------------------------
local origScale = setmetatable({}, { __mode = "k" }) -- NumberValue -> original value

local function applySize(mult)
    local hum = getHum()
    if not hum then return false end
    local applied = false
    for _, name in ipairs(SCALE_VALUES) do
        local v = hum:FindFirstChild(name)
        if v and v:IsA("NumberValue") then
            if origScale[v] == nil then origScale[v] = v.Value end
            v.Value = origScale[v] * mult
            applied = true
        end
    end
    return applied
end

---------------------------------------------------------------------------
-- Fling
---------------------------------------------------------------------------
local function flingOne(target)
    local th = target.Character and target.Character:FindFirstChildOfClass("Humanoid")
    local hum, root = getHum(), getRoot()
    if not (th and rootOf(target.Character) and th.Health > 0 and hum and root and hum.Health > 0) then return false end

    local origCF = root.CFrame
    local prevPlatform = hum.PlatformStand
    flingBusy = true
    hum.PlatformStand = true
    pauseFly(true)

    local flung, flip, t0 = false, 1, os.clock()
    while not flingCancel and os.clock() - t0 < FLING.Duration do
        local tr = rootOf(target.Character)
        if not (tr and tr:IsDescendantOf(Workspace) and th.Health > 0 and root.Parent and hum.Health > 0) then break end
        if tr.AssemblyLinearVelocity.Magnitude > FLING.Thrown then flung = true break end
        flip = -flip
        root.CFrame = CFrame.new(tr.Position + tr.AssemblyLinearVelocity * 0.1 + Vector3.new(0, flip * 0.5, 0))
        root.AssemblyLinearVelocity = FLING.Linear
        root.AssemblyAngularVelocity = FLING.Angular
        RunService.Heartbeat:Wait()
    end

    -- settle back at the original spot with zero velocity before returning control
    for _ = 1, 10 do
        if not root.Parent then break end
        root.AssemblyLinearVelocity = Vector3.zero
        root.AssemblyAngularVelocity = Vector3.zero
        root.CFrame = origCF
        RunService.Heartbeat:Wait()
    end
    if hum.Parent then hum.PlatformStand = prevPlatform or Toggles.Fly.Value end
    pauseFly(false)
    flingBusy = false
    return flung
end

local function playerNames()
    local t = {}
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LP then table.insert(t, p.Name) end
    end
    table.sort(t)
    return t
end

---------------------------------------------------------------------------
-- UI
---------------------------------------------------------------------------
local Window = Library:CreateWindow({
    Title = "Troll Menu",
    Center = true,
    AutoShow = true,
    Size = (function()
        local vp = Workspace.CurrentCamera and Workspace.CurrentCamera.ViewportSize or Vector2.new(1280, 720)
        return UDim2.fromOffset(math.min(500, vp.X - 20), math.min(420, vp.Y - 40))
    end)(),
    TabPadding = 8,
    MenuFadeTime = 0.15,
})
local Tab = Window:AddTab("Troll")
local CombatTab = Window:AddTab("Combat")

-- Fly
local FlyBox = Tab:AddLeftGroupbox("Fly")
FlyBox:AddToggle("Fly", { Text = "Fly", Default = false, Tooltip = "WASD/stick + Space/E up, Ctrl/Q down; camera pitch steers" })
FlyBox:AddSlider("FlySpeed", { Text = "Fly speed", Default = 60, Min = 1, Max = 300, Rounding = 0, Suffix = " st/s" })
Toggles.Fly:OnChanged(function()
    if Toggles.Fly.Value then startFly() else stopFly() end
end)

-- Noclip
local NoclipBox = Tab:AddLeftGroupbox("Noclip")
NoclipBox:AddToggle("Noclip", { Text = "Noclip", Default = false })

-- Speed / Jump
local MoveBox = Tab:AddLeftGroupbox("Speed / Jump")
MoveBox:AddToggle("Speed", { Text = "Speed boost", Default = false })
MoveBox:AddSlider("SpeedVal", { Text = "Walk speed", Default = 100, Min = 16, Max = 300, Rounding = 0 })
MoveBox:AddToggle("Jump", { Text = "Jump power", Default = false })
MoveBox:AddSlider("JumpVal", { Text = "Jump power value", Default = 100, Min = 50, Max = 500, Rounding = 0 })
Toggles.Speed:OnChanged(function()
    local hum = getHum()
    if Toggles.Speed.Value then
        origWalk = hum and hum.WalkSpeed or 16
    elseif hum then
        hum.WalkSpeed = origWalk or 16
    end
end)
Toggles.Jump:OnChanged(function()
    local hum = getHum()
    if Toggles.Jump.Value then
        origJump = hum and hum.JumpPower or 50
    elseif hum then
        hum.JumpPower = origJump or 50
    end
end)

-- God mode
local GodBox = CombatTab:AddLeftGroupbox("God mode")
GodBox:AddToggle("God", { Text = "God mode", Default = false, Tooltip = "Client-side only: can't stop damage the server applies itself" })
GodBox:AddButton("Swap humanoid", swapHumanoid)
Toggles.God:OnChanged(function() applyGod(Toggles.God.Value) end)

-- Teleport
local TpBox = CombatTab:AddLeftGroupbox("Teleport")
local tpNames = playerNames()
TpBox:AddDropdown("TpTarget", {
    Values = tpNames,
    Default = #tpNames > 0 and 1 or nil,
    Multi = false,
    Text = "Teleport to",
})
-- Last position each player was seen at, so we can still head their way when streaming
-- hides their character (StreamingEnabled games only replicate parts near you).
local lastSeen, lastSeenAt = {}, 0
local function trackPlayers()
    if os.clock() - lastSeenAt < 0.5 then return end
    lastSeenAt = os.clock()
    for _, pl in ipairs(Players:GetPlayers()) do
        if pl ~= LP then
            local r = rootOf(charOf(pl))
            if r then lastSeen[pl.UserId] = r.Position end
        end
    end
end
bind(RunService.Heartbeat, trackPlayers)

local tpBusy, tpCancel = false, false

-- Asks the server to stream map cells (without moving us) in a growing square spiral around the
-- map origin until the target's character appears. Needs StreamingEnabled games to be reachable at all.
local SEARCH = { MapHalf = 260000, TimeLimit = 900 } -- studs from our position; seconds
local function streamSearch(p)
    local t0 = os.clock()
    local root = getRoot()
    local origin = root and root.Position or Vector3.zero
    -- cell size follows the server's streaming radius so each request covers new ground
    local okR, radius = pcall(function() return Workspace.StreamingTargetRadius end)
    local step = math.max(512, (okR and type(radius) == "number" and radius or 1024) * 1.4)
    local maxRing = math.ceil(SEARCH.MapHalf / step)
    notify(("Scan: cell %d studs, up to %d rings (%d cells worst case)"):format(step, maxRing, (2 * maxRing + 1) ^ 2))
    local cells = 0
    for ring = 0, maxRing do
        for i = -ring, ring do
            for j = -ring, ring do
                if math.max(math.abs(i), math.abs(j)) == ring then
                    if tpCancel or os.clock() - t0 > SEARCH.TimeLimit or p.Parent ~= Players then return nil end
                    pcall(function() LP:RequestStreamAroundAsync(origin + Vector3.new(i * step, 0, j * step), 1) end)
                    cells += 1
                    local r = rootOf(charOf(p))
                    if r then return r end
                    if cells % 40 == 0 then notify(("Searching for %s: ring %d/%d, %d cells, %ds"):format(p.Name, ring, maxRing, cells, os.clock() - t0)) end
                end
            end
        end
    end
    return nil
end

-- Some games publish positions in player attributes or Vector3/CFrame values; use them if present.
local function positionFromData(p)
    local ok, pos = pcall(function()
        for _, v in pairs(p:GetAttributes()) do
            if typeof(v) == "Vector3" then return v end
            if typeof(v) == "CFrame" then return v.Position end
        end
        for _, d in ipairs(p:GetDescendants()) do
            if d:IsA("Vector3Value") then return d.Value end
            if d:IsA("CFrameValue") then return d.Value.Position end
        end
        return nil
    end)
    return ok and pos or nil
end

local function dumpPlayerInfo(p)
    local lines = {
        ("PlaceId=%s StreamingEnabled=%s Radius=%s"):format(tostring(game.PlaceId), tostring(Workspace.StreamingEnabled), tostring(Workspace.StreamingTargetRadius)),
        "Player=" .. p.Name .. " Character=" .. tostring(p.Character) .. " Team=" .. tostring(p.Team),
    }
    pcall(function()
        for k, v in pairs(p:GetAttributes()) do table.insert(lines, ("attr %s = %s (%s)"):format(k, tostring(v), typeof(v))) end
        for _, d in ipairs(p:GetDescendants()) do
            local val = ""
            pcall(function() val = tostring(d.Value) end)
            table.insert(lines, ("%s [%s] %s"):format(d:GetFullName(), d.ClassName, val))
        end
    end)
    local text = table.concat(lines, "\n")
    if setclipboard then setclipboard(text) notify("Player info copied to clipboard") else print(text) notify("No clipboard: printed to console") end
end

local function teleportTo(p)
    local root = getRoot()
    if not root then notify("Your character isn't loaded") return end
    local tr = rootOf(charOf(p))
    if not tr then
        local pos = lastSeen[p.UserId]
        if pos then
            notify(p.Name .. " out of range: streaming toward last seen spot")
            pcall(function() LP:RequestStreamAroundAsync(pos, 2) end)
            local t0 = os.clock()
            while os.clock() - t0 < 3 and not tr and p.Parent == Players do
                task.wait(0.2)
                tr = rootOf(charOf(p))
            end
        end
        if not tr then
            local dpos = positionFromData(p)
            if dpos then
                notify(p.Name .. ": using position published by the game")
                root.AssemblyLinearVelocity = Vector3.zero
                root.CFrame = CFrame.new(dpos + Vector3.new(0, 5, 0))
                pcall(function() LP:RequestStreamAroundAsync(dpos, 2) end)
                local t1 = os.clock()
                while os.clock() - t1 < 4 and not tr and p.Parent == Players do
                    task.wait(0.2)
                    tr = rootOf(charOf(p))
                end
                if not tr then notify("Moved to the published position; target not loaded yet") return end
            end
        end
        if not tr then
            notify(p.Name .. " not loaded - scanning the map for them (press Teleport again to cancel)")
            tr = streamSearch(p)
        end
        if not tr then
            notify(("Not found | StreamingEnabled=%s | Player.Character=%s | model in Workspace=%s"):format(
                tostring(Workspace.StreamingEnabled), tostring(p.Character), tostring(Workspace:FindFirstChild(p.Name, true))))
            return
        end
        root = getRoot()
        if not root then return end
    end
    root.AssemblyLinearVelocity = Vector3.zero
    root.AssemblyAngularVelocity = Vector3.zero
    root.CFrame = tr.CFrame * CFrame.new(0, 0, 3) -- 3 studs behind the target
    notify("Teleported to " .. p.Name)
end

TpBox:AddButton("Copy player info", function()
    local p = Options.TpTarget.Value and Players:FindFirstChild(Options.TpTarget.Value)
    if not p then notify("Select a player first") return end
    dumpPlayerInfo(p)
end)
TpBox:AddButton("Teleport", function()
    if tpBusy then tpCancel = true notify("Cancelling teleport search") return end
    tpCancel = false
    local name = Options.TpTarget.Value
    if not name then notify("Select a player first (dropdown is empty)") return end
    local p = Players:FindFirstChild(name)
    if not p then notify(name .. " left the game") return end
    tpBusy = true
    task.spawn(function()
        local ok, err = pcall(teleportTo, p)
        tpBusy = false
        if not ok then notify("TP error: " .. tostring(err)) end
    end)
end)

-- Fling
local FlingBox = CombatTab:AddRightGroupbox("Fling")
local names = playerNames()
FlingBox:AddDropdown("FlingTarget", {
    Values = names,
    Default = #names > 0 and 1 or nil,
    Multi = false,
    Text = "Target player",
})
-- Fling toggles loop while ON; turning OFF cancels the current fling.
local function flingLoop(toggleName, getList)
    if Toggles[toggleName].Value then
        if flingBusy then
            Toggles[toggleName]:SetValue(false)
            notify("Fling already running")
            return
        end
        flingCancel = false
        task.spawn(function()
            while Toggles[toggleName].Value and not unloaded do
                local list = getList()
                if #list == 0 then
                    notify("No valid target")
                    Toggles[toggleName]:SetValue(false)
                    break
                end
                for _, p in ipairs(list) do
                    if not Toggles[toggleName].Value or flingCancel then break end
                    if p.Parent == Players then flingOne(p) end
                    task.wait(0.15)
                end
                task.wait(0.2)
            end
            flingCancel = false
        end)
    else
        flingCancel = true
    end
end
FlingBox:AddToggle("FlingSel", { Text = "Fling selected", Default = false })
FlingBox:AddToggle("FlingAll", { Text = "Fling all", Default = false })
Toggles.FlingSel:OnChanged(function()
    flingLoop("FlingSel", function()
        local name = Options.FlingTarget.Value
        local p = name and Players:FindFirstChild(name)
        return p and { p } or {}
    end)
end)
Toggles.FlingAll:OnChanged(function()
    flingLoop("FlingAll", function()
        local list = {}
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= LP then table.insert(list, p) end
        end
        return list
    end)
end)

local function refreshPlayers()
    pcall(function() Options.FlingTarget:SetValues(playerNames()) end)
    pcall(function() Options.TpTarget:SetValues(playerNames()) end)
end
bind(Players.PlayerAdded, refreshPlayers)
bind(Players.PlayerRemoving, function() task.defer(refreshPlayers) end)

-- Character: yaw + size
local CharBox = Tab:AddRightGroupbox("Character")
CharBox:AddSlider("Yaw", { Text = "Yaw (deg)", Default = 0, Min = 0, Max = 360, Rounding = 0 })
CharBox:AddToggle("YawLock", { Text = "Lock yaw", Default = false })
CharBox:AddSlider("Size", { Text = "Size multiplier", Default = 1, Min = 0.25, Max = 10, Rounding = 2 })
Options.Yaw:OnChanged(function() applyYaw(Options.Yaw.Value) end)
Toggles.YawLock:OnChanged(function()
    local hum = getHum()
    if hum and not Toggles.YawLock.Value then hum.AutoRotate = true end
end)
Options.Size:OnChanged(function()
    if not applySize(Options.Size.Value) and Options.Size.Value ~= 1 then
        notify("No R15 scale values found (R6 can't be resized)")
    end
end)
CharBox:AddButton("Biggen", function() Options.Size:SetValue(math.min(Options.Size.Value * SCALE_STEP, 10)) end)
CharBox:AddButton("Smallen", function() Options.Size:SetValue(math.max(Options.Size.Value / SCALE_STEP, 0.25)) end)
CharBox:AddButton("Reset size", function() Options.Size:SetValue(1) end)

-- Menu
local MenuBox = Tab:AddRightGroupbox("Menu")
MenuBox:AddLabel("Menu bind"):AddKeyPicker("MenuKeybind", { Default = "RightShift", NoUI = true, Text = "Menu keybind" })
Library.ToggleKeybind = Options.MenuKeybind
MenuBox:AddButton("Unload", function() Library:Unload() end)

---------------------------------------------------------------------------
-- Per-frame loops + respawn handling
---------------------------------------------------------------------------
bind(RunService.RenderStepped, flyStep)
bind(RunService.Stepped, noclipStep)
bind(RunService.Heartbeat, function()
    movementStep()
    godStep()
    yawStep()
end)

bind(LP.CharacterAdded, function(char)
    flyBV, flyBG = nil, nil -- old instances died with the character
    local hum = char:WaitForChild("Humanoid", 10)
    if not (hum and char:WaitForChild("HumanoidRootPart", 10)) then return end
    if Toggles.Fly.Value then startFly() end
    if Toggles.God.Value then applyGod(true) end
    if Toggles.Speed.Value then origWalk = hum.WalkSpeed end
    if Toggles.Jump.Value then origJump = hum.JumpPower end
    task.wait(0.5) -- let the avatar's scale values load
    if Options.Size.Value ~= 1 then applySize(Options.Size.Value) end
end)

---------------------------------------------------------------------------
-- Draggable "Troll" button
---------------------------------------------------------------------------
local gui = Instance.new("ScreenGui")
gui.Name = tostring(math.random(1e6, 9e6))
gui.ResetOnSpawn = false
gui.DisplayOrder = 999
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
if syn and syn.protect_gui then pcall(syn.protect_gui, gui) end
local ok = pcall(function() gui.Parent = (gethui and gethui()) or game:GetService("CoreGui") end)
if not ok or not gui.Parent then gui.Parent = LP:WaitForChild("PlayerGui") end

local btn = Instance.new("TextButton")
btn.Size = UDim2.fromOffset(84, 34)
btn.Position = UDim2.fromOffset(20, 200)
btn.BackgroundColor3 = Color3.fromRGB(28, 28, 28)
btn.BorderSizePixel = 0
btn.Text = "Troll"
btn.TextColor3 = Color3.fromRGB(255, 255, 255)
btn.Font = Enum.Font.GothamBold
btn.TextSize = 15
btn.AutoButtonColor = true
btn.Parent = gui
Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 8)
local stroke = Instance.new("UIStroke", btn)
stroke.Color = Color3.fromRGB(0, 85, 255)
stroke.Thickness = 1.5

local dragging, moved, dragStart, startPos = false, false, nil, nil
local DRAG_THRESHOLD = 6 -- px before a press counts as a drag instead of a click

local function isPointer(i)
    return i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch
end

bind(btn.InputBegan, function(input)
    if not isPointer(input) then return end
    dragging, moved = true, false
    dragStart, startPos = input.Position, btn.Position
end)
bind(UserInputService.InputChanged, function(input)
    if not dragging then return end
    if input.UserInputType ~= Enum.UserInputType.MouseMovement and input.UserInputType ~= Enum.UserInputType.Touch then return end
    local d = input.Position - dragStart
    if d.Magnitude > DRAG_THRESHOLD then moved = true end
    if moved then
        local cam = Workspace.CurrentCamera
        local vp = cam and cam.ViewportSize or Vector2.zero
        local x, y = startPos.X.Offset + d.X, startPos.Y.Offset + d.Y
        if vp.X > 0 and vp.Y > 0 then
            x = math.clamp(x, 0, math.max(vp.X - btn.AbsoluteSize.X, 0))
            y = math.clamp(y, 0, math.max(vp.Y - btn.AbsoluteSize.Y, 0))
        end
        btn.Position = UDim2.fromOffset(x, y)
    end
end)
-- global release: ends the drag wherever the pointer is let go; a press without movement is a click
bind(UserInputService.InputEnded, function(input)
    if not isPointer(input) or not dragging then return end
    dragging = false
    if not moved then
        if not pcall(Library.Toggle) then notify("Menu toggle unavailable - use RightShift") end
    end
end)

---------------------------------------------------------------------------
-- Unload (single cleanup path)
---------------------------------------------------------------------------
local function unload()
    if unloaded then return end
    unloaded = true
    flingCancel = true
    for _, c in ipairs(connections) do c:Disconnect() end
    table.clear(connections)
    stopFly()
    applyGod(false)
    local hum = getHum()
    if hum then
        hum.AutoRotate = true
        if Toggles.Speed.Value then hum.WalkSpeed = origWalk or 16 end
        if Toggles.Jump.Value then hum.JumpPower = origJump or 50 end
    end
    for v, orig in pairs(origScale) do
        if v.Parent then v.Value = orig end
    end
    gui:Destroy()
    if getgenv then getgenv().__TrollMenuUnload = nil end
end
Library:OnUnload(unload)
if getgenv then getgenv().__TrollMenuUnload = function() Library:Unload() end end

notify("Troll menu loaded - click the Troll button or press RightShift")
