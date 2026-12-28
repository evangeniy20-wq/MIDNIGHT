extends CanvasLayer

var finish = ShaderMaterial.new()
var air = ShaderMaterial.new()
var veil = FogVolume.new()
var adaptation = 1.

func setup(driver,noise):
	name = "Film"
	layer = 1
	driver.add_child(self)
	var frame = ColorRect.new()
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	finish.shader = preload("res://cinema.gdshader")
	frame.material = finish
	add_child(frame)
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	air.shader = preload("res://haze.gdshader")
	air.set_shader_parameter("turbulence",noise)
	veil.material = air
	veil.size = Vector3(30.,6.,41.)
	veil.position = Vector3(0.,1.4,-22.5)
	driver.car.add_child(veil)
	var overhead = driver.road.freeway.haze
	overhead.shader = air.shader
	overhead.set_shader_parameter("turbulence",noise)
	overhead.set_shader_parameter("overhead",true)

func style(profile,intensity,film):
	visible = profile!=0 or film!=0
	finish.set_shader_parameter("profile",profile)
	finish.set_shader_parameter("amount",.25*(intensity+1))
	finish.set_shader_parameter("stock",[0.,.55,1.][film])

func atmosphere(driver):
	var env = driver.env
	var weather = driver.weather
	var highway = driver.highway or driver.urban
	var under = driver.tunnel
	var density = weather.density
	# Fade exterior weather out at the portal. Keep a little dry haze in
	# tunnels, rather than carrying blizzard density inside.
	var fog = lerpf(density,.68,under)
	env.fog_density = (.0066 if env.volumetric_fog_enabled else .011)*fog*(.56 if highway else 1.)
	veil.visible = env.volumetric_fog_enabled
	if not veil.visible: return
	env.volumetric_fog_density = (.0032 if highway else .0047)*fog
	env.volumetric_fog_anisotropy = lerpf(.19,.36,smoothstep(.4,2.4,fog))
	env.volumetric_fog_temporal_reprojection_amount = lerpf(.76,.49,smoothstep(3.,34.,absf(driver.speed)))
	var air_mass = clampf(density*.8+.49*weather.amount,.24,2.15)
	var mist = (.0068 if highway else .0054)*air_mass
	air.set_shader_parameter("thickness",lerpf(mist,.0016,under))
	air.set_shader_parameter("wind",weather.breeze)
	var overhead = driver.road.freeway.haze
	overhead.set_shader_parameter("thickness",.0115*air_mass)
	overhead.set_shader_parameter("wind",weather.breeze)
	driver.road.mist.set_shader_parameter("strength",air_mass)

func expose(driver,dt):
	# A passing headlight darkens the scene quickly, vision recovers more
	# slowly. Brightness remains a separate user adjustment.
	var target = (1.+.14*driver.tunnel-.15*driver.traffic.glare)*(1.-.12*driver.weather.dawn)
	var rate = 6.4 if target<adaptation else 2.45
	adaptation = lerpf(adaptation,target,1.-exp(-dt*rate))
	driver.env.tonemap_exposure = [.80,.90,1.,1.1,1.2][driver.graphics.values[11]]*adaptation
