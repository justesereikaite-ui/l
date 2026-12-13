--!nocheck
-- Rivals HvH menu (LinoriaLib). Executor script, client-side.
local Players     = game:GetService("Players")
local RunService  = game:GetService("RunService")
local LocalPlayer = Players.LocalPlayer

-- ===== Config: values exactly as requested =====
local Config = {
    -- Crash guard: every position the script writes is clamped to +-SafeCoord studs.
    -- The requested 9e22 / 2.9e19 / -999877627 values put the character (and camera)
    -- where 32-bit floats fall apart, which freezes/crashes the client.
    -- Uncalibrated cap; jumping millions of studs every frame also makes the client
    -- stream/render far-away areas each frame, which is what freezes it.
    SafeCoord           = 1e5,
    -- Never go below the void kill height (workspace.FallenPartsDestroyHeight):
    -- below it Roblox deletes your character, you die and respawn in a loop.
    KillHeightMargin    = 25,
    VoidY               = -999877627,
    VoidSwayStuds       = -98288278,      -- left/right amplitude
    VoidSwayInterval    = 0.0001,         -- 0.1 ms requested; real rate is capped at one step per Heartbeat
    UnhittablePos       = 92822387363927272727628, -- used for X, Y and Z
    UnhittableCircle    = 29272828272827282772,    -- circle radius
    UnhittableSpin      = 1000,                    -- degrees per second
    OrbitCircle = { Offset = 5, Radius = 5, SpinDegPerSec = 120, Follow = 1029828282828 },
    OrbitRound  = { Height = 5, Radius = 2, SpinDegPerSec = 120, Follow = 29282828288282 },
    TpBehind    = { Offset = 5, Follow = 1028282828 },
    TpUnder     = { Offset = 2, Follow = 9999999999 },
    TpUp        = { Offset = 2, Follow = 9999999999 },
    SilentAim   = { Part = "Head", Size = 240, HideBig = true, Refresh = 0.25 },
    Evacuate    = { Under = 5.60, Sway = 6, Interval = 0.0000000000001, -- sway flip, capped at one per frame
                    Follow = 928282923838282828383838373737737373737373,
                    SwitchEvery = 0.0002 },                              -- 0.2 ms per enemy, capped at one per frame
}

-- ===== Linoria =====
local repo = "https://raw.githubusercontent.com/violin-suzutsuki/LinoriaLib/main/"
-- Linoria only listens for MouseButton1, so taps on phones/tablets never toggle anything.
-- Patch the source so Touch counts as a click before loading it.
local libSrc = game:HttpGet(repo .. "Library.lua")
local MB1   = "Input%.UserInputType == Enum%.UserInputType%.MouseButton1"
local NMB1  = "Input%.UserInputType ~= Enum%.UserInputType%.MouseButton1"
local CLICK = "(Input.UserInputType == Enum.UserInputType.MouseButton1 or Input.UserInputType == Enum.UserInputType.Touch)"
libSrc = libSrc:gsub(NMB1, "not " .. CLICK):gsub(MB1, CLICK)
-- Linoria draws its own mouse cursor with Drawing.new every time the menu opens
-- (on load and on every open/close). On phones there is no mouse, and Delta's
-- Drawing is the suspect for the crash on load / on button press, so give the
-- library a do-nothing Drawing on touch devices.
if game:GetService("UserInputService").TouchEnabled then
    libSrc = [[
local Drawing = { new = function()
    return setmetatable({}, { __index = function() return function() end end, __newindex = function() end })
end }
]] .. libSrc
end
local Library = loadstring(libSrc)()
local ThemeManager = loadstring(game:HttpGet(repo .. "addons/ThemeManager.lua"))()
local SaveManager  = loadstring(game:HttpGet(repo .. "addons/SaveManager.lua"))()
local Toggles, Options = getgenv().Toggles, getgenv().Options
local UIS          = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")

-- ===== Assets (button image + click sound), cached through the executor's file API =====
local ASSET_URL = "https://raw.githubusercontent.com/justesereikaite-ui/l/claude/loving-einstein-q0y96t/rivals/assets/"
local ASSET_DIR = "RivalsHalloween/assets"
local function loadAsset(name)
    if not (writefile and isfile and getcustomasset) then return nil end
    local ok, id = pcall(function()
        if isfolder and not isfolder("RivalsHalloween") then makefolder("RivalsHalloween") end
        if isfolder and not isfolder(ASSET_DIR) then makefolder(ASSET_DIR) end
        local path = ASSET_DIR .. "/" .. name
        if not isfile(path) then writefile(path, game:HttpGet(ASSET_URL .. name)) end
        return getcustomasset(path)
    end)
    return ok and id or nil
end
-- Custom assets are loaded AFTER the menu is built (see bottom), never during
-- startup. On Delta the custom .mp3 through getcustomasset is skipped and a
-- built-in Roblox click is used instead: custom audio assets are the top
-- suspect for the instant crash there (unconfirmed).
local executorName = "unknown"
if identifyexecutor then
    local ok, n = pcall(identifyexecutor)
    if ok and n then executorName = tostring(n) end
end
local isDelta = string.find(string.lower(executorName), "delta", 1, true) ~= nil
local BUILTIN_CLICK = "rbxasset://sounds/electronicpingshort.wav"
local ButtonImage, ClickSound = nil, nil

