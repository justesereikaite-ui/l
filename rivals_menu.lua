--[[
    Rivals menu: silent aim, ragebot, anti-aim, ESP.  Linoria-style red UI + animated open button.

    Run:  loadstring(game:HttpGet("<raw url of this file>"))()
          (or paste the whole file into the executor)

    STATUS (read this): the UI, targeting math, hooks and anti-aim are written against the standard
    Roblox/executor API. NOTHING in here was measured on a live Rivals build. Rivals-specific facts
    (which ray API the weapons use, the hit remote, team attribute, character rig) are NOT assumed:
    use Settings > Diagnostics to find out what the game calls, then enable the matching silent-aim method.
]]

local genv = (getgenv and getgenv()) or _G
if genv.RivalsMenu and genv.RivalsMenu.Unload then pcall(genv.RivalsMenu.Unload) end

------------------------------------------------------------------------------------------------
-- Services / capabilities
------------------------------------------------------------------------------------------------
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Workspace = workspace
local LocalPlayer = Players.LocalPlayer
local unpack = table.unpack or unpack

local newcclosure = newcclosure or function(f) return f end

local Cap = {
    Hook = (hookmetamethod and getnamecallmethod and checkcaller) ~= nil,
    Drawing = (Drawing and Drawing.new) ~= nil,
    Files = (writefile and getcustomasset) ~= nil,
    Press = (mouse1press and mouse1release) ~= nil,
    Click = (mouse1click or (mouse1press and mouse1release)) ~= nil,
}

