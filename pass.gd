extends Node3D
const LENGTH = 32000.0
const STEP = 64
var highway = false
var freeway = preload("res://highway.gd").new()
var winter_path : PackedVector3Array
var path := PackedVector3Array()
var chunks := {}
var firs := []
var limbs := []
var brush = []
var reflector = StandardMaterial3D.new()
var snow := StandardMaterial3D.new()
var bark := StandardMaterial3D.new()
var glow := StandardMaterial3D.new()
var wood := StandardMaterial3D.new()
var ground = ShaderMaterial.new()
var snowbank = ShaderMaterial.new()
var last := -999
var mist = ShaderMaterial.new()
var detail = 2

func _init():
	mist.shader = preload("res://drift.gdshader")
	# Arc-length resampling keeps velocity independent of bend density.
	var curve := Curve3D.new()
	curve.bake_interval = 1.0
	for i in 8193:
		var a = TAU*i/8192
		var radius = 3500 + 410*sin(7*a) + 115*sin(32*a) + 38*cos(69*a)
		curve.add_point(Vector3(radius*cos(a),105*sin(4*a)+24*cos(17*a),radius*sin(a)))
	var length = curve.get_baked_length()
	for i in 32000:
		path.append(curve.sample_baked(i*length/LENGTH)*LENGTH/length)
	snow.albedo_color = Color("c4d2e3")
	wood.albedo_color = Color("422b24")
	bark.albedo_color = Color("141c22")
	glow.albedo_color = Color("a36833")
	glow.emission_enabled = true
	glow.emission = Color("ff9c40")
	glow.emission_energy_multiplier = 1.65
	reflector.albedo_color = Color("ffc395")
	reflector.emission_enabled = true
	reflector.emission = Color("e7773e")
	reflector.emission_energy_multiplier = .38
	for i in 3:
		firs.append(tree(172+i))
		limbs.append(timber(183+i))
	for mat in [ground,snowbank]:
		mat.shader = preload("res://powder.gdshader")
		mat.set_shader_parameter("powder",preload("res://textures/powder.webp"))
		mat.set_shader_parameter("grain",preload("res://textures/snow.webp"))
		mat.set_shader_parameter("road",mat==ground)
	snow.cull_mode = BaseMaterial3D.CULL_DISABLED
	snow.normal_enabled = true
	snow.normal_texture = preload("res://textures/snow.webp")
	snow.normal_scale = .29
	wood.albedo_texture = preload("res://textures/boards.webp")
	wood.albedo_color = Color("dac5b1")
	wood.uv1_triplanar = true
	wood.uv1_scale = Vector3(.42,.42,.42)
	bark.albedo_texture = preload("res://textures/trunk.webp")
	bark.albedo_color = Color("aaa199")
	bark.uv1_triplanar = true
	for j in 3:
		firs.append(species(j))
		brush.append(thicket(j))

func switch_route(enabled):
	if highway==enabled: return
	if worker.is_started(): worker.wait_to_finish()
	ready_data.clear()
	for node in chunks.values(): node.free()
	chunks.clear()
	last = -999
	highway = enabled
	if highway:
		winter_path = path
		freeway.prepare()
		path = freeway.route
	else: path = winter_path

func at(s:float) -> Vector3:
	var i = floori(s)
	return path[posmod(i,path.size())].lerp(path[posmod(i+1,path.size())],s-i)

func forward(s:float) -> Vector3:
	return (at(s+3)-at(s-3)).normalized()

func right(s:float) -> Vector3:
	return forward(s).cross(Vector3.UP).normalized()

func bend(s:float) -> float:
	return right(s).dot(forward(s+3)-forward(s-3))/6.0

