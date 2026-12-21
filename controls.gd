extends RefCounted

const TOP = ["wipers","rate","wash","lights","lamp","play","next","auto"]
const DIALS = ["temperature","fan","vents"]
const LOWER = ["left","defrost","hazard","rear","right"]
const LABELS = {
	"wipers":"Дворники","rate":"Скорость щёток","wash":"Омыватель","lights":"Свет фар",
	"lamp":"Плафон","play":"Музыка","next":"Следующий трек","auto":"Автопилот",
	"temperature":"Температура","fan":"Вентилятор","vents":"Направление обдува",
	"left":"Окно водителя","right":"Окно пассажира","defrost":"Обдув стекла",
	"rear":"Обогрев заднего стекла","hazard":"Аварийка","volume":"Громкость",
	"dimmer":"Подсветка приборов","quieter":"Тише","louder":"Громче","prev":"Предыдущий трек"
}
var d
var active = false
var previous = Vector2.ZERO
var spots = []
var pointers = []
var lamps = []
var signal_side = 0
var lit = false
var beat = 0.
var turned = false
var temperature = 22
var fan = 2
var vents = 1
var defrost = false
var rear = false
var rear_fog = .3
var dimmer = 2
var windows = [0.,0.]
var target = [0.,0.]
var window_motor = false
var info = ""
var timeout = 0.
var tick = 0

func bind(parent,point,key,radius):
	spots.append([parent,point,key,radius])

func setup(driver):
	d = driver
	for side in [-1,1]:
		var lamp = OmniLight3D.new()
		d.car.add_child(lamp)
		lamp.position = Vector3(side*.87,.74,-2.36)
		lamp.light_cull_mask = 13
		lamp.light_volumetric_fog_energy = .45
		lamp.light_color = Color("ff7e1b")
		lamp.omni_range = 4.7
		lamp.light_energy = 2.45
		lamp.visible = false
		lamps.append(lamp)
	update_panels()

func focus(value):
	if active==value: return
	active = value
	if active:
		previous = d.look
		d.look = Vector2(-.34,-.395)
		d.camera.fov = 55
	else:
		d.look = previous
		d.camera.fov = 63
	d.position_car()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if active or d.parked else Input.MOUSE_MODE_CAPTURED

func xy(spot):
	return d.camera.unproject_position(spot[0].to_global(spot[1]))

func radius(spot):
	var q = spot[0].to_global(spot[1])
	return maxf(13.,xy(spot).distance_to(d.camera.unproject_position(q+d.camera.global_basis.y*spot[3])))

func hit(pos):
	var best = -1
	var distance = 1.0
	for i in spots.size():
		var spot = spots[i]
		var r = xy(spot).distance_to(pos)/radius(spot)
		if r<distance:
			distance = r
			best = i
	return best

func status(key):
	var w = d.cabin.screen
	match key:
		"wipers": return w.mode_name()
		"rate": return ["Медленно","Обычно","Быстро"][w.rate]
		"wash": return "Стекло"
		"lights": return "Дальний" if d.high else "Ближний"
		"lamp": return state(d.cabin_lamp)
		"play": return "Выбрать" if d.tracks.is_empty() else ("Пауза" if d.stereo.stream_paused else "Играет")
		"auto": return state(d.cruise)
		"temperature": return "%d °C" % temperature
		"fan": return "Выкл." if fan==0 else "%d / 4" % fan
		"vents": return ["В ноги","В салон","На стекло"][vents]
		"left","right": return "Открыто" if target[int(key=="right")]>0. else "Закрыто"
		"defrost": return state(defrost)
		"rear": return state(rear)
		"hazard": return state(signal_side==2)
		"volume","louder","quieter": return "%d%%" % roundi(d.volume*100)
		"dimmer": return "%d%%" % (dimmer*25)
	return ""

func state(value):
	return "Вкл." if value else "Выкл."

func indicate(side):
	signal_side = 0 if side==signal_side else side
	turned = false
	lit = signal_side!=0
	beat = 0.
	tick += 1
	update_signals()

func update_signals():
	for i in 2:
		lamps[i].visible = lit and signal_side in [2,2*i-1]

func activate(key,step=1):
	var w = d.cabin.screen
	match key:
		"rate":
			w.set_rate(w.rate+step)
			d.save_wipers()
		"wash": w.wash()
		"wipers":
			if step==1: d.menu_action(5)
			else:
				w.set_mode(posmod(w.mode-1,3))
				d.save_wipers()
		"lights": d.menu_action(6)
		"lamp": d.menu_action(8)
		"play","next","prev":
			if d.tracks.is_empty():
				d.menu(true)
				d.menu_action(1)
				return
			if key=="play": d.menu_action(10)
			else:
				if key=="prev": d.track = posmod(d.track-2,d.tracks.size())
				d.next_song()
		"auto": d.menu_action(7)
		"temperature": temperature = clampi(temperature+step,16,28)
		"fan": fan = clampi(fan+step,0,4)
		"vents": vents = posmod(vents+step,3)
		"defrost": defrost = not defrost
		"rear": rear = not rear
		"hazard": indicate(2)
		"left","right":
			var i = int(key=="right")
			target[i] = 1.-target[i]
		"volume": d.menu_action(13 if step>0 else 12)
		"quieter": d.menu_action(12)
		"louder": d.menu_action(13)
		"dimmer":
			dimmer = clampi(dimmer+step,1,4)
			d.save_wipers()
		_: return
	tick += int(key!="hazard")
	info = LABELS[key]+"    "+status(key)
	timeout = 1.55
	update_panels()

func update_panels():
	var values = [(temperature-16.)/12.,fan*.25,vents*.5]
	for i in pointers.size():
		pointers[i].rotation.z = lerpf(2.29,-2.29,values[i])
	var intensity = dimmer*.25
	d.cabin.bounce.light_energy = [.021,.052,.109,.21][dimmer-1]
	d.cabin.inside.rear_lamp.light_energy = .076*intensity
	d.cabin.warm.light_energy = .058*intensity
	d.cabin.spill.light_energy = .032*intensity
	d.cabin.instruments.modulate = Color(intensity,intensity,intensity)
	d.cabin.radio.modulate = d.cabin.instruments.modulate
	d.cabin.orange.emission_energy_multiplier = .8*intensity

func advance(dt):
	timeout = maxf(0.,timeout-dt)
	if signal_side!=0:
		beat += dt
		if beat>=.39:
			beat -= .39
			tick += 1
			lit = not lit
			update_signals()
		if signal_side!=2:
			if d.steer*signal_side>.36: turned = true
			if turned and d.steer*signal_side<.085: indicate(signal_side)
	var inside = d.cabin.inside
	window_motor = false
	for i in 2:
		if windows[i]!=target[i]:
			windows[i] = move_toward(windows[i],target[i],dt*.63)
			window_motor = true
		var glass = inside.front_windows[i]
		glass.position.y = 1.34-.609*windows[i]
		glass.position.x = (2*i-1)*(.812+.075*windows[i])
	var ventilation = maxf(windows[0],windows[1])
	var heat = (temperature-13.)/15.*(fan*.25)*[.27,.83,1.36][vents]
	d.cabin.screen.climate = (1.55 if defrost else heat)+ventilation*.42
	rear_fog = clampf(rear_fog+dt*(.008-.12*int(rear)-.018*ventilation),0.,.82)
	inside.rear_glass.albedo_color = Color(.43,.51,.59,.058+rear_fog*.38)
