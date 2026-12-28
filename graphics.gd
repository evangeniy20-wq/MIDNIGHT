extends RefCounted

# Per-player settings. Resolution refers to the 3D buffer, never the menu.
const FILE = "user://midnight.cfg"
const PRESET_NAMES = ["Среднее","Высокое","Ультра"]
const KEYS = ["scale","msaa","shadows","fog","bounce","ssr","mirrors","snow","glow","shoulders","planar","brightness","fps","grade","grade_mix","film"]
const TITLES = ["Разрешение 3D","Сглаживание","Мягкие тени","Объёмный свет","Непрямой свет","Экранные отражения","Зеркала","Детали снега","Эмиссивный блум","Детали обочин","Планарные отражения","Яркость","Счётчик FPS","Цветокоррекция","Сила коррекции","Зерно и виньетка"]
const LEVELS = ["Выкл.","Высокие","Ультра"]
const SWITCH = ["Выкл.","Вкл."]
const OPTIONS = [
	["75 %","85 %","100 %","125 %","150 %"],
	["Выкл.","MSAA 2×","MSAA 4×","MSAA 8×"],
	["Средние","Высокие","Ультра"],
	["Выкл.","Высокий","Ультра"],
	["Выкл.","Высокий","Ультра"],
	LEVELS, ["Средние","Высокие","Ультра"], ["Средние","Высокие","Ультра"],
	["Выкл.","Мягкий","Яркий"], ["Редкие","Обычные","Густые"], LEVELS, ["80 %","90 %","100 %","110 %","120 %"], SWITCH,
	["Выкл.","Кино","Север","Янтарь"], ["25 %","50 %","75 %","100 %"], ["Выкл.","Мягкие","Выраженные"]
]
# Leave exposure and the frame counter alone when switching quality.
const PRESETS = [
	[1,1,0,0,0,0,0,0,1,0,0],
	[2,2,1,1,1,1,1,1,1,1,1],
	[2,3,2,2,2,2,2,2,2,2,2]
]
var values = PRESETS[2] + [2,0,1,3,1]
var saved = true
var traffic = 2
var highway = true
var urban = false
var limit = 110
var hands = 1
var rate = 1
var dimmer = 2

func restore(config):
	traffic = clampi(int(config.get_value("drive","traffic",2)),0,3)
	urban = bool(config.get_value("drive","urban",false))
	highway = bool(config.get_value("drive","highway",true))
	limit = clampi(int(config.get_value("drive","limit",110)),60,160)
	hands = clampi(int(config.get_value("drive","hands",int(bool(config.get_value("drive","gloves",true))))),0,2)
	dimmer = clampi(int(config.get_value("car","dimmer",2)),1,4)
	rate = clampi(int(config.get_value("car","rate",1)),0,2)
	for i in KEYS.size():
		var v = config.get_value("graphics",KEYS[i],values[i])
		if v is int and v>=0 and v<OPTIONS[i].size(): values[i] = v

func save(wipers):
	var config = ConfigFile.new()
	config.set_value("drive","urban",urban)
	config.set_value("drive","traffic",traffic)
	config.set_value("drive","highway",highway)
	config.set_value("drive","limit",limit)
	config.set_value("drive","hands",hands)
	config.set_value("car","wipers",wipers)
	config.set_value("car","rate",rate)
	config.set_value("car","dimmer",dimmer)
	for i in KEYS.size(): config.set_value("graphics",KEYS[i],values[i])
	saved = config.save(FILE)==OK

func selected():
	return PRESETS.find(values.slice(0,PRESETS[0].size()))

func preset(index,driver):
	for i in PRESETS[index].size(): values[i] = PRESETS[index][i]
	apply(driver)
	save(driver.cabin.screen.mode)

func step(index,delta,driver):
	values[index] = posmod(values[index]+delta,OPTIONS[index].size())
	apply(driver,index)
	save(driver.cabin.screen.mode)