func tree(seed_value:int):
	# A whorl of curved cutout boughs. UV seams stay inside each atlas cell.
	var rng = RandomNumberGenerator.new()
	rng.seed = seed_value
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for wing in 8:
		var a = TAU*wing/8.0
		var axis = Vector3(cos(a),0,sin(a))
		var across = axis.cross(Vector3.UP)
		var cell = rng.randi_range(0,3)
		var reach = rng.randf_range(2.42,3.35)
		for y in 10:
			for col in 3:
				for corner in [0,1,2,2,1,3]:
					var t = (y+(corner>>1))/10.0
					var u = (col+corner%2)/3.0
					var radius = u*reach
					var fold = 0.16*sin(t*24.0+wing)+0.09*cos(wing*1.7)
					var branch = axis*radius+across*(fold+0.27*u*u)*radius
					var lift = sin(wing*2.7)*0.12*t - 0.19*u*sin(t*27+wing)
					var tx = 0.5+(-1 if wing%2 else 1)*u*0.49
					st.set_uv(Vector2((cell+tx)*0.25,t))
					st.set_normal((axis*(.65+u)+Vector3.UP*.8).normalized())
					st.add_vertex(branch+Vector3.UP*((1.0-t)*14.0+lift))
	var mat = StandardMaterial3D.new()
	mat.albedo_texture = preload("res://fir.webp")
	mat.albedo_color = Color("a7b3c2")
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	mat.alpha_scissor_threshold = 0.48
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = 0.92
	mat.backlight_enabled = true
	mat.backlight = Color("424c5c")
	st.set_material(mat)
	return st.commit()

func species(kind):
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var height_m = [13.,16.,20.][kind]
	var width = [6.8,7.1,8.][kind]
	for j in 4:
		var azimuth = j*PI/4
		var axis = Vector3(cos(azimuth),0,sin(azimuth))
		var lateral = axis.cross(Vector3.UP)
		for y in 13:
			for col in 6:
				for k in [0,1,2,2,1,3]:
					var u = (col+k%2)/6.0
					var t = (y+(k>>1))/13.0
					var radius = (u-.5)*width
					var depth = radius*sin(j*9+t*16.)*.155
					var p = axis*radius + lateral*depth
					p.y = (1.-t)*height_m+.19*sin(17*j+8*u)*absf(radius)
					st.set_uv(Vector2((kind+.005+.99*u)/3.0,t))
					st.set_normal((axis*radius+Vector3.UP*2.7).normalized())
					st.add_vertex(p)
	var m = StandardMaterial3D.new()
	m.albedo_texture = preload("res://textures/forest.webp")
	m.albedo_color = Color("bccada") if kind!=0 else Color("939faf")
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.alpha_scissor_threshold = .41
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.backlight_enabled = true
	m.backlight = Color("535965")
	m.roughness = .86
	st.set_material(m)
	st.index()
	return st.commit()

func block(parent,pos,size,mat,tilt=0.0):
	var mesh = BoxMesh.new()
	mesh.size = size
	mesh.material = mat
	var item = MeshInstance3D.new()
	item.mesh = mesh
	parent.add_child(item)
	item.position = pos
	item.rotation.z = tilt

