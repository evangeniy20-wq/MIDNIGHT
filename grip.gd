extends RefCounted

# A continuous grip surface, in millimetres. X points outwards from the rim,
# Y follows its circumference, Z points back towards the driver's shoulder.
const PITCH = 2.
const ORIGIN = Vector3(-48.25,-108.16,-54.23)
const X = 66
const Y = 90
const Z = 100
const XY = X*Y
const OFF = [0,1,X,X+1,XY,XY+1,XY+X,XY+X+1]
const DELTA = [1,X,XY]
var field = PackedFloat32Array()

# Tapered segments with a smooth union at each joint.
func link(a:Vector3,b:Vector3,r:float,end:float,k:float):
	var ab = b-a
	var inv = 1./maxf(.001,ab.length_squared())
	var bound = Vector3.ONE*(maxf(r,end)+k+4.)
	var lo = Vector3i(((a.min(b)-bound-ORIGIN)/PITCH).floor().max(Vector3.ZERO))
	var hi = Vector3i(((a.max(b)+bound-ORIGIN)/PITCH).ceil().min(Vector3(X,Y,Z)))
	for z in range(lo.z,hi.z):
		for y in range(lo.y,hi.y):
			var q = ORIGIN+Vector3(lo.x,y,z)*PITCH-a
			var idx = lo.x+y*X+z*XY
			for x in range(lo.x,hi.x):
				var t = clampf(q.dot(ab)*inv,0.,1.)
				var dist = (q-ab*t).length()-lerpf(r,end,t)
				var h = maxf(k-absf(field[idx]-dist),0.)
				field[idx] = minf(field[idx],dist)-h*h*.25/k
				q.x += PITCH
				idx += 1

func sculpt():
	field.resize(XY*Z)
	field.fill(100.)
	# Wrist, heel of the palm, then the four metacarpals.
	link(Vector3(29,-55,111),Vector3(26,-29,68),29.,27.,6.)
	link(Vector3(20,-41,90),Vector3(18,-12,56),24.,21.,12.)
	link(Vector3(34,-57,94),Vector3(34,-38,43),23.,20.,10.)
	for i in 4:
		var y = [32.,10.,-11.,-34.][i]
		var knuckle = Vector3([34,39,39,34][i],y,[17,14,16,23][i])
		var base = Vector3(30.+i*2.,y*.78-18.,54.+i*2.)
		var r = [10.5,10.9,10.,8.9][i]
		link(base,knuckle,18.3-i*.5,r+2.7,9.)
		var joint = Vector3([31,32,31,30][i],y+1.,[-14,-17,-15,-9][i])
		var pad = Vector3([9,6,8,13][i],y+.5,[-29,-31,-29,-27][i])
		var tip = Vector3([-10,-13,-10,-4][i],y-1.,[-22,-20,-22,-23][i])
		link(knuckle,joint,r+.7,r,3.8)
		link(joint,pad,r,r*.91,2.1)
		link(pad,tip,r*.92,r*.82,1.9)
	# Opposing thumb lies along the inner face of the rim.
	link(Vector3(11,-12,56),Vector3(2,7,39),21.,15.,7.)
	link(Vector3(2,7,39),Vector3(-16,22,29),15.,12.6,4.)
	link(Vector3(-16,22,29),Vector3(-25,40,16),12.5,10.9,3.)
	link(Vector3(-25,40,16),Vector3(-26,45,9),10.7,9.3,1.8)

# Surface nets share one vertex per intersected cell. The same geometry
# serves both hands. The left mesh reverses winding after reflection.
func build():
	sculpt()
	var ids = PackedInt32Array()
	ids.resize(field.size())
	ids.fill(-1)
	var points = PackedVector3Array()
	var normals = PackedVector3Array()
	var faces = PackedInt32Array()
	var f = PackedFloat32Array()
	f.resize(8)
	for z in Z-1:
		for y in Y-1:
			var index = y*X+z*XY
			for x in X-1:
				var p = index+x
				if absf(field[p])>4.: continue
				var mask = 0
				for j in 8:
					f[j] = field[p+OFF[j]]
					if f[j]<0: mask |= 1<<j
				if mask==0 or mask==255: continue
				var center = Vector3.ZERO
				var edges = 0
				var grad = Vector3.ZERO
				for axis in 3:
					var bit = 1<<axis
					for j in 8:
						if j&bit: continue
						var slope = f[j+bit]-f[j]
						grad[axis] += slope
						if (f[j]<0)==(f[j+bit]<0): continue
						var hit = Vector3(j&1,(j>>1)&1,(j>>2)&1)
						hit[axis] = -f[j]/slope
						center += hit
						edges += 1
				var id = points.size()
				ids[p] = id
				points.append((ORIGIN+(Vector3(x,y,z)+center/edges)*PITCH)*.001)
				normals.append(grad.normalized())
				for axis in 3:
					if (f[0]<0)==(f[1<<axis]<0): continue
					var a = DELTA[(axis+1)%3]
					var b = DELTA[(axis+2)%3]
					var u = ids[p-a]
					var v = ids[p-b]
					var w = ids[p-a-b]
					if f[0]<0: faces.append_array(PackedInt32Array([id,v,w,id,w,u]))
					else: faces.append_array(PackedInt32Array([id,u,w,id,w,v]))
	field.clear()
	var left = points.duplicate()
	var ln = normals.duplicate()
	for j in points.size():
		left[j].x *= -1.
		ln[j].x *= -1.
	var indices = faces.duplicate()
	indices.reverse()
	return [assemble(left,ln,indices),assemble(points,normals,faces)]

func assemble(points,normals,faces):
	var data = []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = points
	data[Mesh.ARRAY_NORMAL] = normals
	data[Mesh.ARRAY_INDEX] = faces
	var mesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	return mesh

# Sleeve running from wrist to elbow. The cuff and folds have real relief.
func sleeve(upper=false):
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings = [[-.068,.038],[-.05,.043],[.024,.043],[.032,.048],[.042,.05],[.059,.047],[.071,.055]]
	if upper:
		rings = [[-.18,.002],[-.155,.034],[-.11,.055],[-.06,.067],[.021,.069],[.05,.068],[.073,.067]]
	for i in 52:
		var t = i/51.
		rings.append([.082+.995*t,(.069+.012*t if upper else .056+.013*t)])
	for i in rings.size():
		var t = rings[i][0]
		for j in 49:
			var angle = TAU*j/48.
			var ridge = sin(t*63.+1.53*sin(angle*2.+t*9.))
			var fold = ridge*.0042+sin(t*102.+2.5*cos(angle+t*6.))*.0021
			var r = rings[i][1]+(fold if i>5 else .00065*cos(22.*angle))
			st.set_uv(Vector2(j/48.,t+.5 if upper else t))
			st.add_vertex(Vector3(cos(angle)*r,sin(angle)*r*.94,t))
			if i>0 and j>0:
				var k = i*49+j
				for n in [k-50,k-1,k-49,k-49,k-1,k]: st.add_index(n)
	st.generate_normals()
	st.generate_tangents()
	return st.commit()
