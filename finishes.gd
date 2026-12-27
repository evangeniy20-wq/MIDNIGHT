extends RefCounted
const PBR = preload("res://pbr.gd")

# A single seamless, mipmapped texture shared by all finishes. The channels
# carry layered clouds, cellular aggregate and a fine random grain.
static var noise_map:Texture2D
static func detail():
	if noise_map: return noise_map
	var cloud = FastNoiseLite.new()
	cloud.seed = 719
	cloud.frequency = .014
	cloud.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	cloud.fractal_octaves = 6
	var stones = FastNoiseLite.new()
	stones.seed = 1817
	stones.noise_type = FastNoiseLite.TYPE_CELLULAR
	stones.frequency = .106
	stones.fractal_type = FastNoiseLite.FRACTAL_NONE
	stones.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
	var pixels = cloud.get_seamless_image(512,512,false,false,.15).get_data()
	var cells = stones.get_seamless_image(512,512,false,false,.15).get_data()
	var rng = RandomNumberGenerator.new()
	rng.seed = 849
	var rgb = PackedByteArray()
	rgb.resize(512*512*3)
	for j in 512*512:
		rgb[j*3] = pixels[j]
		rgb[j*3+1] = cells[j]
		rgb[j*3+2] = rng.randi()&255
	var im = Image.create_from_data(512,512,false,Image.FORMAT_RGB8,rgb)
	im.generate_mipmaps()
	noise_map = ImageTexture.create_from_image(im)
	return noise_map

static func surface(shader,style,hex):
	var material = ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter("pattern",detail())
	material.set_shader_parameter("style",style)
	material.set_shader_parameter("tint",Color(hex))
	return material

static func vehicle(style,hex):
	var mat = surface(preload("res://coachwork.gdshader"),style,hex)
	if style in [0,3,4]: PBR.bind_maps(mat,PBR.PAINT if style==0 else PBR.STEEL)
	return mat

static func roadside(style,hex):
	var mat = surface(preload("res://roadside.gdshader"),style,hex)
	if style in [0,1,4]: PBR.bind_maps(mat,PBR.CONCRETE if style==0 else PBR.STEEL)
	return mat