func chalet(parent,s):
	var house = Node3D.new()
	parent.add_child(house)
	house.position = at(s)+right(s)*11
	house.look_at(at(s),Vector3.UP,true)
	block(house,Vector3(0,1.35,0),Vector3(7,4.2,6),wood)
	for n in 19:
		block(house,Vector3(0,0.15+n*.182,0),Vector3(7.08,.163,6.08),wood)
	for n in 8:
		block(house,Vector3(0,3.51+n*.108,0),Vector3(6.6-n*.77,.128,6.01),wood)
	block(house,Vector3(2.3,4.1,-.8),Vector3(.68,2.5,.75),bark)
	block(house,Vector3(2.3,5.4,-.8),Vector3(.86,.17,.94),snow)
	for side in [-1,1]:
		block(house,Vector3(side*1.96,3.98,0),Vector3(4.65,0.48,7),snow,-side*0.34)
		block(house,Vector3(side*1.96,3.78,0),Vector3(4.62,0.27,7.05),bark,-side*.34)
		block(house,Vector3(side*2,1.8,3.07),Vector3(1.7,1.52,.12),bark)
		block(house,Vector3(side*2,1.03,3.23),Vector3(1.84,.13,.32),snow)
		block(house,Vector3(side*2,1.82,3.22),Vector3(1.62,.075,.07),wood)
		for j in [-1,1]:
			block(house,Vector3(side*2+j*0.38,1.78,3.14),Vector3(0.67,1.23,0.08),glow)
			block(house,Vector3(side*3.54,1.7,j*1.5),Vector3(.18,1.2,1.1),glow)
			block(house,Vector3(side*3.62,1.7,j*1.5),Vector3(.1,1.25,.075),wood)
			block(house,Vector3(side*3.62,1.78,j*1.5),Vector3(.1,.065,1.2),wood)
			block(house,Vector3(side*3.62,1.09,j*1.5),Vector3(.31,.1,1.32),snow)
	block(house,Vector3(0,1,3.04),Vector3(1.3,2.4,0.12),bark)
	var lamp = OmniLight3D.new()
	house.add_child(lamp)
	lamp.position = Vector3(0,2,4)
	lamp.light_color = Color("ff9c54")
	lamp.omni_range = 9
	lamp.light_energy = 3.8
	lamp.shadow_enabled = true
	lamp.light_size = .32
	for side in [-1,1]:
		var sill_light = OmniLight3D.new()
		house.add_child(sill_light)
		sill_light.position = Vector3(3.96*side,1.69,1.2)
		sill_light.light_color = Color("ff9641")
		sill_light.omni_range = 6.8
		sill_light.light_energy = 2.1
		sill_light.light_volumetric_fog_energy = 1.8
		for i in 2:
			block(house,Vector3(side*3.67,1.7,(i*2-1)*1.5),Vector3(.1,1.36,.06),wood)
		for j in 5:
			block(house,Vector3(side*3.6,.15+j*.16,3.57),Vector3(.28,.155,1.16),wood)
		block(house,Vector3(side*1.14,1.58,4.31),Vector3(.146,2.9,.146),wood)
		block(house,Vector3(side*.75,2.91,3.98),Vector3(1.73,.19,2.22),bark,-side*.32)
		block(house,Vector3(side*.75,3.065,3.98),Vector3(1.75,.155,2.28),snow,-side*.32)
	for j in 3: block(house,Vector3(0,.27-j*.128,4.06+j*.41),Vector3(2.61,.19,1.64),wood)
	for x in [-4.56,4.56]:
		for i in 8:
			var z = 2.8-i*1.4
			block(house,Vector3(x,.66,z),Vector3(.16,1.65,.16),wood)
			block(house,Vector3(x,1.515,z),Vector3(.19,.084,.19),snow)
			if i:
				for dy in [.66,1.18]:
					block(house,Vector3(x,dy,z+.70),Vector3(.095,.135,1.42),wood)
					block(house,Vector3(x,dy+.09,z+.70),Vector3(.129,.057,1.42),snow)


# Near trees get a tapered trunk, individual limbs and rounded loads of snow.
func branch(st,start,end,radius,tint,bulge):
	var direction = (end-start).normalized()
	var across = direction.cross(Vector3.UP)
	if across.length_squared()<.001: across = Vector3.RIGHT
	across = across.normalized()
	var up = across.cross(direction).normalized()
	var points = []
	var normals = []
	for j in 5:
		var t = j*.25
		var thick = lerpf(1.0,.07,t) if not bulge else [.15,.88,1.0,.83,.07][j]
		var mid = start.lerp(end,t)+up*radius*sin(t*PI)*.82
		for i in 7:
			var a = TAU*i/7.0
			var n = across*cos(a)+up*sin(a)
			var variation = 1.0+.21*sin(i*8.3+j*5.13+start.y*19.0) if bulge else 1.0
			points.append(mid+(across*cos(a)+up*sin(a)*(.84 if bulge else 1.0))*radius*thick*variation)
			normals.append((n+direction*(t-.5)*.8).normalized())
	for j in 4:
		for i in 7:
			for k in [0,1,2,2,1,3]:
				var id = (j+(k>>1))*7+(i+k%2)%7
				st.set_normal(normals[id])
				st.set_color(tint)
				st.add_vertex(points[id])

