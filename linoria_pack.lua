-- Linoria Pack: universal client-side pack with a LinoriaLib menu that works with both mouse and touch.
-- PC: Right Shift opens the menu. Mobile: "Toggle UI" button, plus the draggable quick bar.

local LIB_COMMIT = "a990198f968861412ce79519018ebfa438ea801e" -- mstudio45/LinoriaLib; the touch patches below match this commit
local LIB_URL    = "https://raw.githubusercontent.com/mstudio45/LinoriaLib/" .. LIB_COMMIT .. "/"
local FPS_MENU   = "https://raw.githubusercontent.com/justesereikaite-ui/l/main/fps_menu.lua"
local FOLDER     = "LinoriaPack"

local Players    = game:GetService("Players")
local Lighting   = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local UIS        = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local StarterGui = game:GetService("StarterGui")
local CoreGui    = game:GetService("CoreGui")
local LP         = Players.LocalPlayer

local genv = getgenv()
if type(genv.LinoriaPackUnload) == "function" then pcall(genv.LinoriaPackUnload) end

local BEGIN, FINISH, CANCEL = Enum.UserInputState.Begin, Enum.UserInputState.End, Enum.UserInputState.Cancel
local TOUCH, MOUSE1 = Enum.UserInputType.Touch, Enum.UserInputType.MouseButton1

local function systemNotify(text)
    warn("[Linoria Pack] " .. text)
    pcall(StarterGui.SetCore, StarterGui, "SendNotification", { Title = "Linoria Pack", Text = text, Duration = 10 })
end

---------------------------------------------------------------- touch support for Linoria
-- One InputObject lives for the whole touch, so its Position and UserInputState can be polled.
local TouchPatch = {}
local TAP_SLOP, DRAG_SLOP, DRAG_HOLD = 12, 8, 0.15

local function fingerDown(input)
    return input.UserInputState ~= FINISH and input.UserInputState ~= CANCEL
end

-- true once a finger is lifted without having moved, so swiping to scroll does not press controls
function TouchPatch.Tap(input)
    if input.UserInputType == MOUSE1 then return true end
    if input.UserInputType ~= TOUCH then return false end
    local start = input.Position
    while fingerDown(input) do
        if (input.Position - start).Magnitude > TAP_SLOP then return false end
        RunService.RenderStepped:Wait()
    end
    return input.UserInputState == FINISH and (input.Position - start).Magnitude <= TAP_SLOP
end

-- sliders: a sideways move, a short hold or a tap grabs the bar; a vertical move is left to the page scroll
function TouchPatch.Drag(input)
    if input.UserInputType == MOUSE1 then return true end
    if input.UserInputType ~= TOUCH then return false end
    local start, began = input.Position, os.clock()
    while fingerDown(input) and os.clock() - began < DRAG_HOLD do
        local delta = input.Position - start
        if math.abs(delta.X) > DRAG_SLOP then return true end
        if math.abs(delta.Y) > DRAG_SLOP then return false end
        RunService.RenderStepped:Wait()
    end
    return input.UserInputState ~= CANCEL
end

-- loop condition for held controls; the first call is always true so a quick tap still sets the value
local seenTouch = setmetatable({}, { __mode = "k" })
function TouchPatch.Held(input)
    if input.UserInputType ~= TOUCH then return UIS:IsMouseButtonPressed(MOUSE1) end
    if not seenTouch[input] then
        seenTouch[input] = true
        return true
    end
    return fingerDown(input)
end

-- follows the finger that started the drag, not the second finger on the thumbstick
function TouchPatch.Pointer(input, mouse)
    if input.UserInputType ~= TOUCH then return mouse end
    return setmetatable({}, { __index = function(_, axis) return input.Position[axis] end })
end

local PRESS = "if (Input.UserInputType == Enum.UserInputType.MouseButton1 and not Library:MouseIsOverOpenedFrame()) or Input.UserInputType == Enum.UserInputType.Touch then"
local SLIDER_BODY = "\n                if Library.IsMobile then\n                    Library.CanDrag = false"

