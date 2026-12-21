extends Node3D
const LEVELS = ["Пустая дорога","Редкий","Обычный","Плотный"]
const LANES = [-5.62,-1.89,1.89,5.62]
const SPEED = [22.,31.,31.,22.]
var models = preload("res://vehicles.gd").new()
var rng = RandomNumberGenerator.new()
var cars = []
var cadence = 0.
var impacts = 0
var overtakes = 0
var cooldown = 0.
var rush = Vector2.ZERO
var pitch = 1.
var wake = 0.
var spray_time = 0.
var redness = 0.
var glare = 0.
var density = 2
var spacing = 93.

func clear():
	for a in cars: a.node.free()
	cars.clear()
	rush = Vector2.ZERO
	wake = 0.
	redness = 0.
	glare = 0.
	cooldown = 0.

func spawn(s,lane,kind=-1):
	if kind<0:
		kind = (rng.randi_range(0,3) if lane in [0,3] else rng.randi_range(0,1))
	var a = models.create(kind,rng.randi_range(0,7))
	if kind==2 and rng.randf()<.15: models.beacon(a)
	add_child(a.node)
	a.lane = lane
	a.dest = lane
	a.x = LANES[lane]
	a.s = s
	a.dir = 1 if lane>=2 else -1
	a.preferred = SPEED[lane]+rng.randf_range(-3.,4.)-(2. if kind>=2 else .0)
	a.v = a.preferred
	a.wait = rng.randf_range(1.,4.)
	a.signal_age = 0.
	a.turn = 0.
	a.slow = false
	cars.append(a)
	return a

func reset(d):
	clear()
	cadence = 0.
	rng.seed = 3064
	density = d.graphics.traffic
	if not d.highway or density==0: return
	spacing = [0.,171.,96.,61.][density]
	for i in 4:
		var first = [48.,28.,14.,36.][i]*(1.65 if density==1 else 1.)
		var s = first
		while s<332:
			spawn(d.s+s,i,([2,0,0,1][i] if s==first else -1))
			s += spacing*rng.randf_range(.8,1.26)
		s = first-spacing
		while s> -166:
			if s< -17: spawn(d.s+s,i)
			s -= spacing
	sync(d)

func populate(d):
	for i in range(cars.size()-1,-1,-1):
		var a = cars[i]
		var delta = a.s-d.s
		if delta< -187 or delta>367:
			a.node.free()
			cars.remove_at(i)
	for lane in 4:
		var front = -190.
		var back = 375.
		for a in cars:
			if a.lane==lane or a.dest==lane:
				front = maxf(front,a.s-d.s)
				back = minf(back,a.s-d.s)
		if front<352.-spacing: spawn(d.s+352.+rng.randf_range(-5.,9.),lane)
		if lane>=2 and back> -173.+spacing: spawn(d.s-174.,lane)

func leader(d,a):
	var gap = 500.
	var v = 50.
	for b in cars:
		if a==b or (a.lane!=b.lane and a.lane!=b.dest and a.dest!=b.lane and a.dest!=b.dest): continue
		var dist = (b.s-a.s)*a.dir
		if dist>0 and dist-a.half-b.half<gap:
			gap = dist-a.half-b.half
			v = b.v
	var ahead = (d.s-a.s)*a.dir
	if ahead>0 and (absf(d.offset-a.x)<a.width+1. or absf(d.offset-LANES[a.dest])<a.width+1.):
		if ahead-2.4-a.half<gap:
			gap = ahead-2.4-a.half
			v = d.speed*a.dir
	return Vector2(gap,v)

func safe(d,a,lane):
	if absf(d.offset-LANES[lane])<2.8 and absf(a.s-d.s)<30.+2.*absf(d.speed-a.v*a.dir): return false
	for b in cars:
		if b.lane!=lane and b.dest!=lane: continue
		var dist = (b.s-a.s)*a.dir
		var closing = (a.v-b.v)*signf(dist)
		if absf(dist)<a.half+b.half+17.+maxf(0.,closing)*3.: return false
	return true

func think(d,a):
	var ahead = leader(d,a)
	var aim = a.preferred
	if a.dest==a.lane and a.wait<=0. and a.dir>0:
		var passing = a.lane==3 and ahead.x<53. and ahead.y<aim-1.6 and a.half<3.
		var keep_right = a.lane==2 and ahead.x>65. and a.preferred<29.
		if (passing or keep_right) and safe(d,a,5-a.lane):
			a.dest = 5-a.lane
			a.signal_age = 0.
			if passing: overtakes += 1
			ahead = leader(d,a)
	if a.dest==2: aim = maxf(aim,29.)
	elif a.lane==3: aim = minf(aim,27.)
	var gap = maxf(0.,ahead.x-3.)
	var limit = sqrt(maxf(0.,ahead.y)*maxf(0.,ahead.y)+9.4*gap)
	aim = minf(aim,minf(limit,ahead.y+maxf(-15.,(gap-a.v*1.14)*.76)))
	a.aim = maxf(0.,aim)
	a.slow = a.v>a.aim+1.5 or (ahead.x<6. and a.v<1.)

