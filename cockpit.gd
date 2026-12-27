extends Node3D
# Dimensions in metres, origin on the road below the front seats.
const SEAT = -0.36
var wheel = Node3D.new()
var instruments
var radio
var rear
var bounce = OmniLight3D.new()
var spill = OmniLight3D.new()
var warm = OmniLight3D.new()
var inside = preload("res://interior.gd").new()
var screen = preload("res://windshield.gd").new()
const PBR = preload("res://pbr.gd")
const Finish = preload("res://cabin_materials.gd")
var black = Finish.surface("vinyl","1e2125",Vector3.ONE*2.8,1.35,.67,0.)
var trim = Finish.surface("vinyl","414446",Vector3.ONE*3.,1.15,.54,.04)
var rubber = Finish.surface("vinyl","101315",Vector3.ONE*3.6,.65,.79,0.)
var silver = paint("b0aeaa",.31,.74)
var leather = Finish.surface("hide","333236",Vector3.ONE*3.47,.84,.59,.036)
var grip = Finish.surface("hide","302d2d",Vector3.ONE*3.78,1.03,.49,.078)
var wool = Finish.surface("weave","343639",Vector3.ONE*1.94,.97,.65,0.)
var lacquer = Finish.surface("wood","69391f",Vector3(1.94,5.1,1.94),.62,.31,.71)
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

# A continuous raised seam along a padded edge. Each stitch shares a draw call.
func stitches(parent,points,material,radius):
	var batch = MultiMesh.new()
	var thread = CapsuleMesh.new()
	thread.radius = radius
	thread.height = .0064
	thread.radial_segments = 6
	thread.rings = 2
	batch.mesh = thread
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.instance_count = points.size()-1
	for i in batch.instance_count:
		var v = points[i+1]-points[i]
		var basis = Basis(Quaternion(Vector3.UP,v.normalized())).scaled_local(Vector3(1.,.72*v.length()/.0064,1.))
		batch.set_instance_transform(i,Transform3D(basis,(points[i+1]+points[i])*.5))
	var obj = MultiMeshInstance3D.new()
	obj.multimesh = batch
	obj.layers = 2
	obj.material_override = material
	obj.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(obj)

