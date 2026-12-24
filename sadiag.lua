-- antiware silent-aim diagnostic: read-only, prints what the live Rivals build exposes. run in a round with a gun equipped.
local LP = game:GetService("Players").LocalPlayer
local function ctrl(n)
    local s = LP:FindFirstChild("PlayerScripts")
    local f = s and s:FindFirstChild("Controllers")
    local m = f and f:FindFirstChild(n)
    if not m then return nil, "no module " .. n .. " under PlayerScripts.Controllers" end
    local ok, mod = pcall(require, m)
    if not ok then return nil, "require failed: " .. tostring(mod) end
    return mod
end

local fc, e1 = ctrl("FighterController")
print("[sadiag] FighterController:", fc and "found" or e1)
if type(fc) == "table" then
    local lf = fc.LocalFighter
    print("[sadiag] LocalFighter type:", type(lf))
    if type(lf) == "table" then
        print("[sadiag] GetCameraData type:", type(lf.GetCameraData))
        local wep = lf.EquippedItem
        print("[sadiag] EquippedItem:", type(wep), (type(wep) == "table" and type(wep.Info) == "table") and ("Info.Type=" .. tostring(wep.Info.Type)) or "")
        if type(lf.GetCameraData) == "function" then
            local ok, pkt = pcall(function() return lf:GetCameraData() end)
            if ok and type(pkt) == "table" then
                local ks = {}
                for k, v in pairs(pkt) do
                    local kd = type(k) == "string" and ("byte " .. tostring(k:byte())) or tostring(k)
                    ks[#ks + 1] = kd .. "=" .. type(v)
                end
                print("[sadiag] GetCameraData packet keys:", table.concat(ks, "  "))
                for k, v in pairs(pkt) do
                    if type(v) == "table" then
                        local sub = {}
                        for kk, vv in pairs(v) do
                            local kd = type(kk) == "string" and ("byte " .. tostring(kk:byte())) or tostring(kk)
                            sub[#sub + 1] = kd .. "=" .. type(vv) .. "(" .. typeof(vv) .. ")"
                        end
                        print("[sadiag] first sub-frame:", table.concat(sub, "  "))
                        break
                    end
                end
            else
                print("[sadiag] GetCameraData() call ok?", ok, "->", tostring(pkt))
            end
        end
    end
end

local sc, e2 = ctrl("SpectateController")
print("[sadiag] SpectateController:", sc and "found" or e2)
if type(sc) == "table" then
    local d = sc.CurrentDuelSubject
    print("[sadiag] CurrentDuelSubject:", type(d),
        (type(d) == "table" and type(d.Data) == "table") and ("Status=" .. tostring(d.Data.Status)) or "",
        (type(d) == "table" and type(d._duelers_by_player) == "table") and "has _duelers_by_player" or "no _duelers_by_player")
end
print("[sadiag] done")
