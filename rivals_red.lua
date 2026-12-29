-- Rivals menu on LinoriaLib (mobile fork, pinned commit).
-- Tabs: Main (silent aim, trigger bot), HvH (anti-aim), Visuals (skin changer, hands), Settings.

local SCRIPT_URL = "https://raw.githubusercontent.com/justesereikaite-ui/l/main/rivals_red.lua"
local LINORIA = "https://raw.githubusercontent.com/mstudio45/LinoriaLib/a990198f968861412ce79519018ebfa438ea801e/"
local FOLDER = "RivalsRed"
local SKIN_FILE = FOLDER .. "/skins.json"
local REPORT_FILE = FOLDER .. "/report.txt"

-- Every game-dependent name lives here.
-- Provenance: recalled, NOT measured on a current build. Each one is checked at runtime; a feature whose
-- names do not resolve stays off and Settings > Game status says which one failed.
-- nil = unknown (not "zero"): use Settings > Write module report to find the real name.
local GameNames = {
    FighterController = { "PlayerScripts", "Controllers", "FighterController" },
    ClientItem        = { "PlayerScripts", "Modules", "ClientReplicatedClasses", "ClientFighter", "ClientItem" },
    Utility           = { "ReplicatedStorage", "Modules", "Utility" },
    CosmeticLibrary   = { "ReplicatedStorage", "Modules", "CosmeticLibrary" },
    ItemLibrary       = { "ReplicatedStorage", "Modules", "ItemLibrary" },
    EnumLibrary       = { "ReplicatedStorage", "Modules", "EnumLibrary" },

    GetFighter      = "GetFighter",        -- FighterController:GetFighter(player)
    LocalFighter    = "LocalFighter",      -- FighterController.LocalFighter
    FighterEntity   = "Entity",            -- fighter.Entity.Model
    EntityModel     = "Model",
    EquippedItem    = "EquippedItem",      -- fighter.EquippedItem
    Raycast         = "Raycast",           -- Utility:Raycast(origin, target or direction, ...)
    CreateViewModel = "_CreateViewModel",  -- ClientItem:_CreateViewModel(viewModelData)
    ItemOwner       = "ClientFighter",     -- item.ClientFighter.Player
    TeamAttribute   = "TeamID",            -- attribute on Player

    -- Methods on the equipped item that start and stop firing. nil = look for a Start*/Stop* Shoot or Fire pair on the
    -- item at runtime; Settings > Game status shows which pair is used, or that none was found (then the mouse is clicked).
    ItemFireStart   = nil,
    ItemFireStop    = nil,

    HeadParts = { "HitboxHead", "Head" },
    BodyParts = { "HitboxBody", "UpperTorso", "Torso", "HumanoidRootPart" },
    FirstPersonRoot = { "ViewModels", "FirstPerson" }, -- under Workspace; CurrentCamera is the fallback
}

if not game:IsLoaded() then game.Loaded:Wait() end
local Players      = game:GetService("Players")
while not Players.LocalPlayer do task.wait() end
local RunService   = game:GetService("RunService")
local UIS          = game:GetService("UserInputService")
local Http         = game:GetService("HttpService")
local CoreGui      = game:GetService("CoreGui")
local LP           = Players.LocalPlayer

---------------------------------------------------------------- boot screen: progress, or the error that stopped the script
local bootGui = Instance.new("ScreenGui")
bootGui.Name, bootGui.ResetOnSpawn, bootGui.DisplayOrder = "RivalsRedBoot", false, 2000
if not pcall(function() bootGui.Parent = gethui and gethui() or CoreGui end) or not bootGui.Parent then
    bootGui.Parent = LP:WaitForChild("PlayerGui")
end
local bootLabel = Instance.new("TextButton")
bootLabel.AnchorPoint, bootLabel.Position = Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, 60)
bootLabel.Size, bootLabel.AutomaticSize = UDim2.fromOffset(340, 34), Enum.AutomaticSize.Y
bootLabel.BackgroundColor3, bootLabel.TextColor3 = Color3.fromRGB(18, 13, 14), Color3.fromRGB(255, 255, 255)
bootLabel.BorderColor3, bootLabel.TextWrapped, bootLabel.TextSize = Color3.fromRGB(220, 30, 45), true, 14
bootLabel.Parent = bootGui
local bootStep = ""
local function boot(step)
    bootStep = step
    bootLabel.Text = "Rivals Red: " .. step .. "..."
end
boot("starting")

-- everything below runs through xpcall at the end of the file
local function main()
local env = getgenv and getgenv() or _G
if type(env.RivalsRedUnload) == "function" then pcall(env.RivalsRedUnload) end

local queueTeleport = queue_on_teleport or (syn and syn.queue_on_teleport) or (fluxus and fluxus.queue_on_teleport)

local running = true
local connections = {}
local function keep(c) table.insert(connections, c); return c end

---------------------------------------------------------------- pure helpers (no game access)
local Pure = {}

-- Which form does a raycast's second vector have, and what should replace it to hit targetPos?
-- Returns nil when the ray does not start at the camera or does not follow the view direction (not a shot).
function Pure.redirect(origin, second, targetPos, cameraPos, look, maxOffset, minAlign)
    if (origin - cameraPos).Magnitude > maxOffset then return nil end
    local asPoint = second - origin
    local pointScore = asPoint.Magnitude > 1e-3 and asPoint.Unit:Dot(look) or -1
    local dirScore = second.Magnitude > 1e-3 and second.Unit:Dot(look) or -1
    if math.max(pointScore, dirScore) < minAlign then return nil end
    if (targetPos - origin).Magnitude < 1e-3 then return nil end
    if pointScore > dirScore then return targetPos end
    return (targetPos - origin).Unit * second.Magnitude
end

local HAND_WORDS = { arm = true, arms = true, hand = true, hands = true, glove = true, gloves = true,
    sleeve = true, sleeves = true, viewmodelarms = true }
function Pure.isHandName(name)
    local s = name:lower():gsub("[%s_%-%d%.]", "")
    s = s:gsub("^left", ""):gsub("^right", ""):gsub("left$", ""):gsub("right$", "")
    s = s:gsub("^upper", ""):gsub("^lower", "")
    return HAND_WORDS[s] == true
end

-- Trigger state machine. s = {held, since, nextAt}; returns "press", "release" or nil.
function Pure.triggerStep(s, now, onTarget, mode, delay, interval)
    if s.held then
        if not onTarget or (mode == "Tap" and now - s.pressedAt >= 0.03) then
            s.held = false
            s.nextAt = now + interval
            if not onTarget then s.since = nil end
            return "release"
        end
        return nil
    end
    if not onTarget then s.since = nil; return nil end
    s.since = s.since or now
    if now - s.since >= delay and now >= (s.nextAt or 0) then
        s.held, s.pressedAt = true, now
        return "press"
    end
    return nil
end

