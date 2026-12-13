-- key-free LuaProtect payload dumper v2. Set getgenv().script_key before running.
local wf = writefile or (getgenv and getgenv().writefile)
local hookfn = hookfunction or (getgenv and getgenv().hookfunction)
local wrap = newcclosure or function(f) return f end
local n = 0
local function cap(src)
    if type(src) == "string" and #src > 200 and wf then
        n = n + 1
        pcall(wf, ("payload_dump_%d_%d.lua"):format(os.time(), n), src)
        if print then print("[dump] saved payload_dump chunk", n, "len", #src) end
    end
end
local function install(name)
    local orig = getgenv and getgenv()[name] or _G[name] or (name=="loadstring" and loadstring) or load
    if type(orig) ~= "function" then return end
    local repl = wrap(function(s, c, ...) cap(s); return orig(s, c, ...) end)
    if hookfn then local ok = pcall(hookfn, orig, repl); if ok then return end end
    if getgenv then getgenv()[name] = repl end
    pcall(function() _G[name] = repl end)
end
install("loadstring")
install("load")
local url = "https://raw.githubusercontent.com/justesereikaite-ui/l/claude/brave-maxwell-e3u5xo/deobf/loader_raw.lua"
local ok, src = pcall(game.HttpGet, game, url)
if not ok or type(src) ~= "string" then
    warn("[dump] HttpGet failed: " .. tostring(src)); return
end
loadstring(src)()
