extends RefCounted

# Models share a handful of surfaces per variant, including inset windows and running lights.
const Finish = preload("res://finishes.gd")
const PAINT = ["a8b7c8","313947","913325","e4e6e2","596471","193957","b49978","333a3f"]
var trim = finish("181a21",.43)
var rubber = Finish.vehicle(2,"17181a")
var alloy = Finish.vehicle(4,"9ea6ad")
var glass = Finish.vehicle(1,"0e1a24")
var head = finish("ddedff",.23,0.,8.5)
var tail = Finish.vehicle(5,"ff1606")
var amber = finish("ff7a0a",.33,0.,5.)
var plate = finish("dcded7",.45,0.,.20)
var templates = {}
var parts = {}
var cube = BoxMesh.new()
var disc = CylinderMesh.new()
var effects = []
var indicators = BoxMesh.new()
var brakes = BoxMesh.new()
var batches = preload("res://instances.gd").new()
var reflections = []

func _init():
	disc.radial_segments = 24
	indicators.material = amber
	brakes.material = tail
	for i in 2:
		var reflect = ShaderMaterial.new()
		reflect.shader = preload("res://reflection.gdshader")
		reflect.set_shader_parameter("grain",Finish.PBR.ASPHALT[1])
		reflect.set_shader_parameter("rear",i==1)
		var plane = PlaneMesh.new()
		plane.size = Vector2(1.63,7.8)
		plane.material = reflect
		reflections.append(plane)
	for i in 3:
		var mat = ShaderMaterial.new()
		mat.shader = preload("res://halo.gdshader")
		mat.set_shader_parameter("rear",i==1)
		mat.set_shader_parameter("plume",i==2)
		mat.set_shader_parameter("cloud",preload("res://textures/powder.webp"))
		var quad = QuadMesh.new()
		quad.size = Vector2.ONE
		quad.material = mat
		effects.append(quad)

func finish(hex,r,m=0.,e=0.):
	var mat = StandardMaterial3D.new()
	mat.albedo_color = Color(hex)
	mat.roughness = r
	mat.metallic = m
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	if e>0:
		mat.emission_enabled = true
		mat.emission = mat.albedo_color
		mat.emission_energy_multiplier = e
	return mat

func part(m):
	if not parts.has(m):
		var st = SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_material(m)
		parts[m] = st
	return parts[m]

func box(x,y,z,w,h,d,m,tilt=0.):
	part(m).append_from(cube,0,Transform3D(Basis(Vector3.RIGHT,tilt).scaled_local(Vector3(w,h,d)),Vector3(x,y,z)))

func axle(z,x,r):
	for side in [-1,1]:
		for j in 3:
			var size = [2.*r,1.29*r,.72*r][j]
			part([rubber,alloy,trim][j]).append_from(disc,0,Transform3D(Basis(Vector3.FORWARD,PI*.5).scaled_local(Vector3(size,.14-j*.048,size)),Vector3((x-.068+j*.058)*side,r,z)))

# Each profile gives longitudinal station, belt height and half width.
func shell(profiles,m):
	var previous = []
	var mesh = part(m)
	for p in profiles:
		var w = p[2]
		var y = p[1]
		var z = p[0]
		var row = [Vector3(-w*.86,.23,z),Vector3(-w,.43,z),Vector3(-w,y-.13,z),Vector3(-w*.86,y,z),Vector3(0,y+.045,z),Vector3(w*.86,y,z),Vector3(w,y-.13,z),Vector3(w,.43,z),Vector3(w*.86,.23,z)]
		if not previous.is_empty():
			for j in row.size():
				var k = (j+1)%row.size()
				var corners = [previous[j],row[j],previous[k],row[k]]
				for n in [0,1,2,2,1,3]:
					mesh.set_normal((corners[1]-corners[0]).cross(corners[2]-corners[0]).normalized())
					mesh.set_uv(Vector2.ZERO)
					mesh.add_vertex(corners[n])
		previous = row

