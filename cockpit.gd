extends Node3D
# Dimensions in metres, origin on the road below the front seats.
const SEAT = -0.36
var wheel = Node3D.new()
var instruments
var radio
var rear
var inside = preload("res://interior.gd").new()
var screen = preload("res://windshield.gd").new()
var black = paint("11151b",0.76)
var trim = paint("343942",0.6)
var rubber = paint("13161b",0.91)
var silver = paint("9aa1a8",0.29,0.7)
var leather = paint("24272c",0.54)
var lacquer = paint("48281f",0.27)
var orange = paint("ff741d",0.45)

func paint(hex,rough,metal=0.0):
	var m = StandardMaterial3D.new()
	m.albedo_color = Color(hex)
	m.roughness = rough
	m.metallic = metal
	return m

func place(parent,mesh,p,mat,angles=Vector3.ZERO):
	var obj = MeshInstance3D.new()
	obj.mesh = mesh
	obj.material_override = mat
	obj.layers = 2
	obj.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(obj)
	obj.position = p
	obj.rotation_degrees = angles
	return obj

func box(parent,p,d,m,angles=Vector3.ZERO):
	var mesh = BoxMesh.new()
	mesh.size = d
	return place(parent,mesh,p,m,angles)

func oval(parent,p,d,m):
	var mesh = SphereMesh.new()
	mesh.radial_segments = 48
	mesh.rings = 20
	var o = place(parent,mesh,p,m)
	o.scale = d
	return o

func rod(parent,a,b,r,m):
	var mesh = CylinderMesh.new()
	mesh.top_radius = r
	mesh.bottom_radius = r
	mesh.height = a.distance_to(b)
	mesh.radial_segments = 24
	var o = place(parent,mesh,(a+b)*0.5,m)
	o.quaternion = Quaternion(Vector3.UP,(b-a).normalized())
	return o

func rim(parent,p,r,thickness,m):
	var mesh = TorusMesh.new()
	mesh.inner_radius = r-thickness
	mesh.outer_radius = r+thickness
	mesh.rings = 88
	mesh.ring_segments = 16
	return place(parent,mesh,p,m,Vector3(90,0,0))

func surface(parent,p,d,tex,energy,angles=Vector3.ZERO):
	var q = QuadMesh.new()
	q.size = d
	var mat = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_texture = tex
	mat.albedo_color = Color(energy,energy,energy)
	return place(parent,q,p,mat,angles)

func display_panel(driver,parent,p,d,kind):
	var vp = SubViewport.new()
	vp.size = Vector2i(1280,480) if kind==1 else Vector2i(960,168)
	vp.disable_3d = true
	add_child(vp)
	var panel = preload("res://panel.gd").new()
	panel.driver = driver
	panel.kind = kind
	vp.add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	surface(parent,p,d,vp.get_texture(),1.0,Vector3(-12,0,0))
	return panel

