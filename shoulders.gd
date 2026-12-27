extends RefCounted

# Small roadside clusters have a private random sequence, independent of traffic
# and the mature forest. Each mesh is built once, then reused on both routes.
const Instances = preload("res://instances.gd")
const DENSITY = [.26,.59,1.]
const DISTANCE = [38.,66.,92.]
var level = 2
var boulder = make_rock()
var reeds = make_grass()

func mesh_from(st):
	var mat = StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = .86
	st.set_material(mat)
	st.index()
	st.generate_normals()
	return st.commit()

func make_rock():
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings = []
	for row in 7:
		var points = []
		for i in 12:
			var a = TAU*i/12.
			var r = [.62,.94,1.,.91,.73,.43,0.][row]*(1.+.093*cos(3.*a)+.056*sin(5.*a+row*.43))
			var y = [-.52,-.17,.09,.24,.39,.48,.51][row]
			points.append(Vector3(cos(a)*r,y+.12*r*sin(a+.7),sin(a)*r*.77))
		rings.append(points)
	for j in 6:
		for i in 12:
			for k in ([0,1,2] if j==5 else [0,1,2,2,1,3]):
				var row = j+(k>>1)
				var p = rings[row][(i+k%2)%12]
				var stone = Color("41454c").lerp(Color("757576"),.44+.34*cos(i*4.3))
				st.set_color(stone.lerp(Color("d4e2f1"),smoothstep(.07,.28,p.y+.058*sin(i*3.1))))
				st.add_vertex(p)
	return mesh_from(st)

func make_grass():
	var rng = RandomNumberGenerator.new()
	rng.seed = 612
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 17:
		var axis = Vector3.RIGHT.rotated(Vector3.UP,rng.randf()*TAU)
		var across = axis.cross(Vector3.UP)
		var base = axis*rng.randf_range(.02,.17)
		var h = rng.randf_range(.17,.58)
		var reach = rng.randf_range(.05,.29)
		for j in 3:
			for k in [0,2,1,1,2,3]:
				var u = (j+(k>>1))/3.
				var pos = base+axis*(reach*u*u)+Vector3.UP*(u*h-.04)
				var tint = Color("745e40").lerp(Color("c8af83"),u)
				if i%3==0: tint=tint.lerp(Color("d7e6f4"),smoothstep(.55,1.,u))
				st.set_color(tint)
				st.add_vertex(pos+across*(.009-.006*u)*(1 if k%2 else -1))
	return mesh_from(st)

func tune(obj):
	var mm = obj.multimesh
	mm.visible_instance_count = ceili(mm.instance_count*DENSITY[level])
	obj.visibility_range_end = DISTANCE[level]*obj.get_meta("reach")
	obj.visibility_range_end_margin = 4.
	obj.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if level==2 and obj.get_meta("reach")>=1. else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func update(value,chunks):
	level = value
	for node in chunks.values():
		for obj in node.get_children():
			if obj.has_meta("reach"): tune(obj)

func build(road,node,tile):
	var hwy = road.highway
	var zone = tile%96
	var start = tile*64
	if hwy and (road.freeway.tunnel(start) or zone in [2,29,65] or (zone>=42 and zone<51)): return
	var rng = RandomNumberGenerator.new()
	rng.seed = (183529 if hwy else 76123)+tile*1009
	var meshes = [boulder,reeds,road.firs[4]]
	for kind in 3:
		var poses = []
		for j in [8,17,7][kind]:
			var center = rng.randf_range(1.5,62.5)
			var side = -1. if j%2==0 else 1.
			var edge = [5.67,4.89,6.93][kind] if not hwy else [11.4,10.03,13.25][kind]
			var out = edge+rng.randf_range(.0,[2.8,1.96,4.6][kind])
			for i in rng.randi_range(2,5):
				var s = start+center+rng.randf_range(-1.43,1.43)
				if not hwy and side>0. and absf(fposmod(s+400.,800.)-438.)<16.: continue
				var x = out+rng.randf_range(-.49,.49)
				var size = rng.randf_range(.54,1.31)
				var width = [.54,1.,.18][kind]*size
				var height = width*rng.randf_range(.69,1.29)
				var y
				if hwy:
					# Interpolate the actual snow bank profile in highway.paving.
					var row = floorf(s/4.)*4.
					var crest = .57+.21*lerpf(sin(row*.29),sin((row+4.)*.29),(s-row)*.25)
					y = lerpf(.15,crest,(x-9.3)/2.5) if x<=11.8 else lerpf(crest,.35,(x-11.8)/12.2)
				else:
					y = road.height(s,side*x)
				var p = road.at(s)+road.right(s)*(x*side)+Vector3.UP*(y-[.055,.052,.17][kind])
				var basis = Basis(Vector3.UP,rng.randf()*TAU).scaled_local(Vector3(width,height,width))
				poses.append(Transform3D(basis,p))
		var group = Instances.group(node,meshes[kind],poses)
		if group:
			group.set_meta("reach",[1.,.66,1.52][kind])
			tune(group)
