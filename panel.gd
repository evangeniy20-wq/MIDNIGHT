extends Control
var driver
var kind = 0
const AMBER = Color("ff9849")
const INK = Color("07090e")
const RIM = Color("1b2029")

func text_at(pos,caption,px,col=Color.WHITE,center=false):
	var font = ThemeDB.fallback_font
	if center: pos.x -= font.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x*0.5
	draw_string(font,pos,caption,HORIZONTAL_ALIGNMENT_LEFT,-1,px,col)

func dial(center,value,cap,divisions,unit):
	draw_circle(center,86,RIM)
	draw_circle(center,83,INK)
	for j in divisions*5+1:
		var ray = Vector2.UP.rotated(-2.27+4.54*j/(divisions*5))
		var major = j%5==0
		draw_line(center+ray*79,center+ray*(67 if major else 73),AMBER,2 if major else 1,true)
		if major: text_at(center+ray*54+Vector2(0,5),str(int(cap*j/(5*divisions))),13,AMBER,true)
	text_at(center+Vector2(0,29),unit,11,AMBER,true)
	var needle = Vector2.UP.rotated(-2.27+4.54*value/cap)
	draw_line(center-needle*9,center+needle*69,Color("ff5217"),3,true)
	draw_circle(center,7,RIM)

const CABIN = [5,43,44,6,7,8,42,9,10,11,12,14,45]
const MAIN = [0,46,1,2,15,3]
const ROUTES = [47,48,52,49,50,51]
const LEFT = 96
const WIDTH = 554
const ROW = 36
const FIRST_ROW = 227
const GRAPHICS_BASE = 60

func area(i):
	if i in MAIN: return Rect2(95,size.y*.424+MAIN.find(i)*62,403,53)
	if i in [47,48,52]: return Rect2(96,163+103*ROUTES.find(i),555,92)
	if i in [49,50,51]: return Rect2(96,476+(i-49)*55,555,52)
	if i in CABIN or i==13:
		var y_cabin = 167+CABIN.find(12 if i==13 else i)*51
		if i in [12,13]: return Rect2(506+(i-12)*75,y_cabin,69,46)
		return Rect2(95,y_cabin,555,49)
	if i>=GRAPHICS_BASE:
		var y_row = FIRST_ROW+((i-GRAPHICS_BASE)>>1)*ROW
		return Rect2(LEFT+WIDTH-(227 if i%2==0 else 47),y_row,47,ROW-1)
	if i>=16: return Rect2(LEFT+(i-16)*188,162,178,50)
	return Rect2(95,36,150,44)

func item_at(point):
	if driver.routes_open:
		for i in ROUTES+[4]:
			if area(i).has_point(point): return i
		return -1
	if driver.graphics_open:
		for i in [4,16,17,18]:
			if area(i).has_point(point): return i
		for i in driver.graphics.KEYS.size():
			var row = Rect2(LEFT,FIRST_ROW+i*ROW,WIDTH,ROW)
			if row.has_point(point): return GRAPHICS_BASE+i*2+int(not area(GRAPHICS_BASE+i*2).has_point(point))
		return -1
	for i in (CABIN+[4,13] if driver.settings_open else MAIN):
		if area(i).has_point(point): return i
	return -1

func action_row(index,title,value,hot):
	var r = area(index)
	if hot==index: draw_rect(r,Color("263544"))
	draw_line(r.end-Vector2(r.size.x,0),r.end,Color("303a44"))
	text_at(r.position+Vector2(12,32),title,21)
	var font = ThemeDB.fallback_font
	text_at(r.position+Vector2(540-font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,20).x,32),value,20,AMBER)

