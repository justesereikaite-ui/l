-- Linoria Pack for Rivals: red and blue LinoriaLib menu with a client-side skin changer, for mouse and touch.
-- PC: Right Shift opens the menu. Mobile: the "Toggle UI" button.

local LIB_COMMIT = "a990198f968861412ce79519018ebfa438ea801e" -- mstudio45/LinoriaLib; the touch patches below match this commit
local LIB_URL    = "https://raw.githubusercontent.com/mstudio45/LinoriaLib/" .. LIB_COMMIT .. "/"

-- main first; the development branch is only used until this file is merged there
local LOADER = [[
for _, branch in ipairs({ "main", "chatclaude/gallant-archimedes-kqf9f1" }) do
    local ok, source = pcall(game.HttpGet, game, "https://raw.githubusercontent.com/justesereikaite-ui/l/" .. branch .. "/linoria_pack.lua")
    local chunk = ok and loadstring(source)
    if chunk then return chunk() end
end]]
local FOLDER      = "LinoriaPack"
local CONFIG_FILE = FOLDER .. "/rivals_skins.json"
local REPORT_FILE = FOLDER .. "/rivals_report.txt"

local Players           = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService       = game:GetService("HttpService")
local LP                = Players.LocalPlayer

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

---------------------------------------------------------------- black theme with red and blue
local RED, BLUE = Color3.fromRGB(235, 35, 55), Color3.fromRGB(35, 95, 255)
Library.AccentColor     = RED
Library.AccentColorDark = Library:GetDarkerColor(RED)
Library.OutlineColor    = Color3.fromRGB(30, 62, 165)
Library.MainColor       = Color3.fromRGB(6, 6, 8)
Library.BackgroundColor = Color3.fromRGB(14, 14, 19)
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

---------------------------------------------------------------- skin changer: settings
-- Everything here is client-side: only you see the skins, and the account's inventory is not touched.
local ALL_GUNS, ORIGINAL = "All guns", "Original"
local TYPES = { ORIGINAL, "ForceField", "Neon", "Glass", "Metal", "SmoothPlastic", "DiamondPlate", "Foil", "Ice", "Marble", "Wood", "CrackedLava" }

local function newStyle() return { Type = ORIGINAL, Transparency = 0 } end
local Config = { Enabled = false, Guns = {}, Hands = newStyle() }
local configVersion = 0

local function readStyle(data)
    local style = newStyle()
    if type(data) ~= "table" then return style end
    if table.find(TYPES, data.Type) then style.Type = data.Type end
    if type(data.Transparency) == "number" and data.Transparency == data.Transparency then
        style.Transparency = math.clamp(data.Transparency, 0, 100)
    end
    if type(data.Color) == "string" and data.Color:match("^%x%x%x%x%x%x$") then style.Color = data.Color end
    if type(data.Skin) == "string" then style.Skin = data.Skin end
    return style
end

local function loadConfig()
    if not (isfile and readfile) then return end
    local ok, data = pcall(function() return isfile(CONFIG_FILE) and HttpService:JSONDecode(readfile(CONFIG_FILE)) end)
    if not ok or type(data) ~= "table" then return end
    Config.Enabled = data.Enabled == true
    Config.Hands = readStyle(data.Hands)
    if type(data.Guns) == "table" then
        for gun, style in pairs(data.Guns) do Config.Guns[tostring(gun)] = readStyle(style) end
    end
end

local function saveConfig()
    configVersion += 1
    if not writefile then return end
    pcall(function()
        if makefolder and not (isfolder and isfolder(FOLDER)) then makefolder(FOLDER) end
        writefile(CONFIG_FILE, HttpService:JSONEncode(Config))
    end)
end

---------------------------------------------------------------- skin changer: reading Rivals' own data
-- Names in the game are looked up at runtime. UNCONFIRMED on the current build: a ModuleScript called
-- "CosmeticLibrary" with { Type = "...Skin", <gun field> = "..." } entries, and folders called "ViewModels".
local LIBRARY_MODULE = "CosmeticLibrary"
local ICON_MODULES   = { LIBRARY_MODULE, "ItemLibrary" } -- both are only read for pictures if they exist
local GUN_FIELDS     = { "ItemName", "Item", "WeaponName", "Weapon", "GunName", "Gun" }
local IMAGE_FIELDS   = { "Image", "ImageID", "ImageId", "Icon", "IconID", "IconId", "Thumbnail", "Texture" }
local MAX_ENTRIES    = 20000

local Catalog = { Guns = {}, SkinsByGun = {}, GunOfSkin = {}, Images = {}, Models = {}, Previews = {}, Skins = 0, WithModel = 0, Problem = nil }

-- "AK-47", "AK47" and "ak 47" are the same thing
local function plainName(name)
    return (name:lower():gsub("[^%w]", ""))
end

local function isViewModelContainer(object)
    return (object:IsA("Folder") or object:IsA("Model")) and plainName(object.Name):match("viewmodels?$") ~= nil
end

local function assetRoots()
    local roots = { ReplicatedStorage, game:GetService("StarterPlayer") }
    local playerScripts = LP:FindFirstChildOfClass("PlayerScripts")
    if playerScripts then table.insert(roots, playerScripts) end
    return roots
end

local function toImage(value)
    if type(value) == "number" and value > 1e6 then return ("rbxassetid://%.0f"):format(value) end
    if type(value) ~= "string" then return end
    if value:match("^rbxthumb://") or value:match("^rbxasset://.+%.%a+$") then return value end
    local id = value:match("^rbxassetid://(%d+)") or value:match("asset/%?id=(%d+)") or value:match("^(%d%d%d%d%d%d%d+)$")
    return id and "rbxassetid://" .. id
end

-- known icon fields first, then anything in the entry that is written as an asset link
local function entryImage(entry)
    for _, field in ipairs(IMAGE_FIELDS) do
        local image = toImage(rawget(entry, field))
        if image then return image end
    end
    for _, value in pairs(entry) do
        local image = type(value) == "string" and value:find("://", 1, true) and toImage(value)
        if image then return image end
    end
end

local function firstString(entry, fields)
    for _, field in ipairs(fields) do
        local value = rawget(entry, field)
        if type(value) == "string" and value ~= "" then return value end
    end
end