func steering():
	var column = Node3D.new()
	add_child(column)
	column.position = Vector3(SEAT,1.04,-0.565)
	column.rotation_degrees.x = -20
	column.add_child(wheel)
	rim(wheel,Vector3.ZERO,0.181,0.0185,leather)
	rim(wheel,Vector3(0,0,.012),.168,.00085,rubber)
	rim(wheel,Vector3(0,0,0.012),0.17,0.0014,trim)
	for side in [-1,1]:
		var arm = Node3D.new()
		wheel.add_child(arm)
		arm.rotation_degrees.z = side*8
		oval(arm,Vector3(side*0.124,0,-0.004),Vector3(0.147,0.067,0.048),leather)
		box(arm,Vector3(side*0.123,0,0.017),Vector3(0.063,0.041,0.009),black)
		for j in 3:
			box(arm,Vector3(side*(0.104+0.019*j),0,0.023),Vector3(0.017,0.029,0.005),rubber)
			box(arm,Vector3(side*(0.104+0.019*j),0.003,0.026),Vector3(0.006,0.001,0.001),orange)
		oval(wheel,Vector3(side*.167,.062,0),Vector3(.048,.068,.04),leather)
		var end = Vector3(SEAT+side*0.19,1.034,-0.677)
		rod(self,Vector3(SEAT,1.02,-0.7),end,0.009,rubber)
		rod(self,end,end+Vector3(side*0.055,0.012,0),0.016,black)
	for n in 72:
		var theta = TAU*n/72
		var point = Vector3(cos(theta)*.169,sin(theta)*.169,.0142)
		box(wheel,point,Vector3(.0011,.005,.0008),trim,Vector3(0,0,rad_to_deg(theta)+26))
	box(wheel,Vector3(0,-0.124,-0.01),Vector3(0.061,0.111,0.032),trim)
	oval(wheel,Vector3.ZERO,Vector3(0.208,0.146,0.067),leather)
	rim(wheel,Vector3(0,0,0.033),0.025,0.0016,silver)
	rod(wheel,Vector3(0,0,0.029),Vector3(0,0,0.034),0.024,black)
	for i in 4:
		var st = SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for n in 12:
			for v in [Vector2.ZERO,Vector2.RIGHT.rotated((i*12+n+1)*TAU/48),Vector2.RIGHT.rotated((i*12+n)*TAU/48)]:
				st.set_normal(Vector3.BACK)
				st.add_vertex(Vector3(v.x*0.016,v.y*0.016,0.035))
		place(wheel,st.commit(),Vector3.ZERO,paint("3285cb" if i%2 else "eeeeee",0.3))

func dashboard(driver):
	box(self,Vector3(0,0.876,-1.03),Vector3(1.82,0.43,0.49),black)
	oval(self,Vector3(0,1.045,-1.052),Vector3(2.12,0.146,0.60),leather)
	oval(self,Vector3(SEAT,1.083,-1.022),Vector3(0.53,0.256,0.522),leather)
	box(self,Vector3(SEAT,1.082,-0.791),Vector3(0.443,0.171,0.068),black,Vector3(-12,0,0))
	instruments = display_panel(driver,self,Vector3(SEAT,1.092,-0.748),Vector2(0.424,0.159),1)
	for side in [-1,1]:
		box(self,Vector3(SEAT+side*.211,1.085,-.743),Vector3(.017,.168,.017),rubber,Vector3(-12,0,0))
		var bezel = rim(self,Vector3(SEAT+0.068*side,1.103,-0.745),0.059,0.0016,silver)
		bezel.rotation_degrees.x = 78
	for side in [-1,1]:
		box(self,Vector3(side*0.555,0.989,-0.739),Vector3(0.72,0.045,0.024),lacquer)
		box(self,Vector3(side*0.555,0.963,-0.739),Vector3(0.72,0.004,0.025),silver)
	# Recess the gauge pack under a rolled leather shroud.
	for i in 36:
		var a = PI*i/36
		var b = PI*(i+1)/36
		var p = Vector3(SEAT+.224*cos(a),1.133+.078*sin(a),-.754)
		var q = Vector3(SEAT+.224*cos(b),1.133+.078*sin(b),-.754)
		rod(self,p,q,.008,leather)
		rod(self,p+Vector3(0,-.006,.002),q+Vector3(0,-.006,.002),.0014,trim)
	for j in 60:
		box(self,Vector3(.159+j*.0102,1.073,-.809),Vector3(.006,.001,.002),trim)
	var center = Node3D.new()
	add_child(center)
	center.position = Vector3(0.015,0.963,-0.70)
	center.rotation_degrees.y = -10
	box(center,Vector3(0,0,-0.056),Vector3(0.288,0.303,0.148),trim,Vector3(-12,0,0))
	for side in [-1,1]:
		box(center,Vector3(0.065*side,0.098,0.001),Vector3(0.119,0.062,0.016),black,Vector3(-12,0,0))
		for j in 7:
			box(center,Vector3(0.065*side,0.074+0.008*j,0.017-0.0017*j),Vector3(0.116,0.0025,0.014),trim)
		box(center,Vector3(0.065*side,0.1,0.019),Vector3(0.022,0.007,0.009),silver)
		rod(center,Vector3(side*0.118,0.016,0.01),Vector3(side*0.118,0.016,0.044),0.014,rubber)
		rim(center,Vector3(side*0.118,0.016,0.043),0.013,0.001,silver)
	radio = display_panel(driver,center,Vector3(0,0.015,0.027),Vector2(0.19,0.034),2)
	box(center,Vector3(0,.055,.014),Vector3(.183,.005,.009),black)
	for side in [-1,1]:
		box(center,Vector3(side*.138,.034,.014),Vector3(.0015,.15,.0015),silver,Vector3(-12,0,0))
		box(center,Vector3(.065*side,.059,.013),Vector3(.112,.0015,.007),silver)
		for j in 14:
			box(center,Vector3(.065*side-.054+j*.0083,.1,-.002),Vector3(.001,.054,.009),black)
	for j in 8:
		box(center,Vector3(-.105+j*.03,-.034,.035),Vector3(.028,.018,.009),black)
		box(center,Vector3(-.105+j*.03,-.034,.041),Vector3(.006,.001,.001),orange)
	for i in 3:
		rod(center,Vector3((i-1)*.083,-.098,.03),Vector3((i-1)*.083,-.098,.07),.026,rubber)
		rim(center,Vector3((i-1)*.083,-.098,.069),.024,.001,orange)