func steering(driver):
	var column = Node3D.new()
	add_child(column)
	column.position = Vector3(SEAT,1.04,-0.565)
	column.rotation_degrees.x = -20
	column.add_child(wheel)
	build_hands()
	rim(wheel,Vector3.ZERO,0.181,0.0185,grip)
	rim(wheel,Vector3(0,0,.012),.168,.00085,rubber)
	rim(wheel,Vector3(0,0,0.012),0.17,0.0014,trim)
	var spokes = []
	for side in [-1,1]:
		var arm = Node3D.new()
		spokes.append(arm)
		wheel.add_child(arm)
		arm.rotation_degrees.z = side*8
		oval(arm,Vector3(side*0.124,0,-0.004),Vector3(0.147,0.067,0.048),grip)
		box(arm,Vector3(side*0.123,0,0.017),Vector3(0.063,0.041,0.009),black)
		for j in 3:
			var key = ["louder","quieter","prev"][j] if side<0 else ["play","auto","next"][j]
			driver.controls.bind(arm,Vector3(side*(.104+.019*j),.003,.027),key,.014)
			box(arm,Vector3(side*(0.104+0.019*j),0,0.023),Vector3(0.017,0.029,0.005),rubber)
			box(arm,Vector3(side*(0.104+0.019*j),0.003,0.026),Vector3(0.006,0.001,0.001),orange)
		oval(wheel,Vector3(side*.167,.062,0),Vector3(.048,.068,.04),grip)
		var end = Vector3(SEAT+side*0.19,1.034,-0.677)
		rod(self,Vector3(SEAT,1.02,-0.7),end,0.009,rubber)
		rod(self,end,end+Vector3(side*0.055,0.012,0),0.016,black)
	var thread = paint("86745f",.78)
	for row in [-1,1]:
		var seam = PackedVector3Array()
		for n in 161:
			var a = TAU*n/160.
			var lateral = .169+row*.0018
			var depth = sqrt(.0185*.0185-pow(.181-lateral,2))+.00018
			seam.append(Vector3(lateral*cos(a),lateral*sin(a),depth))
		stitches(wheel,seam,thread,.00053)
	for side in [-1,1]:
		var a = spokes[0 if side<0 else 1]
		# Legends are inset in the illuminated multifunction switches.
		box(a,Vector3(.104*side,.003,.0262),Vector3(.001,.006,.0008),orange)
		for j in [-1,1]:
			box(a,Vector3(.142*side,.003+j*.0017,.0262),Vector3(.005,.0008,.0008),orange,Vector3(0,0,-j*side*39))
	inside.pad(wheel,Vector3(0,-.118,-.009),Vector3(.078,.125,.032),grip)
	inside.pad(wheel,Vector3(0,-.115,.008),Vector3(.052,.09,.009),rubber)
	for side in [-1,1]:
		rod(wheel,Vector3(.027*side,-.074,.01),Vector3(.022*side,-.153,.012),.0014,silver)
	for i in 3:
		box(wheel,Vector3(0,-.118-.005*i,.012),Vector3(.03,.001,.002),trim)
	oval(wheel,Vector3.ZERO,Vector3(0.208,0.146,0.067),grip)
	rim(wheel,Vector3(0,0,0.036),0.025,0.0016,silver)
	rod(wheel,Vector3(0,0,0.029),Vector3(0,0,0.036),0.024,rubber)
	for i in 4:
		var st = SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for n in 12:
			for v in [Vector2.ZERO,Vector2.RIGHT.rotated((i*12+n+1)*TAU/48),Vector2.RIGHT.rotated((i*12+n)*TAU/48)]:
				st.set_normal(Vector3.BACK)
				st.add_vertex(Vector3(v.x*0.016,v.y*0.016,0.037))
		var enamel = paint("3285cb" if i%2 else "eeeeee",.22)
		enamel.cull_mode = BaseMaterial3D.CULL_DISABLED
		place(wheel,st.commit(),Vector3.ZERO,enamel)
	rim(wheel,Vector3(0,0,.037),.0162,.00065,silver)
	rod(wheel,Vector3(-.016,0,.037),Vector3(.016,0,.037),.0004,silver)
	rod(wheel,Vector3(0,-.016,.037),Vector3(0,.016,.037),.0004,silver)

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
	var canopy = SurfaceTool.new()
	canopy.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 36:
		var a = PI*i/36
		var b = PI*(i+1)/36
		var p = Vector3(SEAT+.224*cos(a),1.133+.078*sin(a),-.754)
		var q = Vector3(SEAT+.224*cos(b),1.133+.078*sin(b),-.754)
		rod(self,p,q,.008,leather)
		rod(self,p+Vector3(0,-.006,.002),q+Vector3(0,-.006,.002),.0014,trim)
		for k in [0,1,2,2,1,3]:
			var v = p if k%2==0 else q
			var angle = a if k%2==0 else b
			var n = Vector3(.35*cos(angle),sin(angle),0.).normalized()
			canopy.set_normal(n)
			canopy.add_vertex(v+n*.006 if k<2 else v+Vector3(.012*cos(angle),-.011,-.21))
	var cover = canopy.commit()
	place(self,cover,Vector3.ZERO,leather)
	# Padded passenger-side fascia above a recessed wooden rail.
	var stitch = paint("827461",.78)
	var edge = PackedVector3Array()
	inside.pad(self,Vector3(.457,1.048,-.799),Vector3(.657,.098,.126),leather)
	for j in 79:
		edge.append(Vector3(.155+j*.0076,1.035,-.736))
	stitches(self,edge,stitch,.00075)
	for j in 2:
		box(self,Vector3(.425,1.015-j*.052,-.725),Vector3(.559,.0025,.005),silver)
	box(self,Vector3(.431,.989,-.724),Vector3(.56,.047,.005),lacquer)
	box(self,Vector3(.431,.946,-.745),Vector3(.55,.017,.024),rubber)
	inside.pad(self,Vector3(.378,.939,-.728),Vector3(.109,.015,.022),silver)
	for side in [-1,1]:
		var arc = PackedVector3Array()
		for j in 87:
			var angle = j*PI/86
			arc.append(Vector3(SEAT+.224*cos(angle),1.133+.078*sin(angle)+side*.003,-.7466))
		stitches(self,arc,stitch,.00066)
	var center = Node3D.new()
	add_child(center)
	center.position = Vector3(0.015,0.963,-0.70)
	center.rotation_degrees.y = -10
	inside.pad(center,Vector3(0,0,-.056),Vector3(.293,.307,.148),black,-12)
	inside.pad(center,Vector3(0,.099,-.005),Vector3(.279,.082,.041),rubber,-12)
	box(center,Vector3(0,.047,.019),Vector3(.246,.009,.006),rubber)
	box(center,Vector3(0,.046,.023),Vector3(.219,.001,.001),trim)
	for row in [-1,1]:
		box(center,Vector3(0,.049+row*.003,.024),Vector3(.231,.0009,.001),silver)
	# Ribbed vent wheel with a cool/warm index.
	rod(center,Vector3(-.006,.097,.022),Vector3(.006,.097,.022),.013,black)
	for j in 7:
		box(center,Vector3(0,.086+j*.0037,.035-.00065*abs(j-3)),Vector3(.011,.001,.0016),trim)
	for side in [-1,1]:
		var mark = paint("d83724" if side<0 else "3298fa",.41)
		mark.emission_enabled = true
		mark.emission = mark.albedo_color
		mark.emission_energy_multiplier = .6
		box(center,Vector3(0,.098+side*.017,.028),Vector3(.005,.002,.001),mark)
	for side in [-1,1]:
		box(center,Vector3(0.065*side,0.098,0.001),Vector3(0.119,0.062,0.016),black,Vector3(-12,0,0))
		for j in 7:
			box(center,Vector3(0.065*side,0.074+0.008*j,0.017-0.0017*j),Vector3(0.116,0.0025,0.014),trim)
		inside.pad(center,Vector3(.065*side,.1,.026),Vector3(.024,.009,.012),black)
		box(center,Vector3(.065*side,.1,.032),Vector3(.022,.002,.001),silver)
		rod(center,Vector3(side*0.118,0.016,0.01),Vector3(side*0.118,0.016,0.044),0.014,rubber)
		rim(center,Vector3(side*0.118,0.016,0.043),0.013,0.001,silver)
	driver.controls.bind(center,Vector3(-.118,.016,.044),"volume",.022)
	driver.controls.bind(center,Vector3(.118,.016,.044),"dimmer",.022)
	driver.controls.bind(center,Vector3(0,.015,.027),"play",.032)
	radio = display_panel(driver,center,Vector3(0,0.015,0.027),Vector2(0.19,0.034),2)
	for side in [-1,1]:
		box(center,Vector3(.118*side,.023,.044),Vector3(.0014,.006,.001),orange)
	for i in 4:
		box(center,Vector3(0,.067+i*.01,.03),Vector3(.0012,.003,.0015),trim)
	for side in [-1,1]:
		box(center,Vector3(side*.138,.034,.014),Vector3(.0015,.15,.0015),silver,Vector3(-12,0,0))
		box(center,Vector3(.065*side,.059,.013),Vector3(.112,.0015,.007),silver)
		for j in 14:
			box(center,Vector3(.065*side-.054+j*.0083,.1,-.002),Vector3(.001,.054,.009),black)
	# All switchgear follows the tilted stack, including the fascia behind it.
	var stack = Node3D.new()
	center.add_child(stack)
	stack.position = Vector3(0,-.008,.033)
	stack.rotation_degrees.x = -17
	inside.pad(stack,Vector3(0,-.164,-.065),Vector3(.292,.345,.129),black)
	box(stack,Vector3(0,-.073,.003),Vector3(.266,.132,.007),rubber)
	for side in [-1,1]:
		box(stack,Vector3(.135*side,-.148,.003),Vector3(.002,.273,.002),silver)
	for i in 8:
		var x = -.1085+i*.031
		driver.controls.bind(stack,Vector3(x,-.018,.015),driver.controls.TOP[i],.018)
		inside.pad(stack,Vector3(x,-.018,.01),Vector3(.029,.019,.01),black)
		box(stack,Vector3(x,-.019,.015),Vector3(.006,.001,.001),orange)
		if i<6:
			box(stack,Vector3(x,-.014,.015),Vector3(.002,.001,.001),trim)
	for i in 3:
		var x = (i-1)*.085
		rod(stack,Vector3(x,-.078,.005),Vector3(x,-.078,.027),.028,black)
		rim(stack,Vector3(x,-.078,.027),.026,.0011,silver)
		rim(stack,Vector3(x,-.078,.029),.022,.001,rubber)
		for j in 13:
			var a = -2.29+j*.382
			var p = Vector3(x+.034*sin(a),-.078+.034*cos(a),.008)
			box(stack,p,Vector3(.0015,.003 if j%3 else .005,.002),orange,Vector3(0,0,-rad_to_deg(a)))
		var pointer = Node3D.new()
		stack.add_child(pointer)
		pointer.position = Vector3(x,-.078,.029)
		rod(pointer,Vector3.UP*.014,Vector3.UP*.024,.0012,orange)
		driver.controls.pointers.append(pointer)
		driver.controls.bind(stack,pointer.position,driver.controls.DIALS[i],.039)
	for i in 5:
		var x = -.096+.048*i
		driver.controls.bind(stack,Vector3(x,-.145,.017),driver.controls.LOWER[i],.024)
		inside.pad(stack,Vector3(x,-.145,.009),Vector3(.045,.024,.016),rubber)
		box(stack,Vector3(x,-.144,.017),Vector3(.01,.001,.002),orange if i!=2 else trim)
		if i==2:
			for j in [-1,1]:
				box(stack,Vector3(.0025*j,-.141,.017),Vector3(.001,.008,.001),orange,Vector3(0,0,j*32))
	inside.pad(stack,Vector3(0,-.194,.002),Vector3(.252,.053,.012),lacquer)
	box(stack,Vector3(0,-.176,.009),Vector3(.088,.003,.006),silver)
	inside.pad(stack,Vector3(0,-.257,.003),Vector3(.226,.045,.009),rubber)
	for side in [-1,1]:
		inside.pad(stack,Vector3(.056*side,-.256,.006),Vector3(.108,.039,.006),black)
		box(stack,Vector3(.056*side,-.268,.01),Vector3(.035,.001,.001),trim)

