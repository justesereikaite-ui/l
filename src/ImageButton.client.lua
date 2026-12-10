-- LocalScript: put in StarterPlayer > StarterPlayerScripts.
-- The image comes from GitHub through ImageFetcher.server.lua.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local AssetService = game:GetService("AssetService")

local SIZE = Vector2.new(64, 64)
local EXPECTED_LEN = 64 * 64 * 4 * 2

local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")

local gui = Instance.new("ScreenGui")
gui.Name = "ImageButtonGui"
gui.ResetOnSpawn = false
gui.Parent = playerGui

local button = Instance.new("ImageButton")
button.Name = "HairButton"
button.Size = UDim2.fromOffset(50, 50)
button.AnchorPoint = Vector2.new(0, 0.5)
button.Position = UDim2.new(0, 10, 0.5, 0)
button.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
button.BorderSizePixel = 0
button.Parent = gui

local stroke = Instance.new("UIStroke")
stroke.Color = Color3.fromRGB(255, 255, 255)
stroke.Thickness = 1
stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
stroke.Parent = button

button.MouseButton1Click:Connect(function()
	print("Button clicked")
end)

local function applyImage(hex)
	if #hex ~= EXPECTED_LEN then
		return
	end
	local buf = buffer.create(#hex // 2)
	for i = 0, #hex // 2 - 1 do
		buffer.writeu8(buf, i, tonumber(hex:sub(i * 2 + 1, i * 2 + 2), 16))
	end
	local ok, image = pcall(AssetService.CreateEditableImage, AssetService, { Size = SIZE })
	if not ok or not image then
		warn("CreateEditableImage failed: " .. tostring(image))
		return
	end
	image:WritePixelsBuffer(Vector2.zero, SIZE, buf)
	button.ImageContent = Content.fromObject(image)
end

local hexValue = ReplicatedStorage:WaitForChild("ButtonImageHex")
if hexValue.Value ~= "" then
	applyImage(hexValue.Value)
end
hexValue.Changed:Connect(applyImage)
