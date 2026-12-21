extends SceneTree

# Optional render check. Run in a fresh process with a graphical display.
func _initialize():
	call_deferred("capture")

func capture():
	var driver = load("res://Midnight.tscn").instantiate()
	root.add_child(driver)
	driver.parked = false
	driver.set_physics_process(false)
	driver.position_car()
	for i in 12:
		await RenderingServer.frame_post_draw
	var frame = root.get_texture().get_image()
	if frame.is_empty():
		quit(1)
		return
	frame.resize(1000,562,Image.INTERPOLATE_LANCZOS)
	print("COCKPIT_PREVIEW="+Marshalls.raw_to_base64(frame.save_jpg_to_buffer(0.83)))
	quit()
