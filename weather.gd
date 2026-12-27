extends RefCounted
const NAMES = ["Лёгкий снег","Густой снег","Метель","Туман","Ясно","Северное сияние","Переменная","Дождь","Рассвет"]
const SNOW = [.35,1.,1.4,.15,0.,.04,0.,.81,.06]
const FOG = [1.,1.21,2.4,3.45,.42,.49,1.,1.02,.58]
const CYCLE = [0,1,2,1,3,7,4,5,8,4]
var index = 0
var mode = 0
var dawn = 0.
var age = 0.
var amount = .35
var density = 1.
var storm = 0.
var breeze = 0.

func choose(i,d):
	index = posmod(i,NAMES.size())
	age = 0.
	select(index if index!=6 else 0,d)

func select(i,d):
	d.planar.invalidate()
	mode = i
	d.road.freeway.asphalt.set_shader_parameter("rain",1. if mode==7 else 0.)
	d.flakes.material.set_shader_parameter("rain",mode==7)
	d.cabin.screen.rain = mode==7
	d.heavy_snow = mode in [1,2]
	d.env.sky.sky_material.set_shader_parameter("aurora",mode==5)
	d.env.sky.sky_material.set_shader_parameter("clear_sky",mode in [4,5])

func advance(dt,d):
	age += dt
	if index==6:
		var next = CYCLE[floori(age/86.)%CYCLE.size()]
		if next!=mode: select(next,d)
	dawn = move_toward(dawn,1. if mode==8 else 0.,dt*.057)
	d.env.sky.sky_material.set_shader_parameter("dawn",dawn)
	d.env.ambient_light_energy = .095+.26*dawn
	d.env.fog_light_color = Color("1c2c45").lerp(Color("ac857b"),dawn)
	d.moon.light_color = Color("8ba7d9").lerp(Color("ffcea0"),dawn)
	amount = move_toward(amount,SNOW[mode],dt*.22)
	density = move_toward(density,FOG[mode],dt*.31)
	storm = move_toward(storm,1. if mode==2 else 0.,dt*.18)
	breeze += dt*storm*(3.28+1.6*sin(age*.94))
	d.flakes.material.set_shader_parameter("gust",breeze)
	d.flakes.multimesh.visible_instance_count = roundi(lerpf(0.,5500.,amount/.35) if amount<=.35 else lerpf(5500.,13800.,minf(1.,(amount-.35)/.65)))
	d.cabin.screen.snowfall = 0. if d.highway and d.road.freeway.tunnel(d.s) else amount
	d.env.fog_density = (.0078 if d.env.volumetric_fog_enabled else .011)*density
	d.env.volumetric_fog_density = .0049*density
	if d.highway:
		d.env.fog_density *= .56
		d.env.volumetric_fog_density *= .46
	d.moon.light_energy = lerpf(.155,.06,smoothstep(.35,2.45,density))+.44*dawn
