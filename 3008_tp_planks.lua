-- 3008 | small draggable "TP Planks" button
-- Pulls every Part/Model whose name contains PLANK_PATTERN to the player over DURATION seconds.
-- PLANK_PATTERNS is an assumption (not measured on the live game): check the real name in Dex and edit the list if needed.

local PLANK_PATTERNS = { "plank", "pallet" }  -- case-insensitive substrings of the object's Name (the item in the screenshot is a wooden pallet; real name unconfirmed)
local DURATION      = 3         -- seconds the pull runs
local DIST_FRONT    = 7         -- studs in front of you where planks land

local Players    = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS        = game:GetService("UserInputService")
local lp         = Players.LocalPlayer

local parentGui = (gethui and gethui()) or game:GetService("CoreGui")
local ok = pcall(function() return parentGui.Name end)
if not ok then parentGui = lp:WaitForChild("PlayerGui") end

local old = parentGui:FindFirstChild("TPPlanksGui")
if old then old:Destroy() end

local gui = Instance.new("ScreenGui")
gui.Name = "TPPlanksGui"
gui.ResetOnSpawn = false
gui.Parent = parentGui

local btn = Instance.new("TextButton")
btn.Size = UDim2.fromOffset(86, 26)
btn.Position = UDim2.new(0, 20, 0.5, 0)
btn.BackgroundColor3 = Color3.fromRGB(35, 35, 40)
btn.BorderSizePixel = 0
btn.TextColor3 = Color3.new(1, 1, 1)
btn.Font = Enum.Font.GothamBold
btn.TextSize = 13
btn.Text = "TP Planks"
btn.AutoButtonColor = true
btn.Parent = gui
Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 6)

local function isPlankName(inst)
    local n = string.lower(inst.Name)
    for _, pat in ipairs(PLANK_PATTERNS) do
        if string.find(n, pat, 1, true) then return true end
    end
    return false
end

-- diagnostic when nothing matches: distinct names of the objects closest to you, so the real plank name can be read
local function printNearbyNames(root)
    local best = {}
    for _, inst in ipairs(workspace:GetDescendants()) do
        if inst:IsA("MeshPart") or inst:IsA("Model") or inst:IsA("UnionOperation") then
            local ok3, pos = pcall(function()
                return inst:IsA("Model") and inst:GetPivot().Position or inst.Position
            end)
            if ok3 then
                local d = (pos - root.Position).Magnitude
                if not best[inst.Name] or d < best[inst.Name] then best[inst.Name] = d end
            end
        end
    end
    local list = {}
    for name, d in pairs(best) do list[#list + 1] = { name, d } end
    table.sort(list, function(a, b) return a[2] < b[2] end)
    print("[TP Planks] 0 matches. Nearest distinct object names:")
    for i = 1, math.min(60, #list) do
        print(("  %s  (%d studs)"):format(list[i][1], math.floor(list[i][2])))
    end
end

local function collectPlanks()
    local matched, set = {}, {}
    for _, inst in ipairs(workspace:GetDescendants()) do
        if (inst:IsA("BasePart") or inst:IsA("Model")) and isPlankName(inst) then
            local isChar = false
            for _, p in ipairs(Players:GetPlayers()) do
                if p.Character and inst:IsDescendantOf(p.Character) then isChar = true break end
            end
            if not isChar then
                matched[#matched + 1] = inst
                set[inst] = true
            end
        end
    end
    -- keep only top-level matches (a part inside a matched plank Model is moved with the Model)
    local result = {}
    for _, inst in ipairs(matched) do
        local p, nested = inst.Parent, false
        while p and p ~= workspace do
            if set[p] then nested = true break end
            p = p.Parent
        end
        if not nested then result[#result + 1] = inst end
    end
    return result
end

local busy = false
local function pullPlanks()
    if busy then return end
    local char = lp.Character
    local root = char and char:FindFirstChild("HumanoidRootPart")
    if not root then btn.Text = "no char" task.wait(1) btn.Text = "TP Planks" return end

    local planks = collectPlanks()
    if #planks == 0 then
        btn.Text = "0 found"
        printNearbyNames(root)
        task.wait(1.2)
        btn.Text = "TP Planks"
        return
    end

    -- locator: every plank's full path and its distance from you, printed to the console (F9 / executor output)
    print(("[TP Planks] %d match(es) for '%s':"):format(#planks, table.concat(PLANK_PATTERNS, ", ")))
    for _, inst in ipairs(planks) do
        local ok2, pos = pcall(function()
            return inst:IsA("Model") and inst:GetPivot().Position or inst.Position
        end)
        local studs = ok2 and math.floor((pos - root.Position).Magnitude) or -1
        print(("  %s  (%d studs)"):format(inst:GetFullName(), studs))
    end

    busy = true
    btn.Text = "..." .. #planks
    local t0 = os.clock()
    local conn
    conn = RunService.Heartbeat:Connect(function()
        if os.clock() - t0 >= DURATION or not root.Parent then
            conn:Disconnect()
            busy = false
            btn.Text = "TP Planks"
            return
        end
        local base = root.CFrame * CFrame.new(0, 0, -DIST_FRONT)
        for i, inst in ipairs(planks) do
            if inst.Parent then
                -- spiral spread so planks do not stack in one point
                local ang = i * 2.399963
                local rad = 1 + math.sqrt(i) * 0.9
                local target = base * CFrame.new(math.cos(ang) * rad, 1 + (i % 3) * 0.6, math.sin(ang) * rad)
                pcall(function()
                    if inst:IsA("Model") then
                        inst:PivotTo(target)
                    else
                        inst.CFrame = target
                        inst.AssemblyLinearVelocity = Vector3.zero
                        inst.AssemblyAngularVelocity = Vector3.zero
                    end
                end)
            end
        end
    end)
end

-- dragging (mouse + touch); a press without movement counts as a click
local dragging, moved, dragStart, startPos = false, false, nil, nil
btn.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragging, moved = true, false
        dragStart, startPos = input.Position, btn.Position
        input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End then
                dragging = false
                if not moved then task.spawn(pullPlanks) end
            end
        end)
    end
end)
UIS.InputChanged:Connect(function(input)
    if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
        local d = input.Position - dragStart
        if d.Magnitude > 4 then moved = true end
        if moved then
            btn.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
        end
    end
end)
