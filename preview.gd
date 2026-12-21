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
	await shot("DRIVE",4)
	driver.speed = 14.
	driver.s = 86.
	driver.high = true
	driver.beams()
	driver.position_car()
	driver.flakes.advance(.16,-driver.car.global_basis.z*driver.speed)
	await shot("FIRS",3)
	driver.roof_light.visible = true
	driver.look = Vector2(-.43,-.35)
	driver.position_car()
	await shot("DASH",2)
	driver.look = Vector2(-1.75,-.29)
	driver.position_car()
	await shot("SEAT",2)
	quit()
