-- Luarmor V4 capture hook. Set getgenv().script_key before running (your key).
-- Wraps HttpGet/request/loadstring/load/writefile BEFORE the engine runs, so it
-- logs the real Acid hvh script URL and saves every script body / loadstring'd chunk.
-- Nothing here reverses the VM; it captures what the VM itself fetches and loads.

-- Set getgenv().script_key yourself BEFORE loadstring'ing this file.
if not (getgenv and getgenv().script_key) then
    warn("[luarmor] set getgenv().script_key before running this hook")
    return
end

local wrap = newcclosure or function(f) return f end
local wf   = writefile
local g    = (getgenv and getgenv()) or _G
local n    = 0
local seenUrls = {}

local function save(tag, s)
    if type(s) ~= "string" or #s < 64 then return end
    n = n + 1
    local name = ("luarmor_%s_%d_%d.txt"):format(tag, #s, os.time())
    if wf then pcall(wf, name, s) end
    if setclipboard and #s > 1000 then pcall(setclipboard, s) end
    print(("[luarmor] %s saved %s len=%d first=%q"):format(tag, name, #s, s:sub(1,60)))
end

-- 1) HTTP: capture the script URL + body ----------------------------------
do
    local mt = getrawmetatable and getrawmetatable(game)
    -- HttpGet on game
    local okNS, ns = pcall(function() return game.HttpGet end)
    if okNS and type(ns) == "function" then
        local orig = ns
        local hooked = wrap(function(self, url, ...)
            if type(url) == "string" and not seenUrls[url] then
                seenUrls[url] = true
                print("[luarmor] HttpGet URL: " .. url)
            end
            local body = orig(self, url, ...)
            save("httpget", body)
            return body
        end)
        pcall(function()
            if hookfunction then hookfunction(orig, hooked)
            else getgenv().__lm_httpget = hooked end
        end)
    end
end

-- request / http_request / syn.request
do
    local names = { "request", "http_request" }
    for _, nm in ipairs(names) do
        local orig = (g and g[nm]) or _G[nm] or rawget(_G, nm)
        if type(orig) == "function" then
            local hooked = wrap(function(opts, ...)
                if type(opts) == "table" and type(opts.Url or opts.url) == "string" then
                    local u = opts.Url or opts.url
                    if not seenUrls[u] then seenUrls[u] = true; print("[luarmor] "..nm.." URL: "..u) end
                end
                local res = orig(opts, ...)
                if type(res) == "table" then save(nm.."_resp", res.Body or res.body or "") end
                return res
            end)
            pcall(function() g[nm] = hooked; _G[nm] = hooked end)
        end
    end
    if syn and type(syn.request) == "function" then
        local orig = syn.request
        syn.request = wrap(function(opts, ...)
            if type(opts) == "table" and type(opts.Url or opts.url) == "string" then
                local u = opts.Url or opts.url
                if not seenUrls[u] then seenUrls[u] = true; print("[luarmor] syn.request URL: "..u) end
            end
            local res = orig(opts, ...)
            if type(res) == "table" then save("syn_resp", res.Body or res.body or "") end
            return res
        end)
    end
end

-- 2) loadstring / load: capture any Lua chunk the engine runs --------------
do
    local ols = loadstring
    if type(ols) == "function" then
        g.loadstring = wrap(function(s, c, ...) save("loadstring", s); return ols(s, c, ...) end)
    end
    local old = load
    if type(old) == "function" then
        g.load = wrap(function(s, c, ...) if type(s)=="string" then save("load", s) end; return old(s, c, ...) end)
    end
end

-- 3) writefile: Luarmor caches decrypted content to static_content.../ -----
if wf then
    g.writefile = wrap(function(path, data)
        if type(path) == "string" and type(data) == "string" then
            print("[luarmor] writefile: " .. path .. " len=" .. #data)
            if #data > 2000 then save("cache", data) end
        end
        return wf(path, data)
    end)
end

print("================ LUARMOR HOOKS ARMED ================")
print("Now running the entry loader. Watch for [luarmor] lines.")
print("====================================================")

-- 4) run the real entry loader (stage 1 -> stage 2 -> engine) --------------
local function buildUrl()
    return table.concat({ "https://","api.luarmor.net","/files/v4/loaders/","4d0c67e660690a3ca0ab38048bc35041.lua" })
end
local ok, err = pcall(function()
    local src = game:HttpGet(buildUrl())
    local fn = loadstring(src)
    if fn then fn() end
end)
if not ok then warn("[luarmor] loader error: " .. tostring(err)) end
