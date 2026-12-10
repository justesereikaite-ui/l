-- Script: put in ServerScriptService.
-- Requires Game Settings > Security > Allow HTTP Requests = ON.
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local URL = "https://raw.githubusercontent.com/justesereikaite-ui/l/claude/admiring-turing-2jljxv/assets/button_64.hex"
local EXPECTED_LEN = 64 * 64 * 4 * 2

local value = Instance.new("StringValue")
value.Name = "ButtonImageHex"
value.Parent = ReplicatedStorage

local ok, body = pcall(HttpService.GetAsync, HttpService, URL)
if not ok then
	warn("Button image fetch failed: " .. tostring(body))
	return
end
body = body:gsub("%s", "")
if #body ~= EXPECTED_LEN or body:find("[^%x]") then
	warn(("Button image has wrong size/format: %d chars"):format(#body))
	return
end
value.Value = body
