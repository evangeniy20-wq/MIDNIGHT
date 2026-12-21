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
var flakes = preload("res://snowfall.gd").new()
var controls = preload("res://controls.gd").new()
var audio = preload("res://ambience.gd").new()
var weather = preload("res://weather.gd").new()
var accel = 0.
var head_pitch = 0.
var heave = 0.
var heave_v = 0.
var status := ""
var volume := 0.65
var settings_open = false
var graphics_open = false
var graphics = preload("res://graphics.gd").new()
var moon = DirectionalLight3D.new()
var env = Environment.new()
var heavy_snow = false
var cabin_lamp = false
var roof_light = OmniLight3D.new()

func _ready():
	add_child(road)
	add_child(car)
	car.add_child(camera)
	camera.position = Vector3(-0.36,1.36,0)
	car.add_child(cabin)
	cabin.build(self)
	car.add_child(roof_light)
	roof_light.position = Vector3(.02,1.53,-.25)
	roof_light.light_cull_mask = 2
	roof_light.light_volumetric_fog_energy = 0
	roof_light.light_color = Color("ffc897")
	roof_light.omni_range = 2.45
	roof_light.light_energy = .24
	roof_light.visible = false
	var settings = ConfigFile.new()
	if settings.load(graphics.FILE)==OK:
		graphics.restore(settings)
		cabin.screen.set_mode(clampi(int(settings.get_value("car","wipers",1)),0,2))
	cabin.screen.set_rate(graphics.rate)
	controls.dimmer = graphics.dimmer
	controls.setup(self)
	camera.fov = 63
	camera.far = 375

	get_viewport().use_debanding = true

	var world = WorldEnvironment.new()

	world.environment = env
	add_child(world)
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	var sky = ShaderMaterial.new()
	sky.shader = preload("res://winter.gdshader")
	var clouds = NoiseTexture2D.new()
	clouds.seamless = true
	clouds.width = 1024
	clouds.height = 1024
	clouds.noise = FastNoiseLite.new()
	clouds.noise.frequency = .011
	clouds.noise.fractal_octaves = 6
	sky.set_shader_parameter("clouds",clouds)
	road.mist.set_shader_parameter("turbulence",clouds)
	env.sky.sky_material = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("6989b5")
	env.ambient_light_energy = 0.095
	env.fog_enabled = true
	env.fog_density = 0.0092
	env.fog_light_color = Color("1c2c45")
	env.fog_sky_affect = 0.25
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.69
	env.glow_bloom = 0.025
	env.glow_hdr_threshold = .71
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.035
	env.adjustment_saturation = .87
	env.ssil_enabled = true
	env.ssil_radius = 1.7
	env.ssil_intensity = 1.25
	env.ssr_enabled = true

	env.ssao_enabled = true
	env.ssao_radius = 0.54
	env.ssao_detail = 1.15
	env.ssao_light_affect = .34
	env.ssao_sharpness = .92
	env.ssao_intensity = 1.4
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = .0049
	env.volumetric_fog_anisotropy = .16
	env.volumetric_fog_detail_spread = 2.45
	env.volumetric_fog_temporal_reprojection_amount = .76
	env.volumetric_fog_length = 89
	env.volumetric_fog_albedo = Color("acbcd1")
	env.volumetric_fog_ambient_inject = 0.12
	var mirror_env = env.duplicate()
	mirror_env.ssr_enabled = false
	mirror_env.ssil_enabled = false
	mirror_env.ssao_enabled = false
	mirror_env.volumetric_fog_enabled = false
	mirror_env.glow_enabled = false
	cabin.rear.get_camera_3d().environment = mirror_env
	for entry in cabin.inside.side_views:
		entry[1].environment = mirror_env

	add_child(moon)
	moon.rotation_degrees = Vector3(-38,53,0)
	moon.light_color = Color("8ba7d9")
	moon.light_energy = .105
	moon.shadow_enabled = true

	moon.directional_shadow_blend_splits = true
	moon.shadow_blur = 1.12
	moon.shadow_normal_bias = .57
	moon.shadow_bias = .029
	moon.directional_shadow_split_1 = .065
	moon.directional_shadow_split_2 = .19
	moon.directional_shadow_split_3 = .45
	sky.set_shader_parameter("luna",moon.basis.z)

	moon.light_cull_mask = 13
	for side in [-1,1]:
		var light = SpotLight3D.new()
		car.add_child(light)
		light.position = Vector3(side*0.68,0.82,-1.45)
		light.rotation_degrees = Vector3(-5,-side*5.5,0)
		light.light_color = Color("ffe6c8")
		light.spot_angle = 32
		light.spot_attenuation = 0.52
		light.spot_angle_attenuation = .98
		light.shadow_enabled = true
		light.shadow_blur = 1.12
		light.shadow_caster_mask = 13
		light.shadow_normal_bias = .24
		light.shadow_bias = .019

		light.light_cull_mask = 13
		lamps.append(light)
	# A broad road-only bounce compensates for shallow headlamp incidence on powder.
	car.add_child(pool)
	pool.position = Vector3(0,3.8,-1.9)
	pool.light_color = Color("fff0d6")
	pool.light_cull_mask = 4
	pool.spot_attenuation = 0.33
	pool.spot_angle = 39
	pool.spot_angle_attenuation = 0.66
	pool.light_volumetric_fog_energy = 0
	beams()
	car.add_child(flakes)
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
	graphics.apply(self)

