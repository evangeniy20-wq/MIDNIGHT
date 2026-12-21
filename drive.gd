extends Node3D
var road = preload("res://pass.gd").new()
var hud = preload("res://panel.gd").new()
var cabin = preload("res://cockpit.gd").new()
var car := Node3D.new()
var camera := Camera3D.new()
var lamps := []
var pool := SpotLight3D.new()
var stereo := AudioStreamPlayer.new()
var motor := AudioStreamPlayer.new()
var picker := FileDialog.new()
var tracks := PackedStringArray()
var track := 0
var s := 0.0
var speed := 0.0
var offset := 0.0
var yaw := 0.0
var steer := 0.0
var spin := 0.0
var cruise := false
var high := false
var parked := true
var look := Vector2.ZERO
var seat_height := 0.0
var distance_back := 0.0
var rpm := 790.0
var flakes := CPUParticles3D.new()
var phase := 0.0
var status := ""
var volume := 0.65

func _ready():
	add_child(road)
	add_child(car)
	car.add_child(camera)
	camera.position = Vector3(-0.36,1.36,0)
	car.add_child(cabin)
	cabin.build(self)
	camera.fov = 63
	camera.far = 375
	var world = WorldEnvironment.new()
	var env = Environment.new()
	world.environment = env
	add_child(world)
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	var sky = ProceduralSkyMaterial.new()
	sky.sky_top_color = Color("020716")
	sky.sky_horizon_color = Color("1c2f4d")
	sky.ground_horizon_color = Color("1c2f4d")
	sky.sun_angle_max = 0.0
	env.sky.sky_material = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("6989b5")
	env.ambient_light_energy = 0.138
	env.fog_enabled = true
	env.fog_density = 0.0105
	env.fog_light_color = Color("263950")
	env.fog_sky_affect = 0.25
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.53
	env.ssr_enabled = true
	env.ssr_max_steps = 48
	env.ssao_enabled = true
	env.ssao_radius = 0.45
	env.ssao_intensity = 1.4
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = 0.0045
	env.volumetric_fog_length = 65
	env.volumetric_fog_albedo = Color("8495a8")
	env.volumetric_fog_ambient_inject = 0.12
	var mirror_env = env.duplicate()
	mirror_env.ssr_enabled = false
	mirror_env.ssao_enabled = false
	mirror_env.volumetric_fog_enabled = false
	mirror_env.glow_enabled = false
	cabin.rear.get_camera_3d().environment = mirror_env
	for entry in cabin.inside.side_views:
		entry[1].environment = mirror_env
	var moon = DirectionalLight3D.new()
	add_child(moon)
	moon.rotation_degrees = Vector3(-38,53,0)
	moon.light_color = Color("8ba7d9")
	moon.light_energy = 0.076
	moon.shadow_enabled = true
	moon.directional_shadow_max_distance = 83
	moon.directional_shadow_blend_splits = true
	moon.shadow_blur = 1.65
	moon.light_angular_distance = 0.38
	moon.light_cull_mask = 13
	for side in [-1,1]:
		var light = SpotLight3D.new()
		car.add_child(light)
		light.position = Vector3(side*0.68,0.82,-1.45)
		light.rotation_degrees = Vector3(-5,-side*7,0)
		light.light_color = Color("ffe6c8")
		light.spot_angle = 35
		light.spot_attenuation = 0.52
		light.spot_angle_attenuation = 1.65
		light.shadow_enabled = true
		light.shadow_blur = 1.42
		light.shadow_normal_bias = 0.38
		light.shadow_bias = 0.035
		light.light_size = 0.065
		light.light_cull_mask = 13
		lamps.append(light)
	# A broad road-only bounce compensates for shallow headlamp incidence on powder.
	car.add_child(pool)
	pool.position = Vector3(0,3.8,-1.9)
	pool.light_color = Color("fff0d6")
	pool.light_cull_mask = 4
	pool.spot_attenuation = 0.33
	pool.spot_angle = 39
	pool.spot_angle_attenuation = 0.85
	pool.light_volumetric_fog_energy = 0
	beams()
	car.add_child(flakes)
	flakes.position = Vector3(0,6,-27)
	flakes.amount = 1400
	flakes.lifetime = 5.5
	flakes.preprocess = 5.5
	flakes.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	flakes.emission_box_extents = Vector3(16,3,16)
	flakes.direction = Vector3(0.2,-1,0)
	flakes.spread = 12
	flakes.gravity = Vector3(0,-0.23,0)
	flakes.initial_velocity_min = 0.65
	flakes.initial_velocity_max = 1.4
	flakes.local_coords = true
	var flake = QuadMesh.new()
	flake.size = Vector2(0.018,0.025)
	var material = StandardMaterial3D.new()
	material.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_DITHER
	material.distance_fade_min_distance = 1.9
	material.distance_fade_max_distance = 3.2
	material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	material.albedo_color = Color("a6b6c4")
	flake.material = material
	flakes.mesh = flake
	add_child(stereo)
	add_child(motor)
	stereo.finished.connect(next_song)
	stereo.volume_db = linear_to_db(volume)
	var generator = AudioStreamGenerator.new()
	generator.mix_rate = 22050
	generator.buffer_length = 0.17
	motor.stream = generator
	add_child(picker)
	picker.access = FileDialog.ACCESS_FILESYSTEM
	picker.file_mode = FileDialog.FILE_MODE_OPEN_FILES
	picker.filters = PackedStringArray(["*.mp3,*.ogg,*.wav ; MP3 / Ogg Vorbis / WAV"])
	picker.title = "Моя музыка"
	picker.files_selected.connect(load_list)
	var layer = CanvasLayer.new()
	add_child(layer)
	hud.driver = self
	layer.add_child(hud)
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	position_car()