function Pure.antiAimYaw(mode, cameraYaw, now, speed)
    if mode == "Spin" then return (now * speed * 360) % 360 end
    if mode == "Jitter" then return (cameraYaw + (math.floor(now * speed * 4) % 2 == 0 and 110 or -110)) % 360 end
    return (cameraYaw + 180) % 360
end

-- Groups skins by weapon. The field that links a skin to its weapon is found by checking whose value is an item name.
function Pure.groupSkins(cosmetics, items)
    local byWeapon, weapons = {}, {}
    for name, data in pairs(cosmetics) do
        if type(name) == "string" and type(data) == "table" and data.Type == "Skin" then
            local weapon = type(data.ItemName) == "string" and items[data.ItemName] and data.ItemName or nil
            if not weapon then
                for key, value in pairs(data) do
                    if key ~= "Name" and key ~= "Type" and type(value) == "string" and items[value] then
                        weapon = value
                        break
                    end
                end
            end
            if weapon then
                if not byWeapon[weapon] then
                    byWeapon[weapon] = {}
                    table.insert(weapons, weapon)
                end
                table.insert(byWeapon[weapon], name)
            end
        end
    end
    table.sort(weapons)
    for _, list in pairs(byWeapon) do table.sort(list) end
    return byWeapon, weapons
end

---------------------------------------------------------------- game modules
local Game = {}
local Status = {}

