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
	glow.emission_enabled = true
	glow.emission = Color("ff9c40")
	glow.emission_energy_multiplier = 4
	for i in 3:
		firs.append(tree(172+i))
	var noise = FastNoiseLite.new()
	noise.frequency = 0.045
	var img = Image.create(512,512,false,Image.FORMAT_RGB8)
	for y in 512:
		for x in 512:
			var u = abs(x/512.0*8-4+0.03*sin(y*TAU/512))
			var track = exp(-pow((u-0.88)*5,2))
			var c = 0.79+noise.get_noise_2d(x,y)*0.12+noise.get_noise_2d(x*9,y*9)*0.085-track*(0.14+0.035*sin(y*0.9))
			img.set_pixel(x,y,Color(c,c*1.04,c*1.09))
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

func triangle(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,color:Color):
	var n = (b-a).cross(c-a).normalized()
	if n.y<0: n = -n
	st.set_normal(n)
	st.set_color(color)
	for point in [a,b,c]: st.add_vertex(point)

func tree(seed_value:int):
	var rng = RandomNumberGenerator.new()
	rng.seed = seed_value
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for level in 17:
		var y = 0.55+level*0.71
		var size = (1.0-level/18.0)*2.65
		for j in 10:
			var a = TAU*j/10+level*2.39
			var axis = Vector3(cos(a),0,sin(a))
			var side = axis.cross(Vector3.UP)*size*0.35
			var root = Vector3.UP*(y+1.18)
			var tip = axis*size*rng.randf_range(0.65,1.1)+Vector3.UP*(y+rng.randf_range(-0.45,0.28))
			var mid = root.lerp(tip,0.69)
			var ridge = mid+Vector3.UP*0.27
			var tint = Color("b3c9df")*rng.randf_range(0.58,1.0)
			for edge in [mid+side,mid-side]:
				triangle(st,root,ridge,edge,tint)
				triangle(st,ridge,edge,tip,tint)
				triangle(st,edge,tip,mid-Vector3.UP*0.42,Color("152527"))
	for j in 7:
		var a = TAU*j/7
		triangle(st,Vector3.UP*9,Vector3(cos(a),-1,sin(a))*0.23,Vector3(cos(a+0.9),-1,sin(a+0.9))*0.23,Color("231b17"))
	var mat = StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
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
	for side in [-1,1]:
		block(house,Vector3(side*1.96,3.98,0),Vector3(4.65,0.48,7),snow,-side*0.34)
		for j in [-1,1]:
			block(house,Vector3(side*2+j*0.38,1.78,3.04),Vector3(0.67,1.23,0.08),glow)
			block(house,Vector3(side*3.04,1.7,j*1.5),Vector3(1,1.2,1.1),glow)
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
	var widths = [-65,-26,-9,-5,-4,-1.2,-0.9,-0.6,0,0.6,0.9,1.2,4,5,9,26,65]
	for i in 33:
		var s = start+i*2
		var row = []
		for x in widths:
			var h = 0.0
			if abs(x)>4:
				h = 0.38+0.12*sin(s*0.42+x)+maxf(abs(x)-8,0)*(.23+.34*sin(s*TAU/800)*sign(x))
				if x>0 and abs(fposmod(s+400,800)-438)<14 and x<26: h = 0.16
			elif abs(x)==0.9: h = -0.035
			row.append(at(s)+right(s)*x+Vector3.UP*h)
		rows.append(row)
	for road in [true,false]:
		var st = SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_material(ground if road else snow)
		for i in 32:
			for j in widths.size()-1:
				if road != (j>=4 and j<12): continue
				for corner in [0,1,2,2,1,3]:
					var col = j+(corner%2)
					var row = i+(corner>>1)
					st.set_uv(Vector2(widths[col]/8.0+0.5,row/4.0))
					st.set_normal(Vector3.UP)
					st.add_vertex(rows[row][col])
		var mesh = MeshInstance3D.new()
		mesh.mesh = st.commit()
		node.add_child(mesh)
	for type in 3:
		var batch = MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.mesh = firs[type]
		var transforms = []
		for i in 38:
			var s = start+rng.randf()*64
			var side = 1 if i%2 else -1
			var x = (6.2+pow(rng.randf(),1.55)*24)*side
			if side>0 and abs(fposmod(s+400,800)-438)<16: continue
			if side<0 and sin(s*TAU/1600)<-0.52: continue
			var h = maxf(abs(x)-8,0)*(.23+.34*sin(s*TAU/800)*side)
			var basis = Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*rng.randf_range(0.63,1.48))
			transforms.append(Transform3D(basis,at(s)+right(s)*x+Vector3.UP*(h-0.35)))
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