func build(driver):
	orange.emission_enabled = true
	orange.emission = Color("ff620a")
	orange.emission_energy_multiplier = 0.8
	PBR.mapped(silver,PBR.STEEL,.34)
	silver.albedo_color = Color("e1e2e4")
	add_child(inside)
	inside.build(self)
	dashboard(driver)
	add_child(screen)
	screen.build(self)
	steering(driver)
	box(self,Vector3(0,1.667,-.502),Vector3(1.75,0.122,.13),wool)
	box(self,Vector3(0,1.655,-0.524),Vector3(1.66,0.08,0.11),rubber)
	var hood = paint("20304a",.19,.67)
	PBR.mapped(hood,PBR.PAINT,.52)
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
		rod(self,a,b,0.061,wool)
		rod(self,a+Vector3(-side*.052,0,-.024),b+Vector3(-side*.052,0,-.024),0.021,black)
		box(self,Vector3(side*.864,.716,-.35),Vector3(.157,.75,1.94),black)
		box(self,Vector3(side*.843,1.021,-.35),Vector3(.167,.098,1.96),leather)
		box(self,Vector3(side*.77,.913,-.35),Vector3(.037,.045,1.72),lacquer)
		rod(self,Vector3(side*.749,.887,-1.11),Vector3(side*.749,.887,.41),.0018,silver)
		rod(self,Vector3(side*.749,.938,-1.11),Vector3(side*.749,.938,.41),.0016,trim)
		rod(self,Vector3(side*.855,1.035,-1.16),Vector3(side*.758,1.62,-.51),.019,rubber)
	# Rear camera excludes the cabin's render layer to avoid recursive reflections.
	var mirror = Node3D.new()
	add_child(mirror)
	mirror.position = Vector3(0,1.563,-.675)
	mirror.rotation_degrees = Vector3(9,-10,0)
	rod(self,Vector3(0,1.694,-.70),mirror.position+Vector3(0,0,-.013),.016,black)
	inside.pad(mirror,Vector3.ZERO,Vector3(.276,.086,.036),rubber)
	inside.pad(mirror,Vector3(0,0,.011),Vector3(.263,.074,.016),black)
	inside.pad(mirror,Vector3(0,-.045,.001),Vector3(.031,.01,.014),trim)
	rear = SubViewport.new()
	rear.size = Vector2i(832,224)
	rear.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(rear)
	var cam = Camera3D.new()
	rear.add_child(cam)
	cam.fov = 22
	cam.far = 102
	cam.cull_mask = 5
	var glass = surface(mirror,Vector3(0,0,.020),Vector2(.251,.064),rear.get_texture(),.67)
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
	add_child(bounce)
	bounce.position = Vector3(-.32,1.49,-.63)
	bounce.light_color = Color("bdcfe5")
	bounce.light_cull_mask = 2
	bounce.omni_range = 1.8
	bounce.light_energy = .052
	bounce.light_volumetric_fog_energy = 0.
	# Warm spill from the radio face catches the underside of the wheel.
	add_child(spill)
	spill.position = Vector3(.016,1.02,-.512)
	spill.light_color = Color("ff9e59")
	spill.light_cull_mask = 2
	spill.light_energy = .016
	spill.omni_range = .68
	spill.light_volumetric_fog_energy = 0.
	add_child(warm)
	warm.position = Vector3(SEAT,1.10,-.681)
	warm.light_color = Color("ff6923")
	warm.light_cull_mask = 2
	warm.omni_range = .37
	warm.light_energy = .029
	warm.light_volumetric_fog_energy = 0.