local function findPath(path, timeout)
    local node = path[1] == "PlayerScripts" and LP:WaitForChild("PlayerScripts", timeout)
        or game:GetService("ReplicatedStorage")
    for i = 2, #path do
        if not node then return nil, path[i - 1] end
        node = node:FindFirstChild(path[i]) or node:WaitForChild(path[i], timeout)
    end
    if not node then return nil, path[#path] end
    return node
end

local function loadModule(key)
    local inst, missing = findPath(GameNames[key], 5)
    if not inst then Status[key] = "missing: " .. tostring(missing); return end
    local done, ok, result = false, nil, nil
    task.spawn(function()
        ok, result = pcall(require, inst)
        done = true
    end)
    local deadline = os.clock() + 8
    while not done and os.clock() < deadline do task.wait() end
    if not done then Status[key] = "require timed out"; return end
    if not ok then Status[key] = "require failed: " .. tostring(result); return end
    if type(result) ~= "table" then Status[key] = "not a table"; return end
    Game[key] = result
    Status[key] = "ok"
end

-- rawset replacement of a module function, with restore
local swaps = {}
local function swap(tbl, key, make)
    local original = tbl[key]
    if type(original) ~= "function" then return nil end
    local previous = rawget(tbl, key)
    local replacement = make(original)
    local function write(value)
        local locked = table.isfrozen(tbl)
        if locked then
            if not setreadonly then return false end
            setreadonly(tbl, false)
        end
        rawset(tbl, key, value)
        if locked then setreadonly(tbl, true) end
        return true
    end
    if not write(replacement) then return nil end
    local function restore()
        if rawget(tbl, key) == replacement then write(previous) end
        swaps[restore] = nil
    end
    swaps[restore] = true
    return restore
end

local function getFighter(player)
    local controller = Game.FighterController
    if not controller then return nil end
    if player == LP and type(controller[GameNames.LocalFighter]) == "table" then
        return controller[GameNames.LocalFighter]
    end
    if type(controller[GameNames.GetFighter]) ~= "function" then return nil end
    local ok, fighter = pcall(controller[GameNames.GetFighter], controller, player)
    return ok and type(fighter) == "table" and fighter or nil
end

-- some game objects raise on unknown keys
local function field(object, key)
    if type(object) ~= "table" then return nil end
    local ok, value = pcall(function() return object[key] end)
    return ok and value or nil
end

local function fighterPlayer(fighter)
    local player = field(fighter, "Player")
    return typeof(player) == "Instance" and player:IsA("Player") and player or nil
end

-- the model a fighter controls: entity model first, then any humanoid model it holds, then its player's character
local function fighterModel(fighter)
    local entity = field(fighter, GameNames.FighterEntity)
    local model = field(entity, GameNames.EntityModel)
    if typeof(model) == "Instance" and model:IsA("Model") and model.Parent then return model end
    for _, source in ipairs({ entity or false, fighter }) do
        if type(source) == "table" then
            for _, value in pairs(source) do
                if typeof(value) == "Instance" and value:IsA("Model") and value.Parent
                    and value:FindFirstChildOfClass("Humanoid") then
                    return value
                end
            end
        end
    end
    local player = fighterPlayer(fighter)
    return player and player.Character
end

-- every fighter FighterController knows: one per player, plus the ones in its own lists (bots have no player)
-- returns a list of { fighter, player or nil }
local function allFighters()
    local controller, list, seen = Game.FighterController, {}, {}
    if not controller then return list end
    local function add(fighter, player)
        if fighter and not seen[fighter] then
            seen[fighter] = true
            table.insert(list, { fighter = fighter, player = player })
        end
    end
    for _, player in ipairs(Players:GetPlayers()) do add(getFighter(player), player) end
    for _, container in pairs(controller) do
        if type(container) == "table" and not seen[container] then
            for _, entry in pairs(container) do
                if type(entry) ~= "table" or not (field(entry, GameNames.FighterEntity) or fighterPlayer(entry)) then break end
                add(entry, fighterPlayer(entry))
            end
        end
    end
    return list
end

local function characterOf(player)
    local fighter = getFighter(player)
    return fighter and fighterModel(fighter) or player.Character
end

local function isTeammate(player)
    local mine, theirs = LP:GetAttribute(GameNames.TeamAttribute), player:GetAttribute(GameNames.TeamAttribute)
    if mine ~= nil and theirs ~= nil then return mine == theirs end
    return LP.Team ~= nil and LP.Team == player.Team
end

---------------------------------------------------------------- UI
local function download(file)
    local url = LINORIA .. file
    local ok, body = pcall(function() return game:HttpGet(url) end)
    local send = request or http_request or (syn and syn.request) or (http and http.request)
    if not (ok and type(body) == "string" and #body > 0) and send then
        local response = send({ Url = url, Method = "GET" })
        ok, body = response.StatusCode == 200, response.Body
    end
    if not ok or type(body) ~= "string" or #body == 0 then error("could not download " .. file .. ": " .. tostring(body), 0) end
    local chunk, problem = loadstring(body)
    if not chunk then error("could not load " .. file .. ": " .. tostring(problem), 0) end
    return chunk()
end

boot("downloading Linoria")
local Library = download("Library.lua")
-- themes and configs need the executor's file functions; the menu works without them
local addonsOk, ThemeManager, SaveManager = pcall(function()
    return download("addons/ThemeManager.lua"), download("addons/SaveManager.lua")
end)
local addonError = not addonsOk and tostring(ThemeManager) or nil
boot("building the menu")
local Toggles, Options = Library.Toggles, Library.Options

local RED = { FontColor = "ffffff", MainColor = "1c1416", AccentColor = "dc1e2d", BackgroundColor = "120d0e", OutlineColor = "46181e" }
for field, hex in pairs(RED) do Library[field] = Color3.fromHex(hex) end
Library.AccentColorDark = Library:GetDarkerColor(Library.AccentColor)

-- no Size: Linoria's own default is kept, and Resizable is off so it never changes
local Window = Library:CreateWindow({ Title = "Rivals Red", Center = true, AutoShow = true, Resizable = false,
    TabPadding = 8, MenuFadeTime = 0.2, NotifySide = "Right" })
local Tabs = { Main = Window:AddTab("Main"), HvH = Window:AddTab("HvH"), Visuals = Window:AddTab("Visuals"),
    Settings = Window:AddTab("Settings") }

local MATERIALS = { "Default", "ForceField", "Neon", "Glass", "SmoothPlastic", "Metal", "DiamondPlate", "Foil", "Ice", "Marble", "Wood" }

local Aim = Tabs.Main:AddLeftGroupbox("Silent Aim")
Aim:AddToggle("SilentAim", { Text = "Silent Aim", Default = false })
Aim:AddDropdown("SilentPart", { Text = "Hit part", Values = { "Closest", "Head", "Body" }, Default = "Closest" })
Aim:AddSlider("SilentFov", { Text = "FOV", Default = 120, Min = 10, Max = 600, Rounding = 0, Suffix = "px" })
Aim:AddSlider("SilentChance", { Text = "Hit chance", Default = 100, Min = 0, Max = 100, Rounding = 0, Suffix = "%" })
Aim:AddToggle("ShowFov", { Text = "Show FOV circle", Default = false })
    :AddColorPicker("FovColor", { Default = Color3.fromRGB(220, 30, 45), Title = "FOV circle" })

local Trig = Tabs.Main:AddRightGroupbox("Trigger Bot")
Trig:AddToggle("TriggerBot", { Text = "Trigger Bot", Default = false })
Trig:AddDropdown("TriggerMode", { Text = "Fire mode", Values = { "Tap", "Hold" }, Default = "Tap" })
Trig:AddSlider("TriggerDelay", { Text = "Delay", Default = 0, Min = 0, Max = 300, Rounding = 0, Suffix = "ms" })
Trig:AddSlider("TriggerInterval", { Text = "Between taps", Default = 50, Min = 0, Max = 500, Rounding = 0, Suffix = "ms" })
Trig:AddLabel("Body in crosshair = body shot, head in crosshair = headshot. Paused while the menu is open.", true)

local Checks = Tabs.Main:AddRightGroupbox("Targeting")
Checks:AddToggle("TeamCheck", { Text = "Ignore teammates", Default = true })
Checks:AddToggle("WallCheck", { Text = "Visible only", Default = true })
Checks:AddToggle("TargetDummies", { Text = "Target training dummies", Default = true })
Checks:AddSlider("MaxDistance", { Text = "Max distance", Default = 1000, Min = 50, Max = 3000, Rounding = 0, Suffix = " studs" })

local HvH = Tabs.HvH:AddLeftGroupbox("Anti-Aim")
HvH:AddToggle("AntiAim", { Text = "Anti-Aim", Default = false })
HvH:AddDropdown("AntiAimMode", { Text = "Yaw", Values = { "Spin", "Backwards", "Jitter" }, Default = "Spin" })
HvH:AddSlider("AntiAimSpeed", { Text = "Speed", Default = 3, Min = 0.5, Max = 15, Rounding = 1 })

local SkinBox = Tabs.Visuals:AddLeftGroupbox("Skin Changer")
SkinBox:AddToggle("SkinChanger", { Text = "Skin Changer (unlock all)", Default = false })
local skinLabel = SkinBox:AddLabel("Loading skins...", true)

local Custom = Tabs.Visuals:AddLeftGroupbox("Skin Customize")
local openSkinPanel
Custom:AddButton({ Text = "Open Panel", Func = function() openSkinPanel() end })
Custom:AddDropdown("GunMaterial", { Text = "Gun material", Values = MATERIALS, Default = "Default" })
Custom:AddToggle("GunColorOn", { Text = "Gun color", Default = false })
    :AddColorPicker("GunColor", { Default = Color3.fromRGB(220, 30, 45), Title = "Gun color" })

local HandBox = Tabs.Visuals:AddRightGroupbox("Hands")
HandBox:AddToggle("Hands", { Text = "Hands", Default = false })
HandBox:AddSlider("HandTransparency", { Text = "Transparency", Default = 0, Min = 0, Max = 100, Rounding = 0, Suffix = "%" })
HandBox:AddDropdown("HandMaterial", { Text = "Type", Values = MATERIALS, Default = "ForceField" })
HandBox:AddToggle("HandColorOn", { Text = "Hands color", Default = true })
    :AddColorPicker("HandColor", { Default = Color3.fromRGB(220, 30, 45), Title = "Hands color" })

local function on(id) return Toggles[id].Value end
local function opt(id) return Options[id].Value end

---------------------------------------------------------------- targeting
local function firstPersonRoot()
    local node = workspace
    for _, name in ipairs(GameNames.FirstPersonRoot) do
        node = node:FindFirstChild(name)
        if not node then return workspace.CurrentCamera end
    end
    return node
end

local function firstPart(model, names)
    for _, name in ipairs(names) do
        local part = model:FindFirstChild(name)
        if part and part:IsA("BasePart") then return part end
    end
    return nil
end

local function isAlive(model)
    local humanoid = model:FindFirstChildOfClass("Humanoid")
    return humanoid ~= nil and humanoid.Health > 0
end

local dummies, dummiesAt = {}, -math.huge
local function trainingDummies()
    if os.clock() - dummiesAt > 2 then
        dummiesAt = os.clock()
        table.clear(dummies)
        for _, inst in ipairs(workspace:GetDescendants()) do
            if inst:IsA("Humanoid") and inst.Parent and inst.Parent:IsA("Model")
                and not Players:GetPlayerFromCharacter(inst.Parent) then
                table.insert(dummies, inst.Parent)
            end
        end
    end
    return dummies
end

-- targets of silent aim and trigger bot, taken from FighterController; dummies are plain models without a fighter
local function enemyModels()
    local list, known = {}, {}
    local me = getFighter(LP)
    if not me then return list end
    for _, entry in ipairs(allFighters()) do
        local fighter, player = entry.fighter, entry.player
        local model = fighterModel(fighter) or (player and player.Character)
        if model and not known[model] then
            known[model] = true
            if fighter ~= me and player ~= LP and isAlive(model)
                and not (player and on("TeamCheck") and isTeammate(player)) then
                table.insert(list, model)
            end
        end
    end
    if on("TargetDummies") then
        local viewRoot = firstPersonRoot()
        for _, model in ipairs(trainingDummies()) do
            if not known[model] and model:IsDescendantOf(workspace)
                and not model:IsDescendantOf(viewRoot) and isAlive(model) then
                table.insert(list, model)
            end
        end
    end
    return list
end

-- camera ray that ignores own character, view models, accessories and invisible non-solid parts
local function castFromCamera(direction)
    local camera = workspace.CurrentCamera
    local ignore = { camera, firstPersonRoot() }
    if LP.Character then table.insert(ignore, LP.Character) end
    local own = characterOf(LP)
    if own and own ~= LP.Character then table.insert(ignore, own) end
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    for _ = 1, 6 do
        params.FilterDescendantsInstances = ignore
        local hit = workspace:Raycast(camera.CFrame.Position, direction, params)
        if not hit then return nil end
        local inst = hit.Instance
        local isHitbox = inst.Name:lower():find("hitbox", 1, true) ~= nil
        local skip = inst:FindFirstAncestorOfClass("Accessory") ~= nil
            or (inst.Transparency >= 0.95 and not inst.CanCollide and not isHitbox
                and not (inst.Parent and inst.Parent:FindFirstChildOfClass("Humanoid")))
        if not skip then return inst end
        table.insert(ignore, inst)
    end
    return nil
end

local function isVisible(part, model)
    local origin = workspace.CurrentCamera.CFrame.Position
    local inst = castFromCamera(part.Position - origin)
    return inst == nil or inst:IsDescendantOf(model)
end

local aimTarget      -- { part, model } chosen this frame by silent aim
local triggerPart    -- part under the crosshair while the trigger bot is firing

local function screenDistance(camera, part, center)
    local point = camera:WorldToViewportPoint(part.Position)
    if point.Z <= 0 then return math.huge end
    return (Vector2.new(point.X, point.Y) - center).Magnitude
end

local function pickTarget(models)
    local camera = workspace.CurrentCamera
    local center, origin = camera.ViewportSize / 2, camera.CFrame.Position
    local mode, candidates = opt("SilentPart"), {}
    for _, model in ipairs(models) do
        local head, body = firstPart(model, GameNames.HeadParts), firstPart(model, GameNames.BodyParts)
        local parts = mode == "Head" and { head } or mode == "Body" and { body } or { head or body, body }
        for _, part in pairs(parts) do
            local distance = screenDistance(camera, part, center)
            if distance <= opt("SilentFov") and (part.Position - origin).Magnitude <= opt("MaxDistance") then
                table.insert(candidates, { part = part, model = model, distance = distance })
            end
        end
    end
    table.sort(candidates, function(a, b) return a.distance < b.distance end)
    for _, candidate in ipairs(candidates) do
        if not on("WallCheck") or isVisible(candidate.part, candidate.model) then return candidate end
    end
    return nil
end

---------------------------------------------------------------- silent aim (rawset on Utility.Raycast)
local MAX_ORIGIN_OFFSET = 12  -- studs between the camera and a shot's origin
local MIN_ALIGNMENT = 0.94    -- cosine; about 20 degrees, leaves room for weapon spread
local restoreRaycast

local function redirectArguments(args)
    local part = triggerPart
    if not part then
        if not aimTarget or not isAlive(aimTarget.model) then return end
        if math.random(1, 100) > opt("SilentChance") then return end
        part = aimTarget.part
    end
    if not part.Parent then return end
    for i = 1, args.n - 1 do
        if typeof(args[i]) == "Vector3" then
            if typeof(args[i + 1]) ~= "Vector3" then return end
            local view = workspace.CurrentCamera.CFrame
            local replaced = Pure.redirect(args[i], args[i + 1], part.Position, view.Position, view.LookVector,
                MAX_ORIGIN_OFFSET, MIN_ALIGNMENT)
            if replaced then args[i + 1] = replaced end
            return
        end
    end
end

local function applySilentAim()
    if on("SilentAim") then
        if not Game.FighterController then
            Status.SilentAim = "off: FighterController not loaded"
            return
        end
        if restoreRaycast or not Game.Utility then return end
        restoreRaycast = swap(Game.Utility, GameNames.Raycast, function(original)
            return function(...)
                local args = table.pack(...)
                pcall(redirectArguments, args)
                return original(table.unpack(args, 1, args.n))
            end
        end)
        Status.SilentAim = restoreRaycast and "ok" or "Utility." .. GameNames.Raycast .. " missing or read-only"
        if not restoreRaycast then Library:Notify("Silent aim: " .. Status.SilentAim, 6) end
    elseif restoreRaycast then
        restoreRaycast()
        restoreRaycast = nil
    end
end

---------------------------------------------------------------- trigger bot
local triggerState = { held = false }
local pressed -- { item, stop } while a fighter item is firing

local function sendMouse(down)
    if down and mouse1press then return mouse1press() end
    if not down and mouse1release then return mouse1release() end
    local center = workspace.CurrentCamera.ViewportSize / 2
    game:GetService("VirtualInputManager"):SendMouseButtonEvent(center.X, center.Y, 0, down, game, 0)
end

-- fire methods of the item the local fighter holds
local function fireMethods(item)
    if type(item) ~= "table" then return nil end
    local start, stop = GameNames.ItemFireStart, GameNames.ItemFireStop
    if start and stop then
        if type(field(item, start)) == "function" and type(field(item, stop)) == "function" then return start, stop end
        return nil
    end
    for _, verb in ipairs({ "Shooting", "Shoot", "Firing", "Fire" }) do
        for _, ending in ipairs({ "Stop", "Finish", "End" }) do
            if type(field(item, "Start" .. verb)) == "function" and type(field(item, ending .. verb)) == "function" then
                return "Start" .. verb, ending .. verb
            end
        end
    end
    return nil
end

local function setFire(down)
    if down then
        local item = field(getFighter(LP), GameNames.EquippedItem)
        local start, stop = fireMethods(item)
        if start then
            local ok, problem = pcall(item[start], item)
            if ok then
                pressed = { item = item, stop = stop }
                Status.Fire = "FighterController item:" .. start .. "()"
                return
            end
            Status.Fire = "item:" .. start .. "() failed, clicking instead: " .. tostring(problem)
        else
            Status.Fire = item and "no fire method on the equipped item, clicking instead"
                or "LocalFighter." .. GameNames.EquippedItem .. " not found, clicking instead"
        end
        sendMouse(true)
    elseif pressed then
        local held = pressed
        pressed = nil
        held.item[held.stop](held.item)
    else
        sendMouse(false)
    end
end

local skinPanelOpen = false
local function canTrigger()
    if not on("TriggerBot") or Library.Toggled or skinPanelOpen or UIS:GetFocusedTextBox() then return false end
    if isrbxactive and not isrbxactive() then return false end
    local me = getFighter(LP)
    local own = me and fighterModel(me)
    return own ~= nil and isAlive(own)
end

local function stepTrigger(models)
    local part
    if canTrigger() then
        local inst = castFromCamera(workspace.CurrentCamera.CFrame.LookVector * opt("MaxDistance"))
        if inst then
            for _, model in ipairs(models) do
                if inst:IsDescendantOf(model) then part = inst; break end
            end
        end
    end
    -- silent aim uses this part instead of its own target, so a body look stays a body shot and a head look a headshot
    triggerPart = part
    local action = Pure.triggerStep(triggerState, os.clock(), part ~= nil, opt("TriggerMode"),
        opt("TriggerDelay") / 1000, opt("TriggerInterval") / 1000)
    if action then setFire(action == "press") end
end

local function releaseTrigger()
    triggerPart = nil
    if triggerState.held then
        triggerState.held = false
        pcall(setFire, false)
    end
end

---------------------------------------------------------------- anti-aim
local autoRotateOwner
local function stepAntiAim()
    local model = characterOf(LP)
    local humanoid = model and model:FindFirstChildOfClass("Humanoid")
    local root = model and model:FindFirstChild("HumanoidRootPart")
    if not on("AntiAim") or not humanoid or not root or humanoid.Health <= 0 then
        if autoRotateOwner then
            pcall(function() autoRotateOwner.AutoRotate = true end)
            autoRotateOwner = nil
        end
        return
    end
    if autoRotateOwner ~= humanoid and humanoid.AutoRotate then autoRotateOwner = humanoid end
    humanoid.AutoRotate = false
    local look = workspace.CurrentCamera.CFrame.LookVector
    local cameraYaw = math.deg(math.atan2(-look.X, -look.Z))
    local yaw = Pure.antiAimYaw(opt("AntiAimMode"), cameraYaw, os.clock(), opt("AntiAimSpeed"))
    root.CFrame = CFrame.new(root.Position) * CFrame.Angles(0, math.rad(yaw), 0)
end

---------------------------------------------------------------- skin changer
local equipped = {}                    -- weapon name -> skin name
local skinsByWeapon, weaponNames = {}, {}

local function loadSkins()
    if not (isfile and readfile and isfile(SKIN_FILE)) then return end
    local ok, data = pcall(function() return Http:JSONDecode(readfile(SKIN_FILE)) end)
    if not ok or type(data) ~= "table" then return end
    for weapon, skin in pairs(data) do
        if type(weapon) == "string" and type(skin) == "string" then equipped[weapon] = skin end
    end
end

local function saveSkins()
    if not writefile then return false end
    if makefolder and not (isfolder and isfolder(FOLDER)) then pcall(makefolder, FOLDER) end
    return (pcall(function() writefile(SKIN_FILE, Http:JSONEncode(equipped)) end))
end

-- returns a copy of the view model data with the chosen skin, or nil to leave it alone
local function withSkin(item, data)
    local skin = equipped[item.Name]
    local cosmetic = skin and Game.CosmeticLibrary.Cosmetics[skin]
    local owner = item[GameNames.ItemOwner]
    if not cosmetic or type(owner) ~= "table" or owner.Player ~= LP or type(data) ~= "table" then return nil end

    local function key(name) return name end
    if type(data.Data) ~= "table" then
        if type(item.ToEnum) ~= "function" then return nil end
        key = function(name) return item:ToEnum(name) end
        local dataKey = key("Data")
        if dataKey == nil or type(data[dataKey]) ~= "table" then return nil end
    end

    local payload = table.clone(cosmetic)
    payload.Name = skin
    if Game.EnumLibrary and type(Game.EnumLibrary.ToEnum) == "function" then
        local ok, id = pcall(Game.EnumLibrary.ToEnum, Game.EnumLibrary, skin)
        if ok and id ~= nil then payload.Enum = id end
    end
    local copy, inner = table.clone(data), table.clone(data[key("Data")])
    inner[key("Skin")] = payload
    inner[key("Name")] = skin
    copy[key("Data")] = inner
    return copy
end

local skinRestores = {}
local lastApplied
local function updateSkinLabel()
    local text
    if #weaponNames == 0 then
        text = "Skin list not available. See Settings > Game status."
    else
        text = ("%d weapons found. %s"):format(#weaponNames, on("SkinChanger") and "Everything unlocked on your client."
            or "Turn on to unlock.")
        if lastApplied then text = text .. "\nLast applied: " .. lastApplied end
    end
    skinLabel:SetText(text)
end

local function applySkinChanger()
    if on("SkinChanger") then
        if #skinRestores > 0 or not Game.CosmeticLibrary then updateSkinLabel(); return end
        local owns = {}
        for name, value in pairs(Game.CosmeticLibrary) do
            if type(name) == "string" and name:find("^Owns") and type(value) == "function" then table.insert(owns, name) end
        end
        for _, name in ipairs(owns) do
            local restore = swap(Game.CosmeticLibrary, name, function() return function() return true end end)
            if restore then table.insert(skinRestores, restore) end
        end
        Status.UnlockAll = #skinRestores > 0 and ("ok (%d checks)"):format(#skinRestores) or "no Owns* functions found"

        local restoreView = Game.ClientItem and swap(Game.ClientItem, GameNames.CreateViewModel, function(original)
            return function(item, data, ...)
                local ok, replaced = pcall(withSkin, item, data)
                if ok and replaced then
                    data = replaced
                    lastApplied = item.Name .. " - " .. equipped[item.Name]
                    task.defer(updateSkinLabel)
                elseif not ok then
                    Status.SkinApply = "error: " .. tostring(replaced)
                end
                return original(item, data, ...)
            end
        end)
        if restoreView then table.insert(skinRestores, restoreView) end
        Status.SkinApply = restoreView and "ok" or "ClientItem." .. GameNames.CreateViewModel .. " missing or read-only"
        if #skinRestores == 0 or not restoreView then
            Library:Notify("Skin changer incomplete, see Settings > Game status", 6)
        end
    else
        for _, restore in ipairs(skinRestores) do restore() end
        table.clear(skinRestores)
    end
    updateSkinLabel()
end

---------------------------------------------------------------- skin panel
local C = { bg = Color3.fromRGB(8, 8, 9), item = Color3.fromRGB(24, 24, 27), red = Color3.fromRGB(220, 30, 45),
    line = Color3.fromRGB(70, 24, 30), text = Color3.fromRGB(240, 240, 240), dim = Color3.fromRGB(165, 165, 175) }

local function make(class, props)
    local inst = Instance.new(class)
    for key, value in pairs(props) do
        if key ~= "Parent" then inst[key] = value end
    end
    inst.Parent = props.Parent
    return inst
end
local function decorate(inst, radius, color)
    make("UICorner", { CornerRadius = UDim.new(0, radius), Parent = inst })
    if color then
        return make("UIStroke", { Color = color, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = inst })
    end
end

local overlay = make("ScreenGui", { Name = "RivalsRedOverlay", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 1000,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling })
if not pcall(function() overlay.Parent = gethui and gethui() or CoreGui end) or not overlay.Parent then
    overlay.Parent = LP:WaitForChild("PlayerGui")
end

local fovCircle = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
    BackgroundTransparency = 1, Visible = false, Parent = overlay })