func beams():
	pool.light_energy = 1.82 if high else 1.26
	pool.rotation_degrees.x = -13 if high else -18
	pool.spot_range = 68 if high else 38
	for lamp in lamps:
		lamp.spot_range = 104 if high else 56
		lamp.light_energy = 7.6 if high else 4.65
		lamp.rotation.x = deg_to_rad(-2.8 if high else -5.0)

func load_list(files:PackedStringArray):
	if files.is_empty(): return
	tracks = files
	track = -1
	next_song()

func next_song():
	if tracks.is_empty(): return
	for i in tracks.size():
		track = (track+1)%tracks.size()
		var file = tracks[track]
		var song
		match file.get_extension().to_lower():
			"mp3": song = AudioStreamMP3.load_from_file(file)
			"ogg": song = AudioStreamOggVorbis.load_from_file(file)
			"wav": song = AudioStreamWAV.load_from_file(file)
		if song:
			stereo.stream = song
			stereo.stream_paused = false
			stereo.play()
			status = file.get_file().get_basename().left(28)
			return
	status = "Формат не поддерживается"

func menu(value):
	parked = value
	if not parked and not motor.playing: motor.play()
	look = Vector2.ZERO
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if value else Input.MOUSE_MODE_CAPTURED

func _input(e):
	if picker.visible: return
	if e is InputEventMouseMotion and not parked:
		look = (look-e.relative*0.002).clamp(Vector2(-3.14,-1.38),Vector2(1.86,0.75))
	if e is InputEventMouseButton and e.pressed:
		if not parked and e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			distance_back = clampf(distance_back + (-0.02 if e.button_index==MOUSE_BUTTON_WHEEL_UP else 0.02),-0.065,0.16)
		if e.button_index==MOUSE_BUTTON_RIGHT: look = Vector2.ZERO
		if parked and e.button_index==MOUSE_BUTTON_LEFT:
			var hit = hud.item_at(e.position)
			if hit==0: menu(false)
			if hit==1: picker.popup_centered_ratio(0.72)
			if hit==2: get_tree().quit()
	if not (e is InputEventKey and e.pressed and not e.echo): return
	match e.physical_keycode:
		KEY_ESCAPE: menu(not parked)
		KEY_ENTER: menu(false)
		KEY_PAGEUP: seat_height = minf(0.06,seat_height+0.012)
		KEY_PAGEDOWN: seat_height = maxf(-0.06,seat_height-0.012)
		KEY_HOME:
			seat_height = 0.0
			distance_back = 0.0
			look = Vector2.ZERO
		KEY_F:
			var mode = DisplayServer.window_get_mode()
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if mode==DisplayServer.WINDOW_MODE_FULLSCREEN else DisplayServer.WINDOW_MODE_FULLSCREEN)
		KEY_O:
			menu(true)
			picker.popup_centered_ratio(0.72)
		KEY_M: stereo.stream_paused = not stereo.stream_paused
		KEY_N: next_song()
		KEY_EQUAL, KEY_MINUS:
			volume = clampf(volume+(0.05 if e.physical_keycode==KEY_EQUAL else -0.05),0,1)
			stereo.volume_db = linear_to_db(volume)
		KEY_I: cabin.screen.wipe()
		KEY_L:
			high = not high
			beams()
		KEY_C:
			cruise = not cruise
			menu(false)
		KEY_R:
			speed = 0
			offset = 0
			yaw = 0
			spin = 0
			steer = 0
			cruise = false
			position_car()

