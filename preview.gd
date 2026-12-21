extends SceneTree

# Optional render check; only deterministic game views are recorded.
func _initialize():
	call_deferred("capture")

func shot(label,frames):
	for i in frames:
		await RenderingServer.frame_post_draw
	var frame = root.get_texture().get_image()
	if frame.is_empty():
		quit(1)
		return
	frame.resize(960,540,Image.INTERPOLATE_LANCZOS)
	print(label+"_PREVIEW="+Marshalls.raw_to_base64(frame.save_jpg_to_buffer(.8)))

func capture():
	var driver = load("res://Midnight.tscn").instantiate()
	root.add_child(driver)
	driver.parked = false
	driver.set_physics_process(false)
	driver.select_route(true)
	driver.cabin.sync(driver,true)
	await shot("HIGHWAY",4)
	driver.speed = 27.
	driver.cruise = true
	driver.s = 1195.
	driver.position_car()
	driver.traffic.reset(driver)
	driver.update_lights(1.)
	driver.cabin.sync(driver,true)
	await shot("TUNNEL",3)
	driver.weather.choose(7,driver)
	for i in 180:
		driver.weather.advance(.016,driver)
		driver.cabin.screen.advance(.016,0.,driver.speed)
	driver.s = 118.
	driver.position_car()
	driver.traffic.reset(driver)
	driver.look.x = -.45
	driver.position_car()
	driver.update_lights(1.)
	driver.cabin.sync(driver,true)
	await shot("SERVICE",3)
	driver.menu(true)
	driver.menu_action(46)
	await shot("ROUTES",2)
	quit()