-- { name, expected occurrences, original text, replacement }; order matters: the slider is the special case of "press"
local PATCHES = {
    { "slider", 1, PRESS .. SLIDER_BODY,
        "if not Library:MouseIsOverOpenedFrame(Input) and TouchPatch.Drag(Input) then local Mouse = TouchPatch.Pointer(Input, Mouse)" .. SLIDER_BODY },
    { "press", 5, PRESS,
        "if not Library:MouseIsOverOpenedFrame(Input) and TouchPatch.Tap(Input) then" },
    { "button", 1, "elseif Input.UserInputType == Enum.UserInputType.Touch then\n                    return true",
        "elseif Input.UserInputType == Enum.UserInputType.Touch then\n                    return TouchPatch.Tap(Input)" },
    { "held", 4, "while InputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1 or Enum.UserInputType.Touch) do",
        "local Mouse = TouchPatch.Pointer(Input, Mouse) while TouchPatch.Held(Input) do" },
    { "toggle addons", 1, "if Library:MouseIsOverFrame(Addon.DisplayFrame) then return end",
        "if Library:MouseIsOverFrame(Addon.DisplayFrame, Input) then return end" },
    { "dropdown close", 2, "local AbsPos, AbsSize = ListOuter.AbsolutePosition, ListOuter.AbsoluteSize",
        "local Mouse, AbsPos, AbsSize = Input.Position, ListOuter.AbsolutePosition, ListOuter.AbsoluteSize" },
    { "color picker close", 1, "local AbsPos, AbsSize = PickerFrameOuter.AbsolutePosition, PickerFrameOuter.AbsoluteSize",
        "local Mouse, AbsPos, AbsSize = Input.Position, PickerFrameOuter.AbsolutePosition, PickerFrameOuter.AbsoluteSize" },
    -- "(main and visible) or true" was always true, so the thumbstick dragged the hidden window around
    { "drag visibility", 2, "Library.Window.Holder.Visible == true) or true) then",
        "Library.Window.Holder.Visible == true) or (IsMainWindow ~= true and Instance.Visible == true)) then" },
    -- the title bar cutoff compared the touch with itself, so the whole window was a drag handle
    { "drag cutoff", 1, "local OffsetPos = Input.Position - DraggingStart\n                if OffsetPos.Y > (Cutoff or 40) then",
        "if Input.Position.Y - Instance.AbsolutePosition.Y > (Cutoff or 40) then" },
    -- GetPlatform needs RobloxScriptSecurity; without it a phone is treated as a PC
    { "platform", 1, "Library.DevicePlatform == Enum.Platform.IOS)",
        "Library.DevicePlatform == Enum.Platform.IOS) or (InputService.TouchEnabled and not InputService.MouseEnabled)" },
}

local function replacePlain(source, find, replacement)
    local out, count, from = {}, 0, 1
    while true do
        local first, last = source:find(find, from, true)
        if not first then break end
        count += 1
        table.insert(out, source:sub(from, first - 1))
        table.insert(out, replacement)
        from = last + 1
    end
    table.insert(out, source:sub(from))
    return table.concat(out), count
end

local function patchLibrary(source)
    local failed = {}
    for _, patch in ipairs(PATCHES) do
        local patched, count = replacePlain(source, patch[3], patch[4])
        if count == patch[2] then source = patched else table.insert(failed, patch[1]) end
    end
    return "local TouchPatch = ...; " .. source, failed
end

local function fetch(file)
    local ok, body = pcall(game.HttpGet, game, LIB_URL .. file)
    if not ok then error("could not download " .. file .. ": " .. tostring(body), 0) end
    return body
end

local function compile(source, name)
    local chunk, err = loadstring(source, name)
    if not chunk then error("could not compile " .. name .. ": " .. tostring(err), 0) end
    return chunk
end

local loaded, Library, failedPatches = pcall(function()
    local source, failed = patchLibrary(fetch("Library.lua"))
    return compile(source, "=Linoria")(TouchPatch), failed
end)
if not loaded then
    systemNotify("Menu failed to load: " .. tostring(Library))
    return
end
local Toggles, Options = Library.Toggles, Library.Options

---------------------------------------------------------------- shared state
local running = true
local conns = {}
local function on(signal, callback)
    local conn = signal:Connect(callback)
    table.insert(conns, conn)
    return conn
end

local function isOn(name)
    return Toggles[name] ~= nil and Toggles[name].Value
end

local function getCharacter()
    local character = LP.Character
    if not character then return end
    local humanoid = character:FindFirstChildOfClass("Humanoid")
    local root = character:FindFirstChild("HumanoidRootPart")
    if humanoid and root and humanoid.Health > 0 then return character, humanoid, root end
end

-- remembers the game's own value of every property we override. Keys are strong on purpose:
-- with weak keys the entry could be collected and our own value would be saved as the original.
local originals = {}
local function override(object, property, value)
    local saved = originals[object]
    if not saved then
        saved = {}
        originals[object] = saved
    end
    if saved[property] == nil then saved[property] = object[property] end
    if object[property] ~= value then object[property] = value end
