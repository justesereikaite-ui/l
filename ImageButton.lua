-- Executor script. Downloads the image from GitHub and loads it as a custom asset.
-- Needs: game:HttpGet, writefile, getcustomasset (or getsynasset).
local URL = "https://raw.githubusercontent.com/justesereikaite-ui/l/claude/admiring-turing-2jljxv/assets/button_image.png"
local FILE = "hair_button.png"

local getasset = getcustomasset or getsynasset
assert(writefile and getasset, "executor lacks writefile/getcustomasset")

local ok, data = pcall(game.HttpGet, game, URL)
assert(ok and type(data) == "string" and data:sub(2, 4) == "PNG", "image download failed")
writefile(FILE, data)

local parent = (gethui and gethui()) or game:GetService("CoreGui")
local old = parent:FindFirstChild("HairButtonGui")
if old then old:Destroy() end

local gui = Instance.new("ScreenGui")
gui.Name = "HairButtonGui"
gui.ResetOnSpawn = false
gui.Parent = parent

local button = Instance.new("ImageButton")
button.Image = getasset(FILE)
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
