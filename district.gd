extends RefCounted
const Batch = preload("res://instances.gd")
var batches = Batch.new()
var road
var f
var bare
var red
var poles
var dark
var white
var snow
var amber
var sign
var signals = [[],[]]
var elapsed = 0.
var phase = -1

func setup(network):
	road = network
	f = road.freeway
	poles = f.steel
	white = f.white
	dark = f.dark
	red = f.red
	amber = f.sodium
	snow = road.snow
	sign = f.material("10407c",.55,0.,.31)
	bare = birch()
	for group in signals:
		for color in ["ff2920","ffb62b","26f6ac"]:
			group.append(f.material(color,.29,0.,1.))
	timing(0.)

func timing(dt):
	elapsed = fposmod(elapsed+dt,42.)
	var next = (2 if elapsed>=21. else 0)+int(fposmod(elapsed,21.)>18.)
	if next==phase:return
	phase = next
	for direction in 2:
		var lit = 0 if direction!=(phase>>1) else 2 if phase%2==0 else 1
		for j in 3:
			var lamp_mat = signals[direction][j]
			lamp_mat.albedo_color = lamp_mat.emission*(1. if lit==j else .025)
			lamp_mat.emission_energy_multiplier = 4. if lit==j else 0.

func v(p,h=0.):
	return Vector3(p.x,h,p.y)

func frame(point,along):
	return Transform3D(Basis.looking_at(v(along.normalized()),Vector3.UP),v(point))

func box(t,x,y,z,w,h,d,m):
	batches.box(m,Transform3D(t.basis.scaled_local(Vector3(w,h,d)),t*Vector3(x,y,z)))

func label(parent,t,p,caption,size,col=Color("f7f6ec")):
	var item = Label3D.new()
	item.transform = t.translated_local(p)
	item.text = caption
	item.pixel_size = size
	item.font_size = 72
	item.outline_size = 0
	item.modulate = col
	item.visibility_range_end = 210.
	parent.add_child(item)

func birch():
	var tree = SurfaceTool.new()
	tree.begin(Mesh.PRIMITIVE_TRIANGLES)
	var random = RandomNumberGenerator.new()
	random.seed = 1995
	for i in 28:
		var u = i/28.
		var a = Vector3(sin(u*4.)*.29,4.+u*9.,0.)
		var b = Vector3(cos(i*2.4),0.,sin(i*2.4))*(3.7-u*2.)+a+Vector3.UP*random.randf_range(1.3,2.7)
		var c = a.lerp(b,.55)-Vector3.UP*.49
		for branch in [[a,c,.087],[c,b,.049],[c,c+(b-c).rotated(Vector3.UP,1.3)*.74,.043],[c,c+(b-c).rotated(Vector3.UP,-1.2)*.7,.043]]:
			twig(tree,branch[0],branch[1],branch[2])
			for j in 3:
				var p = branch[0].lerp(branch[1],.32+j*.29)
				twig(tree,p,p+Vector3(random.randf_range(-.7,.7),.76,random.randf_range(-.7,.7)),.024)
	twig(tree,Vector3.ZERO,Vector3(0,6,0),.32)
	twig(tree,Vector3(0,6,0),Vector3(-.14,13.3,0),.21)
	tree.set_material(road.bark)
	return tree.commit()

func twig(st,a,b,r):
	var axis = (b-a).normalized()
	var n = axis.cross(Vector3.RIGHT).normalized()
	for i in 4:
		var p = n.rotated(axis,i*PI*.5)
		var q = n.rotated(axis,(i+1)*PI*.5)
		for point in [a+p*r,b+p*r*.41,a+q*r,a+q*r,b+p*r*.41,b+q*r*.41]:
			st.set_normal((p+q).normalized())
			st.set_uv(Vector2(point.x,point.y))
			st.add_vertex(point)

func vertex(st,p,normal,uv,meta):
	st.set_uv(uv)
	st.set_uv2(meta)
	st.set_normal(normal)
	st.add_vertex(p)

