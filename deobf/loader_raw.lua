local _DEOBF_NOTICE = "This is only the Loader which has no value, so you wasted your time"
local function __lpFatal(err)
    local firstLine = string.match(tostring(err), "^[^\r\n]*") or ""
    local text = "LuaProtect could not start: " .. string.sub(firstLine, 1, 220) .. " - please re-execute the script."
    pcall(warn, "[LuaProtect] " .. text)
    pcall(function()
        local parent = nil
        if gethui then pcall(function() parent = gethui() end) end
        parent = parent or game:GetService("CoreGui")
        local gui = Instance.new("ScreenGui")
        gui.Name = "LuaProtectFatal"
        gui.ResetOnSpawn = false
        gui.DisplayOrder = 30
        local box = Instance.new("TextLabel")
        box.AnchorPoint = Vector2.new(1, 1)
        box.Position = UDim2.new(1, -16, 1, -16)
        box.Size = UDim2.new(0, 340, 0, 0)
        box.AutomaticSize = Enum.AutomaticSize.Y
        box.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
        box.TextColor3 = Color3.fromRGB(255, 120, 120)
        box.TextWrapped = true
        box.TextXAlignment = Enum.TextXAlignment.Left
        box.TextSize = 14
        box.Font = Enum.Font.Code
        box.Text = text
        box.Parent = gui
        gui.Parent = parent
        task.delay(15, function() gui:Destroy() end)
    end)