func adaptive(d,target,center):
	for a in cars:
		if a.dir<0 or a.s<d.s: continue
		if minf(absf(a.x-center),absf(a.x-d.offset))>a.width+1.18 and absf(LANES[a.dest]-center)>1.: continue
		var available = a.s-d.s-2.48-a.half-4.8
		target = minf(target,maxf(0.,minf(a.v+(available-1.54*d.speed)*.68,sqrt(maxf(0.,a.v*a.v+9.*available)))))
	return target

func sensor(d,a):
	var dz = a.s-d.s
	var dx = a.x-d.offset
	var range_sq = dz*dz+dx*dx
	if range_sq>6400.: return
	var relative = d.speed-a.v*a.dir
	var falloff = 1./(1.+range_sq*.032)
	var pan = dx/sqrt(range_sq+2.)
	var noise = minf(1.,absf(relative)*.029+.1)*falloff
	if noise>rush.x+rush.y: pitch = clampf(343./(343.-relative*dz/sqrt(range_sq+1.)),.68,1.4)
	rush += Vector2(1.-pan,1.+pan)*noise*.5
	if dz>0:
		if a.dir>0:
			redness = maxf(redness,falloff*(1. if a.slow else .24))
			if absf(dx)<2. and dz<22.: wake = maxf(wake,(1.-dz/22.)*minf(1.,a.v/15.))
		else: glare = maxf(glare,1./(1.+range_sq*.006))
	var overlap = 2.37+a.half-absf(dz)
	if overlap<=0. or absf(dx)>=.95+a.width: return
	if overlap<1.23:
		d.s -= signf(dz)*(overlap+.08)
		if dz*relative>0:
			if a.dir<0:
				d.speed = -minf(4.,absf(relative)*.13)
				a.v = 0.
				a.aim = 0.
				a.slow = true
			else:
				var dv = .52*relative
				d.speed -= dv
				a.v = maxf(0.,a.v+dv)
	else:
		d.offset = clampf(a.x-signf(dx if dx!=0 else 1.)*(a.width+1.02),-7.5,7.5)
		d.yaw = -signf(dx)*.041
		if cooldown<=0: d.speed *= .78
	if cooldown<=0.:
		impacts += 1
		d.audio.impact = .32
		d.heave_v = -.6
		d.cruise = false
		cooldown = .63

func sync(d):
	for a in cars:
		var t = d.road.freeway.frame(d.road,a.s)
		a.node.transform = t.translated_local(Vector3(a.x,.019,0)).rotated_local(Vector3.UP,(PI if a.dir<0 else 0.)-a.turn)
		var dist = absf(a.s-d.s)
		if a.has("beacon"):
			a.beacon.visible = fmod(d.weather.age,1.08)<.17 or (fmod(d.weather.age,1.08)>.29 and fmod(d.weather.age,1.08)<.44)
		a.brake.visible = a.slow
		a.stop.visible = dist<51.
		a.stop.light_energy = 1.45 if a.slow else .31
		a.beam.visible = dist<100.
		a.spray.visible = dist<60. and a.v>8. and not d.road.freeway.tunnel(a.s)
		for j in 2: a.blink[j].visible = (a.dest-a.lane==2*j-1 and fmod(a.signal_age,.74)<.39)

func advance(d,dt):
	if density==0: return
	cooldown = maxf(0.,cooldown-dt)
	cadence -= dt
	if cadence<=0:
		cadence = .12
		populate(d)
		for a in cars: think(d,a)
	rush = Vector2.ZERO
	wake = 0.
	redness = 0.
	glare = 0.
	for a in cars:
		a.v = move_toward(a.v,a.aim,dt*(7.8 if a.slow else 2.2))
		a.s += dt*a.v*a.dir
		a.wait -= dt
		a.turn = 0.
		if a.dest!=a.lane:
			a.signal_age += dt
			var x = a.x
			a.x = lerpf(LANES[a.lane],LANES[a.dest],smoothstep(.72,3.98,a.signal_age))
			a.turn = clampf(atan2(a.x-x,maxf(dt*a.v,.01)),-.25,.25)
			if a.signal_age>=3.98:
				a.lane = a.dest
				a.wait = 5.
		sensor(d,a)
	spray_time += dt*wake*69.
	while spray_time>=1.:
		spray_time -= 1.
		d.cabin.screen.deposit(Vector3(rng.randf_range(-.74,.74),rng.randf_range(-.32,.19),0),rng.randf_range(.004,.012),true)
	sync(d)
