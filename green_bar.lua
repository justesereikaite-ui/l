-- Luau, green_bar.lua, Roblox client, executor (Delta): thin green bar pinned to top-center of screen
local Players = game:GetService("Players")
local CoreGui = game:GetService("CoreGui")

local BAR_WIDTH = 300
local BAR_HEIGHT = 6
local BAR_TOP_OFFSET = 8
local BAR_COLOR = Color3.fromRGB(0, 255, 90)

if getgenv then
	if getgenv().GreenBarGui then
		pcall(function() getgenv().GreenBarGui:Destroy() end)
	end
end

local function pick_parent()
	if gethui then
		local ok, hui = pcall(gethui)
		if ok and hui then return hui end
	end
	local ok = pcall(function() return CoreGui.Name end)
	if ok then return CoreGui end
	return Players.LocalPlayer:WaitForChild("PlayerGui")
end

local gui = Instance.new("ScreenGui")
gui.Name = "GreenBar"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 999999
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

local bar = Instance.new("Frame")
bar.Name = "Bar"
bar.AnchorPoint = Vector2.new(0.5, 0)
bar.Position = UDim2.new(0.5, 0, 0, BAR_TOP_OFFSET)
bar.Size = UDim2.fromOffset(BAR_WIDTH, BAR_HEIGHT)
bar.BackgroundColor3 = BAR_COLOR
bar.BorderSizePixel = 0
bar.Active = false
bar.Parent = gui

local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(1, 0)
corner.Parent = bar

gui.Parent = pick_parent()

if getgenv then
	getgenv().GreenBarGui = gui
end