make("UICorner", { CornerRadius = UDim.new(1, 0), Parent = fovCircle })
local fovStroke = make("UIStroke", { Thickness = 1.5, Parent = fovCircle })

local panel = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
    BackgroundColor3 = C.bg, Active = true, Visible = false, Parent = overlay })
decorate(panel, 8, C.red)
local header = make("Frame", { BackgroundTransparency = 1, Active = true, Size = UDim2.new(1, -56, 0, 44), Parent = panel })
local title = make("TextLabel", { BackgroundTransparency = 1, Position = UDim2.fromOffset(14, 0), Size = UDim2.new(1, -14, 1, 0),
    Font = Enum.Font.GothamBold, TextSize = 17, TextColor3 = C.text, TextXAlignment = Enum.TextXAlignment.Left,
    TextTruncate = Enum.TextTruncate.AtEnd, Text = "Skins", Parent = header })

local function panelButton(text, props)
    props.BackgroundColor3 = props.BackgroundColor3 or C.item
    props.Font, props.TextSize, props.TextColor3 = Enum.Font.GothamBold, props.TextSize or 15, C.text
    props.Text = text
    local button = make("TextButton", props)
    return button, decorate(button, 6, C.line)
end

local function scroller(props)
    props.BackgroundTransparency, props.BorderSizePixel = 1, 0
    props.CanvasSize, props.AutomaticCanvasSize = UDim2.new(), Enum.AutomaticSize.Y
    props.ScrollingDirection, props.ScrollBarThickness, props.ScrollBarImageColor3 = Enum.ScrollingDirection.Y, 6, C.red
    props.Parent = panel
    local frame = make("ScrollingFrame", props)
    make("UIPadding", { PaddingLeft = UDim.new(0, 3), PaddingRight = UDim.new(0, 10), PaddingTop = UDim.new(0, 3),
        PaddingBottom = UDim.new(0, 6), Parent = frame })
    return frame
