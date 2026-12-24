-- ===== antiware AC bypass (runs first) =====
do
local LocalPlayer = LocalPlayer or (game:GetService("Players") and game:GetService("Players").LocalPlayer)
local _stbl
pcall(function()
_stbl = hookfunction(getrenv().setmetatable, newcclosure(function(tbl, mt)
    if mt and typeof(mt) == "table" and rawget(mt, "__mode") == "kv" then
        local tr = debug.traceback()
        if tr:find("MiscellaneousController") then
            return _stbl({1,2,3}, {})
        end
    end
    return _stbl(tbl, mt)
end))
end)

coroutine.wrap(function()
    pcall(function()
        local function _proc(o)
            pcall(function()
                if o:IsA("LocalScript") or o:IsA("ModuleScript") then
                    local _s, nm = pcall(function() return o.Name:lower() end)
                    if not _s or not nm then return end
                    local _tags = {"anticheat","ac","detection","ban","kick","security","moderation"}
                    for _i = 1, #_tags do
                        if nm:find(_tags[_i]) then
                            pcall(function() o.Disabled = true end)
                            break
                        end
                    end
                end
            end)
        end
        pcall(function()
            local _desc = game:GetDescendants()
            for _i = 1, #_desc do _proc(_desc[_i]) end
        end)
        pcall(function() game.DescendantAdded:Connect(_proc) end)
    end)
    pcall(function()
        local _nc = game:GetService("NetworkClient")
        if not _nc then return end
        _nc.ChildAdded:Connect(function(ch)
            pcall(function()
                local _ok, _n = pcall(function() return ch.Name:lower() end)
                if _ok and _n then
                    if _n:find("anticheat") or _n:find("detection") then
                        pcall(function() ch:Destroy() end)
                    end
                end
            end)
        end)
    end)
end)()

local _fakeEv
pcall(function()
    _fakeEv = Instance.new("RemoteEvent")
    _fakeEv.Name = "ClientAlert"
    _fakeEv.Parent = LocalPlayer
end)

pcall(function()
    local _rf = game:GetService("ReplicatedFirst")
    local _tgt = _rf:WaitForChild("LocalScript3", 10)
    local _ct = 0
    local _gc = getgc(false)
    for _i = 1, #_gc do
        local _fn = _gc[_i]
        if type(_fn) ~= "function" then continue end
        local _ok1, _env = pcall(getfenv, _fn)
        if not _ok1 or type(_env) ~= "table" then continue end
        local _ok2, _scr = pcall(function() return rawget(_env, "script") end)
        if not _ok2 or not _scr or typeof(_scr) ~= "Instance" then continue end
        local _ok3, _ss = pcall(tostring, _scr)
        if not _ok3 then continue end
        if not (_scr == _tgt or (type(_ss) == "string" and _ss:find("LoadingScreen"))) then continue end
        local _ok4, _consts = pcall(debug.getconstants, _fn)
        if not _ok4 or type(_consts) ~= "table" then continue end
        for _j = 1, #_consts do
            local _c = _consts[_j]
            if type(_c) == "string" and (_c:find("TakeTheL") or _c:find("ban") or _c:find("kick")) then
                pcall(function()
                    hookfunction(_fn, function() end)
                    _ct += 1
                end)
                break
            end
        end
    end
end)
end
-- ===== end AC bypass =====
-- antiware key loader.  usage:  loadstring(game:HttpGet(".../loader.lua"))()
-- shows a key panel in-game. the buyer pastes a self-contained key; the baked WRAPKEY unwraps the master, then the script runs.
-- the key carries the master + its duration; the duration counts from first use and is remembered locally (no server / no key list).
local BASE = "https://raw.githubusercontent.com/justesereikaite-ui/l/claude/modest-davinci-txc2kq/"
local DISCORD = "https://discord.gg/H2HkgPxJn"
local function fresh() return "?v=" .. tostring(math.random(1, 1000000000)) end
local HttpService = game:GetService("HttpService")
local band, bxor, bnot, rrot, rsh, lrot, extract, byte, schar =
    bit32.band, bit32.bxor, bit32.bnot, bit32.rrotate, bit32.rshift, bit32.lrotate, bit32.extract, string.byte, string.char

