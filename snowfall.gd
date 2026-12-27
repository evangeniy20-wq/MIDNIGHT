extends MultiMeshInstance3D

const LIGHT = 5500
const HEAVY = 13800
var material = ShaderMaterial.new()
var clock = 0.

func _init():
	layers = 4
	material.shader = preload("res://snowfall.gdshader")
	var quad = QuadMesh.new()
	quad.size = Vector2.ONE
	quad.material = material
	var batch = MultiMesh.new()
	batch.mesh = quad
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_custom_data = true
	batch.instance_count = HEAVY
	var rng = RandomNumberGenerator.new()
	rng.seed = 58192
	for i in HEAVY:
		batch.set_instance_transform(i,Transform3D.IDENTITY)
		batch.set_instance_custom_data(i,Color(rng.randf(),rng.randf(),rng.randf(),rng.randf()))
	batch.custom_aabb = AABB(Vector3(-25,-9,-25),Vector3(50,18,50))
	multimesh = batch
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	set_heavy(false)

func set_heavy(enabled):
	multimesh.visible_instance_count = HEAVY if enabled else LIGHT

func advance(dt,velocity):
	clock += dt
	material.set_shader_parameter("elapsed",clock)
	material.set_shader_parameter("velocity",velocity)