end

local WEAPON_COLUMN = 180
local skinList = scroller({ Position = UDim2.fromOffset(12, 48), Size = UDim2.new(1, -(WEAPON_COLUMN + 36), 1, -108) })
make("UIGridLayout", { CellSize = UDim2.fromOffset(112, 118), CellPadding = UDim2.fromOffset(8, 8),
    SortOrder = Enum.SortOrder.LayoutOrder, Parent = skinList })
local weaponList = scroller({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 48),
    Size = UDim2.new(0, WEAPON_COLUMN, 1, -108) })
make("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = weaponList })

-- Modal frees the locked first-person mouse while the panel is visible
local closeButton = panelButton("X", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 6),
    Size = UDim2.fromOffset(34, 34), Modal = true, Parent = panel })
local doneButton = panelButton("Done", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -10),
    Size = UDim2.new(1, -24, 0, 40), BackgroundColor3 = C.red, TextSize = 17, Parent = panel })

local pending, selectedWeapon = {}, nil
local weaponButtons = {}

local function imageOf(skin)
    local viewModels = Game.ItemLibrary and Game.ItemLibrary.ViewModels
    for _, source in ipairs({ type(viewModels) == "table" and viewModels[skin] or false, Game.CosmeticLibrary.Cosmetics[skin] or false }) do
        if type(source) == "table" then
            for _, field in ipairs({ "ImageHighResolution", "Image", "Icon" }) do
                local value = source[field]
                if type(value) == "number" then return "rbxassetid://" .. value end
                if type(value) == "string" and value ~= "" then return value end
            end
        end
    end
    return ""