func _routes(hot):
	text_at(Vector2(102,68),"‹   Назад",21,AMBER if hot==4 else Color.WHITE)
	text_at(Vector2(96,138),"Маршрут",47)
	for i in [47,48,52]:
		var r = area(i)
		var selected = i==(52 if driver.urban else 47 if driver.highway else 48)
		draw_rect(r,Color("263544") if hot==i else Color("111d2a"))
		if selected: draw_rect(Rect2(r.position,Vector2(4,92)),AMBER)
		text_at(r.position+Vector2(20,37),"Домодедово" if i==52 else "Ночная трасса" if i==47 else "Зимний перевал",25,AMBER if selected else Color.WHITE)
		text_at(r.position+Vector2(20,70),"Зимний город    /    Свободная поездка" if i==52 else "61,4 км    /    Четыре полосы, тоннели, мосты" if i==47 else "32 км    /    Заснеженный лес, серпантины",18,Color("becada"))
		text_at(r.position+Vector2(490,51),"●" if selected else "›",23,AMBER)
	action_row(49,"Трафик на трассе",driver.traffic.LEVELS[driver.graphics.traffic],hot)
	action_row(50,"Скорость круиза",str(driver.graphics.limit)+" км/ч",hot)
	action_row(51,"Руки на руле",["Скрыты","Без перчаток","Кожаные перчатки"][driver.graphics.hands],hot)
	text_at(Vector2(102,681),"Смена маршрута начнёт новую поездку.",18,Color("bdcbd9"))
	text_at(Vector2(102,804),"© OpenStreetMap contributors  •  openstreetmap.org/copyright",15,Color("98a9bb"))
	if driver.urban:
		text_at(Vector2(102,716),"F1    Карта города     •     1–5    Выбор старта на карте",17,AMBER)
		text_at(Vector2(102,751),"Z    Мини-карта     •     R    Вернуться на старт",17,AMBER)
		return
	text_at(Vector2(102,716),"T    Трафик      •      V    Спорт      •      Z    Навигация",17,AMBER)
	text_at(Vector2(102,751),"C    Автопилот      •      <   >    Скорость круиза",17,AMBER)

func guidance():
	var s = fposmod(driver.s,6144.)
	var km = fposmod(driver.s,driver.road.path.size())*.001
	var next = "М-8"
	var dist = 6144.-s
	for poi in [[160,"АЗС"],[1088,"Тоннель"],[1888,"АЗС"],[2688,"Мост"],[4192,"АЗС"],[4672,"Тоннель"],[4992,"Город"]]:
		if poi[0]>s:
			dist = poi[0]-s
			next = poi[1]
			break
	return "М-8    %.1f км     ↑   %s   %d м" % [km,next,ceili(dist/10.)*10]

func _settings(hot):
	text_at(Vector2(102,68),"‹   Назад",21,AMBER if hot==4 else Color.WHITE)
	text_at(Vector2(98,132),"В салоне",43)
	action_row(5,"Дворники",driver.cabin.screen.mode_name(),hot)
	action_row(43,"Скорость щёток",driver.controls.status("rate"),hot)
	action_row(44,"Обдув стекла",driver.controls.status("defrost"),hot)
	action_row(6,"Свет фар","Дальний" if driver.high else "Ближний",hot)
	action_row(7,"Автопилот","Недоступен в городе" if driver.urban else "Вкл." if driver.cruise else "Выкл.",hot)
	action_row(8,"Плафон салона","Вкл." if driver.cabin_lamp else "Выкл.",hot)
	action_row(42,"Яркость приборов",driver.controls.status("dimmer"),hot)
	action_row(9,"Погода",driver.weather.NAMES[driver.weather.index],hot)
	action_row(45,"Кнопки на панели","Tab    ›",hot)
	action_row(10,"Музыка",("Выбрать" if driver.tracks.is_empty() else "Играть" if driver.stereo.stream_paused else "Пауза"),hot)
	action_row(11,"Следующий трек","›",hot)
	text_at(Vector2(107,area(12).position.y+32),"Громкость      %d%%" % roundi(driver.volume*100),21)
	for i in [12,13]:
		draw_rect(area(i),Color("35435a") if i==hot else Color("1b2939"))
		text_at(area(i).get_center()+Vector2(0,8),"−" if i==12 else "+",26,AMBER,true)
	action_row(14,"Режим экрана","В окно" if DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN else "На весь экран",hot)

