extends Node3D
# Offline local coordinates in metres, +X east, +Z south. OSM attribution in
# the route selector, map, and MAP_LICENSE.txt. All data is read locally.
const PBR = preload("res://pbr.gd")
const District = preload("res://district.gd")
const CELL = 24.
const TILE = 128.
const GRID = 384
const ORIGIN = Vector2i(192,160)
const STARTS = [
	["Площадь Ленина",Vector2(420.,445.),Vector2(-.059,-1.)],
	["Улица Кирова",Vector2(-486.,838.),Vector2(-.25,-1.)],
	["К станции",Vector2(468.,-21.),Vector2(1.,.254)],
	["Парк «Ёлочки»",Vector2(1022.,2161.),Vector2(.42,1.)],
	["Лунная улица",Vector2(-231.,2014.),Vector2(-.225,-1.)]]
var roads = []
var names = []
var cells = {}
var tiles = {}
var active = {}
var queue = []
var last = Vector2i(-200,-200)
var surface = ShaderMaterial.new()
var walls = ShaderMaterial.new()
var land: MeshInstance3D
var scene = District.new()
var pos = Vector2.ZERO
var street = ""
var start = 0
var map_open = false
var inset = false
var preview_lines = [PackedVector2Array(),PackedVector2Array(),PackedVector2Array()]

func cell(p):
	return Vector2i((p/CELL).floor())

func tile(p):
	return Vector2i((p/TILE).floor())

func prepare(driver):
	if not roads.is_empty(): return
	var bytes = FileAccess.get_file_as_bytes("res://domodedovo.bin")
	var data = JSON.parse_string(bytes.decompress_dynamic(12000000,FileAccess.COMPRESSION_GZIP).get_string_from_utf8())
	names = data.names
	for e in data.roads:
		var a = Vector2(e[0],e[1])
		var b = Vector2(e[2],e[3])
		var v = b-a
		var length_m = v.length()
		var way = [a,b,e[4],names[int(e[5])],v/length_m,int(e[6]),int(e[7])]
		roads.append(way)
		var level = 2 if e[7] else 1 if e[5] else 0
		preview_lines[level].append(a)
		preview_lines[level].append(b)
		var extent = Vector2.ONE*(e[4]+9.)
		var lo = cell(a.min(b)-extent)
		var hi = cell(a.max(b)+extent)
		for y in range(lo.y,hi.y+1):
			for x in range(lo.x,hi.x+1):
				var key = Vector2i(x,y)
				var p = (Vector2(key)+Vector2(.5,.5))*CELL
				if Geometry2D.get_closest_point_to_segment(p,a,b).distance_to(p)>26.+e[4]: continue
				if not cells.has(key): cells[key] = []
				cells[key].append(way)
	for group in ["blocks","trees","posts","crossings","stops"]:
		for item in data[group]:
			var p = Vector2(item[2][0],item[2][1])*.1 if group=="blocks" else Vector2(item[0],item[1])
			var key = tile(p)
			if not tiles.has(key): tiles[key] = {}
			if not tiles[key].has(group): tiles[key][group] = []
			tiles[key][group].append(item)
	surface.shader = preload("res://avenue.gdshader")
	PBR.bind_maps(surface,PBR.ASPHALT)
	surface.set_shader_parameter("snow",PBR.SNOW[0])
	surface.set_shader_parameter("snow_normal",PBR.SNOW[1])
	surface.set_shader_parameter("noise_tex",preload("res://finishes.gd").detail())
	surface.set_shader_parameter("concrete",PBR.CONCRETE[0])
	surface.set_shader_parameter("streets",road_lookup())
	walls.shader = preload("res://quarters.gdshader")
	PBR.bind_maps(walls,PBR.CONCRETE)
	walls.set_shader_parameter("boards",PBR.BOARDS[0])
	walls.set_shader_parameter("powder",PBR.SNOW[0])
	var plane = PlaneMesh.new()
	plane.size = Vector2(832,832)
	plane.subdivide_width = 831
	plane.subdivide_depth = 831
	land = MeshInstance3D.new()
	land.mesh = plane
	land.material_override = surface
	land.layers = 4
	land.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(land)
	scene.setup(driver.road)

