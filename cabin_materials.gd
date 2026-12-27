extends RefCounted

# Base colour, OpenGL normal and roughness for each scan.
const MAPS = {
	"hide": [preload("res://textures/hide_diff.webp"),preload("res://textures/hide_nor_gl.webp"),preload("res://textures/hide_rough.webp"),.228,7.5],
	"seat": [preload("res://textures/seat_diff.webp"),preload("res://textures/seat_nor_gl.webp"),preload("res://textures/seat_rough.webp"),.38,4.4],
	"weave": [preload("res://textures/weave_diff.webp"),preload("res://textures/weave_nor_gl.webp"),preload("res://textures/weave_rough.webp"),.46,5.4],
	"vinyl": [preload("res://textures/vinyl_diff.webp"),preload("res://textures/pbr/vinyl_nor_gl.webp"),preload("res://textures/vinyl_rough.webp"),.57,5.8],
	"wood": [preload("res://textures/walnut.webp"),preload("res://textures/wood_nor_gl.webp"),preload("res://textures/wood_rough.webp"),.60,8.5]
}

static func surface(key,hex,repeat_m,relief,satin,coat):
	var scan = MAPS[key]
	var m = ShaderMaterial.new()
	m.shader = preload("res://upholstery.gdshader")
	m.set_shader_parameter("colour_map",scan[0])
	m.set_shader_parameter("normal_map",scan[1])
	m.set_shader_parameter("finish_map",scan[2])
	m.set_shader_parameter("midtone",scan[3])
	m.set_shader_parameter("grain_contrast",scan[4])
	m.set_shader_parameter("dye",Color(hex))
	m.set_shader_parameter("repeat_m",repeat_m)
	m.set_shader_parameter("relief",relief)
	m.set_shader_parameter("satin",satin)
	m.set_shader_parameter("lacquer",coat)
	m.set_shader_parameter("veneer",key=="wood")
	return m