func _graphics(hot):
	var g = driver.graphics
	var preset = g.selected()
	var muted = Color("b1c2d6")
	text_at(Vector2(102,68),"‹   Назад",21,AMBER if hot==4 else Color.WHITE)
	text_at(Vector2(94,132),"Настройки графики",43)
	if preset<0: text_at(Vector2(LEFT+WIDTH-65,65),"Свои настройки",16,AMBER,true)
	for j in 3:
		var r = area(16+j)
		draw_rect(r,AMBER if j==preset else Color("37495e") if hot==16+j else Color("172434"))
		text_at(r.get_center()+Vector2(0,7),g.PRESET_NAMES[j],21,INK if j==preset else Color.WHITE,true)
	for j in g.KEYS.size():
		var i = GRAPHICS_BASE+j*2
		var row = Rect2(LEFT,area(i).position.y,WIDTH,ROW)
		if hot==i or hot==i+1: draw_rect(row,Color("1d2c3b"))
		draw_line(row.end-Vector2(WIDTH,0),row.end,Color("303a44"))
		text_at(row.position+Vector2(8,25),g.TITLES[j],20)
		text_at(row.end-Vector2(113,11),g.OPTIONS[j][g.values[j]],19,AMBER,true)
		for arrow in [i,i+1]:
			var r = area(arrow)
			text_at(r.get_center()+Vector2(0,8),"‹" if arrow==i else "›",26,AMBER if arrow==hot else muted,true)
	text_at(Vector2(LEFT+6,839),"Изменения сохраняются автоматически" if g.saved else "Не удалось записать настройки на диск",17,muted if g.saved else AMBER)

func _console():
	var c = driver.controls
	var mouse = get_local_mouse_position()
	var hot = c.hit(mouse)
	for i in c.spots.size():
		var point = c.xy(c.spots[i])
		draw_circle(point,4,Color(.02,.025,.04,.68))
		draw_circle(point,2.1,AMBER if hot==i else Color("ecd3b0"))
		if i==hot:
			draw_arc(point,c.radius(c.spots[i]),0,TAU,48,AMBER,2,true)
	var caption = "Наведи курсор на кнопку"
	if hot>=0:
		var key = c.spots[hot][2]
		caption = c.LABELS[key]+"    "+c.status(key)
	elif c.timeout>0: caption = c.info
	var origin = Vector2(size.x/2.,size.y-93)
	draw_rect(Rect2(origin-Vector2(376,40),Vector2(752,97)),Color(.012,.021,.036,.89))
	text_at(origin,caption,24,AMBER,true)
	text_at(origin+Vector2(0,34),"ЛКМ    Выбрать     •     Колесо и ПКМ    Регулировать     •     Tab    К дороге",17,Color("d4dde5"),true)

