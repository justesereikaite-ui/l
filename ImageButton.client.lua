-- LocalScript: put in StarterPlayer > StarterPlayerScripts
-- Upload assets/button_image.webp to Roblox (Creator Dashboard or Studio Asset Manager)
-- and put its asset ID below.
local Players = game:GetService("Players")

local IMAGE_ID = "rbxassetid://0" -- replace 0 with your uploaded image's asset ID

local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")

local gui = Instance.new("ScreenGui")
gui.Name = "ImageButtonGui"
gui.ResetOnSpawn = false
gui.Parent = playerGui

local button = Instance.new("ImageButton")
button.Name = "HairButton"
button.Image = IMAGE_ID
button.ScaleType = Enum.ScaleType.Crop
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