-- SHA-256 (validated against hashlib)
local SK = {
0x428a2f98,0x71374491,0xb5c0fbcf,0xe9b5dba5,0x3956c25b,0x59f111f1,0x923f82a4,0xab1c5ed5,
0xd807aa98,0x12835b01,0x243185be,0x550c7dc3,0x72be5d74,0x80deb1fe,0x9bdc06a7,0xc19bf174,
0xe49b69c1,0xefbe4786,0x0fc19dc6,0x240ca1cc,0x2de92c6f,0x4a7484aa,0x5cb0a9dc,0x76f988da,
0x983e5152,0xa831c66d,0xb00327c8,0xbf597fc7,0xc6e00bf3,0xd5a79147,0x06ca6351,0x14292967,
0x27b70a85,0x2e1b2138,0x4d2c6dfc,0x53380d13,0x650a7354,0x766a0abb,0x81c2c92e,0x92722c85,
0xa2bfe8a1,0xa81a664b,0xc24b8b70,0xc76c51a3,0xd192e819,0xd6990624,0xf40e3585,0x106aa070,
0x19a4c116,0x1e376c08,0x2748774c,0x34b0bcb5,0x391c0cb3,0x4ed8aa4a,0x5b9cca4f,0x682e6ff3,
0x748f82ee,0x78a5636f,0x84c87814,0x8cc70208,0x90befffa,0xa4506ceb,0xbef9a3f7,0xc67178f2 }
local function sha256(msg)
    local H = {0x6a09e667,0xbb67ae85,0x3c6ef372,0xa54ff53a,0x510e527f,0x9b05688c,0x1f83d9ab,0x5be0cd19}
    local len = #msg
    msg = msg .. "\128"
    while #msg % 64 ~= 56 do msg = msg .. "\0" end
    local bitlen = len * 8
    for i = 7, 0, -1 do msg = msg .. schar(math.floor(bitlen / 2 ^ (8 * i)) % 256) end
    for chunk = 1, #msg, 64 do
        local w = {}
        for i = 0, 15 do
            local a, b, c, d = byte(msg, chunk + i * 4, chunk + i * 4 + 3)
            w[i] = a * 16777216 + b * 65536 + c * 256 + d
        end
        for i = 16, 63 do
            local s0 = bxor(rrot(w[i-15], 7), rrot(w[i-15], 18), rsh(w[i-15], 3))
            local s1 = bxor(rrot(w[i-2], 17), rrot(w[i-2], 19), rsh(w[i-2], 10))
            w[i] = (w[i-16] + s0 + w[i-7] + s1) % 4294967296
        end
        local a,b,c,d,e,f,g,h = H[1],H[2],H[3],H[4],H[5],H[6],H[7],H[8]
        for i = 0, 63 do
            local S1 = bxor(rrot(e, 6), rrot(e, 11), rrot(e, 25))
            local ch = bxor(band(e, f), band(bnot(e), g))
            local t1 = (h + S1 + ch + SK[i+1] + w[i]) % 4294967296
            local S0 = bxor(rrot(a, 2), rrot(a, 13), rrot(a, 22))
            local maj = bxor(band(a, b), band(a, c), band(b, c))
            local t2 = (S0 + maj) % 4294967296
            h=g; g=f; f=e; e=(d + t1) % 4294967296; d=c; c=b; b=a; a=(t1 + t2) % 4294967296
        end
        H[1]=(H[1]+a)%4294967296 H[2]=(H[2]+b)%4294967296 H[3]=(H[3]+c)%4294967296 H[4]=(H[4]+d)%4294967296
        H[5]=(H[5]+e)%4294967296 H[6]=(H[6]+f)%4294967296 H[7]=(H[7]+g)%4294967296 H[8]=(H[8]+h)%4294967296
    end
    local out = {}
    for i = 1, 8 do
        local v = H[i]
        out[i] = schar(math.floor(v/16777216)%256, math.floor(v/65536)%256, math.floor(v/256)%256, v%256)
    end
    return table.concat(out)
