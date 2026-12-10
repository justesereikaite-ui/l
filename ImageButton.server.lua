-- ONE Script. Put it in ServerScriptService.
-- Turn on: Game Settings > Security > Allow HTTP Requests.
-- The image is downloaded from GitHub and drawn as 32x32 pixels inside the button.
local HttpService = game:GetService("HttpService")
local StarterGui = game:GetService("StarterGui")
local Players = game:GetService("Players")

local URL = "https://raw.githubusercontent.com/justesereikaite-ui/l/claude/admiring-turing-2jljxv/assets/button_64.hex"
local SRC = 64
local OUT = 32
local BUTTON_SIZE = 50

local ok, hex = pcall(HttpService.GetAsync, HttpService, URL)
if not ok then
	warn("Button image download failed: " .. tostring(hex))
	hex = nil
else
	hex = hex:gsub("%s", "")
	if #hex ~= SRC * SRC * 8 or hex:find("[^%x]") then
		warn("Button image has wrong format")
		hex = nil
	end
end

local gui = Instance.new("ScreenGui")
gui.Name = "ImageButtonGui"
gui.ResetOnSpawn = false

local button = Instance.new("ImageButton")
button.Name = "HairButton"
button.Size = UDim2.fromOffset(BUTTON_SIZE, BUTTON_SIZE)
button.AnchorPoint = Vector2.new(0, 0.5)
button.Position = UDim2.new(0, 10, 0.5, 0)
button.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
button.BorderSizePixel = 0
button.ClipsDescendants = true
button.Parent = gui

local stroke = Instance.new("UIStroke")
stroke.Color = Color3.fromRGB(255, 255, 255)
stroke.Thickness = 1
stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
stroke.Parent = button

if hex then
	local grid = Instance.new("UIGridLayout")
	grid.CellSize = UDim2.fromScale(1 / OUT, 1 / OUT)
	grid.CellPadding = UDim2.fromOffset(0, 0)
	grid.FillDirectionMaxCells = OUT
	grid.SortOrder = Enum.SortOrder.LayoutOrder
	grid.Parent = button

	local step = SRC // OUT
	for y = 0, OUT - 1 do
		for x = 0, OUT - 1 do
			local i = ((y * step) * SRC + x * step) * 8
			local px = Instance.new("Frame")
			px.BorderSizePixel = 0
			px.Active = false
			px.LayoutOrder = y * OUT + x
			px.BackgroundColor3 = Color3.fromRGB(
				tonumber(hex:sub(i + 1, i + 2), 16),
				tonumber(hex:sub(i + 3, i + 4), 16),
				tonumber(hex:sub(i + 5, i + 6), 16)
			)
			px.Parent = button
		end
	end
end

gui.Parent = StarterGui
for _, player in Players:GetPlayers() do
	local pg = player:FindFirstChild("PlayerGui")
	if pg and not pg:FindFirstChild(gui.Name) then
		gui:Clone().Parent = pg
	end
end
