extends Node3D
var h
var driver_seat = Node3D.new()
var seat_mesh
var side_views = []
var rear_lamp = OmniLight3D.new()
var cloth
var seam
var window
var rear_glass
var front_windows = []
var carpet

# Rounded leather upholstery with continuous normals along the piping.
func cushion_mesh():
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 20:
		for j in 40:
			for k in [0,2,1,2,3,1]:
				var u = (j+k%2)/40.0
				var v = (i+(k>>1))/20.0
				var a = TAU*u
				var b = PI*(v-.5)
				var p = Vector3(sin(a)*cos(b),sin(b),cos(a)*cos(b))
				p = p.sign()*Vector3(pow(absf(p.x),.34),pow(absf(p.y),.34),pow(absf(p.z),.34))
				var n = p*p*p*p*p
				st.set_normal(n.normalized())
				st.set_uv(Vector2(u,v))
				st.add_vertex(p*.5)
	return st.commit()

func pad(parent,p,size,material,angle=0.0):
	var mesh = h.place(parent,seat_mesh,p,material,Vector3(angle,0,0))
	mesh.scale = size
	return mesh

func seat(parent,x,rear=false):
	var base = Node3D.new()
	parent.add_child(base)
	base.position = Vector3(x,0,1.04 if rear else 0)
	var back = Node3D.new()
	base.add_child(back)
	back.position = Vector3(0,.60,.267)
	back.rotation_degrees.x = 11
	pad(base,Vector3(0,.538,0),Vector3(.58,.186,.61),h.leather,-6)
	pad(base,Vector3(0,.623,-.024),Vector3(.395,.062,.5),cloth,-6)
	pad(back,Vector3(0,.288,0),Vector3(.572,.747,.161),h.leather)
	pad(back,Vector3(0,.31,-.079),Vector3(.39,.562,.058),cloth)
	for i in 6:
		pad(back,Vector3(0,.10+i*.082,-.103),Vector3(.349,.081,.021),cloth)
	for side in [-1,1]:
		pad(back,Vector3(.218*side,.276,-.067),Vector3(.129,.62,.155),h.leather)
		pad(base,Vector3(.226*side,.612,0),Vector3(.108,.112,.566),h.leather,-5)
		h.rod(back,Vector3(.186*side,.04,-.144),Vector3(.186*side,.512,-.144),.002,seam)
		h.rod(back,Vector3(.096*side,.623,0),Vector3(.096*side,.76,0),.009,h.silver)
	pad(back,Vector3(0,.788,-.017),Vector3(.337,.199,.158),h.leather,-10)
	pad(back,Vector3(0,.79,-.063),Vector3(.303,.161,.094),cloth,-10)
	if not rear:
		h.box(base,Vector3(0,.386,0),Vector3(.46,.19,.53),h.rubber)
		h.box(base,Vector3(-sign(x)*.29,.573,.06),Vector3(.04,.137,.071),h.black)
		h.box(base,Vector3(-sign(x)*.29,.643,.06),Vector3(.036,.012,.055),h.paint("89221d",.6))