func architecture(st,b):
	var footprint = PackedVector2Array()
	for i in range(0,b[2].size(),2):
		footprint.append(Vector2(b[2][i],b[2][i+1])*.1)
	if Geometry2D.is_polygon_clockwise(footprint):footprint.reverse()
	var seed_value = fposmod(footprint[0].x*.37+footprint[0].y*.93,1.)
	var meta = Vector2(b[1],seed_value)
	var height = b[0]*3.12+.39
	var origin = footprint[0]
	var pitched = b[1]==4 and footprint.size()==4
	var ridge = (footprint[0]+footprint[1]+footprint[2]+footprint[3])*.25 if pitched else Vector2.ZERO
	for i in footprint.size():
		var a = footprint[i]
		var c = footprint[(i+1)%footprint.size()]
		var len_m = a.distance_to(c)
		if len_m<.05:continue
		var normal = v((c-a).orthogonal().normalized())
		var repeats = maxf(1.,round(len_m/(2.36 if b[1]==6 else 3.18)))
		var width = repeats*(2.36 if b[1]==6 else 3.18)
		for j in [0,1,2,2,1,3]:
			var up = height if j&2 else 0.
			vertex(st,v(c if j&1 else a,up),normal,Vector2(width if j&1 else 0.,up),meta)
		if pitched:
			var slant = (normal*2.+Vector3.UP*len_m*.5).normalized()
			for point in [v(a,height),v(c,height),v(ridge,height+2.35)]:
				vertex(st,point,slant,Vector2(point.x,point.z),Vector2(8,0))
		if len_m>11. and b[0]>2:
			var t = frame((a+c)*.5,-(c-a).orthogonal())
			box(t,0,height-.09,0,len_m,.24,.34,snow)
			if b[1] in [2.,3.] and len_m>21.:
				for bay in int(len_m/14.):
					var x = (bay+.5)*len_m/int(len_m/14.)-len_m*.5
					box(t,x,height*.51,.29,2.72,height*.89,.64,f.concrete)
					for level in range(1,int(b[0])):
						box(t,x,level*3.12+1.68,.64,2.58,1.75,.12,dark)
						box(t,x,level*3.12+.77,.67,2.82,.12,.17,snow)
						box(t,x,level*3.12+1.68,.73,.079,1.77,.08,poles)
	if not pitched:
		for j in Geometry2D.triangulate_polygon(footprint):
			vertex(st,v(footprint[j],height),Vector3.UP,footprint[j]-origin,Vector2(8,0))

func lamp(node,e):
	var t = frame(Vector2(e[0],e[1]),Vector2(e[2],e[3]))
	box(t,0,4.7,0,.155,9.4,.155,poles)
	box(t,0,.63,0,.32,1.26,.32,dark)
	box(t,-1.,9.37,0,2.12,.12,.12,poles)
	box(t,-2.,9.46,0,.98,.17,.41,dark)
	box(t,-2.,9.34,0,.9,.09,.38,white if e[4] else amber)
	box(t,-2.,9.58,0,.95,.094,.36,snow)
	var light = SpotLight3D.new()
	light.transform = t.translated_local(Vector3(-2,9.24,0)).rotated_local(Vector3.RIGHT,-PI*.5)
	light.light_color = Color("ffe1b3") if e[4] else Color("ffc084")
	light.light_energy = 5.2 if e[4] else 3.4
	light.spot_range = 23.
	light.spot_angle = 51.
	light.spot_attenuation = .91
	light.spot_angle_attenuation = .79
	light.light_volumetric_fog_energy = 1.94
	light.light_cull_mask = 13
	light.light_specular = .41
	light.distance_fade_enabled = true
	light.distance_fade_begin = 64.
	light.distance_fade_length = 49.
	node.add_child(light)

func crossing(node,e):
	var along = Vector2.from_angle(e[2])
	var t = frame(Vector2(e[0],e[1]),along)
	var w = e[3]
	for j in range(-floori(w-.4),floori(w-.4)+1):
		box(t,j,.022,0,.48,.024,3.54,f.concrete if j%2 else road.reflector)
	for side in ([1] if e[5] else [-1,1]):
		var a = t.rotated_local(Vector3.UP,PI if side<0 else 0.).translated_local(Vector3(w+.55,0,2.4))
		box(a,0,2.,0,.11,4.,.11,poles)
		box(a,0,3.58,0,1.02,1.02,.08,road.reflector)
		box(a,0,3.58,.052,.83,.83,.03,sign)
		label(node,a,Vector3(0,3.58,.092),"▲",.011)
		box(a,0.,3.66,.111,.072,.076,.023,dark)
		box(a,0.,3.55,.111,.064,.148,.023,dark)
		for hand in [-1,1]:
			var leg = a.translated_local(Vector3(.048*hand,3.44,.111)).rotated_local(Vector3.BACK,hand*.59)
			box(leg,0,0,0,.043,.182,.025,dark)
			box(a,.081*hand,3.55,.111,.123,.039,.025,dark)
		if e[4]:
			box(a,-.52,4.39,0,1.18,.09,.1,dark)
			box(a,-1.,4.39,0,.48,1.3,.27,dark)
			for j in 3:
				box(a,-1.,4.79-.4*j,.16,.28,.28,.07,signals[int(absf(along.y)<.69)][j])

