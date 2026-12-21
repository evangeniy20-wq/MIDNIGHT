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

func item_at(point):
	for i in 3:
		if Rect2(95,size.y*0.45+i*66,340,56).has_point(point): return i
	return -1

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
		if driver.high: text_at(Vector2(0,-55),"≡D",19,Color.SKY_BLUE,true)
		return
	if kind==2:
		draw_rect(Rect2(0,0,w,h),Color("271007"))
		text_at(Vector2(480,70),driver.status if driver.status else "BMW    BUSINESS CD",49,AMBER,true)
		text_at(Vector2(480,138),"AUX      %02d%%        −12°C" % roundi(driver.volume*100),38,AMBER,true)
		return
	if not driver.parked: return
	for i in 120:
		draw_rect(Rect2(8*i,0,8,h),Color(0.01,0.03,0.07,0.92*(1-pow(i/120.0,1.8))))
	text_at(Vector2(98,h*.19),"M I D N I G H T    /    0 3",18,AMBER)
	text_at(Vector2(88,h*.32),"ПОЛНОЧЬ",90)
	text_at(Vector2(98,h*.38),"Зимний перевал     /     32 км     /     BMW E39",19,Color("becada"))
	var active = item_at(get_local_mouse_position())
	for i in 3:
		var p = Vector2(95,h*.45+i*66)
		draw_rect(Rect2(p,Vector2(340,56)),AMBER if i==0 else Color("27384a") if active==i else Color("101a28"))
		text_at(p+Vector2(20,36),["Продолжить" if driver.s!=0 else "Начать поездку","Моя музыка","Выйти"][i],21,INK if i==0 else Color.WHITE)
	text_at(Vector2(98,h-122),"WASD    Ехать      •      C    Автопилот      •      L    Фары      •      R    На дорогу",16)
	text_at(Vector2(98,h-89),"O    Треки      •      M    Пауза      •      N    Дальше      •      − / +    Громкость",16)
	text_at(Vector2(98,h-56),"Esc    Меню      •      F    Полный экран      •      ПКМ    Взгляд вперёд      •      Колесо и PgUp / PgDn    Посадка      •      B    Назад      •      I    Дворники",16)