func body(kind):
	var key = kind
	if templates.has(key): return templates[key]
	var paint = Finish.vehicle(0,"ffffff")
	var heavy = kind>=2
	var bus = kind==3
	var l = [2.33,2.44,6.,5.4][kind]
	var w = 1.24 if heavy else .92
	var y = .81 if heavy else .72
	if not heavy:
		var suv = kind==1
		var h = 1.77 if suv else 1.47
		var end = 1.84 if suv else 1.18
		shell([[-l,.77,.81],[-l+.24,.89,.92],[-1.,1.02,.95],[1.33,1.07,.95],[l-.16,1.01,.92],[l,.93,.84]],paint)
		box(0,.596,l-.027,1.673,.65,.057,paint)
		box(0,.538,-l+.026,1.62,.49,.055,paint)
		box(0,1.16,.16,.99,.47,1.65,glass)
		# Tapered cabin glazing and painted pillars.
		var a = Vector3(.88,1.,-1.11)
		var b = Vector3(.68,h,-.33)
		var c = Vector3(.68,h,end-.23)
		var d = Vector3(.88,1.,end+.39)
		for p in [[-1.,a,b],[1.,d,c]]:
			var mid = (p[1]+p[2])*.5
			box(0,mid.y,mid.z,1.42,.046,Vector2(p[2].y-p[1].y,p[2].z-p[1].z).length(),glass,-atan2(p[2].y-p[1].y,p[2].z-p[1].z))
		box(0,h,.5*(end-.56),1.43,.074,end+.15,paint)
		for side in [-1,1]:
			var st = part(glass)
			for k in [0,1,2,0,2,3]:
				var v = [a,b,c,d][k]
				st.set_normal(Vector3(side,.29,0).normalized())
				st.set_uv(Vector2.ZERO)
				st.add_vertex(Vector3(side*v.x,v.y,v.z))
			for pair in [[a,b],[c,d],[Vector3(.88,1.,.42),Vector3(.68,h,.42)]]:
				var from = pair[0]*Vector3(side,1,1)
				var to = pair[1]*Vector3(side,1,1)
				part(paint if pair[0].z!=.42 else trim).append_from(cube,0,Transform3D(Basis(Quaternion(Vector3.UP,(to-from).normalized())).scaled_local(Vector3(.092,from.distance_to(to),.106)),(from+to)*.5))
			box(side*.94,1.07,-.81,.26,.115,.22,paint)
			box(side*.944,.62,0,.027,.049,2.29,trim)
			for j in [-.31,.88]: box(.939*side,.924,j,.039,.036,.189,alloy)
			box(side*.51,.301,l,.172,.074,.1,trim)
			if suv: box(side*.59,h+.061,.69,.067,.07,1.95,alloy)
		for z in [-1.43,1.46]:
			axle(z,.969,.371 if suv else .333)
			for side in [-1,1]:
				for i in 7:
					var spin = Basis(Vector3.RIGHT,TAU*i/7.)
					var center = Vector3(side*.996,.371 if suv else .333,z)
					part(alloy).append_from(cube,0,Transform3D(spin.scaled_local(Vector3(.026,.13,.033)),center+spin.y*.096))
		# Recess the licence plate into a shadowed panel, with a chrome trim strip.
		box(0,.60,l+.011,.666,.232,.053,trim)
		box(0,.737,l+.042,.704,.019,.042,alloy)
		box(0,.80,l+.041,1.45,.012,.015,trim)
		box(0,h-.135,end-.094,.38,.034,.034,tail)
	else:
		var height = 3.38 if bus else 3.86
		box(0,.69,0,2.36,.71,2*l-.14,trim)
		box(0,1.95,-l+1.23,2.42,2.88,2.4,paint)
		box(0,2.43,-l+.016,2.28,1.21,.067,glass)
		box(0,2.29,1.23,2.464,height-1.04,2*l-2.46,paint if bus else Finish.vehicle(3,"909ba8"))
		box(0,.65,l-.02,2.46,.74,.08,paint)
		for side in [-1,1]:
			box(side*1.21,2.44,-l+1.,.05,1.18,1.65,glass)
			box(side*1.32,2.37,-l+.14,.22,.52,.18,trim)
			box(side*1.24,1.24,1.22,.04,.083,2*l-2.54,alloy)
			for i in 6:
				box(side*1.267,.97,i*1.57-3.,.03,.06,.133,amber)
				if bus: box(side*1.24,2.41,i*1.34-2.12,.034,1.15,1.28,glass)
			box(side*1.06,height-.32,l,.13,.09,.04,tail)
			if not bus:
				box(side*.47,2.38,l,.038,2.47,.062,alloy)
				box(side*1.135,2.36,l,.05,2.57,.049,alloy)
		if bus: box(0,2.48,l,2.23,1.23,.046,glass)
		else: box(0,2.4,l,.027,2.64,.055,trim)
		for z in ([-3.73,3.8] if bus else [-4.7,-2.36,3.32,4.46]): axle(z,1.27,.49)
	for side in [-1,1]:
		box(side*(w-.254),y,l+.022,.416,.145,.078,trim)
		box(side*(w-.254),y+.025,l+.069,.381,.066,.032,tail)
		box(side*(w-.09),y-.03,l+.068,.066,.114,.03,tail)
		box(side*(w-.25),y,-l-.03,.425,.154,.09,trim)
		box(side*(w-.25),y,-l-.085,.386,.088,.027,head)
	box(0,.59,l+.054,.515,.117,.038,plate)
	for i in 7: box(-.18+i*.06,.596,l+.077,.03,.063,.016,trim)
	if not heavy:
		box(0,.48,l+.045,1.66,.018,.047,alloy)
		box(0,.856,l+.045,.077,.068,.025,alloy)
		for side in [-1,1]:
			box(side*.668,.36,l+.068,.23,.033,.02,tail)
			box(side*.545,.27,l+.041,.215,.084,.093,alloy)
			box(side*.545,.27,l+.093,.191,.063,.016,rubber)
	box(0,.41,l+.033,w*1.78,.084,.085,trim)
	box(0,y-.045,-l-.049,w,.285,.054,trim)
	for j in 4: box(0,y-.16+j*.07,-l-.08,w,.014,.026,alloy)
	var mesh = ArrayMesh.new()
	for m in parts:
		var st = parts[m]
		st.set_material(m)
		st.commit(mesh)
	parts.clear()
	templates[key] = mesh
	return mesh


