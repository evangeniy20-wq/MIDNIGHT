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
	driver.graphics.traffic = 3
	driver.select_route(true)
	driver.cabin.sync(driver,true)
	await shot("HIGHWAY",3)
	driver.weather.choose(7,driver)
	driver.update_lights(1.)
	driver.cabin.sync(driver,true)
	await shot("RAIN",3)
	# Isolate the planar contribution without moving the traffic or camera.
	var reflected = driver.planar.get_texture().get_image()
	reflected.resize(480,270,Image.INTERPOLATE_LANCZOS)
	print("PLANE_PREVIEW="+Marshalls.raw_to_base64(reflected.save_jpg_to_buffer(.82)))
	driver.planar.configure(driver,0)
	await shot("NOPLANE",2)
	driver.planar.configure(driver,2)
	driver.weather.choose(0,driver)
	driver.speed = 21.
	driver.s = 1195.
	driver.graphics.hands = 2
	driver.steer = -.24
	driver.look.y = -.13
	driver.position_car()
	driver.traffic.reset(driver)
	# A short following distance exposes road spray, glass and rear-light details.
	for car in driver.traffic.cars:
		if car.lane==3 and car.s>driver.s:
			car.s=driver.s+12.
			break
	driver.traffic.sync(driver)
	driver.update_lights(1.)
	driver.cabin.sync(driver,true)
	await shot("TUNNEL",3)
	driver.env.glow_enabled = false
	await shot("NOBLOOM",2)
	driver.env.glow_enabled = true
	driver.graphics.hands = 1
	driver.select_route(false)
	driver.camera.fov = 63
	driver.look.y = -.074
	driver.position_car()
	driver.cabin.sync(driver,true)
	await shot("FOREST",3)
	quit()