func held(key): return Input.is_physical_key_pressed(key)

func drive(dt,gas,brake,hand,turn):
	if gas or brake or hand or turn!=0: cruise = false
	var k = road.bend(s)
	var desired = turn
	var acceleration = -signf(speed)*0.46
	if cruise:
		var curve = 0.001
		for ahead in [0,8,16,24,34,46,60,78]:
			curve = maxf(curve,absf(road.bend(s+ahead)))
		var target = minf(16.5,sqrt(2.4/curve))
		acceleration = clampf((target-speed)*2,-4.2,2.9)
		desired = clampf((road.bend(s+speed*0.38)*2.8-yaw*0.85-offset*0.086)/0.25,-1,1)
	elif hand: acceleration = -signf(speed)*4.5
	elif brake: acceleration = -5 if speed>0 else -2
	elif gas: acceleration = 3.65
	var drag = 0.003*speed*absf(speed)+maxf(absf(offset)-2.85,0)*speed
	speed = clampf(speed+(acceleration-drag)*dt,-4.8,36)
	if absf(speed)<0.1 and (hand or not (gas or brake or cruise)): speed = 0
	steer = lerpf(steer,desired,1-exp(-dt*(6.0 if cruise else 7.5 if not turn else 4.1)))
	var grip = (1.5 if hand else 3.4 if brake else 5.0 if cruise else 5.22)/maxf(1,speed*speed)
	var curvature = steer*(0.25 if cruise else 0.174/(1+0.013*speed*speed))
	spin = lerpf(spin,speed*clampf(curvature,-grip,grip),1-exp(-dt*(2.3 if hand else 6.0 if cruise else 6.7)))
	yaw = clampf(yaw+(spin-k*speed)*dt,-0.8,0.8)
	offset += speed*sin(yaw)*dt
	s += speed*cos(yaw)*dt
	if absf(offset)>4.1:
		offset = signf(offset)*4.07
		speed *= 0.27
		yaw = -signf(offset*speed)*0.11
		spin = 0
	rpm = lerpf(rpm,790+absf(speed)*143/[1.0,1.55,2.15,2.8][int(absf(speed)>10)+int(absf(speed)>18)+int(absf(speed)>26)],dt*6)

func position_car():
	road.stream(s)
	flakes.gravity = Vector3(0,-0.23,minf(speed*.09,1.1))
	car.position = road.at(s)+road.right(s)*offset
	car.look_at(car.position+road.forward(s).rotated(Vector3.UP,-yaw))
	var lean = clampf(spin*speed,-6,6)
	camera.rotation = Vector3(look.y-0.055,look.x-spin*0.075,lean*0.003)
	camera.position.x = -0.36-lean*0.004-0.095*sin(look.x)
	camera.position.z = distance_back+0.095*(1.0-cos(look.x))
	camera.position.y = 1.36+seat_height+sin(s*1.72)*minf(0.003,absf(speed)*0.00025)

	var shoulder = smoothstep(1.2,2.55,-look.x)
	camera.position.x += .315*shoulder
	camera.position.z -= .145*shoulder
	if held(KEY_B):
		camera.rotation = Vector3(-.24,PI,0)
		camera.position = Vector3(0,1.395,-.08)

func _physics_process(dt):
	if parked: return
	drive(dt,held(KEY_W) or held(KEY_UP),held(KEY_S) or held(KEY_DOWN),held(KEY_SPACE),int(held(KEY_D) or held(KEY_RIGHT))-int(held(KEY_A) or held(KEY_LEFT)))
	position_car()
	cabin.screen.advance(dt,offset,speed)

func _process(_dt):
	hud.queue_redraw()
	cabin.sync(self)
	if not motor.playing: return
	var playback = motor.get_stream_playback()
	if playback is AudioStreamGeneratorPlayback:
		for i in playback.get_frames_available():
			phase = fmod(phase+TAU*rpm/20/22050,TAU)
			var sample = 0.052*sin(phase)+0.018*sin(phase*2)+randf_range(-1,1)*absf(speed)*0.0011
			playback.push_frame(Vector2.ONE*(0.0 if parked else sample))

func _exit_tree():
	motor.stop()
	stereo.stop()

func _notification(what):
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and is_node_ready(): menu(true)
