local _kcshjqhs=(129+113)
local function _c8tegqf7(s)
local o={}
for i=1,#s do
o[i]=string.char(bit32.bxor(string.byte(s,i),(_kcshjqhs+((i-1)*7))%256))
end
return table.concat(o)
end
local _DEOBF_NOTICE = _c8tegqf7("\166\145\105\116\046\124\111\003\069\095\084\070\102\057\060\062\066\037\031\022\026\224\254\179\237\201\193\204\222\157\172\170\161\249\142\136\206\131\157\111\127\116\052\063\085\066\020\066\045\060\112\032\063\022\024\022\030\161\241\224\227\239\132\223\219\212\165")
local function __lpFatal(err)
    local firstLine = string.match(tostring(err), _c8tegqf7("\172\162\094\010\004\072\054")) or _c8tegqf7("")
    local text = _c8tegqf7("\190\140\097\087\124\122\104\070\073\069\024\092\041\056\056\063\066\007\031\003\094\246\248\242\232\213\146\143") .. string.sub(firstLine, 1, 220) .. _c8tegqf7("\210\212\032\119\098\112\125\080\079\017\074\090\107\040\044\062\001\028\004\018\094\241\228\246\186\210\203\221\223\205\176\229")
    pcall(warn, _c8tegqf7("\169\181\117\102\094\103\115\087\079\082\076\098\102") .. text)
    pcall(function()
        local parent = nil
        if gethui then pcall(function() parent = gethui() end) end
        parent = parent or game:GetService(_c8tegqf7("\177\150\114\098\073\096\117"))
        local gui = Instance.new(_c8tegqf7("\161\154\114\098\107\123\091\086\067"))
        gui.Name = _c8tegqf7("\190\140\097\087\124\122\104\070\073\069\126\094\050\044\056")
        gui.ResetOnSpawn = false
        gui.DisplayOrder = 30
        local box = Instance.new(_c8tegqf7("\166\156\120\115\066\116\126\070\070"))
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
    if ok and type(g) == _c8tegqf7("\134\152\098\107\107") then return g end
    return nil
end
local _FENV_USABLE = nil
local function safeFenv(level)
    if not getfenv then return nil, _c8tegqf7("\129\152\110\099\108\122\100\070\078") end
    if _FENV_USABLE == false then return nil, _c8tegqf7("\129\152\110\099\108\122\100\070\078") end
    local lvl = level or 1
    local ok, env = pcall(getfenv, lvl)
    if not ok then
        local msg = tostring(env):lower()
        if lvl > 1 and msg:find(_c8tegqf7("\155\151\118\102\098\124\120\003\070\084\078\090\042"), 1, true) then
            return nil, _c8tegqf7("\128\152\110\096\107")
        end
        _FENV_USABLE = false
        return nil, _c8tegqf7("\129\152\110\099\108\122\100\070\078")
    end
    _FENV_USABLE = true
    if type(env) == _c8tegqf7("\134\152\098\107\107") then return env, _c8tegqf7("\157\146") end
    return nil, _c8tegqf7("\157\146")
end
local _lpGenv0 = safeGenv()
local LP_LS0 = loadstring or (_lpGenv0 and _lpGenv0.loadstring)
local LP_LOAD0 = load or (_lpGenv0 and _lpGenv0.load)
local LP_COMPILE = LP_LS0 or LP_LOAD0 or loadstring or load
local function closureLooksHooked(fn)
    if type(fn) ~= _c8tegqf7("\148\140\110\100\122\124\115\077") then return false end
    local okL, isL = pcall(function() return islclosure ~= nil and islclosure(fn) end)
    if okL and isL == true then return true, _c8tegqf7("\155\138\108\100\098\122\111\086\088\084") end
    local okC, isC = pcall(function()
        if iscclosure == nil then return nil end
        return iscclosure(fn)
    end)
    if okC and isC == false then return true, _c8tegqf7("\155\138\099\100\098\122\111\086\088\084\005\089\039\033\039\062") end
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
            local ok, done = pcall(collectgarbage, _c8tegqf7("\129\141\101\119"), 64)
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
        pcall(function() kb = collectgarbage(_c8tegqf7("\145\150\117\105\122")) end)
        local line = string.format(_c8tegqf7("\169\181\117\102\094\103\115\087\079\082\076\098\102\104\121\105\082\026\080\082\070\171\189\245\186\204\219\143\150\213\161\170\162\249\197\208\192\196\154\035\071\083"), label, ms, kb / 1024)
        print(line)
        pcall(function()
            if not appendfile then return end
            if isfile and not isfile(_c8tegqf7("\158\140\097\119\124\122\104\070\073\069\021\075\047\032\061\053\005\071\004\015\010")) and writefile then writefile(_c8tegqf7("\158\140\097\119\124\122\104\070\073\069\021\075\047\032\061\053\005\071\004\015\010"), _c8tegqf7("")) end
            appendfile(_c8tegqf7("\158\140\097\119\124\122\104\070\073\069\021\075\047\032\061\053\005\071\004\015\010"), line .. _c8tegqf7("\248"))
        end)
    end
end
local LP_FRAMES = { base = {}, n = 0, last = os.clock(), win = nil, conn = nil }
pcall(function()
    LP_FRAMES.conn = game:GetService(_c8tegqf7("\160\140\110\084\107\103\106\074\073\084")).Heartbeat:Connect(function()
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
lpMark(_c8tegqf7("\129\156\116\114\126\053\045"))
local HttpService  = game:GetService(_c8tegqf7("\186\141\116\119\093\112\110\085\067\082\093"))
local jsonEncodeMethod = HttpService.JSONEncode
local function encodeJSON(data)
    if type(jsonEncodeMethod) == _c8tegqf7("\148\140\110\100\122\124\115\077") then
        return jsonEncodeMethod(HttpService, data)
    end
    return HttpService:JSONEncode(data)
end
local TweenService = game:GetService(_c8tegqf7("\166\142\101\098\096\070\121\081\092\088\091\090"))
local CoreGui      = game:GetService(_c8tegqf7("\177\150\114\098\073\096\117"))
local Players      = game:GetService(_c8tegqf7("\162\149\097\126\107\103\111"))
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
    _CFG = (typeof(_LP_CONFIG) == _c8tegqf7("\134\152\098\107\107") and _LP_CONFIG)
        or (typeof(_LP_RUNNER_CONFIG) == _c8tegqf7("\134\152\098\107\107") and _LP_RUNNER_CONFIG)
        or (typeof(getgenv) == _c8tegqf7("\148\140\110\100\122\124\115\077") and getgenv()._LP_RUNNER_CONFIG)
        or (typeof(shared) == _c8tegqf7("\134\152\098\107\107") and shared._LP_RUNNER_CONFIG)
        or (typeof(_G) == _c8tegqf7("\134\152\098\107\107") and _G._LP_RUNNER_CONFIG)
        or (typeof(getrenv) == _c8tegqf7("\148\140\110\100\122\124\115\077") and getrenv()._LP_RUNNER_CONFIG)
        or {}
end)
pcall(function() if typeof(getgenv) == _c8tegqf7("\148\140\110\100\122\124\115\077") then getgenv()._LP_RUNNER_CONFIG = nil end end)
pcall(function() if typeof(shared) == _c8tegqf7("\134\152\098\107\107") then shared._LP_RUNNER_CONFIG = nil end end)
pcall(function() if typeof(_G) == _c8tegqf7("\134\152\098\107\107") then _G._LP_RUNNER_CONFIG = nil end end)
local function cfgv(name, ph)
    local marker = _c8tegqf7("\137\130") .. name .. _c8tegqf7("\143\132")
    local v = _CFG[name]
    if v ~= nil and v ~= _c8tegqf7("") and v ~= marker then return tostring(v) end
    if ph ~= nil and ph ~= _c8tegqf7("") and ph ~= marker then return ph end
    return nil
end
local HOST_URL = cfgv(_c8tegqf7("\186\182\083\083\081\064\078\111"), "https://exec.luaprotect.dev") or _c8tegqf7("\154\141\116\119\125\047\051\012\079\073\093\092\104\033\033\058\018\027\031\003\027\230\248\189\254\196\222")
local WS_URL = cfgv(_c8tegqf7("\165\170\095\082\092\089"), "wss://exec.luaprotect.dev/ws") or _c8tegqf7("\133\138\115\061\033\058\121\091\079\082\022\083\051\044\036\041\013\029\021\020\010\171\232\246\236\142\223\220")
local WS_HOSTS, wsHostIndex, WS_SCHEME = {}, 1, _c8tegqf7("\133\138\115")
do
    local scheme, primary = WS_URL:match(_c8tegqf7("\172\209\119\116\125\042\053\025\005\030\016\100\024\098\110\006\073\064"))
    if scheme and primary and primary:match(_c8tegqf7("\215\215\108\114\111\101\110\076\094\084\091\075\099\099\048\062\020\077")) and not primary:find(_c8tegqf7("\129\141\097\096\103\123\123"), 1, true) then
        WS_SCHEME = scheme
        WS_HOSTS[1] = primary
        for _, h in ipairs({ _c8tegqf7("\151\129\101\100\032\121\105\066\090\067\087\075\035\046\032\117\006\012\006"), _c8tegqf7("\147\137\105\041\098\096\125\083\088\094\076\090\037\057\122\063\007\031"), _c8tegqf7("\145\157\110\041\098\096\125\083\088\094\076\090\037\057\122\063\007\031") }) do
            if h ~= primary then WS_HOSTS[#WS_HOSTS + 1] = h end
        end
    end
end
local function rotateWsHost()
    if #WS_HOSTS < 2 then return end
    wsHostIndex = wsHostIndex % #WS_HOSTS + 1
    WS_URL = WS_SCHEME .. _c8tegqf7("\200\214\047") .. WS_HOSTS[wsHostIndex] .. _c8tegqf7("\221\142\115")
end
local SCRIPT_ID = cfgv(_c8tegqf7("\161\186\082\078\094\065\067\106\110"), "Oj2byC2DuX_FMSx0") or _c8tegqf7("")
local SCRIPT_NAME = cfgv(_c8tegqf7("\161\186\082\078\094\065\067\109\107\124\125"), "Acid hvh") or _c8tegqf7("")
local IS_TELEPORT_RECONNECT = ((_CFG.CONTINUOUS_RECONNECT ~= nil and _CFG.CONTINUOUS_RECONNECT ~= _c8tegqf7("")) and _CFG.CONTINUOUS_RECONNECT or "0") == _c8tegqf7("\195")
local HANDOFF_RUNNER_ID = cfgv(_c8tegqf7("\186\184\078\067\065\083\090\124\120\100\118\113\003\031\011\018\038"), "") or _c8tegqf7("")
local HANDOFF_KEY = cfgv(_c8tegqf7("\186\184\078\067\065\083\090\124\097\116\097"), "") or _c8tegqf7("")
local HANDOFF_RUN_ID = cfgv(_c8tegqf7("\186\184\078\067\065\083\090\124\120\100\118\096\015\009"), "") or _c8tegqf7("")
local HANDOFF_SESSION_ID = cfgv(_c8tegqf7("\186\184\078\067\065\083\090\124\121\116\107\108\015\002\026\004\043\045"), "") or _c8tegqf7("")
local SECRET_KEY = cfgv(_c8tegqf7("\160\172\078\073\075\071\067\104\111\104"), "9b5b11fbd962bbae5f0499b3e8242b4206653ec937e7c09004f5c2b4474f0914") or _c8tegqf7("")
local RUNNER_ID = cfgv(_c8tegqf7("\160\172\078\073\075\071\067\106\110"), "bca7c6e00ed55264ab634261797043cb") or _c8tegqf7("")
local KEY_FLOW_URL = cfgv(_c8tegqf7("\185\188\089\088\072\089\083\116\117\100\106\115"), "") or _c8tegqf7("")
local DISCORD_INVITE = cfgv(_c8tegqf7("\182\176\083\068\065\071\088\124\099\127\110\118\018\008"), "") or _c8tegqf7("")
local label       = (SCRIPT_NAME ~= _c8tegqf7("") and SCRIPT_NAME ~= "Acid hvh") and SCRIPT_NAME or _c8tegqf7("\190\140\097\119\124\122\104\070\073\069")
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
                parentGui = LocalPlayer:FindFirstChild(_c8tegqf7("\162\149\097\126\107\103\091\086\067")) or LocalPlayer:WaitForChild(_c8tegqf7("\162\149\097\126\107\103\091\086\067"), 5)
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
            local pg = LocalPlayer:FindFirstChild(_c8tegqf7("\162\149\097\126\107\103\091\086\067"))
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
cleanupExistingGui(_c8tegqf7("\190\140\097\087\124\122\104\070\073\069\115\090\063\024\029"))
cleanupExistingGui(_c8tegqf7("\190\140\097\087\124\122\104\070\073\069\124\086\053\046\059\041\006\037\025\025\021"))
cleanupExistingGui(_c8tegqf7("\190\140\097\087\124\122\104\070\073\069\121\081\040\034\033\053\001\012\029\018\016\241\203\230\243"))
cleanupExistingGui(_c8tegqf7("\190\140\097\087\124\122\104\070\073\069\123\080\040\062\059\055\007\039\031\003\023\227\229\240\251\213\193\192\216\206"))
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
        cleanupExistingGui(_c8tegqf7("\190\140\097\087\124\122\104\070\073\069\121\081\040\034\033\053\001\012\029\018\016\241\203\230\243"))
        local screenGui = Instance.new(_c8tegqf7("\161\154\114\098\107\123\091\086\067"))
        screenGui.Name = _c8tegqf7("\190\140\097\087\124\122\104\070\073\069\121\081\040\034\033\053\001\012\029\018\016\241\203\230\243")
        screenGui.ResetOnSpawn = false
        screenGui.IgnoreGuiInset = true
        screenGui.DisplayOrder = 50
        pcall(function() if syn and syn.protect_gui then syn.protect_gui(screenGui) elseif protect_gui then protect_gui(screenGui) end end)
        screenGui.Parent = parentGui
        local fadeLayer = screenGui
        local layered = pcall(function()
            local group = Instance.new(_c8tegqf7("\177\152\110\113\111\102\091\081\069\068\072"))
            group.Name = _c8tegqf7("\179\151\110\104\123\123\127\070\071\084\086\075\000\044\048\062")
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
        if type(colorHex) == _c8tegqf7("\129\141\114\110\096\114") and #colorHex >= 6 then
            local cleanHex = colorHex:gsub(_c8tegqf7("\209"), _c8tegqf7(""))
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
            local item = Instance.new(_c8tegqf7("\167\176\067\104\124\123\121\081"))
            item.CornerRadius = UDim.new(0, radius)
            item.Parent = parent
            return item
        end
        local function stroke(parent, color, transparency)
            local item = Instance.new(_c8tegqf7("\167\176\083\115\124\122\119\070"))
            item.Color = color
            item.Thickness = 1
            item.Transparency = transparency
            item.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
            item.Parent = parent
            return item
        end
        local function constrain(parent, maxWidth)
            local item = Instance.new(_c8tegqf7("\167\176\083\110\116\112\095\076\068\066\076\077\039\036\058\047"))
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
            if ok and type(value) == _c8tegqf7("\156\140\109\101\107\103") and value > 0 then return value * 1000 end
            return DateTime.now().UnixTimestampMillis
        end
        local function closeAnnouncement()
            announcementSerial = announcementSerial + 1
            fadeTo(1, 0.25)
            task.delay(0.26, function()
                if screenGui then screenGui:Destroy() end
            end)
        end
        local card = Instance.new(_c8tegqf7("\180\139\097\106\107"))
        card.Name = _c8tegqf7("\179\151\110\104\123\123\127\070\071\084\086\075\005\044\038\063")
        card.AnchorPoint = Vector2.new(0.5, 0)
        card.Position = UDim2.new(0.5, 0, 0, -100)
        card.Size = UDim2.new(1, 0, 0, 44)
        card.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
        card.BackgroundTransparency = 0
        card.BorderSizePixel = 0
        card.Parent = fadeLayer
        local gradient = Instance.new(_c8tegqf7("\167\176\071\117\111\113\117\070\068\069"))
        gradient.Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 1),
            NumberSequenceKeypoint.new(0.25, 0.4),
            NumberSequenceKeypoint.new(0.75, 0.4),
            NumberSequenceKeypoint.new(1, 1)
        })
        gradient.Parent = card
        local contentContainer = Instance.new(_c8tegqf7("\180\139\097\106\107"))
        contentContainer.BackgroundTransparency = 1
        contentContainer.Size = UDim2.new(1, 0, 1, 0)
        contentContainer.Parent = card
        local listLayout = Instance.new(_c8tegqf7("\167\176\076\110\125\097\080\066\083\094\077\075"))
        listLayout.FillDirection = Enum.FillDirection.Horizontal
        listLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
        listLayout.VerticalAlignment = Enum.VerticalAlignment.Center
        listLayout.SortOrder = Enum.SortOrder.LayoutOrder
        listLayout.Padding = UDim.new(0, 0)
        listLayout.Parent = contentContainer
        local nameLabel = Instance.new(_c8tegqf7("\166\156\120\115\066\116\126\070\070"))
        nameLabel.Name = _c8tegqf7("\188\152\109\098\066\116\126\070\070")
        nameLabel.BackgroundTransparency = 1
        nameLabel.Size = UDim2.new(0, 0, 1, 0)
        nameLabel.AutomaticSize = Enum.AutomaticSize.X
        nameLabel.Font = Enum.Font.GothamMedium
        nameLabel.TextSize = 16
        nameLabel.TextColor3 = nameColor
        nameLabel.TextXAlignment = Enum.TextXAlignment.Left
        nameLabel.TextYAlignment = Enum.TextYAlignment.Center
        nameLabel.Text = tostring(prefix or _c8tegqf7("\190\140\097\119\124\122\104\070\073\069"))
        nameLabel.LayoutOrder = 1
        nameLabel.Parent = contentContainer
        local nameStroke = Instance.new(_c8tegqf7("\167\176\083\115\124\122\119\070"))
        nameStroke.Color = Color3.fromRGB(0, 0, 0)
        nameStroke.Thickness = 1
        nameStroke.Parent = nameLabel
        if verified then
            local preBadgeSpacer = Instance.new(_c8tegqf7("\180\139\097\106\107"))
            preBadgeSpacer.Name = _c8tegqf7("\162\139\101\069\111\113\123\070\121\065\089\092\035\063")
            preBadgeSpacer.BackgroundTransparency = 1
            preBadgeSpacer.Size = UDim2.new(0, 5, 1, 0)
            preBadgeSpacer.LayoutOrder = 2
            preBadgeSpacer.Parent = contentContainer
            local badge = Instance.new(_c8tegqf7("\187\148\097\096\107\089\125\065\079\093"))
            badge.Name = _c8tegqf7("\164\156\114\110\104\124\121\071\104\080\092\088\035")
            badge.BackgroundTransparency = 1
            badge.Size = UDim2.new(0, 20, 0, 20)
            badge.Image = _c8tegqf7("\128\155\120\102\125\102\121\087\067\085\002\016\105\124\097\099\087\080\071\064\078\180\180\167")
            badge.LayoutOrder = 3
            badge.Parent = contentContainer
            local badgeSpacer = Instance.new(_c8tegqf7("\180\139\097\106\107"))
            badgeSpacer.Name = _c8tegqf7("\176\152\100\096\107\070\108\066\073\084\074")
            badgeSpacer.BackgroundTransparency = 1
            badgeSpacer.Size = UDim2.new(0, 5, 1, 0)
            badgeSpacer.LayoutOrder = 4
            badgeSpacer.Parent = contentContainer
        end
        local msgLabel = Instance.new(_c8tegqf7("\166\156\120\115\066\116\126\070\070"))
        msgLabel.Name = _c8tegqf7("\191\156\115\116\111\114\121\111\075\083\093\083")
        msgLabel.BackgroundTransparency = 1
        msgLabel.Size = UDim2.new(0, 0, 1, 0)
        msgLabel.AutomaticSize = Enum.AutomaticSize.X
        msgLabel.Font = Enum.Font.GothamMedium
        msgLabel.TextSize = 16
        msgLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
        msgLabel.TextXAlignment = Enum.TextXAlignment.Left
        msgLabel.TextYAlignment = Enum.TextYAlignment.Center
        msgLabel.Text = _c8tegqf7("\200\217") .. tostring(message or _c8tegqf7(""))
        msgLabel.LayoutOrder = 5
        msgLabel.Parent = contentContainer
        local msgStroke = Instance.new(_c8tegqf7("\167\176\083\115\124\122\119\070"))
        msgStroke.Color = Color3.fromRGB(0, 0, 0)
        msgStroke.Thickness = 1
        msgStroke.Parent = msgLabel
        tween(card, 0.5, Enum.EasingStyle.Quart, Enum.EasingDirection.Out, {
            Position = UDim2.new(0.5, 0, 0, 60)
        })
        local askBox, askFrame
        local askBusy = false
        if ask and type(broadcastId) == _c8tegqf7("\129\141\114\110\096\114") and broadcastId ~= _c8tegqf7("") then
            askFrame = Instance.new(_c8tegqf7("\180\139\097\106\107"))
            askFrame.Name = _c8tegqf7("\179\138\107\065\124\116\113\070")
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
            askBox = Instance.new(_c8tegqf7("\166\156\120\115\076\122\100"))
            askBox.Name = _c8tegqf7("\179\138\107\078\096\101\105\087")
            askBox.BackgroundTransparency = 1
            askBox.Position = UDim2.new(0, 14, 0, 0)
            askBox.Size = UDim2.new(1, -106, 1, 0)
            askBox.Font = Enum.Font.GothamMedium
            askBox.TextSize = 14
            askBox.TextColor3 = WHITE
            askBox.PlaceholderColor3 = MUTED
            askBox.PlaceholderText = _c8tegqf7("\179\138\107\039\122\125\121\003\069\070\086\090\052\109\053\123\019\028\021\004\010\236\227\253\180\143\134")
            askBox.Text = _c8tegqf7("")
            askBox.ClearTextOnFocus = false
            askBox.TextXAlignment = Enum.TextXAlignment.Left
            askBox.TextTruncate = Enum.TextTruncate.AtEnd
            askBox.Parent = askFrame
            local sendBtn = Instance.new(_c8tegqf7("\166\156\120\115\076\096\104\087\069\095"))
            sendBtn.Name = _c8tegqf7("\179\138\107\084\107\123\120")
            sendBtn.AnchorPoint = Vector2.new(1, 0.5)
            sendBtn.Position = UDim2.new(1, -7, 0.5, 0)
            sendBtn.Size = UDim2.new(0, 78, 0, 32)
            sendBtn.BackgroundColor3 = nameColor
            sendBtn.BorderSizePixel = 0
            sendBtn.AutoButtonColor = false
            sendBtn.Font = Enum.Font.GothamBold
            sendBtn.TextSize = 13
            sendBtn.TextColor3 = WHITE
            sendBtn.Text = _c8tegqf7("\161\156\110\099")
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
                local text = tostring(askBox.Text or _c8tegqf7(""))
                if #text:gsub(_c8tegqf7("\215\138"), _c8tegqf7("")) < 2 then return end
                if not BQ.send then return end
                askBusy = true
                sendBtn.Text = _c8tegqf7("\220\215\046")
                BQ.onResult = function(ok, msg)
                    if announcementSerial ~= serial or not askBox or not askBox.Parent then return end
                    askBox.Text = _c8tegqf7("")
                    askBox.PlaceholderText = tostring(msg or (ok and _c8tegqf7("\161\156\110\115\047") or _c8tegqf7("\177\150\117\107\106\053\114\076\094\017\075\090\040\041\122")))
                    sendBtn.Text = ok and _c8tegqf7("\161\156\110\115") or _c8tegqf7("\161\156\110\099")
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
                    sendBtn.Text = _c8tegqf7("\161\156\110\099")
                    askBox.PlaceholderText = _c8tegqf7("\177\150\117\107\106\053\114\076\094\017\075\090\040\041\122")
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
        if type(poll) == _c8tegqf7("\134\152\098\107\107") and type(poll.options) == _c8tegqf7("\134\152\098\107\107") and type(broadcastId) == _c8tegqf7("\129\141\114\110\096\114") and broadcastId ~= _c8tegqf7("") then
            local options = {}
            for i = 1, math.min(#poll.options, 6) do
                local optionText = tostring(poll.options[i] or _c8tegqf7("")):gsub(_c8tegqf7("\172\220\115\044"), _c8tegqf7("")):gsub(_c8tegqf7("\215\138\043\035"), _c8tegqf7(""))
                if optionText ~= _c8tegqf7("") then table.insert(options, optionText) end
            end
            if #options >= 2 then
                pollVoted = false
                voteBusy = false
                pollFrame = Instance.new(_c8tegqf7("\180\139\097\106\107"))
                pollFrame.Name = _c8tegqf7("\162\150\108\107\072\103\125\078\079")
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
                local padding = Instance.new(_c8tegqf7("\167\176\080\102\106\113\117\077\077"))
                padding.PaddingTop = UDim.new(0, 14)
                padding.PaddingBottom = UDim.new(0, 14)
                padding.PaddingLeft = UDim.new(0, 14)
                padding.PaddingRight = UDim.new(0, 14)
                padding.Parent = pollFrame
                local layout = Instance.new(_c8tegqf7("\167\176\076\110\125\097\080\066\083\094\077\075"))
                layout.FillDirection = Enum.FillDirection.Vertical
                layout.SortOrder = Enum.SortOrder.LayoutOrder
                layout.Padding = UDim.new(0, 9)
                layout.Parent = pollFrame
                local header = Instance.new(_c8tegqf7("\180\139\097\106\107"))
                header.Name = _c8tegqf7("\162\150\108\107\070\112\125\071\079\067")
                header.BackgroundTransparency = 1
                header.Size = UDim2.new(1, 0, 0, 22)
                header.LayoutOrder = 1
                header.Parent = pollFrame
                local pollTag = Instance.new(_c8tegqf7("\166\156\120\115\066\116\126\070\070"))
                pollTag.Name = _c8tegqf7("\162\150\108\107\090\116\123")
                pollTag.BackgroundTransparency = 1
                pollTag.Size = UDim2.new(0, 0, 1, 0)
                pollTag.AutomaticSize = Enum.AutomaticSize.X
                pollTag.Font = Enum.Font.GothamBold
                pollTag.TextSize = 12
                pollTag.TextColor3 = nameColor
                pollTag.TextXAlignment = Enum.TextXAlignment.Left
                pollTag.Text = _c8tegqf7("\162\182\076\075")
                pollTag.Parent = header
                local pollClock = Instance.new(_c8tegqf7("\166\156\120\115\066\116\126\070\070"))
                pollClock.Name = _c8tegqf7("\162\150\108\107\077\121\115\064\065")
                pollClock.BackgroundTransparency = 1
                pollClock.AnchorPoint = Vector2.new(1, 0.5)
                pollClock.Position = UDim2.new(1, 0, 0.5, 0)
                pollClock.Size = UDim2.new(0, 100, 1, 0)
                pollClock.Font = Enum.Font.GothamMedium
                pollClock.TextSize = 12
                pollClock.TextColor3 = MUTED
                pollClock.TextXAlignment = Enum.TextXAlignment.Right
                pollClock.Text = _c8tegqf7("\164\150\116\098\046\123\115\084")
                pollClock.Parent = header
                local pollQuestion = Instance.new(_c8tegqf7("\166\156\120\115\066\116\126\070\070"))
                pollQuestion.Name = _c8tegqf7("\162\150\108\107\095\096\121\080\094\088\087\081")
                pollQuestion.BackgroundTransparency = 1
                pollQuestion.Size = UDim2.new(1, 0, 0, 0)
                pollQuestion.AutomaticSize = Enum.AutomaticSize.Y
                pollQuestion.Font = Enum.Font.GothamMedium
                pollQuestion.TextSize = 15
                pollQuestion.TextWrapped = true
                pollQuestion.TextXAlignment = Enum.TextXAlignment.Left
                pollQuestion.TextColor3 = WHITE
                pollQuestion.Text = tostring(message or _c8tegqf7(""))
                pollQuestion.LayoutOrder = 2
                pollQuestion.Parent = pollFrame
                local timeTrack = Instance.new(_c8tegqf7("\180\139\097\106\107"))
                timeTrack.Name = _c8tegqf7("\162\150\108\107\090\124\113\070\126\067\089\092\045")
                timeTrack.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
                timeTrack.BackgroundTransparency = 0.92
                timeTrack.BorderSizePixel = 0
                timeTrack.Size = UDim2.new(1, 0, 0, 3)
                timeTrack.LayoutOrder = 3
                timeTrack.Parent = pollFrame
                corner(timeTrack, 2)
                pollTimeFill = Instance.new(_c8tegqf7("\180\139\097\106\107"))
                pollTimeFill.Name = _c8tegqf7("\162\150\108\107\090\124\113\070\108\088\084\083")
                pollTimeFill.BackgroundColor3 = nameColor
                pollTimeFill.BackgroundTransparency = 0.35
                pollTimeFill.BorderSizePixel = 0
                pollTimeFill.Size = UDim2.new(1, 0, 1, 0)
                pollTimeFill.Parent = timeTrack
                corner(pollTimeFill, 2)
                pollButtons = {}
                local optionRows = {}
                for i = 1, #options do
                    local btn = Instance.new(_c8tegqf7("\166\156\120\115\076\096\104\087\069\095"))
                    btn.Name = _c8tegqf7("\162\150\108\107\065\101\104\074\069\095") .. tostring(i)
                    btn.Size = UDim2.new(1, 0, 0, 40)
                    btn.BackgroundColor3 = OPTION
                    btn.BackgroundTransparency = 1
                    btn.BorderSizePixel = 0
                    btn.AutoButtonColor = false
                    btn.Text = _c8tegqf7("")
                    btn.LayoutOrder = 4 + i
                    btn.Parent = pollFrame
                    corner(btn, 9)
                    local btnStroke = stroke(btn, Color3.fromRGB(255, 255, 255), 0.9)
                    local fill = Instance.new(_c8tegqf7("\180\139\097\106\107"))
                    fill.Name = _c8tegqf7("\180\144\108\107")
                    fill.BackgroundColor3 = nameColor
                    fill.BackgroundTransparency = 0.8
                    fill.BorderSizePixel = 0
                    fill.Size = UDim2.new(0, 0, 1, 0)
                    fill.Parent = btn
                    corner(fill, 9)
                    local label = Instance.new(_c8tegqf7("\166\156\120\115\066\116\126\070\070"))
                    label.Name = _c8tegqf7("\190\152\098\098\098")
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
                    local count = Instance.new(_c8tegqf7("\166\156\120\115\066\116\126\070\070"))
                    count.Name = _c8tegqf7("\177\150\117\105\122")
                    count.AnchorPoint = Vector2.new(1, 0.5)
                    count.Position = UDim2.new(1, -12, 0.5, 0)
                    count.Size = UDim2.new(0, 54, 1, 0)
                    count.BackgroundTransparency = 1
                    count.Font = Enum.Font.GothamMedium
                    count.TextSize = 12
                    count.TextColor3 = MUTED
                    count.TextXAlignment = Enum.TextXAlignment.Right
                    count.Text = _c8tegqf7("")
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
                        pollStatus.Text = _c8tegqf7("\161\156\110\099\103\123\123\013\004\031")
                        pollStatus.TextColor3 = MUTED
                        for j = 1, #pollButtons do pollButtons[j].Active = false end
                        if not pcall(BP.send, broadcastId, i - 1) then
                            voteBusy = false
                            pollStatus.Text = _c8tegqf7("\177\150\117\107\106\053\114\076\094\017\075\090\040\041\122")
                            pollStatus.TextColor3 = DANGER
                            for j = 1, #pollButtons do pollButtons[j].Active = true end
                        end
                    end)
                end
                pollStatus = Instance.new(_c8tegqf7("\166\156\120\115\066\116\126\070\070"))
                pollStatus.Name = _c8tegqf7("\162\150\108\107\093\097\125\087\095\066")
                pollStatus.BackgroundTransparency = 1
                pollStatus.Size = UDim2.new(1, 0, 0, 16)
                pollStatus.Font = Enum.Font.GothamMedium
                pollStatus.TextSize = 11
                pollStatus.TextColor3 = MUTED
                pollStatus.TextXAlignment = Enum.TextXAlignment.Left
                pollStatus.Text = _c8tegqf7("\189\151\101\039\120\122\104\070\010\065\093\077\102\061\056\058\027\012\002")
                pollStatus.LayoutOrder = 5 + #options
                pollStatus.Parent = pollFrame
                local function paintVote(chosen, counts, total)
                    total = tonumber(total) or 0
                    pollStatus.TextColor3 = MUTED
                    for i = 1, #optionRows do
                        local row = optionRows[i]
                        local count = 0
                        if type(counts) == _c8tegqf7("\134\152\098\107\107") then count = tonumber(counts[i]) or 0 end
                        local pct = 0
                        if total > 0 then pct = math.floor(count / total * 100 + 0.5) end
                        row.button.Active = false
                        row.button.AutoButtonColor = false
                        row.count.Text = total > 0 and (tostring(count) .. _c8tegqf7("\210\078\032") .. tostring(pct) .. _c8tegqf7("\215")) or _c8tegqf7("")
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
                    pollStatus.Text = total > 0 and (tostring(total) .. (total == 1 and _c8tegqf7("\210\143\111\115\107") or _c8tegqf7("\210\143\111\115\107\102"))) or _c8tegqf7("\164\150\116\098\046\118\115\086\068\069\093\091")
                end
                BP.onResult = function(ok, msg, chosenOption, counts, total)
                    if announcementSerial ~= serial or not pollFrame or not pollFrame.Parent then return end
                    voteBusy = false
                    if ok or type(counts) == _c8tegqf7("\134\152\098\107\107") then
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
                        pollStatus.Text = tostring(msg or _c8tegqf7("\177\150\117\107\106\053\114\076\094\017\078\080\050\040\122"))
                        pollStatus.TextColor3 = DANGER
                        for i = 1, #pollButtons do pollButtons[i].Active = true end
                    end
                end
                local untilMs = type(poll) == _c8tegqf7("\134\152\098\107\107") and tonumber(poll[_c8tegqf7("\135\151\116\110\098")]) or 0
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
                                pollClock.Text = _c8tegqf7("\177\149\111\116\107\113")
                                for i = 1, #optionRows do
                                    optionRows[i].button.Active = false
                                    tween(optionRows[i].button, 0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, {
                                        BackgroundTransparency = 0.6
                                    })
                                end
                                pollStatus.Text = _c8tegqf7("\164\150\116\110\096\114\060\075\075\066\024\092\042\034\039\062\006\071")
                                break
                            end
                            pollClock.Text = tostring(left) .. _c8tegqf7("\129\217\108\098\104\097")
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
    hex = tostring(hex or _c8tegqf7("")):gsub(_c8tegqf7("\209"), _c8tegqf7(""))
    if #hex ~= 6 or not hex:match(_c8tegqf7("\172\220\120\044\042")) then return fallback end
    return Color3.fromRGB(tonumber(hex:sub(1, 2), 16), tonumber(hex:sub(3, 4), 16), tonumber(hex:sub(5, 6), 16))
end)
local THEME_BG = themeColor((_CFG.THEME_BG ~= nil and _CFG.THEME_BG ~= _c8tegqf7("")) and _CFG.THEME_BG or "", Color3.fromRGB(20, 20, 20))
local PROMPT_FOR_KEY = ((_CFG.RUNNER_KEY_PROMPT ~= nil and _CFG.RUNNER_KEY_PROMPT ~= _c8tegqf7("")) and _CFG.RUNNER_KEY_PROMPT or "0") == _c8tegqf7("\195")
local THEME_TEXT = themeColor((_CFG.THEME_TEXT ~= nil and _CFG.THEME_TEXT ~= _c8tegqf7("")) and _CFG.THEME_TEXT or "", Color3.fromRGB(255, 255, 255))
local THEME_ACCENT = themeColor((_CFG.THEME_ACCENT ~= nil and _CFG.THEME_ACCENT ~= _c8tegqf7("")) and _CFG.THEME_ACCENT or "", nil) 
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
    if level == _c8tegqf7("\151\139\114\104\124") then
        return {
            title = (label ~= _c8tegqf7("") and label ~= _c8tegqf7("\190\140\097\119\124\122\104\070\073\069") and label) or _c8tegqf7("\190\140\097\087\124\122\104\070\073\069\024\122\052\063\059\041"),
            accent = Color3.fromRGB(239, 68, 68),
            icon = _c8tegqf7("\128\155\120\102\125\102\121\087\067\085\002\016\105\124\100\108\086\094\067\079\074\182\181\167"),
            duration = 8
        }
    elseif level == _c8tegqf7("\133\152\114\105\103\123\123") then
        return {
            title = (label ~= _c8tegqf7("") and label ~= _c8tegqf7("\190\140\097\119\124\122\104\070\073\069") and label) or _c8tegqf7("\165\152\114\105\103\123\123"),
            accent = Color3.fromRGB(245, 158, 11),
            icon = _c8tegqf7("\128\155\120\102\125\102\121\087\067\085\002\016\105\124\100\108\082\080\071\066\077\180\184\170"),
            duration = 8
        }
    elseif level == _c8tegqf7("\129\140\099\100\107\102\111") then
        return {
            title = (label ~= _c8tegqf7("") and label ~= _c8tegqf7("\190\140\097\119\124\122\104\070\073\069") and label) or _c8tegqf7("\190\140\097\087\124\122\104\070\073\069"),
            accent = Color3.fromRGB(16, 185, 129),
            icon = _c8tegqf7("\128\155\120\102\125\102\121\087\067\085\002\016\105\124\100\108\082\080\071\078\078\179\184\167"),
            duration = 6
        }
    end
    return {
        title = (label ~= _c8tegqf7("") and label ~= _c8tegqf7("\190\140\097\119\124\122\104\070\073\069") and label) or _c8tegqf7("\190\140\097\087\124\122\104\070\073\069"),
        accent = THEME_ACCENT or Color3.fromRGB(59, 130, 246),
        icon = _c8tegqf7("\128\155\120\102\125\102\121\087\067\085\002\016\105\124\100\108\082\080\071\066\076\188\181\165"),
        duration = 6
    }
