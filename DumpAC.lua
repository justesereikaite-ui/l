-- Dumps the client scripts that likely hold the game's anti-cheat, so the real bypass can be built from measured source.
-- Run in your executor while IN the game. Output: workspace/ac_dump/*.lua and ac_dump/_index.txt
-- Needs: decompile, writefile, makefolder (getscriptbytecode used as a fallback).

local OUT = "ac_dump"
if makefolder and not (isfolder and isfolder(OUT)) then pcall(makefolder, OUT) end

local KEYWORDS = { "anticheat", "anti_cheat", "detection", "security", "moderation", "miscellaneous",
	"loadingscreen", "localscript", "kick", "ban", "report", "integrity", "checker" }

local function isCandidate(o)
	if not (o:IsA("LocalScript") or o:IsA("ModuleScript")) then return false end
	local n = o.Name:lower()
	for _, k in ipairs(KEYWORDS) do
		if n:find(k, 1, true) then return true end
	end
	return false
end

local function safeName(o)
	return (o:GetFullName():gsub("[^%w%._%-]", "_")):sub(1, 120)
end

local roots = {
	game:GetService("ReplicatedFirst"), game:GetService("ReplicatedStorage"),
	game:GetService("StarterPlayer"), game:GetService("StarterGui"), game:GetService("StarterPack"),
	game:GetService("Players").LocalPlayer,
}

local index, seen, ok, failed = {}, {}, 0, 0
for _, root in ipairs(roots) do
	for _, o in ipairs(root:GetDescendants()) do
		if not seen[o] and isCandidate(o) then
			seen[o] = true
			local good, src = pcall(decompile, o)
			if not good or type(src) ~= "string" or #src == 0 then
				local gb, bc = pcall(function() return getscriptbytecode(o) end)
				src = gb and bc and ("-- bytecode only (" .. #bc .. " bytes), decompile failed") or ("-- failed: " .. tostring(src))
				failed += 1
			else
				ok += 1
			end
			local path = OUT .. "/" .. safeName(o) .. ".lua"
			writefile(path, "-- " .. o:GetFullName() .. " (" .. o.ClassName .. ")\n" .. src)
			index[#index + 1] = string.format("%s | %s | %d bytes", o:GetFullName(), o.ClassName, #src)
		end
	end
end

-- constants-based hits: functions in the GC that mention kick/ban strings, with their source script
local hits = {}
if getgc and debug.getconstants then
	for _, fn in ipairs(getgc(false)) do
		if type(fn) == "function" and not (isexecutorclosure and isexecutorclosure(fn)) then
			local c, consts = pcall(debug.getconstants, fn)
			if c and type(consts) == "table" then
				for _, v in ipairs(consts) do
					if type(v) == "string" and (v:find("Kick") or v:find("TakeTheL") or v:lower():find("ban")) then
						hits[#hits + 1] = tostring(debug.info(fn, "s")) .. " :: " .. tostring(debug.info(fn, "n")) .. " :: " .. v
						break
					end
				end
			end
		end
	end
end
index[#index + 1] = "\n--- GC functions with kick/ban constants ---"
for _, h in ipairs(hits) do index[#index + 1] = h end

writefile(OUT .. "/_index.txt", table.concat(index, "\n"))
print(string.format("[ACDump] %d decompiled, %d failed, %d gc hits -> workspace/%s", ok, failed, #hits, OUT))
