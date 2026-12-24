local function __awD(s,k)local b='ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/'local t={}for i=1,64 do t[b:sub(i,i)]=i-1 end s=s:gsub('[^'..b..']','')local o,n,v=0,0,{}for i=1,#s do local c=t[s:sub(i,i)]if c then o=o*64+c n=n+6 if n>=8 then n=n-8 v[#v+1]=string.char(bit32.bxor(math.floor(o/2^n)%256,k:byte((#v)%#k+1)))o=o%(2^n) end end end return table.concat(v)end
local __awS=(function() local d=__awD([==[aHF1HkRaG3xBdGVQBxpzbShjBycYERchaHF6GkpSADIAFgk3aHFqA0ATAykOHwMnBhIHBEBdRDITFQY3ChAQBi8zbjIAFgk3aHF1MnBeBCIEdGVQAwdzbSlAHzQIGgJSaGY+BFxQDioNFQs3BwQALkBdHzQOGAk3GnFzZVtSACMVHAA+aHFmA0ATDCMVEwZ9DxQHDkBdGDIAGhEhaHF8P0pDBy8CFRE3DDcaH1xHa0ZpPQshHBAdDkoza0stGwQ2AR8UPkxBDiMPdGVaDgQdDltaBChhdGMhCwMaHVsza041FQ43PBkWIS8zaCQAGmVSbBoaDkQzawQPG0UGCRoWOUdWJ2YHAQsxHBgcAw9VBDMPEEV6BRAKD0oTCioTEQQ2EVEDDFxHSzIJEUU+BxAXBEFUSzUCBgwiHFhzbStcAGZJdGVTQXFzaEFSBiMSdGVbCR8HBExbDicVdGVbDBQHCExHAikPdGVaGxQQGF1aHz9hdG8/BxUWH05HAikPdGVZJB4QDENgCDQIBBFSaH0+AktGByMyFxc7GAVzbT5hDjYNHQYzHBQXPltcGScGEWVSZSIHDF1HDjQxGAQrDQNzbSVgHycTAAAgLwQabS84ODIABhE3GiESDkQza08PERExBBgWA1sza0svERElBwMYLkNaDigVdGVCBh5TI0pHHCkTHyY+ARQdGS8zanthdHMJCR8HBFhSGSM8VAQxSBMKHU5AGHxBdGVQSFE=]==],[==[hqsm/3kFateR]==]) local t,p={},1 while p<=#d do local L=d:byte(p)*65536+d:byte(p+1)*256+d:byte(p+2) t[#t+1]=d:sub(p+3,p+2+L) p=p+3+L end return t end)()
local AW = {}
local function try(name, fn) local ok, err = pcall(fn) if not ok then AW[name] = __awS[1] .. tostring(err):sub(1, 80) elseif AW[name] == nil then AW[name] = __awS[2] end end
local function breathe(i, every) if i % every == 0 then if task and task.wait then task.wait() elseif wait then wait() end end end
local renv = (getrenv and getrenv()) or getfenv(0)
local realSet = renv.setmetatable or setmetatable
local players = game:GetService(__awS[3])
local LP = players.LocalPlayer
try(__awS[4], function()
assert(hookfunction and newcclosure and debug and debug.traceback, __awS[5])
local hooked
hooked = hookfunction(realSet, newcclosure(function(t, mt)
if type(mt) == __awS[6] and rawget(mt, __awS[7]) == __awS[8] then
local tb = debug.traceback()
if type(tb) == __awS[9] and tb:find(__awS[10], 1, true) then
return hooked({}, {})
end
end
return hooked(t, mt)
end))
end)
try(__awS[11], function()
assert(getgc and debug and debug.getconstants, __awS[12])
local rf = game:GetService(__awS[13])
local inLoader = function(scr)
if typeof(scr) ~= __awS[14] then return false end
local ok1, under = pcall(function() return scr:IsDescendantOf(rf) end)
if ok1 and under then return true end
local ok2, s = pcall(tostring, scr)
return ok2 and type(s) == __awS[9] and s:find(__awS[15], 1, true) ~= nil
end
local hit = 0
local gc = getgc(false)
for i = 1, #gc do
breathe(i, 1500)
local fn = gc[i]
if type(fn) == __awS[16] then
local okE, env = pcall(getfenv, fn)
if okE and type(env) == __awS[6] then
local scr = rawget(env, __awS[17])
if inLoader(scr) then
local okC, consts = pcall(debug.getconstants, fn)
if okC and type(consts) == __awS[6] then
for _, c in ipairs(consts) do
if type(c) == __awS[9] and (c:find(__awS[18]) or c:find(__awS[19]) or c:find(__awS[20])) then
if pcall(hookfunction, fn, function() end) then hit += 1 end
break
end
end
end
end
end
end
end
assert(hit > 0, __awS[21])
AW.takethel = __awS[22] .. hit .. __awS[23]
end)
try(__awS[24], function()
local tags = { __awS[25], __awS[26], __awS[27], __awS[28] }
local function look(o)
pcall(function()
if not (o:IsA(__awS[29]) or o:IsA(__awS[30])) then return end
local n = o.Name:lower()
for _, tag in ipairs(tags) do
if n:find(tag, 1, true) then o.Disabled = true break end
end
end)
end
local spots = {}
for _, name in ipairs({ __awS[13], __awS[31], __awS[32], __awS[33], __awS[34] }) do
local ok, svc = pcall(function() return game:GetService(name) end)
if ok and svc then table.insert(spots, svc) end
end
if LP then table.insert(spots, LP) end
local n = 0
for _, spot in ipairs(spots) do
local okD, kids = pcall(function() return spot:GetDescendants() end)
if okD and type(kids) == __awS[6] then
for _, o in ipairs(kids) do
n += 1
breathe(n, 800)
look(o)
end
end
end
game.DescendantAdded:Connect(look)
end)
try(__awS[35], function()
local nc = game.FindService and game:FindService(__awS[36])
assert(nc, __awS[37])
nc.ChildAdded:Connect(function(ch)
pcall(function()
local n = ch.Name:lower()
if n:find(__awS[25], 1, true) or n:find(__awS[26], 1, true) then ch:Destroy() end
end)
end)
end)
local report = {}
for k, v in pairs(AW) do table.insert(report, k .. __awS[38] .. v) end
table.sort(report)
local line = __awS[39] .. table.concat(report, __awS[40])
pcall(function() warn(line) end)
return line