func _draw():
	var w = size.x
	var h = size.y
	if kind==1:
		draw_rect(Rect2(0,0,w,h),Color("060709"))
		draw_set_transform(Vector2(640,240),0,Vector2(2.15,2.15))
		dial(Vector2(-96,-14),absf(driver.speed)*3.6,240,12,"km/h")
		dial(Vector2(96,-14),driver.rpm/1000,8,8,"1/min")
		for side in [-1,1]:
			var p = Vector2(side*232,-9)
			draw_arc(p,38,-2.8,-0.36,20,AMBER,2,true)
			for i in 11:
				var ray = Vector2.RIGHT.rotated(-2.8+0.244*i)
				draw_line(p+ray*31,p+ray*37,AMBER,1.3,true)
			draw_line(p,p+Vector2(side*9,-28),AMBER,2,true)
			text_at(p+Vector2(0,17),"°C" if side<0 else "L",11,AMBER,true)
		var gear = "AUTO" if driver.cruise else "R" if driver.speed<0 else "D"
		if (driver.highway or driver.urban) and driver.speed>=0:
			gear = str(driver.graphics.limit) if driver.cruise else ("S" if driver.sport else "D")+str(driver.gear)
			if driver.cruise: text_at(Vector2(97,21),"ACC",10,AMBER,true)
		text_at(Vector2(-97,41),"%03d" % roundi(absf(driver.speed)*3.6),21,AMBER,true)
		text_at(Vector2(97,41),gear,18,AMBER,true)
		text_at(Vector2(226,43),"%05.2f km" % ((driver.s if driver.urban else fposmod(driver.s,driver.road.path.size()))/1000),14,AMBER,true)
		if driver.controls.lit:
			for side in [-1,1]:
				if driver.controls.signal_side in [2,side]:
					var anchor = Vector2(side*27,-81)
					draw_line(anchor-Vector2(side*7,0),anchor+Vector2(side*7,0),Color.GREEN,4)
					for y in [-1,1]: draw_line(anchor+Vector2(side*7,0),anchor+Vector2(0,7*y),Color.GREEN,3)
		if driver.cabin.screen.mode==2: text_at(Vector2(0,-94),"WIPER",12,AMBER,true)
		if driver.high: text_at(Vector2(0,-55),"≡D",19,Color.SKY_BLUE,true)
		return
	if kind==2:
		draw_rect(Rect2(0,0,w,h),Color("271007"))
		var c = driver.controls
		var title = (driver.status if driver.status else "BMW    BUSINESS CD")
		if c.timeout>0: title = c.info
		text_at(Vector2(480,70),title,47 if title.length()<25 else 36,AMBER,true)
		if driver.urban:
			text_at(Vector2(480,134),driver.city.street.left(35),39,AMBER,true)
			return
		if driver.navigation and driver.highway:
			text_at(Vector2(480,135),guidance(),40,AMBER,true)
			return
		text_at(Vector2(480,138),"AUX   %02d%%      %d°C   %s     −12°C" % [roundi(driver.volume*100),c.temperature,"MAX" if c.defrost else "F"+str(c.fan)],38,AMBER,true)
		return
	if driver.graphics.values[12]:
		draw_rect(Rect2(w-140,24,112,42),Color(0,0,0,.62))
		text_at(Vector2(w-84,52),"%d FPS" % Engine.get_frames_per_second(),20,Color.WHITE,true)
	if driver.urban and driver.city.map_open:
		city_chart()
		return
	if not driver.parked:
		if driver.urban and driver.city.inset and not driver.controls.active: mini_chart()
		if driver.controls.active: _console()
		return
	for i in 155:
		draw_rect(Rect2(8*i,0,8,h),Color(0.012,0.026,0.05,0.95*(1-pow(i/155.0,2.4))))
	var active = item_at(get_local_mouse_position())
	if driver.routes_open:
		_routes(active)
		return
	if driver.graphics_open:
		_graphics(active)
		return
	if driver.settings_open:
		_settings(active)
		return
	text_at(Vector2(98,h*.174),"M I D N I G H T    /    0 . 1 4",18,AMBER)
	text_at(Vector2(88,h*.292),"ПОЛНОЧЬ",90)
	text_at(Vector2(98,h*.36),"Домодедово     /     Зимний город     /     BMW E39" if driver.urban else "Ночная трасса     /     61,4 км     /     BMW E39" if driver.highway else "Зимний перевал     /     32 км     /     BMW E39",19,Color("becada"))
	for i in MAIN:
		var r = area(i)
		draw_rect(r,AMBER if i==0 else Color("27384a") if active==i else Color("101a28"))
		text_at(r.position+Vector2(20,36),["Продолжить" if driver.s!=0 else "Начать поездку","Маршрут и трафик","Моя музыка","В салоне","Настройки графики","Выйти"][MAIN.find(i)],21,INK if i==0 else Color.WHITE)
		if i!=3: text_at(r.end-Vector2(42,19),"›",29,INK if i==0 else AMBER)
	text_at(Vector2(98,h-75),"WASD    Ехать     •     F1    Карта города     •     Z    Мини-карта     •     Esc    Меню" if driver.urban else "WASD    Ехать     •     C    Автопилот     •     Tab    Панель     •     Esc    Меню",17,Color("b8c2cd"))

func city_hit(p):
	for j in 5:
		if Rect2(85,263+j*73,474,64).has_point(p):return j
	return -1

func map_arrow(p):
	var v = Vector2.UP.rotated(driver.yaw)
	var n = v.orthogonal()
	draw_circle(p,16,Color("111923"))
	draw_colored_polygon(PackedVector2Array([p+v*14,p-v*10+n*10,p-v*6,p-v*10-n*10]),Color("66e8fd"))

func city_chart():
	var city = driver.city
	draw_rect(Rect2(Vector2.ZERO,size),Color("08121df8"))
	text_at(Vector2(96,82),"M I D N I G H T    /    0 1 4",17,AMBER)
	text_at(Vector2(93,157),"Домодедово",51)
	text_at(Vector2(96,202),city.street,24,Color("77def0"))
	text_at(Vector2(96,246),"ПЕРЕНЕСТИСЬ НА СТАРТ",16,Color("abbaCA"))
	var hot = city_hit(get_local_mouse_position())
	var center = Vector2(size.x*.664,size.y*.5)
	var scale_m = minf(size.y/9410.,(size.x-638.)/7900.)
	var axis = center-Vector2(0,1300)*scale_m
	draw_set_transform(axis,0,Vector2.ONE*scale_m)
	for i in 3:
		draw_multiline(city.preview_lines[i],[Color("213648"),Color("476178"),Color("adc0cd")][i],[1.,1.4,2.4][i]/scale_m,true)
	draw_set_transform(Vector2.ZERO)
	for j in 5:
		var p = Vector2(85,263+j*73)
		var selected = hot==j or city.start==j
		draw_rect(Rect2(p,Vector2(474,64)),Color("25384a") if selected else Color("122130"))
		text_at(p+Vector2(24,41),str(j+1),22,AMBER)
		text_at(p+Vector2(71,41),city.STARTS[j][0],23,AMBER if selected else Color.WHITE)
		var m = axis+city.STARTS[j][1]*scale_m
		if m.distance_to(axis+city.pos*scale_m)<31.:
			var tag = m+Vector2(-39.,14.)
			draw_line(m,tag,Color("d4e5ed"),1.5,true)
			m = tag
		draw_circle(m,14,AMBER if selected else Color("e6e9e9"))
		text_at(m+Vector2(0,6),str(j+1),16,INK,true)
	map_arrow(axis+city.pos*scale_m)
	text_at(Vector2(96,679),"Голубая стрелка показывает машину",19,Color("89def1"))
	text_at(Vector2(96,732),"F1   /   Esc    Вернуться к поездке",21,AMBER)
	text_at(Vector2(96,836),"© OpenStreetMap contributors  •  openstreetmap.org/copyright",15,Color("9dabb8"))

func mini_chart():
	var c = driver.city
	var origin = Vector2(size.x-176,size.y-181)
	draw_circle(origin,131,Color("071220e2"))
	draw_arc(origin,131,0,TAU,90,Color("718193"),2,true)
	var here = c.cell(c.pos)
	var known = {}
	for x in range(-10,11):
		for y in range(-10,11):
			for e in c.cells.get(here+Vector2i(x,y),[]):
				if known.has(e[0]) and known[e[0]]==e[1]:continue
				known[e[0]] = e[1]
				var a = (e[0]-c.pos)*.58
				var b = (e[1]-c.pos)*.58
				var u = (b-a).normalized()
				var along = a.dot(u)
				var h = a-u*along
				if h.length()>=126:continue
				var r = sqrt(126.*126.-h.length_squared())
				var lo = maxf(-r,along)
				var hi = minf(r,b.dot(u))
				if lo<hi:draw_line(origin+h+u*lo,origin+h+u*hi,Color("efae66") if e[6] else Color("7c90a2"),e[2]*1.09,true)
	map_arrow(origin)
	text_at(origin-Vector2(0,108),"С",15,Color.WHITE,true)
	text_at(origin+Vector2(0,155),c.street,18,Color.WHITE,true)