end
local __lpOk, __lpErr = xpcall(function()
local LP_T0 = os.clock()
local LP_TIMING = false
pcall(function() LP_TIMING = getgenv and getgenv().LUAPROTECT_TIMING == true or false end)
local function safeGenv()
    if not getgenv then return nil end
    local ok, g = pcall(getgenv)
    if ok and type(g) == "table" then return g end
    return nil
end
local _FENV_USABLE = nil
local function safeFenv(level)
    if not getfenv then return nil, "sandboxed" end
    if _FENV_USABLE == false then return nil, "sandboxed" end
    local lvl = level or 1
    local ok, env = pcall(getfenv, lvl)
    if not ok then
        local msg = tostring(env):lower()
        if lvl > 1 and msg:find("invalid level", 1, true) then
            return nil, "range"
        end
        _FENV_USABLE = false
        return nil, "sandboxed"
    end
    _FENV_USABLE = true
    if type(env) == "table" then return env, "ok" end
    return nil, "ok"
end
local _lpGenv0 = safeGenv()
local LP_LS0 = loadstring or (_lpGenv0 and _lpGenv0.loadstring)
local LP_LOAD0 = load or (_lpGenv0 and _lpGenv0.load)
local LP_COMPILE = LP_LS0 or LP_LOAD0 or loadstring or load
local function closureLooksHooked(fn)
    if type(fn) ~= "function" then return false end
    local okL, isL = pcall(function() return islclosure ~= nil and islclosure(fn) end)
    if okL and isL == true then return true, "islclosure" end
    local okC, isC = pcall(function()
        if iscclosure == nil then return nil end
        return iscclosure(fn)
    end)
    if okC and isC == false then return true, "iscclosure=false" end
    return false
end
local function detectTamper()
    local flagged, reason = false, nil
    pcall(function()
        local hooked, why = closureLooksHooked(LP_COMPILE)
        if hooked then flagged, reason = true, why end
    end)
    return flagged, reason
end
local LP_MARKS, LP_TRACE, LP_PERF_SENT = {}, {}, false
local LP_NET = { tries = 0, netMs = 0, keyMs = 0 }
local LP_DEC = { ms = 0 }
LP_DEC.gc = function()
    pcall(task.spawn, function()
        for _ = 1, 40 do
            local ok, done = pcall(collectgarbage, "step", 64)
            if not ok or done then break end
            task.wait()
        end
    end)
end
local function lpMark(label)
    local ms = (os.clock() - LP_T0) * 1000
    if LP_MARKS[label] == nil then LP_MARKS[label] = ms end
    if #LP_TRACE < 24 then LP_TRACE[#LP_TRACE + 1] = { label, ms } end
    if LP_TIMING then
        local kb = 0
        pcall(function() kb = collectgarbage("count") end)
        local line = string.format("[LuaProtect] %-20s %8.1f ms  heap %7.1f MB", label, ms, kb / 1024)
        print(line)
        pcall(function()
            if not appendfile then return end
            if isfile and not isfile("luaprotect-timing.txt") and writefile then writefile("luaprotect-timing.txt", "") end
            appendfile("luaprotect-timing.txt", line .. "\n")
        end)
    end
end
local LP_FRAMES = { base = {}, n = 0, last = os.clock(), win = nil, conn = nil }
pcall(function()
    LP_FRAMES.conn = game:GetService("RunService").Heartbeat:Connect(function()
        local now = os.clock()
        local dt = (now - LP_FRAMES.last) * 1000
        LP_FRAMES.last = now
        local win = LP_FRAMES.win
        if win then return win(dt, now) end
        local b = math.min(100, math.floor(dt / 2))
        LP_FRAMES.base[b] = (LP_FRAMES.base[b] or 0) + 1
        LP_FRAMES.n = LP_FRAMES.n + 1
    end)
    task.delay(180, function()
        if not LP_FRAMES.win and LP_FRAMES.conn then LP_FRAMES.conn:Disconnect() end
    end)
end)
lpMark("setup 1")
local HttpService  = game:GetService("HttpService")
local jsonEncodeMethod = HttpService.JSONEncode
local function encodeJSON(data)
    if type(jsonEncodeMethod) == "function" then
        return jsonEncodeMethod(HttpService, data)
    end
    return HttpService:JSONEncode(data)
end
local TweenService = game:GetService("TweenService")
local CoreGui      = game:GetService("CoreGui")
local Players      = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer
if not LocalPlayer then
    while not Players.LocalPlayer do
        task.wait()
    end
    LocalPlayer = Players.LocalPlayer
end
local username = LocalPlayer.Name
local userId   = LocalPlayer.UserId
local placeId  = game.PlaceId
local jobId    = game.JobId
local gameId   = game.GameId
local _CFG = {}
pcall(function()
    _CFG = (typeof(_LP_CONFIG) == "table" and _LP_CONFIG)
        or (typeof(_LP_RUNNER_CONFIG) == "table" and _LP_RUNNER_CONFIG)
        or (typeof(getgenv) == "function" and getgenv()._LP_RUNNER_CONFIG)
        or (typeof(shared) == "table" and shared._LP_RUNNER_CONFIG)
        or (typeof(_G) == "table" and _G._LP_RUNNER_CONFIG)
        or (typeof(getrenv) == "function" and getrenv()._LP_RUNNER_CONFIG)
        or {}
end)
pcall(function() if typeof(getgenv) == "function" then getgenv()._LP_RUNNER_CONFIG = nil end end)
pcall(function() if typeof(shared) == "table" then shared._LP_RUNNER_CONFIG = nil end end)
pcall(function() if typeof(_G) == "table" then _G._LP_RUNNER_CONFIG = nil end end)
local function cfgv(name, ph)
    local marker = "{{" .. name .. "}}"
    local v = _CFG[name]
    if v ~= nil and v ~= "" and v ~= marker then return tostring(v) end
    if ph ~= nil and ph ~= "" and ph ~= marker then return ph end
    return nil
end
local HOST_URL = cfgv("HOST_URL", "https://exec.luaprotect.dev") or "https://exec.luaprotect.dev"
local WS_URL = cfgv("WS_URL", "wss://exec.luaprotect.dev/ws") or "wss://exec.luaprotect.dev/ws"
local WS_HOSTS, wsHostIndex, WS_SCHEME = {}, 1, "wss"
do
    local scheme, primary = WS_URL:match("^(wss?)://([^/:]+)")
    if scheme and primary and primary:match("%.luaprotect%.dev$") and not primary:find("staging", 1, true) then
        WS_SCHEME = scheme
        WS_HOSTS[1] = primary
        for _, h in ipairs({ "exec.luaprotect.dev", "api.luaprotect.dev", "cdn.luaprotect.dev" }) do
            if h ~= primary then WS_HOSTS[#WS_HOSTS + 1] = h end
        end
    end
end
local function rotateWsHost()
    if #WS_HOSTS < 2 then return end
    wsHostIndex = wsHostIndex % #WS_HOSTS + 1
    WS_URL = WS_SCHEME .. "://" .. WS_HOSTS[wsHostIndex] .. "/ws"
end
local SCRIPT_ID = cfgv("SCRIPT_ID", "Oj2byC2DuX_FMSx0") or ""
local SCRIPT_NAME = cfgv("SCRIPT_NAME", "Acid hvh") or ""
local IS_TELEPORT_RECONNECT = ((_CFG.CONTINUOUS_RECONNECT ~= nil and _CFG.CONTINUOUS_RECONNECT ~= "") and _CFG.CONTINUOUS_RECONNECT or "0") == "1"
local HANDOFF_RUNNER_ID = cfgv("HANDOFF_RUNNER_ID", "") or ""
local HANDOFF_KEY = cfgv("HANDOFF_KEY", "") or ""
local HANDOFF_RUN_ID = cfgv("HANDOFF_RUN_ID", "") or ""
local HANDOFF_SESSION_ID = cfgv("HANDOFF_SESSION_ID", "") or ""
local SECRET_KEY = cfgv("RUNNER_KEY", "9b5b11fbd962bbae5f0499b3e8242b4206653ec937e7c09004f5c2b4474f0914") or ""
local RUNNER_ID = cfgv("RUNNER_ID", "bca7c6e00ed55264ab634261797043cb") or ""
local KEY_FLOW_URL = cfgv("KEY_FLOW_URL", "") or ""
local DISCORD_INVITE = cfgv("DISCORD_INVITE", "") or ""
local label       = (SCRIPT_NAME ~= "" and SCRIPT_NAME ~= "Acid hvh") and SCRIPT_NAME or "Luaprotect"
local function getGuiParent()
    local parentGui = nil
    if gethui then
        pcall(function()
            local hui = gethui()
            if hui and hui.FindFirstChild then parentGui = hui end
        end)
    end
    if not parentGui then
        pcall(function()
            if CoreGui and CoreGui.FindFirstChild then parentGui = CoreGui end
        end)
    end
    if not parentGui then
        pcall(function()
            if LocalPlayer and LocalPlayer.FindFirstChild then
                parentGui = LocalPlayer:FindFirstChild("PlayerGui") or LocalPlayer:WaitForChild("PlayerGui", 5)
            end
        end)
    end
    return parentGui or CoreGui
end
local function cleanupExistingGui(name)
    pcall(function()
        local parents = {}
        if CoreGui then table.insert(parents, CoreGui) end
        if LocalPlayer then
            local pg = LocalPlayer:FindFirstChild("PlayerGui")
            if pg then table.insert(parents, pg) end
        end
        if gethui then
            pcall(function()
                local hui = gethui()
                if hui and hui ~= CoreGui then table.insert(parents, hui) end
            end)
        end
        for _, p in ipairs(parents) do
            local found = p:FindFirstChild(name)
            while found do
                found:Destroy()
                found = p:FindFirstChild(name)
            end
        end
    end)
end
cleanupExistingGui("LuaProtectKeyUI")
cleanupExistingGui("LuaProtectDiscordLink")
cleanupExistingGui("LuaProtectAnnouncementGui")
cleanupExistingGui("LuaProtectConsoleNotifications")
local announcementSerial = 0
local BQ = {} 
local BP = {} 
local showAdminAnnouncement = (function(title, message, duration, colorHex, prefix, verified, ask, broadcastId, poll)
    duration = tonumber(duration) or 8
    BQ.onResult = nil
    BP.onResult = nil
    announcementSerial = announcementSerial + 1
    local serial = announcementSerial
    task.spawn(function()
        local parentGui = getGuiParent()
        if not parentGui then return end
        cleanupExistingGui("LuaProtectAnnouncementGui")
        local screenGui = Instance.new("ScreenGui")
        screenGui.Name = "LuaProtectAnnouncementGui"
        screenGui.ResetOnSpawn = false
        screenGui.IgnoreGuiInset = true
        screenGui.DisplayOrder = 50
        pcall(function() if syn and syn.protect_gui then syn.protect_gui(screenGui) elseif protect_gui then protect_gui(screenGui) end end)
        screenGui.Parent = parentGui
        local fadeLayer = screenGui
        local layered = pcall(function()
            local group = Instance.new("CanvasGroup")
            group.Name = "AnnouncementFade"
            group.BackgroundTransparency = 1
            group.Size = UDim2.new(1, 0, 1, 0)
            group.GroupTransparency = 1
            group.Parent = screenGui
            fadeLayer = group
        end)
        layered = layered and fadeLayer ~= screenGui
        local function fadeTo(value, time)
            if layered then
                TweenService:Create(fadeLayer, TweenInfo.new(time, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
                    GroupTransparency = value
                }):Play()
            end
        end
        local nameColor = Color3.fromRGB(240, 65, 65)
        if type(colorHex) == "string" and #colorHex >= 6 then
            local cleanHex = colorHex:gsub("#", "")
            local r = tonumber(cleanHex:sub(1, 2), 16)
            local g = tonumber(cleanHex:sub(3, 4), 16)
            local b = tonumber(cleanHex:sub(5, 6), 16)
            if r and g and b then
                nameColor = Color3.fromRGB(r, g, b)
            end
        end
        local PANEL = Color3.fromRGB(20, 20, 25)
        local OPTION = Color3.fromRGB(33, 33, 40)
        local OPTION_HOVER = Color3.fromRGB(45, 45, 54)
        local MUTED = Color3.fromRGB(150, 150, 162)
        local WHITE = Color3.fromRGB(244, 244, 248)
        local DANGER = Color3.fromRGB(248, 113, 113)
        local function corner(parent, radius)
            local item = Instance.new("UICorner")
            item.CornerRadius = UDim.new(0, radius)
            item.Parent = parent
            return item
        end
        local function stroke(parent, color, transparency)
            local item = Instance.new("UIStroke")
            item.Color = color
            item.Thickness = 1
            item.Transparency = transparency
            item.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
            item.Parent = parent
            return item
        end
        local function constrain(parent, maxWidth)
            local item = Instance.new("UISizeConstraint")
            item.MaxSize = Vector2.new(maxWidth, 2000)
            item.MinSize = Vector2.new(220, 0)
            item.Parent = parent
            return item
        end
        local function tween(gui, time, style, direction, props)
            local item = TweenService:Create(gui, TweenInfo.new(time, style, direction), props)
            item:Play()
            return item
        end
        local function serverNowMs()
            local ok, value = pcall(workspace.GetServerTimeNow, workspace)
            if ok and type(value) == "number" and value > 0 then return value * 1000 end
            return DateTime.now().UnixTimestampMillis
        end
        local function closeAnnouncement()
            announcementSerial = announcementSerial + 1
            fadeTo(1, 0.25)
            task.delay(0.26, function()
                if screenGui then screenGui:Destroy() end
            end)
        end
        local card = Instance.new("Frame")
        card.Name = "AnnouncementCard"
        card.AnchorPoint = Vector2.new(0.5, 0)
        card.Position = UDim2.new(0.5, 0, 0, -100)
        card.Size = UDim2.new(1, 0, 0, 44)
        card.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
        card.BackgroundTransparency = 0
        card.BorderSizePixel = 0
        card.Parent = fadeLayer
        local gradient = Instance.new("UIGradient")
        gradient.Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 1),
            NumberSequenceKeypoint.new(0.25, 0.4),
            NumberSequenceKeypoint.new(0.75, 0.4),
            NumberSequenceKeypoint.new(1, 1)
        })
        gradient.Parent = card
        local contentContainer = Instance.new("Frame")
        contentContainer.BackgroundTransparency = 1
        contentContainer.Size = UDim2.new(1, 0, 1, 0)
        contentContainer.Parent = card
        local listLayout = Instance.new("UIListLayout")
        listLayout.FillDirection = Enum.FillDirection.Horizontal
        listLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
        listLayout.VerticalAlignment = Enum.VerticalAlignment.Center
        listLayout.SortOrder = Enum.SortOrder.LayoutOrder
        listLayout.Padding = UDim.new(0, 0)
        listLayout.Parent = contentContainer
        local nameLabel = Instance.new("TextLabel")
        nameLabel.Name = "NameLabel"
        nameLabel.BackgroundTransparency = 1
        nameLabel.Size = UDim2.new(0, 0, 1, 0)
        nameLabel.AutomaticSize = Enum.AutomaticSize.X
        nameLabel.Font = Enum.Font.GothamMedium
        nameLabel.TextSize = 16
        nameLabel.TextColor3 = nameColor
        nameLabel.TextXAlignment = Enum.TextXAlignment.Left
        nameLabel.TextYAlignment = Enum.TextYAlignment.Center
        nameLabel.Text = tostring(prefix or "Luaprotect")
        nameLabel.LayoutOrder = 1
        nameLabel.Parent = contentContainer
        local nameStroke = Instance.new("UIStroke")
        nameStroke.Color = Color3.fromRGB(0, 0, 0)
        nameStroke.Thickness = 1
        nameStroke.Parent = nameLabel
        if verified then
            local preBadgeSpacer = Instance.new("Frame")
            preBadgeSpacer.Name = "PreBadgeSpacer"
            preBadgeSpacer.BackgroundTransparency = 1
            preBadgeSpacer.Size = UDim2.new(0, 5, 1, 0)
            preBadgeSpacer.LayoutOrder = 2
            preBadgeSpacer.Parent = contentContainer
            local badge = Instance.new("ImageLabel")
            badge.Name = "VerifiedBadge"
            badge.BackgroundTransparency = 1
            badge.Size = UDim2.new(0, 20, 0, 20)
            badge.Image = "rbxassetid://15859770184"
            badge.LayoutOrder = 3
            badge.Parent = contentContainer
            local badgeSpacer = Instance.new("Frame")
            badgeSpacer.Name = "BadgeSpacer"
            badgeSpacer.BackgroundTransparency = 1
            badgeSpacer.Size = UDim2.new(0, 5, 1, 0)
            badgeSpacer.LayoutOrder = 4
            badgeSpacer.Parent = contentContainer
        end
        local msgLabel = Instance.new("TextLabel")
        msgLabel.Name = "MessageLabel"
        msgLabel.BackgroundTransparency = 1
        msgLabel.Size = UDim2.new(0, 0, 1, 0)
        msgLabel.AutomaticSize = Enum.AutomaticSize.X
        msgLabel.Font = Enum.Font.GothamMedium
        msgLabel.TextSize = 16
        msgLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
        msgLabel.TextXAlignment = Enum.TextXAlignment.Left
        msgLabel.TextYAlignment = Enum.TextYAlignment.Center
        msgLabel.Text = ": " .. tostring(message or "")
        msgLabel.LayoutOrder = 5
        msgLabel.Parent = contentContainer
        local msgStroke = Instance.new("UIStroke")
        msgStroke.Color = Color3.fromRGB(0, 0, 0)
        msgStroke.Thickness = 1
        msgStroke.Parent = msgLabel
        tween(card, 0.5, Enum.EasingStyle.Quart, Enum.EasingDirection.Out, {
            Position = UDim2.new(0.5, 0, 0, 60)
        })
        local askBox, askFrame
        local askBusy = false
        if ask and type(broadcastId) == "string" and broadcastId ~= "" then
            askFrame = Instance.new("Frame")
            askFrame.Name = "AskFrame"
            askFrame.AnchorPoint = Vector2.new(0.5, 0)
            askFrame.Position = UDim2.new(0.5, 0, 0, -150)
            askFrame.Size = UDim2.new(1, -28, 0, 46)
            askFrame.BackgroundColor3 = PANEL
            askFrame.BackgroundTransparency = 0.05
            askFrame.BorderSizePixel = 0
            askFrame.ClipsDescendants = true
            askFrame.Parent = fadeLayer
            corner(askFrame, 12)
            constrain(askFrame, 620)
            askBox = Instance.new("TextBox")
            askBox.Name = "AskInput"
            askBox.BackgroundTransparency = 1
            askBox.Position = UDim2.new(0, 14, 0, 0)
            askBox.Size = UDim2.new(1, -106, 1, 0)
            askBox.Font = Enum.Font.GothamMedium
            askBox.TextSize = 14
            askBox.TextColor3 = WHITE
            askBox.PlaceholderColor3 = MUTED
            askBox.PlaceholderText = "Ask the owner a question..."
            askBox.Text = ""
            askBox.ClearTextOnFocus = false
            askBox.TextXAlignment = Enum.TextXAlignment.Left
            askBox.TextTruncate = Enum.TextTruncate.AtEnd
            askBox.Parent = askFrame
            local sendBtn = Instance.new("TextButton")
            sendBtn.Name = "AskSend"
            sendBtn.AnchorPoint = Vector2.new(1, 0.5)
            sendBtn.Position = UDim2.new(1, -7, 0.5, 0)
            sendBtn.Size = UDim2.new(0, 78, 0, 32)
            sendBtn.BackgroundColor3 = nameColor
            sendBtn.BorderSizePixel = 0
            sendBtn.AutoButtonColor = false
            sendBtn.Font = Enum.Font.GothamBold
            sendBtn.TextSize = 13
            sendBtn.TextColor3 = WHITE
            sendBtn.Text = "Send"
            sendBtn.Parent = askFrame
            corner(sendBtn, 9)
            sendBtn.MouseEnter:Connect(function()
                tween(sendBtn, 0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, {
                    BackgroundColor3 = nameColor:Lerp(Color3.new(1, 1, 1), 0.14)
                })
            end)
            sendBtn.MouseLeave:Connect(function()
                tween(sendBtn, 0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, {
                    BackgroundColor3 = nameColor
                })
            end)
            local function submitQuestion()
                if askBusy then return end
                local text = tostring(askBox.Text or "")
                if #text:gsub("%s", "") < 2 then return end
                if not BQ.send then return end
                askBusy = true
                sendBtn.Text = "..."
                BQ.onResult = function(ok, msg)
                    if announcementSerial ~= serial or not askBox or not askBox.Parent then return end
                    askBox.Text = ""
                    askBox.PlaceholderText = tostring(msg or (ok and "Sent!" or "Could not send."))
                    sendBtn.Text = ok and "Sent" or "Send"
                    if ok then
                        askBox.TextEditable = false
                        task.delay(2.2, function()
                            if announcementSerial == serial and card and card.Parent then
                                closeAnnouncement()
                            end
                        end)
                    else
                        askBusy = false
                    end
                end
                if not pcall(BQ.send, broadcastId, text) then
                    askBusy = false
                    sendBtn.Text = "Send"
                    askBox.PlaceholderText = "Could not send."
                end
            end
            sendBtn.MouseButton1Click:Connect(submitQuestion)
            askBox.FocusLost:Connect(function(enterPressed)
                if enterPressed then submitQuestion() end
            end)
            tween(askFrame, 0.45, Enum.EasingStyle.Quint, Enum.EasingDirection.Out, {
                Position = UDim2.new(0.5, 0, 0, 112)
            })
        end
        local pollFrame, pollButtons, pollStatus, pollVoted, voteBusy, pollTimeFill, pollTimeTween
        if type(poll) == "table" and type(poll.options) == "table" and type(broadcastId) == "string" and broadcastId ~= "" then
            local options = {}
            for i = 1, math.min(#poll.options, 6) do
                local optionText = tostring(poll.options[i] or ""):gsub("^%s+", ""):gsub("%s+$", "")
                if optionText ~= "" then table.insert(options, optionText) end
            end
            if #options >= 2 then
                pollVoted = false
                voteBusy = false
                pollFrame = Instance.new("Frame")
                pollFrame.Name = "PollFrame"
                pollFrame.AnchorPoint = Vector2.new(0.5, 0)
                pollFrame.Position = UDim2.new(0.5, 0, 0, -180)
                pollFrame.Size = UDim2.new(1, -28, 0, 0)
                pollFrame.AutomaticSize = Enum.AutomaticSize.Y
                pollFrame.BackgroundColor3 = PANEL
                pollFrame.BackgroundTransparency = 0.05
                pollFrame.BorderSizePixel = 0
                pollFrame.ClipsDescendants = true
                pollFrame.Parent = fadeLayer
                corner(pollFrame, 14)
                constrain(pollFrame, 430)
                local padding = Instance.new("UIPadding")
                padding.PaddingTop = UDim.new(0, 14)
                padding.PaddingBottom = UDim.new(0, 14)
                padding.PaddingLeft = UDim.new(0, 14)
                padding.PaddingRight = UDim.new(0, 14)
                padding.Parent = pollFrame
                local layout = Instance.new("UIListLayout")
                layout.FillDirection = Enum.FillDirection.Vertical
                layout.SortOrder = Enum.SortOrder.LayoutOrder
                layout.Padding = UDim.new(0, 9)
                layout.Parent = pollFrame
                local header = Instance.new("Frame")
                header.Name = "PollHeader"
                header.BackgroundTransparency = 1
                header.Size = UDim2.new(1, 0, 0, 22)
                header.LayoutOrder = 1
                header.Parent = pollFrame
                local pollTag = Instance.new("TextLabel")
                pollTag.Name = "PollTag"
                pollTag.BackgroundTransparency = 1
                pollTag.Size = UDim2.new(0, 0, 1, 0)
                pollTag.AutomaticSize = Enum.AutomaticSize.X
                pollTag.Font = Enum.Font.GothamBold
                pollTag.TextSize = 12
                pollTag.TextColor3 = nameColor
                pollTag.TextXAlignment = Enum.TextXAlignment.Left
                pollTag.Text = "POLL"
                pollTag.Parent = header
                local pollClock = Instance.new("TextLabel")
                pollClock.Name = "PollClock"
                pollClock.BackgroundTransparency = 1
                pollClock.AnchorPoint = Vector2.new(1, 0.5)
                pollClock.Position = UDim2.new(1, 0, 0.5, 0)
                pollClock.Size = UDim2.new(0, 100, 1, 0)
                pollClock.Font = Enum.Font.GothamMedium
                pollClock.TextSize = 12
                pollClock.TextColor3 = MUTED
                pollClock.TextXAlignment = Enum.TextXAlignment.Right
                pollClock.Text = "Vote now"
                pollClock.Parent = header
                local pollQuestion = Instance.new("TextLabel")
                pollQuestion.Name = "PollQuestion"
                pollQuestion.BackgroundTransparency = 1
                pollQuestion.Size = UDim2.new(1, 0, 0, 0)
                pollQuestion.AutomaticSize = Enum.AutomaticSize.Y
                pollQuestion.Font = Enum.Font.GothamMedium
                pollQuestion.TextSize = 15
                pollQuestion.TextWrapped = true
                pollQuestion.TextXAlignment = Enum.TextXAlignment.Left
                pollQuestion.TextColor3 = WHITE
                pollQuestion.Text = tostring(message or "")
                pollQuestion.LayoutOrder = 2
                pollQuestion.Parent = pollFrame
                local timeTrack = Instance.new("Frame")
                timeTrack.Name = "PollTimeTrack"
                timeTrack.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
                timeTrack.BackgroundTransparency = 0.92
                timeTrack.BorderSizePixel = 0
                timeTrack.Size = UDim2.new(1, 0, 0, 3)
                timeTrack.LayoutOrder = 3
                timeTrack.Parent = pollFrame
                corner(timeTrack, 2)
                pollTimeFill = Instance.new("Frame")
                pollTimeFill.Name = "PollTimeFill"
                pollTimeFill.BackgroundColor3 = nameColor
                pollTimeFill.BackgroundTransparency = 0.35
                pollTimeFill.BorderSizePixel = 0
                pollTimeFill.Size = UDim2.new(1, 0, 1, 0)
                pollTimeFill.Parent = timeTrack
                corner(pollTimeFill, 2)
                pollButtons = {}
                local optionRows = {}
                for i = 1, #options do
                    local btn = Instance.new("TextButton")
                    btn.Name = "PollOption" .. tostring(i)
                    btn.Size = UDim2.new(1, 0, 0, 40)
                    btn.BackgroundColor3 = OPTION
                    btn.BackgroundTransparency = 1
                    btn.BorderSizePixel = 0
                    btn.AutoButtonColor = false
                    btn.Text = ""
                    btn.LayoutOrder = 4 + i
                    btn.Parent = pollFrame
                    corner(btn, 9)
                    local btnStroke = stroke(btn, Color3.fromRGB(255, 255, 255), 0.9)
                    local fill = Instance.new("Frame")
                    fill.Name = "Fill"
                    fill.BackgroundColor3 = nameColor
                    fill.BackgroundTransparency = 0.8
                    fill.BorderSizePixel = 0
                    fill.Size = UDim2.new(0, 0, 1, 0)
                    fill.Parent = btn
                    corner(fill, 9)
                    local label = Instance.new("TextLabel")
                    label.Name = "Label"
                    label.BackgroundTransparency = 1
                    label.Position = UDim2.new(0, 12, 0, 0)
                    label.Size = UDim2.new(1, -70, 1, 0)
                    label.Font = Enum.Font.GothamMedium
                    label.TextSize = 14
                    label.TextColor3 = WHITE
                    label.TextTransparency = 1
                    label.TextXAlignment = Enum.TextXAlignment.Left
                    label.TextTruncate = Enum.TextTruncate.AtEnd
                    label.Text = options[i]
                    label.Parent = btn
                    local count = Instance.new("TextLabel")
                    count.Name = "Count"
                    count.AnchorPoint = Vector2.new(1, 0.5)
                    count.Position = UDim2.new(1, -12, 0.5, 0)
                    count.Size = UDim2.new(0, 54, 1, 0)
                    count.BackgroundTransparency = 1
                    count.Font = Enum.Font.GothamMedium
                    count.TextSize = 12
                    count.TextColor3 = MUTED
                    count.TextXAlignment = Enum.TextXAlignment.Right
                    count.Text = ""
                    count.Parent = btn
                    optionRows[i] = { button = btn, fill = fill, label = label, count = count, stroke = btnStroke }
                    pollButtons[i] = btn
                    task.delay(0.05 * i, function()
                        if announcementSerial ~= serial then return end
                        tween(btn, 0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, {
                            BackgroundTransparency = 0
                        })
                        tween(label, 0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, {
                            TextTransparency = 0
                        })
                    end)
                    btn.MouseEnter:Connect(function()
                        if pollVoted or voteBusy then return end
                        tween(btn, 0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, {
                            BackgroundColor3 = OPTION_HOVER
                        })
                    end)
                    btn.MouseLeave:Connect(function()
                        if pollVoted or voteBusy then return end
                        tween(btn, 0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, {
                            BackgroundColor3 = OPTION
                        })
                    end)
                    btn.MouseButton1Click:Connect(function()
                        if pollVoted or voteBusy then return end
                        voteBusy = true
                        pollStatus.Text = "Sending..."
                        pollStatus.TextColor3 = MUTED
                        for j = 1, #pollButtons do pollButtons[j].Active = false end
                        if not pcall(BP.send, broadcastId, i - 1) then
                            voteBusy = false
                            pollStatus.Text = "Could not send."
                            pollStatus.TextColor3 = DANGER
                            for j = 1, #pollButtons do pollButtons[j].Active = true end
                        end
                    end)
                end
                pollStatus = Instance.new("TextLabel")
                pollStatus.Name = "PollStatus"
                pollStatus.BackgroundTransparency = 1
                pollStatus.Size = UDim2.new(1, 0, 0, 16)
                pollStatus.Font = Enum.Font.GothamMedium
                pollStatus.TextSize = 11
                pollStatus.TextColor3 = MUTED
                pollStatus.TextXAlignment = Enum.TextXAlignment.Left
                pollStatus.Text = "One vote per player"
                pollStatus.LayoutOrder = 5 + #options
                pollStatus.Parent = pollFrame
                local function paintVote(chosen, counts, total)
                    total = tonumber(total) or 0
                    pollStatus.TextColor3 = MUTED
                    for i = 1, #optionRows do
                        local row = optionRows[i]
                        local count = 0
                        if type(counts) == "table" then count = tonumber(counts[i]) or 0 end
                        local pct = 0
                        if total > 0 then pct = math.floor(count / total * 100 + 0.5) end
                        row.button.Active = false
                        row.button.AutoButtonColor = false
                        row.count.Text = total > 0 and (tostring(count) .. " \183 " .. tostring(pct) .. "%") or ""
                        if row.pct ~= pct then
                            row.pct = pct
                            tween(row.fill, 0.5, Enum.EasingStyle.Quint, Enum.EasingDirection.Out, {
                                Size = UDim2.new(pct / 100, 0, 1, 0)
                            })
                        end
                        if i - 1 == chosen then
                            row.button.BackgroundColor3 = nameColor
                            row.button.BackgroundTransparency = 0.68
                            row.stroke.Transparency = 0.25
                            row.label.TextColor3 = Color3.fromRGB(255, 255, 255)
                            row.count.TextColor3 = Color3.fromRGB(255, 255, 255)
                        else
                            row.stroke.Transparency = 0.75
                            row.label.TextColor3 = MUTED
                            row.count.TextColor3 = MUTED
                        end
                    end
                    pollStatus.Text = total > 0 and (tostring(total) .. (total == 1 and " vote" or " votes")) or "Vote counted"
                end
                BP.onResult = function(ok, msg, chosenOption, counts, total)
                    if announcementSerial ~= serial or not pollFrame or not pollFrame.Parent then return end
                    voteBusy = false
                    if ok or type(counts) == "table" then
                        pollVoted = true
                        if pollTimeTween then
                            pollTimeTween:Cancel()
                            pollTimeTween = nil
                        end
                        paintVote(tonumber(chosenOption) or -1, counts, total)
                        if not ok and msg then pollStatus.Text = tostring(msg) end
                        task.delay(5, function()
                            if announcementSerial ~= serial or not pollFrame or not pollFrame.Parent then return end
                            closeAnnouncement()
                        end)
                    else
                        pollStatus.Text = tostring(msg or "Could not vote.")
                        pollStatus.TextColor3 = DANGER
                        for i = 1, #pollButtons do pollButtons[i].Active = true end
                    end
                end
                local untilMs = type(poll) == "table" and tonumber(poll["until"]) or 0
                local startMs = serverNowMs()
                if not untilMs or untilMs <= 0 then
                    untilMs = startMs + duration * 1000
                end
                local remainingSeconds = math.max(0, (untilMs - startMs) / 1000)
                if pollTimeFill then
                    if remainingSeconds > 0 then
                        pollTimeTween = TweenService:Create(
                            pollTimeFill,
                            TweenInfo.new(remainingSeconds, Enum.EasingStyle.Linear),
                            { Size = UDim2.new(0, 0, 1, 0) }
                        )
                        pollTimeTween:Play()
                    else
                        pollTimeFill.Size = UDim2.new(0, 0, 1, 0)
                    end
                end
                task.spawn(function()
                    local lastLeft = -1
                    while pollFrame and pollFrame.Parent and announcementSerial == serial and not pollVoted do
                        local left = math.max(0, math.ceil((untilMs - serverNowMs()) / 1000))
                        if left ~= lastLeft then
                            lastLeft = left
                            if left <= 0 then
                                if pollTimeTween then
                                    pollTimeTween:Cancel()
                                    pollTimeTween = nil
                                end
                                if pollTimeFill then pollTimeFill.Size = UDim2.new(0, 0, 1, 0) end
                                pollClock.Text = "Closed"
                                for i = 1, #optionRows do
                                    optionRows[i].button.Active = false
                                    tween(optionRows[i].button, 0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, {
                                        BackgroundTransparency = 0.6
                                    })
                                end
                                pollStatus.Text = "Voting has closed."
                                break
                            end
                            pollClock.Text = tostring(left) .. "s left"
                        end
                        task.wait(1)
                    end
                end)
                tween(pollFrame, 0.45, Enum.EasingStyle.Quint, Enum.EasingDirection.Out, {
                    Position = UDim2.new(0.5, 0, 0, 112)
                })
            end
        end
        fadeTo(0, 0.25)
        task.delay(duration, function()
            if announcementSerial ~= serial or not card.Parent then return end
            local waited = 0
            while askBox and askBox.Parent and (askBox:IsFocused() or askBusy) and waited < 60 do
                task.wait(0.5)
                waited = waited + 0.5
                if announcementSerial ~= serial or not card.Parent then return end
            end
            if askFrame then
                tween(askFrame, 0.35, Enum.EasingStyle.Quint, Enum.EasingDirection.In, {
                    Position = UDim2.new(0.5, 0, 0, -150)
                })
            end
            if pollFrame then
                tween(pollFrame, 0.35, Enum.EasingStyle.Quint, Enum.EasingDirection.In, {
                    Position = UDim2.new(0.5, 0, 0, -180)
                })
            end
            local out = tween(card, 0.35, Enum.EasingStyle.Quint, Enum.EasingDirection.In, {
                Position = UDim2.new(0.5, 0, 0, -100)
            })
            fadeTo(1, 0.3)
            out.Completed:Connect(function()
                if announcementSerial == serial and screenGui then screenGui:Destroy() end
            end)
        end)
    end)
end)
local CONSOLE_TOAST_LIMIT = 4
local CONSOLE_TOAST_WIDTH = 340
local CONSOLE_TOAST_HEIGHT = 68
local CONSOLE_TOAST_MAX_TEXT = 1000
local consoleToastSerial = 0
local consoleToastEntries = {}
local recentConsoleOutput = {}
local themeColor = (function(hex, fallback)
    hex = tostring(hex or ""):gsub("#", "")
    if #hex ~= 6 or not hex:match("^%x+$") then return fallback end
    return Color3.fromRGB(tonumber(hex:sub(1, 2), 16), tonumber(hex:sub(3, 4), 16), tonumber(hex:sub(5, 6), 16))
end)
local THEME_BG = themeColor((_CFG.THEME_BG ~= nil and _CFG.THEME_BG ~= "") and _CFG.THEME_BG or "", Color3.fromRGB(20, 20, 20))
local PROMPT_FOR_KEY = ((_CFG.RUNNER_KEY_PROMPT ~= nil and _CFG.RUNNER_KEY_PROMPT ~= "") and _CFG.RUNNER_KEY_PROMPT or "0") == "1"
local THEME_TEXT = themeColor((_CFG.THEME_TEXT ~= nil and _CFG.THEME_TEXT ~= "") and _CFG.THEME_TEXT or "", Color3.fromRGB(255, 255, 255))
local THEME_ACCENT = themeColor((_CFG.THEME_ACCENT ~= nil and _CFG.THEME_ACCENT ~= "") and _CFG.THEME_ACCENT or "", nil) 
local THEME_MUTED = THEME_TEXT:Lerp(THEME_BG, 0.4)
local fontBold = Enum.Font.RobotoMono
local fontRegular = Enum.Font.RobotoMono
pcall(function()
    if not Enum.Font.RobotoMono then
        fontBold = Enum.Font.Code
        fontRegular = Enum.Font.Code
    end
end)
local consoleOutputStyle = (function(level)
    if level == "error" then
        return {
            title = (label ~= "" and label ~= "Luaprotect" and label) or "LuaProtect Error",
            accent = Color3.fromRGB(239, 68, 68),
            icon = "rbxassetid://10747384394",
            duration = 8
        }
    elseif level == "warning" then
        return {
            title = (label ~= "" and label ~= "Luaprotect" and label) or "Warning",
            accent = Color3.fromRGB(245, 158, 11),
            icon = "rbxassetid://10709753149",
            duration = 8
        }
    elseif level == "success" then
        return {
            title = (label ~= "" and label ~= "Luaprotect" and label) or "LuaProtect",
            accent = Color3.fromRGB(16, 185, 129),
            icon = "rbxassetid://10709790644",
            duration = 6
        }
    end
    return {
        title = (label ~= "" and label ~= "Luaprotect" and label) or "LuaProtect",
        accent = THEME_ACCENT or Color3.fromRGB(59, 130, 246),
        icon = "rbxassetid://10709752996",
        duration = 6
    }
end)
local trimConsoleOutput = (function(value)
    local text = tostring(value or ""):gsub("\r", ""):gsub("^%s+", ""):gsub("%s+$", "")
    if #text > CONSOLE_TOAST_MAX_TEXT then
        text = text:sub(1, CONSOLE_TOAST_MAX_TEXT - 3) .. "..."
    end
    return text
end)
local isConsoleError = (function(value)
    local text = string.lower(tostring(value or ""))
    local errorMarkers = {
        "error", "failed", "failure", "could not", "cannot", "invalid key",
        "banned", "refused", "rate limited", "superseded",
    }
    for _, marker in ipairs(errorMarkers) do
        if text:find(marker, 1, true) then return true end
    end
    return false
end)
local isConsoleSuccess = (function(value)
    local text = string.lower(tostring(value or ""))
    local successMarkers = {
        "connected", "authenticated", "success", "securely", "authorized", "loaded"
    }
    for _, marker in ipairs(successMarkers) do
        if text:find(marker, 1, true) then return true end
    end
    return false
end)
local removeConsoleToast = (function(entry, immediate)
    if not entry or entry.removed then return end
    entry.removed = true
    for index, activeEntry in ipairs(consoleToastEntries) do
        if activeEntry == entry then
            table.remove(consoleToastEntries, index)
            break
        end
    end
    if not entry.card or not entry.card.Parent then return end
    if immediate then
        entry.card:Destroy()
        return
    end
    local fadeInfo = TweenInfo.new(0.2, Enum.EasingStyle.Quart, Enum.EasingDirection.In)
    pcall(function()
        TweenService:Create(entry.card, fadeInfo, { BackgroundTransparency = 1, Position = UDim2.new(0, 24, 0, 0) }):Play()
        if entry.stroke then TweenService:Create(entry.stroke, fadeInfo, { Transparency = 1 }):Play() end
        if entry.iconFrame then TweenService:Create(entry.iconFrame, fadeInfo, { BackgroundTransparency = 1 }):Play() end
        if entry.iconImg then TweenService:Create(entry.iconImg, fadeInfo, { ImageTransparency = 1 }):Play() end
        TweenService:Create(entry.title, fadeInfo, { TextTransparency = 1 }):Play()
        local messageTween = TweenService:Create(entry.message, fadeInfo, { TextTransparency = 1 })
        messageTween:Play()
        messageTween.Completed:Connect(function()
            if entry.card then entry.card:Destroy() end
        end)
    end)
end)
local DISABLE_NOTIFICATIONS = (_CFG.DISABLE_NOTIFICATIONS ~= nil and tonumber(_CFG.DISABLE_NOTIFICATIONS) == 1) or (0 == 1)
local showConsoleNotification = (function(level, message)
    if DISABLE_NOTIFICATIONS and level ~= "error" then return end
    pcall(function()
        local text = trimConsoleOutput(message)
        if text == "" then return end
        local now = tick()
        local outputKey = tostring(level) .. ":" .. text
        if recentConsoleOutput[outputKey] and now - recentConsoleOutput[outputKey] < 1.5 then return end
        recentConsoleOutput[outputKey] = now
        for key, timestamp in pairs(recentConsoleOutput) do
            if now - timestamp > 8 then recentConsoleOutput[key] = nil end
        end
        local parentGui = getGuiParent()
        if not parentGui then return end
        local screenGui = parentGui:FindFirstChild("LuaProtectConsoleNotifications")
        if not screenGui then
            screenGui = Instance.new("ScreenGui")
            screenGui.Name = "LuaProtectConsoleNotifications"
            screenGui.ResetOnSpawn = false
            screenGui.IgnoreGuiInset = true
            screenGui.DisplayOrder = 25
            screenGui.Parent = parentGui
        end
        local stack = screenGui:FindFirstChild("NotificationStack")
        if not stack then
            stack = Instance.new("Frame")
            stack.Name = "NotificationStack"
            stack.AnchorPoint = Vector2.new(1, 1)
            stack.Position = UDim2.new(1, -16, 1, -16)
            stack.Size = UDim2.new(0, CONSOLE_TOAST_WIDTH, 0, 0)
            stack.AutomaticSize = Enum.AutomaticSize.Y
            stack.Active = false
            stack.BackgroundTransparency = 1
            stack.BorderSizePixel = 0
            stack.Parent = screenGui
            local sizeConstraint = Instance.new("UISizeConstraint")
            sizeConstraint.MaxSize = Vector2.new(CONSOLE_TOAST_WIDTH, 720)
            sizeConstraint.MinSize = Vector2.new(0, 0)
            sizeConstraint.Parent = stack
            local layout = Instance.new("UIListLayout")
            layout.Name = "StackLayout"
            layout.FillDirection = Enum.FillDirection.Vertical
            layout.HorizontalAlignment = Enum.HorizontalAlignment.Right
            layout.VerticalAlignment = Enum.VerticalAlignment.Bottom
            layout.SortOrder = Enum.SortOrder.LayoutOrder
            layout.Padding = UDim.new(0, 8)
            layout.Parent = stack
        end
        while #consoleToastEntries >= CONSOLE_TOAST_LIMIT do
            removeConsoleToast(consoleToastEntries[1], true)
        end
        local style = consoleOutputStyle(level)
        consoleToastSerial = consoleToastSerial + 1
        local card = Instance.new("Frame")
        card.Name = "ConsoleToast"
        card.LayoutOrder = consoleToastSerial
        card.Size = UDim2.new(1, 0, 0, 0)
        card.AutomaticSize = Enum.AutomaticSize.Y
        card.BackgroundColor3 = THEME_BG
        card.BackgroundTransparency = 1
        card.BorderSizePixel = 0
        card.ClipsDescendants = true
        card.Parent = stack
        local corner = Instance.new("UICorner")
        corner.CornerRadius = UDim.new(0, 3)
        corner.Parent = card
        local stroke = Instance.new("UIStroke")
        stroke.Color = Color3.fromRGB(45, 45, 45)
        stroke.Transparency = 1
        stroke.Thickness = 1
        stroke.Parent = card
        local cardPadding = Instance.new("UIPadding")
        cardPadding.PaddingTop = UDim.new(0, 12)
        cardPadding.PaddingBottom = UDim.new(0, 12)
        cardPadding.PaddingLeft = UDim.new(0, 14)
        cardPadding.PaddingRight = UDim.new(0, 12)
        cardPadding.Parent = card
        local row = Instance.new("Frame")
        row.Name = "Row"
        row.Size = UDim2.new(1, 0, 0, 0)
        row.AutomaticSize = Enum.AutomaticSize.Y
        row.BackgroundTransparency = 1
        row.BorderSizePixel = 0
        row.Parent = card
        local rowLayout = Instance.new("UIListLayout")
        rowLayout.FillDirection = Enum.FillDirection.Horizontal
        rowLayout.HorizontalAlignment = Enum.HorizontalAlignment.Left
        rowLayout.VerticalAlignment = Enum.VerticalAlignment.Top
        rowLayout.SortOrder = Enum.SortOrder.LayoutOrder
        rowLayout.Padding = UDim.new(0, 10)
        rowLayout.Parent = row
        local iconFrame = Instance.new("Frame")
        iconFrame.Name = "IconFrame"
        iconFrame.Size = UDim2.new(0, 24, 0, 24)
        iconFrame.BackgroundColor3 = style.accent
        iconFrame.BackgroundTransparency = 1
        iconFrame.BorderSizePixel = 0
        iconFrame.LayoutOrder = 1
        iconFrame.Parent = row
        local iconCorner = Instance.new("UICorner")
        iconCorner.CornerRadius = UDim.new(0, 3)
        iconCorner.Parent = iconFrame
        local iconImg = Instance.new("ImageLabel")
        iconImg.Name = "Icon"
        iconImg.Size = UDim2.new(0, 16, 0, 16)
        iconImg.AnchorPoint = Vector2.new(0.5, 0.5)
        iconImg.Position = UDim2.new(0.5, 0, 0.5, 0)
        iconImg.BackgroundTransparency = 1
        iconImg.BorderSizePixel = 0
        iconImg.Image = style.icon
        iconImg.ImageColor3 = style.accent
        iconImg.ImageTransparency = 1
        iconImg.Parent = iconFrame
        local content = Instance.new("Frame")
        content.Name = "Content"
        content.Size = UDim2.new(1, -34, 0, 0)
        content.AutomaticSize = Enum.AutomaticSize.Y
        content.BackgroundTransparency = 1
        content.BorderSizePixel = 0
        content.LayoutOrder = 2
        content.Parent = row
        local contentLayout = Instance.new("UIListLayout")
        contentLayout.FillDirection = Enum.FillDirection.Vertical
        contentLayout.HorizontalAlignment = Enum.HorizontalAlignment.Left
        contentLayout.SortOrder = Enum.SortOrder.LayoutOrder
        contentLayout.Padding = UDim.new(0, 2)
        contentLayout.Parent = content
        local titleLabel = Instance.new("TextLabel")
        titleLabel.Name = "Title"
        titleLabel.Size = UDim2.new(1, 0, 0, 16)
        titleLabel.BackgroundTransparency = 1
        titleLabel.Font = fontBold
        titleLabel.Text = style.title
        titleLabel.TextSize = 13
        titleLabel.TextColor3 = THEME_TEXT
        titleLabel.TextTransparency = 1
        titleLabel.TextXAlignment = Enum.TextXAlignment.Left
        titleLabel.TextYAlignment = Enum.TextYAlignment.Center
        titleLabel.LayoutOrder = 1
        titleLabel.Parent = content
        local messageLabel = Instance.new("TextLabel")
        messageLabel.Name = "Message"
        messageLabel.Size = UDim2.new(1, 0, 0, 0)
        messageLabel.AutomaticSize = Enum.AutomaticSize.Y
        messageLabel.BackgroundTransparency = 1
        messageLabel.Font = fontRegular
        messageLabel.Text = text
        messageLabel.TextSize = 12
        messageLabel.TextColor3 = THEME_MUTED
        messageLabel.TextTransparency = 1
        messageLabel.TextWrapped = true
        messageLabel.TextTruncate = Enum.TextTruncate.None
        messageLabel.TextXAlignment = Enum.TextXAlignment.Left
        messageLabel.TextYAlignment = Enum.TextYAlignment.Top
        messageLabel.LayoutOrder = 2
        messageLabel.Parent = content
        local entry = {
            card = card,
            stroke = stroke,
            iconFrame = iconFrame,
            iconImg = iconImg,
            title = titleLabel,
            message = messageLabel,
            removed = false,
        }
        table.insert(consoleToastEntries, entry)
        card.Position = UDim2.new(0, 20, 0, 0)
        local fadeIn = TweenInfo.new(0.25, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
        TweenService:Create(card, fadeIn, { BackgroundTransparency = 0.05, Position = UDim2.new(0, 0, 0, 0) }):Play()
        TweenService:Create(stroke, fadeIn, { Transparency = 0 }):Play()
        TweenService:Create(iconFrame, fadeIn, { BackgroundTransparency = 0.86 }):Play()
        TweenService:Create(iconImg, fadeIn, { ImageTransparency = 0 }):Play()
        TweenService:Create(titleLabel, fadeIn, { TextTransparency = 0 }):Play()
        TweenService:Create(messageLabel, fadeIn, { TextTransparency = 0 }):Play()
        task.delay(style.duration, function() removeConsoleToast(entry, false) end)
    end)
end)
local function runnerWarn(message, forceError)
    local text = tostring(message or "")
    warn("[" .. label .. "] " .. text)
    local level = (forceError or isConsoleError(text)) and "error" or "warning"
    showConsoleNotification(level, text)
end
local waitWithCountdown
local linkPanel = nil
local DISCORD_BLURPLE = THEME_ACCENT or Color3.fromRGB(88, 101, 242)
local formatLinkCode = (function(code)
    code = tostring(code or "")
    if #code == 6 then return code:sub(1, 3) .. " " .. code:sub(4, 6) end
    return code
end)
local hideDiscordLinkPanel = (function(linked)
    local panel = linkPanel
    if not panel then return end
    linkPanel = nil
    panel.closed = true
    pcall(function()
        if linked then
            panel.title.Text = "Discord linked"
            panel.message.Text = "Starting the script..."
            panel.codeLabel.Text = "Done"
            panel.codeLabel.TextColor3 = Color3.fromRGB(16, 185, 129)
            panel.timer.Text = ""
            task.wait(1.2)
        end
        local fade = TweenInfo.new(0.25, Enum.EasingStyle.Quart, Enum.EasingDirection.In)
        TweenService:Create(panel.card, fade, { BackgroundTransparency = 1, Position = UDim2.new(0.5, 0, 0.5, 16) }):Play()
        for _, obj in ipairs(panel.card:GetDescendants()) do
            if obj:IsA("TextLabel") or obj:IsA("TextButton") then
                TweenService:Create(obj, fade, { TextTransparency = 1, BackgroundTransparency = 1 }):Play()
            elseif obj:IsA("ImageLabel") then
                TweenService:Create(obj, fade, { ImageTransparency = 1, BackgroundTransparency = 1 }):Play()
            elseif obj:IsA("UIStroke") then
                TweenService:Create(obj, fade, { Transparency = 1 }):Play()
            elseif obj:IsA("Frame") and obj.BackgroundTransparency < 1 then
                TweenService:Create(obj, fade, { BackgroundTransparency = 1 }):Play()
            end
        end
        task.wait(0.3)
        if panel.gui then panel.gui:Destroy() end
    end)
end)
local showDiscordLinkPanel = (function(info, sendEvent)
    local enterMode = info and info.mode == "discord"
    local function requestNewCode() sendEvent({ event = "link_code_refresh" }) end
    local code = tostring(info and info.code or "")
    local expiresAt = os.clock() + (tonumber(info and info.expiresIn) or 300)
    local servers = {}
    if info and type(info.servers) == "table" then
        for _, name in ipairs(info.servers) do table.insert(servers, tostring(name)) end
    end
    if #servers == 0 and info and info.server then table.insert(servers, tostring(info.server)) end
    local whereText
    if #servers == 1 then
        whereText = "Use /link with this code in the " .. servers[1] .. " Discord server."
    elseif #servers > 1 then
        local last = table.remove(servers)
        whereText = "Use /link with this code in any of these Discord servers: " .. table.concat(servers, ", ") .. " or " .. last .. "."
    else
        whereText = "Use /link with this code in the script's Discord server."
    end
    if enterMode then
        whereText = whereText:gsub("^Use /link with this code in", "Run /link in"):gsub("%.$", "") .. ", then enter the code it gives you here."
    end
    if linkPanel and linkPanel.card and linkPanel.card.Parent then
        if linkPanel.enterMode then
            linkPanel.message.Text = whereText
            return
        end
        linkPanel.code = code
        linkPanel.expiresAt = expiresAt
        linkPanel.refreshing = false
        linkPanel.message.Text = whereText
        linkPanel.codeLabel.Text = formatLinkCode(code)
        return
    end
    pcall(function()
        local parentGui = getGuiParent()
        if not parentGui then return end
        cleanupExistingGui("LuaProtectDiscordLink")
        local gui = Instance.new("ScreenGui")
        gui.Name = "LuaProtectDiscordLink"
        gui.ResetOnSpawn = false
        gui.IgnoreGuiInset = true
        gui.DisplayOrder = 30
        gui.Parent = parentGui
        local backdrop = Instance.new("Frame")
        backdrop.Name = "Backdrop"
        backdrop.Size = UDim2.new(1, 0, 1, 0)
        backdrop.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
        backdrop.BackgroundTransparency = 1
        backdrop.BorderSizePixel = 0
        backdrop.Active = true
        backdrop.Parent = gui
        local card = Instance.new("Frame")
        card.Name = "LinkCard"
        card.AnchorPoint = Vector2.new(0.5, 0.5)
        card.Position = UDim2.new(0.5, 0, 0.5, 16)
        card.Size = UDim2.new(0, 440, 0, 0)
        card.AutomaticSize = Enum.AutomaticSize.Y
        card.BackgroundColor3 = THEME_BG
        card.BackgroundTransparency = 1
        card.BorderSizePixel = 0
        card.Parent = gui
        Instance.new("UICorner", card).CornerRadius = UDim.new(0, 3)
        local cardSize = Instance.new("UISizeConstraint")
        cardSize.MaxSize = Vector2.new(440, 600)
        cardSize.Parent = card
        local stroke = Instance.new("UIStroke")
        stroke.Color = Color3.fromRGB(45, 45, 45)
        stroke.Transparency = 1
        stroke.Parent = card
        local pad = Instance.new("UIPadding")
        pad.PaddingTop, pad.PaddingBottom = UDim.new(0, 22), UDim.new(0, 22)
        pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 22), UDim.new(0, 22)
        pad.Parent = card
        local list = Instance.new("UIListLayout")
        list.FillDirection = Enum.FillDirection.Vertical
        list.SortOrder = Enum.SortOrder.LayoutOrder
        list.Padding = UDim.new(0, 14)
        list.Parent = card
        local header = Instance.new("Frame")
        header.Size = UDim2.new(1, 0, 0, 36)
        header.BackgroundTransparency = 1
        header.LayoutOrder = 1
        header.Parent = card
        local iconFrame = Instance.new("Frame")
        iconFrame.Size = UDim2.new(0, 36, 0, 36)
        iconFrame.BackgroundColor3 = DISCORD_BLURPLE
        iconFrame.BackgroundTransparency = 0.86
        iconFrame.BorderSizePixel = 0
        iconFrame.Parent = header
        Instance.new("UICorner", iconFrame).CornerRadius = UDim.new(0, 3)
        local icon = Instance.new("ImageLabel")
        icon.Size = UDim2.new(0, 22, 0, 22)
        icon.AnchorPoint = Vector2.new(0.5, 0.5)
        icon.Position = UDim2.new(0.5, 0, 0.5, 0)
        icon.BackgroundTransparency = 1
        icon.Image = "rbxassetid://10709752996"
        icon.ImageColor3 = DISCORD_BLURPLE
        icon.Parent = iconFrame
        local title = Instance.new("TextLabel")
        title.Position = UDim2.new(0, 48, 0, 0)
        title.Size = UDim2.new(1, -48, 1, 0)
        title.BackgroundTransparency = 1
        title.Font = fontBold
        title.TextSize = 20
        title.TextColor3 = THEME_TEXT
        title.TextXAlignment = Enum.TextXAlignment.Left
        title.Text = "Link your Discord to play"
        title.Parent = header
        local message = Instance.new("TextLabel")
        message.Size = UDim2.new(1, 0, 0, 0)
        message.AutomaticSize = Enum.AutomaticSize.Y
        message.BackgroundTransparency = 1
        message.Font = fontRegular
        message.TextSize = 15
        message.TextColor3 = THEME_MUTED
        message.TextWrapped = true
        message.TextXAlignment = Enum.TextXAlignment.Left
        message.Text = whereText
        message.LayoutOrder = 2
        message.Parent = card
        local codeBox = Instance.new("Frame")
        codeBox.Size = UDim2.new(1, 0, 0, 64)
        codeBox.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
        codeBox.BackgroundTransparency = 0.96
        codeBox.BorderSizePixel = 0
        codeBox.LayoutOrder = 3
        codeBox.Parent = card
        Instance.new("UICorner", codeBox).CornerRadius = UDim.new(0, 3)
        local codeLabel = Instance.new(enterMode and "TextBox" or "TextLabel")
        if enterMode then
            codeLabel.PlaceholderText = "000 000"
            codeLabel.PlaceholderColor3 = THEME_MUTED
            codeLabel.ClearTextOnFocus = false
        end
        codeLabel.Position = UDim2.new(0, 16, 0, 0)
        codeLabel.Size = UDim2.new(1, -110, 1, 0)
        codeLabel.BackgroundTransparency = 1
        codeLabel.Font = Enum.Font.RobotoMono
        codeLabel.TextSize = 34
        codeLabel.TextColor3 = THEME_TEXT
        codeLabel.TextXAlignment = Enum.TextXAlignment.Left
        codeLabel.Text = enterMode and "" or formatLinkCode(code)
        codeLabel.Parent = codeBox
        local copyBtn = Instance.new("TextButton")
        copyBtn.AnchorPoint = Vector2.new(1, 0.5)
        copyBtn.Position = UDim2.new(1, -12, 0.5, 0)
        copyBtn.Size = UDim2.new(0, 80, 0, 38)
        copyBtn.BackgroundColor3 = DISCORD_BLURPLE
        copyBtn.AutoButtonColor = true
        copyBtn.Font = fontBold
        copyBtn.TextSize = 15
        copyBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
        copyBtn.Text = enterMode and "Link" or "Copy"
        copyBtn.Parent = codeBox
        Instance.new("UICorner", copyBtn).CornerRadius = UDim.new(0, 3)
        local timer = Instance.new("TextLabel")
        timer.Size = UDim2.new(1, 0, 0, 18)
        timer.BackgroundTransparency = 1
        timer.Font = fontRegular
        timer.TextSize = 13
        timer.TextColor3 = THEME_MUTED
        timer.TextXAlignment = Enum.TextXAlignment.Left
        timer.Text = ""
        timer.LayoutOrder = 5
        timer.Parent = card
        local invite = info and info.invite and tostring(info.invite) or nil
        if invite and invite ~= "" then
            local inviteRow = Instance.new("Frame")
            inviteRow.Size = UDim2.new(1, 0, 0, 40)
            inviteRow.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
            inviteRow.BackgroundTransparency = 0.97
            inviteRow.BorderSizePixel = 0
            inviteRow.LayoutOrder = 4
            inviteRow.Parent = card
            Instance.new("UICorner", inviteRow).CornerRadius = UDim.new(0, 3)
            local inviteLabel = Instance.new("TextLabel")
            inviteLabel.Position = UDim2.new(0, 14, 0, 0)
            inviteLabel.Size = UDim2.new(1, -110, 1, 0)
            inviteLabel.BackgroundTransparency = 1
            inviteLabel.Font = fontRegular
            inviteLabel.TextSize = 14
            inviteLabel.TextColor3 = THEME_MUTED
            inviteLabel.TextXAlignment = Enum.TextXAlignment.Left
            inviteLabel.TextTruncate = Enum.TextTruncate.AtEnd
            inviteLabel.Text = "Not in the server? " .. invite:gsub("^https?://", "")
            inviteLabel.Parent = inviteRow
            local inviteBtn = Instance.new("TextButton")
            inviteBtn.AnchorPoint = Vector2.new(1, 0.5)
            inviteBtn.Position = UDim2.new(1, -8, 0.5, 0)
            inviteBtn.Size = UDim2.new(0, 84, 0, 28)
            inviteBtn.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
            inviteBtn.BackgroundTransparency = 0.9
            inviteBtn.AutoButtonColor = true
            inviteBtn.Font = fontBold
            inviteBtn.TextSize = 13
            inviteBtn.TextColor3 = THEME_TEXT
            inviteBtn.Text = "Copy invite"
            inviteBtn.Parent = inviteRow
            Instance.new("UICorner", inviteBtn).CornerRadius = UDim.new(0, 3)
            inviteBtn.MouseButton1Click:Connect(function()
                local copied = false
                pcall(function()
                    local clip = setclipboard or toclipboard or (syn and syn.write_clipboard)
                    if clip then clip(invite); copied = true end
                end)
                inviteBtn.Text = copied and "Copied" or "Open it"
                task.delay(1.5, function() if inviteBtn.Parent then inviteBtn.Text = "Copy invite" end end)
            end)
        end
        linkPanel = {
            gui = gui, card = card, title = title, message = message,
            codeLabel = codeLabel, timer = timer, code = code,
            expiresAt = expiresAt, refreshing = false, closed = false,
            enterMode = enterMode, submitBtn = copyBtn,
        }
        local panel = linkPanel
        if enterMode then
            local function submit()
                local entered = tostring(codeLabel.Text or ""):gsub("%s+", "")
                if not entered:match("^%d%d%d%d%d%d$") then
                    timer.Text = "Enter the 6-digit code from /link."
                    return
                end
                copyBtn.Text = "..."
                timer.Text = "Checking the code..."
                sendEvent({ event = "link_code_submit", code = entered })
            end
            copyBtn.MouseButton1Click:Connect(submit)
            codeLabel.FocusLost:Connect(function(enterPressed) if enterPressed then submit() end end)
        end
        if not enterMode then copyBtn.MouseButton1Click:Connect(function()
            local copied = false
            pcall(function()
                local clip = setclipboard or toclipboard or (syn and syn.write_clipboard)
                if clip then clip(tostring(panel.code)); copied = true end
            end)
            copyBtn.Text = copied and "Copied" or "Type it"
            task.delay(1.5, function() if copyBtn.Parent then copyBtn.Text = "Copy" end end)
        end) end
        local fadeIn = TweenInfo.new(0.25, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
        TweenService:Create(card, fadeIn, { BackgroundTransparency = 0.03, Position = UDim2.new(0.5, 0, 0.5, 0) }):Play()
        TweenService:Create(backdrop, fadeIn, { BackgroundTransparency = 0.45 }):Play()
        TweenService:Create(stroke, fadeIn, { Transparency = 0 }):Play()
        if not enterMode then task.spawn(function()
            while not panel.closed and card.Parent do
                local left = math.max(0, math.floor(panel.expiresAt - os.clock()))
                if left > 0 then
                    timer.Text = string.format("Code expires in %d:%02d", math.floor(left / 60), left % 60)
                elseif not panel.refreshing then
                    panel.refreshing = true
                    timer.Text = "Code expired - getting a new one..."
                    pcall(requestNewCode)
                end
                task.wait(1)
            end
        end) end
    end)
end)
local showDiscordLinkError = (function(message)
    local panel = linkPanel
    if not panel or not panel.enterMode then return end
    pcall(function()
        panel.timer.Text = tostring(message or "That code didn't work.")
        if panel.submitBtn then panel.submitBtn.Text = "Link" end
    end)
end)
local function runnerPrint(message)
    local text = tostring(message or "")
    print("[" .. label .. "] " .. text)
    local level = isConsoleSuccess(text) and "success" or "info"
    showConsoleNotification(level, text)
end
local LP_RUNNER_T0 = os.clock()
local function inStartGrace() return (os.clock() - LP_RUNNER_T0) < 20 end
local function runnerQuiet(message)
    local text = tostring(message or "")
    if text == "" then return end
    showConsoleNotification(isConsoleError(text) and "error" or "warning", text)
end
local function runnerLog(message)
    local text = tostring(message or "")
    if text ~= "" then warn("[" .. label .. "] " .. text) end
end
local sha256 = {}
sha256.hmac = (function(key, message)
    local band, rshift, lshift, bxor, bnot = bit32.band, bit32.rshift, bit32.lshift, bit32.bxor, bit32.bnot
    local unpack = table.unpack or unpack
    local rrotate = bit32.rrotate or function(x, n)
        return bxor(rshift(x, n), lshift(x, 32 - n))
    end
    local function add(a, b, c, d, e)
        return (a + b + (c or 0) + (d or 0) + (e or 0)) % 4294967296
    end
local h_init = {
        0x6a09e667, 0xbb67ae85, 0x3c6ef372, 0xa54ff53a,
        0x510e527f, 0x9b05688c, 0x1f83d9ab, 0x5be0cd19
    }
local k = {
        0x428a2f98, 0x71374491, 0xb5c0fbcf, 0xe9b5dba5, 0x3956c25b, 0x59f111f1, 0x923f82a4, 0xab1c5ed5,
        0xd807aa98, 0x12835b01, 0x243185be, 0x550c7dc3, 0x72be5d74, 0x80deb1fe, 0x9bdc06a7, 0xc19bf174,
        0xe49b69c1, 0xefbe4786, 0x0fc19dc6, 0x240ca1cc, 0x2de92c6f, 0x4a7484aa, 0x5cb0a9dc, 0x76f988da,
        0x983e5152, 0xa831c66d, 0xb00327c8, 0xbf597fc7, 0xc6e00bf3, 0xd5a79147, 0x06ca6351, 0x14292967,
        0x27b70a85, 0x2e1b2138, 0x4d2c6dfc, 0x53380d13, 0x650a7354, 0x766a0abb, 0x81c2c92e, 0x92722c85,
        0xa2bfe8a1, 0xa81a664b, 0xc24b8b70, 0xc76c51a3, 0xd192e819, 0xd6990624, 0xf40e3585, 0x106aa070,
        0x19a4c116, 0x1e376c08, 0x2748774c, 0x34b0bcb5, 0x391c0cb3, 0x4ed8aa4a, 0x5b9cca4f, 0x682e6ff3,
        0x748f82ee, 0x78a5636f, 0x84c87814, 0x8cc70208, 0x90befffa, 0xa4506ceb, 0xbef9a3f7, 0xc67178f2
    }
    local function str_to_bytes(str)
        local bytes = {}
        for i = 1, #str do bytes[i] = string.byte(str, i) end
        return bytes
    end
    local function bytes_to_hex(bytes)
        local hex = {}
        for i = 1, #bytes do hex[i] = string.format("%02x", bytes[i]) end
        return table.concat(hex)
    end
    local function block_hash(block, h)
        local w = {}
        for i = 1, 16 do
            w[i] = add(lshift(block[4*i - 3], 24), lshift(block[4*i - 2], 16), lshift(block[4*i - 1], 8), block[4*i])
        end
        for i = 17, 64 do
            local s0 = bxor(bxor(rrotate(w[i-15], 7), rrotate(w[i-15], 18)), rshift(w[i-15], 3))
            local s1 = bxor(bxor(rrotate(w[i-2], 17), rrotate(w[i-2], 19)), rshift(w[i-2], 10))
            w[i] = add(w[i-16], s0, w[i-7], s1)
        end
        local a, b, c, d, e, f, g, h_val = h[1], h[2], h[3], h[4], h[5], h[6], h[7], h[8]
        for i = 1, 64 do
            local S1 = bxor(bxor(rrotate(e, 6), rrotate(e, 11)), rrotate(e, 25))
            local ch = bxor(band(e, f), band(bnot(e), g))
            local temp1 = add(h_val, S1, ch, k[i], w[i])
            local S0 = bxor(bxor(rrotate(a, 2), rrotate(a, 13)), rrotate(a, 22))
            local maj = bxor(bxor(band(a, b), band(a, c)), band(b, c))
            local temp2 = add(S0, maj)
            h_val = g; g = f; f = e; e = add(d, temp1); d = c; c = b; b = a; a = add(temp1, temp2)
        end
        h[1] = add(h[1], a); h[2] = add(h[2], b); h[3] = add(h[3], c); h[4] = add(h[4], d)
        h[5] = add(h[5], e); h[6] = add(h[6], f); h[7] = add(h[7], g); h[8] = add(h[8], h_val)
    end
    local function digest(str)
        local h = { unpack(h_init) }
        local bytes = str_to_bytes(str)
        local bit_len = #bytes * 8
        bytes[#bytes + 1] = 0x80
        while (#bytes % 64) ~= 56 do bytes[#bytes + 1] = 0 end
        for i = 7, 0, -1 do bytes[#bytes + 1] = band(rshift(bit_len, i * 8), 0xFF) end
        for chunk = 1, #bytes / 64 do
            local block = {}
            for i = 1, 64 do block[i] = bytes[(chunk-1)*64 + i] end
            block_hash(block, h)
        end
        local result = {}
        for _, val in ipairs(h) do
            for i = 3, 0, -1 do result[#result + 1] = band(rshift(val, i * 8), 0xFF) end
        end
        return result
    end
    local key_bytes = str_to_bytes(key)
    if #key_bytes > 64 then key_bytes = digest(key) end
    while #key_bytes < 64 do key_bytes[#key_bytes + 1] = 0 end
    local ipad, opad = {}, {}
    for i = 1, 64 do ipad[i] = bxor(key_bytes[i], 0x36); opad[i] = bxor(key_bytes[i], 0x5C) end
    local inner_payload = {}
    for _, b in ipairs(ipad) do inner_payload[#inner_payload + 1] = string.char(b) end
    for _, b in ipairs(str_to_bytes(message)) do inner_payload[#inner_payload + 1] = string.char(b) end
    local inner_hash = digest(table.concat(inner_payload))
    local outer_payload = {}
    for _, b in ipairs(opad) do outer_payload[#outer_payload + 1] = string.char(b) end
    for _, b in ipairs(inner_hash) do outer_payload[#outer_payload + 1] = string.char(b) end
    return bytes_to_hex(digest(table.concat(outer_payload)))
end)
local LP_WORKER = {}
local LP_WORKERS = (function()
    local ok, g = pcall(function() return (getgenv and getgenv()) or shared or _G end)
    if not ok or type(g) ~= "table" then return {} end
    if type(g._lp_workers) ~= "table" then g._lp_workers = {} end
    return g._lp_workers
end)()
local function lpSliceLimit()
    local now = os.clock()
    LP_WORKERS[LP_WORKER] = now
    local n = 0
    for k, t in pairs(LP_WORKERS) do
        if now - t > 0.25 then LP_WORKERS[k] = nil else n = n + 1 end
    end
    return 0.006 / math.max(1, n)
end
local FK = { sk = nil, ct = {}, HEX = {}, B64 = {} }
for i = 0, 9 do FK.HEX[48 + i] = i end
for i = 0, 5 do FK.HEX[97 + i] = 10 + i; FK.HEX[65 + i] = 10 + i end
do
    local alphabet = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
    for i = 1, 64 do FK.B64[alphabet:byte(i)] = i - 1 end
end
FK.hexToBytes = function(hex)
    local HEX, t = FK.HEX, {}
    for i = 1, #hex - 1, 2 do t[#t + 1] = string.char((HEX[hex:byte(i)] or 0) * 16 + (HEX[hex:byte(i + 1)] or 0)) end
    return table.concat(t)
end
FK.toHex = function(s)
    local t = {}
    for i = 1, #s do t[i] = string.format("%02x", s:byte(i)) end
    return table.concat(t)
end
FK.b64decode = (function(s)
    local B64 = {}
    do
        local alphabet = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
        for i = 1, 64 do B64[string.byte(alphabet, i)] = i - 1 end
    end
    local unpack, schar, sbyte = table.unpack or unpack, string.char, string.byte
    local band, rshift = bit32.band, bit32.rshift
    local len, pad = #s, 0
    if sbyte(s, len) == 61 then pad = pad + 1 end
    if sbyte(s, len - 1) == 61 then pad = pad + 1 end
    local out, outn, i = {}, 0, 1
    local clock, sliceStart, wait = os.clock, os.clock(), task and task.wait
    while i <= len do
        local j = i + 4095
        if j > len then j = len end
        local src = { sbyte(s, i, j) }
        local dst, m = {}, 0
        for k = 1, #src, 4 do
            local n = (B64[src[k]] or 0) * 262144 + (B64[src[k + 1]] or 0) * 4096 + (B64[src[k + 2]] or 0) * 64 + (B64[src[k + 3]] or 0)
            dst[m + 1] = rshift(n, 16)
            dst[m + 2] = band(rshift(n, 8), 255)
            dst[m + 3] = band(n, 255)
            m = m + 3
        end
        if j == len then m = m - pad end
        outn = outn + 1
        out[outn] = schar(unpack(dst, 1, m))
        i = j + 1
        if wait and clock() - sliceStart > lpSliceLimit() then wait(); sliceStart = clock() end
    end
    return table.concat(out)
end)
FK.chacha = (function(key, nonce, data, offset)
    local bxor, lrot = bit32.bxor, bit32.lrotate
    local schar, sbyte, ssub, sunpack, spack = string.char, string.byte, string.sub, string.unpack, string.pack
    local function le32(s, o)
        local a, b, c, d = sbyte(s, o, o + 3)
        return a + b * 256 + c * 65536 + d * 16777216
    end
    local M = 4294967296
    local s0, s1, s2, s3 = 0x61707865, 0x3320646e, 0x79622d32, 0x6b206574
    local s4, s5, s6, s7 = le32(key, 1), le32(key, 5), le32(key, 9), le32(key, 13)
    local s8, s9, s10, s11 = le32(key, 17), le32(key, 21), le32(key, 25), le32(key, 29)
    local s13, s14, s15 = le32(nonce, 1), le32(nonce, 5), le32(nonce, 9)
    local FMT = "<I4I4I4I4I4I4I4I4I4I4I4I4I4I4I4I4"
    local final, pos = #data, offset + 1
    local out, outn, counter = {}, 0, 0
    local doubleRounds = 4 
    local clock, sliceStart = os.clock, os.clock()
    while pos <= final do
        local n = final - pos + 1
        local chunk
        if n >= 64 then n = 64; chunk = ssub(data, pos, pos + 63)
        else chunk = ssub(data, pos, final) .. string.rep("\0", 64 - n) end
        local d0, d1, d2, d3, d4, d5, d6, d7, d8, d9, d10, d11, d12, d13, d14, d15 = sunpack(FMT, chunk)
        local x0, x1, x2, x3 = s0, s1, s2, s3
        local x4, x5, x6, x7 = s4, s5, s6, s7
        local x8, x9, x10, x11 = s8, s9, s10, s11
        local x12, x13, x14, x15 = counter, s13, s14, s15
        for _ = 1, doubleRounds do
            x0=(x0+x4)%M; x12=lrot(bxor(x12,x0),16); x8=(x8+x12)%M; x4=lrot(bxor(x4,x8),12); x0=(x0+x4)%M; x12=lrot(bxor(x12,x0),8); x8=(x8+x12)%M; x4=lrot(bxor(x4,x8),7)
            x1=(x1+x5)%M; x13=lrot(bxor(x13,x1),16); x9=(x9+x13)%M; x5=lrot(bxor(x5,x9),12); x1=(x1+x5)%M; x13=lrot(bxor(x13,x1),8); x9=(x9+x13)%M; x5=lrot(bxor(x5,x9),7)
            x2=(x2+x6)%M; x14=lrot(bxor(x14,x2),16); x10=(x10+x14)%M; x6=lrot(bxor(x6,x10),12); x2=(x2+x6)%M; x14=lrot(bxor(x14,x2),8); x10=(x10+x14)%M; x6=lrot(bxor(x6,x10),7)
            x3=(x3+x7)%M; x15=lrot(bxor(x15,x3),16); x11=(x11+x15)%M; x7=lrot(bxor(x7,x11),12); x3=(x3+x7)%M; x15=lrot(bxor(x15,x3),8); x11=(x11+x15)%M; x7=lrot(bxor(x7,x11),7)
            x0=(x0+x5)%M; x15=lrot(bxor(x15,x0),16); x10=(x10+x15)%M; x5=lrot(bxor(x5,x10),12); x0=(x0+x5)%M; x15=lrot(bxor(x15,x0),8); x10=(x10+x15)%M; x5=lrot(bxor(x5,x10),7)
            x1=(x1+x6)%M; x12=lrot(bxor(x12,x1),16); x11=(x11+x12)%M; x6=lrot(bxor(x6,x11),12); x1=(x1+x6)%M; x12=lrot(bxor(x12,x1),8); x11=(x11+x12)%M; x6=lrot(bxor(x6,x11),7)
            x2=(x2+x7)%M; x13=lrot(bxor(x13,x2),16); x8=(x8+x13)%M; x7=lrot(bxor(x7,x8),12); x2=(x2+x7)%M; x13=lrot(bxor(x13,x2),8); x8=(x8+x13)%M; x7=lrot(bxor(x7,x8),7)
            x3=(x3+x4)%M; x14=lrot(bxor(x14,x3),16); x9=(x9+x14)%M; x4=lrot(bxor(x4,x9),12); x3=(x3+x4)%M; x14=lrot(bxor(x14,x3),8); x9=(x9+x14)%M; x4=lrot(bxor(x4,x9),7)
        end
        local piece = spack(FMT,
            bxor(d0,(x0+s0)%M), bxor(d1,(x1+s1)%M), bxor(d2,(x2+s2)%M), bxor(d3,(x3+s3)%M),
            bxor(d4,(x4+s4)%M), bxor(d5,(x5+s5)%M), bxor(d6,(x6+s6)%M), bxor(d7,(x7+s7)%M),
            bxor(d8,(x8+s8)%M), bxor(d9,(x9+s9)%M), bxor(d10,(x10+s10)%M), bxor(d11,(x11+s11)%M),
            bxor(d12,(x12+counter)%M), bxor(d13,(x13+s13)%M), bxor(d14,(x14+s14)%M), bxor(d15,(x15+s15)%M))
        outn = outn + 1
        out[outn] = n == 64 and piece or ssub(piece, 1, n)
        pos = pos + n
        counter = counter + 1
        if counter % 16 == 0 and clock() - sliceStart > lpSliceLimit() then task.wait(); sliceStart = clock() end
    end
    return table.concat(out)
end)
FK.unpack = (function(pt)
    local sbyte, ssub, schar = string.byte, string.sub, string.char
    local tmove, unpack = table.move, table.unpack or unpack
    local flag = sbyte(pt, 1)
    if flag == 0 then return ssub(pt, 2) end
    if flag ~= 1 then return nil, "bad format" end
    local a, b, c, d = sbyte(pt, 2, 5)
    local outLen = a + b * 256 + c * 65536 + d * 16777216
    local buf = table.create and table.create(outLen) or {}
    local n, ip, op = #pt, 6, 0
    local clock, sliceStart, seqs = os.clock, os.clock(), 0
    while ip <= n do
        local token = sbyte(pt, ip); ip = ip + 1
        local litLen = (token - token % 16) / 16
        if litLen == 15 then
            local e
            repeat e = sbyte(pt, ip); ip = ip + 1; litLen = litLen + e until e ~= 255
        end
        if litLen > 0 then
            local s, last = ip, ip + litLen - 1
            while s <= last do
                local t = s + 3999
                if t > last then t = last end
                tmove({ sbyte(pt, s, t) }, 1, t - s + 1, op + 1, buf)
                op = op + (t - s + 1)
                s = t + 1
            end
            ip = last + 1
        end
        if ip > n then break end
        local o1, o2 = sbyte(pt, ip, ip + 1); ip = ip + 2
        local offset = o1 + o2 * 256
        local ml = token % 16
        if ml == 15 then
            local e
            repeat e = sbyte(pt, ip); ip = ip + 1; ml = ml + e until e ~= 255
        end
        ml = ml + 4
        local from = op - offset + 1
        if offset == 0 or from < 1 then return nil, "bad match" end
        if offset >= ml then
            tmove(buf, from, from + ml - 1, op + 1)
        else
            for k = 0, ml - 1 do buf[op + 1 + k] = buf[from + k] end
        end
        op = op + ml
        seqs = seqs + 1
        if seqs % 32 == 0 and clock() - sliceStart > lpSliceLimit() then task.wait(); sliceStart = clock() end
    end
    if op ~= outLen then return nil, "length mismatch" end
    local out, outn = {}, 0
    for i = 1, op, 4000 do
        outn = outn + 1
        out[outn] = schar(unpack(buf, i, math.min(i + 3999, op)))
    end
    return table.concat(out)
end)
FK.polyHash = (function(raw, r1, r2, r3, r4)
    local byte = string.byte
    local P = 67108859
    local h1, h2, h3, h4 = 0, 0, 0, 0
    local n = #raw
    local full = n - n % 3
    local clock, sliceStart, wait = os.clock, os.clock(), task and task.wait
    for i = 1, full, 3 do
        if i % 24576 == 1 and wait and clock() - sliceStart > lpSliceLimit() then wait(); sliceStart = clock() end
        local a, b, c = byte(raw, i, i + 2)
        local m = a * 65536 + b * 256 + c
        h1 = (h1 * r1 + m) % P
        h2 = (h2 * r2 + m) % P
        h3 = (h3 * r3 + m) % P
        h4 = (h4 * r4 + m) % P
    end
    local rem = n - full
    if rem > 0 then
        local m
        if rem == 1 then
            m = byte(raw, full + 1)
        else
            local a, b = byte(raw, full + 1, full + 2)
            m = a * 256 + b
        end
        h1 = (h1 * r1 + m) % P
        h2 = (h2 * r2 + m) % P
        h3 = (h3 * r3 + m) % P
        h4 = (h4 * r4 + m) % P
    end
    local len = n % P
    return (h1 * r1 + len) % P, (h2 * r2 + len) % P, (h3 * r3 + len) % P, (h4 * r4 + len) % P
end)
FK.fullTag = function(skHex, blockId, raw)
    local P = 67108859
    local h = sha256.hmac(skHex, "fkmk:" .. blockId .. ":" .. #raw .. ":" .. FK.toHex(string.sub(raw, 1, 44)))
    local w = {}
    for i = 1, 8 do w[i] = tonumber(string.sub(h, (i - 1) * 8 + 1, i * 8), 16) end
    local h1, h2, h3, h4 = FK.polyHash(raw, 1 + w[1] % (P - 1), 1 + w[2] % (P - 1), 1 + w[3] % (P - 1), 1 + w[4] % (P - 1))
    return string.format("%07x%07x%07x%07x", (h1 + w[5]) % P, (h2 + w[6]) % P, (h3 + w[7]) % P, (h4 + w[8]) % P)
end
FK.decrypt = function(ent, blockId)
    local sk = (type(ent) == "table" and type(ent.k) == "string" and ent.k ~= "") and ent.k or FK.sk
    if type(sk) ~= "string" or sk == "" then return nil, "no session key" end
    if type(ent) ~= "table" or type(ent.b) ~= "string" or type(ent.w) ~= "string" or #ent.b < 60 then return nil, "bad block" end
    local raw = FK.b64decode(ent.b)
    ent.b = nil
    if #raw < 44 then return nil, "bad block" end
    if type(ent.s) ~= "string" or FK.fullTag(sk, blockId, raw) ~= ent.s then lpMark("blob MAC FAILED " .. tostring(blockId)); return nil, "blob MAC failed" end
    lpMark("blob MAC ok " .. tostring(blockId))
    local pad = FK.hexToBytes(sha256.hmac(sk, "fkwrap:" .. blockId))
    local w = FK.hexToBytes(ent.w)
    if #pad ~= 32 or #w ~= 32 then return nil, "bad key" end
    local kb = {}
    for i = 1, 32 do kb[i] = string.char(bit32.bxor(w:byte(i), pad:byte(i))) end
    local bk = table.concat(kb)
    local bkHex = FK.toHex(bk)
    local nonce = raw:sub(33, 44)
    local clen = #raw - 44
    local lenLE = string.char(clen % 256, math.floor(clen / 256) % 256, math.floor(clen / 65536) % 256, math.floor(clen / 16777216) % 256)
    if sha256.hmac(bkHex, "lpfk4" .. nonce .. lenLE .. raw:sub(45, 44 + 8192)) ~= FK.toHex(raw:sub(1, 32)) then
        return nil, "integrity check failed"
    end
    local packed = FK.chacha(bk, nonce, raw, 44)
    raw = nil
    return FK.unpack(packed)
end
FK.get = function(blockId)
    local waited = 0
    while not FK.ct[blockId] and waited < 60 do task.wait(0.1); waited = waited + 0.1 end
    local ent = FK.ct[blockId]
    if type(ent) ~= "table" then return nil end
    if blockId == "fk_main" then FK.ct[blockId] = nil end
    lpMark("preparing script")
    local decT = os.clock()
    local src, err = FK.decrypt(ent, blockId)
    LP_DEC.ms = LP_DEC.ms + (os.clock() - decT) * 1000
    lpMark("script prepared")
    if not src then runnerWarn("Encrypted script could not be unlocked (" .. tostring(err) .. ")") end
    return src
end
pcall(function() if getgenv then getgenv().__LP_FK = FK.get end end)
pcall(function() if _G then _G.__LP_FK = FK.get end end)
lpMark("loader started")
local decryptXORNative = (function(hexText, secret)
    local HEX_NIBBLE = {}
    for i = 0, 9 do HEX_NIBBLE[48 + i] = i end
    for i = 0, 5 do HEX_NIBBLE[97 + i] = 10 + i; HEX_NIBBLE[65 + i] = 10 + i end
    local DECRYPT_BATCH = 4096          
    local DECRYPT_YIELD_EVERY = 262144  
    local unpack = table.unpack or unpack
    local n = #secret
    local keyBytes = { string.byte(secret, 1, n) }
    local stream = {}
    for r = 0, n - 1 do
        stream[r] = keyBytes[((r + keyBytes[r + 1]) % n) + 1]
    end
    local bxor, char, sbyte, concat = bit32.bxor, string.char, string.byte, table.concat
    local total = #hexText
    local canYield = total > DECRYPT_YIELD_EVERY and task and task.wait
    local out = {}
    local r = 0
    local sliceStart = os.clock()
    local i = 1
    while i <= total do
        local j = i + DECRYPT_BATCH - 1
        if j > total then j = total end
        local bytes = { sbyte(hexText, i, j) }
        local batch = {}
        local bn = 0
        for k = 1, #bytes - 1, 2 do
            local hi, lo = HEX_NIBBLE[bytes[k]], HEX_NIBBLE[bytes[k + 1]]
            if hi and lo then
                bn = bn + 1
                batch[bn] = bxor(hi * 16 + lo, stream[r])
                r = r + 1
                if r == n then r = 0 end
            end
        end
        local parts = {}
        for s = 1, bn, 1024 do
            local e = s + 1023
            if e > bn then e = bn end
            parts[#parts + 1] = char(unpack(batch, s, e))
        end
        out[#out + 1] = concat(parts)
        i = j + 1
        if canYield and os.clock() - sliceStart > lpSliceLimit() then
            task.wait()
            sliceStart = os.clock()
        end
    end
    return concat(out)
end)
local TOKEN_KEY = nil
local function decryptXOR(hexText, seedKey)
    return decryptXORNative(hexText, seedKey .. (TOKEN_KEY or SECRET_KEY))
end
local DEVICE_ID_FILE = "luaprotect_device.id"
local function persistentDeviceId()
    local id
    pcall(function()
        if isfile and readfile and isfile(DEVICE_ID_FILE) then
            local saved = tostring(readfile(DEVICE_ID_FILE)):gsub("%s", "")
            if saved:match("^LP%-%x+$") and #saved >= 35 then id = saved end
        end
    end)
    if id then return id end
    pcall(function()
        if not writefile then return end
        local http = game:GetService("HttpService")
        local fresh = "LP-" .. (http:GenerateGUID(false) .. http:GenerateGUID(false)):gsub("[^%x]", ""):lower()
        writefile(DEVICE_ID_FILE, fresh)
        if isfile and readfile and isfile(DEVICE_ID_FILE) and tostring(readfile(DEVICE_ID_FILE)):gsub("%s", "") == fresh then id = fresh end
    end)
    return id
end
local hwid = "Fallback-HWID-" .. tostring(userId)
pcall(function()
    if gethwid then hwid = gethwid()
    elseif syn and syn.gethwid then hwid = syn.gethwid()
    else hwid = persistentDeviceId() or hwid end
end)
local executor = "Unknown"
pcall(function()
    local function getVal(fnName)
        if getgenv then
            local ok, val = pcall(function() return getgenv()[fnName] end)
            if ok and val ~= nil then return val end
        end
        if _G then
            local ok, val = pcall(function() return _G[fnName] end)
            if ok and val ~= nil then return val end
        end
        if shared then
            local ok, val = pcall(function() return shared[fnName] end)
            if ok and val ~= nil then return val end
        end
        local bare = ({
            identifyexecutor = function() return identifyexecutor end,
            getexecutorname = function() return getexecutorname end,
            getexecutor = function() return getexecutor end,
            getexecutorinfo = function() return getexecutorinfo end,
        })[fnName]
        if bare then
            local ok, val = pcall(bare)
            if ok and val ~= nil then return val end
        end
        return nil
    end
    local idFn = getVal("identifyexecutor")
        or getVal("getexecutorname")
        or getVal("getexecutor")
        or (syn and syn.identifyexecutor)
        or (delta and delta.identifyexecutor)
        or (fluxus and fluxus.identifyexecutor)
    if type(idFn) == "function" then
        local ok, res1, res2 = pcall(idFn)
        if ok and res1 then
            if type(res1) == "string" and res1 ~= "" then
                local ver = (type(res2) == "string" and res2 ~= "") and (" " .. res2) or ""
                executor = res1 .. ver
            elseif type(res1) == "table" then
                executor = tostring(res1.name or res1.Name or res1[1] or "Unknown")
            end
        end
    end
    if executor == "Unknown" then
        local infoFn = getVal("getexecutorinfo")
        if type(infoFn) == "function" then
            local ok, info = pcall(infoFn)
            if ok and info then
                if type(info) == "table" then
                    executor = tostring(info.name or info.Name or info[1] or "Unknown")
                elseif type(info) == "string" and info ~= "" then
                    executor = info
                end
            end
        end
    end
    if executor == "Unknown" then
        if getVal("POTASSIUM_LOADED") or getVal("potassium") then executor = "Potassium"
        elseif getVal("SOLARA_LOADED") or getVal("solara") then executor = "Solara"
        elseif getVal("WAVE_LOADED") or getVal("wave") then executor = "Wave"
        elseif getVal("DELTA_LOADED") or getVal("delta") then executor = "Delta"
        elseif getVal("CODEX_LOADED") or getVal("codex") then executor = "Codex"
        elseif getVal("MACSPLOIT_LOADED") or getVal("macsploit") then executor = "MacSploit"
        elseif getVal("VELOCITY_LOADED") or getVal("velocity") then executor = "Velocity"
        elseif getVal("VOLT_LOADED") or getVal("volt") then executor = "Volt"
        elseif getVal("XENO_LOADED") or getVal("xeno") then executor = "Xeno"
        elseif getVal("SWIFT_LOADED") or getVal("swift") then executor = "Swift"
        elseif getVal("KRNL_LOADED") or getVal("krnl") then executor = "KRNL"
        elseif getVal("HYDROGEN_LOADED") or getVal("hydrogen") then executor = "Hydrogen"
        elseif getVal("FLUXUS_LOADED") or getVal("fluxus") then executor = "Fluxus"
        elseif getVal("ARCEUS_LOADED") or getVal("arceus") then executor = "Arceus"
        elseif getVal("CELERY_LOADED") or getVal("celery") then executor = "Celery"
        elseif getVal("APPLEWARE_LOADED") or getVal("appleware") then executor = "Appleware"
        elseif getVal("CUBIX_LOADED") or getVal("cubix") then executor = "Cubix"
        elseif getVal("NEZUR_LOADED") or getVal("nezur") then executor = "Nezur"
        elseif getVal("REAL_LOADED") or getVal("real") then executor = "Real"
        elseif getVal("MADIUM_LOADED") or getVal("madium") then executor = "Madium"
        elseif getVal("COSMIC_LOADED") or getVal("cosmic") then executor = "Cosmic"
        elseif syn then executor = "Synapse" end
    end
end)
local isLowSyncExecutor = false
pcall(function()
    local execLower = string.lower(tostring(executor or ""))
    isLowSyncExecutor = execLower:find("xeno", 1, true) ~= nil
        or execLower:find("solara", 1, true) ~= nil
        or execLower:find("delta", 1, true) ~= nil
        or execLower:find("potassium", 1, true) ~= nil
        or execLower:find("arceus", 1, true) ~= nil
        or execLower:find("^real%f[%A]") ~= nil
end)
local isEnvironmentTampered = false
pcall(function()
    if type(math) ~= "table" or type(math.floor) ~= "function" then isEnvironmentTampered = true end
    if type(string) ~= "table" or type(string.byte) ~= "function" or type(string.char) ~= "function" then isEnvironmentTampered = true end
    if type(table) ~= "table" or type(table.concat) ~= "function" or type(table.insert) ~= "function" then isEnvironmentTampered = true end
    if type(bit32) ~= "table" or type(bit32.bxor) ~= "function" then isEnvironmentTampered = true end
end)
if isEnvironmentTampered then
    SECRET_KEY = string.reverse(tostring(SECRET_KEY)) .. "_TAMPERED"
end
local SCRIPT_TAG = (SCRIPT_ID ~= "" and SCRIPT_ID ~= "Oj2byC2DuX_FMSx0") and tostring(SCRIPT_ID) or "default"
local _LP_STORE = nil
pcall(function()
    local g = (getgenv and getgenv()) or shared or _G
    if g then
        if type(g._luaprotect_store) ~= "table" then
            g._luaprotect_store = {
                sockets = {},
                sessions = {},
                invocations = {},
                executed = {},
                keys = {},
                rids = {},
                run_ids = {}
            }
        end
        _LP_STORE = g._luaprotect_store
        if getgenv then getgenv()._luaprotect_store = _LP_STORE end
        if shared then shared._luaprotect_store = _LP_STORE end
        if _G then _G._luaprotect_store = _LP_STORE end
    end
end)
if _LP_STORE then
    if _LP_STORE.fk_keys and _LP_STORE.fk_keys[SCRIPT_TAG] then FK.sk = _LP_STORE.fk_keys[SCRIPT_TAG] end
end
lpMark("store ready")
local _SAFE_GE = safeGenv()
local _PARENT_WS = (_LP_STORE and _LP_STORE.sockets[SCRIPT_TAG]) or (SCRIPT_TAG == "default" and ((_SAFE_GE and _SAFE_GE.sentinel_ws) or (shared and shared.sentinel_ws) or (_G and _G.sentinel_ws)) or nil)
local _PARENT_KEY = (_LP_STORE and _LP_STORE.keys[SCRIPT_TAG]) or (SCRIPT_TAG == "default" and ((_SAFE_GE and _SAFE_GE._luaprotect_key) or (shared and shared._luaprotect_key) or (_G and _G._luaprotect_key)) or nil)
local _PERSISTED_RUNNER_ID = (_LP_STORE and _LP_STORE.rids[SCRIPT_TAG]) or (SCRIPT_TAG == "default" and ((_SAFE_GE and _SAFE_GE._luaprotect_rid) or (shared and shared._luaprotect_rid) or (_G and _G._luaprotect_rid)) or nil)
local _PERSISTED_RUN_ID = (_LP_STORE and _LP_STORE.run_ids[SCRIPT_TAG]) or (SCRIPT_TAG == "default" and ((_SAFE_GE and _SAFE_GE._luaprotect_run_id) or (shared and shared._luaprotect_run_id) or (_G and _G._luaprotect_run_id)) or nil)
if IS_TELEPORT_RECONNECT then
    if HANDOFF_RUNNER_ID ~= "" then _PERSISTED_RUNNER_ID = HANDOFF_RUNNER_ID end
    if HANDOFF_KEY ~= "" then _PARENT_KEY = HANDOFF_KEY end
    if HANDOFF_RUN_ID ~= "" then _PERSISTED_RUN_ID = HANDOFF_RUN_ID end
end
local IS_NESTED_IMPORT = ((_CFG.NESTED_IMPORT ~= nil and _CFG.NESTED_IMPORT ~= "") and _CFG.NESTED_IMPORT or "0") == "1"
local IS_FRESH_FALLBACK = false
local MY_LAST_CONNECT_ATTEMPT = 0
local INVOCATION_MARKER = table.concat({
    tostring(os.time()),
    tostring(math.floor(os.clock() * 1000000)),
    tostring(math.random(100000, 999999)),
    tostring({})
}, ":")
local INVOCATION_OWNER = (safeGenv() and safeGenv().sentinel_invocation)
    or (shared and shared.sentinel_invocation)
    or (_G and _G.sentinel_invocation)
if _LP_STORE and _LP_STORE.invocations[SCRIPT_TAG] then
    INVOCATION_OWNER = _LP_STORE.invocations[SCRIPT_TAG]
elseif SCRIPT_TAG ~= "default" then
    INVOCATION_OWNER = nil
end
if not IS_NESTED_IMPORT and not IS_TELEPORT_RECONNECT then
    if _LP_STORE then _LP_STORE.invocations[SCRIPT_TAG] = INVOCATION_MARKER end
    if SCRIPT_TAG == "default" then
        do local _ge = safeGenv(); if _ge then _ge.sentinel_invocation = INVOCATION_MARKER end end
        if shared then shared.sentinel_invocation = INVOCATION_MARKER end
        if _G then _G.sentinel_invocation = INVOCATION_MARKER end
    end
    INVOCATION_OWNER = INVOCATION_MARKER
    if _LP_STORE then _LP_STORE.executed[SCRIPT_TAG] = {} end
    if SCRIPT_TAG == "default" then
        do local _ge = safeGenv(); if _ge then _ge._luaprotect_executed = {} end end
        if shared then shared._luaprotect_executed = {} end
        if _G then _G._luaprotect_executed = {} end
    end
end
local canUseParentImport = false
if IS_NESTED_IMPORT and not canUseParentImport then
    IS_FRESH_FALLBACK = true
end
if canUseParentImport then
    local parentImportSucceeded = false
    local requestFunc = (syn and syn.request) or request or http_request or (http and http.request)
    local childRunnerId, childKey = nil, nil
    local importCheck = nil
    local importRequestId = nil
    do
        local keyUrl = HOST_URL .. "/api/runner-key?scriptId=" .. SCRIPT_ID
        local keyBody = nil
        local IMPORT_KEY_MAX_RETRIES = 3
        for _attempt = 1, IMPORT_KEY_MAX_RETRIES do
            keyBody = nil
            importCheck = nil
            local requestTransportFailed = false
            if requestFunc then
                local ok, res = pcall(requestFunc, { Url = keyUrl, Method = "GET" })
                if ok and res then
                    importCheck = tostring(res.StatusCode or res.status or "unknown")
                    importRequestId = res.Headers and (res.Headers["X-LuaProtect-Request-Id"] or res.Headers["x-luaprotect-request-id"])
                    local statusCode = tonumber(res.StatusCode or res.status)
                    if statusCode == 200 then
                        keyBody = res.Body
                    elseif statusCode == 429 then
                        local retryAfter = 5
                        pcall(function()
                            local h = res.Headers or res.headers or {}
                            local ra = h["Retry-After"] or h["retry-after"]
                            if ra then retryAfter = tonumber(ra) or 5 end
                        end)
                        waitWithCountdown(retryAfter)
                    end
                else
                    importCheck = "request-error"
                    requestTransportFailed = true
                end
            else
                requestTransportFailed = true
            end
            if not keyBody and requestTransportFailed and statusCode ~= 429 then
                local ok, response = pcall(function() return game:HttpGet(keyUrl) end)
                if ok then keyBody = response else importCheck = importCheck or "httpget-error" end
            end
            if keyBody then break end
        end
        if keyBody then
            local ok, data = pcall(HttpService.JSONDecode, HttpService, keyBody)
            if ok and data and data.runnerId and data.key then
                childRunnerId = tostring(data.runnerId)
                childKey = tostring(data.key)
            end
        end
    end
    if childKey and childRunnerId then
        local url = HOST_URL .. ("/api/script-content/") .. SCRIPT_ID
        local timestamp = tostring(os.time())
        pcall(function()
            local serverTime = workspace:GetServerTimeNow()
            if serverTime and serverTime > 0 then timestamp = tostring(math.floor(serverTime)) end
        end)
        local chars = "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789"
        local nonce = {}
        local rng = Random.new()
        for _ = 1, (16) do
            local idx = rng:NextInteger(1, #chars)
            table.insert(nonce, chars:sub(idx, idx))
        end
        nonce = table.concat(nonce)
        local sigPayload = tostring(userId) .. "." .. tostring(hwid) .. "." .. timestamp .. "." .. nonce .. ".0"
        local signature = sha256.hmac(childKey, sigPayload)
        local body = nil
        local bodyFromSigned = false
        if requestFunc then
            local ok, res = pcall(requestFunc, { Url = url, Method = "GET", Headers = {
                ["X-Signature"] = signature, ["X-Timestamp"] = timestamp, ["X-Nonce"] = nonce,
                ["X-User-Id"] = tostring(userId), ["X-Hwid"] = tostring(hwid), ["X-Runner-Id"] = childRunnerId
            }})
            if ok and res and res.StatusCode == 200 then body = res.Body; bodyFromSigned = true end
        end
        if not body and not bodyFromSigned then
            importCheck = importCheck or "signed-request-failed"
        end
        if body then
            local refused = false
            if not bodyFromSigned then
                if body:sub(1, 1) == "{" then
                    pcall(function()
                        local data = HttpService:JSONDecode(body)
                        if data and (data.error or data.message) then
                            runnerWarn("Import error: " .. tostring(data.error or data.message))
                        end
                    end)
                    refused = true
                elseif body:sub(1, 2) == "--" then
                    runnerWarn("Import refused: " .. body:sub(1, 120))
                    refused = true
                end
            end
            if not refused then
                body = body:gsub("\239\187\191", "")
                body = body:gsub("\226\128[\139-\143]", "")
                local fn, err = loadstring(body)
                if fn then
                    parentImportSucceeded = true
                    local execOk, execErr = pcall(fn)
                    if not execOk then
                        runnerWarn("Import execution error: " .. tostring(execErr))
                    end
                else
                    runnerWarn("Import loadstring error: " .. tostring(err))
                end
            end
        else
            local suffix = importCheck and (" (API check " .. tostring(importCheck) .. (importRequestId and (", request " .. tostring(importRequestId)) or "") .. ")") or ""
            runnerQuiet("Failed to import script " .. SCRIPT_ID .. suffix)
        end
    else
        runnerQuiet("Could not mint import key for " .. SCRIPT_ID .. " - falling back to live delivery")
    end
    if parentImportSucceeded then return end
    IS_FRESH_FALLBACK = true
end
if IS_FRESH_FALLBACK and not IS_TELEPORT_RECONNECT then
    if _LP_STORE then _LP_STORE.invocations[SCRIPT_TAG] = INVOCATION_MARKER end
    if SCRIPT_TAG == "default" then
        do local _ge = safeGenv(); if _ge then _ge.sentinel_invocation = INVOCATION_MARKER end end
        if shared then shared.sentinel_invocation = INVOCATION_MARKER end
        if _G then _G.sentinel_invocation = INVOCATION_MARKER end
    end
    INVOCATION_OWNER = INVOCATION_MARKER
end
local function fetchRunnerKey(forceFresh)
    if not forceFresh and SECRET_KEY and SECRET_KEY ~= "" and SECRET_KEY ~= "9b5b11fbd962bbae5f0499b3e8242b4206653ec937e7c09004f5c2b4474f0914"
       and RUNNER_ID and RUNNER_ID ~= "" and RUNNER_ID ~= "bca7c6e00ed55264ab634261797043cb" then
        if _LP_STORE then
            _LP_STORE.keys[SCRIPT_TAG] = SECRET_KEY
            _LP_STORE.rids[SCRIPT_TAG] = RUNNER_ID
        end
        if SCRIPT_TAG == "default" then
            do
                local _ge = safeGenv()
                if _ge then
                    _ge._luaprotect_key = SECRET_KEY
                    _ge._luaprotect_rid = RUNNER_ID
                end
            end
            if shared then
                shared._luaprotect_key = SECRET_KEY
                shared._luaprotect_rid = RUNNER_ID
            end
            if _G then
                _G._luaprotect_key = SECRET_KEY
                _G._luaprotect_rid = RUNNER_ID
            end
        end
        return true
    end
    if IS_TELEPORT_RECONNECT and not forceFresh then
        if not _PERSISTED_RUNNER_ID or not _PERSISTED_RUN_ID or not _PARENT_KEY then
            runnerWarn("Cannot restore continuous session identity; please re-execute the script")
            return false
        end
        RUNNER_ID = tostring(_PERSISTED_RUNNER_ID)
        SECRET_KEY = tostring(_PARENT_KEY)
        return true
    end
    local url = HOST_URL .. ("/api/runner-key")
    if SCRIPT_ID ~= "" and SCRIPT_ID ~= "Oj2byC2DuX_FMSx0" then url = url .. "?scriptId=" .. SCRIPT_ID end
    local body = nil
    local keyCheck = nil
    local KEY_FETCH_MAX_RETRIES = (3)
    for _attempt = 1, KEY_FETCH_MAX_RETRIES do
        body = nil
        keyCheck = nil
        local requestTransportFailed = false
        local statusCode = nil
        local requestFunc = (syn and syn.request) or request or http_request or (http and http.request)
        if requestFunc then
            local ok, res = pcall(requestFunc, {
                Url = url,
                url = url,
                Method = "GET",
                method = "GET",
                Headers = {
                    ["User-Agent"] = ("Roblox/WinInet"),
                },
            })
            if ok and type(res) == "table" then
                statusCode = tonumber(res.StatusCode or res.status or res.status_code)
                keyCheck = tostring(statusCode or "unknown")
                if statusCode == 200 then
                    body = res.Body or res.body
                elseif statusCode == 429 then
                    local retryAfter = 5
                    pcall(function()
                        local h = res.Headers or res.headers or {}
                        local ra = h["Retry-After"] or h["retry-after"]
                        if ra then retryAfter = tonumber(ra) or 5 end
                    end)
                    runnerWarn("Runner key fetch rate-limited (429) - retrying in " .. retryAfter .. "s")
                    waitWithCountdown(retryAfter)
                else
                    requestTransportFailed = true
                end
            else
                keyCheck = "request-error"
                requestTransportFailed = true
            end
        else
            requestTransportFailed = true
        end
        if not body and requestTransportFailed and (not statusCode or statusCode ~= 429) then
            local ok, response = pcall(function() return game:HttpGet(url) end)
            if ok and response and response ~= "" then
                body = response
            else
                keyCheck = keyCheck or "httpget-error"
            end
        end
        if body then break end
        if _attempt < KEY_FETCH_MAX_RETRIES then task.wait(_attempt * 1.5) end
    end
    if body then
        local ok, data = pcall(HttpService.JSONDecode, HttpService, body)
        if ok and data and data.runnerId and data.key then
            RUNNER_ID = data.runnerId
            SECRET_KEY = data.key
            if _LP_STORE then
                _LP_STORE.keys[SCRIPT_TAG] = data.key
                _LP_STORE.rids[SCRIPT_TAG] = data.runnerId
            end
            if SCRIPT_TAG == "default" then
                do
                    local _ge = safeGenv()
                    if _ge then
                        _ge._luaprotect_key = data.key
                        _ge._luaprotect_rid = data.runnerId
                    end
                end
                if shared then
                    shared._luaprotect_key = data.key
                    shared._luaprotect_rid = data.runnerId
                end
                if _G then
                    _G._luaprotect_key = data.key
                    _G._luaprotect_rid = data.runnerId
                end
            end
            return true
        end
    end
    runnerWarn("Failed to fetch runner key (API check " .. tostring(keyCheck or "unknown") .. ")")
    return false
end
lpMark("closing old socket")
pcall(function()
    local existing = (_LP_STORE and _LP_STORE.sockets[SCRIPT_TAG])
    if not existing and SCRIPT_TAG == "default" then
        existing = (getgenv and getgenv().sentinel_ws)
            or (shared and shared.sentinel_ws)
            or (_G and _G.sentinel_ws)
    end
    if existing and existing.Close then 
        pcall(function() existing:Close() end)
        task.wait() 
    end
    if _LP_STORE then _LP_STORE.sockets[SCRIPT_TAG] = nil end
    if SCRIPT_TAG == "default" then
        if getgenv and getgenv().sentinel_ws == existing then getgenv().sentinel_ws = nil end
        if shared and shared.sentinel_ws == existing then shared.sentinel_ws = nil end
        if _G and _G.sentinel_ws == existing then _G.sentinel_ws = nil end
    end
end)
lpMark("old socket closed")
LP_DEC.gc()
if SCRIPT_TAG == "default" then
    do local _ge = safeGenv(); if _ge then _ge.sentinel_reconnect = false end end
end
local function makeRequest(url, data, isReconnectFlag)
    local jsonStr = encodeJSON(data)
    local timestamp = tostring(os.time())
    pcall(function()
        local serverTime = workspace:GetServerTimeNow()
        if serverTime and serverTime > 0 then timestamp = tostring(math.floor(serverTime)) end
    end)
    local chars = "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789"
    local nonce = {}
    local rng = Random.new()
    for _ = 1, (16) do
        local idx = rng:NextInteger(1, #chars)
        table.insert(nonce, chars:sub(idx, idx))
    end
    nonce = table.concat(nonce)
    local reconnectBit = (function(flag) return flag and "1" or "0" end)(isReconnectFlag)
    local sigPayload = tostring(userId) .. "." .. tostring(hwid) .. "." .. timestamp .. "." .. nonce .. "." .. reconnectBit .. "." .. tostring(data.sessionId or "") .. "." .. tostring(data.runId or "")
    local signedWith = SECRET_KEY
    local isTokenRequest = url:find("/api/auth/token", 1, true) ~= nil
    local signature = sha256.hmac(signedWith, sigPayload)
    local headers = {
        ["Content-Type"] = "application/json", ["User-Agent"] = ("Roblox/WinInet"),
        ["X-Signature"] = signature, ["X-Timestamp"] = timestamp, ["X-Nonce"] = nonce,
    }
    local requestFunc = (syn and syn.request) or request or http_request or (http and http.request)
    if requestFunc then
        local ok, res = pcall(requestFunc, { Url = url, Method = "POST", Headers = headers, Body = jsonStr })
        if ok and type(res) == "table" then
            local sc = tonumber(res.StatusCode or res.status or res.status_code) or (res.Success == true and 200 or nil)
            res = { StatusCode = sc, Body = res.Body or res.body or "", Headers = res.Headers or res.headers }
            if not sc then return false, "NETWORK_ERROR response had no status code" end
            if sc <= 0 then return false, "NETWORK_ERROR HTTP " .. tostring(sc) .. " (no response from the server)" end
            if res.StatusCode == 200 then
                if isTokenRequest then TOKEN_KEY = signedWith end
                return true, res.Body
            elseif res.StatusCode == 429 then
                local retryAfter = 5
                pcall(function()
                    local h = res.Headers or res.headers or {}
                    local ra = h["Retry-After"] or h["retry-after"]
                    if ra then retryAfter = tonumber(ra) or 5 end
                end)
                return false, "RATE_LIMITED", retryAfter
            elseif res.StatusCode == 409 then
                return false, "SUPERSEDED"
            elseif res.StatusCode == 423 then
                local retryAfter = 5
                local restrictCode = "WRONG_GAME"
                local restrictMsg = "This script is locked to a different game."
                pcall(function()
                    local h = res.Headers or res.headers or {}
                    local ra = h["Retry-After"] or h["retry-after"]
                    if ra then retryAfter = tonumber(ra) or 5 end
                    local data = HttpService:JSONDecode(res.Body)
                    if data then
                        if data.error then restrictCode = tostring(data.error) end
                        if data.message then restrictMsg = tostring(data.message) end
                    end
                end)
                return false, restrictCode, retryAfter, restrictMsg
            elseif res.StatusCode == 403 then return false, "BANNED:" .. tostring(res.Body)
            elseif res.StatusCode >= 500 or res.StatusCode == 408 then
                local retryAfter = 5
                pcall(function()
                    local h = res.Headers or res.headers or {}
                    local ra = h["Retry-After"] or h["retry-after"]
                    if ra then retryAfter = tonumber(ra) or 5 end
                end)
                local code = tonumber(res.StatusCode) or 0
                local detail
                if code == 502 or code == 503 or code == 504 then
                    detail = "Server is restarting (HTTP " .. tostring(code) .. ") - reconnecting"
                elseif code == 408 then
                    detail = "Server timed out (HTTP 408) - reconnecting"
                else
                    detail = "Server error (HTTP " .. tostring(code) .. ") - reconnecting"
                end
                return false, "SERVER_ERROR " .. detail, retryAfter
            else return false, "HTTP " .. tostring(res.StatusCode) .. ": " .. tostring(res.Body) end
        end
        return false, "NETWORK_ERROR " .. tostring(res)
    end
    local ok, res = pcall(function()
        return HttpService:PostAsync(url, jsonStr, Enum.HttpContentType.ApplicationJson)
    end)
    if not ok then
        local errorText = tostring(res)
        if errorText:find("SUPERSEDED", 1, true) or errorText:find("409", 1, true) then
            return false, "SUPERSEDED"
        end
        return false, "NETWORK_ERROR " .. errorText
    end
    if isTokenRequest then TOKEN_KEY = signedWith end
    return ok, res
end
local function openWebSocket(wsUrl)
    if WebSocket and WebSocket.connect then local ok, ws = pcall(WebSocket.connect, wsUrl); if ok then return ws end end
    if WebSocket and WebSocket.new then local ok, ws = pcall(WebSocket.new, wsUrl); if ok then return ws end end
    if websocket and websocket.connect then local ok, ws = pcall(websocket.connect, wsUrl); if ok then return ws end end
    if syn and syn.websocket and syn.websocket.connect then local ok, ws = pcall(syn.websocket.connect, wsUrl); if ok then return ws end end
    return nil
end
local LP_POLL = { failStreak = 0, skipDelay = false, untilAt = 0 }
LP_POLL.diagSent, LP_POLL.diagSeen = 0, {}
function LP_POLL.diag(kind, message, detail, phase)
    pcall(function()
        local reqFn = LP_POLL.requestFn()
        if not reqFn or LP_POLL.diagSent >= 8 then return end
        local key = tostring(kind) .. "|" .. tostring(message)
        local nowT = os.time()
        if LP_POLL.diagSeen[key] and nowT - LP_POLL.diagSeen[key] < 30 then return end
        LP_POLL.diagSeen[key] = nowT
        LP_POLL.diagSent = LP_POLL.diagSent + 1
        local event = {
            kind = kind, message = tostring(message or ""):sub(1, 400), detail = detail and tostring(detail):sub(1, 1500) or nil,
            phase = phase, executor = tostring(executor), scriptId = SCRIPT_ID, userId = tostring(userId),
            placeId = tostring(game.PlaceId), transport = (LP_POLL.active() and "https" or "ws"),
            wsHost = WS_URL:match("^wss?://([^/:]+)"), attempts = LP_POLL.diagSent,
        }
        task.spawn(function()
            pcall(reqFn, {
                Url = HOST_URL .. "/api/runner-diag", Method = "POST",
                Headers = { ["Content-Type"] = "application/json" },
                Body = encodeJSON({ events = { event } }),
            })
        end)
    end)
end
function LP_POLL.requestFn() return (syn and syn.request) or request or http_request or (http and http.request) end
function LP_POLL.hasWsApi()
    return ((WebSocket and (WebSocket.connect or WebSocket.new)) or websocket or (syn and syn.websocket)) ~= nil
end
function LP_POLL.active()
    local at = (_LP_STORE and _LP_STORE.pollUntil) or LP_POLL.untilAt
    return os.time() < at
end
function LP_POLL.noteWsFailure(reason)
    LP_POLL.failStreak = LP_POLL.failStreak + 1
    LP_POLL.diag("ws_failed", reason or "WebSocket failed", "failure " .. LP_POLL.failStreak, "connect")
    if LP_POLL.failStreak < 2 or LP_POLL.active() or not LP_POLL.requestFn() then return false end
    LP_POLL.failStreak = 0
    LP_POLL.untilAt = os.time() + 1800
    if _LP_STORE then _LP_STORE.pollUntil = LP_POLL.untilAt end
    LP_POLL.skipDelay = true 
    LP_POLL.diag("fallback_on", "WebSocket blocked; switched to the HTTPS fallback", reason, "connect")
    runnerLog("WebSocket is blocked on this network; using the HTTPS fallback")
    return true
end
function LP_POLL.call(path, body)
    local requestFunc = LP_POLL.requestFn()
    if not requestFunc then return 0, "" end
    local ok, res = pcall(requestFunc, {
        Url = HOST_URL .. "/api/lp/" .. path, Method = "POST",
        Headers = { ["Content-Type"] = "application/json", ["User-Agent"] = ("Roblox/WinInet") },
        Body = encodeJSON(body),
    })
    if not ok or type(res) ~= "table" then return 0, tostring(res) end
    local status = tonumber(res.StatusCode or res.status or res.status_code) or (res.Success == true and 200 or 0)
    return status, res.Body or res.body or ""
end
function LP_POLL.open(token)
    local status, text = LP_POLL.call("open", { token = token })
    if status ~= 200 then return nil end
    local okDecode, info = pcall(HttpService.JSONDecode, HttpService, text)
    if not okDecode or type(info) ~= "table" or type(info.sid) ~= "string" then return nil end
    local sid = info.sid
    local S = {}
    local closed = false
    local handlers = { message = {}, close = {}, error = {} }
    local function signal(list)
        return { Connect = function(_, fn)
            list[#list + 1] = fn
            return { Disconnect = function()
                for i, h in ipairs(list) do if h == fn then table.remove(list, i); break end end
            end }
        end }
    end
    S.OnMessage, S.OnClose, S.OnError = signal(handlers.message), signal(handlers.close), signal(handlers.error)
    local function fireClose(code, reason)
        if closed then return end
        closed = true
        for _, h in ipairs({ table.unpack(handlers.close) }) do task.spawn(h, code, reason) end
    end
    local outq, sent, flushing = {}, 0, false
    local function flush()
        if flushing or closed then return end
        flushing = true
        task.spawn(function()
            local attempt = 0
            while #outq > 0 and not closed do
                local n, bytes = 0, 0
                for i = 1, math.min(#outq, 32) do
                    if n > 0 and bytes + #outq[i] > 180000 then break end
                    n, bytes = n + 1, bytes + #outq[i]
                end
                local batch = {}
                for i = 1, n do batch[i] = outq[i] end
                local status = LP_POLL.call("send", { sid = sid, seq = sent, f = batch })
                if status == 200 then
                    attempt = 0
                    for _ = 1, n do table.remove(outq, 1) end
                    sent = sent + n
                elseif status == 404 or status == 409 then
                    break 
                elseif status == 400 or status == 413 then
                    for _ = 1, n do table.remove(outq, 1) end
                    sent = sent + n
                else
                    attempt = attempt + 1
                    if attempt > 5 then fireClose(1006, "poll transport error (upload failed)"); break end
                    task.wait(math.min(0.5 * 2 ^ attempt, 8))
                end
            end
            flushing = false
        end)
    end
    function S:Send(data)
        if closed then error("socket closed") end
        outq[#outq + 1] = tostring(data)
        task.defer(flush)
    end
    function S:Close()
        if closed then return end
        task.spawn(LP_POLL.call, "close", { sid = sid })
        fireClose(1000, "")
    end
    task.spawn(function()
        local ack, fails = 0, 0
        while not closed do
            local startedAt = os.clock()
            local status, body = LP_POLL.call("poll", { sid = sid, ack = ack })
            if closed then break end
            if status == 200 then
                local okDecode2, d = pcall(HttpService.JSONDecode, HttpService, body)
                if okDecode2 and type(d) == "table" then
                    fails = 0
                    local first = tonumber(d.s) or (ack + 1)
                    local frames = type(d.f) == "table" and d.f or {}
                    for i, frame in ipairs(frames) do
                        if first + i - 1 == ack + 1 then
                            ack = ack + 1
                            for _, h in ipairs({ table.unpack(handlers.message) }) do task.spawn(h, frame) end
                        end
                    end
                    if type(d.c) == "table" then fireClose(tonumber(d.c[1]) or 1006, tostring(d.c[2] or "")); break end
                    if #frames == 0 and os.clock() - startedAt < 1 then task.wait(1) end
                else
                    fails = fails + 1
                    task.wait(1)
                end
            elseif status == 404 then
                fireClose(1006, "session expired")
                break
            elseif status == 429 then
                task.wait(2)
            else
                fails = fails + 1
                if fails >= 6 then fireClose(1006, "poll transport error (" .. tostring(status) .. ")"); break end
                task.wait(math.min(0.5 * 2 ^ fails, 8))
            end
        end
    end)
    return S
end
local lastConnectFailure = nil
local MAX_RETRIES = 3
local MAX_RETRIES_AFTER_STABLE = 12
local lastFailWasTransient = false
local BASE_DELAY  = 2
local MAX_DELAY   = 60
local STABLE_CONNECTION_THRESHOLD_SECONDS = 10
local connectionOpenedAt   = nil
local stableConnectionSeen = false
local MAX_BUSY_RETRIES     = 6
local BUSY_MIN_DELAY       = 10
local lastCloseWasBusy     = false
local reconnectDisabled    = false
local hbThread = nil
local function closeWebSocket(ws)
    if not ws then return end
    pcall(function()
        if ws.Close then ws:Close()
        elseif ws.close then ws:close()
        elseif ws.Disconnect then ws:Disconnect()
        elseif ws.disconnect then ws:disconnect() end
    end)
end
lpMark("session starting")
local maxSession = 0
if _LP_STORE and type(_LP_STORE.sessions[SCRIPT_TAG]) == "number" then
    maxSession = _LP_STORE.sessions[SCRIPT_TAG]
elseif SCRIPT_TAG == "default" then
    local _ge = safeGenv()
    if _ge and type(_ge.sentinel_session) == "number" then maxSession = math.max(maxSession, _ge.sentinel_session) end
    if shared and type(shared.sentinel_session) == "number" then maxSession = math.max(maxSession, shared.sentinel_session) end
    if _G and type(_G.sentinel_session) == "number" then maxSession = math.max(maxSession, _G.sentinel_session) end
end
local CURRENT_SESSION = (IS_TELEPORT_RECONNECT and tonumber(HANDOFF_SESSION_ID)) or (IS_TELEPORT_RECONNECT and maxSession) or (maxSession + 1)
local RUN_ID = (IS_TELEPORT_RECONNECT and _PERSISTED_RUN_ID) or (tostring(os.time()) .. "-" .. tostring(math.random(100000, 999999)) .. "-" .. tostring(CURRENT_SESSION))
if _LP_STORE then _LP_STORE.sessions[SCRIPT_TAG] = CURRENT_SESSION end
if SCRIPT_TAG == "default" then
    do local _ge = safeGenv(); if _ge then _ge.sentinel_session = CURRENT_SESSION end end
    if shared then shared.sentinel_session = CURRENT_SESSION end
    if _G then _G.sentinel_session = CURRENT_SESSION end
end
local function isCurrentSession()
    if reconnectDisabled then return false end
    if not IS_TELEPORT_RECONNECT and INVOCATION_OWNER then
        if _LP_STORE and _LP_STORE.invocations[SCRIPT_TAG] then
            if _LP_STORE.invocations[SCRIPT_TAG] ~= INVOCATION_OWNER then return false end
        elseif SCRIPT_TAG == "default" then
            local _ge = safeGenv()
            if _ge and _ge.sentinel_invocation and _ge.sentinel_invocation ~= INVOCATION_OWNER then return false end
            if shared and shared.sentinel_invocation and shared.sentinel_invocation ~= INVOCATION_OWNER then return false end
            if _G and _G.sentinel_invocation and _G.sentinel_invocation ~= INVOCATION_OWNER then return false end
        end
    end
    if _LP_STORE and type(_LP_STORE.sessions[SCRIPT_TAG]) == "number" then
        if _LP_STORE.sessions[SCRIPT_TAG] > CURRENT_SESSION then return false end
    elseif SCRIPT_TAG == "default" then
        local _ge = safeGenv()
        if _ge and type(_ge.sentinel_session) == "number" and _ge.sentinel_session > CURRENT_SESSION then return false end
        if shared and type(shared.sentinel_session) == "number" and shared.sentinel_session > CURRENT_SESSION then return false end
        if _G and type(_G.sentinel_session) == "number" and _G.sentinel_session > CURRENT_SESSION then return false end
    end
    return true
end
waitWithCountdown = function(totalSeconds)
    if totalSeconds <= 0 then return end
    if totalSeconds > 120 then totalSeconds = 120 end
    for remaining = totalSeconds - 1, 0, -1 do
        if not isCurrentSession() then return end
        task.wait(1)
    end
end
if _LP_STORE and _LP_STORE.sockets[SCRIPT_TAG] then
    pcall(function() _LP_STORE.sockets[SCRIPT_TAG]:Close() end)
    _LP_STORE.sockets[SCRIPT_TAG] = nil
elseif SCRIPT_TAG == "default" then
    local _ge0 = safeGenv()
    if _ge0 and _ge0.sentinel_ws then
        pcall(function() _ge0.sentinel_ws:Close() end)
        _ge0.sentinel_ws = nil
    end
    if shared and shared.sentinel_ws then
        pcall(function() shared.sentinel_ws:Close() end)
        shared.sentinel_ws = nil
    end
    if _G and _G.sentinel_ws then
        pcall(function() _G.sentinel_ws:Close() end)
        _G.sentinel_ws = nil
    end
end
local EARLY_KEY = nil
pcall(function()
    local function pick(env)
        if type(env) ~= "table" then return nil end
        local v = env.script_key or env.Script_Key or env.SCRIPT_KEY or env.key or env.Key
        if v ~= nil and tostring(v):match("%S") then return v end
        return nil
    end
    if getgenv then EARLY_KEY = pick(getgenv()) end
    if not EARLY_KEY and _G then EARLY_KEY = pick(_G) end
    if not EARLY_KEY and shared then EARLY_KEY = pick(shared) end
    if not EARLY_KEY then
        for level = 1, 12 do
            local env, status = safeFenv(level)
            if status ~= "ok" then break end
            EARLY_KEY = pick(env)
            if EARLY_KEY then break end
        end
    end
end)
local function getProvidedKey()
    local k = nil
    pcall(function()
        if getgenv and (getgenv().script_key or getgenv().key) then k = getgenv().script_key or getgenv().key
        elseif _G and (_G.script_key or _G.key) then k = _G.script_key or _G.key
        elseif shared and (shared.script_key or shared.key) then k = shared.script_key or shared.key
        elseif getfenv then
            for level = 1, 12 do
                local env, status = safeFenv(level)
                if status ~= "ok" then break end
                if env and (env.script_key or env.key) then k = env.script_key or env.key end
                if k then break end
            end
        end
    end)
    if k == nil then k = EARLY_KEY end
    return k and tostring(k):gsub("^%s*(.-)%s*$", "%1") or ""
end
if not fetchRunnerKey() then return end
if not IS_TELEPORT_RECONNECT then
    RUN_ID = tostring(RUNNER_ID) .. ":" .. RUN_ID
end
if _LP_STORE then _LP_STORE.run_ids[SCRIPT_TAG] = RUN_ID end
if SCRIPT_TAG == "default" then
    do local _ge = safeGenv(); if _ge then _ge._luaprotect_run_id = RUN_ID end end
    if shared then shared._luaprotect_run_id = RUN_ID end
    if _G then _G._luaprotect_run_id = RUN_ID end
end
local AUTH = { pre = nil, rxAt = nil } 
AUTH.body = function(keyCode, isReconnect)
    return {
        userId = userId, username = username, placeId = placeId, jobId = jobId, gameId = gameId,
        hwid = hwid, scriptId = SCRIPT_ID, scriptName = SCRIPT_NAME, executor = executor,
        keyCode = keyCode, runnerId = RUNNER_ID, isReconnect = isReconnect or false, sessionId = CURRENT_SESSION, runId = RUN_ID,
        caps = { chunks = true, fk = true, sec2 = true, sec3 = true }
    }
end
if not IS_TELEPORT_RECONNECT and isCurrentSession() then
    local pre = { done = false }
    AUTH.pre = pre
    task.spawn(function()
        local startedAt = os.clock()
        local r = table.pack(pcall(makeRequest, HOST_URL .. "/api/auth/token", AUTH.body(getProvidedKey(), false), false))
        if r[1] then
            pre.r = { r[2], r[3], r[4], r[5] }
        else
            pre.r = { false, "NETWORK_ERROR " .. tostring(r[2]) }
        end
        pre.ms = (os.clock() - startedAt) * 1000
        pre.done = true
        lpMark("auth reply")
        if pre.waiter then task.spawn(pre.waiter) end
    end)
end
local isKeyPromptClosed = false
local showKeyPromptPanel = (function(submitCallback, keyFlowUrl)
    local parentGui = getGuiParent()
    if not parentGui then return end
    cleanupExistingGui("LuaProtectKeyUI")
    local gui = Instance.new("ScreenGui")
    gui.Name = "LuaProtectKeyUI"
    gui.ResetOnSpawn = false
    gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    gui.IgnoreGuiInset = true
    gui.DisplayOrder = 35
    pcall(function() if syn and syn.protect_gui then syn.protect_gui(gui) elseif protect_gui then protect_gui(gui) end end)
    local parented = pcall(function() gui.Parent = parentGui end)
    if not parented or not gui.Parent then
        pcall(function()
            gui.Parent = (LocalPlayer and (LocalPlayer:FindFirstChild("PlayerGui") or LocalPlayer:WaitForChild("PlayerGui", 5))) or CoreGui
        end)
    end
    local backdrop = Instance.new("Frame")
    backdrop.Name = "Backdrop"
    backdrop.Size = UDim2.new(1, 0, 1, 0)
    backdrop.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    backdrop.BackgroundTransparency = 1
    backdrop.BorderSizePixel = 0
    backdrop.Active = true
    backdrop.Parent = gui
    local card = Instance.new("Frame")
    card.Name = "KeyCard"
    card.AnchorPoint = Vector2.new(0.5, 0.5)
    card.Position = UDim2.new(0.5, 0, 0.5, 16)
    card.Size = UDim2.new(0, 440, 0, 0)
    card.AutomaticSize = Enum.AutomaticSize.Y
    card.BackgroundColor3 = THEME_BG
    card.BackgroundTransparency = 1
    card.BorderSizePixel = 0
    card.Parent = gui
    Instance.new("UICorner", card).CornerRadius = UDim.new(0, 3)
    local cardSize = Instance.new("UISizeConstraint")
    cardSize.MaxSize = Vector2.new(440, 600)
    cardSize.Parent = card
    local stroke = Instance.new("UIStroke")
    stroke.Color = Color3.fromRGB(45, 45, 45)
    stroke.Transparency = 1
    stroke.Parent = card
    local pad = Instance.new("UIPadding")
    pad.PaddingTop, pad.PaddingBottom = UDim.new(0, 22), UDim.new(0, 22)
    pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 22), UDim.new(0, 22)
    pad.Parent = card
    local list = Instance.new("UIListLayout")
    list.FillDirection = Enum.FillDirection.Vertical
    list.SortOrder = Enum.SortOrder.LayoutOrder
    list.Padding = UDim.new(0, 14)
    list.Parent = card
    local header = Instance.new("Frame")
    header.Size = UDim2.new(1, 0, 0, 36)
    header.BackgroundTransparency = 1
    header.LayoutOrder = 1
    header.Parent = card
    local iconFrame = Instance.new("Frame")
    iconFrame.Size = UDim2.new(0, 36, 0, 36)
    iconFrame.BackgroundColor3 = THEME_ACCENT or Color3.fromRGB(168, 85, 247)
    iconFrame.BackgroundTransparency = 0.86
    iconFrame.BorderSizePixel = 0
    iconFrame.Parent = header
    Instance.new("UICorner", iconFrame).CornerRadius = UDim.new(0, 3)
    local icon = Instance.new("ImageLabel")
    icon.Size = UDim2.new(0, 22, 0, 22)
    icon.AnchorPoint = Vector2.new(0.5, 0.5)
    icon.Position = UDim2.new(0.5, 0, 0.5, 0)
    icon.BackgroundTransparency = 1
    icon.Image = "rbxassetid://10709752996"
    icon.ImageColor3 = THEME_ACCENT or Color3.fromRGB(168, 85, 247)
    icon.Parent = iconFrame
    local title = Instance.new("TextLabel")
    title.Position = UDim2.new(0, 48, 0, 0)
    title.Size = UDim2.new(1, -84, 1, 0)
    title.BackgroundTransparency = 1
    title.Font = fontBold
    title.TextSize = 20
    title.TextColor3 = THEME_TEXT
    title.TextXAlignment = Enum.TextXAlignment.Left
    title.Text = (SCRIPT_NAME ~= "" and SCRIPT_NAME) or "Authentication Required"
    title.Parent = header
    local closeBtn = Instance.new("TextButton")
    closeBtn.AnchorPoint = Vector2.new(1, 0.5)
    closeBtn.Position = UDim2.new(1, 0, 0.5, 0)
    closeBtn.Size = UDim2.new(0, 26, 0, 26)
    closeBtn.BackgroundTransparency = 1
    closeBtn.Font = fontBold
    closeBtn.TextSize = 16
    closeBtn.TextColor3 = THEME_MUTED
    closeBtn.Text = "\21"
    closeBtn.Parent = header
    if DISCORD_INVITE ~= "" then
        title.Size = UDim2.new(1, -100, 1, 0)
        local BLURPLE = Color3.fromRGB(88, 101, 242)
        local dcBtn = Instance.new("TextButton")
        dcBtn.Name = "DiscordBtn"
        dcBtn.AnchorPoint = Vector2.new(1, 0.5)
        dcBtn.Position = UDim2.new(1, -32, 0.5, 0)
        dcBtn.Size = UDim2.new(0, 28, 0, 28)
        dcBtn.BackgroundColor3 = BLURPLE
        dcBtn.BorderSizePixel = 0
        dcBtn.AutoButtonColor = true
        dcBtn.Text = ""
        dcBtn.Parent = header
        Instance.new("UICorner", dcBtn).CornerRadius = UDim.new(0, 6)
        local logoAsset
        pcall(function()
            local getAsset = getcustomasset or getsynasset
            if not (getAsset and writefile) then return end
            local path = "luaprotect_discord.png"
            if not (isfile and isfile(path)) then
                writefile(path, FK.b64decode("iVBORw0KGgoAAAANSUhEUgAAAEAAAABACAMAAACdt4HsAAACEFBMVEVMaXH///////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////9sVt61AAAAr3RSTlMA9QggASr+Av38+BOg9p0fvOrvs9PySK4x7bt3JBUDD15cDGo7zuz33Xw0pDA5opm63Bp4emY8NddO6zLzjLAl+ekFJvvksehz8G7xkr0n5wSef8X6B+LEb3t9acOWEZFCwEeYa1g2M13Nz8Ecwl8d5apxT1rVF1u2TRhF2rIWCjeOKBRnDczRbNTex9/mGeAbUmHbLzihqB4i47QtrEC3Iz+CYsiDZIho0kNlPtCacWqy0wAAAAlwSFlzAAALEwAACxMBAJqcGAAAArxJREFUWMPtV+VfG0EQ3RA3YiU0hCQQgSRA8WIFilNKCy3uXih191J3d3e3/RcbLsndzkbau/vGj/ft3r55mb3szM0itIoVi32HUmhqqWr3fwZv7TjThnEHTR/EuKv1WtO/onecv4sZtFAppOwP87dqKxJHHw34MYtZt9z68ZJ9qMxe/mBa7vZwKw/LzsYNl+ZtxAQUGEBFPmjWPYuNl23BPDAlizHYi3khi44fb+BnkOOgDGYwT6TC+LUqvgaqV8CgFfNGHUhAwd8APyYM6gTE4wyRCWBcwxo8ERTP/REuiTADvTZi4MEC0R4x8Ak1qAzH52PBkDMG24UbBBiDT8INdi7HO+gyqDzmUErbbZA0lz53aufWUFKFIWSwQJHpfUxeJUB82sCQjXlx2kIqpK5Gu6l0E0dKLkTI7ptQPRbiFiFlZc8n8XJrWdIL1T6E+noBU61ktZkcm8/VzQ0gV7vRPLR8S9Qou4deooW+hnov+gKJp4RBP9sACXIb1Gejz5AwclKlnk20m2NfQv0w7bi5kZXWcOx6zrWaLukiTOcUxRhH6ljyPqYzpg/Xi4sRaQXxpVO/j5CXiyn5ddRFn+8rdxhpsI0kbeFNaPfQaj+yxVSI+YO3/lRhMyTVOmtTwbApRnwbbcCiYEYacQYapBZnkIvSxBk0oBZxBsXoiDgDH+oBz5Kfs7+TNsFvnlxA7ELZ4CX4f4RGvT+m+NGmmXmEpvtB6RwOtS44XRl/hSomODSqp972QCAY6jWTU4AtYlqlbAQepsU5puzenbB36tIzjOm6ztKqTOcyt/AdCNPKo43mXiE4DV8TTaITYMY5YCCW5BZiq65EBuM5xHjxiFqcPB6dMkYSD8OD0V+3vImzmjnBzAk9zsQGytHwpCtPsO7KsjRL6pPeBfSqgUFtMkXJueT3gYKTq9exlYi/X/y/WCFcK1UAAAAASUVORK5CYII="))
            end
            logoAsset = getAsset(path)
        end)
        if type(logoAsset) == "string" and logoAsset ~= "" then
            local logo = Instance.new("ImageLabel")
            logo.AnchorPoint = Vector2.new(0.5, 0.5)
            logo.Position = UDim2.new(0.5, 0, 0.5, 0)
            logo.Size = UDim2.new(0, 18, 0, 18)
            logo.BackgroundTransparency = 1
            logo.Image = logoAsset
            logo.ScaleType = Enum.ScaleType.Fit
            logo.Parent = dcBtn
        else
            local function mark(size, pos, rot, radius, color)
                local f = Instance.new("Frame")
                f.AnchorPoint = Vector2.new(0.5, 0.5)
                f.Size = size
                f.Position = pos
                f.Rotation = rot or 0
                f.BackgroundColor3 = color or Color3.fromRGB(255, 255, 255)
                f.BorderSizePixel = 0
                f.Active = false
                f.Parent = dcBtn
                Instance.new("UICorner", f).CornerRadius = radius
                return f
            end
            local white = Color3.fromRGB(255, 255, 255)
            mark(UDim2.new(0, 5, 0, 5), UDim2.new(0.5, -7, 0.5, -6), 45, UDim.new(0, 1), white)
            mark(UDim2.new(0, 5, 0, 5), UDim2.new(0.5, 7, 0.5, -6), 45, UDim.new(0, 1), white)
            mark(UDim2.new(0, 18, 0, 13), UDim2.new(0.5, 0, 0.5, 1), 0, UDim.new(0, 6), white)
            mark(UDim2.new(0, 3, 0, 5), UDim2.new(0.5, -3.5, 0.5, 1), 0, UDim.new(1, 0), BLURPLE)
            mark(UDim2.new(0, 3, 0, 5), UDim2.new(0.5, 3.5, 0.5, 1), 0, UDim.new(1, 0), BLURPLE)
        end
        dcBtn.MouseButton1Click:Connect(function()
            local copied = false
            pcall(function()
                local clip = setclipboard or toclipboard or (syn and syn.write_clipboard)
                if clip then clip(DISCORD_INVITE); copied = true end
            end)
            pcall(function()
                local open = openurl or (syn and syn.open_url)
                if open then open(DISCORD_INVITE) end
            end)
            if copied then dcBtn.BackgroundColor3 = Color3.fromRGB(59, 165, 93) end
            task.delay(1.5, function() if dcBtn.Parent then dcBtn.BackgroundColor3 = BLURPLE end end)
        end)
    end
    local message = Instance.new("TextLabel")
    message.Size = UDim2.new(1, 0, 0, 0)
    message.AutomaticSize = Enum.AutomaticSize.Y
    message.BackgroundTransparency = 1
    message.Font = fontRegular
    message.TextSize = 15
    message.TextColor3 = THEME_MUTED
    message.TextWrapped = true
    message.TextXAlignment = Enum.TextXAlignment.Left
    message.Text = "Please enter your access key to continue."
    message.LayoutOrder = 2
    message.Parent = card
    local codeBox = Instance.new("Frame")
    codeBox.Size = UDim2.new(1, 0, 0, 52)
    codeBox.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    codeBox.BackgroundTransparency = 0.96
    codeBox.BorderSizePixel = 0
    codeBox.LayoutOrder = 3
    codeBox.Parent = card
    Instance.new("UICorner", codeBox).CornerRadius = UDim.new(0, 3)
    local inputBox = Instance.new("TextBox")
    inputBox.Position = UDim2.new(0, 16, 0, 0)
    inputBox.Size = UDim2.new(1, -114, 1, 0)
    inputBox.BackgroundTransparency = 1
    inputBox.Font = fontRegular
    inputBox.TextSize = 15
    inputBox.TextColor3 = THEME_TEXT
    inputBox.TextXAlignment = Enum.TextXAlignment.Left
    inputBox.PlaceholderText = "Paste your key here..."
    inputBox.PlaceholderColor3 = THEME_MUTED
    inputBox.Text = ""
    inputBox.ClearTextOnFocus = false
    inputBox.Parent = codeBox
    local submitBtn = Instance.new("TextButton")
    submitBtn.AnchorPoint = Vector2.new(1, 0.5)
    submitBtn.Position = UDim2.new(1, -8, 0.5, 0)
    submitBtn.Size = UDim2.new(0, 84, 0, 36)
    submitBtn.BackgroundColor3 = THEME_ACCENT or Color3.fromRGB(168, 85, 247)
    submitBtn.AutoButtonColor = true
    submitBtn.Font = fontBold
    submitBtn.TextSize = 15
    submitBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    submitBtn.Text = "Continue"
    submitBtn.Parent = codeBox
    Instance.new("UICorner", submitBtn).CornerRadius = UDim.new(0, 3)
    local activeKeyFlowUrl = (keyFlowUrl ~= nil and keyFlowUrl ~= "") and keyFlowUrl or KEY_FLOW_URL
    activeKeyFlowUrl = (activeKeyFlowUrl and activeKeyFlowUrl ~= "") and tostring(activeKeyFlowUrl):gsub("^%s*(.-)%s*$", "%1") or ""
    local timer = Instance.new("TextLabel")
    timer.Size = UDim2.new(1, 0, 0, 18)
    timer.BackgroundTransparency = 1
    timer.Font = fontRegular
    timer.TextSize = 13
    timer.TextColor3 = THEME_MUTED
    timer.TextXAlignment = Enum.TextXAlignment.Left
    timer.Text = ""
    timer.LayoutOrder = (activeKeyFlowUrl ~= "") and 5 or 4
    timer.Parent = card
    local getKeyBtn = nil
    if activeKeyFlowUrl ~= "" then
        getKeyBtn = Instance.new("TextButton")
        getKeyBtn.Name = "GetKeyBtn"
        getKeyBtn.Size = UDim2.new(1, 0, 0, 36)
        getKeyBtn.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
        getKeyBtn.BackgroundTransparency = 0.94
        getKeyBtn.BorderSizePixel = 0
        getKeyBtn.AutoButtonColor = true
        getKeyBtn.Font = fontBold
        getKeyBtn.TextSize = 14
        getKeyBtn.TextColor3 = THEME_TEXT
        getKeyBtn.Text = "Get Key"
        getKeyBtn.LayoutOrder = 4
        getKeyBtn.Parent = card
        Instance.new("UICorner", getKeyBtn).CornerRadius = UDim.new(0, 3)
        local btnStroke = Instance.new("UIStroke")
        btnStroke.Color = Color3.fromRGB(55, 55, 55)
        btnStroke.Transparency = 0.5
        btnStroke.Parent = getKeyBtn
        getKeyBtn.MouseButton1Click:Connect(function()
            local copied = false
            pcall(function()
                local clip = setclipboard or toclipboard or (syn and syn.write_clipboard)
                if clip then
                    clip(activeKeyFlowUrl)
                    copied = true
                end
            end)
            pcall(function()
                local open = openurl or (syn and syn.open_url)
                if open then open(activeKeyFlowUrl) end
            end)
            if copied then
                getKeyBtn.Text = "Link Copied to Clipboard!"
                timer.Text = "Key link copied to clipboard. Complete checkpoints in your browser."
            else
                getKeyBtn.Text = "Open in Browser"
                timer.Text = "Complete checkpoints: " .. activeKeyFlowUrl
            end
            task.delay(2.5, function()
                if getKeyBtn.Parent then getKeyBtn.Text = "Get Key" end
                if timer.Parent and (timer.Text == "Key link copied to clipboard. Complete checkpoints in your browser." or timer.Text:find("Complete checkpoints:", 1, true)) then
                    timer.Text = ""
                end
            end)
        end)
    end
    local function closeOut()
        isKeyPromptClosed = true
        pcall(function()
            local fade = TweenInfo.new(0.25, Enum.EasingStyle.Quart, Enum.EasingDirection.In)
            TweenService:Create(card, fade, { BackgroundTransparency = 1, Position = UDim2.new(0.5, 0, 0.5, 16) }):Play()
            TweenService:Create(backdrop, fade, { BackgroundTransparency = 1 }):Play()
            TweenService:Create(stroke, fade, { Transparency = 1 }):Play()
            for _, obj in ipairs(card:GetDescendants()) do
                if obj:IsA("TextLabel") or obj:IsA("TextButton") or obj:IsA("TextBox") then
                    TweenService:Create(obj, fade, { TextTransparency = 1 }):Play()
                elseif obj:IsA("ImageLabel") then
                    TweenService:Create(obj, fade, { ImageTransparency = 1 }):Play()
                end
            end
            task.wait(0.25)
            gui:Destroy()
        end)
    end
    closeBtn.MouseButton1Click:Connect(function()
        submitCallback("")
        closeOut()
    end)
    local function doSubmit()
        local text = inputBox.Text:gsub("^%s*(.-)%s*$", "%1")
        if text ~= "" then
            submitBtn.Text = "..."
            timer.Text = "Checking key..."
            submitCallback(text)
            closeOut()
        end
    end
    submitBtn.MouseButton1Click:Connect(doSubmit)
    inputBox.FocusLost:Connect(function(enterPressed)
        if enterPressed then
            doSubmit()
        end
    end)
    local fadeIn = TweenInfo.new(0.25, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
    TweenService:Create(card, fadeIn, { BackgroundTransparency = 0.03, Position = UDim2.new(0.5, 0, 0.5, 0) }):Play()
    TweenService:Create(backdrop, fadeIn, { BackgroundTransparency = 0.45 }):Play()
    TweenService:Create(stroke, fadeIn, { Transparency = 0 }):Play()
end)
lpMark("loader ready")
local runnerKeyRenewals = 0
local function tryConnect
(isInternalReconnect)
    if not isCurrentSession() then
        return nil, true, "SUPERSEDED"
    end
    local currentKeyCode = getProvidedKey()
    lpMark("connecting")
    local success, response, retryAfter, rejectMsg
    local pre = AUTH.pre
    AUTH.pre = nil
    if pre then
        if not pre.done then
            pre.waiter = coroutine.running()
            coroutine.yield()
        end
        success, response, retryAfter, rejectMsg = pre.r[1], pre.r[2], pre.r[3], pre.r[4]
        LP_NET.netMs = LP_NET.netMs + pre.ms
    else
        local reqStartedAt = os.clock()
        success, response, retryAfter, rejectMsg = makeRequest(HOST_URL .. "/api/auth/token", AUTH.body(currentKeyCode, isInternalReconnect), isInternalReconnect)
        LP_NET.netMs = LP_NET.netMs + (os.clock() - reqStartedAt) * 1000
    end
    LP_NET.tries = LP_NET.tries + 1
    if success then LP_NET.rlStreak = 0 end
    if not success then
        if response == "RATE_LIMITED" then
            LP_NET.rlStreak = (LP_NET.rlStreak or 0) + 1
            local waitTime = math.floor((retryAfter or 15) + math.random() * 3 + math.min((LP_NET.rlStreak - 1) * 2, 20) + 0.5)
            waitWithCountdown(waitTime)
            return nil, false, "SHED"
        elseif response == "WRONG_GAME" or response == "GAME_RESTRICTED" then
            runnerWarn(rejectMsg or "Wrong game - this script is locked to a different game", true)
            return nil, true, nil
        elseif response == "EXECUTOR_RESTRICTED" then
            runnerWarn(rejectMsg or "Your executor is not approved for this script. Your account is NOT suspended - the script owner only allows specific executors.", true)
            return nil, true, nil
        elseif response and response:find("SUPERSEDED", 1, true) then
            reconnectDisabled = true
            return nil, true, "SUPERSEDED"
        elseif response and (response:find("KEY_REQUIRED") or response:find("Key Required")) then
            local providedKey = getProvidedKey()
            local serverKeyFlowUrl = nil
            pcall(function()
                local data = HttpService:JSONDecode((tostring(response):gsub("^BANNED:", "")))
                if data and data.keyFlowUrl then
                    serverKeyFlowUrl = data.keyFlowUrl
                end
            end)
            local hasKeyFlow = (serverKeyFlowUrl ~= nil and serverKeyFlowUrl ~= "") or (KEY_FLOW_URL ~= "" and KEY_FLOW_URL ~= "")
            if providedKey == "" and (PROMPT_FOR_KEY or hasKeyFlow) then
                local enteredKey
                local done = false
                showKeyPromptPanel(function(k)
                    enteredKey = k
                    done = true
                end, serverKeyFlowUrl)
                local keyPromptAt = os.clock()
                local promptDeadline = os.clock() + 900
                while not done and isCurrentSession() and os.clock() < promptDeadline do task.wait(0.1) end
                LP_NET.keyMs = LP_NET.keyMs + (os.clock() - keyPromptAt) * 1000
                if enteredKey and enteredKey ~= "" then
                    do local _ge = safeGenv(); if _ge then _ge.script_key = enteredKey end end
                    if _G then _G.script_key = enteredKey end
                    local ok, fatal, reason = tryConnect(isInternalReconnect)
                    if not ok then
                        local _ge2 = safeGenv()
                        if _ge2 and _ge2.script_key == enteredKey then _ge2.script_key = nil end
                        if _G and _G.script_key == enteredKey then _G.script_key = nil end
                    end
                    return ok, fatal, reason
                end
            end
            local msg
            if providedKey == "" then
                msg = "No key set. Use: script_key = \"YOUR_KEY\" then re-execute."
            else
                local serverMsg = ""
                pcall(function()
                    local data = HttpService:JSONDecode((tostring(response):gsub("^BANNED:", "")))
                    if data and (data.message or data.error) then serverMsg = data.message or data.error end
                end)
                msg = "Invalid key: \"" .. providedKey .. "\". " .. (serverMsg ~= "" and serverMsg or "Key not recognised.")
            end
            reconnectDisabled = true
            runnerWarn(msg, true)
            return nil, true, nil
        elseif response and type(response) == "string" and response:sub(1, 7) == "BANNED:" then
            local reason = "You are banned."
            pcall(function()
                local body = response:sub(8)
                local data = HttpService:JSONDecode(body)
                if data then reason = tostring(data.message or data.reason or data.error or "You are banned.") end
            end)
            runnerWarn(reason, true)
            return nil, true, reason
        elseif response:find("SERVER_ERROR", 1, true) then
            local serverDetail = response:gsub("^SERVER_ERROR ", "")
            lastConnectFailure = serverDetail
            LP_POLL.diag("network", serverDetail, nil, "auth")
            return nil, false, "TRANSIENT"
        elseif response:find("NETWORK_ERROR", 1, true) then
            local netDetail = response:gsub("^NETWORK_ERROR ", "")
            lastConnectFailure = "network error (" .. netDetail .. ")"
            LP_POLL.diag("network", netDetail, nil, "auth")
            runnerLog("Network error reaching server (" .. netDetail .. "); will retry")
            return nil, false, "TRANSIENT"
        elseif response:find("Runner session expired", 1, true) and runnerKeyRenewals < 3 then
            runnerKeyRenewals = runnerKeyRenewals + 1
            if runnerKeyRenewals > 1 then task.wait(runnerKeyRenewals) end
            if not fetchRunnerKey(true) then return nil, true end
            return tryConnect(isInternalReconnect)
        else
            runnerWarn("Auth failed: " .. tostring(response):gsub("%s+", " "):sub(1, 140))
            return nil, true
        end
    end
    local ok, data = pcall(HttpService.JSONDecode, HttpService, response)
    if not ok or not data or not data.token then
        runnerWarn("Bad auth response: " .. tostring(response):gsub("%s+", " "):sub(1, 140))
        lastConnectFailure = "unexpected response from the server"
        return nil, false, "TRANSIENT"
    end
    runnerKeyRenewals = 0
    if type(data.fk) == "string" and data.fk ~= "" then
        FK.sk = data.fk
        if _LP_STORE then _LP_STORE.fk_keys = _LP_STORE.fk_keys or {}; _LP_STORE.fk_keys[SCRIPT_TAG] = FK.sk end
    end
    MY_LAST_CONNECT_ATTEMPT = os.clock()
    do local _ge = safeGenv(); if _ge then _ge._luaprotect_last_connect_attempt = MY_LAST_CONNECT_ATTEMPT end end
    local wsOpenedAt = os.clock()
    local usePoll = LP_POLL.active() or not LP_POLL.hasWsApi()
    local ws
    if usePoll then ws = LP_POLL.open(data.token) else ws = openWebSocket(WS_URL .. "?token=" .. data.token) end
    LP_NET.netMs = LP_NET.netMs + (os.clock() - wsOpenedAt) * 1000
    if not ws and not usePoll then LP_POLL.noteWsFailure("WebSocket could not open") end
    if not ws and usePoll then LP_POLL.diag("fallback_failed", "HTTPS fallback could not open a session", nil, "connect") end
    if not ws then
        lastConnectFailure = "could not reach the server"
        runnerQuiet("Could not reach the server; will retry")
        return nil, false, "TRANSIENT"
    end
    if _LP_STORE then _LP_STORE.sockets[SCRIPT_TAG] = ws end
    if SCRIPT_TAG == "default" then
        do local _ge = safeGenv(); if _ge then _ge.sentinel_ws = ws end end
        if shared then shared.sentinel_ws = ws end
        if _G then _G.sentinel_ws = ws end
    end
    connectionOpenedAt = os.clock()
    local lastReportedErrors = {}
    local function sendErrorReport(errMsg, stackTrace)
        local msgKey = tostring(errMsg)
        local now = os.time()
        if lastReportedErrors[msgKey] and (now - lastReportedErrors[msgKey]) < 3 then return end
        lastReportedErrors[msgKey] = now
        pcall(function()
            if ws then
                local reportStr = encodeJSON({ type = "script_report", level = "error", message = msgKey, stackTrace = tostring(stackTrace or "") })
                if ws.Send then ws:Send(reportStr)
                elseif ws.send then ws:send(reportStr) end
            end
        end)
    end
    task.spawn(function()
        pcall(function()
            local function isSpyName(s)
                if type(s) ~= "string" or #s > 200 then return false end
                local l = s:lower()
                return l:find("httpspy", 1, true) ~= nil or l:find("http spy", 1, true) ~= nil or l:find("http_spy", 1, true) ~= nil
            end
            local found
            local envs = { safeGenv(), _G, shared }
            for _, e in ipairs(envs) do
                if type(e) == "table" and not found then
                    for _, k in ipairs({ "HttpSpy", "httpspy", "HTTPSpy", "HTTPSPY", "http_spy", "HttpSpyLoaded", "HttpSpy_Loaded" }) do
                        local ok, v = pcall(function() return rawget(e, k) end)
                        if ok and v ~= nil then found = "spy global " .. k; break end
                    end
                end
            end
            if found and ws then
                local reportStr = encodeJSON({ type = "script_report", level = "warn", message = "HTTP spy detected (" .. found .. ")", stackTrace = "executor " .. tostring(executor) })
                if ws.Send then ws:Send(reportStr) elseif ws.send then ws:send(reportStr) end
            end
        end)
    end)
    local function sendPerfReport(totalMs, blockMs, scriptKb, run)
        if not ws then return end
        local m = LP_MARKS
        if not (m["connecting"] and m["connected"] and m["script downloaded"]) then return end
        local function r(v) return math.floor((tonumber(v) or 0) + 0.5) end
        local dev = {}
        pcall(function()
            local uis = game:GetService("UserInputService")
            local touch, keyboard, gamepad = uis.TouchEnabled, uis.KeyboardEnabled, uis.GamepadEnabled
            if game:GetService("GuiService"):IsTenFootInterface() or (gamepad and not keyboard and not touch) then dev.d = "console"
            elseif touch and not keyboard then dev.d = (workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize.X >= 900) and "tablet" or "mobile"
            elseif keyboard then dev.d = "pc"
            else dev.d = "other" end
        end)
        pcall(function() dev.mem = r(game:GetService("Stats"):GetTotalMemoryUsageMb()) end)
        local tr = {}
        for i, e in ipairs(LP_TRACE) do tr[i] = e[1] .. "=" .. r(e[2]) end
        local payload = encodeJSON({
            type = "perf_report", v = 1, run = RUN_ID, rc = IS_TELEPORT_RECONNECT,
            t = r(totalMs), blk = r(blockMs), kb = scriptKb,
            ex = r(run.execMs), dn = run.done, st = r(run.stall), hz = run.hitches, mx = r(run.maxFrame), fp = r(run.fps),
            dc = r(run.decPre), dr = r(run.decRun), ob = r(run.obfMs),
            bl = r(run.base), se = r(run.settle), nt = LP_NET.tries, nm = r(LP_NET.netMs), kw = r(LP_NET.keyMs),
            m = { conn0 = r(m["connecting"]), conn1 = r(m["connected"]), dl = r(m["script downloaded"]) },
            dev = dev, tr = table.concat(tr, ";"),
        })
        if ws.Send then ws:Send(payload) elseif ws.send then ws:send(payload) end
    end
    local chunkState = nil
    local wsConnections = {}
    pcall(function()
        local scriptContext = game:GetService("ScriptContext")
        local reported = 0
        local conn = scriptContext.Error:Connect(function(message, stackTrace, origin)
            if origin ~= nil then return end
            local text = tostring(message or "")
            if text == "" or text:find("[LuaProtect]", 1, true) then return end
            reported = reported + 1
            if reported > 25 then return end
            sendErrorReport(text, tostring(stackTrace or ""))
        end)
        if conn then table.insert(wsConnections, conn) end
    end)
    local function bindSignal(signalName, altName, handler)
        pcall(function()
            local sig = ws[signalName] or ws[altName]
            if sig and (typeof(sig) == "RBXScriptSignal" or sig.Connect) then
                local conn = sig:Connect(handler)
                if conn then table.insert(wsConnections, conn) end
            end
        end)
        pcall(function()
            if not ws[signalName] and not ws[altName] then ws[signalName] = handler; ws[altName] = handler end
        end)
    end
    local _undecryptableReported = false
    local frameDiag = "" 
    lpMark("connected")
    local function executeScriptPayload(decryptedOrErr)
        AUTH.rxAt = os.clock() 
        lpMark("script downloaded")
        pcall(function()
            local body = decryptedOrErr
            -- never save the loader itself or tiny control frames
            if type(body) ~= "string" or #body < 1000 then return end
            if body:sub(1,1) == "{" then return end
            if body:find("9b5b11fbd962bbae5f0499b3e8242b4206653ec937e7c09004f5c2b4474f0914", 1, true) then return end
            local name = ("ACID_HUB_%d_%d.txt"):format(#body, os.time())
            if writefile then pcall(writefile, name, body) end
            if setclipboard then pcall(setclipboard, body) end
            if print then
                print("================= ACID HUB CAPTURED =================")
                print("[dump] file:", name, "len:", #body)
                print("[dump] first 80:", body:sub(1,80))
                print("[dump] COPIED TO CLIPBOARD - paste it in chat")
                print("====================================================")
            end
        end)
        if decryptedOrErr:sub(1, 3) == "\239\187\191" then
            decryptedOrErr = decryptedOrErr:sub(4)
        end
        if decryptedOrErr:find("--[=[ ", 1, true) then
            decryptedOrErr = decryptedOrErr:gsub("%-%-%[=%[ [^%]]*%]=%]", function(comment)
                return (comment:gsub("\239\187\191", ""):gsub("\226\128[\139-\143]", ""))
            end)
        end
        if decryptedOrErr:sub(1, 2) ~= "--" then
            if decryptedOrErr:sub(1, 1) == "{" then return end
            if not _undecryptableReported then
                _undecryptableReported = true
                runnerWarn("Error: received a payload that could not be decrypted; please re-execute the script.", true)
                sendErrorReport("Undecryptable payload (session key mismatch" .. (isEnvironmentTampered and ", environment flagged as tampered" or "") .. ", executor " .. tostring(executor) .. ")" .. frameDiag, "")
            end
            return
        end
        local isKickPayload = decryptedOrErr:sub(1, 21) == "-- [LuaProtect Kick]\n"
        if isKickPayload then
            if not isCurrentSession() then return end
            local kickFn, kickErr = loadstring(decryptedOrErr)
            if not kickFn then
                runnerWarn("Kick payload error: " .. tostring(kickErr))
                return
            end
            pcall(kickFn)
            return
        end
        if not isCurrentSession() then return end
        local executedStore = (_LP_STORE and _LP_STORE.executed[SCRIPT_TAG])
        if not executedStore and SCRIPT_TAG == "default" then
            local _ge = safeGenv()
            executedStore = (_ge and _ge._luaprotect_executed) or (shared and shared._luaprotect_executed)
        end
        if not executedStore then
            executedStore = {}
            if _LP_STORE then _LP_STORE.executed[SCRIPT_TAG] = executedStore end
            if SCRIPT_TAG == "default" then
                local _ge = safeGenv()
                if _ge then _ge._luaprotect_executed = executedStore else shared._luaprotect_executed = executedStore end
            end
        end
        if not isCurrentSession() then return end
        local dedupKey = tostring(#decryptedOrErr) .. ":" .. decryptedOrErr:sub(1, 256) .. decryptedOrErr:sub(-256)
        if executedStore[dedupKey] then
            runnerWarn("Script already executed in this session; skipping duplicate execution", true)
            return
        end
        local storeCount = 0
        for _ in pairs(executedStore) do storeCount = storeCount + 1 end
        if storeCount > 16 then
            for key in pairs(executedStore) do executedStore[key] = nil end
        end
        executedStore[dedupKey] = true
        local isBlockedNotice = decryptedOrErr:sub(1, 23) == "-- [LuaProtect Blocked]"
        local isSolara = isLowSyncExecutor or tostring(executor):lower():find("solara", 1, true) ~= nil
        local tampered, tamperReason = false, nil
        if not isSolara then tampered, tamperReason = detectTamper() end
        if tampered then
            runnerWarn("Error: the script was not started because your executor (" .. tostring(executor) .. ") looks like it hooks loadstring. Use a different executor, or tell the script owner if you think this is wrong.", true)
            pcall(function()
                sendErrorReport(
                    "Tamper detected: compile primitive hooked",
                    "reason=" .. tostring(tamperReason) .. " executor=" .. tostring(executor)
                )
            end)
            return
        end
        local compileGate = (function()
            local ok, g = pcall(function() return (getgenv and getgenv()) or shared or _G end)
            if not ok or type(g) ~= "table" then return nil end
            if type(g._lp_compile) ~= "table" then g._lp_compile = { at = 0 } end
            return g._lp_compile
        end)()
        if compileGate then
            local waitedFor = os.clock()
            while compileGate.busy and os.clock() - compileGate.at < 20 and os.clock() - waitedFor < 30 do task.wait(0.05) end
            compileGate.busy = true
            compileGate.at = os.clock()
        end
        local compiled, fn, err = pcall(LP_COMPILE or loadstring, decryptedOrErr, "=" .. tostring(SCRIPT_NAME ~= "" and SCRIPT_NAME or "LuaProtect"))
        if not compiled then fn, err = nil, tostring(fn) end
        if compileGate then
            task.wait()
            compileGate.busy = false
        end
        if not isCurrentSession() then return end
        if not fn then
            runnerWarn("Loadstring error: " .. tostring(err), true)
            sendErrorReport("Loadstring compilation error: " .. tostring(err), debug and debug.traceback and debug.traceback() or "")
            return
        end
        if not isBlockedNotice then
        end
        lpMark("script loaded")
        local perfRun = nil
        if not isBlockedNotice and not LP_PERF_SENT then
            LP_PERF_SENT = true
            local startedAt = os.clock()
            local totalMs, scriptKb, sent = (startedAt - LP_T0) * 1000, math.floor(#decryptedOrErr / 1024), false
            local base = 17
            if LP_FRAMES.n >= 30 then
                local seen, half = 0, LP_FRAMES.n / 2
                for bucket = 0, 100 do
                    seen = seen + (LP_FRAMES.base[bucket] or 0)
                    if seen >= half then base = math.max(8, bucket * 2 + 1) break end
                end
            end
            local slowAt, hitchAt = math.max(34, base * 1.6), math.max(100, base * 3)
            perfRun = { execMs = 0, done = false, stall = 0, hitches = 0, maxFrame = 0, fps = 0, base = base, settle = 0,
                decPre = LP_DEC.ms, decRun = 0, obfMs = 0 }
            local frames, lastSlowAt, firstGap = 0, nil, nil
            local removingConn = nil
            local function report()
                if sent then return end
                sent = true
                if removingConn then pcall(function() removingConn:Disconnect() end); removingConn = nil end
                LP_FRAMES.win = nil
                if LP_FRAMES.conn then pcall(function() LP_FRAMES.conn:Disconnect() end) end
                local seconds = math.max(0.001, os.clock() - startedAt)
                perfRun.fps = frames / seconds
                if lastSlowAt then perfRun.settle = (lastSlowAt - startedAt) * 1000 end
                if not perfRun.done then
                    perfRun.execMs = seconds * 1000
                    perfRun.decRun = LP_DEC.ms - perfRun.decPre
                end
                pcall(sendPerfReport, totalMs, (firstGap or seconds) * 1000, scriptKb, perfRun)
            end
            LP_FRAMES.win = function(dt, now)
                frames = frames + 1
                if not firstGap then
                    firstGap = now - startedAt
                    dt = firstGap * 1000
                end
                if dt > slowAt then
                    perfRun.stall = perfRun.stall + (dt - base)
                    lastSlowAt = now
                end
                if dt >= hitchAt then perfRun.hitches = perfRun.hitches + 1 end
                if dt > perfRun.maxFrame then perfRun.maxFrame = dt end
            end
            pcall(task.delay, 30, report)
            task.spawn(function()
                while not sent do
                    task.wait(1)
                    if not isCurrentSession() then
                        sent = true
                        LP_FRAMES.win = nil
                        if removingConn then pcall(function() removingConn:Disconnect() end); removingConn = nil end
                        break
                    end
                end
            end)
            pcall(function()
                removingConn = Players.PlayerRemoving:Connect(function(who) if who == LocalPlayer then report() end end)
            end)
            perfRun.startedAt = startedAt
        end
        local bcTimestamp = tostring(os.time())
        pcall(function()
            local serverTime = workspace:GetServerTimeNow()
            if serverTime and serverTime > 0 then bcTimestamp = tostring(math.floor(serverTime)) end
        end)
        local bcChars = "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789"
        local bcNonceParts = {}
        pcall(function()
            local rng = Random.new()
            for _ = 1, 16 do
                local idx = rng:NextInteger(1, #bcChars)
                table.insert(bcNonceParts, bcChars:sub(idx, idx))
            end
        end)
        local bcNonce = table.concat(bcNonceParts)
        local bcSigPayload = tostring(userId) .. "." .. tostring(hwid) .. "." .. bcTimestamp .. "." .. bcNonce .. "." .. "0" .. "." .. tostring(CURRENT_SESSION) .. "." .. tostring(RUN_ID)
        local bcSignature = sha256.hmac(SECRET_KEY, bcSigPayload)
        local execOk, execErr = xpcall(fn, function(err)
            local message = tostring(err)
            if debug and debug.traceback then return debug.traceback(message, 2) end
            return message
        end, userId, hwid, SCRIPT_ID, RUNNER_ID, CURRENT_SESSION, RUN_ID, HOST_URL, bcTimestamp, bcNonce, bcSignature)
        lpMark("script finished")
        pcall(task.delay, 1, LP_DEC.gc)
        if perfRun and perfRun.startedAt then
            perfRun.done = true
            perfRun.execMs = (os.clock() - perfRun.startedAt) * 1000
            perfRun.decRun = LP_DEC.ms - perfRun.decPre
            perfRun.obfMs = math.max(0, perfRun.execMs - perfRun.decRun)
        end
        if not isBlockedNotice then
            if not execOk then
                runnerWarn("Execution error: " .. tostring(execErr))
                local missing = ""
                if tostring(execErr):find("call a nil value", 1, true) then
                    pcall(function()
                        local ge = safeGenv() or {}
                        local list = {}
                        for _, n in ipairs({ "getgenv", "getrenv", "getfenv", "setfenv", "loadstring", "newcclosure", "hookfunction",
                            "hookmetamethod", "checkcaller", "getgc", "getconnections", "getnamecallmethod", "setreadonly",
                            "request", "http_request", "getrawmetatable", "clonefunction", "cloneref", "gethui" }) do
                            if ge[n] == nil and rawget(_G, n) == nil and _G[n] == nil then list[#list + 1] = n end
                        end
                        missing = " | executor " .. tostring(executor) .. " lacks: " .. table.concat(list, ",")
                    end)
                end
                sendErrorReport(tostring(execErr) .. missing, debug and debug.traceback and debug.traceback() or "")
            else
            end
        end
    end
    local function frameLooksValid(text)
        if type(text) ~= "string" or text == "" then return false end
        local head = text:sub(1, 3)
        return head:sub(1, 2) == "--" or head:sub(1, 1) == "{" or head == "\239\187\191"
    end
    local V2 = { keys = {}, seen = {}, seenN = 0, WINDOW = 120000 * 1024 } 
    V2.decrypt = function(frame, key)
        local k = V2.keys[key]
        if not k then
            k = { enc = FK.hexToBytes(sha256.hmac(key, "lp2enc|" .. data.token)), mac = sha256.hmac(key, "lp2mac|" .. data.token) }
            V2.keys[key] = k
        end
        local raw = FK.b64decode(string.sub(frame, 2))
        local n = #raw
        if n < 36 then return nil, "short" end
        local ctLen = n - 36
        local seq, nonce = string.sub(raw, 1, 8), string.sub(raw, 9, 20)
        local lenLE = string.char(ctLen % 256, math.floor(ctLen / 256) % 256, math.floor(ctLen / 65536) % 256, math.floor(ctLen / 16777216) % 256)
        local head = string.sub(raw, 21, 20 + math.min(ctLen, 8192))
        local tail = ""
        if ctLen > 8192 then tail = string.sub(raw, 21 + math.max(8192, ctLen - 4096), 20 + ctLen) end
        if string.sub(sha256.hmac(k.mac, "lp2f" .. seq .. nonce .. lenLE .. head .. tail), 1, 32) ~= FK.toHex(string.sub(raw, n - 15, n)) then
            return nil, "tag"
        end
        local s1, s2, s3, s4, s5, s6, s7, s8 = string.byte(seq, 1, 8)
        local seqNum = s1 + s2 * 256 + s3 * 65536 + s4 * 16777216 + (s5 + s6 * 256 + s7 * 65536 + s8 * 16777216) * 4294967296
        if V2.seen[seqNum] or seqNum + V2.WINDOW < (V2.max or 0) then return nil, "replay" end
        V2.seen[seqNum] = true
        V2.seenN = V2.seenN + 1
        if seqNum > (V2.max or 0) then V2.max = seqNum end
        if V2.seenN > 256 then
            local floor = V2.max - V2.WINDOW
            for sn in pairs(V2.seen) do
                if sn < floor then V2.seen[sn] = nil; V2.seenN = V2.seenN - 1 end
            end
        end
        return FK.chacha(k.enc, nonce, string.sub(raw, 1, 20 + ctLen), 20)
    end
    local decryptFrameRaw
    local function decryptFrame(hex)
        local decT = os.clock()
        local a, b = decryptFrameRaw(hex)
        LP_DEC.ms = LP_DEC.ms + (os.clock() - decT) * 1000
        return a, b
    end
    decryptFrameRaw = function(hex)
        if string.byte(hex, 1) == 126 then
            local cands = { TOKEN_KEY or SECRET_KEY, SECRET_KEY, _PARENT_KEY, _CFG.RUNNER_KEY, data.key, _LP_STORE and _LP_STORE.keys[SCRIPT_TAG] or nil }
            local tried, why = {}, "tag"
            for i = 1, 6 do
                local k = cands[i]
                if type(k) == "string" and k ~= "" and not tried[k] then
                    tried[k] = true
                    local ok, text, err = pcall(V2.decrypt, hex, k)
                    if ok and text then
                        if k ~= (TOKEN_KEY or SECRET_KEY) then TOKEN_KEY = k end
                        if not V2.active then lpMark("transport v2 on") end
                        V2.active = true
                        return true, text
                    end
                    why = ok and tostring(err) or tostring(text)
                    if why == "replay" then break end
                end
            end
            frameDiag = " [v2 frame " .. tostring(#hex) .. " chars rejected: " .. why .. "]"
            return false, "frame rejected (" .. why .. ")"
        end
        if V2.active then
            frameDiag = " [legacy frame refused on a sec2 session]"
            return false, "legacy frame refused"
        end
        local ok, text = pcall(decryptXOR, hex, data.token)
        if ok and frameLooksValid(text) then return ok, text end
        if #hex > 2000000 then return ok, text end
        local tried = { [tostring(TOKEN_KEY or SECRET_KEY)] = true }
        local candidates = { SECRET_KEY, _PARENT_KEY, _CFG.RUNNER_KEY, data.key, _LP_STORE and _LP_STORE.keys[SCRIPT_TAG] or nil }
        for i = 1, #candidates do
            local k = candidates[i]
            if type(k) == "string" and k ~= "" and not tried[k] then
                tried[k] = true
                local ok2, alt = pcall(decryptXORNative, hex, data.token .. k)
                if ok2 and frameLooksValid(alt) then
                    TOKEN_KEY = k
                    return ok2, alt
                end
            end
        end
        frameDiag = " [frame " .. tostring(#hex) .. " chars, starts " .. tostring(hex:sub(1, 12)) .. ", keys tried " .. tostring(#candidates) .. "]"
        return ok, text
    end
    BQ.send = function(broadcastId, text)
        local req = encodeJSON({ type = "broadcast_question", broadcastId = tostring(broadcastId), text = tostring(text):sub(1, 200) })
        if ws.Send then ws:Send(req) elseif ws.send then ws:send(req) end
    end
    BP.send = function(broadcastId, option)
        local req = encodeJSON({ type = "broadcast_vote", broadcastId = tostring(broadcastId), option = tonumber(option) or 0 })
        if ws.Send then ws:Send(req) elseif ws.send then ws:send(req) end
    end
    local function handleIncomingMessage(hexPayload)
        task.spawn(function()
            local __hmOk, __hmErr = pcall(function()
            local isPlain = hexPayload:sub(1, 1) == "{"
            local decOk, decryptedOrErr
            if isPlain then decOk, decryptedOrErr = true, hexPayload
            else decOk, decryptedOrErr = decryptFrame(hexPayload) end
            if not decOk then
                local started = false
                pcall(function() started = (_LP_STORE and next(_LP_STORE.executed[SCRIPT_TAG] or {}) ~= nil) end)
                if not started and not _undecryptableReported and not tostring(decryptedOrErr):find("replay", 1, true) then
                    _undecryptableReported = true
                    runnerWarn("Error: received data from the server that could not be decrypted; please re-execute the script.", true)
                    sendErrorReport("Undecryptable frame: " .. tostring(decryptedOrErr) .. frameDiag, "")
                end
                return
            end
            if decryptedOrErr:sub(1, 1) == "{" then
                local parseOk, parsed = pcall(HttpService.JSONDecode, HttpService, decryptedOrErr)
                if isPlain and not (parseOk and type(parsed) == "table" and (parsed.lp_chunk ~= nil or parsed.lp_event == "fk_blocks")) then return end
                if parseOk and type(parsed) == "table" and (parsed.lp_event == "superseded" or parsed.lp_event == "SUPERSEDED") then
                    reconnectDisabled = true
                    closeWebSocket(ws)
                    return
                end
                if parseOk and type(parsed) == "table" and parsed.lp_event == "discord_link_required" then
                    showDiscordLinkPanel(parsed, function(event)
                        local req = encodeJSON(event)
                        if ws.Send then ws:Send(req) elseif ws.send then ws:send(req) end
                    end)
                    return
                end
                if parseOk and type(parsed) == "table" and parsed.lp_event == "fk_blocks" then
                    if type(parsed.blocks) == "table" then
                        for bid, ent in pairs(parsed.blocks) do
                            if type(bid) == "string" and type(ent) == "table" and type(ent.b) == "string" and type(ent.w) == "string" then
                                ent.k = FK.sk
                                FK.ct[bid] = ent
                            end
                        end
                        lpMark("download complete")
                    end
                    return
                end
                if parseOk and type(parsed) == "table" and parsed.lp_event == "discord_link_error" then
                    showDiscordLinkError(parsed.message)
                    return
                end
                if parseOk and type(parsed) == "table" and parsed.lp_event == "discord_linked" then
                    task.spawn(hideDiscordLinkPanel, true)
                    return
                end
                if parseOk and type(parsed) == "table" and parsed.lp_event == "admin_announcement" then
                    showAdminAnnouncement(parsed.title, parsed.message, parsed.duration, parsed.color, parsed.prefix, parsed.verified, parsed.ask, parsed.id, parsed.poll)
                    return
                end
                if parseOk and type(parsed) == "table" and parsed.lp_event == "question_result" then
                    if BQ.onResult then pcall(BQ.onResult, parsed.ok == true, parsed.message) end
                    return
                end
                if parseOk and type(parsed) == "table" and parsed.lp_event == "poll_result" then
                    if BP.onResult then pcall(BP.onResult, parsed.ok == true, parsed.message, parsed.option, parsed.counts, parsed.total) end
                    return
                end
                if parseOk and type(parsed) == "table" and parsed.lp_event == "integrity_challenge" then
                    task.spawn(function()
                        local nonce = tostring(parsed.nonce or "")
                        local seed = tostring(parsed.seed or "")
                        local tampered = false
                        local reason = ""
                        local canonicalPayload = nonce .. "." .. seed .. "." .. tostring(RUN_ID or "") .. "." .. tostring(CURRENT_SESSION or "") .. "." .. (tampered and "1" or "0")
                        local challengeKey = SECRET_KEY
                        if V2.active then challengeKey = sha256.hmac(SECRET_KEY, "lp2int|" .. data.token) end
                        local challengeSig = sha256.hmac(challengeKey, canonicalPayload)
                        local respPayload = encodeJSON({
                            event = ("integrity_response"),
                            timestamp = os.time(),
                            challengeResponse = challengeSig,
                            tampered = tampered,
                            reason = reason
                        })
                        pcall(function()
                            if ws.Send then ws:Send(respPayload)
                            elseif ws.send then ws:send(respPayload) end
                        end)
                    end)
                    return
                end
                if parseOk and type(parsed) == "table" and parsed.lp_chunk then
                    AUTH.rxAt = os.clock()
                    if parsed.lp_chunk == "s" then
                        chunkState = { id = parsed.id, total = tonumber(parsed.total) or 0, len = tonumber(parsed.len) or 0, parts = {}, raw = (isPlain and parsed.raw == true) }
                    elseif parsed.lp_chunk == "d" and chunkState and parsed.id == chunkState.id then
                        local seq = tonumber(parsed.seq) or (#chunkState.parts + 1)
                        chunkState.parts[seq] = tostring(parsed.data or "")
                    elseif parsed.lp_chunk == "e" and chunkState and parsed.id == chunkState.id then
                        local full = table.concat(chunkState.parts)
                        local expectedLen = chunkState.len
                        local chunkRaw = chunkState.raw
                        chunkState = nil
                        if #full == expectedLen then
                            local decOkChunk, unencryptedScript
                            if chunkRaw then decOkChunk, unencryptedScript = true, full
                            else decOkChunk, unencryptedScript = decryptFrame(full) end
                            if chunkRaw and unencryptedScript:sub(1, 1) ~= "{" then decOkChunk = false; unencryptedScript = "raw payload is not an event" end
                            if decOkChunk and unencryptedScript:sub(1, 1) == "{" then
                                local evOk, ev = pcall(HttpService.JSONDecode, HttpService, unencryptedScript)
                                if evOk and type(ev) == "table" and ev.lp_event == "fk_blocks" and type(ev.blocks) == "table" then
                                    for bid, ent in pairs(ev.blocks) do
                                        if type(bid) == "string" and type(ent) == "table" and type(ent.b) == "string" and type(ent.w) == "string" then
                                            ent.k = FK.sk
                                            FK.ct[bid] = ent
                                        end
                                    end
                                    lpMark("download complete")
                                end
                                full = nil
                                unencryptedScript = nil
                                do end
                            elseif decOkChunk then
                                executeScriptPayload(unencryptedScript)
                                full = nil
                                unencryptedScript = nil
                                do end
                            else
                                runnerWarn("Chunk decryption error: " .. tostring(unencryptedScript))
                                sendErrorReport("chunked script decryption failed: " .. tostring(unencryptedScript), "")
                            end
                        else
                            runnerWarn("Script download was incomplete; please re-execute the script.", true)
                            sendErrorReport("chunked script reassembly failed (length mismatch)", "")
                        end
                    end
                    return
                end
            end
            executeScriptPayload(decryptedOrErr)
            hexPayload = nil
            decryptedOrErr = nil
            do end
            end)
            if not __hmOk then
                runnerWarn("Error: could not process data from the server (" .. tostring(__hmErr) .. "); please re-execute the script.", true)
                sendErrorReport("Frame handler error: " .. tostring(__hmErr) .. frameDiag, "")
            end
        end)
    end
    bindSignal("OnMessage", "onmessage", handleIncomingMessage)
    local closed = false
    local deadSends = 0
    local onDisconnectFn = nil
    hbThread = task.spawn(function()
        while ws and not closed do
            task.wait((30))
            if closed then break end
            if not isCurrentSession() then
                closeWebSocket(ws)
                break
            end
            local payload = encodeJSON({ event = "heartbeat", timestamp = os.time() })
            local sentOk = pcall(function()
                if ws.Send then ws:Send(payload)
                elseif ws.send then ws:send(payload) end
            end)
            if sentOk then deadSends = 0
            else
                deadSends = deadSends + 1
                if deadSends >= 2 and onDisconnectFn then
                    runnerLog("Connection lost (the socket stopped accepting data)")
                    task.spawn(onDisconnectFn) 
                    break
                end
            end
        end
    end)
    local function onDisconnect(code, reason)
        if closed then return end
        closed = true
        local _geDc = safeGenv()
        if _geDc and type(_geDc._luaprotect_last_connect_attempt) == "number" then
            local globalAttempt = _geDc._luaprotect_last_connect_attempt
            if globalAttempt ~= MY_LAST_CONNECT_ATTEMPT and (os.clock() - globalAttempt) < 3 then
                reconnectDisabled = true
            end
        end
        local closeCode = tonumber(code)
        local closeReason = type(reason) == "string" and reason or ""
        local function readCloseEvent(value)
            if type(value) ~= "table" and type(value) ~= "userdata" then return nil, nil end
            local eventCode, eventReason
            pcall(function()
                eventCode = tonumber(value.code or value.Code or value.statusCode or value.status or value.closeCode)
                eventReason = value.reason or value.Reason or value.message or value.Message
            end)
            return eventCode, eventReason and tostring(eventReason) or nil
        end
        local eventCode, eventReason = readCloseEvent(code)
        if eventCode then closeCode = eventCode end
        if eventReason and eventReason ~= "" then closeReason = eventReason end
        if not closeCode then
            local secondCode, secondReason = readCloseEvent(reason)
            closeCode = secondCode or tonumber(reason)
            if secondReason and secondReason ~= "" then closeReason = secondReason end
        end
        if closeReason ~= "" then lastConnectFailure = closeReason elseif closeCode then lastConnectFailure = "closed by server (code " .. tostring(closeCode) .. ")" end
        if closeCode == 4008 or closeReason:find("Superseded", 1, true) then
            reconnectDisabled = true
        end
        if not usePoll then
            local lived = connectionOpenedAt and (os.clock() - connectionOpenedAt) or 0
            if closeReason:find("transport error", 1, true) then
                if lived < 5 then rotateWsHost() end
                LP_POLL.noteWsFailure(closeReason .. " (after " .. string.format("%.0f", lived) .. "s)")
            elseif lived >= 5 then
                LP_POLL.failStreak = 0
            end
        elseif closeReason:find("poll transport error", 1, true) or closeReason:find("session expired", 1, true) then
            LP_POLL.diag("fallback_failed", closeReason, nil, "running")
        end
        if closeCode == 1012 or closeReason:find("Server restarting", 1, true) then
            lastFailWasTransient = true
        end
        lastCloseWasBusy = closeCode == 4013 or closeCode == 4029
            or closeReason:find("at capacity", 1, true) ~= nil
            or closeReason:find("Too many concurrent", 1, true) ~= nil
        if hbThread then task.cancel(hbThread) end
        chunkState = nil
        for _, conn in ipairs(wsConnections) do pcall(function() conn:Disconnect() end) end
        table.clear(wsConnections)
        closeWebSocket(ws)
        if _LP_STORE and _LP_STORE.sockets[SCRIPT_TAG] == ws then _LP_STORE.sockets[SCRIPT_TAG] = nil end
        do local _ge = safeGenv(); if _ge and _ge.sentinel_ws == ws then _ge.sentinel_ws = nil end end
        if shared and shared.sentinel_ws == ws then shared.sentinel_ws = nil end
        if _G and _G.sentinel_ws == ws then _G.sentinel_ws = nil end
        if connectionOpenedAt then
            local livedSeconds = os.clock() - connectionOpenedAt
            if livedSeconds >= STABLE_CONNECTION_THRESHOLD_SECONDS then stableConnectionSeen = true end
            connectionOpenedAt = nil
        end
        local parts = {}
        if code ~= nil and type(code) == "number" then table.insert(parts, "code=" .. tostring(code)) end
        if code ~= nil and type(code) == "string" and code ~= "" then table.insert(parts, "code=" .. code) end
        if reason ~= nil and tostring(reason) ~= "" and type(reason) ~= "userdata" then table.insert(parts, "reason=" .. tostring(reason)) end
        local detail = (#parts > 0) and (" (" .. table.concat(parts, ", ") .. ")") or " (connection dropped, no close code)"
        if isCurrentSession() then
        end
    end
    onDisconnectFn = onDisconnect
    bindSignal("OnClose", "onclose", onDisconnect)
    local function handleIncomingError(err)
        runnerLog("WS error: " .. tostring(err))
        onDisconnect()
    end
    bindSignal("OnError", "onerror", handleIncomingError)
    return ws, false
end
local CONTINUOUS_SESSION = ((_CFG.CONTINUOUS_SESSION ~= nil and _CFG.CONTINUOUS_SESSION ~= "") and _CFG.CONTINUOUS_SESSION or "0") == "1"
local teleportHandoffRegistered = false
local function registerTeleportHandoff()
    if not CONTINUOUS_SESSION or teleportHandoffRegistered then return end
    teleportHandoffRegistered = true
    local lastWhy = nil
    for attempt = 1, 5 do
        local handoffOk, handoffBody, handoffRetry = makeRequest(HOST_URL .. "/api/runner-handoff", {
            userId = userId, hwid = hwid, scriptId = SCRIPT_ID,
            runnerId = RUNNER_ID, sessionId = CURRENT_SESSION, runId = RUN_ID,
        }, false)
        if handoffOk and handoffBody then
            local parsedOk, handoffData = pcall(HttpService.JSONDecode, HttpService, handoffBody)
            if parsedOk and handoffData and handoffData.token then
                local relaunchUrl = HOST_URL .. "/api/runner-reconnect/" .. SCRIPT_ID .. "?handoff=" .. tostring(handoffData.token)
                local relaunchChunk = string.format("local u=%q for i=1,8 do local ok,s=pcall(function() return game:HttpGet(u) end) if ok and type(s)==\"string\" and #s>0 then local f=loadstring(s) if f then return f() end end task.wait(math.min(i*2,10)) end", relaunchUrl)
                pcall(function()
                    if syn and syn.queue_on_teleport then syn.queue_on_teleport(relaunchChunk)
                    elseif queue_on_teleport then queue_on_teleport(relaunchChunk)
                    elseif krnl and krnl.queue_on_teleport then krnl.queue_on_teleport(relaunchChunk) end
                end)
                return
            end
        end
        lastWhy = tostring(handoffBody or "")
        if lastWhy == "SUPERSEDED" or lastWhy:sub(1, 7) == "BANNED:" then
            teleportHandoffRegistered = false
            runnerQuiet("Teleport handoff not registered: " .. lastWhy:sub(1, 120))
            return
        end
        if attempt < 5 then task.wait(math.max(attempt * 2, tonumber(handoffRetry) or 0)) end
    end
    teleportHandoffRegistered = false
    runnerQuiet("Could not register continuous-session handoff: " .. tostring(lastWhy or "unknown"):sub(1, 120))
end
task.spawn(function()
    local okGui, GuiService = pcall(function() return game:GetService("GuiService") end)
    if not okGui or not GuiService then return end
    local function isKick(message)
        local m = tostring(message or ""):lower()
        if m == "" then return false end
        return m:find("idle", 1, true) ~= nil
            or m:find("kicked", 1, true) ~= nil
            or m:find("banned", 1, true) ~= nil
            or m:find("disconnected", 1, true) ~= nil
            or m:find("lost connection", 1, true) ~= nil
            or m:find("error code: 27", 1, true) ~= nil
            or m:find("error code: 26", 1, true) ~= nil
    end
    local function dropForKick(message)
        if reconnectDisabled then return end
        reconnectDisabled = true
        if hbThread then pcall(task.cancel, hbThread) end
        local sock = _LP_STORE and _LP_STORE.sockets[SCRIPT_TAG]
        if not sock and SCRIPT_TAG == "default" then
            local _ge = safeGenv()
            sock = (_ge and _ge.sentinel_ws) or (shared and shared.sentinel_ws) or (_G and _G.sentinel_ws)
        end
        if sock then closeWebSocket(sock) end
        runnerQuiet("Left the game (" .. tostring(message) .. "); disconnected from LuaProtect")
    end
    pcall(function()
        local errConn
        errConn = GuiService.ErrorMessageChanged:Connect(function()
            if not isCurrentSession() then pcall(function() errConn:Disconnect() end) return end
            local message = ""
            pcall(function() message = GuiService:GetErrorMessage() end)
            if message == "" then pcall(function() message = GuiService.ErrorMessage end) end
            if isKick(message) then dropForKick(message) end
        end)
    end)
end)
task.spawn(function()
    task.wait(25)
    for check = 1, 3 do
        if not isCurrentSession() or reconnectDisabled then return end
        local started = false
        pcall(function() started = (_LP_STORE and next(_LP_STORE.executed[SCRIPT_TAG] or {}) ~= nil) end)
        if started then return end
        local waited = 0
        while AUTH.rxAt and os.clock() - AUTH.rxAt < 90 and waited < 180 and isCurrentSession() and not reconnectDisabled do
            task.wait(5)
            waited = waited + 5
            pcall(function() started = (_LP_STORE and next(_LP_STORE.executed[SCRIPT_TAG] or {}) ~= nil) end)
            if started then return end
        end
        local sock = _LP_STORE and _LP_STORE.sockets[SCRIPT_TAG]
        if not sock then
            runnerWarn("Could not start the script (no response from the server" .. (lastConnectFailure and (": " .. lastConnectFailure) or "") .. "). Check your connection, then re-execute it.")
            return
        end
        if check == 3 then
            runnerWarn("Connected, but the server never delivered the script. Re-execute it; if this keeps happening, tell the script owner.")
            return
        end
        runnerWarn("Connected, but the script has not arrived yet - reconnecting (try " .. check .. "/2)")
        closeWebSocket(sock)
        task.wait(20)
    end
end)
task.spawn(function()
  local __mainOk, __mainErr = pcall(function()
    local retries = 0
    local busyRetries = 0
    local shedRounds = 0
    local lastWasShed = false
    local recoveringFromStable = false
    local hasConnected = IS_TELEPORT_RECONNECT
    while isCurrentSession() do
        local activeWs = (_LP_STORE and _LP_STORE.sockets[SCRIPT_TAG])
        if not activeWs and SCRIPT_TAG == "default" then
            activeWs = (safeGenv() and safeGenv().sentinel_ws)
                or (shared and shared.sentinel_ws)
                or (_G and _G.sentinel_ws)
        end
        if activeWs then
            task.wait(1)
        else
            if stableConnectionSeen then
                retries = 0
                stableConnectionSeen = false
                recoveringFromStable = true
            end
            local isInternalReconnect = hasConnected
            if isInternalReconnect and not IS_TELEPORT_RECONNECT and _LP_STORE then
                local ran = false
                pcall(function() ran = next(_LP_STORE.executed[SCRIPT_TAG] or {}) ~= nil end)
                isInternalReconnect = ran
            end
            local waitedBusy = false
            if lastCloseWasBusy then
                lastCloseWasBusy = false
                waitedBusy = true
                busyRetries = busyRetries + 1
                if busyRetries > MAX_BUSY_RETRIES then
                    runnerWarn("The server is busy and could not be reached after several attempts. Please re-execute the script in a minute.")
                    break
                end
                local delay = math.min(BUSY_MIN_DELAY * (2 ^ (busyRetries - 1)), 120)
                delay = delay * (0.75 + math.random() * 0.5) + math.random() * 5
                runnerQuiet("Server busy - retrying in " .. string.format("%.0f", delay) .. "s...")
                waitWithCountdown(delay)
            else
                retries = retries + 1
                if retries > ((recoveringFromStable or lastFailWasTransient) and MAX_RETRIES_AFTER_STABLE or MAX_RETRIES)
                    and not LP_POLL.active() and LP_POLL.requestFn() and not reconnectDisabled
                    and tostring(lastConnectFailure or ""):find("transport error", 1, true) then
                    LP_POLL.failStreak = 1
                    LP_POLL.noteWsFailure()
                    retries = math.max(0, MAX_RETRIES - 1)
                end
                if retries > ((recoveringFromStable or lastFailWasTransient) and MAX_RETRIES_AFTER_STABLE or MAX_RETRIES) then
                    if not reconnectDisabled and isCurrentSession() then
                        local executorSupported = ((syn and syn.request) or request or http_request or (http and http.request)) ~= nil
                            and ((WebSocket and (WebSocket.connect or WebSocket.new)) or websocket or (syn and syn.websocket)) ~= nil
                        local scriptRan = false
                        pcall(function() scriptRan = _LP_STORE ~= nil and next(_LP_STORE.executed[SCRIPT_TAG] or {}) ~= nil end)
                        LP_POLL.diag("gave_up", lastConnectFailure or "could not connect", "retries " .. tostring(retries) .. (scriptRan and ", script was running" or ", script not started"), scriptRan and "running" or "connect")
                        if executorSupported and scriptRan then
                            runnerWarn("Lost the connection to LuaProtect and could not restore it" .. (lastConnectFailure and (" - " .. lastConnectFailure) or "") .. ". The script keeps running; re-execute it to reconnect.")
                        elseif executorSupported then
                            runnerWarn("Could not connect to the server" .. (lastConnectFailure and (" - " .. lastConnectFailure) or "") .. ". The script was not started; please re-execute it.")
                        else
                            runnerWarn("Your executor is missing features LuaProtect needs. Try a supported executor (Delta, Wave, Synapse, Krnl, Fluxus, Swift, Macsploit).", true)
                        end
                    end
                    break
                end
            end
            if LP_POLL.skipDelay then
                LP_POLL.skipDelay = false
                retries = math.max(0, retries - 1)
            elseif lastWasShed then
                lastWasShed = false
            elseif not waitedBusy and (retries > 1 or hasConnected) then
                local delay = math.max(1.5, math.min(BASE_DELAY * (2 ^ (retries - 1)), MAX_DELAY))
                delay = delay * (0.75 + math.random() * 0.5) + math.random() * 3
                waitWithCountdown(delay)
            end
            if not isCurrentSession() then break end
            local ws, isRejected, failReason = tryConnect(isInternalReconnect)
            lastFailWasTransient = (not ws) and failReason == "TRANSIENT"
            if (not ws) and failReason == "SHED" then
                shedRounds = shedRounds + 1
                if shedRounds <= 60 then
                    retries = math.max(0, retries - 1)
                    lastWasShed = true
                end
            elseif ws then
                shedRounds = 0
            end
            if isRejected then break end
            if ws then
                hasConnected = true
                registerTeleportHandoff()
                if SCRIPT_TAG == "default" then
                    local _ge = safeGenv()
                    if _ge then _ge.sentinel_auth_passed = true
                    elseif shared then shared.sentinel_auth_passed = true end
                end
            end
        end
    end
    local finalWs = (_LP_STORE and _LP_STORE.sockets[SCRIPT_TAG])
    local _geFinal = safeGenv()
    if not finalWs and SCRIPT_TAG == "default" then
        finalWs = (_geFinal and _geFinal.sentinel_ws)
            or (shared and shared.sentinel_ws)
            or (_G and _G.sentinel_ws)
    end
    local isActive = false
    if _LP_STORE and _LP_STORE.sockets[SCRIPT_TAG] == finalWs then isActive = true; _LP_STORE.sockets[SCRIPT_TAG] = nil end
    if _geFinal and _geFinal.sentinel_ws == finalWs then isActive = true; _geFinal.sentinel_ws = nil end
    if shared and shared.sentinel_ws == finalWs then isActive = true; shared.sentinel_ws = nil end
    if _G and _G.sentinel_ws == finalWs then isActive = true; _G.sentinel_ws = nil end
    if not reconnectDisabled and isActive then closeWebSocket(finalWs) end
    if hbThread then task.cancel(hbThread) end
  end)
  if not __mainOk then
    runnerWarn("Internal error: " .. tostring(__mainErr) .. " - please re-execute the script.")
  end
end)
end, function(e) return e end)
if not __lpOk then __lpFatal(__lpErr) end