-- walks the library table and returns { name, gun, image } for every weapon skin in it
local function collectSkins(library)
    local found, seen, visited = {}, {}, 0
    local function walk(node, depth)
        if seen[node] or depth > 4 then return end
        seen[node] = true
        for key, entry in pairs(node) do
            visited += 1
            if visited > MAX_ENTRIES then return end
            if type(entry) == "table" then
                local kind = rawget(entry, "Type")
                if type(kind) == "string" then
                    local gun = firstString(entry, GUN_FIELDS)
                    if kind:lower():find("skin", 1, true) and gun then
                        local name = type(key) == "string" and key or rawget(entry, "Name")
                        if type(name) == "string" then table.insert(found, { Name = name, Gun = gun, Image = entryImage(entry) }) end
                    end
                else
                    walk(entry, depth + 1)
                end
            end
        end
    end
    walk(library, 0)
    return found
end

-- pictures for every named entry, keyed by plainName: guns and skins alike
local function collectImages(library, images)
    local seen, visited = {}, 0
    local function walk(node, depth)
        if seen[node] or depth > 4 then return end
        seen[node] = true
        for key, entry in pairs(node) do
            visited += 1
            if visited > MAX_ENTRIES then return end
            if type(entry) == "table" then
                local image = entryImage(entry)
                for _, name in ipairs({ key, rawget(entry, "Name") }) do
                    if image and type(name) == "string" and not images[plainName(name)] then images[plainName(name)] = image end
                end
                walk(entry, depth + 1)
            end
        end
    end
    walk(library, 0)
end

local function findModule(name)
    for _, object in ipairs(ReplicatedStorage:GetDescendants()) do
        if object:IsA("ModuleScript") and object.Name == name then return object end
    end
end

-- many executors run scripts at an identity that may not require game modules; identity 2 is what the game itself uses
local setIdentity = setthreadidentity or setidentity or setthreadcontext or (syn and syn.set_thread_identity)
local getIdentity = getthreadidentity or getidentity or getthreadcontext or (syn and syn.get_thread_identity)
local function readModule(module)
    local ok, result = pcall(require, module)
    if not ok and setIdentity then
        local before = 8
        if getIdentity then before = getIdentity() end
        pcall(setIdentity, 2)
        ok, result = pcall(require, module)
        pcall(setIdentity, before)
    end
    return ok and type(result) == "table", result
end

local function modelOf(name) return Catalog.Models[plainName(name)] end
local function imageOf(name) return Catalog.Images[plainName(name)] end

local function scanCatalog()
    local catalog = { Guns = {}, SkinsByGun = {}, GunOfSkin = {}, Images = {}, Models = {}, Previews = {}, Skins = 0, WithModel = 0 }
    for _, root in ipairs(assetRoots()) do
        for _, container in ipairs(root:GetDescendants()) do
            if isViewModelContainer(container) then
                for _, model in ipairs(container:GetDescendants()) do
                    local key = plainName(model.Name)
                    if model:IsA("Model") and not catalog.Models[key] and model:FindFirstChildWhichIsA("BasePart", true) then
                        catalog.Models[key] = model
                    end
                end
            end
        end
    end

    local wanted = {} -- plain names that still need a model for their picture
    local module = findModule(LIBRARY_MODULE)
    if not module then
        catalog.Problem = LIBRARY_MODULE .. " was not found"
    else
        local ok, library = readModule(module)
        if not ok then
            catalog.Problem = "this executor could not read " .. LIBRARY_MODULE
        else
            for _, skin in ipairs(collectSkins(library)) do
                if not catalog.GunOfSkin[skin.Name] then
                    if not catalog.SkinsByGun[skin.Gun] then
                        catalog.SkinsByGun[skin.Gun] = {}
                        table.insert(catalog.Guns, skin.Gun)
                        wanted[plainName(skin.Gun)] = true
                    end
                    table.insert(catalog.SkinsByGun[skin.Gun], skin.Name)
                    catalog.GunOfSkin[skin.Name] = skin.Gun
                    catalog.Images[plainName(skin.Name)] = skin.Image
                    wanted[plainName(skin.Name)] = true
                    catalog.Skins += 1
                    if catalog.Models[plainName(skin.Name)] then catalog.WithModel += 1 end
                end
            end
            if catalog.Skins == 0 then catalog.Problem = LIBRARY_MODULE .. " has no skins in the expected format" end
        end
    end
    for _, name in ipairs(ICON_MODULES) do
        local iconModule = findModule(name)
        if iconModule then
            local ok, library = readModule(iconModule)
            if ok then collectImages(library, catalog.Images) end
        end
    end
    -- models outside the viewmodel folders are good enough for a picture, but are not put on the gun
    for _, root in ipairs(assetRoots()) do
        for _, model in ipairs(root:GetDescendants()) do
            local key = model:IsA("Model") and plainName(model.Name)
            if key and wanted[key] and not catalog.Models[key] and not catalog.Previews[key]
                and model:FindFirstChildWhichIsA("BasePart", true) then
                catalog.Previews[key] = model
            end
        end
    end
    if not catalog.Problem and catalog.WithModel == 0 then catalog.Problem = "no skin models were found" end

    table.sort(catalog.Guns)
    for _, skins in pairs(catalog.SkinsByGun) do table.sort(skins) end
    Catalog = catalog
    return catalog
end

local seenGuns = {} -- guns met in the live viewmodel but missing from the library
local function gunList()
    local list = { ALL_GUNS }
    for _, gun in ipairs(Catalog.Guns) do table.insert(list, gun) end
    for gun in pairs(seenGuns) do
        if not Catalog.SkinsByGun[gun] then table.insert(list, gun) end
    end
    return list
end

---------------------------------------------------------------- skin changer: live viewmodel
local HAND_WORDS = { "leftarm", "rightarm", "lefthand", "righthand", "upperarm", "lowerarm", "forearm", "glove", "sleeve", "finger" }
local function isHandName(name)
    name = name:lower():gsub("[%s_%-%.]", "")
    if name:match("^arms?%d*$") or name:match("^hands?%d*$") then return true end
    for _, word in ipairs(HAND_WORDS) do
        if name:find(word, 1, true) and not name:find("handle", 1, true) and not name:find("handguard", 1, true) then return true end
    end
    return false
end

local function isHandPart(part, viewModel)
    local object = part
    while object and object ~= viewModel do
        if isHandName(object.Name) then return true end
        object = object.Parent
    end
    return false
end