func timber(seed_value):
	var rng = RandomNumberGenerator.new()
	rng.seed = seed_value
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	branch(st,Vector3.DOWN*.75,Vector3.UP*13.9,.215,Color("3d302a"),false)
	for j in 62:
		var a = j*2.39996+rng.randf_range(-.27,.27)
		var axis = Vector3(cos(a),0,sin(a))
		var across = axis.cross(Vector3.UP)
		var h = .95+j*.196
		var reach = (1-h/15.75)*rng.randf_range(2.15,3.04)
		var root = Vector3.UP*h
		var tip = root+axis*reach-Vector3.UP*reach*rng.randf_range(.27,.53)
		branch(st,root,tip,.05,Color("28241e"),false)
		for side in [-1,1]:
			var p = root.lerp(tip,rng.randf_range(.34,.61))
			var q = tip+across*side*reach*rng.randf_range(.04,.18)+Vector3.DOWN*rng.randf_range(.1,.45)
			var w = .038+.046*reach
			branch(st,p,q,w,Color("131d24"),true)
			var tint = Color("9da9b7")*rng.randf_range(.42,.74)
			tint.a = 1
			branch(st,p+Vector3.UP*w*.83,q+Vector3.UP*w*.46,w*1.03,tint,true)
			var fork = p.lerp(q,rng.randf_range(.35,.76))
			var drop = fork+across*side*w*1.3+Vector3.DOWN*w*1.86+axis*w*.76
			branch(st,fork+Vector3.UP*w*.86,drop,w*.73,tint,true)
	st.index()
	var mat = StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = .88
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	st.set_material(mat)
	return st.commit()

# Three silhouettes for low vegetation and exposed saplings. Each is built once.
func thicket(kind):
	var rng = RandomNumberGenerator.new()
	rng.seed = 932+kind
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var twig = Color("392e29")
	var frost = Color("c2cdda")
	var tree = kind==2
	for j in (2 if tree else 9):
		var a = j*2.4+rng.randf_range(-.4,.4)
		var axis = Vector3(cos(a),0,sin(a))
		var across = axis.cross(Vector3.UP)
		var y = rng.randf_range(4.6,7.8) if tree else rng.randf_range(.43,1.3)*(kind+.8)
		var foot = Vector3.DOWN*.35+axis*.14
		var crown = axis*rng.randf_range(.35,1.02)+Vector3.UP*y
		var pale = Color("a99f91") if tree else twig
		var elbow = foot.lerp(crown,.47)+across*rng.randf_range(-.17,.23)
		var radius = .084 if tree else .018
		branch(st,foot,elbow.lerp(crown,.17),radius,pale,false)
		branch(st,elbow,crown,radius*.61,pale,false)
		for n in (16 if tree else 4):
			var t = rng.randf_range(.24,.98)
			var p = foot.lerp(elbow,t*2.) if t<.5 else elbow.lerp(crown,t*2.-1.)
			var spread = axis.rotated(Vector3.UP,n*2.4)
			var length = (1.-.7*t)*rng.randf_range(.45,1.0)*(2.1 if tree else .63)
			var tip = p+spread*length+Vector3.UP*length*rng.randf_range(.14,1.1)
			branch(st,p,tip,radius*.36,twig,false)
			if rng.randf()>.24:
				branch(st,p+Vector3.UP*radius*.4,tip+Vector3.UP*.014,.016 if tree else .027,frost,true)
			for k in [-1,1]:
				var bud = tip+spread.rotated(Vector3.UP,.76*k)*length*.33+Vector3.UP*length*rng.randf_range(-.4,.47)
				branch(st,p.lerp(tip,.63),bud,.009,twig,false)
	st.index()
	var mat = StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = .89
	st.set_material(mat)
	return st.commit()

func verge(node,start):
	var rng = RandomNumberGenerator.new()
	rng.seed = posmod(start,32000)+615
	for kind in 3:
		var transforms = []
		for j in [17,9,6][kind]:
			var s = start+rng.randf_range(0.,64.)
			var side = -1. if j%2==0 else 1.
			if side>0. and absf(fposmod(s+400.,800.)-438.)<14.: continue
			var x = side*rng.randf_range(4.34+kind*.52,6.52+kind*1.1)
			var p = at(s)+right(s)*x+Vector3.UP*(height(s,x)-.11)
			var size = rng.randf_range(.52,1.24)
			var basis = Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3(size,rng.randf_range(.58,1.22)*size,size))
			transforms.append(Transform3D(basis,p))
		if transforms.is_empty(): continue
		var batch = MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.mesh = brush[kind]
		batch.instance_count = transforms.size()
		for j in transforms.size(): batch.set_instance_transform(j,transforms[j])
		var patch = MultiMeshInstance3D.new()
		patch.layers = 8
		patch.multimesh = batch
		update_boughs(patch)
		node.add_child(patch)