end

local function clearButtons(frame)
    for _, child in ipairs(frame:GetChildren()) do
        if child:IsA("TextButton") then child:Destroy() end
    end
end

local function showWeapon(weapon)
    selectedWeapon = weapon
    title.Text = weapon .. " skins"
    for name, entry in pairs(weaponButtons) do entry.BackgroundColor3 = name == weapon and C.red or C.item end
    clearButtons(skinList)
    skinList.CanvasPosition = Vector2.zero

    local strokes = {}
    local function mark()
        for skin, outline in pairs(strokes) do
            local chosen = (pending[weapon] or "Default") == skin
            outline.Color, outline.Thickness = chosen and C.red or C.line, chosen and 3 or 1
        end
    end
    local function card(skin, index)
        local button, outline = panelButton("", { LayoutOrder = index, Parent = skinList })
        strokes[skin] = outline
        local image = skin ~= "Default" and imageOf(skin) or ""
        if image ~= "" then
            make("ImageLabel", { BackgroundTransparency = 1, Position = UDim2.fromOffset(6, 4), Size = UDim2.new(1, -12, 1, -40),
                ScaleType = Enum.ScaleType.Fit, Image = image, Parent = button })
        end
        make("TextLabel", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 4, 1, -2),
            Size = UDim2.new(1, -8, 0, 34), Font = Enum.Font.Gotham, TextSize = 13, TextColor3 = C.text, TextWrapped = true,
            Text = skin, Parent = button })
        button.Activated:Connect(function()
            pending[weapon] = skin ~= "Default" and skin or nil
            mark()
        end)
    end
    card("Default", 0)
    for index, skin in ipairs(skinsByWeapon[weapon]) do card(skin, index) end
    mark()
end

local mouseIconBefore
local function closePanel()
    skinPanelOpen = false
    UIS.MouseIconEnabled = mouseIconBefore
    panel.Visible = false
    if not Library.Toggled then task.spawn(Library.Toggle) end
end

function openSkinPanel()
    if #weaponNames == 0 then
        Library:Notify("Skin list not available, see Settings > Game status", 5)
        return
    end
    pending = table.clone(equipped)
    clearButtons(weaponList)
    table.clear(weaponButtons)
    for index, weapon in ipairs(weaponNames) do
        local button = panelButton(weapon, { Size = UDim2.new(1, 0, 0, 38), TextSize = 14, TextWrapped = true,
            LayoutOrder = index, Parent = weaponList })
        weaponButtons[weapon] = button
        button.Activated:Connect(function() showWeapon(weapon) end)
    end
    local viewport = workspace.CurrentCamera.ViewportSize
    panel.Size = UDim2.fromOffset(math.min(viewport.X * 0.94, 820), math.min(viewport.Y * 0.92, 560))
    panel.Position = UDim2.fromScale(0.5, 0.5)
    showWeapon(selectedWeapon and skinsByWeapon[selectedWeapon] and selectedWeapon or weaponNames[1])
    skinPanelOpen = true
    mouseIconBefore = UIS.MouseIconEnabled
    panel.Visible = true
    -- the menu is hidden meanwhile so taps on the panel cannot reach it
    if Library.Toggled then task.spawn(Library.Toggle) end
end

closeButton.Activated:Connect(closePanel)
doneButton.Activated:Connect(function()
    equipped = pending
    local saved = saveSkins()
    closePanel()
    local text = saved and "Skins saved" or "Skins set, but not saved to disk (executor has no writefile)"
    if not on("SkinChanger") then text = text .. ". Turn on Skin Changer to see them." end
    Library:Notify(text .. " They show the next time the weapon loads (respawn or new round).", 6)
end)

