-- no-hook dumper: set getgenv().script_key first, then fetch+run the self-dumping loader
local url = "https://raw.githubusercontent.com/justesereikaite-ui/l/claude/brave-maxwell-e3u5xo/deobf/loader_raw.lua"
local ok, src = pcall(game.HttpGet, game, url)
if not ok or type(src) ~= "string" then warn("[dump] HttpGet failed: "..tostring(src)); return end
loadstring(src)()