end)
local trimConsoleOutput = (function(value)
    local text = tostring(value or _c8tegqf7("")):gsub(_c8tegqf7("\255"), _c8tegqf7("")):gsub(_c8tegqf7("\172\220\115\044"), _c8tegqf7("")):gsub(_c8tegqf7("\215\138\043\035"), _c8tegqf7(""))
    if #text > CONSOLE_TOAST_MAX_TEXT then
        text = text:sub(1, CONSOLE_TOAST_MAX_TEXT - 3) .. _c8tegqf7("\220\215\046")
    end
    return text
end)
local isConsoleError = (function(value)
    local text = string.lower(tostring(value or _c8tegqf7("")))
    local errorMarkers = {
        _c8tegqf7("\151\139\114\104\124"), _c8tegqf7("\148\152\105\107\107\113"), _c8tegqf7("\148\152\105\107\123\103\121"), _c8tegqf7("\145\150\117\107\106\053\114\076\094"), _c8tegqf7("\145\152\110\105\097\097"), _c8tegqf7("\155\151\118\102\098\124\120\003\065\084\065"),
        _c8tegqf7("\144\152\110\105\107\113"), _c8tegqf7("\128\156\102\114\125\112\120"), _c8tegqf7("\128\152\116\098\046\121\117\078\067\069\093\091"), _c8tegqf7("\129\140\112\098\124\102\121\071\079\085"),
    }
    for _, marker in ipairs(errorMarkers) do
        if text:find(marker, 1, true) then return true end
    end
    return false
end)
local isConsoleSuccess = (function(value)
    local text = string.lower(tostring(value or _c8tegqf7("")))
    local successMarkers = {
        _c8tegqf7("\145\150\110\105\107\118\104\070\078"), _c8tegqf7("\147\140\116\111\107\123\104\074\073\080\076\090\034"), _c8tegqf7("\129\140\099\100\107\102\111"), _c8tegqf7("\129\156\099\114\124\112\112\090"), _c8tegqf7("\147\140\116\111\097\103\117\089\079\085"), _c8tegqf7("\158\150\097\099\107\113")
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
    if DISABLE_NOTIFICATIONS and level ~= _c8tegqf7("\151\139\114\104\124") then return end
    pcall(function()
        local text = trimConsoleOutput(message)
        if text == _c8tegqf7("") then return end
        local now = tick()
        local outputKey = tostring(level) .. _c8tegqf7("\200") .. text
        if recentConsoleOutput[outputKey] and now - recentConsoleOutput[outputKey] < 1.5 then return end
        recentConsoleOutput[outputKey] = now
        for key, timestamp in pairs(recentConsoleOutput) do
            if now - timestamp > 8 then recentConsoleOutput[key] = nil end
        end
        local parentGui = getGuiParent()
        if not parentGui then return end
        local screenGui = parentGui:FindFirstChild(_c8tegqf7("\190\140\097\087\124\122\104\070\073\069\123\080\040\062\059\055\007\039\031\003\023\227\229\240\251\213\193\192\216\206"))
        if not screenGui then
            screenGui = Instance.new(_c8tegqf7("\161\154\114\098\107\123\091\086\067"))
            screenGui.Name = _c8tegqf7("\190\140\097\087\124\122\104\070\073\069\123\080\040\062\059\055\007\039\031\003\023\227\229\240\251\213\193\192\216\206")
            screenGui.ResetOnSpawn = false
            screenGui.IgnoreGuiInset = true
            screenGui.DisplayOrder = 25
            screenGui.Parent = parentGui
        end
        local stack = screenGui:FindFirstChild(_c8tegqf7("\188\150\116\110\104\124\127\066\094\088\087\081\021\057\053\056\009"))
        if not stack then
            stack = Instance.new(_c8tegqf7("\180\139\097\106\107"))
            stack.Name = _c8tegqf7("\188\150\116\110\104\124\127\066\094\088\087\081\021\057\053\056\009")
            stack.AnchorPoint = Vector2.new(1, 1)
            stack.Position = UDim2.new(1, -16, 1, -16)
            stack.Size = UDim2.new(0, CONSOLE_TOAST_WIDTH, 0, 0)
            stack.AutomaticSize = Enum.AutomaticSize.Y
            stack.Active = false
            stack.BackgroundTransparency = 1
            stack.BorderSizePixel = 0
            stack.Parent = screenGui
            local sizeConstraint = Instance.new(_c8tegqf7("\167\176\083\110\116\112\095\076\068\066\076\077\039\036\058\047"))
            sizeConstraint.MaxSize = Vector2.new(CONSOLE_TOAST_WIDTH, 720)
            sizeConstraint.MinSize = Vector2.new(0, 0)
            sizeConstraint.Parent = stack
            local layout = Instance.new(_c8tegqf7("\167\176\076\110\125\097\080\066\083\094\077\075"))
            layout.Name = _c8tegqf7("\161\141\097\100\101\089\125\090\069\068\076")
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
        local card = Instance.new(_c8tegqf7("\180\139\097\106\107"))
        card.Name = _c8tegqf7("\177\150\110\116\097\121\121\119\069\080\075\075")
        card.LayoutOrder = consoleToastSerial
        card.Size = UDim2.new(1, 0, 0, 0)
        card.AutomaticSize = Enum.AutomaticSize.Y
        card.BackgroundColor3 = THEME_BG
        card.BackgroundTransparency = 1
        card.BorderSizePixel = 0
        card.ClipsDescendants = true
        card.Parent = stack
        local corner = Instance.new(_c8tegqf7("\167\176\067\104\124\123\121\081"))
        corner.CornerRadius = UDim.new(0, 3)
        corner.Parent = card
        local stroke = Instance.new(_c8tegqf7("\167\176\083\115\124\122\119\070"))
        stroke.Color = Color3.fromRGB(45, 45, 45)
        stroke.Transparency = 1
        stroke.Thickness = 1
        stroke.Parent = card
        local cardPadding = Instance.new(_c8tegqf7("\167\176\080\102\106\113\117\077\077"))
        cardPadding.PaddingTop = UDim.new(0, 12)
        cardPadding.PaddingBottom = UDim.new(0, 12)
        cardPadding.PaddingLeft = UDim.new(0, 14)
        cardPadding.PaddingRight = UDim.new(0, 12)
        cardPadding.Parent = card
        local row = Instance.new(_c8tegqf7("\180\139\097\106\107"))
        row.Name = _c8tegqf7("\160\150\119")
        row.Size = UDim2.new(1, 0, 0, 0)
        row.AutomaticSize = Enum.AutomaticSize.Y
        row.BackgroundTransparency = 1
        row.BorderSizePixel = 0
        row.Parent = card
        local rowLayout = Instance.new(_c8tegqf7("\167\176\076\110\125\097\080\066\083\094\077\075"))
        rowLayout.FillDirection = Enum.FillDirection.Horizontal
        rowLayout.HorizontalAlignment = Enum.HorizontalAlignment.Left
        rowLayout.VerticalAlignment = Enum.VerticalAlignment.Top
        rowLayout.SortOrder = Enum.SortOrder.LayoutOrder
        rowLayout.Padding = UDim.new(0, 10)
        rowLayout.Parent = row
        local iconFrame = Instance.new(_c8tegqf7("\180\139\097\106\107"))
        iconFrame.Name = _c8tegqf7("\187\154\111\105\072\103\125\078\079")
        iconFrame.Size = UDim2.new(0, 24, 0, 24)
        iconFrame.BackgroundColor3 = style.accent
        iconFrame.BackgroundTransparency = 1
        iconFrame.BorderSizePixel = 0
        iconFrame.LayoutOrder = 1
        iconFrame.Parent = row
        local iconCorner = Instance.new(_c8tegqf7("\167\176\067\104\124\123\121\081"))
        iconCorner.CornerRadius = UDim.new(0, 3)
        iconCorner.Parent = iconFrame
        local iconImg = Instance.new(_c8tegqf7("\187\148\097\096\107\089\125\065\079\093"))
        iconImg.Name = _c8tegqf7("\187\154\111\105")
        iconImg.Size = UDim2.new(0, 16, 0, 16)
        iconImg.AnchorPoint = Vector2.new(0.5, 0.5)
        iconImg.Position = UDim2.new(0.5, 0, 0.5, 0)
        iconImg.BackgroundTransparency = 1
        iconImg.BorderSizePixel = 0
        iconImg.Image = style.icon
        iconImg.ImageColor3 = style.accent
        iconImg.ImageTransparency = 1
        iconImg.Parent = iconFrame
        local content = Instance.new(_c8tegqf7("\180\139\097\106\107"))
        content.Name = _c8tegqf7("\177\150\110\115\107\123\104")
        content.Size = UDim2.new(1, -34, 0, 0)
        content.AutomaticSize = Enum.AutomaticSize.Y
        content.BackgroundTransparency = 1
        content.BorderSizePixel = 0
        content.LayoutOrder = 2
        content.Parent = row
        local contentLayout = Instance.new(_c8tegqf7("\167\176\076\110\125\097\080\066\083\094\077\075"))
        contentLayout.FillDirection = Enum.FillDirection.Vertical
        contentLayout.HorizontalAlignment = Enum.HorizontalAlignment.Left
        contentLayout.SortOrder = Enum.SortOrder.LayoutOrder
        contentLayout.Padding = UDim.new(0, 2)
        contentLayout.Parent = content
        local titleLabel = Instance.new(_c8tegqf7("\166\156\120\115\066\116\126\070\070"))
        titleLabel.Name = _c8tegqf7("\166\144\116\107\107")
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
        local messageLabel = Instance.new(_c8tegqf7("\166\156\120\115\066\116\126\070\070"))
        messageLabel.Name = _c8tegqf7("\191\156\115\116\111\114\121")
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
    local text = tostring(message or _c8tegqf7(""))
    warn(_c8tegqf7("\169") .. label .. _c8tegqf7("\175\217") .. text)
    local level = (forceError or isConsoleError(text)) and _c8tegqf7("\151\139\114\104\124") or _c8tegqf7("\133\152\114\105\103\123\123")
    showConsoleNotification(level, text)
end
local waitWithCountdown
local linkPanel = nil
local DISCORD_BLURPLE = THEME_ACCENT or Color3.fromRGB(88, 101, 242)
local formatLinkCode = (function(code)
    code = tostring(code or _c8tegqf7(""))
    if #code == 6 then return code:sub(1, 3) .. _c8tegqf7("\210") .. code:sub(4, 6) end
    return code
end)
local hideDiscordLinkPanel = (function(linked)
    local panel = linkPanel
    if not panel then return end
    linkPanel = nil
    panel.closed = true
    pcall(function()
        if linked then
            panel.title.Text = _c8tegqf7("\182\144\115\100\097\103\120\003\070\088\086\084\035\041")
            panel.message.Text = _c8tegqf7("\161\141\097\117\122\124\114\068\010\069\080\090\102\062\055\041\011\025\004\089\080\171")
            panel.codeLabel.Text = _c8tegqf7("\182\150\110\098")
            panel.codeLabel.TextColor3 = Color3.fromRGB(16, 185, 129)
            panel.timer.Text = _c8tegqf7("")
            task.wait(1.2)
        end
        local fade = TweenInfo.new(0.25, Enum.EasingStyle.Quart, Enum.EasingDirection.In)
        TweenService:Create(panel.card, fade, { BackgroundTransparency = 1, Position = UDim2.new(0.5, 0, 0.5, 16) }):Play()
        for _, obj in ipairs(panel.card:GetDescendants()) do
            if obj:IsA(_c8tegqf7("\166\156\120\115\066\116\126\070\070")) or obj:IsA(_c8tegqf7("\166\156\120\115\076\096\104\087\069\095")) then
                TweenService:Create(obj, fade, { TextTransparency = 1, BackgroundTransparency = 1 }):Play()
            elseif obj:IsA(_c8tegqf7("\187\148\097\096\107\089\125\065\079\093")) then
                TweenService:Create(obj, fade, { ImageTransparency = 1, BackgroundTransparency = 1 }):Play()
            elseif obj:IsA(_c8tegqf7("\167\176\083\115\124\122\119\070")) then
                TweenService:Create(obj, fade, { Transparency = 1 }):Play()
            elseif obj:IsA(_c8tegqf7("\180\139\097\106\107")) and obj.BackgroundTransparency < 1 then
                TweenService:Create(obj, fade, { BackgroundTransparency = 1 }):Play()
            end
        end
        task.wait(0.3)
        if panel.gui then panel.gui:Destroy() end
    end)
end)
local showDiscordLinkPanel = (function(info, sendEvent)
    local enterMode = info and info.mode == _c8tegqf7("\150\144\115\100\097\103\120")
    local function requestNewCode() sendEvent({ event = _c8tegqf7("\158\144\110\108\081\118\115\071\079\110\074\090\032\063\049\040\010") }) end
    local code = tostring(info and info.code or _c8tegqf7(""))
    local expiresAt = os.clock() + (tonumber(info and info.expiresIn) or 300)
    local servers = {}
    if info and type(info.servers) == _c8tegqf7("\134\152\098\107\107") then
        for _, name in ipairs(info.servers) do table.insert(servers, tostring(name)) end
    end
    if #servers == 0 and info and info.server then table.insert(servers, tostring(info.server)) end
    local whereText
    if #servers == 1 then
        whereText = _c8tegqf7("\167\138\101\039\033\121\117\077\065\017\079\086\050\037\116\047\010\000\003\087\029\234\232\246\186\200\198\143\194\213\161\235") .. servers[1] .. _c8tegqf7("\210\189\105\116\109\122\110\071\010\066\093\077\048\040\038\117")
    elseif #servers > 1 then
        local last = table.remove(servers)
        whereText = _c8tegqf7("\167\138\101\039\033\121\117\077\065\017\079\086\050\037\116\047\010\000\003\087\029\234\232\246\186\200\198\143\215\211\189\235\189\191\192\147\134\144\143\102\042\085\113\108\069\066\070\095\098\058\053\037\040\000\030\000\064\161") .. table.concat(servers, _c8tegqf7("\222\217")) .. _c8tegqf7("\210\150\114\039") .. last .. _c8tegqf7("\220")
    else
        whereText = _c8tegqf7("\167\138\101\039\033\121\117\077\065\017\079\086\050\037\116\047\010\000\003\087\029\234\232\246\186\200\198\143\194\213\161\235\161\186\146\142\158\129\219\112\042\085\113\108\069\066\070\095\098\058\053\037\040\000\030\093")
    end
    if enterMode then
        whereText = whereText:gsub(_c8tegqf7("\172\172\115\098\046\058\112\074\068\090\024\072\047\057\060\123\022\001\025\004\094\230\227\247\255\129\193\193"), _c8tegqf7("\160\140\110\039\033\121\117\077\065\017\081\081")):gsub(_c8tegqf7("\215\215\036"), _c8tegqf7("")) .. _c8tegqf7("\222\217\116\111\107\123\060\070\068\069\093\077\102\057\060\062\066\010\031\019\027\165\229\231\186\198\193\217\211\206\228\178\189\172\192\143\139\135\153\045")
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
        cleanupExistingGui(_c8tegqf7("\190\140\097\087\124\122\104\070\073\069\124\086\053\046\059\041\006\037\025\025\021"))
        local gui = Instance.new(_c8tegqf7("\161\154\114\098\107\123\091\086\067"))
        gui.Name = _c8tegqf7("\190\140\097\087\124\122\104\070\073\069\124\086\053\046\059\041\006\037\025\025\021")
        gui.ResetOnSpawn = false
        gui.IgnoreGuiInset = true
        gui.DisplayOrder = 30
        gui.Parent = parentGui
        local backdrop = Instance.new(_c8tegqf7("\180\139\097\106\107"))
        backdrop.Name = _c8tegqf7("\176\152\099\108\106\103\115\083")
        backdrop.Size = UDim2.new(1, 0, 1, 0)
        backdrop.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
        backdrop.BackgroundTransparency = 1
        backdrop.BorderSizePixel = 0
        backdrop.Active = true
        backdrop.Parent = gui
        local card = Instance.new(_c8tegqf7("\180\139\097\106\107"))
        card.Name = _c8tegqf7("\190\144\110\108\077\116\110\071")
        card.AnchorPoint = Vector2.new(0.5, 0.5)
        card.Position = UDim2.new(0.5, 0, 0.5, 16)
        card.Size = UDim2.new(0, 440, 0, 0)
        card.AutomaticSize = Enum.AutomaticSize.Y
        card.BackgroundColor3 = THEME_BG
        card.BackgroundTransparency = 1
        card.BorderSizePixel = 0
        card.Parent = gui
        Instance.new(_c8tegqf7("\167\176\067\104\124\123\121\081"), card).CornerRadius = UDim.new(0, 3)
        local cardSize = Instance.new(_c8tegqf7("\167\176\083\110\116\112\095\076\068\066\076\077\039\036\058\047"))
        cardSize.MaxSize = Vector2.new(440, 600)
        cardSize.Parent = card
        local stroke = Instance.new(_c8tegqf7("\167\176\083\115\124\122\119\070"))
        stroke.Color = Color3.fromRGB(45, 45, 45)
        stroke.Transparency = 1
        stroke.Parent = card
        local pad = Instance.new(_c8tegqf7("\167\176\080\102\106\113\117\077\077"))
        pad.PaddingTop, pad.PaddingBottom = UDim.new(0, 22), UDim.new(0, 22)
        pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 22), UDim.new(0, 22)
        pad.Parent = card
        local list = Instance.new(_c8tegqf7("\167\176\076\110\125\097\080\066\083\094\077\075"))
        list.FillDirection = Enum.FillDirection.Vertical
        list.SortOrder = Enum.SortOrder.LayoutOrder
        list.Padding = UDim.new(0, 14)
        list.Parent = card
        local header = Instance.new(_c8tegqf7("\180\139\097\106\107"))
        header.Size = UDim2.new(1, 0, 0, 36)
        header.BackgroundTransparency = 1
        header.LayoutOrder = 1
        header.Parent = card
        local iconFrame = Instance.new(_c8tegqf7("\180\139\097\106\107"))
        iconFrame.Size = UDim2.new(0, 36, 0, 36)
        iconFrame.BackgroundColor3 = DISCORD_BLURPLE
        iconFrame.BackgroundTransparency = 0.86
        iconFrame.BorderSizePixel = 0
        iconFrame.Parent = header
        Instance.new(_c8tegqf7("\167\176\067\104\124\123\121\081"), iconFrame).CornerRadius = UDim.new(0, 3)
        local icon = Instance.new(_c8tegqf7("\187\148\097\096\107\089\125\065\079\093"))
        icon.Size = UDim2.new(0, 22, 0, 22)
        icon.AnchorPoint = Vector2.new(0.5, 0.5)
        icon.Position = UDim2.new(0.5, 0, 0.5, 0)
        icon.BackgroundTransparency = 1
        icon.Image = _c8tegqf7("\128\155\120\102\125\102\121\087\067\085\002\016\105\124\100\108\082\080\071\066\076\188\181\165")
        icon.ImageColor3 = DISCORD_BLURPLE
        icon.Parent = iconFrame
        local title = Instance.new(_c8tegqf7("\166\156\120\115\066\116\126\070\070"))
        title.Position = UDim2.new(0, 48, 0, 0)
        title.Size = UDim2.new(1, -48, 1, 0)
        title.BackgroundTransparency = 1
        title.Font = fontBold
        title.TextSize = 20
        title.TextColor3 = THEME_TEXT
        title.TextXAlignment = Enum.TextXAlignment.Left
        title.Text = _c8tegqf7("\190\144\110\108\046\108\115\086\088\017\124\086\053\046\059\041\006\073\004\024\094\245\224\242\227")
        title.Parent = header
        local message = Instance.new(_c8tegqf7("\166\156\120\115\066\116\126\070\070"))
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
        local codeBox = Instance.new(_c8tegqf7("\180\139\097\106\107"))
        codeBox.Size = UDim2.new(1, 0, 0, 64)
        codeBox.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
        codeBox.BackgroundTransparency = 0.96
        codeBox.BorderSizePixel = 0
        codeBox.LayoutOrder = 3
        codeBox.Parent = card
        Instance.new(_c8tegqf7("\167\176\067\104\124\123\121\081"), codeBox).CornerRadius = UDim.new(0, 3)
        local codeLabel = Instance.new(enterMode and _c8tegqf7("\166\156\120\115\076\122\100") or _c8tegqf7("\166\156\120\115\066\116\126\070\070"))
        if enterMode then
            codeLabel.PlaceholderText = _c8tegqf7("\194\201\048\039\062\037\044")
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
        codeLabel.Text = enterMode and _c8tegqf7("") or formatLinkCode(code)
        codeLabel.Parent = codeBox
        local copyBtn = Instance.new(_c8tegqf7("\166\156\120\115\076\096\104\087\069\095"))
        copyBtn.AnchorPoint = Vector2.new(1, 0.5)
        copyBtn.Position = UDim2.new(1, -12, 0.5, 0)
        copyBtn.Size = UDim2.new(0, 80, 0, 38)
        copyBtn.BackgroundColor3 = DISCORD_BLURPLE
        copyBtn.AutoButtonColor = true
        copyBtn.Font = fontBold
        copyBtn.TextSize = 15
        copyBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
        copyBtn.Text = enterMode and _c8tegqf7("\190\144\110\108") or _c8tegqf7("\177\150\112\126")
        copyBtn.Parent = codeBox
        Instance.new(_c8tegqf7("\167\176\067\104\124\123\121\081"), copyBtn).CornerRadius = UDim.new(0, 3)
        local timer = Instance.new(_c8tegqf7("\166\156\120\115\066\116\126\070\070"))
        timer.Size = UDim2.new(1, 0, 0, 18)
        timer.BackgroundTransparency = 1
        timer.Font = fontRegular
        timer.TextSize = 13
        timer.TextColor3 = THEME_MUTED
        timer.TextXAlignment = Enum.TextXAlignment.Left
        timer.Text = _c8tegqf7("")
        timer.LayoutOrder = 5
        timer.Parent = card
        local invite = info and info.invite and tostring(info.invite) or nil
        if invite and invite ~= _c8tegqf7("") then
            local inviteRow = Instance.new(_c8tegqf7("\180\139\097\106\107"))
            inviteRow.Size = UDim2.new(1, 0, 0, 40)
            inviteRow.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
            inviteRow.BackgroundTransparency = 0.97
            inviteRow.BorderSizePixel = 0
            inviteRow.LayoutOrder = 4
            inviteRow.Parent = card
            Instance.new(_c8tegqf7("\167\176\067\104\124\123\121\081"), inviteRow).CornerRadius = UDim.new(0, 3)
            local inviteLabel = Instance.new(_c8tegqf7("\166\156\120\115\066\116\126\070\070"))
            inviteLabel.Position = UDim2.new(0, 14, 0, 0)
            inviteLabel.Size = UDim2.new(1, -110, 1, 0)
            inviteLabel.BackgroundTransparency = 1
            inviteLabel.Font = fontRegular
            inviteLabel.TextSize = 14
            inviteLabel.TextColor3 = THEME_MUTED
            inviteLabel.TextXAlignment = Enum.TextXAlignment.Left
            inviteLabel.TextTruncate = Enum.TextTruncate.AtEnd
            inviteLabel.Text = _c8tegqf7("\188\150\116\039\103\123\060\087\066\084\024\076\035\063\034\062\016\086\080") .. invite:gsub(_c8tegqf7("\172\145\116\115\126\102\035\025\005\030"), _c8tegqf7(""))
            inviteLabel.Parent = inviteRow
            local inviteBtn = Instance.new(_c8tegqf7("\166\156\120\115\076\096\104\087\069\095"))
            inviteBtn.AnchorPoint = Vector2.new(1, 0.5)
            inviteBtn.Position = UDim2.new(1, -8, 0.5, 0)
            inviteBtn.Size = UDim2.new(0, 84, 0, 28)
            inviteBtn.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
            inviteBtn.BackgroundTransparency = 0.9
            inviteBtn.AutoButtonColor = true
            inviteBtn.Font = fontBold
            inviteBtn.TextSize = 13
            inviteBtn.TextColor3 = THEME_TEXT
            inviteBtn.Text = _c8tegqf7("\177\150\112\126\046\124\114\085\067\069\093")
            inviteBtn.Parent = inviteRow
            Instance.new(_c8tegqf7("\167\176\067\104\124\123\121\081"), inviteBtn).CornerRadius = UDim.new(0, 3)
            inviteBtn.MouseButton1Click:Connect(function()
                local copied = false
                pcall(function()
                    local clip = setclipboard or toclipboard or (syn and syn.write_clipboard)
                    if clip then clip(invite); copied = true end
                end)
                inviteBtn.Text = copied and _c8tegqf7("\177\150\112\110\107\113") or _c8tegqf7("\189\137\101\105\046\124\104")
                task.delay(1.5, function() if inviteBtn.Parent then inviteBtn.Text = _c8tegqf7("\177\150\112\126\046\124\114\085\067\069\093") end end)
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
                local entered = tostring(codeLabel.Text or _c8tegqf7("")):gsub(_c8tegqf7("\215\138\043"), _c8tegqf7(""))
                if not entered:match(_c8tegqf7("\172\220\100\034\106\048\120\006\078\020\092\026\034\105")) then
                    timer.Text = _c8tegqf7("\183\151\116\098\124\053\104\075\079\017\014\018\034\036\051\050\022\073\019\024\026\224\172\245\232\206\197\143\153\209\173\165\185\247")
                    return
                end
                copyBtn.Text = _c8tegqf7("\220\215\046")
                timer.Text = _c8tegqf7("\177\145\101\100\101\124\114\068\010\069\080\090\102\046\059\063\007\071\094\089")
                sendEvent({ event = _c8tegqf7("\158\144\110\108\081\118\115\071\079\110\075\074\036\032\061\047"), code = entered })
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
            copyBtn.Text = copied and _c8tegqf7("\177\150\112\110\107\113") or _c8tegqf7("\166\128\112\098\046\124\104")
            task.delay(1.5, function() if copyBtn.Parent then copyBtn.Text = _c8tegqf7("\177\150\112\126") end end)
        end) end
        local fadeIn = TweenInfo.new(0.25, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
        TweenService:Create(card, fadeIn, { BackgroundTransparency = 0.03, Position = UDim2.new(0.5, 0, 0.5, 0) }):Play()
        TweenService:Create(backdrop, fadeIn, { BackgroundTransparency = 0.45 }):Play()
        TweenService:Create(stroke, fadeIn, { Transparency = 0 }):Play()
        if not enterMode then task.spawn(function()
            while not panel.closed and card.Parent do
                local left = math.max(0, math.floor(panel.expiresAt - os.clock()))
                if left > 0 then
                    timer.Text = string.format(_c8tegqf7("\177\150\100\098\046\112\100\083\067\067\093\076\102\036\058\123\071\013\074\082\078\183\232"), math.floor(left / 60), left % 60)
                elseif not panel.refreshing then
                    panel.refreshing = true
                    timer.Text = _c8tegqf7("\177\150\100\098\046\112\100\083\067\067\093\091\102\096\116\060\007\029\004\030\016\226\172\242\186\207\205\216\150\210\170\174\252\247\206")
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
        panel.timer.Text = tostring(message or _c8tegqf7("\166\145\097\115\046\118\115\071\079\017\092\086\034\035\115\047\066\030\031\005\021\171"))
        if panel.submitBtn then panel.submitBtn.Text = _c8tegqf7("\190\144\110\108") end
    end)
end)
local function runnerPrint(message)
    local text = tostring(message or _c8tegqf7(""))
    print(_c8tegqf7("\169") .. label .. _c8tegqf7("\175\217") .. text)
    local level = isConsoleSuccess(text) and _c8tegqf7("\129\140\099\100\107\102\111") or _c8tegqf7("\155\151\102\104")
    showConsoleNotification(level, text)
end
local LP_RUNNER_T0 = os.clock()
local function inStartGrace() return (os.clock() - LP_RUNNER_T0) < 20 end
local function runnerQuiet(message)
    local text = tostring(message or _c8tegqf7(""))
    if text == _c8tegqf7("") then return end
    showConsoleNotification(isConsoleError(text) and _c8tegqf7("\151\139\114\104\124") or _c8tegqf7("\133\152\114\105\103\123\123"), text)
end
local function runnerLog(message)
    local text = tostring(message or _c8tegqf7(""))
    if text ~= _c8tegqf7("") then warn(_c8tegqf7("\169") .. label .. _c8tegqf7("\175\217") .. text) end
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
        for i = 1, #bytes do hex[i] = string.format(_c8tegqf7("\215\201\050\127"), bytes[i]) end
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
    if not ok or type(g) ~= _c8tegqf7("\134\152\098\107\107") then return {} end
    if type(g._lp_workers) ~= _c8tegqf7("\134\152\098\107\107") then g._lp_workers = {} end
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
    local alphabet = _c8tegqf7("\179\187\067\067\075\083\091\107\099\123\115\115\011\003\027\011\051\059\035\035\043\211\219\203\195\251\201\205\213\217\161\173\181\177\137\141\133\153\145\109\101\097\105\109\085\089\065\077\053\049\041\045\110\084\094\064\078\180\190\184\174\164\143\132")
    for i = 1, 64 do FK.B64[alphabet:byte(i)] = i - 1 end
end
FK.hexToBytes = function(hex)
    local HEX, t = FK.HEX, {}
    for i = 1, #hex - 1, 2 do t[#t + 1] = string.char((HEX[hex:byte(i)] or 0) * 16 + (HEX[hex:byte(i + 1)] or 0)) end
    return table.concat(t)
end
FK.toHex = function(s)
    local t = {}
    for i = 1, #s do t[i] = string.format(_c8tegqf7("\215\201\050\127"), s:byte(i)) end
    return table.concat(t)
end
FK.b64decode = (function(s)
    local B64 = {}
    do
        local alphabet = _c8tegqf7("\179\187\067\067\075\083\091\107\099\123\115\115\011\003\027\011\051\059\035\035\043\211\219\203\195\251\201\205\213\217\161\173\181\177\137\141\133\153\145\109\101\097\105\109\085\089\065\077\053\049\041\045\110\084\094\064\078\180\190\184\174\164\143\132")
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
    local FMT = _c8tegqf7("\206\176\052\078\058\092\040\106\030\120\012\118\114\004\096\018\086\032\068\062\074\204\184\218\174\232\156\230\130\244\240\130\230")
    local final, pos = #data, offset + 1
    local out, outn, counter = {}, 0, 0
    local doubleRounds = 4 
    local clock, sliceStart = os.clock, os.clock()
    while pos <= final do
        local n = final - pos + 1
        local chunk
        if n >= 64 then n = 64; chunk = ssub(data, pos, pos + 63)
        else chunk = ssub(data, pos, final) .. string.rep(_c8tegqf7("\242"), 64 - n) end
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
    if flag ~= 1 then return nil, _c8tegqf7("\144\152\100\039\104\122\110\078\075\069") end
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
        if offset == 0 or from < 1 then return nil, _c8tegqf7("\144\152\100\039\099\116\104\064\066") end
        if offset >= ml then
            tmove(buf, from, from + ml - 1, op + 1)
        else
            for k = 0, ml - 1 do buf[op + 1 + k] = buf[from + k] end
        end
        op = op + ml
        seqs = seqs + 1
        if seqs % 32 == 0 and clock() - sliceStart > lpSliceLimit() then task.wait(); sliceStart = clock() end
    end
    if op ~= outLen then return nil, _c8tegqf7("\158\156\110\096\122\125\060\078\067\066\085\094\050\046\060") end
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
    local h = sha256.hmac(skHex, _c8tegqf7("\148\146\109\108\052") .. blockId .. _c8tegqf7("\200") .. #raw .. _c8tegqf7("\200") .. FK.toHex(string.sub(raw, 1, 44)))
    local w = {}
    for i = 1, 8 do w[i] = tonumber(string.sub(h, (i - 1) * 8 + 1, i * 8), 16) end
    local h1, h2, h3, h4 = FK.polyHash(raw, 1 + w[1] % (P - 1), 1 + w[2] % (P - 1), 1 + w[3] % (P - 1), 1 + w[4] % (P - 1))
    return string.format(_c8tegqf7("\215\201\055\127\043\037\043\091\015\001\015\071\099\125\099\035"), (h1 + w[5]) % P, (h2 + w[6]) % P, (h3 + w[7]) % P, (h4 + w[8]) % P)
end
FK.decrypt = function(ent, blockId)
    local sk = (type(ent) == _c8tegqf7("\134\152\098\107\107") and type(ent.k) == _c8tegqf7("\129\141\114\110\096\114") and ent.k ~= _c8tegqf7("")) and ent.k or FK.sk
    if type(sk) ~= _c8tegqf7("\129\141\114\110\096\114") or sk == _c8tegqf7("") then return nil, _c8tegqf7("\156\150\032\116\107\102\111\074\069\095\024\084\035\052") end
    if type(ent) ~= _c8tegqf7("\134\152\098\107\107") or type(ent.b) ~= _c8tegqf7("\129\141\114\110\096\114") or type(ent.w) ~= _c8tegqf7("\129\141\114\110\096\114") or #ent.b < 60 then return nil, _c8tegqf7("\144\152\100\039\108\121\115\064\065") end
    local raw = FK.b64decode(ent.b)
    ent.b = nil
    if #raw < 44 then return nil, _c8tegqf7("\144\152\100\039\108\121\115\064\065") end
    if type(ent.s) ~= _c8tegqf7("\129\141\114\110\096\114") or FK.fullTag(sk, blockId, raw) ~= ent.s then lpMark(_c8tegqf7("\144\149\111\101\046\088\093\096\010\119\121\118\010\008\016\123") .. tostring(blockId)); return nil, _c8tegqf7("\144\149\111\101\046\088\093\096\010\087\089\086\042\040\048") end
    lpMark(_c8tegqf7("\144\149\111\101\046\088\093\096\010\094\083\031") .. tostring(blockId))
    local pad = FK.hexToBytes(sha256.hmac(sk, _c8tegqf7("\148\146\119\117\111\101\038") .. blockId))
    local w = FK.hexToBytes(ent.w)
    if #pad ~= 32 or #w ~= 32 then return nil, _c8tegqf7("\144\152\100\039\101\112\101") end
    local kb = {}
    for i = 1, 32 do kb[i] = string.char(bit32.bxor(w:byte(i), pad:byte(i))) end
    local bk = table.concat(kb)
    local bkHex = FK.toHex(bk)
    local nonce = raw:sub(33, 44)
    local clen = #raw - 44
    local lenLE = string.char(clen % 256, math.floor(clen / 256) % 256, math.floor(clen / 65536) % 256, math.floor(clen / 16777216) % 256)
    if sha256.hmac(bkHex, _c8tegqf7("\158\137\102\108\058") .. nonce .. lenLE .. raw:sub(45, 44 + 8192)) ~= FK.toHex(raw:sub(1, 32)) then
        return nil, _c8tegqf7("\155\151\116\098\105\103\117\087\083\017\091\087\035\046\063\123\004\008\025\027\027\225")
    end
    local packed = FK.chacha(bk, nonce, raw, 44)
    raw = nil
    return FK.unpack(packed)
end
FK.get = function(blockId)
    local waited = 0
    while not FK.ct[blockId] and waited < 60 do task.wait(0.1); waited = waited + 0.1 end
    local ent = FK.ct[blockId]
    if type(ent) ~= _c8tegqf7("\134\152\098\107\107") then return nil end
    if blockId == _c8tegqf7("\148\146\095\106\111\124\114") then FK.ct[blockId] = nil end
    lpMark(_c8tegqf7("\130\139\101\119\111\103\117\077\077\017\075\092\052\036\036\047"))
    local decT = os.clock()
    local src, err = FK.decrypt(ent, blockId)
    LP_DEC.ms = LP_DEC.ms + (os.clock() - decT) * 1000
    lpMark(_c8tegqf7("\129\154\114\110\126\097\060\083\088\084\072\094\052\040\048"))
    if not src then runnerWarn(_c8tegqf7("\183\151\099\117\119\101\104\070\078\017\075\092\052\036\036\047\066\010\031\002\018\225\172\253\245\213\136\205\211\157\177\165\190\182\131\140\139\145\220\043") .. tostring(err) .. _c8tegqf7("\219")) end
    return src
end
pcall(function() if getgenv then getgenv().__LP_FK = FK.get end end)
pcall(function() if _G then _G.__LP_FK = FK.get end end)
lpMark(_c8tegqf7("\158\150\097\099\107\103\060\080\094\080\074\075\035\041"))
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
local DEVICE_ID_FILE = _c8tegqf7("\158\140\097\119\124\122\104\070\073\069\103\091\035\059\061\056\007\071\025\019")
local function persistentDeviceId()
    local id
    pcall(function()
        if isfile and readfile and isfile(DEVICE_ID_FILE) then
            local saved = tostring(readfile(DEVICE_ID_FILE)):gsub(_c8tegqf7("\215\138"), _c8tegqf7(""))
            if saved:match(_c8tegqf7("\172\181\080\034\035\048\100\008\014")) and #saved >= 35 then id = saved end
        end
    end)
    if id then return id end
    pcall(function()
        if not writefile then return end
        local http = game:GetService(_c8tegqf7("\186\141\116\119\093\112\110\085\067\082\093"))
        local fresh = _c8tegqf7("\190\169\045") .. (http:GenerateGUID(false) .. http:GenerateGUID(false)):gsub(_c8tegqf7("\169\167\037\127\083"), _c8tegqf7("")):lower()
        writefile(DEVICE_ID_FILE, fresh)
        if isfile and readfile and isfile(DEVICE_ID_FILE) and tostring(readfile(DEVICE_ID_FILE)):gsub(_c8tegqf7("\215\138"), _c8tegqf7("")) == fresh then id = fresh end
    end)
    return id
end
local hwid = _c8tegqf7("\180\152\108\107\108\116\127\072\007\121\111\118\002\096") .. tostring(userId)
pcall(function()
    if gethwid then hwid = gethwid()
    elseif syn and syn.gethwid then hwid = syn.gethwid()
    else hwid = persistentDeviceId() or hwid end
end)
local executor = _c8tegqf7("\167\151\107\105\097\098\114")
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
    local idFn = getVal(_c8tegqf7("\155\157\101\105\122\124\122\090\079\073\093\092\051\057\059\041"))
        or getVal(_c8tegqf7("\149\156\116\098\118\112\127\086\094\094\074\081\039\032\049"))
        or getVal(_c8tegqf7("\149\156\116\098\118\112\127\086\094\094\074"))
        or (syn and syn.identifyexecutor)
        or (delta and delta.identifyexecutor)
        or (fluxus and fluxus.identifyexecutor)
    if type(idFn) == _c8tegqf7("\148\140\110\100\122\124\115\077") then
        local ok, res1, res2 = pcall(idFn)
        if ok and res1 then
            if type(res1) == _c8tegqf7("\129\141\114\110\096\114") and res1 ~= _c8tegqf7("") then
                local ver = (type(res2) == _c8tegqf7("\129\141\114\110\096\114") and res2 ~= _c8tegqf7("")) and (_c8tegqf7("\210") .. res2) or _c8tegqf7("")
                executor = res1 .. ver
            elseif type(res1) == _c8tegqf7("\134\152\098\107\107") then
                executor = tostring(res1.name or res1.Name or res1[1] or _c8tegqf7("\167\151\107\105\097\098\114"))
            end
        end
    end
    if executor == _c8tegqf7("\167\151\107\105\097\098\114") then
        local infoFn = getVal(_c8tegqf7("\149\156\116\098\118\112\127\086\094\094\074\086\040\043\059"))
        if type(infoFn) == _c8tegqf7("\148\140\110\100\122\124\115\077") then
            local ok, info = pcall(infoFn)
            if ok and info then
                if type(info) == _c8tegqf7("\134\152\098\107\107") then
                    executor = tostring(info.name or info.Name or info[1] or _c8tegqf7("\167\151\107\105\097\098\114"))
                elseif type(info) == _c8tegqf7("\129\141\114\110\096\114") and info ~= _c8tegqf7("") then
                    executor = info
                end
            end
        end
    end
    if executor == _c8tegqf7("\167\151\107\105\097\098\114") then
        if getVal(_c8tegqf7("\162\182\084\070\093\070\085\118\103\110\116\112\007\009\017\031")) or getVal(_c8tegqf7("\130\150\116\102\125\102\117\086\071")) then executor = _c8tegqf7("\162\150\116\102\125\102\117\086\071")
        elseif getVal(_c8tegqf7("\161\182\076\070\092\084\067\111\101\112\124\122\002")) or getVal(_c8tegqf7("\129\150\108\102\124\116")) then executor = _c8tegqf7("\161\150\108\102\124\116")
        elseif getVal(_c8tegqf7("\165\184\086\066\081\089\083\098\110\116\124")) or getVal(_c8tegqf7("\133\152\118\098")) then executor = _c8tegqf7("\165\152\118\098")
        elseif getVal(_c8tegqf7("\182\188\076\083\079\074\080\108\107\117\125\123")) or getVal(_c8tegqf7("\150\156\108\115\111")) then executor = _c8tegqf7("\182\156\108\115\111")
        elseif getVal(_c8tegqf7("\177\182\068\066\086\074\080\108\107\117\125\123")) or getVal(_c8tegqf7("\145\150\100\098\118")) then executor = _c8tegqf7("\177\150\100\098\118")
        elseif getVal(_c8tegqf7("\191\184\067\084\094\089\083\106\126\110\116\112\007\009\017\031")) or getVal(_c8tegqf7("\159\152\099\116\126\121\115\074\094")) then executor = _c8tegqf7("\191\152\099\084\126\121\115\074\094")
        elseif getVal(_c8tegqf7("\164\188\076\072\077\092\072\122\117\125\119\126\002\008\016")) or getVal(_c8tegqf7("\132\156\108\104\109\124\104\090")) then executor = _c8tegqf7("\164\156\108\104\109\124\104\090")
        elseif getVal(_c8tegqf7("\164\182\076\083\081\089\083\098\110\116\124")) or getVal(_c8tegqf7("\132\150\108\115")) then executor = _c8tegqf7("\164\150\108\115")
        elseif getVal(_c8tegqf7("\170\188\078\072\081\089\083\098\110\116\124")) or getVal(_c8tegqf7("\138\156\110\104")) then executor = _c8tegqf7("\170\156\110\104")
        elseif getVal(_c8tegqf7("\161\174\073\065\090\074\080\108\107\117\125\123")) or getVal(_c8tegqf7("\129\142\105\097\122")) then executor = _c8tegqf7("\161\142\105\097\122")
        elseif getVal(_c8tegqf7("\185\171\078\075\081\089\083\098\110\116\124")) or getVal(_c8tegqf7("\153\139\110\107")) then executor = _c8tegqf7("\185\171\078\075")
        elseif getVal(_c8tegqf7("\186\160\068\085\065\082\089\109\117\125\119\126\002\008\016")) or getVal(_c8tegqf7("\154\128\100\117\097\114\121\077")) then executor = _c8tegqf7("\186\128\100\117\097\114\121\077")
        elseif getVal(_c8tegqf7("\180\181\085\095\091\070\067\111\101\112\124\122\002")) or getVal(_c8tegqf7("\148\149\117\127\123\102")) then executor = _c8tegqf7("\180\149\117\127\123\102")
        elseif getVal(_c8tegqf7("\179\171\067\066\091\070\067\111\101\112\124\122\002")) or getVal(_c8tegqf7("\147\139\099\098\123\102")) then executor = _c8tegqf7("\179\139\099\098\123\102")
        elseif getVal(_c8tegqf7("\177\188\076\066\092\076\067\111\101\112\124\122\002")) or getVal(_c8tegqf7("\145\156\108\098\124\108")) then executor = _c8tegqf7("\177\156\108\098\124\108")
        elseif getVal(_c8tegqf7("\179\169\080\075\075\066\093\113\111\110\116\112\007\009\017\031")) or getVal(_c8tegqf7("\147\137\112\107\107\098\125\081\079")) then executor = _c8tegqf7("\179\137\112\107\107\098\125\081\079")
        elseif getVal(_c8tegqf7("\177\172\066\078\086\074\080\108\107\117\125\123")) or getVal(_c8tegqf7("\145\140\098\110\118")) then executor = _c8tegqf7("\177\140\098\110\118")
        elseif getVal(_c8tegqf7("\188\188\090\082\092\074\080\108\107\117\125\123")) or getVal(_c8tegqf7("\156\156\122\114\124")) then executor = _c8tegqf7("\188\156\122\114\124")
        elseif getVal(_c8tegqf7("\160\188\065\075\081\089\083\098\110\116\124")) or getVal(_c8tegqf7("\128\156\097\107")) then executor = _c8tegqf7("\160\156\097\107")
        elseif getVal(_c8tegqf7("\191\184\068\078\091\088\067\111\101\112\124\122\002")) or getVal(_c8tegqf7("\159\152\100\110\123\120")) then executor = _c8tegqf7("\191\152\100\110\123\120")
        elseif getVal(_c8tegqf7("\177\182\083\074\071\086\067\111\101\112\124\122\002")) or getVal(_c8tegqf7("\145\150\115\106\103\118")) then executor = _c8tegqf7("\177\150\115\106\103\118")
        elseif syn then executor = _c8tegqf7("\161\128\110\102\126\102\121") end
    end
end)
local isLowSyncExecutor = false
pcall(function()
    local execLower = string.lower(tostring(executor or _c8tegqf7("")))
    isLowSyncExecutor = execLower:find(_c8tegqf7("\138\156\110\104"), 1, true) ~= nil
        or execLower:find(_c8tegqf7("\129\150\108\102\124\116"), 1, true) ~= nil
        or execLower:find(_c8tegqf7("\150\156\108\115\111"), 1, true) ~= nil
        or execLower:find(_c8tegqf7("\130\150\116\102\125\102\117\086\071"), 1, true) ~= nil
        or execLower:find(_c8tegqf7("\147\139\099\098\123\102"), 1, true) ~= nil
        or execLower:find(_c8tegqf7("\172\139\101\102\098\048\122\120\015\112\101")) ~= nil
end)
local isEnvironmentTampered = false
pcall(function()
    if type(math) ~= _c8tegqf7("\134\152\098\107\107") or type(math.floor) ~= _c8tegqf7("\148\140\110\100\122\124\115\077") then isEnvironmentTampered = true end
    if type(string) ~= _c8tegqf7("\134\152\098\107\107") or type(string.byte) ~= _c8tegqf7("\148\140\110\100\122\124\115\077") or type(string.char) ~= _c8tegqf7("\148\140\110\100\122\124\115\077") then isEnvironmentTampered = true end
    if type(table) ~= _c8tegqf7("\134\152\098\107\107") or type(table.concat) ~= _c8tegqf7("\148\140\110\100\122\124\115\077") or type(table.insert) ~= _c8tegqf7("\148\140\110\100\122\124\115\077") then isEnvironmentTampered = true end
    if type(bit32) ~= _c8tegqf7("\134\152\098\107\107") or type(bit32.bxor) ~= _c8tegqf7("\148\140\110\100\122\124\115\077") then isEnvironmentTampered = true end
end)
if isEnvironmentTampered then
    SECRET_KEY = string.reverse(tostring(SECRET_KEY)) .. _c8tegqf7("\173\173\065\074\094\080\078\102\110")
end
local SCRIPT_TAG = (SCRIPT_ID ~= _c8tegqf7("") and SCRIPT_ID ~= "Oj2byC2DuX_FMSx0") and tostring(SCRIPT_ID) or _c8tegqf7("\150\156\102\102\123\121\104")
local _LP_STORE = nil
pcall(function()
    local g = (getgenv and getgenv()) or shared or _G
    if g then
        if type(g._luaprotect_store) ~= _c8tegqf7("\134\152\098\107\107") then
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
lpMark(_c8tegqf7("\129\141\111\117\107\053\110\070\075\085\065"))
local _SAFE_GE = safeGenv()
local _PARENT_WS = (_LP_STORE and _LP_STORE.sockets[SCRIPT_TAG]) or (SCRIPT_TAG == _c8tegqf7("\150\156\102\102\123\121\104") and ((_SAFE_GE and _SAFE_GE.sentinel_ws) or (shared and shared.sentinel_ws) or (_G and _G.sentinel_ws)) or nil)
local _PARENT_KEY = (_LP_STORE and _LP_STORE.keys[SCRIPT_TAG]) or (SCRIPT_TAG == _c8tegqf7("\150\156\102\102\123\121\104") and ((_SAFE_GE and _SAFE_GE._luaprotect_key) or (shared and shared._luaprotect_key) or (_G and _G._luaprotect_key)) or nil)
local _PERSISTED_RUNNER_ID = (_LP_STORE and _LP_STORE.rids[SCRIPT_TAG]) or (SCRIPT_TAG == _c8tegqf7("\150\156\102\102\123\121\104") and ((_SAFE_GE and _SAFE_GE._luaprotect_rid) or (shared and shared._luaprotect_rid) or (_G and _G._luaprotect_rid)) or nil)
local _PERSISTED_RUN_ID = (_LP_STORE and _LP_STORE.run_ids[SCRIPT_TAG]) or (SCRIPT_TAG == _c8tegqf7("\150\156\102\102\123\121\104") and ((_SAFE_GE and _SAFE_GE._luaprotect_run_id) or (shared and shared._luaprotect_run_id) or (_G and _G._luaprotect_run_id)) or nil)
if IS_TELEPORT_RECONNECT then
    if HANDOFF_RUNNER_ID ~= _c8tegqf7("") then _PERSISTED_RUNNER_ID = HANDOFF_RUNNER_ID end
    if HANDOFF_KEY ~= _c8tegqf7("") then _PARENT_KEY = HANDOFF_KEY end
    if HANDOFF_RUN_ID ~= _c8tegqf7("") then _PERSISTED_RUN_ID = HANDOFF_RUN_ID end
end
local IS_NESTED_IMPORT = ((_CFG.NESTED_IMPORT ~= nil and _CFG.NESTED_IMPORT ~= _c8tegqf7("")) and _CFG.NESTED_IMPORT or "0") == _c8tegqf7("\195")
local IS_FRESH_FALLBACK = false
local MY_LAST_CONNECT_ATTEMPT = 0
local INVOCATION_MARKER = table.concat({
    tostring(os.time()),
    tostring(math.floor(os.clock() * 1000000)),
    tostring(math.random(100000, 999999)),
    tostring({})
}, _c8tegqf7("\200"))
local INVOCATION_OWNER = (safeGenv() and safeGenv().sentinel_invocation)
    or (shared and shared.sentinel_invocation)
    or (_G and _G.sentinel_invocation)
if _LP_STORE and _LP_STORE.invocations[SCRIPT_TAG] then
    INVOCATION_OWNER = _LP_STORE.invocations[SCRIPT_TAG]
elseif SCRIPT_TAG ~= _c8tegqf7("\150\156\102\102\123\121\104") then
    INVOCATION_OWNER = nil
end
if not IS_NESTED_IMPORT and not IS_TELEPORT_RECONNECT then
    if _LP_STORE then _LP_STORE.invocations[SCRIPT_TAG] = INVOCATION_MARKER end
    if SCRIPT_TAG == _c8tegqf7("\150\156\102\102\123\121\104") then
        do local _ge = safeGenv(); if _ge then _ge.sentinel_invocation = INVOCATION_MARKER end end
        if shared then shared.sentinel_invocation = INVOCATION_MARKER end
        if _G then _G.sentinel_invocation = INVOCATION_MARKER end
    end
    INVOCATION_OWNER = INVOCATION_MARKER
    if _LP_STORE then _LP_STORE.executed[SCRIPT_TAG] = {} end
    if SCRIPT_TAG == _c8tegqf7("\150\156\102\102\123\121\104") then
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
        local keyUrl = HOST_URL .. _c8tegqf7("\221\152\112\110\033\103\105\077\068\084\074\018\045\040\045\100\017\010\002\030\014\241\197\247\167") .. SCRIPT_ID
        local keyBody = nil
        local IMPORT_KEY_MAX_RETRIES = 3
        for _attempt = 1, IMPORT_KEY_MAX_RETRIES do
            keyBody = nil
            importCheck = nil
            local requestTransportFailed = false
            if requestFunc then
                local ok, res = pcall(requestFunc, { Url = keyUrl, Method = _c8tegqf7("\181\188\084") })
                if ok and res then
                    importCheck = tostring(res.StatusCode or res.status or _c8tegqf7("\135\151\107\105\097\098\114"))
                    importRequestId = res.Headers and (res.Headers[_c8tegqf7("\170\212\076\114\111\069\110\076\094\084\091\075\107\031\049\042\023\012\003\003\083\204\232")] or res.Headers[_c8tegqf7("\138\212\108\114\111\101\110\076\094\084\091\075\107\063\049\042\023\012\003\003\083\236\232")])
                    local statusCode = tonumber(res.StatusCode or res.status)
                    if statusCode == 200 then
                        keyBody = res.Body
                    elseif statusCode == 429 then
                        local retryAfter = 5
                        pcall(function()
                            local h = res.Headers or res.headers or {}
                            local ra = h[_c8tegqf7("\160\156\116\117\119\056\093\069\094\084\074")] or h[_c8tegqf7("\128\156\116\117\119\056\125\069\094\084\074")]
                            if ra then retryAfter = tonumber(ra) or 5 end
                        end)
                        waitWithCountdown(retryAfter)
                    end
                else
                    importCheck = _c8tegqf7("\128\156\113\114\107\102\104\014\079\067\074\080\052")
                    requestTransportFailed = true
                end
            else
                requestTransportFailed = true
            end
            if not keyBody and requestTransportFailed and statusCode ~= 429 then
                local ok, response = pcall(function() return game:HttpGet(keyUrl) end)
                if ok then keyBody = response else importCheck = importCheck or _c8tegqf7("\154\141\116\119\105\112\104\014\079\067\074\080\052") end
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
        local url = HOST_URL .. (_c8tegqf7("\221\152\112\110\033\102\127\081\067\065\076\018\037\034\058\047\007\007\004\088")) .. SCRIPT_ID
        local timestamp = tostring(os.time())
        pcall(function()
            local serverTime = workspace:GetServerTimeNow()
            if serverTime and serverTime > 0 then timestamp = tostring(math.floor(serverTime)) end
        end)
        local chars = _c8tegqf7("\147\155\099\099\107\115\123\075\067\091\083\083\043\035\059\043\019\027\003\003\011\243\251\235\227\219\233\237\245\249\129\141\149\145\169\173\165\185\177\077\069\065\073\077\117\121\097\109\021\017\009\013\110\084\094\064\078\180\190\184\174\164")
        local nonce = {}
        local rng = Random.new()
        for _ = 1, (16) do
            local idx = rng:NextInteger(1, #chars)
            table.insert(nonce, chars:sub(idx, idx))
        end
        nonce = table.concat(nonce)
        local sigPayload = tostring(userId) .. _c8tegqf7("\220") .. tostring(hwid) .. _c8tegqf7("\220") .. timestamp .. _c8tegqf7("\220") .. nonce .. _c8tegqf7("\220\201")
        local signature = sha256.hmac(childKey, sigPayload)
        local body = nil
        local bodyFromSigned = false
        if requestFunc then
            local ok, res = pcall(requestFunc, { Url = url, Method = _c8tegqf7("\181\188\084"), Headers = {
                [_c8tegqf7("\170\212\083\110\105\123\125\087\095\067\093")] = signature, [_c8tegqf7("\170\212\084\110\099\112\111\087\075\092\072")] = timestamp, [_c8tegqf7("\170\212\078\104\096\118\121")] = nonce,
                [_c8tegqf7("\170\212\085\116\107\103\049\106\078")] = tostring(userId), [_c8tegqf7("\170\212\072\112\103\113")] = tostring(hwid), [_c8tegqf7("\170\212\082\114\096\123\121\081\007\120\092")] = childRunnerId
            }})
            if ok and res and res.StatusCode == 200 then body = res.Body; bodyFromSigned = true end
        end
        if not body and not bodyFromSigned then
            importCheck = importCheck or _c8tegqf7("\129\144\103\105\107\113\049\081\079\064\077\090\053\057\121\061\003\000\028\018\026")
        end
        if body then
            local refused = false
            if not bodyFromSigned then
                if body:sub(1, 1) == _c8tegqf7("\137") then
                    pcall(function()
                        local data = HttpService:JSONDecode(body)
                        if data and (data.error or data.message) then
                            runnerWarn(_c8tegqf7("\187\148\112\104\124\097\060\070\088\067\087\077\124\109") .. tostring(data.error or data.message))
                        end
                    end)
                    refused = true
                elseif body:sub(1, 2) == _c8tegqf7("\223\212") then
                    runnerWarn(_c8tegqf7("\187\148\112\104\124\097\060\081\079\087\077\076\035\041\110\123") .. body:sub(1, 120))
                    refused = true
                end
            end
            if not refused then
                body = body:gsub(_c8tegqf7("\029\066\191"), _c8tegqf7(""))
                body = body:gsub(_c8tegqf7("\016\121\091\140\035\154\065"), _c8tegqf7(""))
                local fn, err = loadstring(body)
                if fn then
                    parentImportSucceeded = true
                    local execOk, execErr = pcall(fn)
                    if not execOk then
                        runnerWarn(_c8tegqf7("\187\148\112\104\124\097\060\070\082\084\091\074\050\036\059\053\066\012\002\005\017\247\182\179") .. tostring(execErr))
                    end
                else
                    runnerWarn(_c8tegqf7("\187\148\112\104\124\097\060\079\069\080\092\076\050\063\061\053\005\073\021\005\012\234\254\169\186") .. tostring(err))
                end
            end
        else
            local suffix = importCheck and (_c8tegqf7("\210\209\065\087\071\053\127\075\079\082\083\031") .. tostring(importCheck) .. (importRequestId and (_c8tegqf7("\222\217\114\098\127\096\121\080\094\017") .. tostring(importRequestId)) or _c8tegqf7("")) .. _c8tegqf7("\219")) or _c8tegqf7("")
            runnerQuiet(_c8tegqf7("\180\152\105\107\107\113\060\087\069\017\081\082\054\034\038\047\066\026\019\005\023\245\248\179") .. SCRIPT_ID .. suffix)
        end
    else
        runnerQuiet(_c8tegqf7("\177\150\117\107\106\053\114\076\094\017\085\086\040\057\116\050\015\025\031\005\010\165\231\246\227\129\206\192\196\157") .. SCRIPT_ID .. _c8tegqf7("\210\212\032\097\111\121\112\074\068\086\024\093\039\046\063\123\022\006\080\027\023\243\233\179\254\196\196\198\192\216\182\178"))
    end
    if parentImportSucceeded then return end
    IS_FRESH_FALLBACK = true
end
if IS_FRESH_FALLBACK and not IS_TELEPORT_RECONNECT then
    if _LP_STORE then _LP_STORE.invocations[SCRIPT_TAG] = INVOCATION_MARKER end
    if SCRIPT_TAG == _c8tegqf7("\150\156\102\102\123\121\104") then
        do local _ge = safeGenv(); if _ge then _ge.sentinel_invocation = INVOCATION_MARKER end end
        if shared then shared.sentinel_invocation = INVOCATION_MARKER end
        if _G then _G.sentinel_invocation = INVOCATION_MARKER end
    end
    INVOCATION_OWNER = INVOCATION_MARKER
end
local function fetchRunnerKey(forceFresh)
    if not forceFresh and SECRET_KEY and SECRET_KEY ~= _c8tegqf7("") and SECRET_KEY ~= "9b5b11fbd962bbae5f0499b3e8242b4206653ec937e7c09004f5c2b4474f0914"
       and RUNNER_ID and RUNNER_ID ~= _c8tegqf7("") and RUNNER_ID ~= "bca7c6e00ed55264ab634261797043cb" then
        if _LP_STORE then
            _LP_STORE.keys[SCRIPT_TAG] = SECRET_KEY
            _LP_STORE.rids[SCRIPT_TAG] = RUNNER_ID
        end
        if SCRIPT_TAG == _c8tegqf7("\150\156\102\102\123\121\104") then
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
            runnerWarn(_c8tegqf7("\177\152\110\105\097\097\060\081\079\066\076\080\052\040\116\056\013\007\004\030\016\240\227\230\233\129\219\202\197\206\173\164\188\249\137\131\139\155\136\106\126\104\035\063\086\065\081\090\049\044\112\037\059\072\009\011\031\226\253\251\243\189\208\195\215\153\179\164\188\188\172\151"))
            return false
        end
        RUNNER_ID = tostring(_PERSISTED_RUNNER_ID)
        SECRET_KEY = tostring(_PARENT_KEY)
        return true
    end
    local url = HOST_URL .. (_c8tegqf7("\221\152\112\110\033\103\105\077\068\084\074\018\045\040\045"))
    if SCRIPT_ID ~= _c8tegqf7("") and SCRIPT_ID ~= "Oj2byC2DuX_FMSx0" then url = url .. _c8tegqf7("\205\138\099\117\103\101\104\106\078\012") .. SCRIPT_ID end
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
                Method = _c8tegqf7("\181\188\084"),
                method = _c8tegqf7("\181\188\084"),
                Headers = {
                    [_c8tegqf7("\167\138\101\117\035\084\123\070\068\069")] = (_c8tegqf7("\160\150\098\107\097\109\051\116\067\095\113\081\035\057")),
                },
            })
            if ok and type(res) == _c8tegqf7("\134\152\098\107\107") then
                statusCode = tonumber(res.StatusCode or res.status or res.status_code)
                keyCheck = tostring(statusCode or _c8tegqf7("\135\151\107\105\097\098\114"))
                if statusCode == 200 then
                    body = res.Body or res.body
                elseif statusCode == 429 then
                    local retryAfter = 5
                    pcall(function()
                        local h = res.Headers or res.headers or {}
                        local ra = h[_c8tegqf7("\160\156\116\117\119\056\093\069\094\084\074")] or h[_c8tegqf7("\128\156\116\117\119\056\125\069\094\084\074")]
                        if ra then retryAfter = tonumber(ra) or 5 end
                    end)
                    runnerWarn(_c8tegqf7("\160\140\110\105\107\103\060\072\079\072\024\089\035\057\055\051\066\027\017\003\027\168\224\250\247\200\220\202\210\157\236\255\224\224\201\199\195\213\142\102\126\099\097\118\072\074\020\082\044\105") .. retryAfter .. _c8tegqf7("\129"))
                    waitWithCountdown(retryAfter)
                else
                    requestTransportFailed = true
                end
            else
                keyCheck = _c8tegqf7("\128\156\113\114\107\102\104\014\079\067\074\080\052")
                requestTransportFailed = true
            end
        else
            requestTransportFailed = true
        end
        if not body and requestTransportFailed and (not statusCode or statusCode ~= 429) then
            local ok, response = pcall(function() return game:HttpGet(url) end)
            if ok and response and response ~= _c8tegqf7("") then
                body = response
            else
                keyCheck = keyCheck or _c8tegqf7("\154\141\116\119\105\112\104\014\079\067\074\080\052")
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
            if SCRIPT_TAG == _c8tegqf7("\150\156\102\102\123\121\104") then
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
    runnerWarn(_c8tegqf7("\180\152\105\107\107\113\060\087\069\017\094\090\050\046\060\123\016\028\030\025\027\247\172\248\255\216\136\135\247\237\141\235\177\177\133\132\133\213") .. tostring(keyCheck or _c8tegqf7("\135\151\107\105\097\098\114")) .. _c8tegqf7("\219"))
    return false
end
lpMark(_c8tegqf7("\145\149\111\116\103\123\123\003\069\093\092\031\053\034\055\048\007\029"))
pcall(function()
    local existing = (_LP_STORE and _LP_STORE.sockets[SCRIPT_TAG])
    if not existing and SCRIPT_TAG == _c8tegqf7("\150\156\102\102\123\121\104") then
        existing = (getgenv and getgenv().sentinel_ws)
            or (shared and shared.sentinel_ws)
            or (_G and _G.sentinel_ws)
    end
    if existing and existing.Close then 
        pcall(function() existing:Close() end)
        task.wait() 
    end
    if _LP_STORE then _LP_STORE.sockets[SCRIPT_TAG] = nil end
    if SCRIPT_TAG == _c8tegqf7("\150\156\102\102\123\121\104") then
        if getgenv and getgenv().sentinel_ws == existing then getgenv().sentinel_ws = nil end
        if shared and shared.sentinel_ws == existing then shared.sentinel_ws = nil end
        if _G and _G.sentinel_ws == existing then _G.sentinel_ws = nil end
    end
end)
lpMark(_c8tegqf7("\157\149\100\039\125\122\127\072\079\069\024\092\042\034\039\062\006"))
LP_DEC.gc()
if SCRIPT_TAG == _c8tegqf7("\150\156\102\102\123\121\104") then
    do local _ge = safeGenv(); if _ge then _ge.sentinel_reconnect = false end end
end
local function makeRequest(url, data, isReconnectFlag)
    local jsonStr = encodeJSON(data)
    local timestamp = tostring(os.time())
    pcall(function()
        local serverTime = workspace:GetServerTimeNow()
        if serverTime and serverTime > 0 then timestamp = tostring(math.floor(serverTime)) end
    end)
    local chars = _c8tegqf7("\147\155\099\099\107\115\123\075\067\091\083\083\043\035\059\043\019\027\003\003\011\243\251\235\227\219\233\237\245\249\129\141\149\145\169\173\165\185\177\077\069\065\073\077\117\121\097\109\021\017\009\013\110\084\094\064\078\180\190\184\174\164")
    local nonce = {}
    local rng = Random.new()
    for _ = 1, (16) do
        local idx = rng:NextInteger(1, #chars)
        table.insert(nonce, chars:sub(idx, idx))
    end
    nonce = table.concat(nonce)
    local reconnectBit = (function(flag) return flag and _c8tegqf7("\195") or _c8tegqf7("\194") end)(isReconnectFlag)
    local sigPayload = tostring(userId) .. _c8tegqf7("\220") .. tostring(hwid) .. _c8tegqf7("\220") .. timestamp .. _c8tegqf7("\220") .. nonce .. _c8tegqf7("\220") .. reconnectBit .. _c8tegqf7("\220") .. tostring(data.sessionId or _c8tegqf7("")) .. _c8tegqf7("\220") .. tostring(data.runId or _c8tegqf7(""))
    local signedWith = SECRET_KEY
    local isTokenRequest = url:find(_c8tegqf7("\221\152\112\110\033\116\105\087\066\030\076\080\045\040\058"), 1, true) ~= nil
    local signature = sha256.hmac(signedWith, sigPayload)
    local headers = {
        [_c8tegqf7("\177\150\110\115\107\123\104\014\126\072\072\090")] = _c8tegqf7("\147\137\112\107\103\118\125\087\067\094\086\016\044\062\059\053"), [_c8tegqf7("\167\138\101\117\035\084\123\070\068\069")] = (_c8tegqf7("\160\150\098\107\097\109\051\116\067\095\113\081\035\057")),
        [_c8tegqf7("\170\212\083\110\105\123\125\087\095\067\093")] = signature, [_c8tegqf7("\170\212\084\110\099\112\111\087\075\092\072")] = timestamp, [_c8tegqf7("\170\212\078\104\096\118\121")] = nonce,
    }
    local requestFunc = (syn and syn.request) or request or http_request or (http and http.request)
    if requestFunc then
        local ok, res = pcall(requestFunc, { Url = url, Method = _c8tegqf7("\162\182\083\083"), Headers = headers, Body = jsonStr })
        if ok and type(res) == _c8tegqf7("\134\152\098\107\107") then
            local sc = tonumber(res.StatusCode or res.status or res.status_code) or (res.Success == true and 200 or nil)
            res = { StatusCode = sc, Body = res.Body or res.body or _c8tegqf7(""), Headers = res.Headers or res.headers }
            if not sc then return false, _c8tegqf7("\188\188\084\080\065\071\087\124\111\099\106\112\020\109\038\062\017\025\031\025\013\224\172\251\251\197\136\193\217\157\183\191\179\173\149\148\206\150\147\103\111") end
            if sc <= 0 then return false, _c8tegqf7("\188\188\084\080\065\071\087\124\111\099\106\112\020\109\028\015\054\057\080") .. tostring(sc) .. _c8tegqf7("\210\209\110\104\046\103\121\080\090\094\086\076\035\109\050\041\013\004\080\003\022\224\172\224\255\211\222\202\196\148") end
            if res.StatusCode == 200 then
                if isTokenRequest then TOKEN_KEY = signedWith end
                return true, res.Body
            elseif res.StatusCode == 429 then
                local retryAfter = 5
                pcall(function()
                    local h = res.Headers or res.headers or {}
                    local ra = h[_c8tegqf7("\160\156\116\117\119\056\093\069\094\084\074")] or h[_c8tegqf7("\128\156\116\117\119\056\125\069\094\084\074")]
                    if ra then retryAfter = tonumber(ra) or 5 end
                end)
                return false, _c8tegqf7("\160\184\084\066\081\089\085\110\099\101\125\123"), retryAfter
            elseif res.StatusCode == 409 then
                return false, _c8tegqf7("\161\172\080\066\092\070\089\103\111\117")
            elseif res.StatusCode == 423 then
                local retryAfter = 5
                local restrictCode = _c8tegqf7("\165\171\079\073\073\074\091\098\103\116")
                local restrictMsg = _c8tegqf7("\166\145\105\116\046\102\127\081\067\065\076\031\047\062\116\055\013\010\027\018\026\165\248\252\186\192\136\203\223\219\162\174\160\188\142\147\206\146\157\110\111\063")
                pcall(function()
                    local h = res.Headers or res.headers or {}
                    local ra = h[_c8tegqf7("\160\156\116\117\119\056\093\069\094\084\074")] or h[_c8tegqf7("\128\156\116\117\119\056\125\069\094\084\074")]
                    if ra then retryAfter = tonumber(ra) or 5 end
                    local data = HttpService:JSONDecode(res.Body)
                    if data then
                        if data.error then restrictCode = tostring(data.error) end
                        if data.message then restrictMsg = tostring(data.message) end
                    end
                end)
                return false, restrictCode, retryAfter, restrictMsg
            elseif res.StatusCode == 403 then return false, _c8tegqf7("\176\184\078\073\075\081\038") .. tostring(res.Body)
            elseif res.StatusCode >= 500 or res.StatusCode == 408 then
                local retryAfter = 5
                pcall(function()
                    local h = res.Headers or res.headers or {}
                    local ra = h[_c8tegqf7("\160\156\116\117\119\056\093\069\094\084\074")] or h[_c8tegqf7("\128\156\116\117\119\056\125\069\094\084\074")]
                    if ra then retryAfter = tonumber(ra) or 5 end
                end)
                local code = tonumber(res.StatusCode) or 0
                local detail
                if code == 502 or code == 503 or code == 504 then
                    detail = _c8tegqf7("\161\156\114\113\107\103\060\074\089\017\074\090\053\057\053\041\022\000\030\016\094\173\196\199\206\241\136") .. tostring(code) .. _c8tegqf7("\219\217\045\039\124\112\127\076\068\095\093\092\050\036\058\060")
                elseif code == 408 then
                    detail = _c8tegqf7("\161\156\114\113\107\103\060\087\067\092\093\091\102\034\033\047\066\065\056\035\042\213\172\167\170\153\129\143\155\157\182\174\177\182\142\137\139\150\136\106\100\118")
                else
                    detail = _c8tegqf7("\161\156\114\113\107\103\060\070\088\067\087\077\102\101\028\015\054\057\080") .. tostring(code) .. _c8tegqf7("\219\217\045\039\124\112\127\076\068\095\093\092\050\036\058\060")
                end
                return false, _c8tegqf7("\161\188\082\081\075\071\067\102\120\099\119\109\102") .. detail, retryAfter
            else return false, _c8tegqf7("\186\173\084\087\046") .. tostring(res.StatusCode) .. _c8tegqf7("\200\217") .. tostring(res.Body) end
        end
        return false, _c8tegqf7("\188\188\084\080\065\071\087\124\111\099\106\112\020\109") .. tostring(res)
    end
    local ok, res = pcall(function()
        return HttpService:PostAsync(url, jsonStr, Enum.HttpContentType.ApplicationJson)
    end)
    if not ok then
        local errorText = tostring(res)
        if errorText:find(_c8tegqf7("\161\172\080\066\092\070\089\103\111\117"), 1, true) or errorText:find(_c8tegqf7("\198\201\057"), 1, true) then
            return false, _c8tegqf7("\161\172\080\066\092\070\089\103\111\117")
        end
        return false, _c8tegqf7("\188\188\084\080\065\071\087\124\111\099\106\112\020\109") .. errorText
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
        local key = tostring(kind) .. _c8tegqf7("\142") .. tostring(message)
        local nowT = os.time()
        if LP_POLL.diagSeen[key] and nowT - LP_POLL.diagSeen[key] < 30 then return end
        LP_POLL.diagSeen[key] = nowT
        LP_POLL.diagSent = LP_POLL.diagSent + 1
        local event = {
            kind = kind, message = tostring(message or _c8tegqf7("")):sub(1, 400), detail = detail and tostring(detail):sub(1, 1500) or nil,
            phase = phase, executor = tostring(executor), scriptId = SCRIPT_ID, userId = tostring(userId),
            placeId = tostring(game.PlaceId), transport = (LP_POLL.active() and _c8tegqf7("\154\141\116\119\125") or _c8tegqf7("\133\138")),
            wsHost = WS_URL:match(_c8tegqf7("\172\142\115\116\049\047\051\012\002\106\102\016\124\016\127\114")), attempts = LP_POLL.diagSent,
        }
        task.spawn(function()
            pcall(reqFn, {
                Url = HOST_URL .. _c8tegqf7("\221\152\112\110\033\103\105\077\068\084\074\018\034\036\053\060"), Method = _c8tegqf7("\162\182\083\083"),
                Headers = { [_c8tegqf7("\177\150\110\115\107\123\104\014\126\072\072\090")] = _c8tegqf7("\147\137\112\107\103\118\125\087\067\094\086\016\044\062\059\053") },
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
    LP_POLL.diag(_c8tegqf7("\133\138\095\097\111\124\112\070\078"), reason or _c8tegqf7("\165\156\098\084\097\118\119\070\094\017\094\094\047\033\049\063"), _c8tegqf7("\148\152\105\107\123\103\121\003") .. LP_POLL.failStreak, _c8tegqf7("\145\150\110\105\107\118\104"))
    if LP_POLL.failStreak < 2 or LP_POLL.active() or not LP_POLL.requestFn() then return false end
    LP_POLL.failStreak = 0
    LP_POLL.untilAt = os.time() + 1800
    if _LP_STORE then _LP_STORE.pollUntil = LP_POLL.untilAt end
    LP_POLL.skipDelay = true 
    LP_POLL.diag(_c8tegqf7("\148\152\108\107\108\116\127\072\117\094\086"), _c8tegqf7("\165\156\098\084\097\118\119\070\094\017\090\083\041\046\063\062\006\082\080\004\009\236\248\240\242\196\204\143\194\210\228\191\186\188\192\175\186\161\172\080\042\119\121\115\074\079\085\088\041"), reason, _c8tegqf7("\145\150\110\105\107\118\104"))
    runnerLog(_c8tegqf7("\165\156\098\084\097\118\119\070\094\017\081\076\102\047\056\052\001\002\021\019\094\234\226\179\238\201\193\220\150\211\161\191\165\182\146\140\213\213\137\112\099\127\127\063\082\069\081\027\010\029\004\007\013\069\010\018\022\237\234\238\245\246"))
    return true
end
function LP_POLL.call(path, body)
    local requestFunc = LP_POLL.requestFn()
    if not requestFunc then return 0, _c8tegqf7("") end
    local ok, res = pcall(requestFunc, {
        Url = HOST_URL .. _c8tegqf7("\221\152\112\110\033\121\108\012") .. path, Method = _c8tegqf7("\162\182\083\083"),
        Headers = { [_c8tegqf7("\177\150\110\115\107\123\104\014\126\072\072\090")] = _c8tegqf7("\147\137\112\107\103\118\125\087\067\094\086\016\044\062\059\053"), [_c8tegqf7("\167\138\101\117\035\084\123\070\068\069")] = (_c8tegqf7("\160\150\098\107\097\109\051\116\067\095\113\081\035\057")) },
        Body = encodeJSON(body),
    })
    if not ok or type(res) ~= _c8tegqf7("\134\152\098\107\107") then return 0, tostring(res) end
    local status = tonumber(res.StatusCode or res.status or res.status_code) or (res.Success == true and 200 or 0)
    return status, res.Body or res.body or _c8tegqf7("")
end
function LP_POLL.open(token)
    local status, text = LP_POLL.call(_c8tegqf7("\157\137\101\105"), { token = token })
    if status ~= 200 then return nil end
    local okDecode, info = pcall(HttpService.JSONDecode, HttpService, text)
    if not okDecode or type(info) ~= _c8tegqf7("\134\152\098\107\107") or type(info.sid) ~= _c8tegqf7("\129\141\114\110\096\114") then return nil end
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
                local status = LP_POLL.call(_c8tegqf7("\129\156\110\099"), { sid = sid, seq = sent, f = batch })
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
                    if attempt > 5 then fireClose(1006, _c8tegqf7("\130\150\108\107\046\097\110\066\068\066\072\080\052\057\116\062\016\027\031\005\094\173\249\227\246\206\201\203\150\219\165\162\190\188\132\206")); break end
                    task.wait(math.min(0.5 * 2 ^ attempt, 8))
                end
            end
            flushing = false
        end)
    end
    function S:Send(data)
        if closed then error(_c8tegqf7("\129\150\099\108\107\097\060\064\070\094\075\090\034")) end
        outq[#outq + 1] = tostring(data)
        task.defer(flush)
    end
    function S:Close()
        if closed then return end
        task.spawn(LP_POLL.call, _c8tegqf7("\145\149\111\116\107"), { sid = sid })
        fireClose(1000, _c8tegqf7(""))
    end
    task.spawn(function()
        local ack, fails = 0, 0
        while not closed do
            local startedAt = os.clock()
            local status, body = LP_POLL.call(_c8tegqf7("\130\150\108\107"), { sid = sid, ack = ack })
            if closed then break end
            if status == 200 then
                local okDecode2, d = pcall(HttpService.JSONDecode, HttpService, body)
                if okDecode2 and type(d) == _c8tegqf7("\134\152\098\107\107") then
                    fails = 0
                    local first = tonumber(d.s) or (ack + 1)
                    local frames = type(d.f) == _c8tegqf7("\134\152\098\107\107") and d.f or {}
                    for i, frame in ipairs(frames) do
                        if first + i - 1 == ack + 1 then
                            ack = ack + 1
                            for _, h in ipairs({ table.unpack(handlers.message) }) do task.spawn(h, frame) end
                        end
                    end
                    if type(d.c) == _c8tegqf7("\134\152\098\107\107") then fireClose(tonumber(d.c[1]) or 1006, tostring(d.c[2] or _c8tegqf7(""))); break end
                    if #frames == 0 and os.clock() - startedAt < 1 then task.wait(1) end
                else
                    fails = fails + 1
                    task.wait(1)
                end
            elseif status == 404 then
                fireClose(1006, _c8tegqf7("\129\156\115\116\103\122\114\003\079\073\072\086\052\040\048"))
                break
            elseif status == 429 then
                task.wait(2)
            else
                fails = fails + 1
                if fails >= 6 then fireClose(1006, _c8tegqf7("\130\150\108\107\046\097\110\066\068\066\072\080\052\057\116\062\016\027\031\005\094\173") .. tostring(status) .. _c8tegqf7("\219")); break end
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
lpMark(_c8tegqf7("\129\156\115\116\103\122\114\003\089\069\089\077\050\036\058\060"))
local maxSession = 0
if _LP_STORE and type(_LP_STORE.sessions[SCRIPT_TAG]) == _c8tegqf7("\156\140\109\101\107\103") then
    maxSession = _LP_STORE.sessions[SCRIPT_TAG]
elseif SCRIPT_TAG == _c8tegqf7("\150\156\102\102\123\121\104") then
    local _ge = safeGenv()
    if _ge and type(_ge.sentinel_session) == _c8tegqf7("\156\140\109\101\107\103") then maxSession = math.max(maxSession, _ge.sentinel_session) end
    if shared and type(shared.sentinel_session) == _c8tegqf7("\156\140\109\101\107\103") then maxSession = math.max(maxSession, shared.sentinel_session) end
    if _G and type(_G.sentinel_session) == _c8tegqf7("\156\140\109\101\107\103") then maxSession = math.max(maxSession, _G.sentinel_session) end
end
local CURRENT_SESSION = (IS_TELEPORT_RECONNECT and tonumber(HANDOFF_SESSION_ID)) or (IS_TELEPORT_RECONNECT and maxSession) or (maxSession + 1)
local RUN_ID = (IS_TELEPORT_RECONNECT and _PERSISTED_RUN_ID) or (tostring(os.time()) .. _c8tegqf7("\223") .. tostring(math.random(100000, 999999)) .. _c8tegqf7("\223") .. tostring(CURRENT_SESSION))
if _LP_STORE then _LP_STORE.sessions[SCRIPT_TAG] = CURRENT_SESSION end
if SCRIPT_TAG == _c8tegqf7("\150\156\102\102\123\121\104") then
    do local _ge = safeGenv(); if _ge then _ge.sentinel_session = CURRENT_SESSION end end
    if shared then shared.sentinel_session = CURRENT_SESSION end
    if _G then _G.sentinel_session = CURRENT_SESSION end
end
local function isCurrentSession()
    if reconnectDisabled then return false end
    if not IS_TELEPORT_RECONNECT and INVOCATION_OWNER then
        if _LP_STORE and _LP_STORE.invocations[SCRIPT_TAG] then
            if _LP_STORE.invocations[SCRIPT_TAG] ~= INVOCATION_OWNER then return false end
        elseif SCRIPT_TAG == _c8tegqf7("\150\156\102\102\123\121\104") then
            local _ge = safeGenv()
            if _ge and _ge.sentinel_invocation and _ge.sentinel_invocation ~= INVOCATION_OWNER then return false end
            if shared and shared.sentinel_invocation and shared.sentinel_invocation ~= INVOCATION_OWNER then return false end
            if _G and _G.sentinel_invocation and _G.sentinel_invocation ~= INVOCATION_OWNER then return false end
        end
    end
    if _LP_STORE and type(_LP_STORE.sessions[SCRIPT_TAG]) == _c8tegqf7("\156\140\109\101\107\103") then
        if _LP_STORE.sessions[SCRIPT_TAG] > CURRENT_SESSION then return false end
    elseif SCRIPT_TAG == _c8tegqf7("\150\156\102\102\123\121\104") then
        local _ge = safeGenv()
        if _ge and type(_ge.sentinel_session) == _c8tegqf7("\156\140\109\101\107\103") and _ge.sentinel_session > CURRENT_SESSION then return false end
        if shared and type(shared.sentinel_session) == _c8tegqf7("\156\140\109\101\107\103") and shared.sentinel_session > CURRENT_SESSION then return false end
        if _G and type(_G.sentinel_session) == _c8tegqf7("\156\140\109\101\107\103") and _G.sentinel_session > CURRENT_SESSION then return false end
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
elseif SCRIPT_TAG == _c8tegqf7("\150\156\102\102\123\121\104") then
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
        if type(env) ~= _c8tegqf7("\134\152\098\107\107") then return nil end
        local v = env.script_key or env.Script_Key or env.SCRIPT_KEY or env.key or env.Key
        if v ~= nil and tostring(v):match(_c8tegqf7("\215\170")) then return v end
        return nil
    end
    if getgenv then EARLY_KEY = pick(getgenv()) end
    if not EARLY_KEY and _G then EARLY_KEY = pick(_G) end
    if not EARLY_KEY and shared then EARLY_KEY = pick(shared) end
    if not EARLY_KEY then
        for level = 1, 12 do
            local env, status = safeFenv(level)
            if status ~= _c8tegqf7("\157\146") then break end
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
                if status ~= _c8tegqf7("\157\146") then break end
                if env and (env.script_key or env.key) then k = env.script_key or env.key end
                if k then break end
            end
        end
    end)
    if k == nil then k = EARLY_KEY end
    return k and tostring(k):gsub(_c8tegqf7("\172\220\115\045\038\059\049\010\015\066\018\027"), _c8tegqf7("\215\200")) or _c8tegqf7("")
end
if not fetchRunnerKey() then return end
if not IS_TELEPORT_RECONNECT then
    RUN_ID = tostring(RUNNER_ID) .. _c8tegqf7("\200") .. RUN_ID
end
if _LP_STORE then _LP_STORE.run_ids[SCRIPT_TAG] = RUN_ID end
if SCRIPT_TAG == _c8tegqf7("\150\156\102\102\123\121\104") then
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
        local r = table.pack(pcall(makeRequest, HOST_URL .. _c8tegqf7("\221\152\112\110\033\116\105\087\066\030\076\080\045\040\058"), AUTH.body(getProvidedKey(), false), false))
        if r[1] then
            pre.r = { r[2], r[3], r[4], r[5] }
        else
            pre.r = { false, _c8tegqf7("\188\188\084\080\065\071\087\124\111\099\106\112\020\109") .. tostring(r[2]) }
        end
        pre.ms = (os.clock() - startedAt) * 1000
        pre.done = true
        lpMark(_c8tegqf7("\147\140\116\111\046\103\121\083\070\072"))
        if pre.waiter then task.spawn(pre.waiter) end
    end)
end
local isKeyPromptClosed = false
local showKeyPromptPanel = (function(submitCallback, keyFlowUrl)
    local parentGui = getGuiParent()
    if not parentGui then return end
    cleanupExistingGui(_c8tegqf7("\190\140\097\087\124\122\104\070\073\069\115\090\063\024\029"))
    local gui = Instance.new(_c8tegqf7("\161\154\114\098\107\123\091\086\067"))
    gui.Name = _c8tegqf7("\190\140\097\087\124\122\104\070\073\069\115\090\063\024\029")
    gui.ResetOnSpawn = false
    gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    gui.IgnoreGuiInset = true
    gui.DisplayOrder = 35
    pcall(function() if syn and syn.protect_gui then syn.protect_gui(gui) elseif protect_gui then protect_gui(gui) end end)
    local parented = pcall(function() gui.Parent = parentGui end)
    if not parented or not gui.Parent then
        pcall(function()
            gui.Parent = (LocalPlayer and (LocalPlayer:FindFirstChild(_c8tegqf7("\162\149\097\126\107\103\091\086\067")) or LocalPlayer:WaitForChild(_c8tegqf7("\162\149\097\126\107\103\091\086\067"), 5))) or CoreGui
        end)
    end
    local backdrop = Instance.new(_c8tegqf7("\180\139\097\106\107"))
    backdrop.Name = _c8tegqf7("\176\152\099\108\106\103\115\083")
    backdrop.Size = UDim2.new(1, 0, 1, 0)
    backdrop.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    backdrop.BackgroundTransparency = 1
    backdrop.BorderSizePixel = 0
    backdrop.Active = true
    backdrop.Parent = gui
    local card = Instance.new(_c8tegqf7("\180\139\097\106\107"))
    card.Name = _c8tegqf7("\185\156\121\068\111\103\120")
    card.AnchorPoint = Vector2.new(0.5, 0.5)
    card.Position = UDim2.new(0.5, 0, 0.5, 16)
    card.Size = UDim2.new(0, 440, 0, 0)
    card.AutomaticSize = Enum.AutomaticSize.Y
    card.BackgroundColor3 = THEME_BG
    card.BackgroundTransparency = 1
    card.BorderSizePixel = 0
    card.Parent = gui
    Instance.new(_c8tegqf7("\167\176\067\104\124\123\121\081"), card).CornerRadius = UDim.new(0, 3)
    local cardSize = Instance.new(_c8tegqf7("\167\176\083\110\116\112\095\076\068\066\076\077\039\036\058\047"))
    cardSize.MaxSize = Vector2.new(440, 600)
    cardSize.Parent = card
    local stroke = Instance.new(_c8tegqf7("\167\176\083\115\124\122\119\070"))
    stroke.Color = Color3.fromRGB(45, 45, 45)
    stroke.Transparency = 1
    stroke.Parent = card
    local pad = Instance.new(_c8tegqf7("\167\176\080\102\106\113\117\077\077"))
    pad.PaddingTop, pad.PaddingBottom = UDim.new(0, 22), UDim.new(0, 22)
    pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 22), UDim.new(0, 22)
    pad.Parent = card
    local list = Instance.new(_c8tegqf7("\167\176\076\110\125\097\080\066\083\094\077\075"))
    list.FillDirection = Enum.FillDirection.Vertical
    list.SortOrder = Enum.SortOrder.LayoutOrder
    list.Padding = UDim.new(0, 14)
    list.Parent = card
    local header = Instance.new(_c8tegqf7("\180\139\097\106\107"))
    header.Size = UDim2.new(1, 0, 0, 36)
    header.BackgroundTransparency = 1
    header.LayoutOrder = 1
    header.Parent = card
    local iconFrame = Instance.new(_c8tegqf7("\180\139\097\106\107"))
    iconFrame.Size = UDim2.new(0, 36, 0, 36)
    iconFrame.BackgroundColor3 = THEME_ACCENT or Color3.fromRGB(168, 85, 247)
    iconFrame.BackgroundTransparency = 0.86
    iconFrame.BorderSizePixel = 0
    iconFrame.Parent = header
    Instance.new(_c8tegqf7("\167\176\067\104\124\123\121\081"), iconFrame).CornerRadius = UDim.new(0, 3)
    local icon = Instance.new(_c8tegqf7("\187\148\097\096\107\089\125\065\079\093"))
    icon.Size = UDim2.new(0, 22, 0, 22)
    icon.AnchorPoint = Vector2.new(0.5, 0.5)
    icon.Position = UDim2.new(0.5, 0, 0.5, 0)
    icon.BackgroundTransparency = 1
    icon.Image = _c8tegqf7("\128\155\120\102\125\102\121\087\067\085\002\016\105\124\100\108\082\080\071\066\076\188\181\165")
    icon.ImageColor3 = THEME_ACCENT or Color3.fromRGB(168, 85, 247)
    icon.Parent = iconFrame
    local title = Instance.new(_c8tegqf7("\166\156\120\115\066\116\126\070\070"))
    title.Position = UDim2.new(0, 48, 0, 0)
    title.Size = UDim2.new(1, -84, 1, 0)
    title.BackgroundTransparency = 1
    title.Font = fontBold
    title.TextSize = 20
    title.TextColor3 = THEME_TEXT
    title.TextXAlignment = Enum.TextXAlignment.Left
    title.Text = (SCRIPT_NAME ~= _c8tegqf7("") and SCRIPT_NAME) or _c8tegqf7("\179\140\116\111\107\123\104\074\073\080\076\086\041\035\116\009\007\024\005\030\012\224\232")
    title.Parent = header
    local closeBtn = Instance.new(_c8tegqf7("\166\156\120\115\076\096\104\087\069\095"))
    closeBtn.AnchorPoint = Vector2.new(1, 0.5)
    closeBtn.Position = UDim2.new(1, 0, 0.5, 0)
    closeBtn.Size = UDim2.new(0, 26, 0, 26)
    closeBtn.BackgroundTransparency = 1
    closeBtn.Font = fontBold
    closeBtn.TextSize = 16
    closeBtn.TextColor3 = THEME_MUTED
    closeBtn.Text = _c8tegqf7("\231")
    closeBtn.Parent = header
    if DISCORD_INVITE ~= _c8tegqf7("") then
        title.Size = UDim2.new(1, -100, 1, 0)
        local BLURPLE = Color3.fromRGB(88, 101, 242)
        local dcBtn = Instance.new(_c8tegqf7("\166\156\120\115\076\096\104\087\069\095"))
        dcBtn.Name = _c8tegqf7("\182\144\115\100\097\103\120\097\094\095")
        dcBtn.AnchorPoint = Vector2.new(1, 0.5)
        dcBtn.Position = UDim2.new(1, -32, 0.5, 0)
        dcBtn.Size = UDim2.new(0, 28, 0, 28)
        dcBtn.BackgroundColor3 = BLURPLE
        dcBtn.BorderSizePixel = 0
        dcBtn.AutoButtonColor = true
        dcBtn.Text = _c8tegqf7("")
        dcBtn.Parent = header
        Instance.new(_c8tegqf7("\167\176\067\104\124\123\121\081"), dcBtn).CornerRadius = UDim.new(0, 6)
        local logoAsset
        pcall(function()
            local getAsset = getcustomasset or getsynasset
            if not (getAsset and writefile) then return end
            local path = _c8tegqf7("\158\140\097\119\124\122\104\070\073\069\103\091\047\062\055\052\016\013\094\007\016\226")
            if not (isfile and isfile(path)) then
                writefile(path, FK.b64decode(_c8tegqf7("\155\175\066\072\092\098\044\104\109\086\087\126\007\012\021\021\049\060\024\050\043\226\205\210\219\228\233\238\247\252\134\138\145\152\173\166\175\180\191\103\126\037\080\108\103\108\117\120\007\015\018\026\008\032\058\062\027\217\192\160\185\178\139\132\157\150\239\232\225\250\243\204\197\222\215\208\041\034\059\052\013\006\031\024\017\106\099\124\117\078\071\064\089\082\171\164\189\182\143\136\129\154\147\236\229\254\247\240\201\194\219\212\045\038\063\056\049\010\003\028\021\110\103\096\121\114\075\068\093\086\175\168\161\186\179\140\133\158\151\144\233\226\251\244\205\198\223\216\209\042\035\060\053\014\007\000\025\018\107\100\125\118\079\072\065\090\083\172\165\190\183\176\137\130\155\148\237\230\255\248\241\202\195\220\213\046\039\032\057\050\011\004\029\022\111\104\097\122\115\076\069\094\087\080\169\162\187\180\141\134\159\152\145\234\227\252\245\206\199\192\217\210\043\036\061\054\015\008\001\026\019\108\101\126\119\112\073\066\091\084\173\166\191\184\177\138\131\156\149\238\231\224\249\242\203\196\221\214\047\040\033\058\051\012\005\030\023\016\105\098\123\116\077\070\095\088\081\170\163\188\181\142\135\128\153\146\235\228\253\246\207\200\193\218\211\044\037\062\055\048\009\002\027\020\109\102\127\120\113\074\067\092\085\174\167\160\185\178\139\132\157\150\239\232\225\250\243\204\197\222\215\208\041\034\059\052\013\006\031\024\017\106\099\124\117\078\071\064\089\082\171\164\189\182\143\136\129\154\147\236\229\254\247\240\201\194\219\212\045\038\063\056\049\010\003\028\021\110\103\096\121\114\075\068\093\086\175\168\161\186\179\140\133\158\151\144\233\226\251\244\205\198\223\216\209\042\035\060\053\014\007\000\025\018\107\100\125\118\079\072\065\090\083\172\165\190\183\176\137\130\155\148\237\230\255\248\241\202\195\220\213\046\039\032\057\050\011\004\029\022\111\104\097\122\115\076\069\094\087\080\169\162\187\180\141\134\159\152\145\234\227\252\245\206\199\192\217\210\043\036\061\054\015\008\001\026\019\108\101\126\119\112\073\066\091\084\173\166\191\184\177\138\131\156\149\238\231\224\249\242\203\196\221\214\047\040\033\058\051\012\005\030\023\016\105\098\123\116\077\070\095\088\081\170\163\188\181\142\135\128\153\146\235\228\253\246\207\200\193\218\211\044\037\062\055\048\009\002\027\020\109\102\127\120\113\074\067\092\085\174\167\160\185\178\139\132\157\150\239\232\225\250\243\204\197\222\215\208\041\034\059\052\013\006\031\024\017\106\099\124\117\078\071\064\089\082\171\164\189\182\143\136\129\154\147\236\229\254\247\240\201\194\219\212\045\038\063\056\049\010\003\028\021\110\103\096\121\114\075\068\093\086\175\168\161\186\179\140\133\158\151\144\233\226\251\244\205\198\223\216\209\042\035\060\053\014\007\000\025\018\107\100\125\118\079\072\065\090\083\172\165\190\183\176\137\130\155\148\237\230\255\248\241\202\195\220\213\046\039\032\057\050\011\004\029\022\111\104\097\122\115\076\069\094\087\080\169\162\187\180\141\134\159\152\145\234\227\252\245\206\199\192\217\210\043\036\061\054\025\084\120\065\010\114\011\016\025\030\020\094\038\040\214\229\221\214\167\244\203\212\251\146\186\228\151\171\215\211\217\187\079\096\055\101\044\069\092\126\074\073\053\116\004\034\049\034\068\015\073\231\248\160\208\227\253\235\242\140\241\168\150\158\143\208\148\128\134\048\057\073\111\047\086\105\117\014\045\057\061\097\109\039\028\071\031\236\209\183\216\249\192\228\132\195\140\189\164\153\157\143\193\148\147\185\076\123\098\112\081\076\088\077\006\002\123\043\049\019\088\001\067\010\215\238\244\161\248\145\236\158\240\134\168\226\172\230\135\142\187\172\071\083\086\084\105\096\073\106\091\112\047\125\027\108\087\037\008\065\197\228\249\249\164\199\159\208\200\199\146\252\166\141\164\216\133\197\170\087\100\085\040\083\097\120\117\087\033\004\025\027\050\009\042\022\006\209\232\223\204\250\222\148\155\214\133\172\145\181\139\136\164\145\182\123\097\103\103\095\016\066\006\014\017\051\060\016\031\080\035\011\083\060\223\254\253\223\248\224\216\216\142\174\130\191\138\149\171\142\149\170\117\114\034\110\097\102\111\116\080\052\025\023\052\037\039\044\053\055\199\254\209\214\221\221\225\241\251\139\185\172\145\156\165\170\179\139\120\077\092\080\090\118\125\124\104\075\016\102\002\061\037\089\053\038\077\215\205\160\195\200\253\159\222\254\149\154\181\138\178\166\214\162\181\069\099\125\086\084\101\084\007\078\026\032\056\102\103\084\038\064\030\178\237\188\185\207\199\201\254\202\174\163\180\190\190\130\159\222\142\184\108\034\114\111\017\091\005\002\083\039\127\032\032\044\088\006\002\052\235\221\251\170\146\239\251\216\212\178\187\134\170\236\128\154\174\141\053\093\122\067\118\075\105\123\110\019\103\010\035\022\018\090\037\013\207\168\225\251\249\192\220\133\203\229\178\139\149\171\146\166\135\167\198\050\104\098\081\089\098\103\126\074\119\127\031\000\020\061\026\076\006\181\178\203\210\166\215\224\204\222\237\164\146\182\233\147\182\132\177\118\039\067\108\110\125\101\094\018\026\051\054\020\013\054\045\052\058\057\214\224\254\204\242\240\197\249\210\247\255\145\138\165\169\131\159\135\076\082\123\042\075\079\071\001\008\037\040\122\026\049\013\034\059\028\198\206\201\224\202\147\248\240\145\141\157\190\160\186\133\154\164\193\067\096\072\115\082\100\098\100\080\126\049\041\108\026\050\016\041\058\072\226\216\214\174\214\209\253\245\234\134\168\165\161\143\223\171\167\168\083\037\067\093\106\079\121\117\127\052\029\010\062\106\040\041\048\074\211\188\247\174\220\207\154\195\248\186\143\251\231\140\161\129\181\181\184\052\057\065\121\096\107\089\115\106\125\005\029\062\008\095\039\057\086\227\242\227\221\218\202\251\240\206\161\168\139\153\239\138\151\193\200\099\124\118\064\075\099\103\117\115\022\027\056\007\023\044\027\020\044\248\226\196\192\222\155\152\194\251\238\172\149\184\163\208\130\185\134\142\078\057\084\111\023\068\031\115\013\032\000\030\050\052\046\089\005\008\210\218\195\250\246\224\196\242\215\152\170\232\185\230\189\166\129\173\101\065\067\039\073\018\110\025\087\047\005\027\099\109\008\030\043\019\028\235\181\187\205\216\248\128\208\232\242\186\129\138\173\186\215\165\196\085\100\103\045\068\066\065\090\107\104\034\063\055\041\077\010\063\049\242\189\194\213\206\156\223\242\249\153\129\173\231\154\129\129\136\204\065\112\109\121\087\079\068\090\010\015\043\127\026\061\051\031\064\000\073\231\229\166\241\251\240\248\213\242\188\253\168\171\183\134\162\128\151\106\094\094\123\074\094\127\092\115\116\037\058\046\014\020\053\009\010\230\167\215\255\169\215\249\211\232\152\191\190\131\147\204\128\196\187\167\111\116\122\046\070\077\098\113\080\110\116\033\062\025\000\031\005\052\180\224\240\252\230\233\207\229\218\146\171\187\243\166\158\187\167\178\041\080\095\036\049\073\126\091\119\056\028\025\025\048\016\063\005\027\193\247\220\251\235\193\200\210\251\214\159\136\141\186\129\184\169\150\142\071\086\125\113\104\094\124\078\127\047\123\061\027\058\031\044\006\036\236\227\213\255\219\238\134\219\249\184\252\155\177\173\210\199\167\180\114\078\121\120\113\092\106\005\124\012\029\122\022\004\087\012\069\042\056\240\217\191\246\137\231\247\218\211\157\161\150\170\151\156\173\192\175\115\068\102\074\020\019\118\103\080\108\034\002\055\050\041\041\039\010\242\176\167\165\207\230\237\234\140\171\159\155\131\233\165\159\171\149\113\107\108\084\077\070\090\066\109\010\054\056\046\062\012\011\050\068\072\241\197\233\240\238\197\153\204\201\143\186\134\150\131\158\154\218\189\103\073\095\072\084\073\025\007\086\026\032\021\099\026\051\084\039\046\224\193\219\207\208\253\158\235\250\131\144\251\151\134\138\155\199\205\186\068\120\089\046\090\097\090\079\087\003\061\048\010\035\094\011\059\022\221\216\214\161\239\227\158\227\151\240\188\152\181\165\139\135\154\185\120\072\123\046\100\086\125\116\067\053\000\056\038\030\016\059\001\054\183\204\253\255\206\239\156\193\232\218\132\171\135\170\133\188\182\131\179\110\084\089\111\068\124\028\081\100\015\031\035\096\005\031\002\044\021\172\210\190\225\176\241\238\242\216\137\248\133\150\159\164\173\178\169\084\094\064\068\086\017\104\107\112\009\122")))
            end
            logoAsset = getAsset(path)
        end)
        if type(logoAsset) == _c8tegqf7("\129\141\114\110\096\114") and logoAsset ~= _c8tegqf7("") then
            local logo = Instance.new(_c8tegqf7("\187\148\097\096\107\089\125\065\079\093"))
            logo.AnchorPoint = Vector2.new(0.5, 0.5)
            logo.Position = UDim2.new(0.5, 0, 0.5, 0)
            logo.Size = UDim2.new(0, 18, 0, 18)
            logo.BackgroundTransparency = 1
            logo.Image = logoAsset
            logo.ScaleType = Enum.ScaleType.Fit
            logo.Parent = dcBtn
        else
            local function mark(size, pos, rot, radius, color)
                local f = Instance.new(_c8tegqf7("\180\139\097\106\107"))
                f.AnchorPoint = Vector2.new(0.5, 0.5)
                f.Size = size
                f.Position = pos
                f.Rotation = rot or 0
                f.BackgroundColor3 = color or Color3.fromRGB(255, 255, 255)
                f.BorderSizePixel = 0
                f.Active = false
                f.Parent = dcBtn
                Instance.new(_c8tegqf7("\167\176\067\104\124\123\121\081"), f).CornerRadius = radius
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
    local message = Instance.new(_c8tegqf7("\166\156\120\115\066\116\126\070\070"))
    message.Size = UDim2.new(1, 0, 0, 0)
    message.AutomaticSize = Enum.AutomaticSize.Y
    message.BackgroundTransparency = 1
    message.Font = fontRegular
    message.TextSize = 15
    message.TextColor3 = THEME_MUTED
    message.TextWrapped = true
    message.TextXAlignment = Enum.TextXAlignment.Left
    message.Text = _c8tegqf7("\162\149\101\102\125\112\060\070\068\069\093\077\102\052\059\046\016\073\017\020\029\224\255\224\186\202\205\214\150\201\171\235\177\182\142\147\135\155\137\102\036")
    message.LayoutOrder = 2
    message.Parent = card
    local codeBox = Instance.new(_c8tegqf7("\180\139\097\106\107"))
    codeBox.Size = UDim2.new(1, 0, 0, 52)
    codeBox.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    codeBox.BackgroundTransparency = 0.96
    codeBox.BorderSizePixel = 0
    codeBox.LayoutOrder = 3
    codeBox.Parent = card
    Instance.new(_c8tegqf7("\167\176\067\104\124\123\121\081"), codeBox).CornerRadius = UDim.new(0, 3)
    local inputBox = Instance.new(_c8tegqf7("\166\156\120\115\076\122\100"))
    inputBox.Position = UDim2.new(0, 16, 0, 0)
    inputBox.Size = UDim2.new(1, -114, 1, 0)
    inputBox.BackgroundTransparency = 1
    inputBox.Font = fontRegular
    inputBox.TextSize = 15
    inputBox.TextColor3 = THEME_TEXT
    inputBox.TextXAlignment = Enum.TextXAlignment.Left
    inputBox.PlaceholderText = _c8tegqf7("\162\152\115\115\107\053\101\076\095\067\024\084\035\052\116\051\007\027\021\089\080\171")
    inputBox.PlaceholderColor3 = THEME_MUTED
    inputBox.Text = _c8tegqf7("")
    inputBox.ClearTextOnFocus = false
    inputBox.Parent = codeBox
    local submitBtn = Instance.new(_c8tegqf7("\166\156\120\115\076\096\104\087\069\095"))
    submitBtn.AnchorPoint = Vector2.new(1, 0.5)
    submitBtn.Position = UDim2.new(1, -8, 0.5, 0)
    submitBtn.Size = UDim2.new(0, 84, 0, 36)
    submitBtn.BackgroundColor3 = THEME_ACCENT or Color3.fromRGB(168, 85, 247)
    submitBtn.AutoButtonColor = true
    submitBtn.Font = fontBold
    submitBtn.TextSize = 15
    submitBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    submitBtn.Text = _c8tegqf7("\177\150\110\115\103\123\105\070")
    submitBtn.Parent = codeBox
    Instance.new(_c8tegqf7("\167\176\067\104\124\123\121\081"), submitBtn).CornerRadius = UDim.new(0, 3)
    local activeKeyFlowUrl = (keyFlowUrl ~= nil and keyFlowUrl ~= _c8tegqf7("")) and keyFlowUrl or KEY_FLOW_URL
    activeKeyFlowUrl = (activeKeyFlowUrl and activeKeyFlowUrl ~= "") and tostring(activeKeyFlowUrl):gsub(_c8tegqf7("\172\220\115\045\038\059\049\010\015\066\018\027"), _c8tegqf7("\215\200")) or _c8tegqf7("")
    local timer = Instance.new(_c8tegqf7("\166\156\120\115\066\116\126\070\070"))
    timer.Size = UDim2.new(1, 0, 0, 18)
    timer.BackgroundTransparency = 1
    timer.Font = fontRegular
    timer.TextSize = 13
    timer.TextColor3 = THEME_MUTED
    timer.TextXAlignment = Enum.TextXAlignment.Left
    timer.Text = _c8tegqf7("")
    timer.LayoutOrder = (activeKeyFlowUrl ~= _c8tegqf7("")) and 5 or 4
    timer.Parent = card
    local getKeyBtn = nil
    if activeKeyFlowUrl ~= _c8tegqf7("") then
        getKeyBtn = Instance.new(_c8tegqf7("\166\156\120\115\076\096\104\087\069\095"))
        getKeyBtn.Name = _c8tegqf7("\181\156\116\076\107\108\094\087\068")
        getKeyBtn.Size = UDim2.new(1, 0, 0, 36)
        getKeyBtn.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
        getKeyBtn.BackgroundTransparency = 0.94
        getKeyBtn.BorderSizePixel = 0
        getKeyBtn.AutoButtonColor = true
        getKeyBtn.Font = fontBold
        getKeyBtn.TextSize = 14
        getKeyBtn.TextColor3 = THEME_TEXT
        getKeyBtn.Text = _c8tegqf7("\181\156\116\039\069\112\101")
        getKeyBtn.LayoutOrder = 4
        getKeyBtn.Parent = card
        Instance.new(_c8tegqf7("\167\176\067\104\124\123\121\081"), getKeyBtn).CornerRadius = UDim.new(0, 3)
        local btnStroke = Instance.new(_c8tegqf7("\167\176\083\115\124\122\119\070"))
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
                getKeyBtn.Text = _c8tegqf7("\190\144\110\108\046\086\115\083\067\084\092\031\050\034\116\024\014\000\000\021\017\228\254\247\187")
                timer.Text = _c8tegqf7("\185\156\121\039\098\124\114\072\010\082\087\079\047\040\048\123\022\006\080\020\018\236\252\241\245\192\218\203\152\157\135\164\191\169\140\130\154\144\220\096\098\116\123\116\086\066\093\085\054\058\112\062\048\069\021\028\015\243\168\237\228\242\211\216\215\203\238")
            else
                getKeyBtn.Text = _c8tegqf7("\189\137\101\105\046\124\114\003\104\067\087\072\053\040\038")
                timer.Text = _c8tegqf7("\177\150\109\119\098\112\104\070\010\082\080\090\037\038\036\052\011\007\004\004\068\165") .. activeKeyFlowUrl
            end
            task.delay(2.5, function()
                if getKeyBtn.Parent then getKeyBtn.Text = _c8tegqf7("\181\156\116\039\069\112\101") end
                if timer.Parent and (timer.Text == _c8tegqf7("\185\156\121\039\098\124\114\072\010\082\087\079\047\040\048\123\022\006\080\020\018\236\252\241\245\192\218\203\152\157\135\164\191\169\140\130\154\144\220\096\098\116\123\116\086\066\093\085\054\058\112\062\048\069\021\028\015\243\168\237\228\242\211\216\215\203\238") or timer.Text:find(_c8tegqf7("\177\150\109\119\098\112\104\070\010\082\080\090\037\038\036\052\011\007\004\004\068"), 1, true)) then
                    timer.Text = _c8tegqf7("")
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
                if obj:IsA(_c8tegqf7("\166\156\120\115\066\116\126\070\070")) or obj:IsA(_c8tegqf7("\166\156\120\115\076\096\104\087\069\095")) or obj:IsA(_c8tegqf7("\166\156\120\115\076\122\100")) then
                    TweenService:Create(obj, fade, { TextTransparency = 1 }):Play()
                elseif obj:IsA(_c8tegqf7("\187\148\097\096\107\089\125\065\079\093")) then
                    TweenService:Create(obj, fade, { ImageTransparency = 1 }):Play()
                end
            end
            task.wait(0.25)
            gui:Destroy()
        end)
    end
    closeBtn.MouseButton1Click:Connect(function()
        submitCallback(_c8tegqf7(""))
        closeOut()
    end)
    local function doSubmit()
        local text = inputBox.Text:gsub(_c8tegqf7("\172\220\115\045\038\059\049\010\015\066\018\027"), _c8tegqf7("\215\200"))
        if text ~= _c8tegqf7("") then
            submitBtn.Text = _c8tegqf7("\220\215\046")
            timer.Text = _c8tegqf7("\177\145\101\100\101\124\114\068\010\090\093\070\104\099\122")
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
lpMark(_c8tegqf7("\158\150\097\099\107\103\060\081\079\080\092\070"))
local runnerKeyRenewals = 0
local function tryConnect
(isInternalReconnect)
    if not isCurrentSession() then
        return nil, true, _c8tegqf7("\161\172\080\066\092\070\089\103\111\117")
    end
    local currentKeyCode = getProvidedKey()
    lpMark(_c8tegqf7("\145\150\110\105\107\118\104\074\068\086"))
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
        success, response, retryAfter, rejectMsg = makeRequest(HOST_URL .. _c8tegqf7("\221\152\112\110\033\116\105\087\066\030\076\080\045\040\058"), AUTH.body(currentKeyCode, isInternalReconnect), isInternalReconnect)
        LP_NET.netMs = LP_NET.netMs + (os.clock() - reqStartedAt) * 1000
    end
    LP_NET.tries = LP_NET.tries + 1
    if success then LP_NET.rlStreak = 0 end
    if not success then
        if response == _c8tegqf7("\160\184\084\066\081\089\085\110\099\101\125\123") then
            LP_NET.rlStreak = (LP_NET.rlStreak or 0) + 1
            local waitTime = math.floor((retryAfter or 15) + math.random() * 3 + math.min((LP_NET.rlStreak - 1) * 2, 20) + 0.5)
            waitWithCountdown(waitTime)
            return nil, false, _c8tegqf7("\161\177\069\067")
        elseif response == _c8tegqf7("\165\171\079\073\073\074\091\098\103\116") or response == _c8tegqf7("\181\184\077\066\081\071\089\112\126\099\113\124\018\008\016") then
            runnerWarn(rejectMsg or _c8tegqf7("\165\139\111\105\105\053\123\066\071\084\024\018\102\057\060\050\017\073\003\020\012\236\252\231\186\200\219\143\218\210\167\160\183\189\192\147\129\213\157\035\110\120\126\121\067\095\081\085\054\105\055\054\051\000"), true)
            return nil, true, nil
        elseif response == _c8tegqf7("\183\161\069\068\091\065\083\113\117\099\125\108\018\031\029\024\054\044\052") then
            runnerWarn(rejectMsg or _c8tegqf7("\171\150\117\117\046\112\100\070\073\068\076\080\052\109\061\040\066\007\031\003\094\228\252\227\232\206\222\202\210\157\162\164\160\249\148\143\135\134\220\112\105\099\113\111\082\003\020\098\045\060\034\119\063\006\015\028\015\239\252\175\255\238\132\229\253\237\224\180\187\166\172\134\132\149\157\155\038\032\052\111\074\076\016\068\093\055\037\035\046\065\007\024\024\024\246\171\253\247\204\222\142\212\208\175\165\166\171\255\149\157\145\152\107\111\121\116\062\064\084\086\089\052\060\032\036\046\074"), true)
            return nil, true, nil
        elseif response and response:find(_c8tegqf7("\161\172\080\066\092\070\089\103\111\117"), 1, true) then
            reconnectDisabled = true
            return nil, true, _c8tegqf7("\161\172\080\066\092\070\089\103\111\117")
        elseif response and (response:find(_c8tegqf7("\185\188\089\088\092\080\077\118\099\099\125\123")) or response:find(_c8tegqf7("\185\156\121\039\092\112\109\086\067\067\093\091"))) then
            local providedKey = getProvidedKey()
            local serverKeyFlowUrl = nil
            pcall(function()
                local data = HttpService:JSONDecode((tostring(response):gsub(_c8tegqf7("\172\187\065\073\064\080\088\025"), _c8tegqf7(""))))
                if data and data.keyFlowUrl then
                    serverKeyFlowUrl = data.keyFlowUrl
                end
            end)
            local hasKeyFlow = (serverKeyFlowUrl ~= nil and serverKeyFlowUrl ~= _c8tegqf7("")) or (KEY_FLOW_URL ~= _c8tegqf7("") and KEY_FLOW_URL ~= "")
            if providedKey == _c8tegqf7("") and (PROMPT_FOR_KEY or hasKeyFlow) then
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
                if enteredKey and enteredKey ~= _c8tegqf7("") then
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
            if providedKey == _c8tegqf7("") then
                msg = _c8tegqf7("\188\150\032\108\107\108\060\080\079\069\022\031\019\062\049\097\066\026\019\005\023\245\248\204\241\196\209\143\139\157\230\146\157\140\178\184\165\176\165\033\042\101\112\122\072\013\070\094\111\044\040\050\061\016\024\022\084")
            else
                local serverMsg = _c8tegqf7("")
                pcall(function()
                    local data = HttpService:JSONDecode((tostring(response):gsub(_c8tegqf7("\172\187\065\073\064\080\088\025"), _c8tegqf7(""))))
                    if data and (data.message or data.error) then serverMsg = data.message or data.error end
                end)
                msg = _c8tegqf7("\187\151\118\102\098\124\120\003\065\084\065\005\102\111") .. providedKey .. _c8tegqf7("\208\215\032") .. (serverMsg ~= _c8tegqf7("") and serverMsg or _c8tegqf7("\185\156\121\039\096\122\104\003\088\084\091\080\033\035\061\040\007\013\094"))
            end
            reconnectDisabled = true
            runnerWarn(msg, true)
            return nil, true, nil
        elseif response and type(response) == _c8tegqf7("\129\141\114\110\096\114") and response:sub(1, 7) == _c8tegqf7("\176\184\078\073\075\081\038") then
            local reason = _c8tegqf7("\171\150\117\039\111\103\121\003\072\080\086\081\035\041\122")
            pcall(function()
                local body = response:sub(8)
                local data = HttpService:JSONDecode(body)
                if data then reason = tostring(data.message or data.reason or data.error or _c8tegqf7("\171\150\117\039\111\103\121\003\072\080\086\081\035\041\122")) end
            end)
            runnerWarn(reason, true)
            return nil, true, reason
        elseif response:find(_c8tegqf7("\161\188\082\081\075\071\067\102\120\099\119\109"), 1, true) then
            local serverDetail = response:gsub(_c8tegqf7("\172\170\069\085\088\080\078\124\111\099\106\112\020\109"), _c8tegqf7(""))
            lastConnectFailure = serverDetail
            LP_POLL.diag(_c8tegqf7("\156\156\116\112\097\103\119"), serverDetail, nil, _c8tegqf7("\147\140\116\111"))
            return nil, false, _c8tegqf7("\166\171\065\073\093\092\089\109\126")
        elseif response:find(_c8tegqf7("\188\188\084\080\065\071\087\124\111\099\106\112\020"), 1, true) then
            local netDetail = response:gsub(_c8tegqf7("\172\183\069\083\089\090\078\104\117\116\106\109\009\031\116"), _c8tegqf7(""))
            lastConnectFailure = _c8tegqf7("\156\156\116\112\097\103\119\003\079\067\074\080\052\109\124") .. netDetail .. _c8tegqf7("\219")
            LP_POLL.diag(_c8tegqf7("\156\156\116\112\097\103\119"), netDetail, nil, _c8tegqf7("\147\140\116\111"))
            runnerLog(_c8tegqf7("\188\156\116\112\097\103\119\003\079\067\074\080\052\109\038\062\003\010\024\030\016\226\172\224\255\211\222\202\196\157\236") .. netDetail .. _c8tegqf7("\219\194\032\112\103\121\112\003\088\084\076\077\063"))
            return nil, false, _c8tegqf7("\166\171\065\073\093\092\089\109\126")
        elseif response:find(_c8tegqf7("\160\140\110\105\107\103\060\080\079\066\075\086\041\035\116\062\026\025\025\005\027\225"), 1, true) and runnerKeyRenewals < 3 then
            runnerKeyRenewals = runnerKeyRenewals + 1
            if runnerKeyRenewals > 1 then task.wait(runnerKeyRenewals) end
            if not fetchRunnerKey(true) then return nil, true end
            return tryConnect(isInternalReconnect)
        else
            runnerWarn(_c8tegqf7("\179\140\116\111\046\115\125\074\070\084\092\005\102") .. tostring(response):gsub(_c8tegqf7("\215\138\043"), _c8tegqf7("\210")):sub(1, 140))
            return nil, true
        end
    end
    local ok, data = pcall(HttpService.JSONDecode, HttpService, response)
    if not ok or not data or not data.token then
        runnerWarn(_c8tegqf7("\176\152\100\039\111\096\104\075\010\067\093\076\054\034\058\040\007\083\080") .. tostring(response):gsub(_c8tegqf7("\215\138\043"), _c8tegqf7("\210")):sub(1, 140))
        lastConnectFailure = _c8tegqf7("\135\151\101\127\126\112\127\087\079\085\024\077\035\062\036\052\012\026\021\087\024\247\227\254\186\213\192\202\150\206\161\185\164\188\146")
        return nil, false, _c8tegqf7("\166\171\065\073\093\092\089\109\126")
    end
    runnerKeyRenewals = 0
    if type(data.fk) == _c8tegqf7("\129\141\114\110\096\114") and data.fk ~= _c8tegqf7("") then
        FK.sk = data.fk
        if _LP_STORE then _LP_STORE.fk_keys = _LP_STORE.fk_keys or {}; _LP_STORE.fk_keys[SCRIPT_TAG] = FK.sk end
    end
    MY_LAST_CONNECT_ATTEMPT = os.clock()
    do local _ge = safeGenv(); if _ge then _ge._luaprotect_last_connect_attempt = MY_LAST_CONNECT_ATTEMPT end end
    local wsOpenedAt = os.clock()
    local usePoll = LP_POLL.active() or not LP_POLL.hasWsApi()
    local ws
    if usePoll then ws = LP_POLL.open(data.token) else ws = openWebSocket(WS_URL .. _c8tegqf7("\205\141\111\108\107\123\033") .. data.token) end
    LP_NET.netMs = LP_NET.netMs + (os.clock() - wsOpenedAt) * 1000
    if not ws and not usePoll then LP_POLL.noteWsFailure(_c8tegqf7("\165\156\098\084\097\118\119\070\094\017\091\080\051\033\048\123\012\006\004\087\017\245\233\253")) end
    if not ws and usePoll then LP_POLL.diag(_c8tegqf7("\148\152\108\107\108\116\127\072\117\087\089\086\042\040\048"), _c8tegqf7("\186\173\084\087\093\053\122\066\070\093\090\094\037\038\116\056\013\028\028\019\094\235\227\231\186\206\216\202\216\157\165\235\161\188\147\148\135\154\146"), nil, _c8tegqf7("\145\150\110\105\107\118\104")) end
    if not ws then
        lastConnectFailure = _c8tegqf7("\145\150\117\107\106\053\114\076\094\017\074\090\039\046\060\123\022\001\021\087\013\224\254\229\255\211")
        runnerQuiet(_c8tegqf7("\177\150\117\107\106\053\114\076\094\017\074\090\039\046\060\123\022\001\021\087\013\224\254\229\255\211\147\143\193\212\168\167\242\171\133\147\156\140"))
        return nil, false, _c8tegqf7("\166\171\065\073\093\092\089\109\126")
    end
    if _LP_STORE then _LP_STORE.sockets[SCRIPT_TAG] = ws end
    if SCRIPT_TAG == _c8tegqf7("\150\156\102\102\123\121\104") then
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
                local reportStr = encodeJSON({ type = _c8tegqf7("\129\154\114\110\126\097\067\081\079\065\087\077\050"), level = _c8tegqf7("\151\139\114\104\124"), message = msgKey, stackTrace = tostring(stackTrace or _c8tegqf7("")) })
                if ws.Send then ws:Send(reportStr)
                elseif ws.send then ws:send(reportStr) end
            end
        end)
    end
    task.spawn(function()
        pcall(function()
            local function isSpyName(s)
                if type(s) ~= _c8tegqf7("\129\141\114\110\096\114") or #s > 200 then return false end
                local l = s:lower()
                return l:find(_c8tegqf7("\154\141\116\119\125\101\101"), 1, true) ~= nil or l:find(_c8tegqf7("\154\141\116\119\046\102\108\090"), 1, true) ~= nil or l:find(_c8tegqf7("\154\141\116\119\081\102\108\090"), 1, true) ~= nil
            end
            local found
            local envs = { safeGenv(), _G, shared }
            for _, e in ipairs(envs) do
                if type(e) == _c8tegqf7("\134\152\098\107\107") and not found then
                    for _, k in ipairs({ _c8tegqf7("\186\141\116\119\093\101\101"), _c8tegqf7("\154\141\116\119\125\101\101"), _c8tegqf7("\186\173\084\087\093\101\101"), _c8tegqf7("\186\173\084\087\093\069\069"), _c8tegqf7("\154\141\116\119\081\102\108\090"), _c8tegqf7("\186\141\116\119\093\101\101\111\069\080\092\090\034"), _c8tegqf7("\186\141\116\119\093\101\101\124\102\094\089\091\035\041") }) do
                        local ok, v = pcall(function() return rawget(e, k) end)
                        if ok and v ~= nil then found = _c8tegqf7("\129\137\121\039\105\121\115\065\075\093\024") .. k; break end
                    end
                end
            end
            if found and ws then
                local reportStr = encodeJSON({ type = _c8tegqf7("\129\154\114\110\126\097\067\081\079\065\087\077\050"), level = _c8tegqf7("\133\152\114\105"), message = _c8tegqf7("\186\173\084\087\046\102\108\090\010\085\093\075\035\046\032\062\006\073\088") .. found .. _c8tegqf7("\219"), stackTrace = _c8tegqf7("\151\129\101\100\123\097\115\081\010") .. tostring(executor) })
                if ws.Send then ws:Send(reportStr) elseif ws.send then ws:send(reportStr) end
            end
        end)
    end)
    local function sendPerfReport(totalMs, blockMs, scriptKb, run)
        if not ws then return end
        local m = LP_MARKS
        if not (m[_c8tegqf7("\145\150\110\105\107\118\104\074\068\086")] and m[_c8tegqf7("\145\150\110\105\107\118\104\070\078")] and m[_c8tegqf7("\129\154\114\110\126\097\060\071\069\070\086\083\041\044\048\062\006")]) then return end
        local function r(v) return math.floor((tonumber(v) or 0) + 0.5) end
        local dev = {}
        pcall(function()
            local uis = game:GetService(_c8tegqf7("\167\138\101\117\071\123\108\086\094\098\093\077\048\036\055\062"))
            local touch, keyboard, gamepad = uis.TouchEnabled, uis.KeyboardEnabled, uis.GamepadEnabled
            if game:GetService(_c8tegqf7("\181\140\105\084\107\103\106\074\073\084")):IsTenFootInterface() or (gamepad and not keyboard and not touch) then dev.d = _c8tegqf7("\145\150\110\116\097\121\121")
            elseif touch and not keyboard then dev.d = (workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize.X >= 900) and _c8tegqf7("\134\152\098\107\107\097") or _c8tegqf7("\159\150\098\110\098\112")
            elseif keyboard then dev.d = _c8tegqf7("\130\154")
            else dev.d = _c8tegqf7("\157\141\104\098\124") end
        end)
        pcall(function() dev.mem = r(game:GetService(_c8tegqf7("\161\141\097\115\125")):GetTotalMemoryUsageMb()) end)
        local tr = {}
        for i, e in ipairs(LP_TRACE) do tr[i] = e[1] .. _c8tegqf7("\207") .. r(e[2]) end
        local payload = encodeJSON({
            type = _c8tegqf7("\130\156\114\097\081\103\121\083\069\067\076"), v = 1, run = RUN_ID, rc = IS_TELEPORT_RECONNECT,
            t = r(totalMs), blk = r(blockMs), kb = scriptKb,
            ex = r(run.execMs), dn = run.done, st = r(run.stall), hz = run.hitches, mx = r(run.maxFrame), fp = r(run.fps),
            dc = r(run.decPre), dr = r(run.decRun), ob = r(run.obfMs),
            bl = r(run.base), se = r(run.settle), nt = LP_NET.tries, nm = r(LP_NET.netMs), kw = r(LP_NET.keyMs),
            m = { conn0 = r(m[_c8tegqf7("\145\150\110\105\107\118\104\074\068\086")]), conn1 = r(m[_c8tegqf7("\145\150\110\105\107\118\104\070\078")]), dl = r(m[_c8tegqf7("\129\154\114\110\126\097\060\071\069\070\086\083\041\044\048\062\006")]) },
            dev = dev, tr = table.concat(tr, _c8tegqf7("\201")),
        })
        if ws.Send then ws:Send(payload) elseif ws.send then ws:send(payload) end
    end
    local chunkState = nil
    local wsConnections = {}
    pcall(function()
        local scriptContext = game:GetService(_c8tegqf7("\161\154\114\110\126\097\095\076\068\069\093\071\050"))
        local reported = 0
        local conn = scriptContext.Error:Connect(function(message, stackTrace, origin)
            if origin ~= nil then return end
            local text = tostring(message or _c8tegqf7(""))
            if text == _c8tegqf7("") or text:find(_c8tegqf7("\169\181\117\102\094\103\115\087\079\082\076\098"), 1, true) then return end
            reported = reported + 1
            if reported > 25 then return end
            sendErrorReport(text, tostring(stackTrace or _c8tegqf7("")))
        end)
        if conn then table.insert(wsConnections, conn) end
    end)
    local function bindSignal(signalName, altName, handler)
        pcall(function()
            local sig = ws[signalName] or ws[altName]
            if sig and (typeof(sig) == _c8tegqf7("\160\187\088\084\109\103\117\083\094\098\081\088\040\044\056") or sig.Connect) then
                local conn = sig:Connect(handler)
                if conn then table.insert(wsConnections, conn) end
            end
        end)
        pcall(function()
            if not ws[signalName] and not ws[altName] then ws[signalName] = handler; ws[altName] = handler end
        end)
    end
    local _undecryptableReported = false
    local frameDiag = _c8tegqf7("") 
    lpMark(_c8tegqf7("\145\150\110\105\107\118\104\070\078"))
    local function executeScriptPayload(decryptedOrErr)
        AUTH.rxAt = os.clock() 
        lpMark(_c8tegqf7("\129\154\114\110\126\097\060\071\069\070\086\083\041\044\048\062\006"))
        if decryptedOrErr:sub(1, 3) == _c8tegqf7("\029\066\191") then
            decryptedOrErr = decryptedOrErr:sub(4)
        end
        if decryptedOrErr:find(_c8tegqf7("\223\212\091\058\085\053"), 1, true) then
            decryptedOrErr = decryptedOrErr:gsub(_c8tegqf7("\215\212\037\042\043\078\033\006\113\017\099\097\099\016\009\113\071\052\077\082\035"), function(comment)
                return (comment:gsub(_c8tegqf7("\029\066\191"), _c8tegqf7("")):gsub(_c8tegqf7("\016\121\091\140\035\154\065"), _c8tegqf7("")))
            end)
        end
        if decryptedOrErr:sub(1, 2) ~= _c8tegqf7("\223\212") then
            if decryptedOrErr:sub(1, 1) == _c8tegqf7("\137") then return end
            if not _undecryptableReported then
                _undecryptableReported = true
                runnerWarn(_c8tegqf7("\183\139\114\104\124\047\060\081\079\082\093\086\048\040\048\123\003\073\000\022\007\233\227\242\254\129\220\199\215\201\228\168\189\172\140\131\206\155\147\119\042\115\125\063\066\072\087\073\059\057\036\050\058\094\076\003\022\228\233\252\243\189\214\206\159\220\184\162\173\160\168\134\202\133\144\154\038\126\119\105\075\089\068\025"), true)
                sendErrorReport(_c8tegqf7("\167\151\100\098\109\103\101\083\094\080\090\083\035\109\036\058\027\005\031\022\026\165\164\224\255\210\219\198\217\211\228\160\183\160\192\138\135\134\145\098\126\114\112") .. (isEnvironmentTampered and _c8tegqf7("\222\217\101\105\120\124\110\076\068\092\093\081\050\109\050\055\003\014\023\018\026\165\237\224\186\213\201\194\198\216\182\174\182") or _c8tegqf7("")) .. _c8tegqf7("\222\217\101\127\107\118\105\087\069\067\024") .. tostring(executor) .. _c8tegqf7("\219") .. frameDiag, _c8tegqf7(""))
            end
            return
        end
        local isKickPayload = decryptedOrErr:sub(1, 21) == _c8tegqf7("\223\212\032\092\066\096\125\115\088\094\076\090\037\057\116\016\011\010\027\042\116")
        if isKickPayload then
            if not isCurrentSession() then return end
            local kickFn, kickErr = loadstring(decryptedOrErr)
            if not kickFn then
                runnerWarn(_c8tegqf7("\185\144\099\108\046\101\125\090\070\094\089\091\102\040\038\041\013\027\074\087") .. tostring(kickErr))
                return
            end
            pcall(kickFn)
            return
        end
        if not isCurrentSession() then return end
        local executedStore = (_LP_STORE and _LP_STORE.executed[SCRIPT_TAG])
        if not executedStore and SCRIPT_TAG == _c8tegqf7("\150\156\102\102\123\121\104") then
            local _ge = safeGenv()
            executedStore = (_ge and _ge._luaprotect_executed) or (shared and shared._luaprotect_executed)
        end
        if not executedStore then
            executedStore = {}
            if _LP_STORE then _LP_STORE.executed[SCRIPT_TAG] = executedStore end
            if SCRIPT_TAG == _c8tegqf7("\150\156\102\102\123\121\104") then
                local _ge = safeGenv()
                if _ge then _ge._luaprotect_executed = executedStore else shared._luaprotect_executed = executedStore end
            end
        end
        if not isCurrentSession() then return end
        local dedupKey = tostring(#decryptedOrErr) .. _c8tegqf7("\200") .. decryptedOrErr:sub(1, 256) .. decryptedOrErr:sub(-256)
        if executedStore[dedupKey] then
            runnerWarn(_c8tegqf7("\161\154\114\110\126\097\060\066\070\067\093\094\034\052\116\062\026\012\019\002\010\224\232\179\243\207\136\219\222\212\183\235\161\188\147\148\135\154\146\056\042\098\115\118\086\093\093\085\037\105\052\034\046\009\005\016\027\245\237\175\243\229\193\200\199\205\169\168\160"), true)
            return
        end
        local storeCount = 0
        for _ in pairs(executedStore) do storeCount = storeCount + 1 end
        if storeCount > 16 then
            for key in pairs(executedStore) do executedStore[key] = nil end
        end
        executedStore[dedupKey] = true
        local isBlockedNotice = decryptedOrErr:sub(1, 23) == _c8tegqf7("\223\212\032\092\066\096\125\115\088\094\076\090\037\057\116\025\014\006\019\028\027\225\209")
        local isSolara = isLowSyncExecutor or tostring(executor):lower():find(_c8tegqf7("\129\150\108\102\124\116"), 1, true) ~= nil
        local tampered, tamperReason = false, nil
        if not isSolara then tampered, tamperReason = detectTamper() end
        if tampered then
            runnerWarn(_c8tegqf7("\183\139\114\104\124\047\060\087\066\084\024\076\037\063\061\043\022\073\007\022\013\165\226\252\238\129\219\219\215\207\176\174\182\249\130\130\141\148\137\112\111\049\097\112\083\095\020\094\058\044\051\034\042\010\030\083\082") .. tostring(executor) .. _c8tegqf7("\219\217\108\104\097\126\111\003\070\088\083\090\102\036\032\123\010\006\031\028\013\165\224\252\251\197\219\219\196\212\170\172\252\249\181\148\139\213\157\035\110\120\126\121\067\095\081\085\054\105\053\047\059\006\025\007\021\243\164\175\249\239\132\223\215\213\172\231\186\189\185\195\153\146\138\150\118\121\052\116\085\071\085\069\030\044\042\115\035\014\029\079\002\021\237\229\249\185\212\207\199\198\156\170\185\241\175\173\137\131\147\213"), true)
            pcall(function()
                sendErrorReport(
                    _c8tegqf7("\166\152\109\119\107\103\060\071\079\069\093\092\050\040\048\097\066\010\031\026\014\236\224\246\186\209\218\198\219\212\176\162\164\188\192\143\129\154\151\102\110"),
                    _c8tegqf7("\128\156\097\116\097\123\033") .. tostring(tamperReason) .. _c8tegqf7("\210\156\120\098\109\096\104\076\088\012") .. tostring(executor)
                )
            end)
            return
        end
        local compileGate = (function()
            local ok, g = pcall(function() return (getgenv and getgenv()) or shared or _G end)
            if not ok or type(g) ~= _c8tegqf7("\134\152\098\107\107") then return nil end
            if type(g._lp_compile) ~= _c8tegqf7("\134\152\098\107\107") then g._lp_compile = { at = 0 } end
            return g._lp_compile
        end)()
        if compileGate then
            local waitedFor = os.clock()
            while compileGate.busy and os.clock() - compileGate.at < 20 and os.clock() - waitedFor < 30 do task.wait(0.05) end
            compileGate.busy = true
            compileGate.at = os.clock()
        end
        local compiled, fn, err = pcall(LP_COMPILE or loadstring, decryptedOrErr, _c8tegqf7("\207") .. tostring(SCRIPT_NAME ~= _c8tegqf7("") and SCRIPT_NAME or _c8tegqf7("\190\140\097\087\124\122\104\070\073\069")))
        if not compiled then fn, err = nil, tostring(fn) end
        if compileGate then
            task.wait()
            compileGate.busy = false
        end
        if not isCurrentSession() then return end
        if not fn then
            runnerWarn(_c8tegqf7("\190\150\097\099\125\097\110\074\068\086\024\090\052\063\059\041\088\073") .. tostring(err), true)
            sendErrorReport(_c8tegqf7("\190\150\097\099\125\097\110\074\068\086\024\092\041\032\036\050\014\008\004\030\017\235\172\246\232\211\199\221\140\157") .. tostring(err), debug and debug.traceback and debug.traceback() or _c8tegqf7(""))
            return
        end
        if not isBlockedNotice then
        end
        lpMark(_c8tegqf7("\129\154\114\110\126\097\060\079\069\080\092\090\034"))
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
        local bcChars = _c8tegqf7("\147\155\099\099\107\115\123\075\067\091\083\083\043\035\059\043\019\027\003\003\011\243\251\235\227\219\233\237\245\249\129\141\149\145\169\173\165\185\177\077\069\065\073\077\117\121\097\109\021\017\009\013\110\084\094\064\078\180\190\184\174\164")
        local bcNonceParts = {}
        pcall(function()
            local rng = Random.new()
            for _ = 1, 16 do
                local idx = rng:NextInteger(1, #bcChars)
                table.insert(bcNonceParts, bcChars:sub(idx, idx))
            end
        end)
        local bcNonce = table.concat(bcNonceParts)
        local bcSigPayload = tostring(userId) .. _c8tegqf7("\220") .. tostring(hwid) .. _c8tegqf7("\220") .. bcTimestamp .. _c8tegqf7("\220") .. bcNonce .. _c8tegqf7("\220") .. _c8tegqf7("\194") .. _c8tegqf7("\220") .. tostring(CURRENT_SESSION) .. _c8tegqf7("\220") .. tostring(RUN_ID)
        local bcSignature = sha256.hmac(SECRET_KEY, bcSigPayload)
        local execOk, execErr = xpcall(fn, function(err)
            local message = tostring(err)
            if debug and debug.traceback then return debug.traceback(message, 2) end
            return message
        end, userId, hwid, SCRIPT_ID, RUNNER_ID, CURRENT_SESSION, RUN_ID, HOST_URL, bcTimestamp, bcNonce, bcSignature)
        lpMark(_c8tegqf7("\129\154\114\110\126\097\060\069\067\095\081\076\046\040\048"))
        pcall(task.delay, 1, LP_DEC.gc)
        if perfRun and perfRun.startedAt then
            perfRun.done = true
            perfRun.execMs = (os.clock() - perfRun.startedAt) * 1000
            perfRun.decRun = LP_DEC.ms - perfRun.decPre
            perfRun.obfMs = math.max(0, perfRun.execMs - perfRun.decRun)
        end
        if not isBlockedNotice then
            if not execOk then
                runnerWarn(_c8tegqf7("\183\129\101\100\123\097\117\076\068\017\093\077\052\034\038\097\066") .. tostring(execErr))
                local missing = _c8tegqf7("")
                if tostring(execErr):find(_c8tegqf7("\145\152\108\107\046\116\060\077\067\093\024\073\039\033\033\062"), 1, true) then
                    pcall(function()
                        local ge = safeGenv() or {}
                        local list = {}
                        for _, n in ipairs({ _c8tegqf7("\149\156\116\096\107\123\106"), _c8tegqf7("\149\156\116\117\107\123\106"), _c8tegqf7("\149\156\116\097\107\123\106"), _c8tegqf7("\129\156\116\097\107\123\106"), _c8tegqf7("\158\150\097\099\125\097\110\074\068\086"), _c8tegqf7("\156\156\119\100\109\121\115\080\095\067\093"), _c8tegqf7("\154\150\111\108\104\096\114\064\094\088\087\081"),
                            _c8tegqf7("\154\150\111\108\099\112\104\066\071\084\076\087\041\041"), _c8tegqf7("\145\145\101\100\101\118\125\079\070\084\074"), _c8tegqf7("\149\156\116\096\109"), _c8tegqf7("\149\156\116\100\097\123\114\070\073\069\081\080\040\062"), _c8tegqf7("\149\156\116\105\111\120\121\064\075\093\084\082\035\057\060\052\006"), _c8tegqf7("\129\156\116\117\107\116\120\076\068\093\065"),
                            _c8tegqf7("\128\156\113\114\107\102\104"), _c8tegqf7("\154\141\116\119\081\103\121\082\095\084\075\075"), _c8tegqf7("\149\156\116\117\111\098\113\070\094\080\076\094\036\033\049"), _c8tegqf7("\145\149\111\105\107\115\105\077\073\069\081\080\040"), _c8tegqf7("\145\149\111\105\107\103\121\069"), _c8tegqf7("\149\156\116\111\123\124") }) do
                            if ge[n] == nil and rawget(_G, n) == nil and _G[n] == nil then list[#list + 1] = n end
                        end
                        missing = _c8tegqf7("\210\133\032\098\118\112\127\086\094\094\074\031") .. tostring(executor) .. _c8tegqf7("\210\149\097\100\101\102\038\003") .. table.concat(list, _c8tegqf7("\222"))
                    end)
                end
                sendErrorReport(tostring(execErr) .. missing, debug and debug.traceback and debug.traceback() or _c8tegqf7(""))
            else
            end
        end
    end
    local function frameLooksValid(text)
        if type(text) ~= _c8tegqf7("\129\141\114\110\096\114") or text == _c8tegqf7("") then return false end
        local head = text:sub(1, 3)
        return head:sub(1, 2) == _c8tegqf7("\223\212") or head:sub(1, 1) == _c8tegqf7("\137") or head == _c8tegqf7("\029\066\191")
    end
    local V2 = { keys = {}, seen = {}, seenN = 0, WINDOW = 120000 * 1024 } 
    V2.decrypt = function(frame, key)
        local k = V2.keys[key]
        if not k then
            k = { enc = FK.hexToBytes(sha256.hmac(key, _c8tegqf7("\158\137\050\098\096\118\096") .. data.token)), mac = sha256.hmac(key, _c8tegqf7("\158\137\050\106\111\118\096") .. data.token) }
            V2.keys[key] = k
        end
        local raw = FK.b64decode(string.sub(frame, 2))
        local n = #raw
        if n < 36 then return nil, _c8tegqf7("\129\145\111\117\122") end
        local ctLen = n - 36
        local seq, nonce = string.sub(raw, 1, 8), string.sub(raw, 9, 20)
        local lenLE = string.char(ctLen % 256, math.floor(ctLen / 256) % 256, math.floor(ctLen / 65536) % 256, math.floor(ctLen / 16777216) % 256)
        local head = string.sub(raw, 21, 20 + math.min(ctLen, 8192))
        local tail = _c8tegqf7("")
        if ctLen > 8192 then tail = string.sub(raw, 21 + math.max(8192, ctLen - 4096), 20 + ctLen) end
        if string.sub(sha256.hmac(k.mac, _c8tegqf7("\158\137\050\097") .. seq .. nonce .. lenLE .. head .. tail), 1, 32) ~= FK.toHex(string.sub(raw, n - 15, n)) then
            return nil, _c8tegqf7("\134\152\103")
        end
        local s1, s2, s3, s4, s5, s6, s7, s8 = string.byte(seq, 1, 8)
        local seqNum = s1 + s2 * 256 + s3 * 65536 + s4 * 16777216 + (s5 + s6 * 256 + s7 * 65536 + s8 * 16777216) * 4294967296
        if V2.seen[seqNum] or seqNum + V2.WINDOW < (V2.max or 0) then return nil, _c8tegqf7("\128\156\112\107\111\108") end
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
            local tried, why = {}, _c8tegqf7("\134\152\103")
            for i = 1, 6 do
                local k = cands[i]
                if type(k) == _c8tegqf7("\129\141\114\110\096\114") and k ~= _c8tegqf7("") and not tried[k] then
                    tried[k] = true
                    local ok, text, err = pcall(V2.decrypt, hex, k)
                    if ok and text then
                        if k ~= (TOKEN_KEY or SECRET_KEY) then TOKEN_KEY = k end
                        if not V2.active then lpMark(_c8tegqf7("\134\139\097\105\125\101\115\081\094\017\078\013\102\034\058")) end
                        V2.active = true
                        return true, text
                    end
                    why = ok and tostring(err) or tostring(text)
                    if why == _c8tegqf7("\128\156\112\107\111\108") then break end
                end
            end
            frameDiag = _c8tegqf7("\210\162\118\053\046\115\110\066\071\084\024") .. tostring(#hex) .. _c8tegqf7("\210\154\104\102\124\102\060\081\079\091\093\092\050\040\048\097\066") .. why .. _c8tegqf7("\175")
            return false, _c8tegqf7("\148\139\097\106\107\053\110\070\064\084\091\075\035\041\116\115") .. why .. _c8tegqf7("\219")
        end
        if V2.active then
            frameDiag = _c8tegqf7("\210\162\108\098\105\116\127\090\010\087\074\094\043\040\116\041\007\015\005\004\027\225\172\252\244\129\201\143\197\216\167\249\242\170\133\148\157\156\147\109\087")
            return false, _c8tegqf7("\158\156\103\102\109\108\060\069\088\080\085\090\102\063\049\061\023\026\021\019")
        end
        local ok, text = pcall(decryptXOR, hex, data.token)
        if ok and frameLooksValid(text) then return ok, text end
        if #hex > 2000000 then return ok, text end
        local tried = { [tostring(TOKEN_KEY or SECRET_KEY)] = true }
        local candidates = { SECRET_KEY, _PARENT_KEY, _CFG.RUNNER_KEY, data.key, _LP_STORE and _LP_STORE.keys[SCRIPT_TAG] or nil }
        for i = 1, #candidates do
            local k = candidates[i]
            if type(k) == _c8tegqf7("\129\141\114\110\096\114") and k ~= _c8tegqf7("") and not tried[k] then
                tried[k] = true
                local ok2, alt = pcall(decryptXORNative, hex, data.token .. k)
                if ok2 and frameLooksValid(alt) then
                    TOKEN_KEY = k
                    return ok2, alt
                end
            end
        end
        frameDiag = _c8tegqf7("\210\162\102\117\111\120\121\003") .. tostring(#hex) .. _c8tegqf7("\210\154\104\102\124\102\048\003\089\069\089\077\050\062\116") .. tostring(hex:sub(1, 12)) .. _c8tegqf7("\222\217\107\098\119\102\060\087\088\088\093\091\102") .. tostring(#candidates) .. _c8tegqf7("\175")
        return ok, text
    end
    BQ.send = function(broadcastId, text)
        local req = encodeJSON({ type = _c8tegqf7("\144\139\111\102\106\118\125\080\094\110\073\074\035\062\032\050\013\007"), broadcastId = tostring(broadcastId), text = tostring(text):sub(1, 200) })
        if ws.Send then ws:Send(req) elseif ws.send then ws:send(req) end
    end
    BP.send = function(broadcastId, option)
        local req = encodeJSON({ type = _c8tegqf7("\144\139\111\102\106\118\125\080\094\110\078\080\050\040"), broadcastId = tostring(broadcastId), option = tonumber(option) or 0 })
        if ws.Send then ws:Send(req) elseif ws.send then ws:send(req) end
    end
    local function handleIncomingMessage(hexPayload)
        task.spawn(function()
            local __hmOk, __hmErr = pcall(function()
            local isPlain = hexPayload:sub(1, 1) == _c8tegqf7("\137")
            local decOk, decryptedOrErr
            if isPlain then decOk, decryptedOrErr = true, hexPayload
            else decOk, decryptedOrErr = decryptFrame(hexPayload) end
            if not decOk then
                local started = false
                pcall(function() started = (_LP_STORE and next(_LP_STORE.executed[SCRIPT_TAG] or {}) ~= nil) end)
                if not started and not _undecryptableReported and not tostring(decryptedOrErr):find(_c8tegqf7("\128\156\112\107\111\108"), 1, true) then
                    _undecryptableReported = true
                    runnerWarn(_c8tegqf7("\183\139\114\104\124\047\060\081\079\082\093\086\048\040\048\123\006\008\004\022\094\227\254\252\247\129\220\199\211\157\183\174\160\175\133\149\206\129\148\098\126\049\123\112\083\065\080\027\044\038\036\119\060\000\076\023\031\226\250\246\230\233\193\207\137\153\176\171\171\180\175\134\202\131\157\210\099\117\113\120\087\093\085\023\074\045\041\115\041\002\026\006\006\009\170"), true)
                    sendErrorReport(_c8tegqf7("\167\151\100\098\109\103\101\083\094\080\090\083\035\109\050\041\003\004\021\077\094") .. tostring(decryptedOrErr) .. frameDiag, _c8tegqf7(""))
                end
                return
            end
            if decryptedOrErr:sub(1, 1) == _c8tegqf7("\137") then
                local parseOk, parsed = pcall(HttpService.JSONDecode, HttpService, decryptedOrErr)
                if isPlain and not (parseOk and type(parsed) == _c8tegqf7("\134\152\098\107\107") and (parsed.lp_chunk ~= nil or parsed.lp_event == _c8tegqf7("\148\146\095\101\098\122\127\072\089"))) then return end
                if parseOk and type(parsed) == _c8tegqf7("\134\152\098\107\107") and (parsed.lp_event == _c8tegqf7("\129\140\112\098\124\102\121\071\079\085") or parsed.lp_event == _c8tegqf7("\161\172\080\066\092\070\089\103\111\117")) then
                    reconnectDisabled = true
                    closeWebSocket(ws)
                    return
                end
                if parseOk and type(parsed) == _c8tegqf7("\134\152\098\107\107") and parsed.lp_event == _c8tegqf7("\150\144\115\100\097\103\120\124\070\088\086\084\025\063\049\042\023\000\002\018\026") then
                    showDiscordLinkPanel(parsed, function(event)
                        local req = encodeJSON(event)
                        if ws.Send then ws:Send(req) elseif ws.send then ws:send(req) end
                    end)
                    return
                end
                if parseOk and type(parsed) == _c8tegqf7("\134\152\098\107\107") and parsed.lp_event == _c8tegqf7("\148\146\095\101\098\122\127\072\089") then
                    if type(parsed.blocks) == _c8tegqf7("\134\152\098\107\107") then
                        for bid, ent in pairs(parsed.blocks) do
                            if type(bid) == _c8tegqf7("\129\141\114\110\096\114") and type(ent) == _c8tegqf7("\134\152\098\107\107") and type(ent.b) == _c8tegqf7("\129\141\114\110\096\114") and type(ent.w) == _c8tegqf7("\129\141\114\110\096\114") then
                                ent.k = FK.sk
                                FK.ct[bid] = ent
                            end
                        end
                        lpMark(_c8tegqf7("\150\150\119\105\098\122\125\071\010\082\087\082\054\033\049\047\007"))
                    end
                    return
                end
                if parseOk and type(parsed) == _c8tegqf7("\134\152\098\107\107") and parsed.lp_event == _c8tegqf7("\150\144\115\100\097\103\120\124\070\088\086\084\025\040\038\041\013\027") then
                    showDiscordLinkError(parsed.message)
                    return
                end
                if parseOk and type(parsed) == _c8tegqf7("\134\152\098\107\107") and parsed.lp_event == _c8tegqf7("\150\144\115\100\097\103\120\124\070\088\086\084\035\041") then
                    task.spawn(hideDiscordLinkPanel, true)
                    return
                end
                if parseOk and type(parsed) == _c8tegqf7("\134\152\098\107\107") and parsed.lp_event == _c8tegqf7("\147\157\109\110\096\074\125\077\068\094\077\081\037\040\057\062\012\029") then
                    showAdminAnnouncement(parsed.title, parsed.message, parsed.duration, parsed.color, parsed.prefix, parsed.verified, parsed.ask, parsed.id, parsed.poll)
                    return
                end
                if parseOk and type(parsed) == _c8tegqf7("\134\152\098\107\107") and parsed.lp_event == _c8tegqf7("\131\140\101\116\122\124\115\077\117\067\093\076\051\033\032") then
                    if BQ.onResult then pcall(BQ.onResult, parsed.ok == true, parsed.message) end
                    return
                end
                if parseOk and type(parsed) == _c8tegqf7("\134\152\098\107\107") and parsed.lp_event == _c8tegqf7("\130\150\108\107\081\103\121\080\095\093\076") then
                    if BP.onResult then pcall(BP.onResult, parsed.ok == true, parsed.message, parsed.option, parsed.counts, parsed.total) end
                    return
                end
                if parseOk and type(parsed) == _c8tegqf7("\134\152\098\107\107") and parsed.lp_event == _c8tegqf7("\155\151\116\098\105\103\117\087\083\110\091\087\039\033\056\062\012\014\021") then
                    task.spawn(function()
                        local nonce = tostring(parsed.nonce or _c8tegqf7(""))
                        local seed = tostring(parsed.seed or _c8tegqf7(""))
                        local tampered = false
                        local reason = _c8tegqf7("")
                        local canonicalPayload = nonce .. _c8tegqf7("\220") .. seed .. _c8tegqf7("\220") .. tostring(RUN_ID or _c8tegqf7("")) .. _c8tegqf7("\220") .. tostring(CURRENT_SESSION or _c8tegqf7("")) .. _c8tegqf7("\220") .. (tampered and _c8tegqf7("\195") or _c8tegqf7("\194"))
                        local challengeKey = SECRET_KEY
                        if V2.active then challengeKey = sha256.hmac(SECRET_KEY, _c8tegqf7("\158\137\050\110\096\097\096") .. data.token) end
                        local challengeSig = sha256.hmac(challengeKey, canonicalPayload)
                        local respPayload = encodeJSON({
                            event = (_c8tegqf7("\155\151\116\098\105\103\117\087\083\110\074\090\053\061\059\053\017\012")),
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
                if parseOk and type(parsed) == _c8tegqf7("\134\152\098\107\107") and parsed.lp_chunk then
                    AUTH.rxAt = os.clock()
                    if parsed.lp_chunk == _c8tegqf7("\129") then
                        chunkState = { id = parsed.id, total = tonumber(parsed.total) or 0, len = tonumber(parsed.len) or 0, parts = {}, raw = (isPlain and parsed.raw == true) }
                    elseif parsed.lp_chunk == _c8tegqf7("\150") and chunkState and parsed.id == chunkState.id then
                        local seq = tonumber(parsed.seq) or (#chunkState.parts + 1)
                        chunkState.parts[seq] = tostring(parsed.data or _c8tegqf7(""))
                    elseif parsed.lp_chunk == _c8tegqf7("\151") and chunkState and parsed.id == chunkState.id then
                        local full = table.concat(chunkState.parts)
                        local expectedLen = chunkState.len
                        local chunkRaw = chunkState.raw
                        chunkState = nil
                        if #full == expectedLen then
                            local decOkChunk, unencryptedScript
                            if chunkRaw then decOkChunk, unencryptedScript = true, full
                            else decOkChunk, unencryptedScript = decryptFrame(full) end
                            if chunkRaw and unencryptedScript:sub(1, 1) ~= _c8tegqf7("\137") then decOkChunk = false; unencryptedScript = _c8tegqf7("\128\152\119\039\126\116\101\079\069\080\092\031\047\062\116\053\013\029\080\022\016\165\233\229\255\207\220") end
                            if decOkChunk and unencryptedScript:sub(1, 1) == _c8tegqf7("\137") then
                                local evOk, ev = pcall(HttpService.JSONDecode, HttpService, unencryptedScript)
                                if evOk and type(ev) == _c8tegqf7("\134\152\098\107\107") and ev.lp_event == _c8tegqf7("\148\146\095\101\098\122\127\072\089") and type(ev.blocks) == _c8tegqf7("\134\152\098\107\107") then
                                    for bid, ent in pairs(ev.blocks) do
                                        if type(bid) == _c8tegqf7("\129\141\114\110\096\114") and type(ent) == _c8tegqf7("\134\152\098\107\107") and type(ent.b) == _c8tegqf7("\129\141\114\110\096\114") and type(ent.w) == _c8tegqf7("\129\141\114\110\096\114") then
                                            ent.k = FK.sk
                                            FK.ct[bid] = ent
                                        end
                                    end
                                    lpMark(_c8tegqf7("\150\150\119\105\098\122\125\071\010\082\087\082\054\033\049\047\007"))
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
                                runnerWarn(_c8tegqf7("\177\145\117\105\101\053\120\070\073\067\065\079\050\036\059\053\066\012\002\005\017\247\182\179") .. tostring(unencryptedScript))
                                sendErrorReport(_c8tegqf7("\145\145\117\105\101\112\120\003\089\082\074\086\054\057\116\063\007\010\002\014\014\241\229\252\244\129\206\206\223\209\161\175\232\249") .. tostring(unencryptedScript), _c8tegqf7(""))
                            end
                        else
                            runnerWarn(_c8tegqf7("\161\154\114\110\126\097\060\071\069\070\086\083\041\044\048\123\021\008\003\087\023\235\239\252\247\209\196\202\194\216\255\235\162\181\133\134\157\144\220\113\111\060\125\103\067\078\065\079\039\105\036\063\059\069\031\016\008\232\248\251\184"), true)
                            sendErrorReport(_c8tegqf7("\145\145\117\105\101\112\120\003\089\082\074\086\054\057\116\041\007\008\003\004\027\232\238\255\227\129\206\206\223\209\161\175\242\241\140\130\128\146\136\107\042\124\113\108\075\076\064\088\042\096"), _c8tegqf7(""))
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
                runnerWarn(_c8tegqf7("\183\139\114\104\124\047\060\064\069\068\084\091\102\035\059\047\066\025\002\024\029\224\255\224\186\197\201\219\215\157\162\185\189\180\192\147\134\144\220\112\111\099\110\122\084\013\028") .. tostring(__hmErr) .. _c8tegqf7("\219\194\032\119\098\112\125\080\079\017\074\090\107\040\044\062\001\028\004\018\094\241\228\246\186\210\203\221\223\205\176\229"), true)
                sendErrorReport(_c8tegqf7("\180\139\097\106\107\053\116\066\068\085\084\090\052\109\049\041\016\006\002\077\094") .. tostring(__hmErr) .. frameDiag, _c8tegqf7(""))
            end
        end)
    end
    bindSignal(_c8tegqf7("\189\151\077\098\125\102\125\068\079"), _c8tegqf7("\157\151\109\098\125\102\125\068\079"), handleIncomingMessage)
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
            local payload = encodeJSON({ event = _c8tegqf7("\154\156\097\117\122\119\121\066\094"), timestamp = os.time() })
            local sentOk = pcall(function()
                if ws.Send then ws:Send(payload)
                elseif ws.send then ws:send(payload) end
            end)
            if sentOk then deadSends = 0
            else
                deadSends = deadSends + 1
                if deadSends >= 2 and onDisconnectFn then
                    runnerLog(_c8tegqf7("\177\150\110\105\107\118\104\074\069\095\024\083\041\062\032\123\074\029\024\018\094\246\227\240\241\196\220\143\197\201\171\187\162\188\132\199\143\150\159\102\122\101\113\113\065\013\080\090\054\040\121"))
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
        if _geDc and type(_geDc._luaprotect_last_connect_attempt) == _c8tegqf7("\156\140\109\101\107\103") then
            local globalAttempt = _geDc._luaprotect_last_connect_attempt
            if globalAttempt ~= MY_LAST_CONNECT_ATTEMPT and (os.clock() - globalAttempt) < 3 then
                reconnectDisabled = true
            end
        end
        local closeCode = tonumber(code)
        local closeReason = type(reason) == _c8tegqf7("\129\141\114\110\096\114") and reason or _c8tegqf7("")
        local function readCloseEvent(value)
            if type(value) ~= _c8tegqf7("\134\152\098\107\107") and type(value) ~= _c8tegqf7("\135\138\101\117\106\116\104\066") then return nil, nil end
            local eventCode, eventReason
            pcall(function()
                eventCode = tonumber(value.code or value.Code or value.statusCode or value.status or value.closeCode)
                eventReason = value.reason or value.Reason or value.message or value.Message
            end)
            return eventCode, eventReason and tostring(eventReason) or nil
        end
        local eventCode, eventReason = readCloseEvent(code)
        if eventCode then closeCode = eventCode end
        if eventReason and eventReason ~= _c8tegqf7("") then closeReason = eventReason end
        if not closeCode then
            local secondCode, secondReason = readCloseEvent(reason)
            closeCode = secondCode or tonumber(reason)
            if secondReason and secondReason ~= _c8tegqf7("") then closeReason = secondReason end
        end
        if closeReason ~= _c8tegqf7("") then lastConnectFailure = closeReason elseif closeCode then lastConnectFailure = _c8tegqf7("\145\149\111\116\107\113\060\065\083\017\075\090\052\059\049\041\066\065\019\024\026\224\172") .. tostring(closeCode) .. _c8tegqf7("\219") end
        if closeCode == 4008 or closeReason:find(_c8tegqf7("\161\140\112\098\124\102\121\071\079\085"), 1, true) then
            reconnectDisabled = true
        end
        if not usePoll then
            local lived = connectionOpenedAt and (os.clock() - connectionOpenedAt) or 0
            if closeReason:find(_c8tegqf7("\134\139\097\105\125\101\115\081\094\017\093\077\052\034\038"), 1, true) then
                if lived < 5 then rotateWsHost() end
                LP_POLL.noteWsFailure(closeReason .. _c8tegqf7("\210\209\097\097\122\112\110\003") .. string.format(_c8tegqf7("\215\215\048\097"), lived) .. _c8tegqf7("\129\208"))
            elseif lived >= 5 then
                LP_POLL.failStreak = 0
            end
        elseif closeReason:find(_c8tegqf7("\130\150\108\107\046\097\110\066\068\066\072\080\052\057\116\062\016\027\031\005"), 1, true) or closeReason:find(_c8tegqf7("\129\156\115\116\103\122\114\003\079\073\072\086\052\040\048"), 1, true) then
            LP_POLL.diag(_c8tegqf7("\148\152\108\107\108\116\127\072\117\087\089\086\042\040\048"), closeReason, nil, _c8tegqf7("\128\140\110\105\103\123\123"))
        end
        if closeCode == 1012 or closeReason:find(_c8tegqf7("\161\156\114\113\107\103\060\081\079\066\076\094\052\057\061\053\005"), 1, true) then
            lastFailWasTransient = true
        end
        lastCloseWasBusy = closeCode == 4013 or closeCode == 4029
            or closeReason:find(_c8tegqf7("\147\141\032\100\111\101\125\064\067\069\065"), 1, true) ~= nil
            or closeReason:find(_c8tegqf7("\166\150\111\039\099\116\114\090\010\082\087\081\037\056\038\041\007\007\004"), 1, true) ~= nil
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
        if code ~= nil and type(code) == _c8tegqf7("\156\140\109\101\107\103") then table.insert(parts, _c8tegqf7("\145\150\100\098\051") .. tostring(code)) end
        if code ~= nil and type(code) == _c8tegqf7("\129\141\114\110\096\114") and code ~= _c8tegqf7("") then table.insert(parts, _c8tegqf7("\145\150\100\098\051") .. code) end
        if reason ~= nil and tostring(reason) ~= _c8tegqf7("") and type(reason) ~= _c8tegqf7("\135\138\101\117\106\116\104\066") then table.insert(parts, _c8tegqf7("\128\156\097\116\097\123\033") .. tostring(reason)) end
        local detail = (#parts > 0) and (_c8tegqf7("\210\209") .. table.concat(parts, _c8tegqf7("\222\217")) .. _c8tegqf7("\219")) or _c8tegqf7("\210\209\099\104\096\123\121\064\094\088\087\081\102\041\038\052\018\025\021\019\082\165\226\252\186\194\196\192\197\216\228\168\189\189\133\206")
        if isCurrentSession() then
        end
    end
    onDisconnectFn = onDisconnect
    bindSignal(_c8tegqf7("\189\151\067\107\097\102\121"), _c8tegqf7("\157\151\099\107\097\102\121"), onDisconnect)
    local function handleIncomingError(err)
        runnerLog(_c8tegqf7("\165\170\032\098\124\103\115\081\016\017") .. tostring(err))
        onDisconnect()
    end
    bindSignal(_c8tegqf7("\189\151\069\117\124\122\110"), _c8tegqf7("\157\151\101\117\124\122\110"), handleIncomingError)
    return ws, false
end
local CONTINUOUS_SESSION = ((_CFG.CONTINUOUS_SESSION ~= nil and _CFG.CONTINUOUS_SESSION ~= _c8tegqf7("")) and _CFG.CONTINUOUS_SESSION or "0") == _c8tegqf7("\195")
local teleportHandoffRegistered = false
local function registerTeleportHandoff()
    if not CONTINUOUS_SESSION or teleportHandoffRegistered then return end
    teleportHandoffRegistered = true
    local lastWhy = nil
    for attempt = 1, 5 do
        local handoffOk, handoffBody, handoffRetry = makeRequest(HOST_URL .. _c8tegqf7("\221\152\112\110\033\103\105\077\068\084\074\018\046\044\058\063\013\015\022"), {
            userId = userId, hwid = hwid, scriptId = SCRIPT_ID,
            runnerId = RUNNER_ID, sessionId = CURRENT_SESSION, runId = RUN_ID,
        }, false)
        if handoffOk and handoffBody then
            local parsedOk, handoffData = pcall(HttpService.JSONDecode, HttpService, handoffBody)
            if parsedOk and handoffData and handoffData.token then
                local relaunchUrl = HOST_URL .. _c8tegqf7("\221\152\112\110\033\103\105\077\068\084\074\018\052\040\055\052\012\007\021\020\010\170") .. SCRIPT_ID .. _c8tegqf7("\205\145\097\105\106\122\122\069\023") .. tostring(handoffData.token)
                local relaunchChunk = string.format(_c8tegqf7("\158\150\099\102\098\053\105\030\015\064\024\089\041\063\116\050\095\088\092\079\094\225\227\179\246\206\203\206\218\157\171\160\254\170\221\151\141\148\144\111\034\119\109\113\069\089\093\084\044\097\121\119\044\000\024\006\008\239\168\232\247\240\193\145\250\205\180\183\137\176\168\203\159\216\216\154\104\105\061\059\075\079\016\088\085\101\045\061\062\065\028\022\006\024\172\248\187\164\157\133\221\193\206\170\164\182\250\255\135\131\144\219\033\122\046\039\062\081\068\086\084\097\036\032\053\060\008\075\020\068\236\232\239\241\239\215\216\216\214\216\238\190\253\251\139\143\208\145\222\113\100\118\116\001\090\074\066\072\054\037\114\063\072\078\078\016\018\231\170\244\246\251\134\217\213\200\169\231\167\182\183\145\196\158\155\117\096\033\123\116\074\003\091\019\114\107\127\101\117\074\074\020\022\027"), relaunchUrl)
                pcall(function()
                    if syn and syn.queue_on_teleport then syn.queue_on_teleport(relaunchChunk)
                    elseif queue_on_teleport then queue_on_teleport(relaunchChunk)
                    elseif krnl and krnl.queue_on_teleport then krnl.queue_on_teleport(relaunchChunk) end
                end)
                return
            end
        end
        lastWhy = tostring(handoffBody or _c8tegqf7(""))
        if lastWhy == _c8tegqf7("\161\172\080\066\092\070\089\103\111\117") or lastWhy:sub(1, 7) == _c8tegqf7("\176\184\078\073\075\081\038") then
            teleportHandoffRegistered = false
            runnerQuiet(_c8tegqf7("\166\156\108\098\126\122\110\087\010\089\089\081\034\034\050\061\066\007\031\003\094\247\233\244\243\210\220\202\196\216\160\241\242") .. lastWhy:sub(1, 120))
            return
        end
        if attempt < 5 then task.wait(math.max(attempt * 2, tonumber(handoffRetry) or 0)) end
    end
    teleportHandoffRegistered = false
    runnerQuiet(_c8tegqf7("\177\150\117\107\106\053\114\076\094\017\074\090\033\036\039\047\007\027\080\020\017\235\248\250\244\212\199\218\197\144\183\174\161\170\137\136\128\213\148\098\100\117\119\121\064\023\020") .. tostring(lastWhy or _c8tegqf7("\135\151\107\105\097\098\114")):sub(1, 120))
end
task.spawn(function()
    local okGui, GuiService = pcall(function() return game:GetService(_c8tegqf7("\181\140\105\084\107\103\106\074\073\084")) end)
    if not okGui or not GuiService then return end
    local function isKick(message)
        local m = tostring(message or _c8tegqf7("")):lower()
        if m == _c8tegqf7("") then return false end
        return m:find(_c8tegqf7("\155\157\108\098"), 1, true) ~= nil
            or m:find(_c8tegqf7("\153\144\099\108\107\113"), 1, true) ~= nil
            or m:find(_c8tegqf7("\144\152\110\105\107\113"), 1, true) ~= nil
            or m:find(_c8tegqf7("\150\144\115\100\097\123\114\070\073\069\093\091"), 1, true) ~= nil
            or m:find(_c8tegqf7("\158\150\115\115\046\118\115\077\068\084\091\075\047\034\058"), 1, true) ~= nil
            or m:find(_c8tegqf7("\151\139\114\104\124\053\127\076\078\084\002\031\116\122"), 1, true) ~= nil
            or m:find(_c8tegqf7("\151\139\114\104\124\053\127\076\078\084\002\031\116\123"), 1, true) ~= nil
    end
    local function dropForKick(message)
        if reconnectDisabled then return end
        reconnectDisabled = true
        if hbThread then pcall(task.cancel, hbThread) end
        local sock = _LP_STORE and _LP_STORE.sockets[SCRIPT_TAG]
        if not sock and SCRIPT_TAG == _c8tegqf7("\150\156\102\102\123\121\104") then
            local _ge = safeGenv()
            sock = (_ge and _ge.sentinel_ws) or (shared and shared.sentinel_ws) or (_G and _G.sentinel_ws)
        end
        if sock then closeWebSocket(sock) end
        runnerQuiet(_c8tegqf7("\190\156\102\115\046\097\116\070\010\086\089\082\035\109\124") .. tostring(message) .. _c8tegqf7("\219\194\032\099\103\102\127\076\068\095\093\092\050\040\048\123\004\027\031\026\094\201\249\242\202\211\199\219\211\222\176"))
    end
    pcall(function()
        local errConn
        errConn = GuiService.ErrorMessageChanged:Connect(function()
            if not isCurrentSession() then pcall(function() errConn:Disconnect() end) return end
            local message = _c8tegqf7("")
            pcall(function() message = GuiService:GetErrorMessage() end)
            if message == _c8tegqf7("") then pcall(function() message = GuiService.ErrorMessage end) end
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
            runnerWarn(_c8tegqf7("\177\150\117\107\106\053\114\076\094\017\075\075\039\063\032\123\022\001\021\087\013\230\254\250\234\213\136\135\216\210\228\185\183\170\144\136\128\134\153\035\108\099\119\114\006\089\092\094\098\058\053\037\040\000\030") .. (lastConnectFailure and (_c8tegqf7("\200\217") .. lastConnectFailure) or _c8tegqf7("")) .. _c8tegqf7("\219\215\032\068\102\112\127\072\010\072\087\074\052\109\055\052\012\007\021\020\010\236\227\253\182\129\220\199\211\211\228\185\183\244\133\159\139\150\137\119\111\049\113\107\008"))
            return
        end
        if check == 3 then
            runnerWarn(_c8tegqf7("\177\150\110\105\107\118\104\070\078\029\024\093\051\057\116\047\010\012\080\004\027\247\250\246\232\129\198\202\192\216\182\235\182\188\140\142\152\144\142\102\110\049\108\119\067\013\071\088\048\032\032\035\112\069\062\022\087\228\240\234\245\232\208\206\146\208\180\252\238\188\186\195\158\153\145\140\038\102\113\126\082\090\016\095\095\053\060\054\052\008\006\008\090\093\240\238\254\245\128\211\198\208\156\176\169\163\177\175\146\205\155\140\108\108\098\057"))
            return
        end
        runnerWarn(_c8tegqf7("\177\150\110\105\107\118\104\070\078\029\024\093\051\057\116\047\010\012\080\004\029\247\229\227\238\129\192\206\197\157\170\164\166\249\129\149\156\156\138\102\110\049\097\122\082\013\025\027\048\044\051\056\048\011\009\016\014\232\230\232\182\181\208\217\203\153") .. check .. _c8tegqf7("\221\203\041"))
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
        if not activeWs and SCRIPT_TAG == _c8tegqf7("\150\156\102\102\123\121\104") then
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
                    runnerWarn(_c8tegqf7("\166\145\101\039\125\112\110\085\079\067\024\086\053\109\054\046\017\016\080\022\016\225\172\240\245\212\196\203\150\211\171\191\242\187\133\199\156\144\157\096\098\116\124\063\071\075\064\094\048\105\035\050\040\000\030\018\022\161\233\251\226\248\201\219\198\202\238\231\158\185\185\130\153\148\216\141\099\032\113\099\071\074\069\067\091\101\056\059\063\065\027\012\004\020\244\255\178\240\206\135\207\149\209\170\164\164\172\186\200"))
                    break
                end
                local delay = math.min(BUSY_MIN_DELAY * (2 ^ (busyRetries - 1)), 120)
                delay = delay * (0.75 + math.random() * 0.5) + math.random() * 5
                runnerQuiet(_c8tegqf7("\161\156\114\113\107\103\060\065\095\066\065\031\107\109\038\062\022\027\009\030\016\226\172\250\244\129") .. string.format(_c8tegqf7("\215\215\048\097"), delay) .. _c8tegqf7("\129\215\046\041"))
                waitWithCountdown(delay)
            else
                retries = retries + 1
                if retries > ((recoveringFromStable or lastFailWasTransient) and MAX_RETRIES_AFTER_STABLE or MAX_RETRIES)
                    and not LP_POLL.active() and LP_POLL.requestFn() and not reconnectDisabled
                    and tostring(lastConnectFailure or _c8tegqf7("")):find(_c8tegqf7("\134\139\097\105\125\101\115\081\094\017\093\077\052\034\038"), 1, true) then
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
                        LP_POLL.diag(_c8tegqf7("\149\152\118\098\081\096\108"), lastConnectFailure or _c8tegqf7("\145\150\117\107\106\053\114\076\094\017\091\080\040\035\049\056\022"), _c8tegqf7("\128\156\116\117\103\112\111\003") .. tostring(retries) .. (scriptRan and _c8tegqf7("\222\217\115\100\124\124\108\087\010\070\089\076\102\063\033\053\012\000\030\016") or _c8tegqf7("\222\217\115\100\124\124\108\087\010\095\087\075\102\062\032\058\016\029\021\019")), scriptRan and _c8tegqf7("\128\140\110\105\103\123\123") or _c8tegqf7("\145\150\110\105\107\118\104"))
                        if executorSupported and scriptRan then
                            runnerWarn(_c8tegqf7("\190\150\115\115\046\097\116\070\010\082\087\081\040\040\055\047\011\006\030\087\010\234\172\223\239\192\248\221\217\201\161\168\166\249\129\137\138\213\159\108\127\125\124\063\072\066\064\027\048\044\035\035\049\023\009\083\019\245") .. (lastConnectFailure and (_c8tegqf7("\210\212\032") .. lastConnectFailure) or _c8tegqf7("")) .. _c8tegqf7("\220\217\084\111\107\053\111\064\088\088\072\075\102\038\049\062\018\026\080\005\011\235\226\250\244\198\147\143\196\216\233\174\170\188\131\146\154\144\220\106\126\049\108\112\006\095\081\088\045\039\062\050\061\017\066"))
                        elseif executorSupported then
                            runnerWarn(_c8tegqf7("\177\150\117\107\106\053\114\076\094\017\091\080\040\035\049\056\022\073\004\024\094\241\228\246\186\210\205\221\192\216\182") .. (lastConnectFailure and (_c8tegqf7("\210\212\032") .. lastConnectFailure) or _c8tegqf7("")) .. _c8tegqf7("\220\217\084\111\107\053\111\064\088\088\072\075\102\058\053\040\066\007\031\003\094\246\248\242\232\213\205\203\141\157\180\167\183\184\147\130\206\135\153\046\111\105\125\124\083\089\081\027\043\061\126"))
                        else
                            runnerWarn(_c8tegqf7("\171\150\117\117\046\112\100\070\073\068\076\080\052\109\061\040\066\004\025\004\013\236\226\244\186\199\205\206\194\200\182\174\161\249\172\146\143\165\142\108\126\116\123\107\006\067\081\094\038\058\126\119\010\023\021\083\027\161\251\250\230\237\203\217\198\220\164\231\171\173\185\128\159\133\151\141\038\037\080\126\078\093\081\027\030\018\045\037\063\077\072\060\015\019\229\251\225\252\140\135\229\199\210\175\230\241\158\179\147\149\129\136\046\041\067\096\119\067\088\031\026\012\041\044\037\045\008\004\027\013\169\169"), true)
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
            lastFailWasTransient = (not ws) and failReason == _c8tegqf7("\166\171\065\073\093\092\089\109\126")
            if (not ws) and failReason == _c8tegqf7("\161\177\069\067") then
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
                if SCRIPT_TAG == _c8tegqf7("\150\156\102\102\123\121\104") then
                    local _ge = safeGenv()
                    if _ge then _ge.sentinel_auth_passed = true
                    elseif shared then shared.sentinel_auth_passed = true end
                end
            end
        end
    end
    local finalWs = (_LP_STORE and _LP_STORE.sockets[SCRIPT_TAG])
    local _geFinal = safeGenv()
    if not finalWs and SCRIPT_TAG == _c8tegqf7("\150\156\102\102\123\121\104") then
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
    runnerWarn(_c8tegqf7("\187\151\116\098\124\123\125\079\010\084\074\077\041\063\110\123") .. tostring(__mainErr) .. _c8tegqf7("\210\212\032\119\098\112\125\080\079\017\074\090\107\040\044\062\001\028\004\018\094\241\228\246\186\210\203\221\223\205\176\229"))
  end
end)
end, function(e) return e end)
if not __lpOk then __lpFatal(__lpErr) end