extends Node3D
const LENGTH = 32000.0
const STEP = 64
var path := PackedVector3Array()
var chunks := {}
var firs := []
var snow := StandardMaterial3D.new()
var bark := StandardMaterial3D.new()
var glow := StandardMaterial3D.new()
var wood := StandardMaterial3D.new()
var ground := StandardMaterial3D.new()
var last := -999

func _init():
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
	for i in 3:
		firs.append(tree(172+i))
	var noise = FastNoiseLite.new()
	noise.frequency = 0.045
	var img = Image.create(512,512,false,Image.FORMAT_RGB8)
	var bumps = Image.create(512,512,false,Image.FORMAT_RF)
	for y in 512:
		for x in 512:
			var u = abs(x/512.0*8-4+0.03*sin(y*TAU/512))
			var track = exp(-pow((u-0.88)*5,2))
			var c = 0.79+noise.get_noise_2d(x,y)*0.12+noise.get_noise_2d(x*9,y*9)*0.085-track*(0.14+0.035*sin(y*0.9))
			var rough = noise.get_noise_2d(x*4,y*4)*0.18 + noise.get_noise_2d(x*16,y*16)*0.13
			var tread = 0.05*sin(y*1.4+abs(x%16-8)*0.45)*track
			img.set_pixel(x,y,Color(c,c*1.03,c*1.065))
			bumps.set_pixel(x,y,Color(0.55 + rough*(1-track*.45) - track*.3 + tread,0,0))
	bumps.bump_map_to_normal_map(2.6)
	bumps.generate_mipmaps()
	ground.normal_enabled = true
	ground.normal_texture = ImageTexture.create_from_image(bumps)
	ground.normal_scale = 0.74
	ground.roughness = 0.76
	snow.normal_enabled = true
	snow.normal_texture = ground.normal_texture
	snow.normal_scale = 0.38
	snow.roughness = 0.88
	img.generate_mipmaps()
	ground.albedo_texture = ImageTexture.create_from_image(img)
	ground.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	ground.cull_mode = BaseMaterial3D.CULL_DISABLED
	snow.cull_mode = BaseMaterial3D.CULL_DISABLED

func at(s:float) -> Vector3:
	var i = floori(s)
	return path[posmod(i,32000)].lerp(path[posmod(i+1,32000)],s-i)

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
	lamp.light_energy = 3

func build(index:int):
	var node = Node3D.new()
	add_child(node)
	chunks[index] = node
	var start = index*STEP
	var rng = RandomNumberGenerator.new()
	rng.seed = posmod(index,500)+331
	var rows = []
	var widths = [-65,-26,-12,-9,-7,-5.7,-4.9,-4.4,-4,-3.6,-2.8,-1.3,-1.08,-0.9,-0.7,-0.53,0,0.53,0.7,0.9,1.08,1.3,2.8,3.6,4,4.4,4.9,5.7,7,9,12,26,65]
	for i in 33:
		var s = start+i*2
		var row = []
		for x in widths:
			var h = 0.0
			if abs(x)>4:
				h = 0.45+0.17*sin(s*0.42+x)+0.08*sin(x*2.3+s*0.63)+maxf(abs(x)-8,0)*(.23+.34*sin(s*TAU/800)*sign(x))
				if x>0 and abs(fposmod(s+400,800)-438)<14 and x<26: h = 0.16
			else:
				h = -0.047*exp(-pow((abs(x)-0.9)*4,2))+0.011*sin(s*0.98+x*4)+max(0.0,abs(x)-3.4)*0.26
			row.append(at(s)+right(s)*x+Vector3.UP*h)
		rows.append(row)
	for road in [true,false]:
		var st = SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_material(ground if road else snow)
		for i in 32:
			for j in widths.size()-1:
				if road != (j>=8 and j<24): continue
				for corner in [0,2,1,2,3,1]:
					var col = j+(corner%2)
					var row = i+(corner>>1)
					st.set_uv(Vector2(widths[col]/8.0+0.5,row/4.0))
					var x_axis = (rows[row][mini(col+1,widths.size()-1)]-rows[row][maxi(col-1,0)]).normalized()
					var along = (rows[mini(row+1,32)][col]-rows[maxi(row-1,0)][col]).normalized()
					var up = x_axis.cross(along).normalized()
					if up.y<0: up = -up
					st.set_normal(up)
					st.set_tangent(Plane(x_axis,-1))
					st.add_vertex(rows[row][col])
		var mesh = MeshInstance3D.new()
		mesh.mesh = st.commit()
		mesh.layers = 4
		node.add_child(mesh)
	for type in 3:
		var batch = MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.mesh = firs[type]
		var transforms = []
		for i in 38:
			var s = start+rng.randf()*64
			var side = 1 if i%2 else -1
			var x = (6.0+pow(rng.randf(),1.55)*24)*side
			if side>0 and abs(fposmod(s+400,800)-438)<16: continue
			if side>0 and fposmod(s,800)<37 and x<15: continue
			if side<0 and sin(s*TAU/1600)<-0.52: continue
			var h = maxf(abs(x)-8,0)*(.23+.34*sin(s*TAU/800)*side)
			var basis = Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*rng.randf_range(0.63,1.48))
			transforms.append(Transform3D(basis,at(s)+right(s)*x+Vector3.UP*(h-0.17)))
		batch.instance_count = transforms.size()
		for i in transforms.size(): batch.set_instance_transform(i,transforms[i])
		var group = MultiMeshInstance3D.new()
		group.multimesh = batch
		node.add_child(group)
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
