extends RefCounted

const Finish = preload("res://finishes.gd")
const LENGTH = 61440
const PLACES = ["Северск", "Озёрный", "Высокий бор", "Новый мост", "Сосновка", "Заречье"]
var route = PackedVector3Array()
var haze = ShaderMaterial.new()
var asphalt = ShaderMaterial.new()
var city = ShaderMaterial.new()
var steel = Finish.roadside(1,"79828e")
var concrete = Finish.roadside(0,"656972")
var dark = Finish.roadside(4,"303641")
var white = material("e4f0ff",.3,.0,2.1)
var sodium = material("ffba69",.27,.0,5.6)
var red = material("ff391a",.3,.0,2.6)
var blue = Finish.roadside(2,"074377")
var cyan = material("39cccc",.25,.0,3.15)
var cafe = Finish.roadside(3,"ffac56")
const Instances = preload("res://instances.gd")
var scenery = Instances.new()

func material(hex,rough=.8,metal=.0,light=.0):
	var m = StandardMaterial3D.new()
	m.albedo_color = Color(hex)
	m.roughness = rough
	m.metallic = metal
	if light>0:
		m.emission_enabled = true
		m.emission = m.albedo_color
		m.emission_energy_multiplier = light
	return m

func prepare():
	if not route.is_empty(): return
	var curve = Curve3D.new()
	curve.bake_interval = 1.
	for i in 16385:
		var a = TAU*i/16384.
		var r = 8940.+455.*sin(6*a)+114.*sin(21*a)+28.*sin(47*a)
		curve.add_point(Vector3(r*cos(a),43.*sin(5*a)+16.*sin(12*a),r*sin(a)))
	var length = curve.get_baked_length()
	for i in LENGTH: route.append(curve.sample_baked(i*length/LENGTH)*LENGTH/length)
	asphalt.shader = preload("res://asphalt.gdshader")
	asphalt.set_shader_parameter("pattern",Finish.detail())
	Finish.PBR.bind_maps(asphalt,Finish.PBR.ASPHALT)
	city.shader = preload("res://city.gdshader")
	city.set_shader_parameter("pattern",Finish.detail())

func tunnel(s):
	var k = posmod(floori(s/64.),96)
	return (k>=17 and k<24) or (k>=73 and k<76)

func lit(s):
	var k = posmod(floori(s/64.),96)
	return k<34 or k>=61

func frame(road,s):
	return Transform3D(Basis.looking_at(road.forward(s),Vector3.UP),road.at(s))

# Collect road furniture of the same finish into one instanced draw per section.
func box(t,x,y,z,w,h,d,m):
	scenery.box(m,Transform3D(t.basis.scaled_local(Vector3(w,h,d)),t*Vector3(x,y,z)))

func lamp(node,t,p,color,energy,radius):
	var light = OmniLight3D.new()
	light.transform = t.translated_local(p)
	light.light_color = Color(color)
	light.light_energy = energy
	light.omni_range = radius
	light.omni_attenuation = .91
	light.light_size = .41
	light.light_specular = .36
	light.light_volumetric_fog_energy = .93
	light.light_cull_mask = 13
	light.distance_fade_enabled = true
	light.distance_fade_begin = 95
	light.distance_fade_length = 65
	node.add_child(light)

# Shielded street fixtures cast downward pools through the local haze.
func street_light(node,t,side):
	var pole = t.translated_local(Vector3(side*6.,9.34,0.))
	var light = SpotLight3D.new()
	light.transform = pole.rotated_local(Vector3.RIGHT,-PI*.5)
	light.light_color = Color("ffbf7f")
	light.light_energy = 5.2
	light.spot_range = 23.
	light.spot_angle = 43.
	light.spot_angle_attenuation = .73
	light.spot_attenuation = .82
	light.light_size = .41
	light.light_specular = .45
	light.light_volumetric_fog_energy = 3.55
	light.light_cull_mask = 13
	light.distance_fade_enabled = true
	light.distance_fade_begin = 95.
	light.distance_fade_length = 65.
	node.add_child(light)
	var column = FogVolume.new()
	column.material = haze
	column.size = Vector3(15.,11.,15.)
	column.transform = pole.translated_local(Vector3(0.,-4.65,0.))
	node.add_child(column)

