local RS = game:GetService("ReplicatedStorage")
local RF = game:GetService("ReplicatedFirst")
local Players = game:GetService("Players")
local lp = Players.LocalPlayer

local function hookRemotes()
    for _, obj in ipairs(RS:GetDescendants()) do
        if obj:IsA("RemoteEvent") or obj:IsA("RemoteFunction") then
            local n = obj.Name:lower()
            if n:find("ac") or n:find("anticheat") or n:find("flag") or n:find("kick") or n:find("ban") or n:find("check") or n:find("detect") then
                pcall(function()
                    if hookfunction then
                        hookfunction(obj.FireServer, function() return nil end)
                        hookfunction(obj.InvokeServer, function() return nil end)
                    end
                end)
            end
        end
    end
end

RS.DescendantAdded:Connect(function(obj)
    task.defer(function()
        if obj:IsA("RemoteEvent") or obj:IsA("RemoteFunction") then
            local n = obj.Name:lower()
            if n:find("ac") or n:find("flag") or n:find("kick") or n:find("check") or n:find("detect") then
                pcall(function()
                    if hookfunction then
                        hookfunction(obj.FireServer, function() return nil end)
                        hookfunction(obj.InvokeServer, function() return nil end)
                    end
                end)
            end
        end
    end)
end)

local old_namecall
old_namecall = hookmetamethod and hookmetamethod(game, "__namecall", function(self, ...)
    local method = getnamecallmethod()
    local args = {...}

    if method == "Connect" or method == "connect" then
        local src = tostring(self)
        if src:find("Heartbeat") or src:find("Stepped") or src:find("RenderStepped") then
            local cb = args[1]
            if type(cb) == "function" then
                local info = debug and debug.info and debug.info(cb, "s") or ""
                if info == "" or info:find("LocalScript3") or info:find("AntiCheat") or info:find("AC") then
                    return {
                        Disconnect = function() end,
                        Connected = false
                    }
                end
            end
        end
    end

    return old_namecall(self, ...)
end) or nil

pcall(function()
    local terms = {"ac","anticheat","flagged","detected","cheat","exploit","kick","ban"}
    for _, store in ipairs({_G, shared}) do
        if store then
            for k in pairs(store) do
                for _, t in ipairs(terms) do
                    if tostring(k):lower():find(t) then
                        store[k] = nil
                    end
                end
            end
        end
    end
end)

pcall(function()
    if syn and syn.get_scripts then
        local orig = syn.get_scripts
        hookfunction(orig, function()
            local out = {}
            for _, s in ipairs(orig()) do
                if s.Name ~= "LocalScript3" then
                    table.insert(out, s)
                end
            end
            return out
        end)
    end
end)

task.spawn(function()
    task.wait(0.1)
    hookRemotes()
end)