func beams():
	pool.light_energy = .68 if high else .41
	pool.rotation_degrees.x = -13 if high else -18
	pool.spot_range = 68 if high else 38
	for lamp in lamps:
		lamp.spot_range = 104 if high else 56
		lamp.light_energy = 6.7 if high else 4.22
		lamp.light_volumetric_fog_energy = 2.1 if high else 1.93
		lamp.spot_angle = 24. if high else 32.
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
	if controls.active: controls.focus(false)
	graphics_open = false
	settings_open = false
	parked = value
	if not parked and not motor.playing: motor.play()
	look = Vector2.ZERO
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if value else Input.MOUSE_MODE_CAPTURED

func save_wipers():
	graphics.rate = cabin.screen.rate
	graphics.dimmer = controls.dimmer
	graphics.save(cabin.screen.mode)

func menu_action(hit):
	if hit>=20 and hit<20+graphics.TITLES.size()*2:
		graphics.step((hit-20)>>1,-1 if hit%2==0 else 1,self)
		return
	match hit:
		15: graphics_open = true
		42: controls.activate("dimmer",1 if controls.dimmer<4 else -3)
		43: controls.activate("rate")
		44: controls.activate("defrost")
		45:
			menu(false)
			controls.focus(true)
		16,17,18: graphics.preset(hit-16,self)
		0: menu(false)
		1: picker.popup_centered_ratio(.72)
		2: settings_open = true
		3: get_tree().quit()
		4:
			settings_open = false
			graphics_open = false
		5:
			cabin.screen.set_mode((cabin.screen.mode+1)%3)
			save_wipers()
		6:
			high = not high
			beams()
		7:
			cruise = not cruise
		8:
			cabin_lamp = not cabin_lamp
			roof_light.visible = cabin_lamp
		9:
			weather.choose(weather.index+1,self)
		10:
			if tracks.is_empty(): picker.popup_centered_ratio(.72)
			else: stereo.stream_paused = not stereo.stream_paused
		11: next_song()
		12,13:
			volume = clampf(volume+(.05 if hit==13 else -.05),0,1)
			stereo.volume_db = linear_to_db(volume)
		14:
			var mode = DisplayServer.window_get_mode()
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if mode==DisplayServer.WINDOW_MODE_FULLSCREEN else DisplayServer.WINDOW_MODE_FULLSCREEN)

func _input(e):
	if picker.visible: return
	if controls.active:
		if e is InputEventMouseMotion: return
		if e is InputEventMouseButton and e.pressed:
			var id = controls.hit(e.position)
			if id>=0:
				var key = controls.spots[id][2]
				if e.button_index in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT] or (key in ["temperature","fan","vents","dimmer","volume","rate"] and e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]):
					controls.activate(key,-1 if e.button_index in [MOUSE_BUTTON_RIGHT,MOUSE_BUTTON_WHEEL_DOWN] else 1)
			elif e.button_index==MOUSE_BUTTON_RIGHT: controls.focus(false)
			return
	if e is InputEventMouseMotion and not parked:
		look = (look-e.relative*0.002).clamp(Vector2(-3.14,-1.38),Vector2(1.86,0.75))
	if e is InputEventMouseButton and e.pressed:
		if not parked and e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			distance_back = clampf(distance_back + (-0.02 if e.button_index==MOUSE_BUTTON_WHEEL_UP else 0.02),-0.065,0.16)
		if e.button_index==MOUSE_BUTTON_RIGHT: look = Vector2.ZERO
		if parked and e.button_index==MOUSE_BUTTON_LEFT:
			var hit = hud.item_at(e.position)
			menu_action(hit)
	if not (e is InputEventKey and e.pressed and not e.echo): return
	match e.physical_keycode:
		KEY_ESCAPE:
			if controls.active: controls.focus(false)
			elif settings_open or graphics_open: menu_action(4)
			else: menu(not parked)
		KEY_ENTER: menu(false)
		KEY_TAB:
			if not parked: controls.focus(not controls.active)
		KEY_Q,KEY_E,KEY_X:
			if not parked: controls.indicate({KEY_Q:-1,KEY_E:1,KEY_X:2}[e.physical_keycode])
		KEY_H: controls.activate("defrost")
		KEY_J: controls.activate("rate")
		KEY_G: controls.activate("wash")
		KEY_U: controls.activate("left")
		KEY_K: controls.activate("lamp")
		KEY_P:
			weather.choose(weather.index+1,self)
			controls.info = weather.NAMES[weather.index]
			controls.timeout = 2.
		KEY_BRACKETLEFT,KEY_BRACKETRIGHT:
			controls.activate("dimmer",1 if e.physical_keycode==KEY_BRACKETRIGHT else -1)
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
		KEY_I:
			cabin.screen.toggle()
			save_wipers()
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
			accel = 0.
			head_pitch = 0.
			heave = 0.
			heave_v = 0.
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
	car.position = road.at(s)+road.right(s)*offset
	car.look_at(car.position+road.forward(s).rotated(Vector3.UP,-yaw))
	var lean = clampf(spin*speed,-6,6)
	camera.rotation = Vector3(look.y-0.055+head_pitch,look.x-spin*0.075,lean*0.003)
	camera.position.x = -0.36-lean*0.004-0.095*sin(look.x)
	camera.position.z = distance_back+0.095*(1.0-cos(look.x))
	camera.position.y = 1.36+seat_height+heave

	var shoulder = smoothstep(1.2,2.55,-look.x)
	camera.position.x += .315*shoulder
	camera.position.z -= .145*shoulder
	if controls.active:
		camera.rotation = Vector3(-.45,-.34,0.)
	elif held(KEY_B):
		camera.rotation = Vector3(-.24,PI,0)
		camera.position = Vector3(0,1.395,-.08)

func _physics_process(dt):
	if parked: return
	var old_speed = speed
	drive(dt,held(KEY_W) or held(KEY_UP),held(KEY_S) or held(KEY_DOWN),held(KEY_SPACE),int(held(KEY_D) or held(KEY_RIGHT))-int(held(KEY_A) or held(KEY_LEFT)))
	accel = lerpf(accel,clampf((speed-old_speed)/dt,-7.,5.),1.-exp(-dt*6.))
	head_pitch = lerpf(head_pitch,accel*.0028,1.-exp(-dt*6.))
	var bump = (sin(s*1.72)*.003+sin(s*.84)*.004+sin(s*4.9)*.001)*minf(1.,absf(speed)*.17)
	heave_v += ((bump-heave)*325.-heave_v*21.)*dt
	heave += heave_v*dt
	weather.advance(dt,self)
	controls.advance(dt)
	position_car()
	flakes.advance(dt,-car.global_basis.z*speed)
	cabin.screen.advance(dt,offset,speed)

func _process(_dt):
	hud.queue_redraw()
	cabin.sync(self)
	if not motor.playing: return
	var playback = motor.get_stream_playback()
	if playback is AudioStreamGeneratorPlayback:
		var count = playback.get_frames_available()
		if count>0: playback.push_buffer(audio.render(self,count))

func _exit_tree():
	motor.stop()
	stereo.stop()

func _notification(what):
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and is_node_ready(): menu(true)