local sfx = Instance.new("Sound")
sfx.Volume = 0.8
if not isDelta then
    sfx.SoundId = BUILTIN_CLICK
    sfx.Parent = game:GetService("SoundService")
end
-- Delta: pressing any button (= playing this sound) crashed the client, so the
-- click sound is fully off there.
local function playClick()
    if isDelta then return end
    pcall(function() sfx.TimePosition = 0 sfx:Play() end)
end

-- Linoria's window drag only follows the mouse; this one also follows a finger.
function Library:MakeDraggable(inst, cutoff)
    inst.Active = true
    local dragInput, startPos, startInputPos
    inst.InputBegan:Connect(function(input)
        local t = input.UserInputType
        if t ~= Enum.UserInputType.MouseButton1 and t ~= Enum.UserInputType.Touch then return end
        local relY = input.Position.Y - inst.AbsolutePosition.Y
        if relY > (cutoff or 40) + 40 then return end -- +40 tolerates the topbar inset
        dragInput, startPos, startInputPos = input, inst.Position, input.Position
        local c; c = input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End then dragInput = nil c:Disconnect() end
        end)
    end)
    UIS.InputChanged:Connect(function(input)
        if not dragInput then return end
        if input ~= dragInput and input.UserInputType ~= Enum.UserInputType.MouseMovement then return end
        local d = input.Position - startInputPos
        inst.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
    end)
end

-- Halloween palette. Registered as a ThemeManager theme too, otherwise its
-- LoadDefault() replaces it with Linoria's blue "Default" theme.
local Halloween = {
    FontColor = "ffe1c8", MainColor = "160e0a", AccentColor = "ff7518",
    BackgroundColor = "0c0806", OutlineColor = "46230f",
}
Library.FontColor       = Color3.fromHex(Halloween.FontColor)
Library.MainColor       = Color3.fromHex(Halloween.MainColor)
Library.BackgroundColor = Color3.fromHex(Halloween.BackgroundColor)
Library.AccentColor     = Color3.fromHex(Halloween.AccentColor)
Library.OutlineColor    = Color3.fromHex(Halloween.OutlineColor)
Library.AccentColorDark = Library:GetDarkerColor(Library.AccentColor)
Library:UpdateColorsUsingRegistry()
ThemeManager.BuiltInThemes["Halloween"] = { 0, Halloween }
ThemeManager.DefaultTheme = "Halloween"

local Window = Library:CreateWindow({
    Title = "Rivals | Halloween", Center = true, AutoShow = true,
    Size = UDim2.fromOffset(600, 470), TabPadding = 6, MenuFadeTime = 0.2,
})
local Tabs = {
    HvH      = Window:AddTab("HvH"),
    Combat   = Window:AddTab("Combat"),
    Settings = Window:AddTab("Settings"),
}

-- ===== Character helpers =====
local function getRoot(plr)
    local char = plr and plr.Character
    local hum  = char and char:FindFirstChildOfClass("Humanoid")
    local root = char and char:FindFirstChild("HumanoidRootPart")
    if hum and root and hum.Health > 0 then return root, hum end
end

-- Team check. How Rivals stores teams is not known yet, so it tries, in order:
--  1. players you marked as teammates in Settings > Team (always wins);
--  2. Roblox Teams / TeamColor, if the game sets them;
--  3. any attribute whose name contains "team" on the Player or Character
--     (compared against yours);
-- otherwise the player counts as an enemy.
local function teamAttr(inst)
    if not inst then return nil end
    for k, v in pairs(inst:GetAttributes()) do
        if string.find(string.lower(k), "team", 1, true) then return k, v end
    end
end

-- ===== Match HUD reader =====
-- In a match Rivals shows both sides at the top of the screen. Instead of guessing
-- its GUI paths, this scans your PlayerGui at runtime for anything in the top part
-- of the screen that identifies a player: an avatar image whose Image holds their
-- UserId, or a text label with their Name / DisplayName. Players drawn on the same
-- half of the screen as you = your team, the other half = enemies.
local Hud = { ok = false, enemies = {}, mates = {}, t = 0 }

local function guiVisible(g)
    while g and g:IsA("GuiObject") do
        if not g.Visible then return false end
        g = g.Parent
    end
    return not (g and g:IsA("LayerCollector")) or g.Enabled
end

local function scanHud()
    local pg = LocalPlayer:FindFirstChildOfClass("PlayerGui")
    local cam = workspace.CurrentCamera
    Hud.ok = false
    table.clear(Hud.enemies) table.clear(Hud.mates)
    if not (pg and cam) then return end
    local vp = cam.ViewportSize
    local byId, byName = {}, {}
    for _, plr in ipairs(Players:GetPlayers()) do
        byId[tostring(plr.UserId)] = plr
        byName[string.lower(plr.Name)] = plr
        byName[string.lower(plr.DisplayName)] = plr
        byName["@" .. string.lower(plr.Name)] = plr
    end
    local xs = {} -- [Player] = { sum, n }
    local count = 0
    for _, g in ipairs(pg:GetDescendants()) do
        count += 1
        if count > 20000 then break end -- bound the scan
        if g:IsA("GuiObject") then
            local pos, size = g.AbsolutePosition, g.AbsoluteSize
            local cy = pos.Y + size.Y / 2
            if cy >= 0 and cy <= vp.Y * 0.25 and size.X > 0 and size.X < vp.X * 0.3 then
                local plr
                if g:IsA("ImageLabel") or g:IsA("ImageButton") then
                    local id = string.match(g.Image, "[Ii][Dd]=(%d+)")
                    plr = id and byId[id]
                elseif g:IsA("TextLabel") or g:IsA("TextButton") then
                    plr = byName[string.lower(g.ContentText or g.Text)]
                end
                if plr and guiVisible(g) then
                    local e = xs[plr] or { 0, 0 }
                    e[1] += pos.X + size.X / 2
                    e[2] += 1
                    xs[plr] = e
                end
            end
        end
    end
    local me = xs[LocalPlayer]
    if not me then return end
    local mid = vp.X / 2
    local mySide = (me[1] / me[2]) < mid
    for plr, e in pairs(xs) do
        if plr ~= LocalPlayer then
            if ((e[1] / e[2]) < mid) == mySide then Hud.mates[plr] = true else Hud.enemies[plr] = true end
        end
    end
    Hud.ok = next(Hud.enemies) ~= nil