end
local function hex2bytes(h)
    local t = {}
    for i = 1, #h, 2 do t[#t + 1] = schar(tonumber(h:sub(i, i + 1), 16)) end
    return table.concat(t)
end
local B64 = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
local DEC = {}
for i = 1, 64 do DEC[B64:sub(i, i)] = i - 1 end
local function b64decode(data)
    local out, acc, bits = {}, 0, 0
    for i = 1, #data do
        local c = data:sub(i, i)
        if c == "=" then break end
        local v = DEC[c]
        if v then
            acc = acc * 64 + v; bits = bits + 6
            if bits >= 8 then
                bits = bits - 8
                out[#out + 1] = schar(math.floor(acc / 2 ^ bits) % 256)
                acc = acc % (2 ^ bits)
            end
        end
    end
    return table.concat(out)
end
local function chacha(key32, nonce, data)
    local s = { 0x61707865, 0x3320646e, 0x79622d32, 0x6b206574 }
    for i = 0, 7 do
        local b1, b2, b3, b4 = byte(key32, i * 4 + 1, i * 4 + 4)
        s[5 + i] = b1 + b2 * 256 + b3 * 65536 + b4 * 16777216
    end
    s[13] = 1
    for i = 0, 2 do
        local b1, b2, b3, b4 = byte(nonce, i * 4 + 1, i * 4 + 4)
        s[14 + i] = b1 + b2 * 256 + b3 * 65536 + b4 * 16777216
    end
    local out, w = {}, {}
    for at = 0, #data - 1, 64 do
        for i = 1, 16 do w[i] = s[i] end
        local function q(a, b, c, d)
            local A, B, C, D = w[a], w[b], w[c], w[d]
            A = (A + B) % 4294967296 D = lrot(bxor(D, A), 16)
            C = (C + D) % 4294967296 B = lrot(bxor(B, C), 12)
            A = (A + B) % 4294967296 D = lrot(bxor(D, A), 8)
            C = (C + D) % 4294967296 B = lrot(bxor(B, C), 7)
            w[a], w[b], w[c], w[d] = A, B, C, D
        end
        for _ = 1, 10 do
            q(1, 5, 9, 13) q(2, 6, 10, 14) q(3, 7, 11, 15) q(4, 8, 12, 16)
            q(1, 6, 11, 16) q(2, 7, 12, 13) q(3, 8, 9, 14) q(4, 5, 10, 15)
        end
        local text = {}
        for i = 1, 16 do
            local word, k = (w[i] + s[i]) % 4294967296, at + i * 4 - 3
            text[i] = schar(bxor(byte(data, k), extract(word, 0, 8)), bxor(byte(data, k + 1), extract(word, 8, 8)),
                bxor(byte(data, k + 2), extract(word, 16, 8)), bxor(byte(data, k + 3), extract(word, 24, 8)))
        end
        out[#out + 1] = table.concat(text)
        s[13] = s[13] + 1
    end
    return table.concat(out)
end

-- keys are self-contained: base64( nonce(12) + ChaCha20(WRAPKEY, nonce, "antiware" + master(32 raw) + dur(4 bytes BE)) ).
-- the duration lives inside the key and is counted from FIRST use (the loader saves the unlock locally).
-- validation needs no server and no key list: decrypt with the baked WRAPKEY, check the "antiware" magic.
-- returns: master (32 raw bytes) or nil, reason ("ok" | "invalid"), and duration in seconds (0 = lifetime).
local WRAPKEY = hex2bytes("cf9ccc7eeb38e379e14b92368203123016da927adbe5ec35c807a1fd8ebfe967")
local function validate(key)
    key = tostring(key):gsub("%s+", "")
    local ok, raw = pcall(b64decode, key)
    if not ok or type(raw) ~= "string" or #raw ~= 76 then return nil, "invalid", 0 end   -- 12 nonce + 64 ciphertext, fixed
    local pt = chacha(WRAPKEY, raw:sub(1, 12), raw:sub(13))
    if pt:sub(1, 8) ~= "antiware" then return nil, "invalid", 0 end
    local master = pt:sub(9, 40)        -- 32 raw bytes
    local b1, b2, b3, b4 = byte(pt, 41, 44)
    local dur = ((b1 * 256 + b2) * 256 + b3) * 256 + b4
    return master, "ok", dur
end

local function runScript(master)       -- master = 32 raw bytes
    local sraw = b64decode(game:HttpGet(BASE .. "script.enc" .. fresh()))
    local script = chacha(master, sraw:sub(1, 12), sraw:sub(13))
    if script:sub(1, 8) ~= "antiware" then error("antiware: script decrypt failed", 0) end
    return assert(loadstring(script:sub(9), "=antiware"))()
end

local function durLabel(sec)
    if sec <= 0 then return "lifetime" end
    if sec >= 31536000 then return math.floor(sec / 31536000) .. " year(s)" end
    if sec >= 86400 then return math.floor(sec / 86400) .. " day(s)" end
    if sec >= 3600 then return math.floor(sec / 3600) .. " hour(s)" end
    return math.max(1, math.floor(sec / 60)) .. " min"
end

-- local unlock persistence: once a key is accepted, remember it + its expiry so the panel is skipped until it runs out.
local LKFILE = "antiware_unlock.txt"
local function savedUnlock()
    local ok, c = pcall(function() return (isfile and isfile(LKFILE)) and readfile(LKFILE) or nil end)
    if ok and type(c) == "string" then
        local k, e = c:match("^(.-)|(%-?%d+)$")
        if k then return k, tonumber(e) end
    end
    return nil
end
local function writeUnlock(key, exp) pcall(function() if writefile then writefile(LKFILE, key .. "|" .. tostring(exp)) end end) end
local function clearUnlock() pcall(function() if (isfile and isfile(LKFILE)) and delfile then delfile(LKFILE) end end) end

-- if this device already entered a key that is still inside its time, run straight away with no panel
do
    local skey, sexp = savedUnlock()
    if skey and sexp then
        if sexp == 0 or os.time() < sexp then
            local master = validate(skey)                     -- offline, no server needed
            if master then return runScript(master) end       -- still valid -> in, no panel
            clearUnlock()                                     -- stored key no longer decodes; wipe it
        else
            clearUnlock()   -- their time ran out
        end
    end
end

-- ============ in-game key panel ============
local function New(class, props)
    local o = Instance.new(class)
    for k, v in pairs(props) do o[k] = v end
    return o
end
local function uiParent()
    local ok, h = pcall(function() return gethui and gethui() end)
    if ok and h then return h end
    return game:GetService("CoreGui")
end

local gui = New("ScreenGui", { Name = "antiware_" .. tostring(math.random(1e5, 1e6)), ResetOnSpawn = false, IgnoreGuiInset = true, ZIndexBehavior = Enum.ZIndexBehavior.Sibling })
pcall(function() gui.Parent = uiParent() end)

local shade = New("Frame", { Parent = gui, Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.45, BorderSizePixel = 0 })
local panel = New("Frame", { Parent = gui, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
    Size = UDim2.fromOffset(300, 220), BackgroundColor3 = Color3.fromRGB(12, 20, 15), BorderSizePixel = 0 })
New("UICorner", { Parent = panel, CornerRadius = UDim.new(0, 10) })
New("UIStroke", { Parent = panel, Color = Color3.fromRGB(70, 225, 125), Transparency = 0.55, Thickness = 1 })

New("TextLabel", { Parent = panel, BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 16), Size = UDim2.new(1, 0, 0, 22),
    Font = Enum.Font.GothamBold, Text = "antiware", TextSize = 18, TextColor3 = Color3.fromRGB(70, 225, 125) })
New("TextLabel", { Parent = panel, BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 40), Size = UDim2.new(1, 0, 0, 16),
    Font = Enum.Font.Gotham, Text = "enter your key", TextSize = 12, TextColor3 = Color3.fromRGB(127, 183, 154) })