func sync(driver,refresh=false):
	inside.sync(driver,refresh)
	wheel.rotation.z = -driver.steer*1.52
	sync_hands(driver)
	instruments.queue_redraw()
	if refresh or Engine.get_process_frames()%2==0:
		radio.queue_redraw()
		var cam = rear.get_camera_3d()
		if cam:
			cam.global_transform = global_transform*Transform3D(Basis(Vector3.UP,PI),Vector3(0,1.38,2.38))
			rear.render_target_update_mode = SubViewport.UPDATE_ONCE

var arms = []
func build_hands():
	var generator = preload("res://grip.gd").new()
	var hands = generator.build()
	var sleeve_mesh = generator.sleeve()
	var upper_mesh = generator.sleeve(true)
	var fabric = ShaderMaterial.new()
	fabric.shader = preload("res://jacket.gdshader")
	fabric.set_shader_parameter("rough_map",preload("res://textures/weave_rough.webp"))
	fabric.set_shader_parameter("threads",preload("res://textures/weave_diff.webp"))
	fabric.set_shader_parameter("fibres",preload("res://textures/weave_nor_gl.webp"))
	for j in 2:
		var side = 2*j-1
		var shader = ShaderMaterial.new()
		shader.shader = preload("res://hand.gdshader")
		shader.set_shader_parameter("leather_diffuse",preload("res://textures/hide_diff.webp"))
		shader.set_shader_parameter("hide",preload("res://textures/hide_nor_gl.webp"))
		shader.set_shader_parameter("pores",preload("res://textures/hide_rough.webp"))
		shader.set_shader_parameter("side",float(side))
		var theta = .414*side
		var hand = place(wheel,hands[j],Vector3(.181*side,0,0).rotated(Vector3.BACK,theta),shader)
		hand.rotation.z = theta
		var sleeve = place(self,sleeve_mesh,Vector3.ZERO,fabric)
		var upper = place(self,upper_mesh,Vector3.ZERO,fabric)
		arms.append([side,hand,sleeve,upper])

