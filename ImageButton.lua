-- Executor script. Downloads the image from GitHub and loads it as a custom asset.
-- Needs: game:HttpGet, writefile, getcustomasset (or getsynasset).
local URL = "https://raw.githubusercontent.com/justesereikaite-ui/l/claude/admiring-turing-2jljxv/assets/button_image.png"
local FILE = "hair_button.png"
local SOUND_URL = "https://raw.githubusercontent.com/justesereikaite-ui/l/claude/admiring-turing-2jljxv/assets/click.mp3"
local SOUND_FILE = "hair_button_click.mp3"

local getasset = getcustomasset or getsynasset
assert(writefile and getasset, "executor lacks writefile/getcustomasset")

local ok, data = pcall(game.HttpGet, game, URL)
assert(ok and type(data) == "string" and data:sub(2, 4) == "PNG", "image download failed")
writefile(FILE, data)

local sok, sdata = pcall(game.HttpGet, game, SOUND_URL)
assert(sok and type(sdata) == "string" and #sdata > 1000, "sound download failed")
writefile(SOUND_FILE, sdata)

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
button.Size = UDim2.fromOffset(64, 64)
button.AnchorPoint = Vector2.new(0, 0.5)
button.Position = UDim2.new(0, 10, 0.5, 0)
button.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
button.BorderSizePixel = 0
button.Parent = gui

local clickSound = Instance.new("Sound")
clickSound.SoundId = getasset(SOUND_FILE)
clickSound.Volume = 1
clickSound.Parent = button
task.spawn(function()
	pcall(game:GetService("ContentProvider").PreloadAsync, game:GetService("ContentProvider"), { clickSound })
end)

local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 10)
corner.Parent = button

local scale = Instance.new("UIScale")
scale.Parent = button

local stroke = Instance.new("UIStroke")
stroke.Color = Color3.fromRGB(255, 255, 255)
stroke.Thickness = 1
stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
stroke.Parent = button

local TweenService = game:GetService("TweenService")
local function tween(obj, t, props)
	TweenService:Create(obj, TweenInfo.new(t, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), props):Play()
end

button.AutoButtonColor = false
button.MouseEnter:Connect(function()
	tween(scale, 0.12, { Scale = 1.06 })
	tween(stroke, 0.12, { Thickness = 2 })
end)
button.MouseLeave:Connect(function()
	tween(scale, 0.12, { Scale = 1 })
	tween(stroke, 0.12, { Thickness = 1 })
	tween(button, 0.12, { ImageColor3 = Color3.new(1, 1, 1) })
end)
button.MouseButton1Down:Connect(function()
	clickSound.TimePosition = 0
	clickSound:Play()
	tween(scale, 0.08, { Scale = 0.9 })
	tween(button, 0.08, { ImageColor3 = Color3.fromRGB(180, 180, 180) })
end)
button.MouseButton1Up:Connect(function()
	TweenService:Create(scale, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1.06 }):Play()
	tween(button, 0.15, { ImageColor3 = Color3.new(1, 1, 1) })
end)

button.MouseButton1Click:Connect(function()
	-- your action here
end)
