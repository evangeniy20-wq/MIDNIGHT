extends RefCounted

# Base colour (sRGB), OpenGL normals, packed linear AO / roughness / metallic.
# Preloading the same resources shares their GPU storage across all instances.
const ASPHALT = [preload("res://textures/pbr/asphalt_base.webp"),
	preload("res://textures/pbr/asphalt_nor_gl.webp"),preload("res://textures/pbr/asphalt_orm.webp")]
const CONCRETE = [preload("res://textures/pbr/concrete_base.webp"),
	preload("res://textures/pbr/concrete_nor_gl.webp"),preload("res://textures/pbr/concrete_orm.webp")]
const STEEL = [preload("res://textures/pbr/steel_base.webp"),
	preload("res://textures/pbr/steel_nor_gl.webp"),preload("res://textures/pbr/steel_orm.webp")]
const PAINT = [preload("res://textures/pbr/paint_base.webp"),
	preload("res://textures/pbr/paint_nor_gl.webp"),preload("res://textures/pbr/paint_orm.webp")]
const SNOW = [preload("res://textures/powder.webp"),
	preload("res://textures/snow.webp"),preload("res://textures/pbr/snow_orm.webp")]
const BOARDS = [preload("res://textures/boards.webp"),
	preload("res://textures/pbr/boards_nor_gl.webp"),preload("res://textures/pbr/boards_orm.webp")]
const BARK = [preload("res://textures/trunk.webp"),
	preload("res://textures/pbr/trunk_nor_gl.webp"),preload("res://textures/pbr/trunk_orm.webp")]

static func bind_maps(mat:ShaderMaterial,maps:Array):
	mat.set_shader_parameter("pbr_base",maps[0])
	mat.set_shader_parameter("pbr_normal",maps[1])
	mat.set_shader_parameter("pbr_orm",maps[2])

static func mapped(mat:StandardMaterial3D,maps:Array,depth:float):
	mat.albedo_texture = maps[0]
	mat.normal_enabled = true
	mat.normal_texture = maps[1]
	mat.normal_scale = depth
	mat.ao_enabled = true
	mat.ao_texture = maps[2]
	mat.ao_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
	mat.ao_light_affect = .37
	mat.roughness = 1.
	mat.roughness_texture = maps[2]
	mat.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
	mat.metallic = 1.
	mat.metallic_texture = maps[2]
	mat.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_BLUE
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC

