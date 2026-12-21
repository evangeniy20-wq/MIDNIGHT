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
	driver.position_car()
	await shot("NIGHT",4)
	driver.controls.focus(true)
	await shot("PANEL",2)
	driver.controls.focus(false)
	driver.speed = 14.
	driver.s = 86.
	driver.position_car()
	driver.weather.choose(1,driver)
	driver.cabin.screen.set_mode(0)
	for i in 300:
		driver.weather.advance(1./60.,driver)
		driver.controls.advance(1./60.)
		driver.flakes.advance(1./60.,-driver.car.global_basis.z*driver.speed)
		driver.cabin.screen.advance(1./60.,0.,driver.speed)
	driver.controls.activate("wash")
	for i in 44: driver.cabin.screen.advance(1./60.,0.,driver.speed)
	await shot("SPRAY",3)
	driver.menu(true)
	driver.menu_action(2)
	await shot("SETTINGS",2)
	quit()
