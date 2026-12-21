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
	driver.camera.rotation = Vector3(-.24,PI,0)
	driver.camera.position = Vector3(0,1.395,-.08)
	await shot("REAR",2)
	driver.look = Vector2(-.52,-1.18)
	driver.position_car()
	await shot("FLOOR",2)
	driver.look = Vector2.ZERO
	driver.speed = 15
	driver.offset = -3.64
	driver.s = 107
	driver.position_car()
	for i in 34: driver.cabin.screen.advance(1.0/60,driver.offset,driver.speed)
	await shot("SPRAY",3)
	quit()