local State = { Unloaded = false }
local Connections = {}
local function Connect(signal, fn)
    local c = signal:Connect(fn)
    Connections[#Connections + 1] = c
    return c
end

------------------------------------------------------------------------------------------------
-- Pure math (no game access, checked in isolation)
------------------------------------------------------------------------------------------------
local Calc = {}

-- Yaw (radians) such that CFrame.Angles(0, yaw, 0).LookVector == look projected on XZ.
function Calc.YawFromLook(look)
    return math.atan2(-look.X, -look.Z)
end

function Calc.ScreenDistance(ax, ay, bx, by)
    local dx, dy = ax - bx, ay - by
    return math.sqrt(dx * dx + dy * dy)
end

function Calc.Round(v, decimals)
    local m = 10 ^ (decimals or 0)
    return math.floor(v * m + 0.5) / m
end

-- New ray direction from origin toward aim. Length never shorter than the original ray (or the
-- distance to aim + 5) so the redirected ray still reaches the target. nil when degenerate.
function Calc.RedirectDirection(origin, aim, direction)
    local d = aim - origin
    local m = d.Magnitude
    if m ~= m or m < 1e-3 then return nil end
    return d.Unit * math.max(direction.Magnitude, m + 5)
end

-- Length, angle to the camera look vector (degrees) and distance of the ray origin from the camera.
function Calc.RayStats(origin, direction, camPos, camLook)
    local len = direction.Magnitude
    local cosA = len > 0 and direction:Dot(camLook) / len or -1
    local angle = math.deg(math.acos(math.max(-1, math.min(1, cosA))))
    return len, angle, (origin - camPos).Magnitude
end

-- A "shot" ray starts near the camera, is long, and points roughly where the camera looks.
-- Ground checks (short / downward), camera collision and movement rays fail at least one test.
function Calc.IsShotRay(origin, direction, camPos, camLook, minLen, maxOrigin, maxAngleDeg)
    local len, angle, originDist = Calc.RayStats(origin, direction, camPos, camLook)
    return len >= minLen and originDist <= maxOrigin and angle <= maxAngleDeg
end

-- Anti-aim yaw in radians. flip alternates every call (Jitter).
function Calc.AntiAimYaw(mode, now, speedDeg, jitterDeg, offsetDeg, camYaw, flip)
    if mode == "Spin" then
        return math.rad((now * speedDeg) % 360)
    elseif mode == "Jitter" then
        return camYaw + math.rad(offsetDeg) + (flip and 1 or -1) * math.rad(jitterDeg)
    elseif mode == "Random" then
        return math.rad(math.random(-180, 180))
    end
    return camYaw + math.rad(offsetDeg) -- "Backwards"
end

------------------------------------------------------------------------------------------------
-- Icon (128x128 white-on-transparent PNG, embedded) -> getcustomasset
------------------------------------------------------------------------------------------------
local ICON_B64 = table.concat({
    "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",
})

local function B64Decode(data)
    local alphabet = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
    local lookup = {}
    for i = 1, 64 do lookup[alphabet:byte(i)] = i - 1 end
    local out, n, acc, bits = {}, 0, 0, 0
    for i = 1, #data do
        local v = lookup[data:byte(i)]
        if v then
            acc = acc * 64 + v
            bits = bits + 6
            if bits >= 8 then
                bits = bits - 8
                local p = 2 ^ bits
                local byte = math.floor(acc / p)
                acc = acc - byte * p
                n = n + 1
                out[n] = string.char(byte)
            end
        end
    end
    return table.concat(out)
end

local function LoadIconAsset()
    if not Cap.Files then return nil end
    local ok, asset = pcall(function()
        local path = "rivals_menu_icon.png"
        writefile(path, B64Decode(ICON_B64))
        return getcustomasset(path)
    end)
    if ok and type(asset) == "string" and asset ~= "" then return asset end
    return nil
end

------------------------------------------------------------------------------------------------
-- UI library (Linoria-style)
------------------------------------------------------------------------------------------------
local Theme = {
    Accent = Color3.fromRGB(215, 38, 45),
    Back = Color3.fromRGB(17, 17, 19),
    Main = Color3.fromRGB(26, 26, 29),
    Dark = Color3.fromRGB(14, 14, 16),
    Border = Color3.fromRGB(60, 60, 66),
    Text = Color3.fromRGB(235, 235, 235),
    Dim = Color3.fromRGB(150, 150, 156),
    Font = Enum.Font.Code,
}

local Lib = { Toggles = {}, Options = {}, Popup = nil, Window = nil }
local Toggles, Options = Lib.Toggles, Lib.Options

local AccentHooks = {}
local function OnAccent(fn) AccentHooks[#AccentHooks + 1] = fn; fn(Theme.Accent) end
local function Accent(inst, prop) OnAccent(function(c) if inst.Parent then inst[prop] = c end end) end
local function SetAccent(c)
    Theme.Accent = c
    for _, fn in ipairs(AccentHooks) do pcall(fn, c) end
end

local function New(class, props, parent)
    local o = Instance.new(class)
    if o:IsA("GuiObject") then o.BorderSizePixel = 0 end
    if o:IsA("GuiButton") then o.AutoButtonColor = false end
    if props then for k, v in pairs(props) do o[k] = v end end
    if parent then o.Parent = parent end
    return o
end

local function Stroke(parent, color, thickness)
    return New("UIStroke", {
        Color = color or Theme.Border, Thickness = thickness or 1,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
    }, parent)
end

local function Label(parent, props)
    local d = {
        BackgroundTransparency = 1, Font = Theme.Font, TextSize = 13, Text = "",
        TextColor3 = Theme.Text, TextXAlignment = Enum.TextXAlignment.Left,
    }
    for k, v in pairs(props) do d[k] = v end
    return New("TextLabel", d, parent)
end

local function Tween(obj, t, props, style, dir)
    local tw = TweenService:Create(obj, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
    tw:Play()
    return tw
end

local function RandomName()
    local s = {}
    for i = 1, 12 do s[i] = string.char(math.random(97, 122)) end
    return table.concat(s)
end

local function ProtectedParent()
    local ok, ui = pcall(function() return gethui and gethui() end)
    if ok and ui then return ui end
    local ok2, core = pcall(function() return game:GetService("CoreGui") end)
    if ok2 and core then return core end
    return LocalPlayer:WaitForChild("PlayerGui")
end

local Gui = New("ScreenGui", {
    Name = RandomName(), ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 10000,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
})
if syn and syn.protect_gui then pcall(syn.protect_gui, Gui) end
Gui.Parent = ProtectedParent()
Lib.Gui = Gui

local Modal = New("TextButton", { BackgroundTransparency = 1, Size = UDim2.fromOffset(0, 0), Text = "", Modal = false }, Gui)

-- Popups (dropdown lists, color picker) live above everything and close on outside click.
function Lib:ClosePopup()
    if self.Popup then
        pcall(function() self.Popup.Frame:Destroy() end)
        self.Popup = nil
    end
end

function Lib:OpenPopup(frame, owner)
    self:ClosePopup()
    self.Popup = { Frame = frame, Owner = owner }
end

local function PointInside(inst, p)
    local pos, size = inst.AbsolutePosition, inst.AbsoluteSize
    return p.X >= pos.X and p.X <= pos.X + size.X and p.Y >= pos.Y and p.Y <= pos.Y + size.Y
end

Connect(UserInputService.InputBegan, function(input)
    local t = input.UserInputType
    if Lib.Popup and (t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch) then
        local p = UserInputService:GetMouseLocation()
        if not PointInside(Lib.Popup.Frame, p) and not PointInside(Lib.Popup.Owner, p) then
            Lib:ClosePopup()
        end
    end
end)

local function IsPress(input)
    return input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
end
local function IsMove(input)
    return input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch
end

local function Draggable(handle, target, threshold, onTap)
    local dragging, moved, startMouse, startPos = false, false, nil, nil
    Connect(handle.InputBegan, function(input)
        if IsPress(input) then
            dragging, moved = true, false
            startMouse = Vector2.new(input.Position.X, input.Position.Y)
            startPos = target.Position
        end
    end)
    Connect(UserInputService.InputChanged, function(input)
        if dragging and IsMove(input) then
            local d = Vector2.new(input.Position.X, input.Position.Y) - startMouse
            if moved or d.Magnitude > threshold then
                moved = true
                target.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
            end
        end
    end)
    Connect(UserInputService.InputEnded, function(input)
        if dragging and IsPress(input) then
            dragging = false
            if not moved and onTap then onTap() end
        end
    end)
end

-- Notifications ---------------------------------------------------------------------------
local NotifyHolder = New("Frame", {
    BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 12, 1, -12),
    Size = UDim2.fromOffset(300, 200),
}, Gui)
New("UIListLayout", { VerticalAlignment = Enum.VerticalAlignment.Bottom, Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, NotifyHolder)

function Lib:Notify(text, duration)
    local f = New("Frame", { BackgroundColor3 = Theme.Main, Size = UDim2.fromOffset(0, 22), AutomaticSize = Enum.AutomaticSize.X }, NotifyHolder)
    Stroke(f)
    local bar = New("Frame", { Size = UDim2.new(0, 2, 1, 0) }, f)
    Accent(bar, "BackgroundColor3")
    New("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 8) }, f)
    Label(f, { Size = UDim2.fromOffset(0, 22), AutomaticSize = Enum.AutomaticSize.X, Text = text })
    task.delay(duration or 4, function() if f.Parent then f:Destroy() end end)
end

-- Element shared helpers --------------------------------------------------------------------
local function Fire(E)
    if E.Callback then pcall(E.Callback, E.Value) end
    for _, f in ipairs(E.Callbacks) do pcall(f, E.Value) end
end

local function AddonHolder(row)
    local h = New("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 1, 0), ZIndex = 3 }, row)
    New("UIListLayout", {
        FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Right,
        VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder,
    }, h)
    return h
end

local function InputKeyName(input)
    local t = input.UserInputType
    if t == Enum.UserInputType.Keyboard then return input.KeyCode.Name end
    if t == Enum.UserInputType.MouseButton1 then return "MB1" end
    if t == Enum.UserInputType.MouseButton2 then return "MB2" end
    if t == Enum.UserInputType.MouseButton3 then return "MB3" end
    return nil
end

local ModeTag = { Always = "A", Toggle = "T", Hold = "H" }
local ModeNext = { Always = "Toggle", Toggle = "Hold", Hold = "Always" }

local function AttachKeyPicker(owner, idx, info)
    local K = { Type = "KeyPicker", Value = info.Default or "None", Mode = info.Mode or "Toggle", Toggled = false, Held = false, Callbacks = {}, Callback = info.Callback }
    local Btn = New("TextButton", {
        BackgroundColor3 = Theme.Dark, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 12),
        Font = Theme.Font, TextSize = 11, TextColor3 = Theme.Dim, Text = "", ZIndex = 4,
    }, owner.Addons)
    Stroke(Btn)
    New("UIPadding", { PaddingLeft = UDim.new(0, 3), PaddingRight = UDim.new(0, 3) }, Btn)
    local listening = false
    local function Refresh()
        Btn.Text = listening and "[...]" or ("[" .. K.Value .. "|" .. ModeTag[K.Mode] .. "]")
    end
    function K:GetState()
        if self.Mode == "Always" then return true end
        if self.Value == "None" then return false end
        if self.Mode == "Toggle" then return self.Toggled end
        return self.Held
    end
    function K:SetValue(key, mode)
        if key then self.Value = key end
        if mode then self.Mode = mode end
        Refresh()
    end
    function K:OnChanged(f) self.Callbacks[#self.Callbacks + 1] = f end
    Connect(Btn.MouseButton1Click, function() listening = true; Refresh() end)
    Connect(Btn.MouseButton2Click, function() K.Mode = ModeNext[K.Mode]; K.Toggled = false; Refresh(); Fire(K) end)
    Connect(UserInputService.InputBegan, function(input, gpe)
        if listening then
            local name = InputKeyName(input)
            if name then
                listening = false
                if name == "Escape" or name == "Backspace" then name = "None" end
                K.Value = name
                Refresh()
                Fire(K)
            end
            return
        end
        if gpe or K.Value == "None" then return end
        if InputKeyName(input) == K.Value then
            if K.Mode == "Toggle" then K.Toggled = not K.Toggled elseif K.Mode == "Hold" then K.Held = true end
            if K.OnClick then pcall(K.OnClick, K:GetState()) end
        end
    end)
    Connect(UserInputService.InputEnded, function(input)
        if InputKeyName(input) == K.Value then K.Held = false end
    end)
    Refresh()
    Options[idx] = K
    return owner
end

local function AttachColorPicker(owner, idx, info)
    local C = { Type = "ColorPicker", Callbacks = {}, Callback = info.Callback }
    local h, s, v = (info.Default or Color3.new(1, 1, 1)):ToHSV()
    C.Hue, C.Sat, C.Val = h, s, v
    C.Value = Color3.fromHSV(h, s, v)
    local Swatch = New("TextButton", { BackgroundColor3 = C.Value, Size = UDim2.fromOffset(22, 10), Text = "", ZIndex = 4 }, owner.Addons)
    Stroke(Swatch)
    local function Apply(silent)
        C.Value = Color3.fromHSV(C.Hue, C.Sat, C.Val)
        Swatch.BackgroundColor3 = C.Value
        if not silent then Fire(C) end
    end
    function C:SetValue(col)
        self.Hue, self.Sat, self.Val = col:ToHSV()
        Apply()
    end
    function C:OnChanged(f) self.Callbacks[#self.Callbacks + 1] = f end

    Connect(Swatch.MouseButton1Click, function()
        if Lib.Popup and Lib.Popup.Owner == Swatch then Lib:ClosePopup() return end
        local pos = Swatch.AbsolutePosition
        local P = New("Frame", {
            BackgroundColor3 = Theme.Main, Size = UDim2.fromOffset(180, 150), ZIndex = 60,
            Position = UDim2.fromOffset(math.max(4, pos.X - 150), pos.Y + 14),
        }, Gui)
        Stroke(P)
        local SV = New("Frame", { Position = UDim2.fromOffset(8, 8), Size = UDim2.fromOffset(132, 112), BackgroundColor3 = Color3.fromHSV(C.Hue, 1, 1), ZIndex = 61 }, P)
        local white = New("Frame", { Size = UDim2.new(1, 0, 1, 0), BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 62 }, SV)
        New("UIGradient", { Transparency = NumberSequence.new(0, 1) }, white)
        local black = New("Frame", { Size = UDim2.new(1, 0, 1, 0), BackgroundColor3 = Color3.new(0, 0, 0), ZIndex = 63 }, SV)
        New("UIGradient", { Rotation = 90, Transparency = NumberSequence.new(1, 0) }, black)
        local SVCur = New("Frame", { Size = UDim2.fromOffset(6, 6), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 65 }, SV)
        Stroke(SVCur, Color3.new(0, 0, 0))
        local Hue = New("Frame", { Position = UDim2.fromOffset(150, 8), Size = UDim2.fromOffset(14, 112), BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 61 }, P)
        New("UIGradient", { Rotation = 90, Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, Color3.fromHSV(0, 1, 1)), ColorSequenceKeypoint.new(0.17, Color3.fromHSV(0.17, 1, 1)),
            ColorSequenceKeypoint.new(0.33, Color3.fromHSV(0.33, 1, 1)), ColorSequenceKeypoint.new(0.5, Color3.fromHSV(0.5, 1, 1)),
            ColorSequenceKeypoint.new(0.67, Color3.fromHSV(0.67, 1, 1)), ColorSequenceKeypoint.new(0.83, Color3.fromHSV(0.83, 1, 1)),
            ColorSequenceKeypoint.new(1, Color3.fromHSV(1, 1, 1)),
        }) }, Hue)
        local HueCur = New("Frame", { Size = UDim2.new(1, 4, 0, 2), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 65 }, Hue)
        Stroke(HueCur, Color3.new(0, 0, 0))
        local Hex = Label(P, { Position = UDim2.fromOffset(8, 126), Size = UDim2.new(1, -16, 0, 16), ZIndex = 61, TextColor3 = Theme.Dim })

        local function Redraw()
            SV.BackgroundColor3 = Color3.fromHSV(C.Hue, 1, 1)
            SVCur.Position = UDim2.new(C.Sat, 0, 1 - C.Val, 0)
            HueCur.Position = UDim2.new(0.5, 0, C.Hue, 0)
            Hex.Text = string.format("#%02X%02X%02X", math.floor(C.Value.R * 255 + 0.5), math.floor(C.Value.G * 255 + 0.5), math.floor(C.Value.B * 255 + 0.5))
        end
        Redraw()

        local dragSV, dragHue = false, false
        local function UpdateSV(x, y)
            C.Sat = math.clamp((x - SV.AbsolutePosition.X) / SV.AbsoluteSize.X, 0, 1)
            C.Val = 1 - math.clamp((y - SV.AbsolutePosition.Y) / SV.AbsoluteSize.Y, 0, 1)
            Apply(); Redraw()
        end
        local function UpdateHue(y)
            C.Hue = math.clamp((y - Hue.AbsolutePosition.Y) / Hue.AbsoluteSize.Y, 0, 1)
            Apply(); Redraw()
        end
        P.Destroying:Connect(function() dragSV, dragHue = false, false end)
        SV.InputBegan:Connect(function(i) if IsPress(i) then dragSV = true; UpdateSV(i.Position.X, i.Position.Y) end end)
        Hue.InputBegan:Connect(function(i) if IsPress(i) then dragHue = true; UpdateHue(i.Position.Y) end end)
        local mv = UserInputService.InputChanged:Connect(function(i)
            if IsMove(i) then
                if dragSV then UpdateSV(i.Position.X, i.Position.Y) elseif dragHue then UpdateHue(i.Position.Y) end
            end
        end)
        local up = UserInputService.InputEnded:Connect(function(i) if IsPress(i) then dragSV, dragHue = false, false end end)
        P.Destroying:Connect(function() mv:Disconnect(); up:Disconnect() end)
        Lib:OpenPopup(P, Swatch)
    end)
    Options[idx] = C
    return owner
end

-- Elements ----------------------------------------------------------------------------------
local Elements = {}

function Elements:AddLabel(text)
    local L = { Type = "Label" }
    local Row = New("Frame", { Size = UDim2.new(1, 0, 0, 16), BackgroundTransparency = 1 }, self.Container)
    L.TextLabel = Label(Row, { Size = UDim2.new(1, 0, 1, 0), Text = text })
    L.Addons = AddonHolder(Row)
    function L:SetText(t) self.TextLabel.Text = t end
    function L:AddKeyPicker(idx, info) return AttachKeyPicker(self, idx, info) end
    function L:AddColorPicker(idx, info) return AttachColorPicker(self, idx, info) end
    return L
end

function Elements:AddDivider()
    New("Frame", { Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = Theme.Border }, self.Container)
end

function Elements:AddToggle(idx, info)
    local T = { Type = "Toggle", Value = info.Default and true or false, Callbacks = {}, Callback = info.Callback }
    local Row = New("Frame", { Size = UDim2.new(1, 0, 0, 16), BackgroundTransparency = 1 }, self.Container)
    local Box = New("Frame", { Size = UDim2.fromOffset(12, 12), Position = UDim2.fromOffset(0, 2), BackgroundColor3 = Theme.Dark }, Row)
    Stroke(Box)
    local Fill = New("Frame", { Size = UDim2.new(1, -4, 1, -4), Position = UDim2.fromOffset(2, 2) }, Box)
    Accent(Fill, "BackgroundColor3")
    local Lbl = Label(Row, { Position = UDim2.fromOffset(20, 0), Size = UDim2.new(1, -20, 1, 0), Text = info.Text })
    local Btn = New("TextButton", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 1, 0), Text = "", ZIndex = 1 }, Row)
    T.Addons = AddonHolder(Row)
    local function Refresh()
        Tween(Fill, 0.12, { BackgroundTransparency = T.Value and 0 or 1 })
        Tween(Lbl, 0.12, { TextColor3 = T.Value and Theme.Text or Theme.Dim })
    end
    function T:SetValue(v)
        self.Value = v and true or false
        Refresh()
        Fire(self)
    end
    function T:OnChanged(f) self.Callbacks[#self.Callbacks + 1] = f end
    function T:AddKeyPicker(i, inf) return AttachKeyPicker(self, i, inf) end
    function T:AddColorPicker(i, inf) return AttachColorPicker(self, i, inf) end
    Connect(Btn.MouseButton1Click, function() T:SetValue(not T.Value) end)
    Fill.BackgroundTransparency = T.Value and 0 or 1
    Lbl.TextColor3 = T.Value and Theme.Text or Theme.Dim
    Toggles[idx] = T
    return T
end

function Elements:AddSlider(idx, info)
    local S = {
        Type = "Slider", Min = info.Min, Max = info.Max, Rounding = info.Rounding or 0,
        Suffix = info.Suffix or "", Callbacks = {}, Callback = info.Callback,
    }
    S.Value = math.clamp(info.Default or info.Min, info.Min, info.Max)
    local Row = New("Frame", { Size = UDim2.new(1, 0, 0, 30), BackgroundTransparency = 1 }, self.Container)
    Label(Row, { Size = UDim2.new(1, 0, 0, 14), Text = info.Text })
    local ValueLbl = Label(Row, { Size = UDim2.new(1, 0, 0, 14), TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = Theme.Dim })
    local Bar = New("Frame", { Position = UDim2.fromOffset(0, 18), Size = UDim2.new(1, 0, 0, 9), BackgroundColor3 = Theme.Dark }, Row)
    Stroke(Bar)
    local Fill = New("Frame", { Size = UDim2.new(0, 0, 1, 0) }, Bar)
    Accent(Fill, "BackgroundColor3")
    local function Display()
        local a = (S.Value - S.Min) / math.max(S.Max - S.Min, 1e-9)
        Fill.Size = UDim2.new(a, 0, 1, 0)
        ValueLbl.Text = string.format("%." .. S.Rounding .. "f", S.Value) .. S.Suffix
    end
    function S:SetValue(v)
        v = math.clamp(Calc.Round(v, self.Rounding), self.Min, self.Max)
        if v == self.Value then return end
        self.Value = v
        Display()
        Fire(self)
    end
    function S:OnChanged(f) self.Callbacks[#self.Callbacks + 1] = f end
    local dragging = false
    local function FromX(x)
        local a = math.clamp((x - Bar.AbsolutePosition.X) / math.max(Bar.AbsoluteSize.X, 1), 0, 1)
        S:SetValue(S.Min + (S.Max - S.Min) * a)
    end
    Connect(Bar.InputBegan, function(i) if IsPress(i) then dragging = true; FromX(i.Position.X) end end)
    Connect(UserInputService.InputChanged, function(i) if dragging and IsMove(i) then FromX(i.Position.X) end end)
    Connect(UserInputService.InputEnded, function(i) if IsPress(i) then dragging = false end end)
    Display()
    Options[idx] = S
    return S
end

function Elements:AddDropdown(idx, info)
    local D = { Type = "Dropdown", Values = info.Values, Multi = info.Multi and true or false, Callbacks = {}, Callback = info.Callback }
    if D.Multi then
        D.Value = {}
        for _, name in ipairs(info.Default or {}) do D.Value[name] = true end
    else
        D.Value = info.Default or info.Values[1]
    end
    local Row = New("Frame", { Size = UDim2.new(1, 0, 0, 38), BackgroundTransparency = 1 }, self.Container)
    Label(Row, { Size = UDim2.new(1, 0, 0, 14), Text = info.Text })
    local Btn = New("TextButton", { Position = UDim2.fromOffset(0, 16), Size = UDim2.new(1, 0, 0, 20), BackgroundColor3 = Theme.Dark, Text = "" }, Row)
    Stroke(Btn)
    local Shown = Label(Btn, { Position = UDim2.fromOffset(6, 0), Size = UDim2.new(1, -22, 1, 0), TextTruncate = Enum.TextTruncate.AtEnd })
    Label(Btn, { Position = UDim2.new(1, -14, 0, 0), Size = UDim2.fromOffset(10, 20), Text = "v", TextColor3 = Theme.Dim })
    local function Display()
        if D.Multi then
            local names = {}
            for _, v in ipairs(D.Values) do if D.Value[v] then names[#names + 1] = v end end
            Shown.Text = #names > 0 and table.concat(names, ", ") or "None"
        else
            Shown.Text = tostring(D.Value)
        end
    end
    function D:SetValue(v)
        self.Value = v
        Display()
        Fire(self)
    end
    function D:OnChanged(f) self.Callbacks[#self.Callbacks + 1] = f end
    Connect(Btn.MouseButton1Click, function()
        if Lib.Popup and Lib.Popup.Owner == Btn then Lib:ClosePopup() return end
        local count = #D.Values
        local List = New("ScrollingFrame", {
            BackgroundColor3 = Theme.Main, ZIndex = 60, ScrollBarThickness = 2,
            Position = UDim2.fromOffset(Btn.AbsolutePosition.X, Btn.AbsolutePosition.Y + Btn.AbsoluteSize.Y + 2),
            Size = UDim2.fromOffset(Btn.AbsoluteSize.X, math.min(count, 8) * 18 + 2),
            CanvasSize = UDim2.fromOffset(0, count * 18 + 2),
        }, Gui)
        Stroke(List)
        local function Mark()
            for _, item in ipairs(List:GetChildren()) do
                if item:IsA("TextButton") then
                    local on = D.Multi and D.Value[item.Name] or (not D.Multi and D.Value == item.Name)
                    item.TextColor3 = on and Theme.Accent or Theme.Text
                end
            end
        end
        for i, name in ipairs(D.Values) do
            local Item = New("TextButton", {
                Name = name, Position = UDim2.fromOffset(1, (i - 1) * 18 + 1), Size = UDim2.new(1, -2, 0, 18),
                BackgroundTransparency = 1, Font = Theme.Font, TextSize = 13, Text = " " .. name,
                TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = Theme.Text, ZIndex = 61,
            }, List)
            Item.MouseButton1Click:Connect(function()
                if D.Multi then
                    D.Value[name] = not D.Value[name] or nil
                    Display(); Fire(D); Mark()
                else
                    D:SetValue(name)
                    Lib:ClosePopup()
                end
            end)
        end
        Mark()
        Lib:OpenPopup(List, Btn)
    end)
    Display()
    Options[idx] = D
    return D
end

function Elements:AddButton(text, callback)
    local Btn = New("TextButton", {
        Size = UDim2.new(1, 0, 0, 20), BackgroundColor3 = Theme.Dark, Font = Theme.Font, TextSize = 13,
        TextColor3 = Theme.Text, Text = text,
    }, self.Container)
    local st = Stroke(Btn)
    Connect(Btn.MouseEnter, function() Tween(Btn, 0.1, { BackgroundColor3 = Theme.Main }); st.Color = Theme.Accent end)
    Connect(Btn.MouseLeave, function() Tween(Btn, 0.1, { BackgroundColor3 = Theme.Dark }); st.Color = Theme.Border end)
    Connect(Btn.MouseButton1Click, function()
        Tween(Btn, 0.05, { BackgroundColor3 = Theme.Accent })
        task.delay(0.08, function() if Btn.Parent then Tween(Btn, 0.15, { BackgroundColor3 = Theme.Dark }) end end)
        pcall(callback)
    end)
    return Btn
end

-- Window / tabs / groupboxes ----------------------------------------------------------------
function Lib:CreateWindow(title)
    local Win = { Tabs = {}, Visible = false, Active = nil }
    local Root = New("Frame", {
        Name = "Window", Size = UDim2.fromOffset(580, 440), Position = UDim2.new(0.5, -290, 0.5, -220),
        BackgroundColor3 = Theme.Back, Visible = false, Active = true,
    }, Gui)
    Stroke(Root)
    local Scale = New("UIScale", { Scale = 1 }, Root)
    local Bar = New("Frame", { Size = UDim2.new(1, 0, 0, 2) }, Root)
    Accent(Bar, "BackgroundColor3")
    local Header = New("Frame", { Position = UDim2.fromOffset(0, 2), Size = UDim2.new(1, 0, 0, 26), BackgroundTransparency = 1 }, Root)
    Label(Header, { Position = UDim2.fromOffset(10, 0), Size = UDim2.new(1, -20, 1, 0), Text = title, TextSize = 14, Font = Enum.Font.Code })
    Draggable(Header, Root, 0, nil)

    local TabBar = New("Frame", { Position = UDim2.fromOffset(8, 30), Size = UDim2.new(1, -16, 0, 24), BackgroundTransparency = 1 }, Root)
    New("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, TabBar)
    local Body = New("Frame", { Position = UDim2.fromOffset(8, 58), Size = UDim2.new(1, -16, 1, -66), BackgroundColor3 = Theme.Back }, Root)
    Stroke(Body)
    local Content = New("Frame", { Position = UDim2.fromOffset(6, 6), Size = UDim2.new(1, -12, 1, -12), BackgroundTransparency = 1 }, Body)

    function Win:SetVisible(v)
        if v == self.Visible then return end
        self.Visible = v
        Modal.Modal = v
        Lib:ClosePopup()
        if v then
            Root.Visible = true
            Scale.Scale = 0.93
            Tween(Scale, 0.2, { Scale = 1 }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
        else
            Tween(Scale, 0.12, { Scale = 0.95 })
            task.delay(0.12, function() if not Win.Visible and Root.Parent then Root.Visible = false end end)
        end
        if Lib.OnVisible then pcall(Lib.OnVisible, v) end
    end

    function Win:SelectTab(tab)
        for _, t in ipairs(self.Tabs) do
            local on = (t == tab)
            t.Content.Visible = on
            Tween(t.Button, 0.12, { TextColor3 = on and Theme.Text or Theme.Dim, BackgroundColor3 = on and Theme.Main or Theme.Back })
            t.Underline.Visible = on
        end
        self.Active = tab
        Lib:ClosePopup()
    end

    function Win:AddTab(name)
        local Tab = { Name = name }
        Tab.Button = New("TextButton", {
            Size = UDim2.fromOffset(100, 24), BackgroundColor3 = Theme.Back, Font = Theme.Font, TextSize = 13,
            TextColor3 = Theme.Dim, Text = name, LayoutOrder = #self.Tabs,
        }, TabBar)
        Stroke(Tab.Button)
        Tab.Underline = New("Frame", { Position = UDim2.new(0, 0, 1, -2), Size = UDim2.new(1, 0, 0, 2), Visible = false }, Tab.Button)
        Accent(Tab.Underline, "BackgroundColor3")
        Tab.Content = New("Frame", { Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Visible = false }, Content)

        local function Column(x, w)
            local sf = New("ScrollingFrame", {
                Position = UDim2.new(x, x == 0 and 0 or 4, 0, 0), Size = UDim2.new(0.5, -4, 1, 0), BackgroundTransparency = 1,
                ScrollBarThickness = 2, CanvasSize = UDim2.new(0, 0, 0, 0), AutomaticCanvasSize = Enum.AutomaticSize.Y,
                ScrollingDirection = Enum.ScrollingDirection.Y,
            }, Tab.Content)
            Accent(sf, "ScrollBarImageColor3")
            New("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, sf)
            New("UIPadding", { PaddingRight = UDim.new(0, 4) }, sf)
            return sf
        end
        local Left, Right = Column(0), Column(0.5)

        local function Groupbox(col, gname)
            local Box = New("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = Theme.Main }, col)
            Stroke(Box)
            New("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }, Box)
            local Title = Label(Box, { Size = UDim2.new(1, 0, 0, 22), Text = "  " .. gname, LayoutOrder = 0 })
            local line = New("Frame", { Size = UDim2.new(1, 0, 0, 1) }, Title)
            Accent(line, "BackgroundColor3")
            local Container = New("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = 1 }, Box)
            New("UIListLayout", { Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder }, Container)
            New("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8), PaddingTop = UDim.new(0, 2), PaddingBottom = UDim.new(0, 8) }, Container)
            return setmetatable({ Container = Container }, { __index = Elements })
        end
        function Tab:AddLeftGroupbox(n) return Groupbox(Left, n) end
        function Tab:AddRightGroupbox(n) return Groupbox(Right, n) end

        Connect(Tab.Button.MouseButton1Click, function() Win:SelectTab(Tab) end)
        self.Tabs[#self.Tabs + 1] = Tab
        if #self.Tabs == 1 then self:SelectTab(Tab) end
        return Tab
    end

    Lib.Window = Win
    Win.Root = Root
    return Win
end

------------------------------------------------------------------------------------------------
-- Open button (top-left, image, hover/press/click animations)
------------------------------------------------------------------------------------------------
local function BuildOpenButton(onTap)
    local Btn = New("Frame", {
        Name = "OpenButton", Size = UDim2.fromOffset(54, 54), Position = UDim2.fromOffset(14, 64),
        BackgroundColor3 = Theme.Accent, ClipsDescendants = true, Active = true,
    }, Gui)
    New("UICorner", { CornerRadius = UDim.new(0, 14) }, Btn)
    local St = New("UIStroke", { Thickness = 2, Color = Color3.fromRGB(10, 10, 10), ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, Btn)
    local Grad = New("UIGradient", { Rotation = 90 }, Btn)
    OnAccent(function(c)
        Grad.Color = ColorSequence.new(c:Lerp(Color3.new(1, 1, 1), 0.18), c:Lerp(Color3.new(0, 0, 0), 0.35))
    end)
    local Scale = New("UIScale", { Scale = 1 }, Btn)

    local asset = LoadIconAsset()
    local Icon
    if asset then
        Icon = New("ImageLabel", {
            BackgroundTransparency = 1, Image = asset, Size = UDim2.fromOffset(38, 38), AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0.5, 0.5), ImageColor3 = Color3.new(1, 1, 1), ZIndex = 3,
        }, Btn)
    else
        Icon = Label(Btn, {
            Size = UDim2.fromOffset(38, 38), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
            Text = "RV", TextSize = 22, Font = Enum.Font.GothamBlack, TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 3,
        })
    end

    local hovering, pressed = false, false
    local function Rest() Tween(Scale, 0.15, { Scale = hovering and 1.08 or 1 }, Enum.EasingStyle.Back) end

    local function Ripple(x, y)
        local r = New("Frame", {
            BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.6, AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(0, 0), ZIndex = 2,
        }, Btn)
        New("UICorner", { CornerRadius = UDim.new(1, 0) }, r)
        Tween(r, 0.45, { Size = UDim2.fromOffset(120, 120), BackgroundTransparency = 1 })
        task.delay(0.5, function() if r.Parent then r:Destroy() end end)
    end

    Connect(Btn.MouseEnter, function() hovering = true; if not pressed then Rest() end; Tween(St, 0.12, { Color = Color3.new(1, 1, 1) }) end)
    Connect(Btn.MouseLeave, function() hovering = false; if not pressed then Rest() end; Tween(St, 0.12, { Color = Color3.fromRGB(10, 10, 10) }) end)
    Connect(Btn.InputBegan, function(input)
        if IsPress(input) then
            pressed = true
            Tween(Scale, 0.08, { Scale = 0.86 })
            Tween(Icon, 0.08, { Rotation = -12 })
            Ripple(input.Position.X - Btn.AbsolutePosition.X, input.Position.Y - Btn.AbsolutePosition.Y)
        end
    end)
    Connect(UserInputService.InputEnded, function(input)
        if pressed and IsPress(input) then
            pressed = false
            Rest()
            Icon.Rotation = -12
            Tween(Icon, 0.4, { Rotation = 0 }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
        end
    end)
    Draggable(Btn, Btn, 6, onTap)

    -- "menu open" state: bright outline + the icon stays tilted up slightly
    Lib.OnVisible = function(open)
        Tween(Icon, 0.25, { Rotation = open and 8 or 0 }, Enum.EasingStyle.Back)
    end
    return Btn
end

------------------------------------------------------------------------------------------------
-- Targeting
------------------------------------------------------------------------------------------------
local function GetCamera() return Workspace.CurrentCamera end

local function IsEnemy(plr, teamCheck)
    if plr == LocalPlayer then return false end
    if teamCheck and plr.Team ~= nil and LocalPlayer.Team ~= nil and plr.Team == LocalPlayer.Team then return false end
    return true
end

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
rayParams.IgnoreWater = true

local function LocalCollisionGroup()
    local root = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
    if not root then return nil end
    local ok, g = pcall(function() return root.CollisionGroup end)
    if ok and type(g) == "string" and g ~= "Default" then return g end
    return nil
end

-- Clear only if the ray to the part is unobstructed both with the default collision group and with the
-- local character's own group (maps may sit in groups the default ray cannot hit).
local function Obstruction(part, char, camPos, group)
    rayParams.FilterDescendantsInstances = { LocalPlayer.Character, GetCamera() }
    rayParams.CollisionGroup = group or "Default"
    local hit = Workspace:Raycast(camPos, part.Position - camPos, rayParams)
    if hit and not hit.Instance:IsDescendantOf(char) then return hit end
    return nil
end

local function IsVisible(part, char, camPos)
    if Obstruction(part, char, camPos, nil) then return false end
    local g = LocalCollisionGroup()
    if g and Obstruction(part, char, camPos, g) then return false end
    return true
end

local function TorsoOf(char)
    return char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso") or char:FindFirstChild("HumanoidRootPart")
end

local function PickPart(char, mode, cam, origin)
    if mode == "Head" then return char:FindFirstChild("Head") end
    if mode == "Torso" then return TorsoOf(char) end
    if mode == "HumanoidRootPart" then return char:FindFirstChild("HumanoidRootPart") end
    -- "Closest": whichever of head / torso / root is nearest the crosshair
    local best, bestD
    local candidates = { char:FindFirstChild("Head"), TorsoOf(char), char:FindFirstChild("HumanoidRootPart") }
    for i = 1, 3 do
        local p = candidates[i]
        if p then
            local v = cam:WorldToViewportPoint(p.Position)
            local d = Calc.ScreenDistance(v.X, v.Y, origin.X, origin.Y)
            if v.Z > 0 and (not bestD or d < bestD) then best, bestD = p, d end
        end
    end
    return best
end

-- c: { fov (px, nil = unlimited), origin (Vector2), maxDist, wall, team, priority, hitPart }
local function SelectTarget(c)
    local cam = GetCamera()
    if not cam or not LocalPlayer.Character then return nil end
    local camPos = cam.CFrame.Position
    local best, bestScore
    for _, plr in ipairs(Players:GetPlayers()) do
        if IsEnemy(plr, c.team) then
            local char = plr.Character
            local hum = char and char:FindFirstChildOfClass("Humanoid")
            if hum and hum.Health > 0 then
                local part = PickPart(char, c.hitPart, cam, c.origin)
                if part then
                    local v, onScreen = cam:WorldToViewportPoint(part.Position)
                    local world = (part.Position - camPos).Magnitude
                    if v.Z > 0 and world <= c.maxDist then
                        local sd = Calc.ScreenDistance(v.X, v.Y, c.origin.X, c.origin.Y)
                        if (not c.fov) or (onScreen and sd <= c.fov) then
                            if (not c.wall) or IsVisible(part, char, camPos) then
                                local score = sd
                                if c.priority == "Distance" then score = world
                                elseif c.priority == "Health" then score = hum.Health end
                                if not bestScore or score < bestScore then
                                    best, bestScore = { Player = plr, Part = part, Humanoid = hum }, score
                                end
                            end
                        end
                    end
                end
            end
        end
    end
    return best
end

local function AimPointOf(t)
    local part = t.Part
    return part.Position + part.AssemblyLinearVelocity * Options.Prediction.Value
end

local function OriginFor(mode)
    local cam = GetCamera()
    if mode == "Mouse" then return UserInputService:GetMouseLocation() end
    return cam.ViewportSize / 2
end

------------------------------------------------------------------------------------------------
-- Silent aim (metamethod hooks) + diagnostics probe
------------------------------------------------------------------------------------------------
local Silent = { Target = nil, Aim = nil, Allowed = false }
local function SilentReady()
    local t = Silent.Target
    return not State.Unloaded and t ~= nil and Silent.Allowed and Silent.Aim ~= nil and t.Part.Parent ~= nil
end
local function Method(name)
    local m = Options.SilentMethods and Options.SilentMethods.Value
    return m and m[name] == true
end

local Diag = { Counts = {} }
local WATCH = {
    Raycast = true, FindPartOnRay = true, FindPartOnRayWithIgnoreList = true, FindPartOnRayWithWhitelist = true,
    ViewportPointToRay = true, ScreenPointToRay = true, FireServer = true, InvokeServer = true,
}
function Diag.Record(method, self, a1, a2)
    local key = method
    if method == "Raycast" or method == "FindPartOnRay" or method == "FindPartOnRayWithIgnoreList" or method == "FindPartOnRayWithWhitelist" then
        local o, d
        if method == "Raycast" then o, d = a1, a2 elseif typeof(a1) == "Ray" then o, d = a1.Origin, a1.Direction end
        local cam = GetCamera()
        if typeof(o) == "Vector3" and typeof(d) == "Vector3" and cam then
            local len, ang, od = Calc.RayStats(o, d, cam.CFrame.Position, cam.CFrame.LookVector)
            key = string.format("%s [len %d, angle %d deg, origin %d st from cam]", method,
                math.floor(len / 10 + 0.5) * 10, math.floor(ang / 5 + 0.5) * 5, math.floor(od + 0.5))
        end
    end
    if method == "FireServer" or method == "InvokeServer" then
        local ok, name = pcall(function() return self:GetFullName() end)
        key = method .. " " .. (ok and name or "?")
    end
    local caller = "?"
    if getcallingscript then
        local ok, s = pcall(getcallingscript)
        if ok and s then
            local ok2, fn = pcall(function() return s:GetFullName() end)
            if ok2 then caller = fn end
        end
    end
    key = key .. "   <-   " .. caller
    Diag.Counts[key] = (Diag.Counts[key] or 0) + 1
end
function Diag.WallTest()
    local cam = GetCamera()
    if not cam then print("wall test: no camera") return end
    local camPos = cam.CFrame.Position
    local best, bd
    for _, plr in ipairs(Players:GetPlayers()) do
        local char = plr ~= LocalPlayer and plr.Character
        local root = char and char:FindFirstChild("HumanoidRootPart")
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if root and hum and hum.Health > 0 then
            local d = (root.Position - camPos).Magnitude
            if not bd or d < bd then best, bd = { plr = plr, char = char, root = root }, d end
        end
    end
    if not best then print("wall test: no other player with a character") return end
    print("---- wall test vs " .. best.plr.Name .. string.format(" (%.0f studs) ----", bd))
    local g = LocalCollisionGroup()
    for _, group in ipairs({ "Default", g }) do
        local hit = Obstruction(best.root, best.char, camPos, group ~= "Default" and group or nil)
        if hit then
            local i = hit.Instance
            print(string.format("group %-12s BLOCKED by %s  CanCollide=%s Transparency=%.2f CollisionGroup=%s",
                group, i:GetFullName(), tostring(i.CanCollide), i.Transparency, tostring(i.CollisionGroup)))
        else
            print(string.format("group %-12s clear", group))
        end
    end
    print("IsVisible = " .. tostring(IsVisible(best.root, best.char, camPos)) .. "   (local collision group: " .. tostring(g or "Default") .. ")")
end
function Diag.Dump()
    local rows = {}
    for k, n in pairs(Diag.Counts) do rows[#rows + 1] = { k, n } end
    table.sort(rows, function(a, b) return a[2] > b[2] end)
    print("---- Rivals menu probe: calls made by game scripts (not by this script) ----")
    for i = 1, math.min(#rows, 40) do print(string.format("%6d  %s", rows[i][2], rows[i][1])) end
    if #rows == 0 then print("(nothing recorded - enable the probe, then shoot / move for a few seconds)") end
end

local function ShotRay(origin, direction)
    if not Toggles.SilentRayFilter.Value then return true end
    local cam = GetCamera()
    if not cam then return false end
    return Calc.IsShotRay(origin, direction, cam.CFrame.Position, cam.CFrame.LookVector,
        Options.SilentMinLength.Value, Options.SilentMaxOrigin.Value, Options.SilentMaxAngle.Value)
end

local function Redirect(ray, aim)
    local dir = Calc.RedirectDirection(ray.Origin, aim, ray.Direction)
    if not dir then return ray end
    return Ray.new(ray.Origin, dir)
end

local HooksInstalled = { Namecall = false, Index = false }

local function InstallNamecall()
    if HooksInstalled.Namecall or not Cap.Hook then return end
    local old
    old = hookmetamethod(game, "__namecall", newcclosure(function(self, ...)
        local method = getnamecallmethod()
        if State.Unloaded or checkcaller() then return old(self, ...) end

        if Toggles.Diag and Toggles.Diag.Value and WATCH[method] then pcall(Diag.Record, method, self, ...) end

        if SilentReady() then
            local aim = Silent.Aim
            if self == Workspace then
                if method == "Raycast" and Method("Raycast") then
                    local a = table.pack(...)
                    if typeof(a[1]) == "Vector3" and typeof(a[2]) == "Vector3" and ShotRay(a[1], a[2]) then
                        local dir = Calc.RedirectDirection(a[1], aim, a[2])
                        if dir then
                            a[2] = dir
                            return old(self, unpack(a, 1, a.n))
                        end
                    end
                elseif Method("FindPartOnRay") and (method == "FindPartOnRay" or method == "FindPartOnRayWithIgnoreList" or method == "FindPartOnRayWithWhitelist") then
                    local a = table.pack(...)
                    if typeof(a[1]) == "Ray" and ShotRay(a[1].Origin, a[1].Direction) then
                        a[1] = Redirect(a[1], aim)
                        return old(self, unpack(a, 1, a.n))
                    end
                end
            elseif self == GetCamera() and Method("CameraRay") and (method == "ViewportPointToRay" or method == "ScreenPointToRay") then
                local ray = old(self, ...)
                if typeof(ray) == "Ray" then return Redirect(ray, aim) end
                return ray
            end
        end
        return old(self, ...)
    end))
    HooksInstalled.Namecall = true
end

local function InstallIndex()
    if HooksInstalled.Index or not Cap.Hook then return end
    local mouse = LocalPlayer:GetMouse()
    local old
    old = hookmetamethod(game, "__index", newcclosure(function(self, key)
        if self == mouse and (key == "Hit" or key == "Target") and not State.Unloaded and Method("MouseHit")
            and not checkcaller() and SilentReady() then
            if key == "Hit" then return CFrame.new(Silent.Aim) end
            return Silent.Target.Part
        end
        return old(self, key)
    end))
    HooksInstalled.Index = true
end

local function UpdateSilent()
    Silent.Target, Silent.Aim = nil, nil
    if not (Toggles.SilentAim.Value and Options.SilentKey:GetState()) then return end
    local t = SelectTarget({
        fov = Options.SilentFov.Value, origin = OriginFor(Options.FovOrigin.Value), maxDist = Options.MaxDistance.Value,
        wall = Toggles.SilentWall.Value, team = Toggles.TeamCheck.Value, priority = "Crosshair", hitPart = Options.SilentPart.Value,
    })
    if t then
        Silent.Target = t
        Silent.Aim = AimPointOf(t)
        Silent.Allowed = math.random() * 100 <= Options.SilentHitChance.Value
    end
end

------------------------------------------------------------------------------------------------
-- Ragebot (camera snap + auto fire)
------------------------------------------------------------------------------------------------
local Rage = { Target = nil, Holding = false, LastClick = -math.huge }

local function ReleaseFire()
    if Rage.Holding then
        Rage.Holding = false
        if mouse1release then pcall(mouse1release) end
    end
end

local function GameFocused()
    if isrbxactive and not isrbxactive() then return false end
    return UserInputService:GetFocusedTextBox() == nil
end

local function UpdateRagebot()
    local cam = GetCamera()
    local active = cam and Toggles.RageEnabled.Value and Options.RageKey:GetState()
        and not (Lib.Window and Lib.Window.Visible) and GameFocused()
    local target = nil
    if active then
        local fov = Options.RageFov.Value
        target = SelectTarget({
            fov = fov > 0 and fov or nil, origin = OriginFor(Options.FovOrigin.Value), maxDist = Options.MaxDistance.Value,
            wall = Toggles.RageVisible.Value, team = Toggles.TeamCheck.Value,
            priority = Options.RagePriority.Value, hitPart = Options.RagePart.Value,
        })
    end
    Rage.Target = target
    if not target then ReleaseFire() return end

    local aim = AimPointOf(target)
    if Toggles.RageAim.Value and (aim - cam.CFrame.Position).Magnitude > 0.05 then
        cam.CFrame = CFrame.lookAt(cam.CFrame.Position, aim)
    end
    if Toggles.RageAutoFire.Value and Cap.Click then
        if Options.RageFireMode.Value == "Hold" and Cap.Press then
            if not Rage.Holding then Rage.Holding = true; pcall(mouse1press) end
        else
            local now = os.clock()
            if now - Rage.LastClick >= 1 / math.max(Options.RageFireRate.Value, 1) then
                Rage.LastClick = now
                if mouse1click then
                    pcall(mouse1click)
                else
                    pcall(mouse1press)
                    task.delay(0.03, function() pcall(mouse1release) end)
                end
            end
        end
    else
        ReleaseFire()
    end
end

------------------------------------------------------------------------------------------------
-- Anti-aim (yaw/pitch of HumanoidRootPart on Heartbeat, optionally restored before render)
------------------------------------------------------------------------------------------------
local AA = { Applied = false, RealCF = nil, Root = nil, Hum = nil, AutoRotateOrig = nil, Flip = false }

local function AAReset()
    if AA.Hum and AA.AutoRotateOrig ~= nil and AA.Hum.Parent then AA.Hum.AutoRotate = AA.AutoRotateOrig end
    AA.Hum, AA.AutoRotateOrig, AA.Applied, AA.RealCF, AA.Root = nil, nil, false, nil, nil
end

local function AAHeartbeat()
    if State.Unloaded then return end
    local char = LocalPlayer.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    local root = char and char:FindFirstChild("HumanoidRootPart")
    if Toggles.AAEnabled.Value and Options.AAKey:GetState() and hum and root and hum.Health > 0 then
        if AA.Hum ~= hum then
            AAReset()
            AA.Hum, AA.AutoRotateOrig = hum, hum.AutoRotate
        end
        hum.AutoRotate = false
        local cam = GetCamera()
        local camYaw = cam and Calc.YawFromLook(cam.CFrame.LookVector) or 0
        AA.Flip = not AA.Flip
        local yaw = Calc.AntiAimYaw(Options.AAMode.Value, os.clock(), Options.AASpeed.Value, Options.AAJitter.Value, Options.AAOffset.Value, camYaw, AA.Flip)
        AA.RealCF = root.CFrame
        AA.Root = root
        root.CFrame = CFrame.new(root.Position) * CFrame.Angles(0, yaw, 0) * CFrame.Angles(math.rad(Options.AAPitch.Value), 0, 0)
        AA.Applied = true
    elseif AA.Hum then
        AAReset()
    end
end

local function AARestore()
    if AA.Applied and AA.Root and AA.Root.Parent and AA.RealCF and Toggles.AADesync.Value then
        AA.Root.CFrame = CFrame.new(AA.Root.Position) * (AA.RealCF - AA.RealCF.Position)
    end
    AA.Applied = false
end

------------------------------------------------------------------------------------------------
-- Visuals: ESP (Drawing) + chams (Highlight) + FOV circle
------------------------------------------------------------------------------------------------
local ESP = { Objects = {} }
local HighlightFolder = New("Folder", { Name = RandomName() })
HighlightFolder.Parent = ProtectedParent()

local function NewDrawing(class, props)
    local d = Drawing.new(class)
    for k, v in pairs(props) do d[k] = v end
    return d
end

local function ESPCreate(plr)
    if ESP.Objects[plr] then return end
    local o = {}
    if Cap.Drawing then
        o.BoxOutline = NewDrawing("Square", { Thickness = 3, Filled = false, Color = Color3.new(0, 0, 0), Visible = false })
        o.Box = NewDrawing("Square", { Thickness = 1, Filled = false, Visible = false })
        o.Name = NewDrawing("Text", { Size = 13, Center = true, Outline = true, Visible = false })
        o.HealthBack = NewDrawing("Line", { Thickness = 4, Color = Color3.new(0, 0, 0), Visible = false })
        o.Health = NewDrawing("Line", { Thickness = 2, Visible = false })
        o.Tracer = NewDrawing("Line", { Thickness = 1, Visible = false })
    end
    ESP.Objects[plr] = o
end

local function ESPRemove(plr)
    local o = ESP.Objects[plr]
    if not o then return end
    for k, d in pairs(o) do
        if k == "Highlight" then pcall(function() d:Destroy() end) else pcall(function() d:Remove() end) end
    end
    ESP.Objects[plr] = nil
end

local function ESPUpdate()
    local cam = GetCamera()
    if not cam then return end
    local enabled = Toggles.ESPEnabled.Value
    local camPos = cam.CFrame.Position
    local vp = cam.ViewportSize
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer then
            ESPCreate(plr)
            local o = ESP.Objects[plr]
            local char = plr.Character
            local hum = char and char:FindFirstChildOfClass("Humanoid")
            local root = char and char:FindFirstChild("HumanoidRootPart")
            local show = enabled and hum and root and hum.Health > 0 and IsEnemy(plr, Toggles.ESPTeamCheck.Value)
            local dist = show and (root.Position - camPos).Magnitude or 0
            if show and dist > Options.ESPDistance.Value then show = false end

            -- chams
            if show and Toggles.ESPChams.Value then
                if not o.Highlight then
                    o.Highlight = New("Highlight", { DepthMode = Enum.HighlightDepthMode.AlwaysOnTop }, HighlightFolder)
                end
                o.Highlight.Adornee = char
                o.Highlight.FillColor = Options.ChamsFill.Value
                o.Highlight.OutlineColor = Options.ChamsOutline.Value
                o.Highlight.FillTransparency = 0.5
                o.Highlight.Enabled = true
            elseif o.Highlight then
                o.Highlight.Enabled = false
            end

            if Cap.Drawing then
                local drawn = false
                if show then
                    local cf, size = char:GetBoundingBox()
                    local top, onTop = cam:WorldToViewportPoint(cf.Position + Vector3.new(0, size.Y / 2, 0))
                    local bot, onBot = cam:WorldToViewportPoint(cf.Position - Vector3.new(0, size.Y / 2, 0))
                    if top.Z > 0 and bot.Z > 0 then
                        local h = math.abs(bot.Y - top.Y)
                        local w = h * 0.55
                        local x, y = (top.X + bot.X) / 2 - w / 2, math.min(top.Y, bot.Y)
                        local col = Options.ESPColor.Value
                        drawn = true
                        local boxOn = Toggles.ESPBox.Value
                        o.BoxOutline.Visible, o.Box.Visible = boxOn, boxOn
                        o.BoxOutline.Position, o.BoxOutline.Size = Vector2.new(x, y), Vector2.new(w, h)
                        o.Box.Position, o.Box.Size, o.Box.Color = Vector2.new(x, y), Vector2.new(w, h), col

                        local nameOn = Toggles.ESPName.Value or Toggles.ESPDistanceText.Value
                        o.Name.Visible = nameOn
                        if nameOn then
                            local txt = Toggles.ESPName.Value and plr.DisplayName or ""
                            if Toggles.ESPDistanceText.Value then txt = txt .. (txt ~= "" and " " or "") .. "[" .. math.floor(dist) .. "m]" end
                            o.Name.Text, o.Name.Color = txt, col
                            o.Name.Position = Vector2.new(x + w / 2, y - 15)
                        end

                        local hpOn = Toggles.ESPHealth.Value
                        o.HealthBack.Visible, o.Health.Visible = hpOn, hpOn
                        if hpOn then
                            local frac = math.clamp(hum.Health / math.max(hum.MaxHealth, 1), 0, 1)
                            o.HealthBack.From, o.HealthBack.To = Vector2.new(x - 5, y + h), Vector2.new(x - 5, y)
                            o.Health.From, o.Health.To = Vector2.new(x - 5, y + h), Vector2.new(x - 5, y + h - h * frac)
                            o.Health.Color = Color3.fromRGB(255, 60, 60):Lerp(Color3.fromRGB(60, 255, 60), frac)
                        end

                        local trOn = Toggles.ESPTracer.Value
                        o.Tracer.Visible = trOn
                        if trOn then
                            o.Tracer.From, o.Tracer.To, o.Tracer.Color = Vector2.new(vp.X / 2, vp.Y), Vector2.new(x + w / 2, y + h), col
                        end
                    end
                end
                if not drawn then
                    for k, d in pairs(o) do if k ~= "Highlight" then d.Visible = false end end
                end
            end
        end
    end
    for plr, o in pairs(ESP.Objects) do
        if plr.Parent == nil then ESPRemove(plr) end
    end
end

local FovCircle
if Cap.Drawing then
    FovCircle = Drawing.new("Circle")
    FovCircle.NumSides, FovCircle.Thickness, FovCircle.Filled, FovCircle.Visible = 64, 1, false, false
end
local function FovUpdate()
    if not FovCircle then return end
    local on = Toggles.FovCircle.Value and Toggles.SilentAim.Value
    FovCircle.Visible = on
    if on then
        FovCircle.Position = OriginFor(Options.FovOrigin.Value)
        FovCircle.Radius = Options.SilentFov.Value
        FovCircle.Color = Options.FovColor.Value
    end
end

------------------------------------------------------------------------------------------------
-- Menu
------------------------------------------------------------------------------------------------
local Window = Lib:CreateWindow("RIVALS  |  silent aim  /  ragebot  /  anti-aim")
local TabMain = Window:AddTab("Main")
local TabCombat = Window:AddTab("Combat")
local TabVisuals = Window:AddTab("Visuals")
local TabSettings = Window:AddTab("Settings")

-- Main ------------------------------------------------------------------------------------
local Silent_G = TabMain:AddLeftGroupbox("Silent Aim")
Silent_G:AddToggle("SilentAim", { Text = "Enabled", Default = false }):AddKeyPicker("SilentKey", { Default = "None", Mode = "Always" })
Silent_G:AddDropdown("SilentMethods", {
    Text = "Redirect methods", Multi = true,
    Values = { "Raycast", "FindPartOnRay", "MouseHit", "CameraRay" }, Default = { "Raycast", "FindPartOnRay" },
})
Silent_G:AddDropdown("SilentPart", { Text = "Hit part", Values = { "Head", "Torso", "HumanoidRootPart", "Closest" }, Default = "Head" })
Silent_G:AddSlider("SilentFov", { Text = "FOV radius", Default = 150, Min = 10, Max = 800, Rounding = 0, Suffix = "px" })
Silent_G:AddSlider("SilentHitChance", { Text = "Hit chance", Default = 100, Min = 0, Max = 100, Rounding = 0, Suffix = "%" })
Silent_G:AddToggle("SilentWall", { Text = "Visible only (wall check)", Default = true })
Silent_G:AddLabel(Cap.Hook and "Hooks: available" or "Hooks: MISSING in this executor")

local Rage_G = TabMain:AddRightGroupbox("Ragebot")
Rage_G:AddToggle("RageEnabled", { Text = "Enabled", Default = false }):AddKeyPicker("RageKey", { Default = "None", Mode = "Always" })
Rage_G:AddToggle("RageAim", { Text = "Snap camera to target", Default = true })
Rage_G:AddToggle("RageAutoFire", { Text = "Auto fire", Default = true })
Rage_G:AddToggle("RageVisible", { Text = "Visible only (wall check)", Default = true })
Rage_G:AddLabel(Cap.Click and "Input: mouse1press/click available" or "Input: MISSING (no auto fire)")

local AA_G = TabMain:AddRightGroupbox("Anti-Aim")
AA_G:AddToggle("AAEnabled", { Text = "Enabled", Default = false }):AddKeyPicker("AAKey", { Default = "None", Mode = "Always" })
AA_G:AddDropdown("AAMode", { Text = "Yaw mode", Values = { "Spin", "Jitter", "Backwards", "Random" }, Default = "Spin" })
AA_G:AddSlider("AASpeed", { Text = "Spin speed", Default = 720, Min = 30, Max = 2880, Rounding = 0, Suffix = "°/s" })
AA_G:AddSlider("AAJitter", { Text = "Jitter range", Default = 90, Min = 0, Max = 180, Rounding = 0, Suffix = "°" })
AA_G:AddSlider("AAOffset", { Text = "Yaw offset (vs camera)", Default = 180, Min = -180, Max = 180, Rounding = 0, Suffix = "°" })
AA_G:AddSlider("AAPitch", { Text = "Pitch tilt (uncalibrated)", Default = 0, Min = -90, Max = 90, Rounding = 0, Suffix = "°" })
AA_G:AddToggle("AADesync", { Text = "Restore local view before render", Default = true })

-- Combat ----------------------------------------------------------------------------------
local Tgt_G = TabCombat:AddLeftGroupbox("Targeting (shared)")
Tgt_G:AddToggle("TeamCheck", { Text = "Team check", Default = true })
Tgt_G:AddSlider("MaxDistance", { Text = "Max distance", Default = 1000, Min = 50, Max = 3000, Rounding = 0, Suffix = " st" })
Tgt_G:AddSlider("Prediction", { Text = "Velocity prediction (uncalibrated)", Default = 0, Min = 0, Max = 0.3, Rounding = 3, Suffix = " s" })
Tgt_G:AddDropdown("FovOrigin", { Text = "FOV origin", Values = { "Center", "Mouse" }, Default = "Center" })

local RageT_G = TabCombat:AddRightGroupbox("Ragebot targeting")
RageT_G:AddDropdown("RagePriority", { Text = "Priority", Values = { "Crosshair", "Distance", "Health" }, Default = "Crosshair" })
RageT_G:AddDropdown("RagePart", { Text = "Hit part", Values = { "Head", "Torso", "HumanoidRootPart", "Closest" }, Default = "Head" })
RageT_G:AddSlider("RageFov", { Text = "FOV radius (0 = unlimited)", Default = 0, Min = 0, Max = 1000, Rounding = 0, Suffix = "px" })
RageT_G:AddDropdown("RageFireMode", { Text = "Fire mode", Values = { "Hold", "Click" }, Default = "Click" })
RageT_G:AddSlider("RageFireRate", { Text = "Click rate", Default = 10, Min = 1, Max = 30, Rounding = 0, Suffix = "/s" })

local Filter_G = TabCombat:AddRightGroupbox("Silent aim ray filter")
Filter_G:AddToggle("SilentRayFilter", { Text = "Only redirect shot-like rays", Default = true })
Filter_G:AddSlider("SilentMaxAngle", { Text = "Max angle from camera (uncalibrated)", Default = 25, Min = 1, Max = 90, Rounding = 0, Suffix = "°" })
Filter_G:AddSlider("SilentMaxOrigin", { Text = "Max origin distance (uncalibrated)", Default = 15, Min = 1, Max = 60, Rounding = 0, Suffix = " st" })
Filter_G:AddSlider("SilentMinLength", { Text = "Min ray length (uncalibrated)", Default = 30, Min = 1, Max = 500, Rounding = 0, Suffix = " st" })
Filter_G:AddLabel("Stops ground/camera/movement rays being hijacked.")

-- Visuals ---------------------------------------------------------------------------------
local ESP_G = TabVisuals:AddLeftGroupbox("ESP")
ESP_G:AddToggle("ESPEnabled", { Text = "Enabled", Default = false }):AddColorPicker("ESPColor", { Default = Color3.fromRGB(255, 60, 60) })
ESP_G:AddToggle("ESPBox", { Text = "Box", Default = true })
ESP_G:AddToggle("ESPName", { Text = "Name", Default = true })
ESP_G:AddToggle("ESPDistanceText", { Text = "Distance", Default = true })
ESP_G:AddToggle("ESPHealth", { Text = "Health bar", Default = true })
ESP_G:AddToggle("ESPTracer", { Text = "Tracer", Default = false })
ESP_G:AddToggle("ESPTeamCheck", { Text = "Team check", Default = true })
ESP_G:AddSlider("ESPDistance", { Text = "Max distance", Default = 1500, Min = 50, Max = 5000, Rounding = 0, Suffix = " st" })
ESP_G:AddLabel(Cap.Drawing and "Drawing API: available" or "Drawing API: MISSING (chams only)")

local Cham_G = TabVisuals:AddRightGroupbox("Chams")
Cham_G:AddToggle("ESPChams", { Text = "Enabled", Default = false })
Cham_G:AddLabel("Fill"):AddColorPicker("ChamsFill", { Default = Color3.fromRGB(255, 40, 40) })
Cham_G:AddLabel("Outline"):AddColorPicker("ChamsOutline", { Default = Color3.fromRGB(255, 255, 255) })
Cham_G:AddLabel("Roblox renders at most 31 highlights at once.")

local Fov_G = TabVisuals:AddRightGroupbox("Silent aim FOV")
Fov_G:AddToggle("FovCircle", { Text = "Draw FOV circle", Default = true }):AddColorPicker("FovColor", { Default = Color3.fromRGB(255, 60, 60) })

-- Settings --------------------------------------------------------------------------------
local Menu_G = TabSettings:AddLeftGroupbox("Menu")
Menu_G:AddLabel("Menu key"):AddKeyPicker("MenuKey", { Default = "RightShift", Mode = "Toggle" })
Menu_G:AddLabel("Accent"):AddColorPicker("AccentColor", { Default = Theme.Accent })
Menu_G:AddToggle("ShowButton", { Text = "Show open button", Default = true })
Menu_G:AddLabel("Open button is clickable while the cursor is free.")
Menu_G:AddButton("Unload", function() genv.RivalsMenu.Unload() end)

local Diag_G = TabSettings:AddRightGroupbox("Diagnostics (find what Rivals calls)")
Diag_G:AddToggle("Diag", { Text = "Probe game calls", Default = false })
Diag_G:AddLabel("Shoot with the probe on, then dump:")
Diag_G:AddButton("Print results to console", Diag.Dump)
Diag_G:AddButton("Clear results", function() Diag.Counts = {} end)
Diag_G:AddButton("Wall check test (nearest player)", Diag.WallTest)
Diag_G:AddLabel("Lists rays / remotes called by game scripts.")

Options.MenuKey.OnClick = function() Window:SetVisible(not Window.Visible) end
Options.AccentColor:OnChanged(function(c) SetAccent(c) end)
Options.SilentMethods:OnChanged(function(v)
    if v.MouseHit then InstallIndex() end
end)

local OpenButton = BuildOpenButton(function() Window:SetVisible(not Window.Visible) end)
Toggles.ShowButton:OnChanged(function(v) OpenButton.Visible = v end)

------------------------------------------------------------------------------------------------
-- Frame loop, hooks, unload
------------------------------------------------------------------------------------------------
if Cap.Hook then
    InstallNamecall()
    if Method("MouseHit") then InstallIndex() end
end

RunService:BindToRenderStep("RV_Restore", Enum.RenderPriority.First.Value, function() pcall(AARestore) end)
RunService:BindToRenderStep("RV_Update", Enum.RenderPriority.Camera.Value + 1, function()
    if State.Unloaded then return end
    UpdateSilent()
    UpdateRagebot()
    ESPUpdate()
    FovUpdate()
end)
Connect(RunService.Heartbeat, function() pcall(AAHeartbeat) end)
Connect(Players.PlayerRemoving, function(plr) ESPRemove(plr) end)

local function Unload()
    if State.Unloaded then return end
    State.Unloaded = true
    for _, c in ipairs(Connections) do pcall(function() c:Disconnect() end) end
    pcall(function() RunService:UnbindFromRenderStep("RV_Update") end)
    pcall(function() RunService:UnbindFromRenderStep("RV_Restore") end)
    ReleaseFire()
    AAReset()
    for plr in pairs(ESP.Objects) do ESPRemove(plr) end
    if FovCircle then pcall(function() FovCircle:Remove() end) end
    pcall(function() Modal.Modal = false end)
    pcall(function() HighlightFolder:Destroy() end)
    pcall(function() Gui:Destroy() end)
    genv.RivalsMenu = nil
    -- metamethod hooks cannot be removed portably; they stay installed as pass-through (State.Unloaded)
end

genv.RivalsMenu = { Unload = Unload, Calc = Calc, Toggles = Toggles, Options = Options, Diag = Diag, Version = "1.0" }

Lib:Notify("Rivals menu loaded - " .. Options.MenuKey.Value .. " toggles the menu", 5)
if not Cap.Hook then Lib:Notify("Silent aim unavailable: executor lacks hookmetamethod/getnamecallmethod/checkcaller", 8) end
if not Cap.Drawing then Lib:Notify("Drawing API missing: only chams will work", 8) end
if not Cap.Files then Lib:Notify("writefile/getcustomasset missing: button uses text instead of the image", 8) end