end
local function restore(...)
    for _, property in ipairs({ ... }) do
        for object, saved in pairs(originals) do
            if saved[property] ~= nil then
                pcall(function() object[property] = saved[property] end)
                saved[property] = nil
            end
        end
    end
end
local function pruneOriginals()
    for object in pairs(originals) do
        if object.Parent == nil then originals[object] = nil end
    end
end

---------------------------------------------------------------- overlay (quick bar, fly buttons, tap marker)
local container = (gethui and gethui()) or CoreGui
local function parentGui(object)
    if not pcall(function() object.Parent = container end) or not object.Parent then
        container = LP:WaitForChild("PlayerGui")
        object.Parent = container
    end
end

local overlay = Instance.new("ScreenGui")
overlay.Name, overlay.ResetOnSpawn, overlay.DisplayOrder = "LinoriaPackOverlay", false, 998
overlay.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
parentGui(overlay)

local espFolder = Instance.new("Folder")
espFolder.Name = "LinoriaPackESP"
parentGui(espFolder)

local function styled(class, properties, parent)
    local object = Instance.new(class)
    object.BackgroundColor3, object.BorderColor3 = Library.MainColor, Library.OutlineColor
    for property, value in pairs(properties) do object[property] = value end
    Library:AddToRegistry(object, { BackgroundColor3 = "MainColor", BorderColor3 = "OutlineColor" })
    object.Parent = parent
    return object
end

local function textButton(text, size, parent)
    return styled("TextButton", { Text = text, Size = size, Font = Library.Font, TextSize = 14,
        TextColor3 = Library.FontColor, AutoButtonColor = false }, parent)
end

local function isInside(frame, position)
    if not frame.Visible then return false end
    local from, size = frame.AbsolutePosition, frame.AbsoluteSize
    return position.X >= from.X and position.X <= from.X + size.X
        and position.Y >= from.Y and position.Y <= from.Y + size.Y
end

local QUICK = {
    { "Fly", "Fly" }, { "Noclip", "Noclip" }, { "TapTeleport", "Tap TP" }, { "AutoTap", "Auto tap" },
}
local QUICK_W, QUICK_H, QUICK_GAP = 68, 34, 4
local quickWidth = #QUICK * (QUICK_W + QUICK_GAP) + QUICK_GAP
local viewport = workspace.CurrentCamera.ViewportSize
-- narrow screens: start below Linoria's "Toggle UI" and "Lock UI" buttons in the top left corner
local quickY = viewport.X < quickWidth + 200 and UDim.new(0.14, 0) or UDim.new(0, 6)
local quickBar = styled("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(UDim.new(0.5, 0), quickY),
    Size = UDim2.fromOffset(quickWidth, QUICK_H + QUICK_GAP * 2), Active = true, Visible = false }, overlay)
Library:MakeDraggable(quickBar)

local quickButtons = {}
for index, item in ipairs(QUICK) do
    local button = textButton(item[2], UDim2.fromOffset(QUICK_W, QUICK_H), quickBar)
    button.Position = UDim2.fromOffset(QUICK_GAP + (index - 1) * (QUICK_W + QUICK_GAP), QUICK_GAP)
    quickButtons[item[1]] = button
    local barAtPress = quickBar.AbsolutePosition
    button.InputBegan:Connect(function(input)
        if input.UserInputType == TOUCH or input.UserInputType == MOUSE1 then barAtPress = quickBar.AbsolutePosition end
    end)
    button.Activated:Connect(function()
        -- the button moves with the finger, so dragging the bar also ends as a click
        if (quickBar.AbsolutePosition - barAtPress).Magnitude > DRAG_SLOP then return end
        Toggles[item[1]]:SetValue(not Toggles[item[1]].Value)
    end)
end

local function paintQuickBar()
    for name, button in pairs(quickButtons) do
        button.TextColor3 = isOn(name) and Library.AccentColor or Library.FontColor
    end
end

---------------------------------------------------------------- fly
-- Y up, right-handed: the camera looks along -Z, GetMoveVector gives X = right and Z = back
local flyForce, flyGyro, flyAttachment, flyHumanoid, flyRoot
local vertical = { Up = false, Down = false }

