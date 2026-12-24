-- antiware key loader. usage: loadstring(game:HttpGet(".../loader.lua"))("YOUR_KEY")
-- the script is only on github as an encrypted file (script.enc). without a valid key in keys.json it cannot be decrypted, so a plain
-- loadstring of the script does not exist. a key unwraps the master, the master decrypts the script.
local KEY = tostring((...))
if #KEY ~= 64 or KEY:find("%X") then error("antiware: no key / bad key format (paste your key inside the quotes)", 0) end

local BASE = "https://raw.githubusercontent.com/justesereikaite-ui/l/claude/modest-davinci-txc2kq/"
local function fresh() return "?v=" .. tostring(math.random(1, 1000000000)) end
local HttpService = game:GetService("HttpService")

local bxor, rotate, extract, byte, schar = bit32.bxor, bit32.lrotate, bit32.extract, string.byte, string.char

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
                acc = acc % (2 ^ bits)   -- keep only the unused low bits so the accumulator never overflows
            end
        end
    end
    return table.concat(out)
end

-- chacha20 (RFC 8439) decrypt. keyhex: 64 hex chars. nonce: 12 raw bytes. data: raw bytes, length a multiple of 64.
local function chacha(keyhex, nonce, data)
    local s = { 0x61707865, 0x3320646e, 0x79622d32, 0x6b206574 }
    for i = 0, 7 do
        local word = 0
        for j = 3, 0, -1 do word = word * 256 + tonumber(keyhex:sub(i * 8 + j * 2 + 1, i * 8 + j * 2 + 2), 16) end
        s[5 + i] = word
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
            A = (A + B) % 4294967296 D = rotate(bxor(D, A), 16)
            C = (C + D) % 4294967296 B = rotate(bxor(B, C), 12)
            A = (A + B) % 4294967296 D = rotate(bxor(D, A), 8)
            C = (C + D) % 4294967296 B = rotate(bxor(B, C), 7)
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

-- 1) unwrap the master key from the first keys.json entry this key can open
local keys = HttpService:JSONDecode(game:HttpGet(BASE .. "keys.json" .. fresh()))
local master
for _, entry in ipairs(keys) do
    if type(entry) == "string" then
        local raw = b64decode(entry)
        local pt = chacha(KEY, raw:sub(1, 12), raw:sub(13))
        if pt:sub(1, 8) == "antiware" then master = pt:sub(9, 72) break end
    end
end
if not master or #master ~= 64 then error("antiware: invalid or revoked key", 0) end

-- 2) decrypt the script with the master and run it
local sraw = b64decode(game:HttpGet(BASE .. "script.enc" .. fresh()))
local script = chacha(master, sraw:sub(1, 12), sraw:sub(13))
if script:sub(1, 8) ~= "antiware" then error("antiware: script decrypt failed", 0) end
return assert(loadstring(script:sub(9), "=antiware"))()