func create(kind,hue):
	var node = Node3D.new()
	var l = [2.33,2.44,6.,5.4][kind]
	var x = 1. if kind>=2 else .67
	var y = .81 if kind>=2 else .72
	var beam = SpotLight3D.new()
	beam.position = Vector3(0,.82,-l-.2)
	beam.rotation_degrees.x = -6
	beam.light_color = Color("d9e8ff")
	beam.light_energy = 1.65
	beam.light_specular = .035
	beam.light_cull_mask = 13
	beam.spot_angle = 33.
	beam.spot_range = 32
	beam.spot_attenuation = .56
	beam.light_volumetric_fog_energy = 1.57
	node.add_child(beam)
	var stop = OmniLight3D.new()
	stop.position = Vector3(0,.76,l+.27)
	stop.light_color = Color("ff1c0c")
	stop.omni_range = 5.
	stop.light_volumetric_fog_energy = .57
	stop.light_specular = .014
	stop.light_cull_mask = 13
	node.add_child(stop)
	return {"node":node,"half":l,"width":x+.28,"beam":beam,"stop":stop,
		"body":body(kind),"colour":Color(PAINT[hue]).srgb_to_linear(),"lights_y":y}

# Body, brake lights, indicators, spray and streaks are independent streams.
# Only real lights retain a per-car node. The same pose feeds all three mirrors.
func submit(parent,a,dz,spray):
	var pose = a.node.transform
	var section = floori((dz+56.)/144.)
	batches.put(parent,section,a.body,pose,a.colour)
	var x = a.width-.28
	var y = a.lights_y
	var l = a.half
	if a.slow:
		batches.put(parent,section,brakes,pose.translated_local(Vector3(0,1.03,l+.081)).scaled_local(Vector3(.39,.051,.035)))
	if a.dest!=a.lane and fmod(a.signal_age,.74)<.39:
		var side = a.dest-a.lane
		batches.put(parent,section,indicators,pose.translated_local(Vector3(side*(x+.112),y+.097,l+.112)).scaled_local(Vector3(.15,.058,.032)))
	if spray:
		batches.put(parent,section,effects[2],pose.translated_local(Vector3(0,.29,l+.51)).scaled_local(Vector3(x*4.8,1.1,1.)))
	for side in [-1,1]:
		batches.put(parent,section,effects[0],pose.translated_local(Vector3(side*x,y,-l-.116)).scaled_local(Vector3(2.82,1.65,1.)))
		batches.put(parent,section,effects[1],pose.translated_local(Vector3(side*x,y,l+.114)).scaled_local(Vector3(1.53,.81,1.)))
		batches.put(parent,section,reflections[0],pose.translated_local(Vector3(side*x,.019,-l-3.9)).rotated_local(Vector3.UP,PI),null,4)
		batches.put(parent,section,reflections[1],pose.translated_local(Vector3(side*x,.019,l+3.9)),null,4)

func beacon(a):
	var bar = MeshInstance3D.new()
	bar.mesh = cube
	bar.position = Vector3(0,3.8,5.75)
	bar.scale = Vector3(1.43,.17,.24)
	bar.material_override = amber
	a.node.add_child(bar)
	var light = OmniLight3D.new()
	light.light_color = Color("ff9b17")
	light.omni_range = 9.
	light.light_energy = 2.6
	bar.add_child(light)
	a.beacon = bar