func sign_text(node,t,p,caption,scale_factor):
	var label = Label3D.new()
	label.transform = t.translated_local(p)
	label.text = caption
	label.pixel_size = scale_factor
	label.font_size = 70
	label.outline_size = 0
	label.no_depth_test = false
	label.modulate = Color("e6f4ff")
	node.add_child(label)

func paving(road,node,start,bridge):
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_material(asphalt)
	st.set_color(Color.BLACK if tunnel(start) else Color.WHITE)
	for i in 32:
		for j in [0,2,1,1,2,3]:
			var s = start+2*(i+(j>>1))
			var x = 8.85 if j%2 else -8.85
			st.set_normal(road.right(s).cross(road.forward(s)))
			st.set_uv(Vector2(x,s%192 if s%192!=0 or j<2 else 192))
			st.add_vertex(road.at(s)+road.right(s)*x)
	st.generate_tangents()
	var surface = MeshInstance3D.new()
	surface.layers = 4
	surface.mesh = st.commit()
	node.add_child(surface)
	if bridge: return
	var verge = SurfaceTool.new()
	verge.begin(Mesh.PRIMITIVE_TRIANGLES)
	verge.set_material(road.snow)
	for side in [-1,1]:
		for i in 16:
			for col in 4:
				for j in [0,2,1,1,2,3]:
					var s = start+4*(i+(j>>1))
					var idx = col+j%2
					var x = [8.8,9.3,11.8,24.,150.][idx]*side
					var y = [-.07,.15,.57+.21*sin(s*.29),.35,-3.][idx]
					verge.set_normal(Vector3.UP)
					verge.set_uv(Vector2(x,s)/4.)
					verge.add_vertex(road.at(s)+road.right(s)*x+Vector3.UP*y)
	verge.generate_tangents()
	var banks = MeshInstance3D.new()
	banks.mesh = verge.commit()
	node.add_child(banks)

func service(node,t):
	# A roadside forecourt with a turquoise canopy, pump islands and a cafe.
	box(t,24,.75,0,26,.42,47,dark)
	box(t,20,6.,0,12,.65,27,concrete)
	box(t,20,6.21,0,12.12,.24,27.15,cyan)
	for z in [-9,0,9]:
		box(t,20,3.3,z,.5,4.9,.55,steel)
		box(t,19,1.85,z,1.,1.8,1.5,white)
		box(t,18.48,2.,z,.05,.79,1.3,blue)
		lamp(node,t,Vector3(17,5.25,z),"c3f6ff",2.,12)
	box(t,32,3.35,0,8,5.,34,dark)
	box(t,32,5.85,0,9,.31,35,white)
	for j in 11:
		box(t,27.93,3.,j*3-15,.18,2.4,2.64,cafe)
		box(t,27.8,3.54,j*3-15,.095,.074,2.74,dark)
		box(t,27.8,3.,j*3-15,.1,2.4,.091,dark)
	box(t,12.3,4.,24,.24,8,.35,steel)
	box(t,12.3,7.,24,4.,2.,.25,blue)
	sign_text(node,t,Vector3(12.3,7.,24.14),"АЗС   24",.012)
	lamp(node,t,Vector3(13,6.,25.),"8aecff",1.3,14.)

func flyover(node,t):
	t = t.rotated_local(Vector3.UP,.27)
	box(t,0,8.5,0,98,1.3,11,concrete)
	for side in [-1,1]:
		box(t,side*12,4,0,2.1,8.7,8.,concrete)
		box(t,0,9.6,side*5,98,.94,.33,steel)
		for j in 9: box(t,j*10-40,9.7,side*5.2,.26,.16,.12,red)
	lamp(node,t,Vector3(0,7.6,0),"ffc37b",2.,18)