func height(s,x):
	var r = absf(x)
	var k = sin(s*TAU/32)+.5*sin(s*TAU/9.14285714+x*.75)
	var powder = .06*sin(x*2.3+s*.63)+.037*cos(x*3.1-s*1.57)+.019*sin(4*x-2.7*s)
	var bank = smoothstep(3.25,4.89,r+.21*k+.08*sin(.81*s+signf(x)))
	var rise = .48+.13*k+.16*cos(s*.33+signf(x))+.18*sin(s*.87-x*.5)
	var lip = .27*exp(-pow((r-4.58-.22*k)*1.75,2))*(1.+.27*sin(s*.87+x)+.18*cos(s*3.1))
	var side = rise+lip+powder*1.5+maxf(r-8,0)*(.23+.34*sin(s*TAU/800)*signf(x))
	if x>0 and r<26:
		side = lerpf(.16+powder*.2,side,smoothstep(8,15,absf(fposmod(s+400,800)-438)))
	var rut = r-.9-.025*sin(s*TAU/8)*signf(x)
	var track = -.064*exp(-pow(rut*5.2,2))+.026*exp(-pow((absf(rut)-.29)*9,2))
	var drift = .045*exp(-x*x*3)+.017*sin(s*.62+x*2.4)+powder*.13
	return lerpf(track+drift+smoothstep(2.4,4.0,r)*.11,side,bank)

# Only pure geometry math runs off-thread. The main thread owns resources/nodes.
var worker = Thread.new()
var baking = -1000000
var ready_data = {}

func _process(_delta):
	if highway: return
	if worker.is_started():
		if worker.is_alive(): return
		ready_data[baking] = worker.wait_to_finish()
	for k in ready_data.keys():
		if k<last-3 or k>last+6: ready_data.erase(k)
	for upcoming in [last+6,last-3]:
		if not ready_data.has(upcoming):
			baking = upcoming
			worker.start(bake.bind(upcoming*STEP))
			return

func _exit_tree():
	if worker.is_started(): worker.wait_to_finish()

func bake(start):
	var widths = [-65.,-26.,-16.,-11.,-8.,-6.8,-6.,-5.5,-5.15,-4.85,-4.55,-4.25]
	var edge = widths.size()
	for n in 41: widths.append((n-20)*.2)
	for n in edge: widths.append(-widths[edge-1-n])
	var cols = widths.size()
	var verts = PackedVector3Array()
	var uvs = PackedVector2Array()
	var normals = PackedVector3Array()
	var tangents = PackedFloat32Array()
	var indices = [PackedInt32Array(),PackedInt32Array()]
	for row in 129:
		var s = start+row*.5
		var center = at(s)
		var lateral = right(s)
		for col in cols:
			var x = widths[col]
			verts.append(center+lateral*x+Vector3.UP*height(s,x))
			uvs.append(Vector2(x/8.0+.5,row/16.0))
			if row and col:
				var p = row*cols+col
				var layer = 0 if col>edge and col<=edge+40 else 1
				indices[layer].append_array(PackedInt32Array([p-cols-1,p-1,p-cols,p-1,p,p-cols]))
	for row in 129:
		for col in cols:
			var p = row*cols+col
			var x_axis = (verts[p+int(col<cols-1)]-verts[p-int(col>0)]).normalized()
			var along = verts[p+cols*int(row<128)]-verts[p-cols*int(row>0)]
			var up = x_axis.cross(along).normalized()
			normals.append(up if up.y>0 else -up)
			tangents.append_array(PackedFloat32Array([x_axis.x,x_axis.y,x_axis.z,-1.0]))
	var data = []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = verts
	data[Mesh.ARRAY_NORMAL] = normals
	data[Mesh.ARRAY_TANGENT] = tangents
	data[Mesh.ARRAY_TEX_UV] = uvs
	return [data,indices]

func terrain(node,start):
	var key = floori(start/float(STEP))
	var prepared = ready_data[key] if ready_data.has(key) else bake(start)
	ready_data.erase(key)
	var data = prepared[0]
	var indices = prepared[1]
	var mesh = ArrayMesh.new()
	for layer in 2:
		data[Mesh.ARRAY_INDEX] = indices[layer]
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
		mesh.surface_set_material(layer,ground if layer==0 else snowbank)
	var surface = MeshInstance3D.new()
	surface.mesh = mesh
	surface.layers = 4
	node.add_child(surface)
	# Reflectors alternate across bends, aligned with the road normal.
	if absf(bend(start+32))>.008:
		for n in [8,40]:
			var p = start+n
			var side = -signf(bend(p))
			var pos = at(p)+right(p)*side*4.25
			block(node,pos+Vector3.UP*.43,Vector3(.095,1.19,.095),wood)
			block(node,pos+Vector3.UP*.89,Vector3(.102,.12,.102),reflector)
			block(node,pos+Vector3.UP*1.04,Vector3(.125,.055,.125),snow)

