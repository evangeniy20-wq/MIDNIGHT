extends SubViewport

# A single reflected view follows the local road tangent. Only layer 1 is
# captured. The road and bridge deck (4), cockpit (2) and close foliage (8)
# never sample their own render target.
var eye = Camera3D.new()
var quality = 0
var receiver: ShaderMaterial
var dirty = true

func setup(driver,environment):
	name = "RoadReflection"
	render_target_update_mode = SubViewport.UPDATE_DISABLED
	positional_shadow_atlas_size = 0
	gui_disable_input = true
	driver.add_child(self)
	add_child(eye)
	eye.cull_mask = 1
	eye.near = .15
	eye.environment = environment.duplicate()
	eye.environment.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	eye.environment.adjustment_enabled = false
	driver.get_viewport().size_changed.connect(invalidate)

func invalidate():
	dirty = true

func configure(driver,value):
	quality = value
	for plane in driver.traffic.models.reflections:
		plane.material.set_shader_parameter("strength",1. if quality==0 else .24)
	if quality==0:
		detach()
		render_target_update_mode = SubViewport.UPDATE_DISABLED
		size = Vector2i(2,2)
	invalidate()

func detach():
	if receiver:
		receiver.set_shader_parameter("planar_enabled",false)
		receiver.set_shader_parameter("planar_image",null)
		receiver = null

func sync(driver):
	if not quality: return
	var road = driver.road
	var target = driver.city.surface if driver.urban else road.freeway.asphalt if driver.highway else road.ground
	if target!=receiver:
		detach()
		receiver = target
		dirty = true
	if driver.parked and not dirty: return
	var source = driver.camera
	if dirty:
		var frame = driver.get_viewport().get_visible_rect().size
		var height = 720 if quality==2 else 405
		size = Vector2i(clampi(roundi(height*frame.aspect()),256,2560),height)
		eye.far = 150. if quality==2 else 94.
		receiver.set_shader_parameter("planar_image",get_texture())
		receiver.set_shader_parameter("planar_enabled",true)
		dirty = false
	var s = driver.s
	var along = (road.at(s+6.)-road.at(s-6.)).normalized()
	var normal = road.right(s).cross(along).normalized()
	var anchor = road.at(s)-normal*(0. if driver.highway else .055)
	if driver.urban:
		normal = Vector3.UP
		anchor = Vector3.ZERO
	var view = source.get_camera_transform()
	var reflected = view.origin-2.*normal*normal.dot(view.origin-anchor)
	# Negating the reflected up axis restores a right-handed camera. The
	# projective lookup accounts for the flip, including during head roll.
	var axes = Basis(view.basis.x.bounce(normal),-view.basis.y.bounce(normal),view.basis.z.bounce(normal))
	eye.global_transform = Transform3D(axes,reflected)
	eye.fov = source.fov+4.
	eye.environment.fog_light_color = driver.env.fog_light_color
	eye.environment.fog_density = driver.env.fog_density
	eye.environment.ambient_light_energy = driver.env.ambient_light_energy
	var relative = eye.global_transform.affine_inverse()*view
	receiver.set_shader_parameter("planar_projection",eye.get_camera_projection()*Projection(relative))
	receiver.set_shader_parameter("planar_eye",view.origin)
	render_target_update_mode = SubViewport.UPDATE_ONCE