local box = New("TextBox", { Parent = panel, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 68),
    Size = UDim2.fromOffset(260, 36), BackgroundColor3 = Color3.fromRGB(0, 0, 0), BackgroundTransparency = 0.35,
    Font = Enum.Font.Code, PlaceholderText = "paste key here", Text = "", TextSize = 14, TextColor3 = Color3.fromRGB(214, 255, 230),
    ClearTextOnFocus = false, BorderSizePixel = 0 })
New("UICorner", { Parent = box, CornerRadius = UDim.new(0, 7) })
New("UIStroke", { Parent = box, Color = Color3.fromRGB(70, 225, 125), Transparency = 0.6, Thickness = 1 })

local status = New("TextLabel", { Parent = panel, BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 110), Size = UDim2.new(1, 0, 0, 16),
    Font = Enum.Font.Gotham, Text = "", TextSize = 12, TextColor3 = Color3.fromRGB(255, 106, 106) })

local check = New("TextButton", { Parent = panel, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 134),
    Size = UDim2.fromOffset(260, 38), BackgroundColor3 = Color3.fromRGB(70, 225, 125), BackgroundTransparency = 0.78,
    Font = Enum.Font.GothamBold, Text = "CHECK KEY", TextSize = 14, TextColor3 = Color3.fromRGB(234, 255, 242), AutoButtonColor = true, BorderSizePixel = 0 })