func segment(start,stop):
	var v = stop-start
	return Transform3D(Basis(Quaternion(Vector3.BACK,v.normalized())).scaled_local(Vector3(1.,1.,v.length())),start)

func solve_arm(wrist,shoulder,side):
	# A 28 cm forearm and a 33 cm upper arm. Roll the shoulder forward
	# on distant reaches instead of stretching the sleeve with steering.
	var toward = shoulder-wrist
	var length_m = minf(.607,toward.length())
	var axis = toward.normalized()
	var along = (.28*.28-.33*.33+length_m*length_m)/(2.*length_m)
	var out = Vector3(.38*side,-1.,-.12).slide(axis).normalized()
	var elbow = wrist+axis*along+out*sqrt(maxf(.0,.28*.28-along*along))
	return [elbow,wrist+axis*length_m]


func sync_hands(driver):
	for entry in arms:
		var side = entry[0]
		var hand = entry[1]
		var sleeve = entry[2]
		hand.visible = driver.graphics.hands!=0 and not driver.controls.active
		var upper = entry[3]
		upper.visible = hand.visible
		sleeve.visible = hand.visible
		if not hand.visible: continue
		# The contact patch stays fixed on the rim. Flex only the wrist end.
		var shoulder = Vector3(SEAT+.205*side,1.123+driver.seat_height,.012+driver.distance_back)
		var anchor = Vector3(.029*side,-.055,.111)
		# Compose the transforms in cabin space for accuracy far from world origin.
		var mount = wheel.get_parent().transform*wheel.transform*hand.transform
		var provisional = solve_arm(mount*anchor,shoulder,side)
		var forearm = mount.affine_inverse()*provisional[0]
		var delta = ((forearm-Vector3(.029*side,-.015,.046)).normalized()*.078-Vector3(0,-.04,.065)).limit_length(.042)
		hand.material_override.set_shader_parameter("bend",delta)
		hand.material_override.set_shader_parameter("leather",driver.graphics.hands==2)
		var wrist = mount*(anchor+delta)
		var pose = solve_arm(wrist,shoulder,side)
		sleeve.transform = segment(wrist,pose[0])
		upper.transform = segment(pose[0],pose[1])
