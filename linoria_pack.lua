-- Linoria Pack: an empty red and blue LinoriaLib menu that works with both mouse and touch.
-- PC: Right Shift opens the menu. Mobile: the "Toggle UI" button.

local LIB_COMMIT = "a990198f968861412ce79519018ebfa438ea801e" -- mstudio45/LinoriaLib; the touch patches below match this commit
local LIB_URL    = "https://raw.githubusercontent.com/mstudio45/LinoriaLib/" .. LIB_COMMIT .. "/"

local RunService = game:GetService("RunService")
local UIS        = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local StarterGui = game:GetService("StarterGui")

local genv = getgenv()
if type(genv.LinoriaPackUnload) == "function" then pcall(genv.LinoriaPackUnload) end

local FINISH, CANCEL = Enum.UserInputState.End, Enum.UserInputState.Cancel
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

---------------------------------------------------------------- red and blue theme
local RED, BLUE = Color3.fromRGB(235, 35, 55), Color3.fromRGB(35, 95, 255)
Library.AccentColor     = RED
Library.AccentColorDark = Library:GetDarkerColor(RED)
Library.OutlineColor    = Color3.fromRGB(30, 62, 165)
Library.MainColor       = Color3.fromRGB(17, 22, 50)
Library.BackgroundColor = Color3.fromRGB(10, 13, 32)
Library.FontColor       = Color3.fromRGB(240, 243, 255)
Library.RiskColor       = RED

-- the 2px line on top of every groupbox fades from red to blue, also for groupboxes added later
local addToRegistry = Library.AddToRegistry
function Library:AddToRegistry(object, properties, isHud)
    if properties.BackgroundColor3 == "AccentColor" and object:IsA("Frame") and object.Size == UDim2.new(1, 0, 0, 2) then
        object.BackgroundColor3 = Color3.new(1, 1, 1)
        local gradient = Instance.new("UIGradient")
        gradient.Color = ColorSequence.new(RED, BLUE)
        gradient.Parent = object
        properties.BackgroundColor3 = nil
    end
    return addToRegistry(Library, object, properties, isHud)
end

---------------------------------------------------------------- menu
-- Linoria's normal 550x600, only smaller when the screen itself is smaller
local viewport = workspace.CurrentCamera.ViewportSize
local usableHeight = viewport.Y - GuiService:GetGuiInset().Y
local TITLE = '<font color="#EB2337">Linoria</font> <font color="#5A8CFF">Pack</font>'
local Window = Library:CreateWindow({
    Title = TITLE,
    Center = true,
    AutoShow = true,
    Resizable = true,
    ShowCustomCursor = not Library.IsMobile,
    Size = UDim2.fromOffset(math.min(550, viewport.X - 16), math.clamp(usableHeight - 16, 200, 600)),
    TabPadding = 8,
    MenuFadeTime = 0.15,
})

for _, object in ipairs(Library.ScreenGui:GetDescendants()) do
    if object:IsA("TextLabel") and object.Text == TITLE then
        object.RichText = true
    elseif object:IsA("TextButton") and object.Text == "Lock UI" then
        object.Parent.Parent.Parent:Destroy()
    end
end

local Tabs = {}
for _, name in ipairs({ "Main", "Visuals", "Misc", "Settings" }) do
    Tabs[name] = Window:AddTab(name)
    Tabs[name]:AddLeftGroupbox(name)
    Tabs[name]:AddRightGroupbox("Other")
end

Library:OnUnload(function() genv.LinoriaPackUnload = nil end)
genv.LinoriaPackUnload = function() Library:Unload() end

if #failedPatches > 0 then
    Library:Notify("Touch patches not applied: " .. table.concat(failedPatches, ", "), 10)
end

return Library, Window, Tabs