do -- drag the panel by its header, finger or mouse
    local dragInput, startPoint, startPosition
    header.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
            dragInput, startPoint, startPosition = input, input.Position, panel.Position
        end
    end)
    keep(UIS.InputChanged:Connect(function(input)
        if not dragInput then return end
        if input == dragInput or (dragInput.UserInputType == Enum.UserInputType.MouseButton1
            and input.UserInputType == Enum.UserInputType.MouseMovement) then
            local delta = input.Position - startPoint
            panel.Position = UDim2.new(startPosition.X.Scale, startPosition.X.Offset + delta.X,
                startPosition.Y.Scale, startPosition.Y.Offset + delta.Y)
        end
    end))
    keep(UIS.InputEnded:Connect(function(input)
        if input == dragInput then dragInput = nil end
    end))
end

---------------------------------------------------------------- gun and hand look
-- overrides[instance][property] = { original, applied, wanted }. `applied` is read back after the write because
-- Roblox rounds colors and transparency; a different current value means the game changed it, so that is the new original.
local overrides = {}
local hiddenSurfaces = {} -- SurfaceAppearance -> parent

local function originalOf(inst, property)
    local record = overrides[inst] and overrides[inst][property]
    local current = inst[property]
    if record and record.applied == current then return record.original end
    return current
end

local function setOverride(inst, property, value)
    local records = overrides[inst]
    local record = records and records[property]
    local current = inst[property]
    if record and record.applied == current and record.wanted == value then return end
    local original = originalOf(inst, property)
    if not pcall(function() inst[property] = value end) then return end
    if not records then records = {}; overrides[inst] = records end
    records[property] = { original = original, applied = inst[property], wanted = value }
end

local function clearOverride(inst, property)
    local records = overrides[inst]
    local record = records and records[property]
    if not record then return end
    if inst[property] == record.applied then pcall(function() inst[property] = record.original end) end
    records[property] = nil
    if next(records) == nil then overrides[inst] = nil end
end

local function clearAll(inst)
    local records = overrides[inst]
    if not records then return end
    for property in pairs(table.clone(records)) do clearOverride(inst, property) end
end

local function restoreSurfaces(part)
    for surface, parent in pairs(hiddenSurfaces) do
        if parent == part or part == nil then
            pcall(function() surface.Parent = parent end)
            hiddenSurfaces[surface] = nil
        end
    end
end

local function applyLook(part, look)
    local flat = look.material ~= nil or look.color ~= nil
    if look.material then setOverride(part, "Material", look.material) else clearOverride(part, "Material") end
    if look.color then setOverride(part, "Color", look.color) else clearOverride(part, "Color") end
    -- the texture would cover the color, but ForceField is drawn from it and is invisible without one
    local dropTexture = flat and look.material ~= Enum.Material.ForceField
    if part:IsA("MeshPart") then
        if dropTexture then setOverride(part, "TextureID", "") else clearOverride(part, "TextureID") end
    end
    for _, child in ipairs(part:GetChildren()) do
        if child:IsA("SpecialMesh") then
            if dropTexture then setOverride(child, "TextureId", "") else clearOverride(child, "TextureId") end
        elseif flat and child:IsA("SurfaceAppearance") then
            hiddenSurfaces[child] = part
            child.Parent = nil
        end
    end
    if not flat then restoreSurfaces(part) end
    local base = originalOf(part, "Transparency")
    if look.transparency > 0 and base < 1 then
        setOverride(part, "Transparency", base + (1 - base) * look.transparency)
    else
        clearOverride(part, "Transparency")
    end
end

local function isHandPart(part, root)
    local node = part
    while node and node ~= root do
        if Pure.isHandName(node.Name) then return true end
        node = node.Parent
    end
    return false
end

local NO_LOOK = { transparency = 0 }
local function currentLook(enabled, material, colorOn, color, transparency)
    if not enabled then return NO_LOOK end
    return { material = material ~= "Default" and Enum.Material[material] or nil, color = colorOn and color or nil,
        transparency = transparency }
end

local function stepLooks()
    local gun = currentLook(opt("GunMaterial") ~= "Default" or on("GunColorOn"), opt("GunMaterial"), on("GunColorOn"), opt("GunColor"), 0)
    local hands = currentLook(on("Hands"), opt("HandMaterial"), on("HandColorOn"), opt("HandColor"), opt("HandTransparency") / 100)
    if gun == NO_LOOK and hands == NO_LOOK and next(overrides) == nil and next(hiddenSurfaces) == nil then return end
    local root = firstPersonRoot()
    for _, part in ipairs(root:GetDescendants()) do
        if part:IsA("BasePart") then applyLook(part, isHandPart(part, root) and hands or gun) end
    end
    -- view models that left the screen get their own look back (the game may reuse them)
    for inst in pairs(table.clone(overrides)) do
        if not inst:IsDescendantOf(root) then clearAll(inst) end
    end
    for _, parent in pairs(table.clone(hiddenSurfaces)) do
        if not parent:IsDescendantOf(root) then restoreSurfaces(parent) end
    end
end