func set_detail(value):
	detail = value
	for node in chunks.values():
		for obj in node.get_children():
			if obj is MultiMeshInstance3D and obj.layers==8: update_boughs(obj)

func update_boughs(obj):
	obj.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if detail==2 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	obj.visibility_range_end = [25.,39.,62.][detail]
	obj.visibility_range_end_margin = 5.

func drift(node,start):
	# Span the road in staggered patches without changing the foliage RNG.
	for i in 3:
		var s = start+10.+i*21.
		var v = FogVolume.new()
		v.size = Vector3(29.,2.8+1.1*cos(s*.24),36.)
		v.material = mist
		node.add_child(v)
		v.position = at(s)+right(s)*sin(s*.13)*5.5+Vector3.UP*.56
		v.look_at(v.position+forward(s))

func build(index:int):
	var node = Node3D.new()
	add_child(node)
	chunks[index] = node
	if highway:
		freeway.build(self,node,posmod(index,960))
		return
	var start = index*STEP
	var rng = RandomNumberGenerator.new()
	rng.seed = posmod(index,500)+331
	terrain(node,start)
	drift(node,start)
	verge(node,start)
	for type in 6:
		var batch = MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.mesh = firs[type]
		var transforms = []
		var near = [[],[],[],[]]
		for i in [31,31,31,15,28,14][type]:
			var s = start+rng.randf()*64
			var side = 1 if i%2 else -1
			var x = (6.0+pow(rng.randf(),1.55)*24)*side
			if type>=3:
				x = (7.2+rng.randf()*23)*side
				if type==3 and i%3==0: x = side*rng.randf_range(5.35,7.0)
				if type==4 and i%2: x = side*rng.randf_range(4.95,6.45)
			if side>0 and abs(fposmod(s+400,800)-438)<16: continue
			if side>0 and fposmod(s,800)<37 and x<15 and not (type==4 and i%2): continue
			if side<0 and sin(s*TAU/1600)<-0.52: continue
			var h = height(s,x)
			var scale_y = rng.randf_range(.68,1.45)*(.99+.11*sin(s*.21+x))
			if type==4 and i%2: scale_y = rng.randf_range(.077,.262)
			if type==3 and i%3==0: scale_y *= .71
			var radius = scale_y*rng.randf_range(.79,1.14)
			var basis = Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3(radius,scale_y,radius))
			basis = basis.rotated(Vector3.RIGHT,rng.randf_range(-.073,.073))
			var tree_pose = Transform3D(basis,at(s)+right(s)*x+Vector3.UP*(h-.33))
			transforms.append(tree_pose)
			if type<3 and absf(x)<9.8: near[floori((s-start)/16.0)%4].append(tree_pose)
		batch.instance_count = transforms.size()
		for i in transforms.size(): batch.set_instance_transform(i,transforms[i])
		var group = MultiMeshInstance3D.new()
		group.multimesh = batch
		node.add_child(group)
		for cluster in near:
			if cluster.is_empty(): continue
			var detailed = MultiMesh.new()
			detailed.transform_format = MultiMesh.TRANSFORM_3D
			detailed.mesh = limbs[type]
			detailed.instance_count = cluster.size()
			for i in cluster.size(): detailed.set_instance_transform(i,cluster[i])
			var branches = MultiMeshInstance3D.new()
			branches.multimesh = detailed
			branches.layers = 8
			update_boughs(branches)
			node.add_child(branches)
	var offset = posmod(38-start,800)
	if offset<64: chalet(node,start+offset)

func stream(s):
	var center = floori(s/STEP)
	if last==center: return
	last = center
	for i in chunks.keys():
		if i<center-2 or i>center+5:
			chunks[i].queue_free()
			chunks.erase(i)
	for i in range(center-2,center+6):
		if not chunks.has(i): build(i)