func build(road,node,index):
	var start = index*64
	var zone = index%96
	var inside = tunnel(start)
	var bridge = zone>=42 and zone<51
	var urban = zone>=78 or zone<4 or bridge
	var rng = RandomNumberGenerator.new()
	rng.seed = 494+index
	paving(road,node,start,bridge)
	for j in 8:
		var t = frame(road,start+4+j*8)
		for side in [-1,1]:
			box(t,side*8.63,.69,0,.107,.323,8.04,steel)
			for height in [.60,.78]:
				box(t,side*8.565,height,0,.064,.071,8.045,steel)
			for z in [-3.,-1.,1.,3.]:
				box(t,side*8.563,.69,z,.031,.047,.046,dark)
				box(t,side*8.72,.38,z,.14,.86,.084,steel)
			box(t,side*8.63,.895,0,.16,.055,8.04,road.snow)
			box(t,side*8.65,.38,0,.13,.8,.19,steel)
			box(t,side*8.52,.68,0,.085,.12,.19,red if side>0 else white)
			if bridge:
				box(t,side*8.7,1.44,0,.08,.08,8.04,steel)
				box(t,side*8.7,1.,0,.092,.89,.12,steel)
			if inside:
				box(t,side*9.78,4.,0,1.54,8.4,8.14,concrete)
				box(t,side*8.98,1.74,0,.12,.3,8.1,blue)
				box(t,side*8.99,3.7,0,.085,6.6,.062,dark)
				box(t,side*8.94,4.87,0,.21,.115,8.1,steel)
				box(t,side*8.94,4.69,0,.21,.09,8.1,steel)
				box(t,side*8.93,2.03,0,.11,.08,8.1,white)
				if j==4:
					box(t,side*8.93,1.63,0,.18,2.89,1.61,dark)
					box(t,side*8.83,3.36,0,.21,.41,1.61,cyan)
				box(t,side*8.6,6.53,0,1.7,1.8,8.1,dark)
				box(t,side*5,6.85,0,.23,.09,7.7,sodium)
			elif j%4==0 and lit(start):
				box(t,side*9.33,5.,0,.155,10.,.155,steel)
				box(t,side*7.68,9.87,0,3.43,.12,.16,steel)
				box(t,side*6.05,9.72,0,1.2,.23,.49,dark)
				box(t,side*6.05,9.57,0,1.07,.08,.43,sodium)
				street_light(node,t,side)
		if inside:
			box(t,0,7.59,0,21.,1.29,8.13,dark)
			if j%2==0: lamp(node,t,Vector3(0,6.44,0),"ffc689",2.4,18.)
	if inside:
		if zone in [17,73,23,75]:
			var arch = frame(road,start+(3 if zone in [17,73] else 61))
			box(arch,0,12,0,52,10,5.4,concrete)
			for side in [-1,1]: box(arch,side*17.6,3,0,17,8,5.4,concrete)
		scenery.flush(node)
		return
	var mid = frame(road,start+32)
	if zone in [5,32,90]: flyover(node,mid)
	if zone in [2,29,65]: service(node,mid)
	if zone in [0,14,39,69,87]:
		for side in [-1,1]: box(mid,side*9.3,4.,0,.28,8.,.27,steel)
		box(mid,0,7.55,0,19,.35,.36,steel)
		box(mid,3.83,7.4,.32,9.,2.36,.15,white)
		box(mid,3.83,7.4,.42,8.89,2.25,.13,blue)
		sign_text(node,mid,Vector3(3.83,7.48,.5),"М-8     ↑    "+PLACES[(index/96+zone)%6],.013)
	if urban:
		for side in [-1,1]:
			for i in 5:
				var p = mid.translated_local(Vector3(side*rng.randf_range(70,174),0,rng.randf_range(-32,32)))
				var h = rng.randf_range(18,73)
				box(p,0,h*.5-6,0,19,h+12,17,city)
				box(p,0,h+.25,0,.31,.52,.31,red)
	if bridge:
		# Keep the underside out of the road reflection camera.
		var deck = mid.translated_local(Vector3(0,-1.,0)).scaled_local(Vector3(18,1.9,65))
		Instances.group(node,Instances.cube,[deck],concrete,4)
		box(mid,0,-10,0,294,.2,65,steel)
	elif not zone in [2,29,65]:
		for kind in 3:
			var poses = []
			for i in (4 if urban else 31):
				var p = frame(road,start+64*rng.randf()).translated_local(Vector3((1 if i%2 else -1)*rng.randf_range(13,43),.1,0))
				var factor = rng.randf_range(.4,1.37)
				p.basis = Basis(Vector3.UP,TAU*rng.randf()).scaled(Vector3.ONE*factor)
				poses.append(p)
			Instances.group(node,road.firs[kind+3],poses)
	scenery.flush(node)