func build(cockpit):
	h = cockpit
	seat_mesh = cushion_mesh()
	cloth = h.Finish.surface("seat","48403b",Vector3(1.41,1.15,1.34),1.25,.47,.074)
	seam = h.paint("91847d",.74)
	carpet = h.Finish.surface("weave","202124",Vector3.ONE*2.4,1.21,.73,0.)
	window = h.paint("627792",.17)
	window.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	window.albedo_color = Color(.24,.31,.39,.075)
	window.cull_mode = BaseMaterial3D.CULL_DISABLED
	# Continuous footwell, firewall, parcel shelf, boot and headliner.
	h.box(self,Vector3(0,.231,.36),Vector3(1.81,.155,3.54),carpet)
	h.box(self,Vector3(0,.568,-1.174),Vector3(1.81,.745,.312),carpet,Vector3(-13,0,0))
	h.box(self,Vector3(0,.64,1.667),Vector3(1.81,.878,.382),carpet)
	h.box(self,Vector3(0,1.044,1.814),Vector3(1.812,.115,.651),h.rubber)
	h.box(self,Vector3(0,.674,2.104),Vector3(1.81,.78,.72),h.black)
	h.box(self,Vector3(0,1.679,.416),Vector3(1.715,.143,1.914),h.wool)
	rear_glass = window.duplicate()
	h.box(self,Vector3(0,1.355,1.65),Vector3(1.63,.012,.94),rear_glass,Vector3(36,0,0))
	for j in 10:
		h.box(self,Vector3(0,1.12+j*.049,1.94-j*.0675),Vector3(1.53,.0014,.0014),h.trim)
	h.box(self,Vector3(0,1.12,1.882),Vector3(.358,.053,.13),h.black)
	for side in [-1,1]:
		var x = side*.853
		h.box(self,Vector3(x,.66,1.064),Vector3(.174,.86,1.28),h.black)
		h.box(self,Vector3(x,.633,-.532),Vector3(.185,.845,1.52),h.black)
		h.box(self,Vector3(side*.832,1.031,1.05),Vector3(.171,.123,1.39),h.leather)
		h.box(self,Vector3(side*.802,1.367,.414),Vector3(.109,.721,.138),h.rubber,Vector3(0,0,side*7))
		h.box(self,Vector3(side*.808,1.355,1.474),Vector3(.155,.893,.42),h.wool,Vector3(-39,0,side*6))
		h.box(self,Vector3(side*.812,1.34,1.01),Vector3(.006,.633,1.216),window,Vector3(0,0,side*7))
		var pane = h.box(self,Vector3(side*.812,1.34,-.44),Vector3(.006,.633,1.69),window,Vector3(0,0,side*7))
		h.box(pane,Vector3(0,.315,0),Vector3(.006,.003,1.66),h.trim)
		front_windows.append(pane)
		h.box(self,Vector3(side*.774,1.596,.426),Vector3(.124,.114,1.965),h.wool)
		h.box(self,Vector3(side*.767,.906,1.026),Vector3(.04,.059,1.048),h.lacquer)
		for z in [-.201,.991]:
			pad(self,Vector3(side*.746,.726,z),Vector3(.145,.116,.71),cloth)
			h.rod(self,Vector3(side*.719,.745,z),Vector3(side*.744,.908,z-.16),.024,h.leather)
			pad(self,Vector3(side*.746,.91,z-.209),Vector3(.045,.059,.175),h.rubber)
			pad(self,Vector3(side*.722,.91,z-.209),Vector3(.017,.017,.127),h.silver)
			pad(self,Vector3(side*.716,.899,z-.167),Vector3(.01,.004,.03),h.trim)
			for i in 2:
				pad(self,Vector3(side*.709,.776,z+.025+i*.046),Vector3(.036,.023,.04),h.black)
				h.box(self,Vector3(side*.709,.788,z+.025+i*.046),Vector3(.012,.002,.001),h.orange)
			pad(self,Vector3(side*.716,1.533,z),Vector3(.04,.036,.21),h.trim)
		h.box(self,Vector3(side*.663,1.027,1.31),Vector3(.046,.93,.018),h.rubber,Vector3(14,0,0))
		h.box(self,Vector3(side*.39,.315,-.524),Vector3(.51,.012,.85),h.rubber)
		for i in 13:
			h.box(self,Vector3(side*.39,.322,-.83+i*.037),Vector3(.46,.006,.008),carpet)
		seat(self,.439*side,true)
	add_child(driver_seat)
	seat(driver_seat,-.36)
	seat(self,.385)
	pad(self,Vector3(0,.526,1.033),Vector3(1.576,.19,.614),h.leather)
	pad(self,Vector3(0,.916,1.384),Vector3(1.573,.728,.222),h.leather,11)
	pad(self,Vector3(0,.93,1.237),Vector3(.31,.595,.104),cloth,11)
	pad(self,Vector3(0,1.30,1.387),Vector3(.298,.146,.151),h.leather)
	h.box(self,Vector3(0,.424,-.197),Vector3(.278,.295,1.56),h.rubber)
	pad(self,Vector3(0,.647,.123),Vector3(.217,.175,.458),h.leather)
	h.box(self,Vector3(0,.606,-.477),Vector3(.259,.076,.555),h.lacquer,-Vector3(6,0,0))
	pad(self,Vector3(0,.661,-.392),Vector3(.156,.032,.226),h.silver)
	pad(self,Vector3(0,.675,-.392),Vector3(.142,.036,.213),h.black)
	h.rod(self,Vector3(0,.672,-.408),Vector3(0,.818,-.39),.015,h.silver)
	pad(self,Vector3(0,.818,-.39),Vector3(.07,.078,.099),h.grip)
	pad(self,Vector3(0,.851,-.39),Vector3(.046,.015,.077),h.lacquer)
	pad(self,Vector3(0,.698,-.409),Vector3(.122,.061,.163),h.leather)
	for j in 4:
		h.box(self,Vector3(-.064,.693,-.449+j*.031),Vector3(.008,.002,.004),h.orange if j==3 else h.trim)
	for x in [-.456,-.283]:
		h.box(self,Vector3(x,.492,-.888),Vector3(.09,.152,.04),h.rubber,Vector3(-24,0,0))
		for j in 5: h.box(self,Vector3(x,.443+j*.026,-.843-j*.011),Vector3(.082,.007,.008),h.trim)
	# A small amount of sky spill preserves shape in the dark.
	add_child(rear_lamp)
	rear_lamp.position = Vector3(0,1.56,.86)
	rear_lamp.light_cull_mask = 2
	rear_lamp.light_color = Color("a6c8ef")
	rear_lamp.omni_range = 1.94
	rear_lamp.light_energy = .038
	rear_lamp.light_volumetric_fog_energy = 0

func side_camera(side):
	var vp = SubViewport.new()
	vp.size = Vector2i(448,244)
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(vp)
	var cam = Camera3D.new()
	vp.add_child(cam)
	cam.fov = 33
	cam.far = 91
	cam.cull_mask = 5
	side_views.append([vp,cam,side])
	return vp.get_texture()

func sync(driver,refresh=false):
	driver_seat.position = Vector3(0,driver.seat_height,driver.distance_back)
	for data in side_views:
		var side = data[2]
		if refresh or Engine.get_process_frames()%4==2+side:
			data[1].global_transform = global_transform*Transform3D(Basis(Vector3.UP,PI+side*.31).rotated(Vector3.RIGHT,.105),Vector3(side*1.04,1.156,-.762))
			data[0].render_target_update_mode = SubViewport.UPDATE_ONCE
