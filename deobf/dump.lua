-- key-free LuaProtect payload dumper. Set getgenv().script_key before running.
do
    local wf = writefile or (getgenv and getgenv().writefile)
    local wrap = newcclosure or function(f) return f end
    local orig_ls, orig_load = loadstring, load
    local n = 0
    local function cap(src)
        if type(src) == "string" and #src > 200 and wf then
            n = n + 1
            pcall(wf, ("payload_dump_%d_%d.lua"):format(os.time(), n), src)
            if print then print("[dump] saved payload_dump chunk", n, "len", #src) end
        end
    end
    if loadstring then getgenv().loadstring = wrap(function(s, c) cap(s); return orig_ls(s, c) end) end
    if load then getgenv().load = wrap(function(s, c, ...) cap(s); return orig_load(s, c, ...) end) end
end
local url = "https://raw.githubusercontent.com/justesereikaite-ui/l/claude/brave-maxwell-e3u5xo/deobf/loader_raw.lua"
local src = game:HttpGet(url)
loadstring(src)()
