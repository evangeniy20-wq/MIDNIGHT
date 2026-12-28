extends SceneTree
# Render the actual driver camera, including windshield, mirrors and the film pass.
func _initialize():
	call_deferred("capture")

func shot(label,frames):
	for i in frames: await RenderingServer.frame_post_draw
	var frame = root.get_texture().get_image()
	if frame.is_empty():
		quit(1)
		return
	var jpg = Marshalls.raw_to_base64(frame.save_jpg_to_buffer(.9))
	for j in range(0,jpg.length(),32000):
		print(label+"_PART="+jpg.substr(j,32000))

func capture():
	var d = load("res://Midnight.tscn").instantiate()
	root.add_child(d)
	d.parked = false
	d.set_physics_process(false)
	d.select_route(false,true)
	for view in [["CENTRE",0,-.17,.064],["KIROVA",1,-.28,.157],["STATION",2,0.,.05],["PARK",3,.49,.055],["LUNNAYA",4,.07,.095],["SQUARE",0,-1.47,.112]]:
		d.city.start = view[1]
		d.reset_car()
		if view[0]=="SQUARE":d.city.pos = Vector2(418.1,354.)
		if view[0]=="PARK":d.city.pos = Vector2(1041.,2207.)
		if view[0]=="LUNNAYA":
			d.weather.choose(8,d)
			d.weather.advance(12.,d)
		else:
			d.weather.choose(0,d)
			d.weather.advance(18.,d)
		d.look = Vector2(view[2],view[3])
		d.position_car()
		d.flakes.advance(1.7,-d.car.global_basis.z*6.)
		d.update_lights(1.)
		d.cabin.sync(d,true)
		await shot(view[0],2)
	d.menu(true)
	d.city.map_open = true
	await shot("PLAN",2)
	quit()
