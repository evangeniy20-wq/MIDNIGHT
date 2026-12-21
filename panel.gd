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

func area(i):
	var y = size.y*.49
	if i<4: return Rect2(95,y+i*66,372,56)
	if i==4: return Rect2(95,99,150,44)
	if i<11: return Rect2(95,226+(i-5)*65,513,60)
	if i==11: return Rect2(95,616,513,60)
	if i==14: return Rect2(95,746,513,60)
	return Rect2(464+(i-12)*75,681,69,60)

func item_at(point):
	for i in (range(4,15) if driver.settings_open else range(4)):
		if area(i).has_point(point): return i
	return -1

func action_row(index,title,value,hot):
	var r = area(index)
	if hot==index: draw_rect(r,Color("263544"))
	draw_line(r.end-Vector2(r.size.x,0),r.end,Color("303a44"))
	text_at(r.position+Vector2(12,39),title,21)
	var font = ThemeDB.fallback_font
	text_at(r.position+Vector2(498-font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,20).x,39),value,20,AMBER)

func _settings(hot):
	text_at(Vector2(102,131),"‹   Назад",21,AMBER if hot==4 else Color.WHITE)
	text_at(Vector2(98,201),"В салоне",43)
	action_row(5,"Дворники",driver.cabin.screen.mode_name(),hot)
	action_row(6,"Свет фар","Дальний" if driver.high else "Ближний",hot)
	action_row(7,"Автопилот","Вкл." if driver.cruise else "Выкл.",hot)
	action_row(8,"Подсветка салона","Вкл." if driver.cabin_lamp else "Выкл.",hot)
	action_row(9,"Снегопад","Густой" if driver.heavy_snow else "Лёгкий",hot)
	action_row(10,"Музыка",("Выбрать" if driver.tracks.is_empty() else "Играть" if driver.stereo.stream_paused else "Пауза"),hot)
	action_row(11,"Следующий трек","›",hot)
	text_at(Vector2(107,720),"Громкость      %d%%" % roundi(driver.volume*100),21)
	for i in [12,13]:
		draw_rect(area(i),Color("35435a") if i==hot else Color("1b2939"))
		text_at(area(i).get_center()+Vector2(0,8),"−" if i==12 else "+",26,AMBER,true)
	action_row(14,"Режим экрана","В окно" if DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN else "На весь экран",hot)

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
		text_at(Vector2(-97,41),"%03d" % roundi(absf(driver.speed)*3.6),21,AMBER,true)
		text_at(Vector2(97,41),gear,18,AMBER,true)
		text_at(Vector2(226,43),"%05.2f km" % (fposmod(driver.s,32000)/1000),14,AMBER,true)
		if driver.cabin.screen.mode==2: text_at(Vector2(0,-86),"WIPER",12,AMBER,true)
		if driver.high: text_at(Vector2(0,-55),"≡D",19,Color.SKY_BLUE,true)
		return
	if kind==2:
		draw_rect(Rect2(0,0,w,h),Color("271007"))
		text_at(Vector2(480,70),driver.status if driver.status else "BMW    BUSINESS CD",49,AMBER,true)
		text_at(Vector2(480,138),"AUX      %02d%%        −12°C" % roundi(driver.volume*100),38,AMBER,true)
		return
	if not driver.parked: return
	for i in 155:
		draw_rect(Rect2(8*i,0,8,h),Color(0.012,0.026,0.05,0.95*(1-pow(i/155.0,2.4))))
	var active = item_at(get_local_mouse_position())
	if driver.settings_open:
		_settings(active)
		return
	text_at(Vector2(98,h*.24),"M I D N I G H T    /    0 4",18,AMBER)
	text_at(Vector2(88,h*.37),"ПОЛНОЧЬ",90)
	text_at(Vector2(98,h*.43),"Зимний перевал     /     32 км     /     BMW E39",19,Color("becada"))
	for i in 4:
		var r = area(i)
		draw_rect(r,AMBER if i==0 else Color("27384a") if active==i else Color("101a28"))
		text_at(r.position+Vector2(20,36),["Продолжить" if driver.s!=0 else "Начать поездку","Моя музыка","В салоне","Выйти"][i],21,INK if i==0 else Color.WHITE)
		if i<3: text_at(r.end-Vector2(42,19),"›",29,INK if i==0 else AMBER)
	text_at(Vector2(98,h-75),"WASD    Ехать      •      C    Автопилот      •      Esc    Меню",17,Color("b8c2cd"))