local flyPad = Instance.new("Frame")
flyPad.BackgroundTransparency, flyPad.Visible = 1, false
flyPad.AnchorPoint, flyPad.Position, flyPad.Size = Vector2.new(1, 0.5), UDim2.new(1, -12, 0.42, 0), UDim2.fromOffset(56, 118)
flyPad.Parent = overlay
for index, direction in ipairs({ "Up", "Down" }) do
    local button = textButton(direction, UDim2.fromOffset(56, 56), flyPad)
    button.Position = UDim2.fromOffset(0, (index - 1) * 62)
    local finger
    button.InputBegan:Connect(function(input)
        if input.UserInputType == TOUCH or input.UserInputType == MOUSE1 then
            finger = input
            vertical[direction] = true
        end
    end)
    on(UIS.InputEnded, function(input)
        if finger and (input == finger or input.UserInputType == MOUSE1) then
            finger = nil
            vertical[direction] = false
        end
    end)
end

local controlModule
task.spawn(function()
    pcall(function()
        local playerModule = LP:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule", 10)
        controlModule = require(playerModule:WaitForChild("ControlModule", 10))
    end)
end)

-- camera-space movement input for keyboard, gamepad and thumbstick
local function moveInput(humanoid, camera)
    if controlModule then
        local ok, move = pcall(controlModule.GetMoveVector, controlModule)
        if ok and typeof(move) == "Vector3" then return move.X, -move.Z end
    end
    local direction, right = humanoid.MoveDirection, camera.CFrame.RightVector
    return direction:Dot(right), direction:Dot(Vector3.yAxis:Cross(right))
end

local function stopFly()
    if flyHumanoid then pcall(function() flyHumanoid.PlatformStand = false end) end
    if flyRoot then pcall(function() flyRoot.AssemblyLinearVelocity = Vector3.zero end) end
    for _, object in pairs({ flyForce, flyGyro, flyAttachment }) do object:Destroy() end
    flyForce, flyGyro, flyAttachment, flyHumanoid, flyRoot = nil, nil, nil, nil, nil
    vertical.Up, vertical.Down = false, false
end

local function startFly(humanoid, root)
    stopFly()
    flyHumanoid, flyRoot = humanoid, root
    flyAttachment = Instance.new("Attachment")
    flyAttachment.Parent = root
    flyForce = Instance.new("LinearVelocity")
    flyForce.Attachment0, flyForce.MaxForce = flyAttachment, math.huge
    flyForce.RelativeTo, flyForce.VectorVelocity = Enum.ActuatorRelativeTo.World, Vector3.zero
    flyForce.Parent = root
    flyGyro = Instance.new("AlignOrientation")
    flyGyro.Mode, flyGyro.Attachment0 = Enum.OrientationAlignmentMode.OneAttachment, flyAttachment
    flyGyro.RigidityEnabled, flyGyro.CFrame = true, root.CFrame.Rotation
    flyGyro.Parent = root
end

local function keyHeld(key)
    return UIS:IsKeyDown(key) and not UIS:GetFocusedTextBox()
end

local function stepFly(humanoid, root)
    local camera = workspace.CurrentCamera
    if not camera then return end
    if flyRoot ~= root or not flyForce.Parent then startFly(humanoid, root) end
    humanoid.PlatformStand = true
    local right, forward = moveInput(humanoid, camera)
    local up = ((vertical.Up or keyHeld(Enum.KeyCode.Space)) and 1 or 0)
        - ((vertical.Down or keyHeld(Enum.KeyCode.LeftControl)) and 1 or 0)
    local direction = camera.CFrame.LookVector * forward + camera.CFrame.RightVector * right + Vector3.yAxis * up
    if direction.Magnitude > 1 then direction = direction.Unit end
    flyForce.VectorVelocity = direction * Options.FlySpeed.Value
    flyGyro.CFrame = camera.CFrame.Rotation
end

---------------------------------------------------------------- noclip
local noclipParts = {}
local function stopNoclip()
    for part in pairs(noclipParts) do pcall(function() part.CanCollide = true end) end
    table.clear(noclipParts)
end

-- Stepped runs before physics; the humanoid turns collisions back on every frame
on(RunService.Stepped, function()
    if not isOn("Noclip") or not LP.Character then return end
    for _, part in ipairs(LP.Character:GetDescendants()) do
        if part:IsA("BasePart") and part.CanCollide then
            noclipParts[part] = true
            part.CanCollide = false
        end
    end
end)

