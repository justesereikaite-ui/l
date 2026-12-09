--// VOID custom texture (getcustomasset only)

local URL = "https://raw.githubusercontent.com/justesereikaite-ui/l/ccr-9c98b811-zzzy0y/void.png"
local FILE = "void_custom.png"
local TARGET_IDS = { ["7658055825"] = true }
local REPLACE_ALL = false -- true = put void.png on every image/texture in the game

assert(writefile and getcustomasset, "[void] executor lacks writefile/getcustomasset")

writefile(FILE, game:HttpGet(URL))
local ASSET = getcustomasset(FILE)
print("[void] asset ->", ASSET)

local PROPS = {
	ImageLabel = "Image", ImageButton = "Image",
	Decal = "Texture", Texture = "Texture",
	MeshPart = "TextureID", SpecialMesh = "TextureId",
	SurfaceAppearance = "ColorMap",
	ParticleEmitter = "Texture", Beam = "Texture", Trail = "Texture",
}

local function apply(obj)
	local prop = PROPS[obj.ClassName]
	if not prop then return end
	local ok, value = pcall(function() return obj[prop] end)
	if not ok or type(value) ~= "string" or value == ASSET then return end
	if REPLACE_ALL or TARGET_IDS[string.match(value, "%d+") or ""] then
		pcall(function() obj[prop] = ASSET end)
	end
end

for _, v in ipairs(game:GetDescendants()) do apply(v) end
game.DescendantAdded:Connect(function(v) task.defer(apply, v) end)
