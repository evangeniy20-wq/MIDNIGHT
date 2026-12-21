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
	await shot("ULTRA",5)
	driver.menu(true)
	driver.menu_action(15)
	await shot("GRAPHICS",2)
	driver.menu_action(4)
	driver.parked = false
	driver.high = true
	driver.beams()
	driver.speed = 14
	driver.s = 86
	driver.position_car()
	await shot("FOREST",3)
	driver.high = false
	driver.beams()
	driver.speed = 0
	driver.s = 0
	driver.position_car()
	var g = driver.graphics
	g.values = g.PRESETS[0] + [2,0]
	g.apply(driver)
	await shot("MEDIUM",3)
	quit()