---------------------------------------------------------------- per-frame overrides
on(RunService.Heartbeat, function()
    local _, humanoid, root = getCharacter()
    if humanoid then
        if isOn("WalkSpeedOn") then override(humanoid, "WalkSpeed", Options.WalkSpeed.Value) end
        if isOn("JumpPowerOn") then
            override(humanoid, "UseJumpPower", true)
            override(humanoid, "JumpPower", Options.JumpPower.Value)
        end
        if isOn("Fly") then stepFly(humanoid, root) end
    end
    if flyRoot and flyRoot ~= root then stopFly() end
    if isOn("Fullbright") then
        override(Lighting, "Brightness", 2)
        override(Lighting, "ClockTime", 14)
        override(Lighting, "FogEnd", 1e6)
        override(Lighting, "GlobalShadows", false)
        override(Lighting, "Ambient", Color3.fromRGB(178, 178, 178))
        override(Lighting, "OutdoorAmbient", Color3.fromRGB(178, 178, 178))
    end
end)

local FOV_BIND = "LinoriaPackFOV"
pcall(RunService.UnbindFromRenderStep, RunService, FOV_BIND)
RunService:BindToRenderStep(FOV_BIND, Enum.RenderPriority.Camera.Value + 1, function()
    local camera = workspace.CurrentCamera
    if camera and isOn("FovOn") then override(camera, "FieldOfView", Options.Fov.Value) end
end)

on(UIS.JumpRequest, function()
    if not isOn("InfiniteJump") then return end
    local _, humanoid = getCharacter()
    if humanoid then humanoid:ChangeState(Enum.HumanoidStateType.Jumping) end
end)

on(LP.CharacterAdded, function()
    table.clear(noclipParts)
    pruneOriginals()
end)

on(LP.Idled, function()
    if not isOn("AntiAfk") then return end
    local VirtualUser = game:GetService("VirtualUser")
    pcall(function()
        VirtualUser:CaptureController()
        VirtualUser:ClickButton2(Vector2.zero)
    end)
end)

---------------------------------------------------------------- tap teleport + auto tap
local TELEPORT_RANGE = 2000
local function teleportTo(position)
    local character, humanoid, root = getCharacter()
    local camera = workspace.CurrentCamera
    if not character or not camera then return end
    local ray = camera:ScreenPointToRay(position.X, position.Y)
    local params = RaycastParams.new()
    params.FilterType, params.FilterDescendantsInstances = Enum.RaycastFilterType.Exclude, { character }
    local hit = workspace:Raycast(ray.Origin, ray.Direction * TELEPORT_RANGE, params)
    if not hit then return end
    local feetToRoot = humanoid.HipHeight + root.Size.Y / 2
    if humanoid.RigType == Enum.HumanoidRigType.R6 then feetToRoot += 2 end
    character:PivotTo(character:GetPivot().Rotation + hit.Position + Vector3.yAxis * (feetToRoot + 0.5))
    root.AssemblyLinearVelocity = Vector3.zero
end

local tapPoint -- in InputObject.Position space, i.e. without the top bar inset
local pickingPoint = false
local marker = Instance.new("Frame")
marker.AnchorPoint, marker.Size = Vector2.new(0.5, 0.5), UDim2.fromOffset(18, 18)
marker.BackgroundTransparency, marker.Active, marker.Visible = 1, false, false
Instance.new("UICorner", marker).CornerRadius = UDim.new(1, 0)
local markerStroke = Instance.new("UIStroke", marker)
markerStroke.Color, markerStroke.Thickness = Library.AccentColor, 2
marker.Parent = overlay

local function setTapPoint(position)
    tapPoint = Vector2.new(position.X, position.Y)
    local offset = tapPoint - overlay.AbsolutePosition
    marker.Position = UDim2.fromOffset(offset.X, offset.Y)
    marker.Visible = true
end

local function pickTapPoint()
    task.spawn(Library.Toggle, Library, false)
    Library:Notify("Tap the spot that should be auto-tapped", 4)
    -- the press that activated this button must not be picked up as the spot
    task.delay(0.3, function() pickingPoint = running end)
end

on(UIS.InputBegan, function(input, processed)
    if input.UserInputType ~= TOUCH and input.UserInputType ~= MOUSE1 then return end
    if pickingPoint then
        if isInside(quickBar, input.Position) then return end
        pickingPoint = false
        setTapPoint(input.Position)
        Library:Notify("Auto tap spot saved", 2)
        task.spawn(Library.Toggle, Library, true)
        return
    end
    if processed or Library.Toggled or not isOn("TapTeleport") or isOn("AutoTap") then return end
    if TouchPatch.Tap(input) and running then teleportTo(input.Position) end
end)