---------------------------------------------------------------- settings tab
local StatusBox = Tabs.Settings:AddRightGroupbox("Game status")
local statusLabel = StatusBox:AddLabel("Loading modules...", true)
local function updateStatus()
    local lines = {}
    for _, key in ipairs({ "FighterController", "Utility", "CosmeticLibrary", "ItemLibrary", "EnumLibrary", "ClientItem",
        "SilentAim", "UnlockAll", "SkinApply", "Fire", "Configs" }) do
        if Status[key] then table.insert(lines, key .. ": " .. Status[key]) end
    end
    if Game.FighterController then
        local me = getFighter(LP)
        table.insert(lines, "Local fighter: " .. (me and "found" or "not found"))
        table.insert(lines, "Fighters: " .. #allFighters() .. ", targets: " .. #enemyModels())
        table.insert(lines, "Equipped item: " .. tostring(field(field(me, GameNames.EquippedItem), "Name") or "not found"))
    end
    statusLabel:SetText(table.concat(lines, "\n"))
end

local function describe(label, tbl)
    local lines = { "== " .. label }
    if type(tbl) ~= "table" then return label .. ": " .. typeof(tbl) end
    local meta = getmetatable(tbl)
    local index = type(meta) == "table" and rawget(meta, "__index")
    for level, source in ipairs({ tbl, type(index) == "table" and index or {} }) do
        for key, value in pairs(source) do
            local info = typeof(value)
            if info == "function" then
                local count, variadic = debug.info(value, "a")
                info = ("function(%d args%s)"):format(count, variadic and ", ..." or "")
            elseif info ~= "table" then
                info = info .. " = " .. tostring(value):sub(1, 80)
            end
            table.insert(lines, ("  %s%s: %s"):format(level == 2 and "[class] " or "", tostring(key), info))
        end
    end
    return table.concat(lines, "\n")
end

local function writeReport()
    local out = { ("PlaceId %d, PlaceVersion %d"):format(game.PlaceId, game.PlaceVersion) }
    for key, value in pairs(Status) do table.insert(out, key .. ": " .. value) end
    for _, key in ipairs({ "FighterController", "ClientItem", "Utility", "CosmeticLibrary", "ItemLibrary", "EnumLibrary" }) do
        table.insert(out, describe(key, Game[key]))
    end
    local fighter = getFighter(LP)
    table.insert(out, describe("LocalFighter", fighter))
    table.insert(out, describe("LocalFighter.Entity", fighter and fighter[GameNames.FighterEntity]))
    table.insert(out, describe("LocalFighter.EquippedItem", fighter and fighter[GameNames.EquippedItem]))
    local sample = weaponNames[1] and skinsByWeapon[weaponNames[1]][1]
    if sample then table.insert(out, describe("Cosmetics." .. sample, Game.CosmeticLibrary.Cosmetics[sample])) end
    local character = characterOf(LP)
    for _, entry in ipairs({ { "First person parts", firstPersonRoot() }, { "Character parts", character } }) do
        table.insert(out, "== " .. entry[1])
        for _, inst in ipairs(entry[2] and entry[2]:GetDescendants() or {}) do
            if inst:IsA("BasePart") then table.insert(out, "  " .. inst:GetFullName() .. " [" .. inst.ClassName .. "]") end
        end
    end
    local text = table.concat(out, "\n")
    if writefile then
        if makefolder and not (isfolder and isfolder(FOLDER)) then pcall(makefolder, FOLDER) end
        writefile(REPORT_FILE, text)
        Library:Notify("Report written to " .. REPORT_FILE, 5)
    elseif setclipboard then
        setclipboard(text)
        Library:Notify("Report copied to clipboard", 5)
    else
        print(text)
        Library:Notify("Report printed to the console", 5)
    end
end
StatusBox:AddButton({ Text = "Refresh status", Func = updateStatus })
StatusBox:AddButton({ Text = "Write module report", Func = writeReport })

local MenuBox = Tabs.Settings:AddRightGroupbox("Menu")
MenuBox:AddToggle("ReloadOnTeleport", { Text = "Reload after teleport (matches)", Default = true })
MenuBox:AddLabel("Menu key"):AddKeyPicker("MenuKeybind", { Default = "RightShift", NoUI = true, Text = "Menu key" })
Library.ToggleKeybind = Options.MenuKeybind
MenuBox:AddLabel("Mobile: use the Toggle UI button.", true)
MenuBox:AddButton({ Text = "Unload", Func = function() Library:Unload() end })

if addonsOk then
    local ok, problem = pcall(function()
        ThemeManager.BuiltInThemes.Red = { 0, RED }
        ThemeManager.DefaultTheme = "Red"
        ThemeManager:SetLibrary(Library)
        SaveManager:SetLibrary(Library)
        ThemeManager:SetFolder(FOLDER)
        SaveManager:SetFolder(FOLDER)
        SaveManager:IgnoreThemeSettings()
        SaveManager:SetIgnoreIndexes({ "MenuKeybind" })
        SaveManager:BuildConfigSection(Tabs.Settings)
        ThemeManager:ApplyToTab(Tabs.Settings)
    end)
    if not ok then addonsOk, addonError = false, tostring(problem) end
end
if not addonsOk then
    Status.Configs = "unavailable: " .. addonError
    Library:Notify("Configs and themes are off: this executor's file functions are missing or blocked", 8)
end

---------------------------------------------------------------- lifecycle
Library:OnUnload(function()
    running = false
    for _, connection in ipairs(connections) do connection:Disconnect() end
    releaseTrigger()
    for restore in pairs(table.clone(swaps)) do restore() end
    for inst in pairs(table.clone(overrides)) do clearAll(inst) end
    restoreSurfaces(nil)
    if autoRotateOwner then pcall(function() autoRotateOwner.AutoRotate = true end) end
    overlay:Destroy()
    env.RivalsRedUnload = nil
end)
env.RivalsRedUnload = function() Library:Unload() end

boot("reading game modules")
loadSkins()
for _, key in ipairs({ "FighterController", "Utility", "CosmeticLibrary", "ItemLibrary", "EnumLibrary", "ClientItem" }) do
    loadModule(key)
    if not running then return end
end
if Game.CosmeticLibrary and type(Game.CosmeticLibrary.Cosmetics) == "table"
    and Game.ItemLibrary and type(Game.ItemLibrary.Items) == "table" then
    skinsByWeapon, weaponNames = Pure.groupSkins(Game.CosmeticLibrary.Cosmetics, Game.ItemLibrary.Items)
end

local function needFighters(id)
    if on(id) and not Game.FighterController then
        Library:Notify("FighterController: " .. tostring(Status.FighterController), 8)
    end
end
Toggles.SilentAim:OnChanged(function() applySilentAim(); needFighters("SilentAim"); updateStatus() end)
Toggles.TriggerBot:OnChanged(function() needFighters("TriggerBot"); updateStatus() end)
Toggles.SkinChanger:OnChanged(function() applySkinChanger(); updateStatus() end)
applySilentAim()
applySkinChanger()
updateStatus()

keep(RunService.RenderStepped:Connect(function()
    local silent, trigger = on("SilentAim"), on("TriggerBot")
    if silent or trigger then
        local models = enemyModels()
        aimTarget = silent and pickTarget(models) or nil
        if trigger then stepTrigger(models) else releaseTrigger() end
    else
        aimTarget = nil
        releaseTrigger()
    end
    if skinPanelOpen then UIS.MouseIconEnabled = true end -- first person may hide the cursor
    fovCircle.Visible = silent and on("ShowFov")
    if fovCircle.Visible then
        fovCircle.Size = UDim2.fromOffset(opt("SilentFov") * 2, opt("SilentFov") * 2)
        fovStroke.Color = opt("FovColor")
    end
end))
keep(RunService.Heartbeat:Connect(stepAntiAim))
keep(LP.OnTeleport:Connect(function(state)
    if state == Enum.TeleportState.Started and queueTeleport and on("ReloadOnTeleport") then
        queueTeleport(('loadstring(game:HttpGet("%s"))()'):format(SCRIPT_URL))
    end
end))
task.spawn(function()
    while running do
        local ok, err = pcall(stepLooks)
        if not ok then warn("[RivalsRed] looks: " .. tostring(err)) end
        task.wait(0.05)
    end
end)

if addonsOk then pcall(SaveManager.LoadAutoloadConfig, SaveManager) end
Library:Notify("Rivals Red loaded", 4)
end -- main

local ok, problem = xpcall(main, function(err) return tostring(err) .. "\n" .. debug.traceback() end)
if ok then
    bootGui:Destroy()
else
    local text = ("Rivals Red stopped while %s:\n%s"):format(bootStep, problem)
    warn(text)
    bootLabel.Text = text .. "\n\n" .. (setclipboard and "Tap to copy and close" or "Tap to close")
    bootLabel.Activated:Connect(function()
        if setclipboard then pcall(setclipboard, text) end
        bootGui:Destroy()
    end)
end
