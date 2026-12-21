-- Minimal remote spy: logs every RemoteEvent:FireServer / RemoteFunction:InvokeServer your client sends,
-- plus ProximityPrompt triggers and ClickDetector clicks. Output goes to the executor console / F9.
-- Needs executor support for hookmetamethod, getnamecallmethod, newcclosure (checkcaller optional).

local IGNORE = {}  -- e.g. IGNORE["UpdateCamera"] = true  (remote Name -> skip, for noisy remotes)

local function ser(v, depth)
    depth = depth or 0
    local t = typeof(v)
    if t == "Instance" then return "<" .. v.ClassName .. " " .. v:GetFullName() .. ">" end
    if t == "string" then return ("%q"):format(v) end
    if t == "table" then
        if depth >= 2 then return "{...}" end
        local parts, n = {}, 0
        for k, x in pairs(v) do
            n = n + 1
            if n > 12 then parts[#parts + 1] = "..." break end
            parts[#parts + 1] = "[" .. ser(k, depth + 1) .. "]=" .. ser(x, depth + 1)
        end
        return "{" .. table.concat(parts, ", ") .. "}"
    end
    return tostring(v)
end

local oldNamecall
oldNamecall = hookmetamethod(game, "__namecall", newcclosure(function(self, ...)
    local method = getnamecallmethod()
    if (method == "FireServer" or method == "InvokeServer")
        and typeof(self) == "Instance"
        and (self:IsA("RemoteEvent") or self:IsA("RemoteFunction"))
        and not IGNORE[self.Name]
        and (not checkcaller or not checkcaller()) then
        local args = table.pack(...)
        local out = {}
        for i = 1, args.n do out[i] = ser(args[i]) end
        print(("[SPY] %s:%s(%s)"):format(self:GetFullName(), method, table.concat(out, ", ")))
    end
    return oldNamecall(self, ...)
end))

pcall(function()
    game:GetService("ProximityPromptService").PromptTriggered:Connect(function(prompt)
        print("[SPY] ProximityPrompt triggered: " .. prompt:GetFullName() .. "  action='" .. prompt.ActionText .. "'")
    end)
end)

pcall(function()
    for _, d in ipairs(workspace:GetDescendants()) do
        if d:IsA("ClickDetector") then
            d.MouseClick:Connect(function() print("[SPY] ClickDetector clicked: " .. d:GetFullName()) end)
        end
    end
    workspace.DescendantAdded:Connect(function(d)
        if d:IsA("ClickDetector") then
            d.MouseClick:Connect(function() print("[SPY] ClickDetector clicked: " .. d:GetFullName()) end)
        end
    end)
end)

print("[SPY] running. Now pick up ONE pallet in-game and read the [SPY] lines.")