-- "Player - Assault Rifle - Skin", "Assault Rifle" or just the skin's name
local function gunFromName(name, catalog)
    for _, segment in ipairs(name:split(" - ")) do
        if catalog.SkinsByGun[segment] then return segment end
    end
    for _, segment in ipairs(name:split(" - ")) do
        if catalog.GunOfSkin[segment] then return catalog.GunOfSkin[segment] end
    end
    local best
    for gun in pairs(catalog.SkinsByGun) do
        if name:find(gun, 1, true) and (not best or #gun > #best) then best = gun end
    end
    return best
end

local FIRST_PERSON_RANGE = 15
local WIDE_SCAN_RANGE = 6
local WIDE_SCAN_DELAY = 2
local wideScanAt, wideScanResult = 0, {}

local function isCharacter(model)
    return Players:GetPlayerFromCharacter(model) ~= nil
end

local function nearCamera(model, camera)
    local part = model:FindFirstChildWhichIsA("BasePart", true)
    return part ~= nil and (part.Position - camera.CFrame.Position).Magnitude <= FIRST_PERSON_RANGE
end

local function addModels(container, models, camera, checkRange)
    if container:IsA("Model") and container:FindFirstChildWhichIsA("BasePart") then
        if not isCharacter(container) and (not checkRange or nearCamera(container, camera)) then table.insert(models, container) end
        return
    end
    for _, child in ipairs(container:GetChildren()) do
        if child:IsA("Folder") then
            addModels(child, models, camera, checkRange)
        elseif child:IsA("Model") and not isCharacter(child) and child:FindFirstChildWhichIsA("BasePart", true) then
            if not checkRange or nearCamera(child, camera) then table.insert(models, child) end
        end
    end
end

-- last resort when nothing sits in the usual places: any non-player model with arms right at the camera
local function wideScan(camera)
    if os.clock() < wideScanAt then
        local alive = {}
        for _, model in ipairs(wideScanResult) do
            if model:IsDescendantOf(workspace) then table.insert(alive, model) end
        end
        return alive
    end
    wideScanAt, wideScanResult = os.clock() + WIDE_SCAN_DELAY, {}
    local added = {}
    for _, part in ipairs(workspace:GetDescendants()) do
        if part:IsA("BasePart") and isHandName(part.Name) and (part.Position - camera.CFrame.Position).Magnitude <= WIDE_SCAN_RANGE then
            local model, character = nil, false
            local parent = part.Parent
            while parent and parent ~= workspace do
                if parent:IsA("Model") then
                    model = parent
                    character = character or isCharacter(parent)
                end
                parent = parent.Parent
            end
            -- training dummies have arms too, but unlike a viewmodel they have a head
            if model and not character and not added[model] and not model:FindFirstChild("Head", true) then
                added[model] = true
                table.insert(wideScanResult, model)
            end
        end
    end
    return wideScanResult
end

local function liveViewModels()
    local camera, models = workspace.CurrentCamera, {}
    if not camera then return models end
    addModels(camera, models, camera, false)
    for _, child in ipairs(workspace:GetChildren()) do
        if isViewModelContainer(child) then
            local firstPerson = child:FindFirstChild("FirstPerson")
            addModels(firstPerson or child, models, camera, firstPerson == nil)
        end
    end
    return #models > 0 and models or wideScan(camera)
end

local OVERLAY_NAME = "LinoriaPackSkin"
local active = {} -- [viewmodel] = { Gun, Version, Undo, Seen, Hidden, Overlay, Followers }

local function change(state, object, property, value)
    local ok, old = pcall(function() return object[property] end)
    if not ok or old == value then return end
    if pcall(function() object[property] = value end) then
        table.insert(state.Undo, { object, property, old, value })
    end
end

-- the game puts its own look back now and then; any other value (hiding the gun while scoping) is left alone
local function keepChanges(state)
    for _, undo in ipairs(state.Undo) do
        local object, property = undo[1], undo[2]
        if property ~= "Parent" and object[property] == undo[3] then object[property] = undo[4] end
    end
end

local function stylePart(state, part, style)
    local recolor = style.Type ~= ORIGINAL or style.Color ~= nil
    if recolor then
        if part:IsA("MeshPart") then change(state, part, "TextureID", "") end
        if part:IsA("UnionOperation") then change(state, part, "UsePartColor", true) end
        for _, child in ipairs(part:GetChildren()) do
            if child:IsA("SurfaceAppearance") then
                change(state, child, "Parent", nil)
            elseif child:IsA("Decal") then
                change(state, child, "Transparency", 1)
            elseif child:IsA("SpecialMesh") then
                change(state, child, "TextureId", "")
            end
        end
    end
    if style.Type ~= ORIGINAL then change(state, part, "Material", Enum.Material[style.Type]) end
    if style.Color then change(state, part, "Color", Color3.fromHex(style.Color)) end
    -- helper parts that are invisible in the game stay invisible
    if style.Transparency > 0 and part.Transparency < 1 then
        change(state, part, "Transparency", math.max(part.Transparency, style.Transparency / 100))
    end
end

local function partsByName(model)
    local parts = {}
    for _, part in ipairs(model:GetDescendants()) do
        if part:IsA("BasePart") and not parts[part.Name] then parts[part.Name] = part end
    end
    return parts
end

-- Puts a copy of the skin's gun on top of the live one. Parts with the same name are welded to each other so they
-- keep the game's animation; the rest keep their place relative to a part both models share.
local function buildOverlay(viewModel, skinModel)
    local liveParts, skinParts = partsByName(viewModel), {}
    for _, part in ipairs(skinModel:GetDescendants()) do
        if part:IsA("BasePart") and not isHandPart(part, skinModel) then table.insert(skinParts, part) end
    end
    local anchor = skinModel.PrimaryPart
    if not (anchor and liveParts[anchor.Name]) then
        anchor = nil
        for _, name in ipairs({ "HumanoidRootPart", "RootPart", "Root", "Handle", "Body" }) do
            local candidate = skinModel:FindFirstChild(name, true)
            if not anchor and candidate and candidate:IsA("BasePart") and liveParts[name] then anchor = candidate end
        end
        for _, part in ipairs(skinParts) do
            if not anchor and liveParts[part.Name] then anchor = part end
        end
    end
    if not anchor then return end

    local overlay, followers = Instance.new("Folder"), {}
    overlay.Name = OVERLAY_NAME
    for _, part in ipairs(skinParts) do
        local wasArchivable = part.Archivable
        part.Archivable = true
        local copy = part:Clone()
        part.Archivable = wasArchivable
        for _, child in ipairs(copy:GetDescendants()) do
            if child:IsA("BasePart") or child:IsA("JointInstance") or child:IsA("Constraint") or child:IsA("WeldConstraint")
                or child:IsA("LuaSourceContainer") or child:IsA("Sound") then
                child:Destroy()
            end
        end
        local target = liveParts[part.Name]
        local base = target or liveParts[anchor.Name]
        copy.CFrame = target and target.CFrame or base.CFrame * anchor.CFrame:ToObjectSpace(part.CFrame)
        copy.Anchored, copy.CanCollide, copy.CanQuery, copy.CanTouch, copy.Massless = false, false, false, false, true
        local weld = Instance.new("Weld")
        weld.Part0, weld.Part1, weld.C0 = base, copy, base.CFrame:ToObjectSpace(copy.CFrame)
        weld.Parent = copy
        copy.Parent = overlay
        followers[copy] = { Part = base, WasVisible = base.Transparency < 1 }
    end
    return overlay, followers
end

local function releaseViewModel(viewModel)
    local state = active[viewModel]
    if not state then return end
    active[viewModel] = nil
    if state.Overlay then state.Overlay:Destroy() end
    for object in pairs(state.Hidden) do pcall(function() object.LocalTransparencyModifier = 0 end) end
    for index = #state.Undo, 1, -1 do
        local undo = state.Undo[index]
        pcall(function() undo[1][undo[2]] = undo[3] end)
    end
end

-- untouched copies of what was in view, used as pictures
local function copyParts(model, wantHands)
    local copies = Instance.new("Model")
    for _, part in ipairs(model:GetDescendants()) do
        if part:IsA("BasePart") and part.Transparency < 1 and isHandPart(part, model) == wantHands then
            local wasArchivable = part.Archivable
            part.Archivable = true
            local copy = part:Clone()
            part.Archivable = wasArchivable
            for _, child in ipairs(copy:GetDescendants()) do
                if child:IsA("BasePart") or child:IsA("JointInstance") or child:IsA("LuaSourceContainer") then child:Destroy() end
            end
            copy.Anchored, copy.LocalTransparencyModifier = true, 0
            copy.Parent = copies
        end
    end
    if copies:FindFirstChildWhichIsA("BasePart") then return copies end
    copies:Destroy()
end

local gunPictures, handsPicture, handsFromCharacter = {}, nil, false
local function takePictures(viewModel, gun)
    if active[viewModel] then return end -- already restyled
    if not gunPictures[gun] then gunPictures[gun] = copyParts(viewModel, false) end
    if not handsPicture or handsFromCharacter then
        local hands = copyParts(viewModel, true)
        if hands then handsPicture, handsFromCharacter = hands, false end
    end
end

local function gunOf(viewModel)
    return gunFromName(viewModel.Name, Catalog) or viewModel.Name
end

-- your own body's arms, for places where the game shows no viewmodel
local function updateCharacterHands(character)
    local state = active[character]
    if state and state.Version ~= configVersion then
        releaseViewModel(character)
        state = nil
    end
    if not state then
        state = { Version = configVersion, Undo = {}, Seen = {}, Hidden = {}, Followers = {}, Hands = 0 }
        active[character] = state
    end
    for _, part in ipairs(character:GetDescendants()) do
        if not state.Seen[part] and part:IsA("BasePart") and isHandPart(part, character) then
            state.Seen[part] = true
            state.Hands += 1
            stylePart(state, part, Config.Hands)
        end
    end
    keepChanges(state)
end

local misfits = {}
local function updateViewModel(viewModel)
    local state = active[viewModel]
    if state and state.Version ~= configVersion then
        releaseViewModel(viewModel)
        state = nil
    end
    local gun = state and state.Gun
    if not state then
        gun = gunOf(viewModel)
        takePictures(viewModel, gun)
        if not Catalog.SkinsByGun[gun] then seenGuns[gun] = true end
        state = { Gun = gun, Version = configVersion, Undo = {}, Seen = {}, Hidden = {}, Followers = {}, Hands = 0 }
        active[viewModel] = state
        local setup = Config.Guns[gun]
        local skinModel = setup and setup.Skin and modelOf(setup.Skin)
        if skinModel then
            state.Overlay, state.Followers = buildOverlay(viewModel, skinModel)
            if state.Overlay then
                for copy in pairs(state.Followers) do stylePart(state, copy, setup) end
                state.Overlay.Parent = viewModel
            else
                state.Followers = {}
                if not misfits[setup.Skin] then
                    misfits[setup.Skin] = true
                    Library:Notify(("%s does not fit the %s model, so the normal look is kept"):format(setup.Skin, gun), 6)
                end
            end
        end
    end
    local setup = Config.Guns[gun] or Config.Guns[ALL_GUNS]
    local handsStyled = Config.Hands.Type ~= ORIGINAL or Config.Hands.Color ~= nil
    -- parts can be added after the viewmodel appears, so every pass handles the ones not seen yet
    for _, object in ipairs(viewModel:GetDescendants()) do
        if not state.Seen[object] and not (state.Overlay and object:IsDescendantOf(state.Overlay)) then
            state.Seen[object] = true
            if object:IsA("BasePart") then
                if isHandPart(object, viewModel) then
                    state.Hands += 1
                    stylePart(state, object, Config.Hands)
                elseif state.Overlay then
                    state.Hidden[object] = true
                elseif setup then
                    stylePart(state, object, setup)
                end
            elseif object:IsA("Decal") and state.Overlay and not isHandPart(object, viewModel) then
                state.Hidden[object] = true
            elseif object:IsA("Shirt") and handsStyled then
                change(state, object, "ShirtTemplate", "")
            end
        end
    end
    keepChanges(state)
end

local function releaseAll()
    for viewModel in pairs(table.clone(active)) do releaseViewModel(viewModel) end
end

local function updateSkins()
    local live = {}
    for _, viewModel in ipairs(liveViewModels()) do
        live[viewModel] = true
        updateViewModel(viewModel)
    end
    if LP.Character then
        live[LP.Character] = true
        updateCharacterHands(LP.Character)
    end
    for viewModel in pairs(table.clone(active)) do
        if not live[viewModel] then releaseViewModel(viewModel) end
    end
end

local conns, running = {}, true
table.insert(conns, RunService.RenderStepped:Connect(function()
    for _, state in pairs(active) do
        for object in pairs(state.Hidden) do object.LocalTransparencyModifier = 1 end
        -- when the game hides the gun (scoping), hide the skin with it
        for copy, follow in pairs(state.Followers) do
            copy.LocalTransparencyModifier = (follow.WasVisible and follow.Part.Transparency >= 1) and 1 or 0
        end
    end
end))
task.spawn(function()
    local lastError
    while running do
        if Config.Enabled then
            local ok, err = pcall(updateSkins)
            if not ok and err ~= lastError then
                lastError = err
                Library:Notify("Skin changer error: " .. tostring(err), 8)
            end
        end
        task.wait(0.1)
    end
end)

---------------------------------------------------------------- skin changer: editor panel
local BLACK, CELL = Library.MainColor, Color3.fromRGB(18, 18, 24)
local TEXT, DIM = Color3.fromRGB(240, 243, 255), Color3.fromRGB(135, 140, 165)

local function make(class, properties, parent)
    local object = Instance.new(class)
    if object:IsA("GuiObject") then object.BorderSizePixel = 0 end
    if object:IsA("TextLabel") or object:IsA("TextButton") then
        object.Font, object.TextSize, object.TextColor3 = Library.Font, 14, TEXT
    end
    if object:IsA("TextButton") then object.AutoButtonColor = false end
    for property, value in pairs(properties) do object[property] = value end
    object.Parent = parent
    return object
end
local function outline(object, color)
    return make("UIStroke", { Color = color, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, object)
end
local function redBlue(object)
    return make("UIGradient", { Color = ColorSequence.new(RED, BLUE) }, object)
end

local panelGui = make("ScreenGui", { Name = "LinoriaPackSkins", ResetOnSpawn = false, DisplayOrder = 1000,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, Library.ScreenGui.Parent)
local panelW, panelH = math.min(680, viewport.X - 16), math.clamp(usableHeight - 16, 200, 440)
local HEADER, PAD = 34, 6
local sideW = math.floor(math.clamp(panelW * 0.23, 84, 150))
local styleW = math.floor(math.clamp(panelW * 0.32, 128, 210))
local bodyH = panelH - HEADER - PAD * 2

local Panel = make("Frame", { BackgroundColor3 = BLACK, Active = true, Visible = false,
    Position = UDim2.new(0.5, -panelW / 2, 0.5, -panelH / 2), Size = UDim2.fromOffset(panelW, panelH) }, panelGui)
outline(Panel, RED)
redBlue(make("Frame", { BackgroundColor3 = Color3.new(1, 1, 1), Position = UDim2.fromOffset(0, HEADER - 2),
    Size = UDim2.new(1, 0, 0, 2) }, Panel))
Library:MakeDraggable(Panel, HEADER)

local function button(text, position, size, parent, callback)
    local object = make("TextButton", { Text = text, Position = position, Size = size, BackgroundColor3 = CELL,
        TextTruncate = Enum.TextTruncate.AtEnd }, parent)
    local border = outline(object, Library.OutlineColor)
    object.Activated:Connect(callback)
    return object, border
end

local function scroller(position, size, parent)
    return make("ScrollingFrame", { BackgroundTransparency = 1, Position = position, Size = size, CanvasSize = UDim2.new(),
        AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y,
        ScrollBarThickness = 5, ScrollBarImageColor3 = RED }, parent)
end

local gunScroll = scroller(UDim2.fromOffset(PAD, HEADER + PAD), UDim2.fromOffset(sideW, bodyH), Panel)
make("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, gunScroll)
local skinW = panelW - sideW - styleW - PAD * 4
local skinScroll = scroller(UDim2.fromOffset(sideW + PAD * 2, HEADER + PAD), UDim2.fromOffset(skinW, bodyH), Panel)
local columns = math.max(1, math.floor((skinW - 4) / 92))
make("UIGridLayout", { CellPadding = UDim2.fromOffset(4, 4), SortOrder = Enum.SortOrder.LayoutOrder,
    CellSize = UDim2.fromOffset(math.floor((skinW - 6 - (columns - 1) * 4) / columns), 88) }, skinScroll)
local emptyNote = make("TextLabel", { BackgroundTransparency = 1, TextWrapped = true, TextColor3 = DIM, Visible = false,
    Position = skinScroll.Position, Size = UDim2.fromOffset(skinW, 90) }, Panel)

local handsView = make("Frame", { BackgroundColor3 = CELL, Visible = false, Position = UDim2.fromOffset(PAD, HEADER + PAD),
    Size = UDim2.fromOffset(sideW + skinW + PAD, bodyH) }, Panel)
outline(handsView, Library.OutlineColor)
local handsNote = make("TextLabel", { BackgroundTransparency = 1, TextWrapped = true, TextSize = 13, ZIndex = 2,
    Position = UDim2.new(0, 4, 1, -40), Size = UDim2.new(1, -8, 0, 36) }, handsView)
local FOOTER = 66
local styleX = panelW - styleW - PAD
local styleScroll = scroller(UDim2.fromOffset(styleX, HEADER + PAD), UDim2.fromOffset(styleW, bodyH - FOOTER), Panel)

local editing = "Guns" -- or "Hands"
local selectedGun = ALL_GUNS
local draft = newStyle()
local refresh

-- 3D preview of a model; it is copied, so the source is never moved
local function addModelPicture(parent, model, size, style)
    local preview = copyParts(model, false)
    if model == handsPicture then
        preview = model:Clone()
        local unused = { Undo = {} }
        for _, part in ipairs(preview:GetChildren()) do stylePart(unused, part, style) end
    end
    if not preview then return end
    local view = make("ViewportFrame", { BackgroundTransparency = 1, Size = size, Ambient = Color3.fromRGB(190, 190, 200),
        LightColor = Color3.new(1, 1, 1), LightDirection = Vector3.new(-1, -1, -1) }, parent)
    preview.Parent = view
    local center, extents = preview:GetBoundingBox()
    local camera = make("Camera", { FieldOfView = 40 }, view)
    -- look from the side: along the shorter horizontal axis
    local side = extents.X < extents.Z and Vector3.xAxis or Vector3.zAxis
    local distance = math.max(extents.X, extents.Y, extents.Z) * 1.2 + math.min(extents.X, extents.Z) / 2
    camera.CFrame = CFrame.lookAt(center.Position + center:VectorToWorldSpace(side * distance + Vector3.yAxis * extents.Y * 0.2), center.Position)
    view.CurrentCamera = camera
    return view
end

local IMAGE_TIMEOUT = 4
-- the 3D preview shows right away and the game's own icon replaces it once that has really loaded
local function addPicture(parent, name, height)
    local size = UDim2.new(1, 0, 0, height)
    local model = modelOf(name) or Catalog.Previews[plainName(name)] or gunPictures[name]
    local view = model and addModelPicture(parent, model, size)
    local image = imageOf(name)
    if image then
        local icon = make("ImageLabel", { BackgroundTransparency = 1, Image = image, ScaleType = Enum.ScaleType.Fit, Size = size }, parent)
        task.spawn(function()
            local thumbnail = image:match("^rbxassetid://(%d+)$")
            local deadline = os.clock() + IMAGE_TIMEOUT
            while icon.Parent and not icon.IsLoaded do
                if os.clock() > deadline then
                    if not thumbnail then break end
                    -- decal ids do not load directly, their thumbnail does
                    icon.Image = ("rbxthumb://type=Asset&id=%s&w=150&h=150"):format(thumbnail)
                    thumbnail, deadline = nil, os.clock() + IMAGE_TIMEOUT
                end
                task.wait(0.1)
            end
            if view and icon.Parent and icon.IsLoaded then view.Visible = false end
        end)
    elseif not view then
        make("TextLabel", { BackgroundTransparency = 1, Text = "no picture", TextSize = 11, TextColor3 = DIM, Size = size }, parent)
    end
end

local function clearCells(parent)
    for _, child in ipairs(parent:GetChildren()) do
        if child:IsA("TextButton") then child:Destroy() end
    end
end

local function ownArms()
    return LP.Character and copyParts(LP.Character, true)
end

local shownHands
local function showHands()
    if shownHands then
        shownHands:Destroy()
        shownHands = nil
    end
    if not handsPicture then
        handsPicture = ownArms()
        handsFromCharacter = handsPicture ~= nil
    end
    if handsPicture then shownHands = addModelPicture(handsView, handsPicture, UDim2.new(1, 0, 1, -44), draft) end
    handsNote.Text = handsPicture and "Preview. Press Set hands to use it." or "No hands in view yet. Hold a gun and open this again."
end

local gunBorders, skinBorders = {}, {}
local function paint()
    for gun, border in pairs(gunBorders) do border.Color = gun == selectedGun and RED or Library.OutlineColor end
    for skin, border in pairs(skinBorders) do border.Color = skin == (draft.Skin or "") and RED or Library.OutlineColor end
end

local function buildSkins()
    clearCells(skinScroll)
    table.clear(skinBorders)
    local skins = Catalog.SkinsByGun[selectedGun]
    emptyNote.Visible = editing == "Guns" and skins == nil
    emptyNote.Text = selectedGun == ALL_GUNS
        and (Catalog.Problem and ("Skins are not available: " .. Catalog.Problem .. ".\nType, color and transparency still work.")
            or "Type, color and transparency for every gun without its own setting.\nPick a gun on the left for skins.")
        or "No skins were found for this gun."
    if not skins then return end
    local function cell(index, name, title, usable)
        local object, border = button("", UDim2.new(), UDim2.new(), skinScroll, function()
            if not usable then
                Library:Notify(name .. " has no model in the game files that are loaded", 4)
                return
            end
            draft.Skin = name ~= "" and name or nil
            paint()
        end)
        object.LayoutOrder, object.ClipsDescendants = index, true
        make("TextLabel", { BackgroundTransparency = 1, Text = title, TextSize = 12, TextTruncate = Enum.TextTruncate.AtEnd,
            TextColor3 = usable and TEXT or DIM, Position = UDim2.new(0, 2, 1, -18), Size = UDim2.new(1, -4, 0, 16) }, object)
        skinBorders[name] = border
        return object
    end
    addPicture(cell(0, "", "Default", true), selectedGun, 68)
    for index, skin in ipairs(skins) do
        addPicture(cell(index, skin, skin, modelOf(skin) ~= nil), skin, 68)
    end
end

local function buildGuns()
    clearCells(gunScroll)
    table.clear(gunBorders)
    for index, gun in ipairs(gunList()) do
        local object, border = button("", UDim2.new(), UDim2.new(1, -5, 0, gun == ALL_GUNS and 30 or 58), gunScroll, function()
            selectedGun = gun
            draft = table.clone(Config.Guns[gun] or newStyle())
            buildSkins()
            refresh()
        end)
        object.LayoutOrder, object.ClipsDescendants = index, true
        if gun ~= ALL_GUNS then addPicture(object, gun, 40) end
        make("TextLabel", { BackgroundTransparency = 1, Text = gun, TextSize = 12, TextTruncate = Enum.TextTruncate.AtEnd,
            Position = UDim2.new(0, 2, 1, -(gun == ALL_GUNS and 23 or 18)), Size = UDim2.new(1, -4, 0, 16) }, object)
        gunBorders[gun] = border
    end
end

-- style column; transparency and color come first so they are visible on a phone without scrolling
local y = 0
local function caption(text)
    local label = make("TextLabel", { BackgroundTransparency = 1, Text = text, TextXAlignment = Enum.TextXAlignment.Left,
        Position = UDim2.fromOffset(2, y), Size = UDim2.new(1, -8, 0, 18) }, styleScroll)
    y += 20
    return label
end

local function slider(text, maximum, onChange)
    local label = caption(text)
    local bar = make("Frame", { BackgroundColor3 = Color3.new(1, 1, 1), Active = true, Position = UDim2.fromOffset(1, y),
        Size = UDim2.new(1, -9, 0, 20) }, styleScroll)
    outline(bar, Library.OutlineColor)
    local gradient = make("UIGradient", {}, bar)
    local knob = make("Frame", { BackgroundColor3 = Color3.new(1, 1, 1), AnchorPoint = Vector2.new(0.5, 0.5),
        Size = UDim2.new(0, 6, 1, 6) }, bar)
    outline(knob, Color3.new(0, 0, 0))
    y += 30
    local object = { Gradient = gradient }
    function object.Show(value)
        knob.Position = UDim2.fromScale(value / maximum, 0.5)
        label.Text = ("%s: %d"):format(text, math.floor(value + 0.5))
    end
    bar.InputBegan:Connect(function(input)
        if not TouchPatch.Drag(input) then return end
        styleScroll.ScrollingEnabled = false
        while TouchPatch.Held(input) and Panel.Visible do
            local x = input.UserInputType == TOUCH and input.Position.X or UIS:GetMouseLocation().X
            local ratio = (x - bar.AbsolutePosition.X) / math.max(bar.AbsoluteSize.X, 1)
            onChange(math.clamp(ratio, 0, 1) * maximum)
            RunService.RenderStepped:Wait()
        end
        styleScroll.ScrollingEnabled = true
    end)
    return object
end

local hsv = { 0, 100, 100 } -- hue 0-360, saturation and brightness 0-100
local function setColor(index, value)
    hsv[index] = value
    draft.Color = Color3.fromHSV(math.min(hsv[1] / 360, 0.999), hsv[2] / 100, hsv[3] / 100):ToHex()
    refresh(true)
end
local transparency = slider("Transparency", 100, function(value)
    draft.Transparency = math.floor(value + 0.5)
    refresh(true)
end)
local hue = slider("Color", 360, function(value) setColor(1, value) end)
local typeBorders = {}
caption("Type")
for index, name in ipairs(TYPES) do
    local left = index % 2 == 1
    local _, border = button(name, UDim2.new(left and 0 or 0.5, left and 1 or 0, 0, y), UDim2.new(0.5, -5, 0, 26), styleScroll, function()
        draft.Type = name
        refresh()
    end)
    typeBorders[name] = border
    if not left or index == #TYPES then y += 30 end
end
y += 4

local saturation = slider("Saturation", 100, function(value) setColor(2, value) end)
local brightness = slider("Brightness", 100, function(value) setColor(3, value) end)
transparency.Gradient.Color = ColorSequence.new(BLUE, BLACK)
local rainbow = {}
for step = 0, 6 do table.insert(rainbow, ColorSequenceKeypoint.new(step / 6, Color3.fromHSV(math.min(step / 6, 0.999), 1, 1))) end
hue.Gradient.Color = ColorSequence.new(rainbow)
local colorButton = button("", UDim2.fromOffset(1, y), UDim2.new(1, -9, 0, 26), styleScroll, function()
    draft.Color = nil
    refresh()
end)

local setButton = make("TextButton", { BackgroundColor3 = Color3.new(1, 1, 1), Text = "", TextSize = 16,
    Position = UDim2.fromOffset(styleX, panelH - PAD - 30), Size = UDim2.fromOffset(styleW, 30) }, Panel)
redBlue(setButton)
-- the gradient also tints a button's own text, so the caption is a separate label
local setCaption = make("TextLabel", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), TextSize = 16 }, setButton)
button("Reset", UDim2.fromOffset(styleX, panelH - PAD - 60), UDim2.fromOffset(styleW, 26), Panel, function()
    draft = newStyle()
    refresh()
end)

local _, gunsBorder, handsBorder
function refresh(keepSliders)
    if not keepSliders then
        local h, s, v = Color3.fromHex(draft.Color or "ff2337"):ToHSV()
        hsv = { h * 360, s * 100, v * 100 }
    end
    for name, border in pairs(typeBorders) do border.Color = name == draft.Type and RED or Library.OutlineColor end
    hue.Show(hsv[1])
    saturation.Show(hsv[2])
    brightness.Show(hsv[3])
    transparency.Show(draft.Transparency)
    local full = Color3.fromHSV(math.min(hsv[1] / 360, 0.999), 1, 1)
    saturation.Gradient.Color = ColorSequence.new(Color3.new(1, 1, 1), full)
    brightness.Gradient.Color = ColorSequence.new(Color3.new(0, 0, 0), full)
    colorButton.Text = draft.Color and "Use original color" or "Original color"
    colorButton.TextColor3 = draft.Color and Color3.fromHex(draft.Color) or DIM
    setCaption.Text = editing == "Hands" and "Set hands" or "Set"
    gunsBorder.Color = editing == "Guns" and RED or Library.OutlineColor
    handsBorder.Color = editing == "Hands" and RED or Library.OutlineColor
    paint()
    if editing == "Hands" then showHands() end
end

local function switchTo(mode)
    editing = mode
    gunScroll.Visible, skinScroll.Visible, handsView.Visible = mode == "Guns", mode == "Guns", mode == "Hands"
    emptyNote.Visible = false
    if mode == "Hands" then
        draft = table.clone(Config.Hands)
    else
        draft = table.clone(Config.Guns[selectedGun] or newStyle())
        buildSkins()
    end
    refresh()
end

_, gunsBorder = button("Guns", UDim2.fromOffset(PAD, 4), UDim2.fromOffset(70, HEADER - 10), Panel, function() switchTo("Guns") end)
_, handsBorder = button("Hands", UDim2.fromOffset(PAD + 74, 4), UDim2.fromOffset(70, HEADER - 10), Panel, function() switchTo("Hands") end)

local mouseIconBefore
local function closePanel()
    if not Panel.Visible then return end
    Panel.Visible = false
    if mouseIconBefore ~= nil then UIS.MouseIconEnabled, mouseIconBefore = mouseIconBefore, nil end
end
local closeButton = button("X", UDim2.fromOffset(panelW - PAD - 30, 4), UDim2.fromOffset(30, HEADER - 10), Panel, function()
    closePanel()
    task.spawn(Library.Toggle, Library, true)
end)
closeButton.Modal = true -- frees the mouse that Rivals locks in first person

local skinToggle
local function openPanel(mode)
    if Catalog.Skins == 0 then scanCatalog() end
    for _, viewModel in ipairs(liveViewModels()) do takePictures(viewModel, gunOf(viewModel)) end
    task.spawn(Library.Toggle, Library, false)
    if mouseIconBefore == nil then mouseIconBefore = UIS.MouseIconEnabled end
    UIS.MouseIconEnabled = true
    buildGuns()
    switchTo(mode)
    Panel.Visible = true
end

setButton.Activated:Connect(function()
    if editing == "Hands" then
        Config.Hands = table.clone(draft)
    else
        local style = table.clone(draft)
        local isDefault = style.Type == ORIGINAL and style.Transparency == 0 and not style.Color and not style.Skin
        Config.Guns[selectedGun] = if isDefault then nil else style
    end
    saveConfig()
    if not Config.Enabled then skinToggle:SetValue(true) end
    if editing == "Guns" then
        Library:Notify(selectedGun .. " set: " .. (draft.Skin or draft.Type), 2)
        return
    end
    pcall(updateSkins)
    local hands, body = 0, 0
    for model, state in pairs(active) do
        if model == LP.Character then body = state.Hands else hands += state.Hands end
    end
    local message = hands > 0 and ("Hands set (%d parts)"):format(hands)
        or "Saved, but there are no hands in view. Hold a gun; if they still do not change, send me Settings > Copy game report"
    handsNote.Text = message
    Library:Notify(message .. (hands == 0 and body > 0 and (" (your character's arms: %d parts)"):format(body) or ""), hands > 0 and 2 or 7)
end)

---------------------------------------------------------------- report of what the game really contains
local function buildReport()
    local out = { ("PlaceId %s, PlaceVersion %s"):format(tostring(game.PlaceId), tostring(game.PlaceVersion)),
        ("Guns %d, skins %d, with model %d, problem: %s"):format(#Catalog.Guns, Catalog.Skins, Catalog.WithModel, tostring(Catalog.Problem)) }
    local function tree(object, depth, maxDepth)
        table.insert(out, ("  "):rep(depth) .. object.ClassName .. " " .. object.Name)
        if depth >= maxDepth then return end
        for index, child in ipairs(object:GetChildren()) do
            if index > 40 then table.insert(out, ("  "):rep(depth + 1) .. "...") break end
            tree(child, depth + 1, maxDepth)
        end
    end
    local module = findModule(LIBRARY_MODULE)
    if module then
        table.insert(out, "\n== " .. module:GetFullName())
        local ok, library = readModule(module)
        if ok then
            local kinds, seen = {}, {}
            local function walk(node, path, depth)
                if seen[node] or depth > 4 then return end
                seen[node] = true
                local kind = rawget(node, "Type")
                if type(kind) == "string" then
                    kinds[kind] = (kinds[kind] or 0) + 1
                    if kinds[kind] <= 2 then
                        table.insert(out, "entry " .. path)
                        for key, value in pairs(node) do table.insert(out, ("    %s = %s"):format(tostring(key), tostring(value))) end
                    end
                    return
                end
                for key, value in pairs(node) do
                    if depth == 0 then table.insert(out, ("field %s: %s"):format(tostring(key), type(value))) end
                    if type(value) == "table" then walk(value, path .. "." .. tostring(key), depth + 1) end
                end
            end
            walk(library, "library", 0)
            for kind, count in pairs(kinds) do table.insert(out, ("type %s: %d"):format(kind, count)) end
        else
            table.insert(out, "require failed: " .. tostring(library))
        end
    end
    for _, root in ipairs(assetRoots()) do
        for _, object in ipairs(root:GetDescendants()) do
            if isViewModelContainer(object) then
                table.insert(out, "\n== assets " .. object:GetFullName())
                tree(object, 0, 3)
            end
        end
    end
    for _, viewModel in ipairs(liveViewModels()) do
        table.insert(out, "\n== live " .. viewModel:GetFullName())
        tree(viewModel, 0, 4)
    end
    return table.concat(out, "\n")
end

---------------------------------------------------------------- tabs
loadConfig()
local Tabs = {}
for _, name in ipairs({ "HVH", "Main", "Visuals", "Settings" }) do Tabs[name] = Window:AddTab(name) end
Tabs.HVH:AddLeftGroupbox("HVH")
Tabs.Main:AddLeftGroupbox("Main")

local SkinBox = Tabs.Visuals:AddLeftGroupbox("Skin changer")
skinToggle = SkinBox:AddToggle("SkinChanger", { Text = "Skin changer", Default = false })
SkinBox:AddButton("Edit guns", function() openPanel("Guns") end)
SkinBox:AddButton("Edit hands", function() openPanel("Hands") end)
local statusLabel = SkinBox:AddLabel("Turn it on to unlock every skin on your screen.", true)

skinToggle:OnChanged(function(enabled)
    Config.Enabled = enabled
    if enabled then
        local catalog = scanCatalog()
        statusLabel:SetText(catalog.Problem and ("Skins: " .. catalog.Problem .. ". Type, color and hands still work.")
            or ("%d skins unlocked for %d guns."):format(catalog.WithModel, #catalog.Guns))
    else
        releaseAll()
        statusLabel:SetText("Turn it on to unlock every skin on your screen.")
    end
    saveConfig()
end)

local MenuBox = Tabs.Settings:AddLeftGroupbox("Menu")
MenuBox:AddLabel("Menu key"):AddKeyPicker("MenuKeybind", { Default = "RightShift", NoUI = true, Text = "Menu key" })
Library.ToggleKeybind = Library.Options.MenuKeybind
local queueTeleport = queue_on_teleport or (syn and syn.queue_on_teleport) or (fluxus and fluxus.queue_on_teleport)
local autoRun = MenuBox:AddToggle("AutoRun", { Text = "Run again after teleport", Default = queueTeleport ~= nil, Disabled = queueTeleport == nil })
MenuBox:AddButton("Copy game report", function()
    if Catalog.Skins == 0 then scanCatalog() end
    local ok, report = pcall(buildReport)
    if not ok then Library:Notify("Report failed: " .. tostring(report), 8) return end
    local places = {}
    if setclipboard and pcall(setclipboard, report) then table.insert(places, "clipboard") end
    if writefile then
        if makefolder and not (isfolder and isfolder(FOLDER)) then pcall(makefolder, FOLDER) end
        if pcall(writefile, REPORT_FILE, report) then table.insert(places, "workspace/" .. REPORT_FILE) end
    end
    Library:Notify(#places > 0 and ("Report saved to " .. table.concat(places, " and ")) or "This executor cannot copy or write files", 6)
end)
MenuBox:AddButton("Unload", function() Library:Unload() end)

-- matches can be separate places; the queued loader keeps the skins on there too
local queued = false
table.insert(conns, LP.OnTeleport:Connect(function(state)
    if queued or state ~= Enum.TeleportState.Started or not autoRun.Value then return end
    queued = pcall(queueTeleport, LOADER)
end))

if Config.Enabled then task.spawn(skinToggle.SetValue, skinToggle, true) end

---------------------------------------------------------------- unload
Library:OnUnload(function()
    running = false
    for _, conn in ipairs(conns) do conn:Disconnect() end
    releaseAll()
    closePanel()
    panelGui:Destroy()
    for _, picture in pairs(gunPictures) do picture:Destroy() end
    if handsPicture then handsPicture:Destroy() end
    genv.LinoriaPackUnload = nil
end)
genv.LinoriaPackUnload = function() Library:Unload() end

if #failedPatches > 0 then
    Library:Notify("Touch patches not applied: " .. table.concat(failedPatches, ", "), 10)
end

return Library, Window, Tabs