local AUTO_TOUCH_ID = 77 -- kept away from the low ids that real fingers use
local function sendTap(position, holdTime)
    local input = game:GetService("VirtualInputManager")
    local inset = GuiService:GetGuiInset()
    local x, y = position.X + inset.X, position.Y + inset.Y
    if UIS.TouchEnabled then
        input:SendTouchEvent(AUTO_TOUCH_ID, BEGIN.Value, x, y)
        task.wait(holdTime)
        input:SendTouchEvent(AUTO_TOUCH_ID, FINISH.Value, x, y)
    else
        input:SendMouseButtonEvent(x, y, 0, true, game, 0)
        task.wait(holdTime)
        input:SendMouseButtonEvent(x, y, 0, false, game, 0)
    end
end

task.spawn(function()
    while running do
        local interval = 0.1
        if isOn("AutoTap") and tapPoint and not pickingPoint and not Library.Toggled and not isInside(quickBar, tapPoint) then
            interval = 1 / Options.TapsPerSecond.Value
            local ok, err = pcall(sendTap, tapPoint, interval / 2)
            interval /= 2
            if not ok and running then
                Toggles.AutoTap:SetValue(false)
                Library:Notify("Auto tap is not supported by this executor: " .. tostring(err), 8)
            end
        end
        task.wait(interval)
    end
end)

task.spawn(function()
    while running do
        if isOn("AutoTool") then
            local character = getCharacter()
            local tool = character and character:FindFirstChildOfClass("Tool")
            if tool then tool:Activate() end
        end
        task.wait(isOn("AutoTool") and Options.ToolDelay.Value or 0.2)
    end
end)

---------------------------------------------------------------- ESP
local espObjects = {}
local function removeEsp(player)
    local esp = espObjects[player]
    if not esp then return end
    esp.Highlight:Destroy()
    esp.Billboard:Destroy()
    espObjects[player] = nil
end

local function createEsp(player)
    local highlight = Instance.new("Highlight")
    highlight.DepthMode, highlight.FillTransparency = Enum.HighlightDepthMode.AlwaysOnTop, 0.7
    highlight.Parent = espFolder
    local billboard = Instance.new("BillboardGui")
    billboard.AlwaysOnTop, billboard.Size = true, UDim2.fromOffset(200, 34)
    billboard.StudsOffsetWorldSpace = Vector3.new(0, 2.5, 0)
    billboard.Parent = espFolder
    local label = Instance.new("TextLabel")
    label.BackgroundTransparency, label.Size = 1, UDim2.fromScale(1, 1)
    label.Font, label.TextSize, label.TextStrokeTransparency = Enum.Font.GothamBold, 13, 0
    label.TextYAlignment = Enum.TextYAlignment.Bottom
    label.Parent = billboard
    local esp = { Highlight = highlight, Billboard = billboard, Label = label }
    espObjects[player] = esp
    return esp
end

local function espText(player, humanoid, distance)
    local first, second = {}, {}
    if isOn("EspNames") then table.insert(first, player.DisplayName) end
    if isOn("EspHealth") then table.insert(second, ("%d HP"):format(math.ceil(humanoid.Health))) end
    if isOn("EspDistance") then table.insert(second, ("%d studs"):format(math.floor(distance + 0.5))) end
    local lines = {}
    if #first > 0 then table.insert(lines, first[1]) end
    if #second > 0 then table.insert(lines, table.concat(second, " | ")) end
    return table.concat(lines, "\n")
end

local function updateEsp()
    local camera = workspace.CurrentCamera
    if not camera then return end
    for _, player in ipairs(Players:GetPlayers()) do
        local character = player ~= LP and player.Character
        local humanoid = character and character:FindFirstChildOfClass("Humanoid")
        local root = character and character:FindFirstChild("HumanoidRootPart")
        local distance = root and (root.Position - camera.CFrame.Position).Magnitude
        local teammate = isOn("EspTeamCheck") and player.Team ~= nil and player.Team == LP.Team
        if humanoid and root and humanoid.Health > 0 and not teammate and distance <= Options.EspRange.Value then
            local esp = espObjects[player] or createEsp(player)
            local color = Options.EspColor.Value
            esp.Highlight.Adornee, esp.Highlight.Enabled = character, isOn("EspChams")
            esp.Highlight.FillColor, esp.Highlight.OutlineColor = color, color
            esp.Billboard.Adornee = character:FindFirstChild("Head") or root
            esp.Label.Text, esp.Label.TextColor3 = espText(player, humanoid, distance), color
        else
            removeEsp(player)
        end
    end
end

on(Players.PlayerRemoving, removeEsp)
task.spawn(function()
    while running do
        if isOn("Esp") then updateEsp() end
        task.wait(0.1)
    end
end)

