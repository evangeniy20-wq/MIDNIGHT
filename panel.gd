extends Control
var driver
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
	var shift = driver.look.x*430
	var base = Vector2(w*0.435+shift,h+driver.look.y*540)
	draw_colored_polygon(PackedVector2Array([Vector2.ZERO,Vector2(w*.13,0),Vector2(0,h*.79)]),INK)
	draw_colored_polygon(PackedVector2Array([Vector2(w,0),Vector2(w*.88,0),Vector2(w,h*.79)]),INK)
	draw_set_transform(base)
	draw_rect(Rect2(-3500,-190,7000,800),INK)
	draw_rect(Rect2(-3500,-206,7000,17),RIM)
	draw_colored_polygon(PackedVector2Array([Vector2(-388,-190),Vector2(-295,-286),Vector2(-175,-306),Vector2(165,-306),Vector2(285,-285),Vector2(380,-190)]),RIM)
	draw_rect(Rect2(-272,-274,544,260),INK)
	dial(Vector2(-96,-177),absf(driver.speed)*3.6,240,12,"km/h")
	dial(Vector2(96,-177),driver.rpm/1000,8,8,"1/min")
	for side in [-1,1]:
		var p = Vector2(side*222,-163)
		draw_arc(p,31,-2.8,-0.36,20,AMBER,2,true)
		draw_line(p,p+Vector2(side*9,-28),AMBER,2,true)
	var gear = "AUTO" if driver.cruise else "R" if driver.speed<0 else "D"
	text_at(Vector2(0,-78),"%s    %03d km/h    %05.2f km" % [gear,roundi(absf(driver.speed)*3.6),fposmod(driver.s,32000)/1000],15,AMBER,true)
	if driver.high: text_at(Vector2(0,-229),"≡D",19,Color.SKY_BLUE,true)
	draw_rect(Rect2(395,-186,426,182),RIM)
	for j in 8:
		draw_rect(Rect2(410,-179+j*8,395,5),INK)
	draw_rect(Rect2(440,-103,328,67),Color("29150e"))
	text_at(Vector2(604,-74),driver.status if driver.status else "BMW    BUSINESS CD",16,AMBER,true)
	text_at(Vector2(604,-49),"AUX     %02d%%     −12°C" % roundi(driver.volume*100),13,AMBER,true)
	for x in [417,792]: draw_circle(Vector2(x,-69),16,INK)
	draw_set_transform(base+Vector2(0,54),driver.steer*1.52)
	for i in 3:
		draw_arc(Vector2.ZERO,321-i*3,0,TAU,104,[Color.BLACK,Color("272b34"),Color("0c0e14")][i],60-i*8,true)
	for side in [-1,1]:
		draw_line(Vector2.ZERO,Vector2(306*side,-57),RIM,66,true)
		draw_line(Vector2.ZERO,Vector2(306*side,-57),INK,52,true)
	draw_circle(Vector2.ZERO,137,INK)
	draw_circle(Vector2(0,-68),35,RIM)
	draw_circle(Vector2(0,-68),32,Color.BLACK)
	text_at(Vector2(0,-87),"B M W",10,Color.WHITE,true)
	for i in 4:
		draw_arc(Vector2(0,-68),10,i*PI/2,(i+1)*PI/2,16,Color("408dcc") if i%2 else Color.WHITE,20,true)
	draw_set_transform(Vector2.ZERO)
	if not driver.parked: return
	for i in 120:
		draw_rect(Rect2(8*i,0,8,h),Color(0.01,0.03,0.07,0.92*(1-pow(i/120.0,1.8))))
	text_at(Vector2(98,h*.19),"M I D N I G H T    /    0 1",18,AMBER)
	text_at(Vector2(88,h*.32),"ПОЛНОЧЬ",90)
	text_at(Vector2(98,h*.38),"Зимний перевал     /     32 км     /     BMW E39",19,Color("becada"))
	var active = item_at(get_local_mouse_position())
	for i in 3:
		var p = Vector2(95,h*.45+i*66)
		draw_rect(Rect2(p,Vector2(340,56)),AMBER if i==0 else Color("27384a") if active==i else Color("101a28"))
		text_at(p+Vector2(20,36),["Продолжить" if driver.s!=0 else "Начать поездку","Моя музыка","Выйти"][i],21,INK if i==0 else Color.WHITE)
	text_at(Vector2(98,h-122),"WASD    Ехать      •      C    Автопилот      •      L    Фары      •      R    На дорогу",16)
	text_at(Vector2(98,h-89),"O    Треки      •      M    Пауза      •      N    Дальше      •      − / +    Громкость",16)
	text_at(Vector2(98,h-56),"Esc    Меню      •      F    Полный экран      •      ПКМ    Взгляд вперёд",16)