end

local function hudUpdate()
    if os.clock() - Hud.t >= 0.5 then
        Hud.t = os.clock()
        pcall(scanHud)
    end
end

-- Returns enemy?, reason (reason is shown in HvH > Target debug).
local function enemyReason(plr)
    if plr == LocalPlayer then return false, "me" end
    local manual = Options.ManualTeammates and Options.ManualTeammates.Value
    if type(manual) == "table" and manual[plr.Name] then return false, "manual teammate" end
    hudUpdate()
    if Hud.ok then
        if Hud.enemies[plr] then return true, "HUD enemy side" end
        return false, Hud.mates[plr] and "HUD my side" or "not on HUD"
    end
    if LocalPlayer.Team and plr.Team then
        return plr.Team ~= LocalPlayer.Team, "Team " .. plr.Team.Name
    end
    if LocalPlayer.Neutral == false and plr.Neutral == false then
        return plr.TeamColor ~= LocalPlayer.TeamColor, "TeamColor " .. tostring(plr.TeamColor)
    end
    for _, pair in ipairs({ { LocalPlayer, plr }, { LocalPlayer.Character, plr.Character } }) do
        local k, mine = teamAttr(pair[1])
        if k and pair[2] then
            local theirs = pair[2]:GetAttribute(k)
            if theirs ~= nil then return theirs ~= mine, "attr " .. k .. "=" .. tostring(theirs) end
        end
    end
    return true, "no team info"
end

local function isEnemy(plr)
    return (enemyReason(plr))
end

-- ===== Match detection =====
-- Rivals runs many duels in one server. "Opponents" = enemies in YOUR arena:
--  * if your character is parented to something other than workspace, opponents
--    must share that parent (measured at runtime, nothing hardcoded);
--  * and they must be within MatchRadius of where you stood when you turned a mode on.
-- The roster is locked when the first mode turns on, so moving into the void or
-- to another enemy doesn't change who counts as your opponent. It rebuilds
-- automatically when every rostered opponent is dead/gone (next round).
local Roster = {}            -- [Player] = true
local rosterAnchor = nil     -- Vector3

local function matchRadius()
    local v = Options.MatchRadius and tonumber(Options.MatchRadius.Value)
    return (v and v > 0) and v or 400
end

local function rebuildRoster()
    table.clear(Roster)
    local myRoot = getRoot(LocalPlayer)
    local anchor = rosterAnchor or (myRoot and myRoot.Position)
    if not anchor then return end
    local myParent = LocalPlayer.Character and LocalPlayer.Character.Parent
    local sameParentRule = myParent and myParent ~= workspace
    local radius = matchRadius()
    for _, plr in ipairs(Players:GetPlayers()) do
        if isEnemy(plr) then
            local r = getRoot(plr)
            if r and (not sameParentRule or plr.Character.Parent == myParent)
               and (r.Position - anchor).Magnitude <= radius then
                Roster[plr] = true
            end
        end
    end
end