---------------------------------------------------------------- menu
local usableHeight = viewport.Y - GuiService:GetGuiInset().Y
local Window = Library:CreateWindow({
    Title = "Linoria Pack",
    Center = true,
    AutoShow = true,
    Resizable = true,
    ShowCustomCursor = not Library.IsMobile,
    Size = UDim2.fromOffset(math.min(550, viewport.X - 16), math.clamp(usableHeight - 16, 200, 560)),
    TabPadding = 8,
    MenuFadeTime = 0.15,
})

local Tabs = {
    Player   = Window:AddTab("Player"),
    Visuals  = Window:AddTab("Visuals"),
    Clicker  = Window:AddTab("Clicker"),
    Settings = Window:AddTab("Settings"),
}

local Movement = Tabs.Player:AddLeftGroupbox("Movement")
Movement:AddToggle("WalkSpeedOn", { Text = "Walk speed", Default = false })
Movement:AddSlider("WalkSpeed", { Text = "Speed", Default = 32, Min = 16, Max = 250, Rounding = 0 })
Movement:AddToggle("JumpPowerOn", { Text = "Jump power", Default = false })
Movement:AddSlider("JumpPower", { Text = "Power", Default = 80, Min = 50, Max = 400, Rounding = 0 })
Movement:AddToggle("InfiniteJump", { Text = "Infinite jump", Default = false })
Movement:AddToggle("Noclip", { Text = "Noclip", Default = false })
    :AddKeyPicker("NoclipKey", { Default = "N", SyncToggleState = true, Mode = "Toggle", Text = "Noclip" })

local FlyBox = Tabs.Player:AddRightGroupbox("Fly")
FlyBox:AddToggle("Fly", { Text = "Fly", Default = false })
    :AddKeyPicker("FlyKey", { Default = "F", SyncToggleState = true, Mode = "Toggle", Text = "Fly" })
FlyBox:AddSlider("FlySpeed", { Text = "Fly speed", Default = 60, Min = 10, Max = 400, Rounding = 0 })
FlyBox:AddLabel("PC: WASD, Space up, Left Ctrl down. Mobile: thumbstick and the Up / Down buttons.", true)

local Other = Tabs.Player:AddRightGroupbox("Other")
Other:AddToggle("TapTeleport", { Text = "Tap teleport", Default = false })
    :AddKeyPicker("TapTeleportKey", { Default = "G", SyncToggleState = true, Mode = "Toggle", Text = "Tap teleport" })
Other:AddLabel("Tap or click the ground while the menu is closed.", true)
Other:AddToggle("AntiAfk", { Text = "Anti AFK", Default = true })

local EspBox = Tabs.Visuals:AddLeftGroupbox("Player ESP")
EspBox:AddToggle("Esp", { Text = "Enabled", Default = false })
    :AddColorPicker("EspColor", { Default = Color3.fromRGB(255, 70, 70), Title = "ESP color" })
EspBox:AddToggle("EspChams", { Text = "Chams", Default = true })
EspBox:AddToggle("EspNames", { Text = "Names", Default = true })
EspBox:AddToggle("EspHealth", { Text = "Health", Default = true })
EspBox:AddToggle("EspDistance", { Text = "Distance", Default = true })
EspBox:AddToggle("EspTeamCheck", { Text = "Hide teammates", Default = false })
EspBox:AddSlider("EspRange", { Text = "Max distance", Default = 1000, Min = 50, Max = 5000, Rounding = 0, Suffix = " studs" })

local World = Tabs.Visuals:AddRightGroupbox("World")
World:AddToggle("Fullbright", { Text = "Fullbright", Default = false })
World:AddToggle("FovOn", { Text = "Custom FOV", Default = false })
World:AddSlider("Fov", { Text = "FOV", Default = 90, Min = 40, Max = 120, Rounding = 0 })
World:AddButton("Open FPS Menu", function()
    local ok, err = pcall(function() compile(game:HttpGet(FPS_MENU), "=FPSMenu")() end)
    if not ok then Library:Notify("FPS Menu failed: " .. tostring(err), 8) end
end)

local TapBox = Tabs.Clicker:AddLeftGroupbox("Auto tap")
TapBox:AddToggle("AutoTap", { Text = "Auto tap", Default = false })
    :AddKeyPicker("AutoTapKey", { Default = "H", SyncToggleState = true, Mode = "Toggle", Text = "Auto tap" })
TapBox:AddSlider("TapsPerSecond", { Text = "Taps per second", Default = 8, Min = 1, Max = 20, Rounding = 0 })
TapBox:AddButton("Pick spot", pickTapPoint)
TapBox:AddLabel("Taps are paused while the menu is open.", true)