func build(driver):
	orange.emission_enabled = true
	orange.emission = Color("ff620a")
	orange.emission_energy_multiplier = 0.8
	leather.normal_enabled = true
	leather.normal_texture = preload("res://textures/hide.webp")
	leather.normal_scale = 1.24
	leather.roughness = .49
	leather.uv1_triplanar = true
	leather.uv1_scale = Vector3(3.2,3.2,3.2)
	leather.clearcoat_enabled = true
	leather.clearcoat = .14
	leather.clearcoat_roughness = .62
	lacquer.albedo_texture = preload("res://textures/walnut.webp")
	lacquer.uv1_triplanar = true
	lacquer.uv1_scale = Vector3(1.,4.5,1.)
	lacquer.albedo_color = Color("a96243")
	lacquer.clearcoat_enabled = true
	lacquer.clearcoat = .64
	lacquer.clearcoat_roughness = .24
	dashboard(driver)
	add_child(inside)
	inside.build(self)
	add_child(screen)
	screen.build(self)
	steering()
	box(self,Vector3(0,1.667,-.502),Vector3(1.75,0.122,.13),black)
	box(self,Vector3(0,1.655,-0.524),Vector3(1.66,0.08,0.11),rubber)
	var hood = paint("172337",.19,.67)
	hood.clearcoat_enabled = true
	hood.clearcoat = .74
	hood.clearcoat_roughness = .19
	box(self,Vector3(0,0.982,-1.818),Vector3(1.76,0.13,1.41),hood,Vector3(-5,0,0))
	for side in [-1,1]:
		oval(self,Vector3(side*.58,1.029,-1.779),Vector3(.34,.078,1.38),hood).rotation_degrees.x = -5
		rod(self,Vector3(.697*side,1.096,-1.24),Vector3(.61*side,.99,-2.46),.004,rubber)
	# Door caps, weather seals, exterior mirrors and corner air outlets.
	for side in [-1,1]:
		box(self,Vector3(.843*side,1.003,-1.03),Vector3(.186,.168,.534),rubber)
		box(self,Vector3(.705*side,1.028,-.722),Vector3(.136,.071,.037),rubber)
		for j in 6:
			box(self,Vector3(.705*side,1.003+j*.009,-.701),Vector3(.123,.0025,.013),trim)
		rod(self,Vector3(.85*side,1.069,-.79),Vector3(1.02*side,1.12,-.79),.028,rubber)
		oval(self,Vector3(side*1.015,1.144,-.793),Vector3(.284,.158,.121),black).rotation_degrees.y = -side*24

		var a = Vector3(side*0.86,1.007,-1.227)
		var b = Vector3(side*0.746,1.654,-0.487)
		rod(self,a,b,0.061,leather)
		rod(self,a+Vector3(-side*.052,0,-.024),b+Vector3(-side*.052,0,-.024),0.021,black)
		box(self,Vector3(side*.864,.716,-.35),Vector3(.157,.75,1.94),black)
		box(self,Vector3(side*.843,1.021,-.35),Vector3(.167,.098,1.96),leather)
		box(self,Vector3(side*.805,.913,-.35),Vector3(.064,.046,1.72),lacquer)
		rod(self,Vector3(side*.855,1.035,-1.16),Vector3(side*.758,1.62,-.51),.019,rubber)
	# Rear camera excludes the cabin's render layer to avoid recursive reflections.
	var mirror = Node3D.new()
	add_child(mirror)
	mirror.position = Vector3(0,1.563,-.675)
	mirror.rotation_degrees = Vector3(11,-13,0)
	rod(self,Vector3(0,1.694,-.70),mirror.position+Vector3(0,0,-.013),.016,black)
	box(mirror,Vector3.ZERO,Vector3(.264,.078,.031),rubber)
	rear = SubViewport.new()
	rear.size = Vector2i(832,224)
	rear.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(rear)
	var cam = Camera3D.new()
	rear.add_child(cam)
	cam.fov = 22
	cam.far = 102
	cam.cull_mask = 5
	var glass = surface(mirror,Vector3(0,0,.017),Vector2(.251,.064),rear.get_texture(),.67)
	glass.mesh.flip_faces = true
	glass.scale.x = -1
	glass.material_override.cull_mode = BaseMaterial3D.CULL_DISABLED
	# Elliptical inset follows the shell, so no rectangular corners protrude.
	var inset = SurfaceTool.new()
	inset.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 48:
		for point in [Vector2.ZERO,Vector2.RIGHT.rotated(TAU*(i+1)/48),Vector2.RIGHT.rotated(TAU*i/48)]:
			inset.set_uv(Vector2(.5-.49*point.x,.5-.49*point.y))
			inset.set_normal(Vector3.BACK)
			inset.add_vertex(Vector3(point.x*.107,point.y*.057,0))
	var reflection = StandardMaterial3D.new()
	reflection.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	reflection.albedo_texture = rear.get_texture()
	reflection.albedo_color = Color(.73,.78,.85)
	reflection.cull_mode = BaseMaterial3D.CULL_DISABLED
	var ellipse = inset.commit()
	for side in [-1,1]:
		reflection = reflection.duplicate()
		reflection.albedo_texture = inside.side_camera(side)
		place(self,ellipse,Vector3(side*.986,1.144,-.733),reflection,Vector3(0,-side*24,0))
	var bounce = OmniLight3D.new()
	add_child(bounce)
	bounce.position = Vector3(-.32,1.56,-.63)
	bounce.light_color = Color("bdcfe5")
	bounce.light_cull_mask = 2
	bounce.omni_range = 1.8
	bounce.light_energy = .34
	var warm = OmniLight3D.new()
	add_child(warm)
	warm.position = Vector3(SEAT,1.10,-.681)
	warm.light_color = Color("ff6923")
	warm.light_cull_mask = 2
	warm.omni_range = .37
	warm.light_energy = .18

func sync(driver,refresh=false):
	inside.sync(driver,refresh)
	wheel.rotation.z = -driver.steer*1.52
	instruments.queue_redraw()
	if refresh or Engine.get_process_frames()%2==0:
		radio.queue_redraw()
		var cam = rear.get_camera_3d()
		if cam:
			cam.global_transform = global_transform*Transform3D(Basis(Vector3.UP,PI),Vector3(0,1.38,2.38))
			rear.render_target_update_mode = SubViewport.UPDATE_ONCE