local function opponents()
    local list = {}
    hudUpdate()
    if Hud.ok then
        for plr in pairs(Hud.enemies) do
            local r = plr.Parent == Players and getRoot(plr)
            if r then list[#list + 1] = r end
        end
        table.sort(list, function(a, b) return (a.Parent and a.Parent.Name or "") < (b.Parent and b.Parent.Name or "") end)
        return list
    end
    for plr in pairs(Roster) do
        if plr.Parent == Players and isEnemy(plr) then
            local r = getRoot(plr)
            if r then list[#list + 1] = r end
        else
            Roster[plr] = nil
        end
    end
    if #list == 0 then
        rebuildRoster()
        for plr in pairs(Roster) do
            local r = getRoot(plr)
            if r then list[#list + 1] = r end
        end
    end
    if #list == 0 then
        -- Roster guess (radius / arena folder) found nobody: use every enemy that
        -- passes the team check, any distance.
        for _, plr in ipairs(Players:GetPlayers()) do
            if isEnemy(plr) then
                local r = getRoot(plr)
                if r then list[#list + 1] = r end
            end
        end
    end
    table.sort(list, function(a, b) return (a.Parent and a.Parent.Name or "") < (b.Parent and b.Parent.Name or "") end) -- stable order
    return list
end

-- Orbit/TP: lock onto ONE opponent (closest when picked) and stay on it
-- until it dies or leaves; only then pick the next closest opponent.
local function newLock() return { target = nil } end
local function pickLocked(lock, fromPos)
    local list = opponents()
    if lock.target then
        for _, r in ipairs(list) do if r == lock.target then return r end end
    end
    local best, bestD
    for _, r in ipairs(list) do
        local d = (r.Position - fromPos).Magnitude
        if d == d and (not bestD or d < bestD) then best, bestD = r, d end
    end
    lock.target = best
    return best
end

-- Per-mode target cycling: with several opponents each mode hops to the next one
-- every `every` seconds (capped at once per call/frame).
local function newCycler(every) return { i = 0, t = 0, every = every or 0 } end
local function pickTarget(cyc, dt)
    local list = opponents()
    if #list == 0 then return nil end
    cyc.t += dt
    if cyc.t >= cyc.every then cyc.t, cyc.i = 0, cyc.i + 1 end
    return list[(cyc.i % #list) + 1]
end

-- Move toward goal at `speed` studs/s; huge speeds just snap.
local function finite(x) return x == x and x ~= math.huge and x ~= -math.huge end
local function clampCoord(x)
    local m = Config.SafeCoord
    return math.clamp(x, -m, m)
end
-- Single place that writes the character's CFrame: rejects NaN/inf, clamps coords.
-- raw = true (Void / Unhittable Void): exact requested coordinates, no cap and
-- no kill-height floor; only NaN/inf is still rejected.
local function setRoot(root, cf, raw)
    local p = cf.Position
    if not (finite(p.X) and finite(p.Y) and finite(p.Z)) then return false end
    if raw then
        root.CFrame = cf
        root.AssemblyLinearVelocity  = Vector3.zero
        root.AssemblyAngularVelocity = Vector3.zero
        return true
    end
    local minY = workspace.FallenPartsDestroyHeight + Config.KillHeightMargin
    local y = math.max(clampCoord(p.Y), minY)
    root.CFrame = CFrame.new(clampCoord(p.X), y, clampCoord(p.Z)) * cf.Rotation
    root.AssemblyLinearVelocity  = Vector3.zero
    root.AssemblyAngularVelocity = Vector3.zero
    return true
end

local function moveTo(root, goal, speed, dt)
    local delta = goal.Position - root.Position
    local dist  = delta.Magnitude
    local step  = speed * dt
    local pos   = (dist <= step or dist == 0 or not finite(step)) and goal.Position or root.Position + delta.Unit * step
    setRoot(root, CFrame.new(pos) * goal.Rotation)
end

local BELLY = CFrame.Angles(math.rad(-90), 0, 0) -- face down

-- ===== Mode state (only one movement mode at a time) =====
local ModeToggles = { "VoidToggle", "UnhittableToggle", "OrbitToggle", "TpToggle", "EvacuateToggle" }
local savedCFrame, swayDir = nil, 1

local function setModeState(name, on)
    if on then
        local root = getRoot(LocalPlayer)
        if root and not savedCFrame then
            savedCFrame = root.CFrame
            rosterAnchor = root.Position
            rebuildRoster()
        end
    else
        for _, t in ipairs(ModeToggles) do if Toggles[t] and Toggles[t].Value then return end end
        local root, hum = getRoot(LocalPlayer)
        if hum then hum.PlatformStand = false end
        if root and savedCFrame then
            setRoot(root, savedCFrame)
        end
        savedCFrame, rosterAnchor = nil, nil
        table.clear(Roster)
    end
end

local function notifyMode(label, on)
    Library:Notify(label .. (on and "  ON" or "  OFF"), 1.5)
end

-- ===== UI =====
-- ===== Silent aim (hitbox expander) =====
-- Enemy heads become 240x240x240 hitboxes on YOUR client, so your shots hit the
-- head from almost anywhere. The big part is invisible; a normal-size copy of the
-- head (face + look) is welded on so the enemy still looks normal.
-- Only works if Rivals decides hits on the client; if the server re-checks hits
-- against the real head, shots will not count (unverified).
local Hitboxes = {} -- [BasePart] = { size, transparency, canCollide, massless, visual }

local function restoreHitbox(part)
    local h = Hitboxes[part]
    if not h then return end
    Hitboxes[part] = nil
    if h.visual then h.visual:Destroy() end
    if part.Parent then
        part.Size, part.Transparency = h.size, h.transparency
        part.CanCollide, part.Massless = h.canCollide, h.massless
        for d, t in pairs(h.decals or {}) do if d.Parent then d.Transparency = t end end
    end
end

local function expandHitbox(part)
    if Hitboxes[part] then return end
    local c = Config.SilentAim
    local h = { size = part.Size, transparency = part.Transparency,
                canCollide = part.CanCollide, massless = part.Massless }
    if c.HideBig then
        local ok, visual = pcall(function()
            local v = part:Clone()
            for _, d in ipairs(v:GetChildren()) do
                if not (d:IsA("Decal") or d:IsA("SpecialMesh") or d:IsA("Texture")) then d:Destroy() end
            end
            v.Name = "SilentAimVisual"
            v.Size, v.CanCollide, v.CanQuery, v.CanTouch, v.Massless, v.Anchored = part.Size, false, false, false, true, false
            v.CFrame = part.CFrame
            local w = Instance.new("WeldConstraint")
            w.Part0, w.Part1, w.Parent = v, part, v
            v.Parent = part.Parent
            return v
        end)
        h.visual = ok and visual or nil
        h.decals = {}
        for _, d in ipairs(part:GetChildren()) do
            if d:IsA("Decal") then h.decals[d] = d.Transparency d.Transparency = 1 end
        end
    end
    Hitboxes[part] = h
    part.Massless, part.CanCollide = true, false
    part.Size = Vector3.new(c.Size, c.Size, c.Size)
    if c.HideBig then part.Transparency = 1 end
end

local function restoreAllHitboxes()
    for part in pairs(Hitboxes) do restoreHitbox(part) end
end

local SilentBox = Tabs.Combat:AddLeftGroupbox("Silent aim")
SilentBox:AddToggle("SilentAimToggle", { Text = "Silent aim", Default = false,
    Tooltip = "Enemy heads get a 240-stud invisible hitbox, look normal",
    Callback = function(v) playClick() notifyMode("Silent aim", v) if not v then restoreAllHitboxes() end end })
SilentBox:AddLabel("Part: Head\nHitbox: 240 studs, invisible\nEnemies only, look normal.", true)

task.spawn(function()
    while not Library.Unloaded do
        pcall(function()
            if Toggles.SilentAimToggle.Value then
                local keep = {}
                for _, plr in ipairs(Players:GetPlayers()) do
                    if isEnemy(plr) and getRoot(plr) then
                        local part = plr.Character:FindFirstChild(Config.SilentAim.Part)
                        if part and part:IsA("BasePart") then
                            expandHitbox(part)
                            keep[part] = true
                        end
                    end
                end
                for part in pairs(Hitboxes) do
                    if not keep[part] then restoreHitbox(part) end -- teammate now, dead or gone
                end
            end
        end)
        task.wait(Config.SilentAim.Refresh)
    end
end)

local VoidBox = Tabs.HvH:AddLeftGroupbox("Void")
VoidBox:AddToggle("VoidToggle", { Text = "Void", Default = false,
    Tooltip = "TP to Y -999877627, sways left/right 98288278 studs",
    Callback = function(v) playClick() notifyMode("Void", v) setModeState("VoidToggle", v) end })
VoidBox:AddLabel("TP deep under the map and\nshake left/right nonstop.", true)
VoidBox:AddDivider()
VoidBox:AddToggle("UnhittableToggle", { Text = "Unhittable Void", Default = false,
    Tooltip = "TP to X=Y=Z 9.28e22, spins in giant circles",
    Callback = function(v) playClick() notifyMode("Unhittable Void", v) setModeState("UnhittableToggle", v) end })
VoidBox:AddLabel("TP super far away (x,y,z same)\nand spin in huge circles.", true)
VoidBox:AddDivider()
VoidBox:AddLabel("Several can be on at once:\nthey take turns every frame.\nAll off = back to start spot.", true)

local OrbitBox = Tabs.HvH:AddRightGroupbox("Orbit")
OrbitBox:AddDropdown("OrbitMethod", { Text = "Method", Values = { "Circle", "Round" }, Default = 1, Multi = false,
    Tooltip = "Circle = behind enemy 5 studs, Round = above enemy 5 studs" })
OrbitBox:AddToggle("OrbitToggle", { Text = "Orbit", Default = false,
    Tooltip = "Spins around one match opponent (next one when it dies)",
    Callback = function(v) playClick() notifyMode("Orbit", v) setModeState("OrbitToggle", v) end })
OrbitBox:AddLabel("Circle: 5 studs behind enemy,\nspins around them (120/sec).\nRound: 5 studs above enemy,\nspins 2-stud circles.", true)

local TpBox = Tabs.HvH:AddRightGroupbox("Teleport")
TpBox:AddDropdown("TpMethod", { Text = "Method", Values = { "Behind", "Under", "Up" }, Default = 1, Multi = false,
    Tooltip = "Behind = 5 studs behind back, Under/Up = 2 studs, lying on belly" })
TpBox:AddToggle("TpToggle", { Text = "TP", Default = false,
    Tooltip = "Sticks to one match opponent (next one when it dies)",
    Callback = function(v) playClick() notifyMode("TP", v) setModeState("TpToggle", v) end })
TpBox:AddLabel("Behind: stick 5 studs behind\nenemy's back.\nUnder: 2 studs under, belly.\nUp: 2 studs above, belly.", true)

local DebugBox = Tabs.HvH:AddRightGroupbox("Target debug")
local DebugLabel = DebugBox:AddLabel("...", true)
task.spawn(function()
    while not Library.Unloaded do
        pcall(function()
            local myRoot = getRoot(LocalPlayer)
            local lines = { "HUD: " .. (Hud.ok and "found" or "not found") .. " | executor: " .. executorName }
            local n = 0
            for _, plr in ipairs(Players:GetPlayers()) do
                if plr ~= LocalPlayer then
                    n += 1
                    if n > 12 then lines[#lines + 1] = "..." break end
                    local enemy, why = enemyReason(plr)
                    local r = getRoot(plr)
                    local dist = (r and myRoot) and math.floor((r.Position - myRoot.Position).Magnitude) or nil
                    lines[#lines + 1] = string.format("%s: %s (%s) %s", plr.Name,
                        enemy and "ENEMY" or "team", why,
                        r and (dist and (dist .. " studs") or "alive") or "NO ROOT/DEAD")
                end
            end
            if not myRoot then lines[#lines + 1] = "YOU: no HumanoidRootPart/dead" end
            DebugLabel:SetText(table.concat(lines, "\n"))
        end)
        task.wait(0.5)
    end
end)

local EvacBox = Tabs.HvH:AddLeftGroupbox("Evacuate")
EvacBox:AddToggle("EvacuateToggle", { Text = "Evacuate", Default = false,
    Tooltip = "5.60 studs under your match opponents, jitters 6 studs left/right",
    Callback = function(v) playClick() notifyMode("Evacuate", v) setModeState("EvacuateToggle", v) end })
EvacBox:AddLabel("5.60 studs under your match\nopponents, jitters 6 studs\nleft/right. 2+ opponents:\nhops between them.", true)

local MenuBox = Tabs.Settings:AddLeftGroupbox("Menu")
MenuBox:AddLabel("Menu bind"):AddKeyPicker("MenuKeybind", { Default = "RightShift", NoUI = true, Text = "Menu keybind" })
MenuBox:AddButton("Unload", function() Library:Unload() end)

local TeamBox = Tabs.Settings:AddLeftGroupbox("Team")
TeamBox:AddDropdown("ManualTeammates", { Text = "Teammates (never target)", SpecialType = "Player", Multi = true,
    Tooltip = "Pick your teammates here if the auto team check gets them wrong" })
TeamBox:AddButton("Print team info (F9)", function()
    Hud.t = 0 hudUpdate()
    print("==== Rivals team info ====  HUD detected: " .. tostring(Hud.ok))
    for _, p in ipairs(Players:GetPlayers()) do
        local a = {}
        for k, v in pairs(p:GetAttributes()) do a[#a + 1] = k .. "=" .. tostring(v) end
        local c = {}
        if p.Character then for k, v in pairs(p.Character:GetAttributes()) do c[#c + 1] = k .. "=" .. tostring(v) end end
        print(p.Name, p == LocalPlayer and "(ME)" or "", "enemy=" .. tostring(isEnemy(p)),
            "HUD=" .. (Hud.enemies[p] and "enemy" or Hud.mates[p] and "team" or "-"),
            "Team=" .. tostring(p.Team), "Neutral=" .. tostring(p.Neutral),
            "CharParent=" .. tostring(p.Character and p.Character.Parent and p.Character.Parent:GetFullName()),
            "Attrs{" .. table.concat(a, ", ") .. "}", "CharAttrs{" .. table.concat(c, ", ") .. "}")
    end
    Library:Notify("Team info printed to F9 console", 2)
end)

local MatchBox = Tabs.Settings:AddRightGroupbox("Match")
MatchBox:AddInput("MatchRadius", { Text = "Match radius (studs)", Default = "400", Numeric = true, Finished = true,
    Tooltip = "Enemies farther than this from you are treated as another duel" })
MatchBox:AddButton("Rescan opponents", function()
    local root = getRoot(LocalPlayer)
    if root and not savedCFrame then rosterAnchor = root.Position end
    rebuildRoster()
    if not savedCFrame then rosterAnchor = nil end
end)
local MatchStatus = MatchBox:AddLabel("Opponents: -", true)
task.spawn(function()
    while not Library.Unloaded do
        local names = {}
        hudUpdate()
        if Hud.ok then
            for plr in pairs(Hud.enemies) do names[#names + 1] = plr.Name .. "  [HUD]" end
        elseif next(Roster) == nil and not savedCFrame then
            -- preview who would be targeted right now
            rebuildRoster()
            for plr in pairs(Roster) do names[#names + 1] = plr.Name end
            table.clear(Roster)
        else
            for plr in pairs(Roster) do names[#names + 1] = plr.Name end
        end
        MatchStatus:SetText(#names == 0 and "Opponents: none (not in a match?)"
            or ("Opponents (" .. #names .. "):\n" .. table.concat(names, "\n")))
        task.wait(0.5)
    end
end)
Library.ToggleKeybind = Options.MenuKeybind

ThemeManager:SetLibrary(Library)
SaveManager:SetLibrary(Library)
SaveManager:IgnoreThemeSettings()
SaveManager:SetIgnoreIndexes({ "MenuKeybind" })
ThemeManager:SetFolder("RivalsHalloween")
SaveManager:SetFolder("RivalsHalloween/configs")
SaveManager:BuildConfigSection(Tabs.Settings)
ThemeManager:ApplyToTab(Tabs.Settings)

-- ===== Open button: right side, draggable, image + click sound =====
local gui = Instance.new("ScreenGui")
gui.Name, gui.ResetOnSpawn, gui.IgnoreGuiInset, gui.DisplayOrder = "RivalsMenuButton", false, true, 999
gui.Parent = (gethui and gethui()) or game:GetService("CoreGui")

local BTN = 78
local btn = Instance.new("ImageButton")
btn.Size, btn.AnchorPoint = UDim2.fromOffset(BTN, BTN), Vector2.new(1, 0.5)
btn.Position = UDim2.new(1, -14, 0.5, 0)
btn.BackgroundColor3 = Color3.new(0, 0, 0)
btn.AutoButtonColor = false
btn.ScaleType = Enum.ScaleType.Fit
btn.Image = ""
btn.Parent = gui
Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 18)
local stroke = Instance.new("UIStroke", btn)
stroke.Thickness = 2
stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
local scale = Instance.new("UIScale", btn)

local btnLabel do -- text shown until (or if never) the image loads
    local lbl = Instance.new("TextLabel")
    lbl.Size, lbl.BackgroundTransparency = UDim2.fromScale(1, 1), 1
    lbl.Text, lbl.Font, lbl.TextSize, lbl.TextColor3 = "HvH", Enum.Font.GothamBlack, 20, Color3.new(1, 1, 1)
    lbl.Parent = btn
    btnLabel = lbl
end

local function tween(obj, t, props)
    TweenService:Create(obj, TweenInfo.new(t, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), props):Play()
end
btn.MouseEnter:Connect(function() tween(scale, 0.15, { Scale = 1.08 }) end)
btn.MouseLeave:Connect(function() tween(scale, 0.15, { Scale = 1 }) end)

-- Tap = open/close menu; drag (> 8 px) = move button, no toggle.
local pressInput, pressPos, btnStart, moved
btn.InputBegan:Connect(function(input)
    local t = input.UserInputType
    if t ~= Enum.UserInputType.MouseButton1 and t ~= Enum.UserInputType.Touch then return end
    pressInput, pressPos, btnStart, moved = input, input.Position, btn.Position, false
    tween(scale, 0.08, { Scale = 0.88 })
    local c; c = input.Changed:Connect(function()
        if input.UserInputState ~= Enum.UserInputState.End then return end
        c:Disconnect()
        pressInput = nil
        tween(scale, 0.25, { Scale = 1 })
        if not moved then
            playClick()
            Library:Toggle()
        end
    end)
end)
UIS.InputChanged:Connect(function(input)
    if not pressInput then return end
    if input ~= pressInput and input.UserInputType ~= Enum.UserInputType.MouseMovement then return end
    local d = input.Position - pressPos
    if not moved and d.Magnitude < 8 then return end
    moved = true
    btn.Position = UDim2.new(btnStart.X.Scale, btnStart.X.Offset + d.X, btnStart.Y.Scale, btnStart.Y.Offset + d.Y)
end)

-- Button glows harder while any mode is active.
local function anyModeOn()
    for _, t in ipairs(ModeToggles) do if Toggles[t] and Toggles[t].Value then return true end end
    return false
end

-- Border follows the menu accent color (change it in Settings > Themes) and pulses.
local pulse = RunService.RenderStepped:Connect(function()
    local active = anyModeOn()
    local a = (math.sin(os.clock() * (active and 9 or 3)) + 1) / 2
    stroke.Color = Library.AccentColor
    stroke.Transparency = active and a * 0.3 or 0.15 + a * 0.45
    stroke.Thickness = active and 3 + a * 2 or 2 + a * 1.5
end)

-- ===== Animations =====
local function ease(obj, t, props, style, dir)
    local tw = TweenService:Create(obj, TweenInfo.new(t, style or Enum.EasingStyle.Quint, dir or Enum.EasingDirection.Out), props)
    tw:Play()
    return tw
end

-- Button: spin + ripple ring on every tap.
local function ripple()
    local ring = Instance.new("Frame")
    ring.AnchorPoint, ring.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)
    ring.Size, ring.BackgroundTransparency = UDim2.fromScale(1, 1), 1
    ring.Parent = btn
    Instance.new("UICorner", ring).CornerRadius = UDim.new(1, 0)
    local rs = Instance.new("UIStroke", ring)
    rs.Color, rs.Thickness = Library.AccentColor, 3
    ease(ring, 0.5, { Size = UDim2.fromScale(2, 2) })
    ease(rs, 0.5, { Transparency = 1, Thickness = 0 })
    task.delay(0.55, function() ring:Destroy() end)
end
local spin = 0
local function buttonFx()
    ripple()
    spin += 360
    ease(btn, 0.6, { Rotation = spin }, Enum.EasingStyle.Back)
end

-- Window: pop in with an overshoot, shrink out on close.
local winScale = Instance.new("UIScale", Window.Holder)
local origToggle = Library.Toggle
Library.Toggle = function(self, ...)
    local opening = not Window.Holder.Visible
    buttonFx()
    if opening then
        winScale.Scale = 0.8
        ease(winScale, 0.35, { Scale = 1 }, Enum.EasingStyle.Back)
    else
        ease(winScale, 0.2, { Scale = 0.85 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
    end
    return origToggle(self, ...)
end
winScale.Scale = 0.8
ease(winScale, 0.45, { Scale = 1 }, Enum.EasingStyle.Back) -- intro (menu auto-shows)

-- ===== Main loop =====
-- Each mode sets the character for one frame. With several on, they take turns
-- frame by frame (round-robin), so every active mode runs ~60/N times a second.
local function spinAngle(degPerSec) return os.clock() * math.rad(degPerSec) end

local Modes = {}
Modes.VoidToggle = function(root, hum, dt)
    swayDir = -swayDir
    hum.PlatformStand = false
    local base = savedCFrame and savedCFrame.Position or root.Position
    setRoot(root, CFrame.new(base.X + Config.VoidSwayStuds * swayDir, Config.VoidY, base.Z), true)
end
Modes.UnhittableToggle = function(root, hum, dt)
    hum.PlatformStand = false
    local a = spinAngle(Config.UnhittableSpin)
    local p, r = Config.UnhittablePos, Config.UnhittableCircle
    setRoot(root, CFrame.new(p + math.cos(a) * r, p, p + math.sin(a) * r), true)
end
local orbitLock = newLock()
Modes.OrbitToggle = function(root, hum, dt)
    local target = pickLocked(orbitLock, rosterAnchor or root.Position)
    if not target then return end
    hum.PlatformStand = false
    local tc = target.CFrame
    if Options.OrbitMethod.Value == "Circle" then
        local c = Config.OrbitCircle
        local a = spinAngle(c.SpinDegPerSec)
        local center = (tc * CFrame.new(0, 0, c.Offset)).Position -- 5 studs behind back
        local pos = center + Vector3.new(math.cos(a) * c.Radius, 0, math.sin(a) * c.Radius)
        moveTo(root, CFrame.lookAt(pos, tc.Position), c.Follow, dt)
    else
        local c = Config.OrbitRound
        local a = spinAngle(c.SpinDegPerSec)
        local pos = tc.Position + Vector3.new(math.cos(a) * c.Radius, c.Height, math.sin(a) * c.Radius)
        moveTo(root, CFrame.lookAt(pos, tc.Position), c.Follow, dt)
    end
end
local tpLock = newLock()
Modes.TpToggle = function(root, hum, dt)
    local target = pickLocked(tpLock, rosterAnchor or root.Position)
    if not target then hum.PlatformStand = false return end
    local tc, m = target.CFrame, Options.TpMethod.Value
    if m == "Behind" then
        hum.PlatformStand = false
        moveTo(root, tc * CFrame.new(0, 0, Config.TpBehind.Offset), Config.TpBehind.Follow, dt)
    elseif m == "Under" then
        hum.PlatformStand = true
        moveTo(root, CFrame.new(tc.Position - Vector3.new(0, Config.TpUnder.Offset, 0)) * tc.Rotation * BELLY, Config.TpUnder.Follow, dt)
    else
        hum.PlatformStand = true
        moveTo(root, CFrame.new(tc.Position + Vector3.new(0, Config.TpUp.Offset, 0)) * tc.Rotation * BELLY, Config.TpUp.Follow, dt)
    end
end

local evacDir = 1
local evacCycle = newCycler(Config.Evacuate.SwitchEvery)
Modes.EvacuateToggle = function(root, hum, dt)
    local target = pickTarget(evacCycle, dt)
    if not target then return end
    hum.PlatformStand = false
    evacDir = -evacDir
    local tc, c = target.CFrame, Config.Evacuate
    local pos = tc.Position - Vector3.new(0, c.Under, 0) + tc.RightVector * (c.Sway * evacDir)
    moveTo(root, CFrame.new(pos) * tc.Rotation, c.Follow, dt)
end

-- While Void / Unhittable Void are on, the camera watches a fixed point at your
-- start spot instead of following the character across the map every frame.
local camAnchor = Instance.new("Part")
camAnchor.Anchored, camAnchor.CanCollide, camAnchor.CanQuery, camAnchor.CanTouch = true, false, false, false
camAnchor.Transparency, camAnchor.Size, camAnchor.Name = 1, Vector3.new(1, 1, 1), "RivalsCamAnchor"
local camLocked = false
local function updateCamera(hum)
    local cam = workspace.CurrentCamera
    if not cam then return end
    local voidOn = Toggles.VoidToggle.Value or Toggles.UnhittableToggle.Value
    if voidOn and savedCFrame then
        camAnchor.CFrame = savedCFrame
        if camAnchor.Parent ~= cam then camAnchor.Parent = cam end
        if cam.CameraSubject ~= camAnchor then cam.CameraSubject = camAnchor end
        camLocked = true
    elseif camLocked then
        camLocked = false
        camAnchor.Parent = nil
        if hum then cam.CameraSubject = hum end
    end
end

local turn = 0
local modeErrored = {}
local conn = RunService.Heartbeat:Connect(function(dt)
    local root, hum = getRoot(LocalPlayer)
    if not root then return end
    updateCamera(hum)
    local active = {}
    for _, t in ipairs(ModeToggles) do
        if Toggles[t] and Toggles[t].Value then active[#active + 1] = t end
    end
    if #active == 0 then return end
    turn = turn % #active + 1
    local name = active[turn]
    local ok, err = pcall(Modes[name], root, hum, dt)
    if not ok and not modeErrored[name] then
        modeErrored[name] = true -- report once, don't spam every frame
        warn("[Rivals] " .. name .. " error: " .. tostring(err))
        Library:Notify(name .. " error, see F9", 3)
    end
end)

-- Deferred asset loading: the menu is fully up before any getcustomasset call.
task.delay(1, function()
    if Library.Unloaded then return end
    ButtonImage = loadAsset("button.png")
    if ButtonImage and btn.Parent then
        btn.Image = ButtonImage
        if btnLabel then btnLabel:Destroy() btnLabel = nil end
    end
    if not isDelta then
        ClickSound = loadAsset("click.mp3")
        if ClickSound then sfx.SoundId = ClickSound end
    end
end)

Library:OnUnload(function()
    conn:Disconnect()
    pulse:Disconnect()
    restoreAllHitboxes()
    sfx:Destroy()
    for _, t in ipairs(ModeToggles) do if Toggles[t] then Toggles[t].Value = false end end
    setModeState(nil, false)
    gui:Destroy()
    local _, hum = getRoot(LocalPlayer)
    if camLocked and hum and workspace.CurrentCamera then workspace.CurrentCamera.CameraSubject = hum end
    camAnchor:Destroy()
    Library.Unloaded = true
end)