local ToolBox = Tabs.Clicker:AddRightGroupbox("Auto tool")
ToolBox:AddToggle("AutoTool", { Text = "Use held tool", Default = false })
ToolBox:AddSlider("ToolDelay", { Text = "Delay", Default = 0.2, Min = 0.05, Max = 2, Rounding = 2, Suffix = " s" })

local MenuBox = Tabs.Settings:AddLeftGroupbox("Menu")
MenuBox:AddToggle("QuickBar", { Text = "Quick bar", Default = UIS.TouchEnabled })
MenuBox:AddLabel("Menu key"):AddKeyPicker("MenuKeybind", { Default = "RightShift", NoUI = true, Text = "Menu key" })
MenuBox:AddButton("Unload", function() Library:Unload() end)
Library.ToggleKeybind = Options.MenuKeybind

---------------------------------------------------------------- toggle reactions
local function updateFlyPad()
    flyPad.Visible = UIS.TouchEnabled and isOn("Fly")
end

Toggles.WalkSpeedOn:OnChanged(function(v) if not v then restore("WalkSpeed") end end)
Toggles.JumpPowerOn:OnChanged(function(v) if not v then restore("JumpPower", "UseJumpPower") end end)
Toggles.Fullbright:OnChanged(function(v)
    if not v then restore("Brightness", "ClockTime", "FogEnd", "GlobalShadows", "Ambient", "OutdoorAmbient") end
end)
Toggles.FovOn:OnChanged(function(v) if not v then restore("FieldOfView") end end)
Toggles.Fly:OnChanged(function(v)
    if not v then stopFly() end
    updateFlyPad()
    paintQuickBar()
end)
Toggles.Noclip:OnChanged(function(v)
    if not v then stopNoclip() end
    paintQuickBar()
end)
Toggles.TapTeleport:OnChanged(paintQuickBar)
Toggles.AutoTap:OnChanged(function(v)
    if v and not tapPoint then
        Library:Notify("Pick a spot first: Clicker > Pick spot", 4)
        Toggles.AutoTap:SetValue(false)
        return
    end
    paintQuickBar()
end)
Toggles.Esp:OnChanged(function(v)
    if not v then for player in pairs(espObjects) do removeEsp(player) end end
end)
local function updateQuickBar() quickBar.Visible = isOn("QuickBar") end
Toggles.QuickBar:OnChanged(updateQuickBar)
updateQuickBar()

---------------------------------------------------------------- unload
Library:OnUnload(function()
    running, pickingPoint = false, false
    for _, conn in ipairs(conns) do conn:Disconnect() end
    pcall(RunService.UnbindFromRenderStep, RunService, FOV_BIND)
    stopFly()
    stopNoclip()
    restore("WalkSpeed", "JumpPower", "UseJumpPower", "FieldOfView",
        "Brightness", "ClockTime", "FogEnd", "GlobalShadows", "Ambient", "OutdoorAmbient")
    for player in pairs(espObjects) do removeEsp(player) end
    espFolder:Destroy()
    overlay:Destroy()
    genv.LinoriaPackUnload = nil
end)
genv.LinoriaPackUnload = function() Library:Unload() end

---------------------------------------------------------------- themes + configs
if writefile and readfile and isfile and isfolder and makefolder and listfiles then
    local ok, err = pcall(function()
        local ThemeManager = compile(fetch("addons/ThemeManager.lua"), "=ThemeManager")()
        local SaveManager = compile(fetch("addons/SaveManager.lua"), "=SaveManager")()
        ThemeManager:SetLibrary(Library)
        SaveManager:SetLibrary(Library)
        SaveManager:IgnoreThemeSettings()
        SaveManager:SetIgnoreIndexes({ "MenuKeybind", "AutoTap" })
        ThemeManager:SetFolder(FOLDER)
        SaveManager:SetFolder(FOLDER .. "/" .. tostring(game.PlaceId))
        SaveManager:BuildConfigSection(Tabs.Settings)
        ThemeManager:ApplyToTab(Tabs.Settings)
        SaveManager:LoadAutoloadConfig()
    end)
    if not ok then Library:Notify("Themes / configs are unavailable: " .. tostring(err), 8) end
else
    MenuBox:AddLabel("This executor has no file functions, so configs and themes are off.", true)
end

if #failedPatches > 0 then
    Library:Notify("Touch patches not applied: " .. table.concat(failedPatches, ", "), 10)
end
Library:Notify(Library.IsMobile and "Loaded. Tap Toggle UI to open or close the menu."
    or "Loaded. Right Shift opens or closes the menu.", 5)
