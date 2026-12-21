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
	await shot("COCKPIT",5)
	driver.speed = 14
	driver.s = 86
	driver.position_car()
	driver.cabin.screen.set_mode(2)
	for i in 102: driver.cabin.screen.advance(1.0/60,0,14)
	await shot("WIPER",2)
	driver.menu(true)
	driver.settings_open = true
	await shot("MENU",2)
	quit()