func bloom(driver):
	var level = values[8]
	driver.env.glow_intensity = [0.,.48,.88][level]*(1.+.17*driver.traffic.glare)

func apply(driver,changed=-1):
	var vp = driver.get_viewport()
	var env = driver.env
	if changed in [-1,0]:
		vp.scaling_3d_scale = [.75,.85,1.,1.25,1.5][values[0]]
	if changed in [-1,1]:
		vp.msaa_3d = values[1]
	if changed in [-1,2]:
		var quality = values[2]
		var pixels = [2048,4096,8192][quality]
		var filter = [RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM,RenderingServer.SHADOW_QUALITY_SOFT_HIGH,RenderingServer.SHADOW_QUALITY_SOFT_ULTRA][quality]
		RenderingServer.directional_shadow_atlas_set_size(pixels,quality!=2)
		RenderingServer.directional_soft_shadow_filter_set_quality(filter)
		RenderingServer.positional_soft_shadow_filter_set_quality(filter)
		vp.positional_shadow_atlas_16_bits = quality!=2
		vp.positional_shadow_atlas_size = pixels
		# Reserve a whole quadrant for each headlamp. Other lights share the remaining two.
		vp.positional_shadow_atlas_quad_0 = Viewport.SHADOW_ATLAS_QUADRANT_SUBDIV_1
		vp.positional_shadow_atlas_quad_1 = Viewport.SHADOW_ATLAS_QUADRANT_SUBDIV_1
		vp.positional_shadow_atlas_quad_2 = Viewport.SHADOW_ATLAS_QUADRANT_SUBDIV_4
		driver.moon.directional_shadow_max_distance = [64.,108.,155.][quality]
		driver.moon.light_angular_distance = [0.,.26,.46][quality]
		driver.moon.shadow_contact_shadows_allow = quality==2
		for lamp in driver.lamps:
			lamp.light_size = [0.,.048,.078][quality]
			lamp.shadow_contact_shadows_allow = quality==2
		driver.road.set_detail(quality)
		env.ssao_enabled = true
		RenderingServer.environment_set_ssao_quality(quality+2,quality!=2,.85,3,40.,115.)
	if changed in [-1,3]:
		var quality = values[3]
		env.volumetric_fog_enabled = quality>0
		driver.cinema.atmosphere(driver)
		RenderingServer.environment_set_volumetric_fog_volume_size([96,144,224][quality],[64,96,160][quality])
	if changed in [-1,4]:
		var quality = values[4]
		env.ssil_enabled = quality>0
		RenderingServer.environment_set_ssil_quality(quality+2,quality!=2,.85,4,36.,95.)
	if changed in [-1,5]:
		env.ssr_enabled = values[5]>0
		env.ssr_max_steps = [32,96,192][values[5]]
	if changed in [-1,6]:
		var quality = values[6]
		driver.cabin.rear.size = [Vector2i(520,140),Vector2i(832,224),Vector2i(1248,336)][quality]
		for data in driver.cabin.inside.side_views:
			data[0].size = [Vector2i(280,152),Vector2i(448,244),Vector2i(672,366)][quality]
		# Resizing invalidates the render targets. Refresh all three on the next draw.
		driver.cabin.sync(driver,true)
	if changed in [-1,7]:
		for mat in [driver.road.ground,driver.road.snowbank]:
			mat.set_shader_parameter("detail",values[7])
	if changed in [-1,8]:
		env.glow_enabled = values[8]>0
		env.glow_hdr_threshold = 1.18 if values[8]==1 else .96
		bloom(driver)
	if changed in [-1,9]: driver.road.shoulders.update(values[9],driver.road.chunks)
	if changed in [-1,10]: driver.planar.configure(driver,values[10])
	if changed in [-1,11]: driver.cinema.expose(driver,0.)
	if changed in [-1,13,14,15]: driver.cinema.style(values[13],values[14],values[15])
