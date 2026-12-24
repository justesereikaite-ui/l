-- antiware key loader.  usage:
--   script_key="xxxxxxxx"
--   loadstring(game:HttpGet(".../loader.lua"))()
-- the script lives on github only as an encrypted file (script.enc). without a valid script_key in keys.json it cannot be decrypted,
-- so a plain loadstring yields nothing. the short key -> sha256 -> unwraps the master -> the master decrypts the script.
local KEY = script_key
if KEY == nil and getgenv then local ok, g = pcall(getgenv) if ok and g then KEY = g.script_key end end
if type(KEY) ~= "string" or #KEY == 0 then
    error('antiware: no key. put  script_key="your key"  on the line ABOVE the loadstring.', 0)
end

local BASE = "https://raw.githubusercontent.com/justesereikaite-ui/l/claude/modest-davinci-txc2kq/"
local function fresh() return "?v=" .. tostring(math.random(1, 1000000000)) end
local HttpService = game:GetService("HttpService")
local band, bxor, bnot, rrot, rsh, lrot, extract, byte, schar =
    bit32.band, bit32.bxor, bit32.bnot, bit32.rrotate, bit32.rshift, bit32.lrotate, bit32.extract, string.byte, string.char

-- SHA-256 (RFC 6234), validated against hashlib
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

-- chacha20 (RFC 8439) decrypt. key32: 32 raw bytes. nonce: 12 raw bytes. data length a multiple of 64.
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

-- 1) unwrap the master using sha256(script_key) as the key
local kbytes = sha256(KEY)
local keys = HttpService:JSONDecode(game:HttpGet(BASE .. "keys.json" .. fresh()))
local master
for _, entry in ipairs(keys) do
    if type(entry) == "string" then
        local raw = b64decode(entry)
        local pt = chacha(kbytes, raw:sub(1, 12), raw:sub(13))
        if pt:sub(1, 8) == "antiware" then master = pt:sub(9, 72) break end
    end
end
if not master or #master ~= 64 then error("antiware: invalid or revoked key", 0) end

-- 2) decrypt the script with the master (64 hex -> 32 bytes) and run it
local sraw = b64decode(game:HttpGet(BASE .. "script.enc" .. fresh()))
local script = chacha(hex2bytes(master), sraw:sub(1, 12), sraw:sub(13))
if script:sub(1, 8) ~= "antiware" then error("antiware: script decrypt failed", 0) end
return assert(loadstring(script:sub(9), "=antiware"))()