func board(node,t,txt,width):
	for x in [-width*.39,width*.39]:box(t,x,1.75,0,.085,3.5,.085,poles)
	box(t,0,3.76,0,width,1.08,.12,white)
	box(t,0,3.76,.074,width-.105,.975,.052,sign)
	box(t,0,4.34,0,width+.05,.11,.21,snow)
	label(node,t,Vector3(0,3.755,.121),txt,.0078)

func landmark(node,key,trees):
	if key==Vector2i(3,2):
		var t = frame(Vector2(547.6,315.7),Vector2(1.,-.054))
		for j in range(-14,15):
			box(t,j*4.62,5.2,1.04,.74,10.4,.9,f.concrete)
			box(t,j*4.62,10.37,.52,4.68,.64,2.24,snow)
		box(t,0,.44,58.,124.,.15,112.,f.concrete)
		for side in [-1,1]:
			for i in 7:
				var a = t.translated_local(Vector3(side*32.,0,14.+i*14.))
				box(a,0,2.8,0,.11,5.6,.11,dark)
				box(a,0,5.64,0,.43,.48,.43,amber)
				if i%2==0:f.lamp(node,a,Vector3(0,5.,0),"ffd39e",2.3,14.)
				trees[1].append(a.translated_local(Vector3(side*7.,0,0)))
		box(t,0,11.46,1.,38.,2.52,1.3,dark)
		label(node,t,Vector3(0,11.48,1.74),"Д О М О Д Е Д О В О",.031)
		var tree = t.translated_local(Vector3(0,.37,95.))
		trees[1].append(tree.scaled_local(Vector3(1.65,1.57,1.65)))
		for j in 165:
			var r = 4.12*(1.-j/178.)
			box(tree,cos(.65*j)*r,1.34+.109*j,sin(.65*j)*r,.155,.16,.155,amber if j%4 else red)
		f.lamp(node,tree,Vector3(0,6.,2.),"ffbb72",3.,17.)
		board(node,frame(Vector2(425.8,357.),Vector2(-.056,-1.)),"↑  ЦЕНТР    •    ВОКЗАЛ  →",8.5)
	if key==Vector2i(-4,6):
		board(node,frame(Vector2(-477.,817.),Vector2(-.256,-1.)),"ул. КИРОВА    ↑",5.4)
	if key==Vector2i(3,-1):
		board(node,frame(Vector2(490.,-12.1),Vector2(1.,.254)),"СТАНЦИЯ    ↑",5.4)
	if key==Vector2i(8,17):
		var t = frame(Vector2(1087.,2234.),Vector2(.92,-.39))
		for x in [-8.,8.]:
			box(t,x,3.,0,1.6,6.,2.,f.concrete)
			box(t,x,6.17,0,1.95,.36,2.4,snow)
		box(t,0,5.62,0,16.,1.62,1.4,dark)
		box(t,0,6.5,0,16.,.2,1.7,snow)
		label(node,t,Vector3(0,5.62,.76),"П А Р К    Ё Л О Ч К И",.016)
		f.lamp(node,t,Vector3(0,5.,2.),"ffc267",3.3,16.)

func build(node,data,walls,key):
	var trees = [[],[],[],[]]
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for b in data.get("blocks",[]):architecture(st,b)
	if data.has("blocks"):
		st.set_material(walls)
		var obj = MeshInstance3D.new()
		obj.mesh = st.commit()
		node.add_child(obj)
	for e in data.get("trees",[]):
		var by_gate = Vector2(e[0]-1087.,e[1]-2234.).rotated(-1.167)
		if absf(by_gate.x)<13. and absf(by_gate.y)<22.: continue
		var base = Basis(Vector3.UP,e[0]).scaled(Vector3.ONE*e[3])
		trees[int(e[2])].append(Transform3D(base,Vector3(e[0],0.,e[1])))
	for e in data.get("posts",[]):lamp(node,e)
	for e in data.get("crossings",[]):crossing(node,e)
	for e in data.get("stops",[]):
		var t = frame(Vector2(e[0],e[1]),Vector2(e[0]-e[2],e[1]-e[3]))
		box(t,0,.6,0,e[4]*2.,.9,.45,f.concrete)
		for j in range(-int(e[4]),int(e[4])):box(t,j,.78,.26,.56,.27,.12,red)
	landmark(node,key,trees)
	for i in 4:
		var group = Batch.group(node,road.firs[i+3] if i<3 else bare,trees[i])
		if group:group.visibility_range_end = 245.
	batches.flush(node)