New("UICorner", { Parent = check, CornerRadius = UDim.new(0, 8) })
New("UIStroke", { Parent = check, Color = Color3.fromRGB(70, 225, 125), Transparency = 0.4, Thickness = 1 })

local buy = New("TextButton", { Parent = panel, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 178),
    Size = UDim2.fromOffset(260, 30), BackgroundColor3 = Color3.fromRGB(255, 255, 255), BackgroundTransparency = 0.92,
    Font = Enum.Font.Gotham, Text = "BUY KEY  (tap to copy discord)", TextSize = 12, TextColor3 = Color3.fromRGB(127, 183, 154), BorderSizePixel = 0 })
New("UICorner", { Parent = buy, CornerRadius = UDim.new(0, 8) })

buy.MouseButton1Click:Connect(function()
    local ok = pcall(function() (setclipboard or toclipboard or (syn and syn.write_clipboard))(DISCORD) end)
    status.TextColor3 = Color3.fromRGB(70, 225, 125)
    status.Text = ok and "discord copied: discord.gg/H2HkgPxJn" or DISCORD
end)

local busy = false
check.MouseButton1Click:Connect(function()
    if busy then return end
    busy = true
    local key = tostring(box.Text):gsub("%s+", "")
    status.TextColor3 = Color3.fromRGB(127, 183, 154); status.Text = "checking..."
    local master, _, dur = validate(key)
    if master then
        local exp = (dur == 0) and 0 or (os.time() + dur)
        writeUnlock(key, exp)   -- remember so the panel is skipped until this runs out
        status.TextColor3 = Color3.fromRGB(70, 225, 125); status.Text = "unlocked for " .. durLabel(dur)
        task.wait(0.4)
        pcall(function() gui:Destroy() end)
        local ran, err = pcall(runScript, master)
        if not ran then warn("antiware: " .. tostring(err)) end
        return
    end
    status.TextColor3 = Color3.fromRGB(255, 106, 106)
    status.Text = "invalid key"
    busy = false
end)
