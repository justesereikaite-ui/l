-- antiware boot: run the anti-cheat bypass first, let it finish, then load the full menu. one loadstring does both.
local base = "https://raw.githubusercontent.com/justesereikaite-ui/l/claude/modest-davinci-txc2kq/"
local function fresh() return "?v=" .. tostring(math.random(1, 1000000000)) end   -- always pull the latest, never a cached copy

-- the bypass yields while it sweeps, so this call only returns once it is done; a failure in it must not stop the menu
local okbp, errbp = pcall(function() loadstring(game:HttpGet(base .. "ac.lua" .. fresh()))() end)
if not okbp then warn("[antiware] ac bypass error (menu loads anyway): " .. tostring(errbp)) end

task.wait(0.5)   -- let the hooks settle before the menu builds

loadstring(game:HttpGet(base .. "init.lua" .. fresh()))()