func road_lookup():
	# First GRID² texels point at variable-length runs of segment pairs.
	var count = GRID*GRID
	for list in cells.values(): count += list.size()*2
	var image = Image.create_empty(1024,ceili(count/1024.),false,Image.FORMAT_RGBAF)
	image.fill(Color(0,0,0,0))
	var k = GRID*GRID
	for key in cells:
		var ptr = key+ORIGIN
		var i = ptr.y*GRID+ptr.x
		var first = k
		for e in cells[key]:
			image.set_pixel(k%1024,k>>10,Color(e[0].x,e[0].y,e[4].x,e[4].y))
			image.set_pixel((k+1)%1024,(k+1)>>10,Color(e[0].distance_to(e[1]),e[2],e[5],e[6]))
			k += 2
		image.set_pixel(i%1024,i>>10,Color(first,k,0,0))
	return ImageTexture.create_from_image(image)

func nearest(p):
	var best = 100000.
	var edge = []
	var point = Vector2.ZERO
	for e in cells.get(cell(p),[]):
		var q = Geometry2D.get_closest_point_to_segment(p,e[0],e[1])
		var depth = q.distance_to(p)-e[2]
		if depth<best:
			best = depth
			point = q
			edge = e
	return [best,edge,point]

func reset(d):
	var location = STARTS[start]
	var near = nearest(location[1])
	var direction = location[2].normalized()
	pos = near[2]+direction.orthogonal() * -minf(near[1][2]*.49,2.4)
	d.yaw = atan2(direction.x,-direction.y)
	street = near[1][3]
	map_open = false
	d.look = Vector2.ZERO

func travel(d,dt,gas,brake,hand,turn):
	scene.timing(dt)
	var v = d.speed
	var slow = .39+.0024*v*v
	if hand: v = move_toward(v,0.,dt*6.4)
	elif brake: v = move_toward(v,0. if v>.01 else -6.,dt*(8.2 if v>0 else 2.6))
	elif gas: v = minf(38.,v+dt*(4.7-slow))
	else: v = move_toward(v,0.,dt*slow)
	d.steer = lerpf(d.steer,turn,1.-exp(-dt*(6.7 if turn else 10.)))
	var limit = (3.4 if hand else 7.3)/maxf(4.,absf(v))
	d.spin = lerpf(d.spin,d.steer*signf(v)*minf(limit,absf(v)*.202),1.-exp(-dt*7.7))
	var angle = wrapf(d.yaw+d.spin*dt,-PI,PI)
	var forward = Vector2(sin(angle),-cos(angle))
	var dest = pos+forward*v*dt
	var near = nearest(dest)
	# Body contact slides along a snow bank. Never snap to a road heading,
	# so reversing, U turns and arbitrary junction choices remain possible.
	if near[0]>-.69:
		var normal = (dest-near[2]).normalized()
		dest -= normal*(near[0]+.69)
		var strike = normal.dot(forward)*signf(v)
		if strike>.12:
			if absf(v)*strike>2.5: d.audio.impact = .14
			v *= exp(-dt*strike*6.)
			if strike>.94: v = 0.
			else: angle -= signf(forward.cross(normal)*v)*dt*1.04
		if nearest(dest)[0]>.0: dest = pos
	near = nearest(dest)
	if not near[1].is_empty():
		street = near[1][3] if near[1][3] else "Местный проезд"
	d.offset = 3.92*smoothstep(-1.28,-.65,near[0])
	d.s += pos.distance_to(dest)
	pos = dest
	d.speed = v
	d.yaw = angle
	d.gear = 1+int(absf(v)>9.)+int(absf(v)>16.)+int(absf(v)>24.)+int(absf(v)>32.)
	d.rpm = lerpf(d.rpm,maxf(790.+600.*int(gas),absf(v)*[0.,410.,245.,160.,120.,93.][d.gear]),1.-exp(-dt*8.))

func stream(d):
	surface.set_shader_parameter("storm",d.weather.storm)
	surface.set_shader_parameter("rain",1. if d.weather.mode==7 else 0.)
	var key = tile(pos)
	land.position = Vector3(round(pos.x/16.)*16.,0.,round(pos.y/16.)*16.)
	if key==last:
		if not queue.is_empty(): build_tile(queue.pop_front())
		return
	var jump = (key-last).length_squared()>2
	last = key
	queue.clear()
	for k in active.keys():
		if maxi(absi(k.x-last.x),absi(k.y-last.y))>3:
			active[k].free()
			active.erase(k)
	for x in range(key.x-3,key.x+4):
		for z in range(key.y-3,key.y+4):
			var k = Vector2i(x,z)
			if active.has(k) or not tiles.has(k):continue
			if jump: build_tile(k)
			else: queue.append(k)

func build_tile(k):
	var node = Node3D.new()
	add_child(node)
	scene.build(node,tiles[k],walls,k)
	active[k] = node

func unload():
	for node in active.values():node.free()
	active.clear()
	queue.clear()
	last = Vector2i(-200,-200)
	map_open = false
	visible = false
