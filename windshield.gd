extends Node3D
# All coordinates are local to the vehicle. The glass is inclined about X.
const ANGLE = 0.838
const CENTER = Vector3(0,1.357,-.912)
const COUNT = 780
const MAX_MARKS = 245
var loose = MultiMesh.new()
var spots = MultiMesh.new()
var flying = []
var marks = []
var amount = 0.0
enum Mode { OFF, AUTO, ON }
var mode = Mode.AUTO
var timer = 0.0
const PERIODS = [1.87,1.32,.81]
var rate = 1
var period = 1.32
var rain = false
var wet = 0.
var frost = .52
var fogging = .04
var spray = 0.
var spray_delay = 0.
var passes = 0
var deposition = 0.
var climate = .24
var snowfall = .35
var blade_speed = 0.
var last_angle = 0.
var automatic_lock = 0.
var moving_drops = 0
var glass_material
var cleared = 0.0
var cycles = 0
var mist = []
var blades = []
var rng = RandomNumberGenerator.new()
var hits = 0
var wipe_delay = -1.0

func make_batch(batch,n,texture):
	var quad = QuadMesh.new()
	var mat = StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_texture = texture
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.render_priority = 3
	quad.material = mat
	batch.mesh = quad
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_colors = true
	batch.instance_count = n
	batch.visible_instance_count = 0
	var obj = MultiMeshInstance3D.new()
	obj.layers = 2
	obj.multimesh = batch
	obj.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(obj)

func build(h):
	rng.seed = 827
	var im = Image.create(128,128,false,Image.FORMAT_RGBA8)
	var noise = FastNoiseLite.new()
	noise.frequency = .081
	for y in 128:
		for x in 128:
			var r = Vector2(x-64,y-64).length()/64
			var grain = noise.get_noise_2d(x,y)*.39 + rng.randf_range(-.135,.135)
			var a = smoothstep(.02,.4,.65-r+grain)
			var c = clampf(0.9+grain,0,1)
			im.set_pixel(x,y,Color(c,c,c,a))
	im.generate_mipmaps()
	var texture = ImageTexture.create_from_image(im)
	# A diffuse plume below the sharper particles.
	var haze = Image.create(64,64,false,Image.FORMAT_RGBA8)
	for y in 64:
		for x in 64:
			var r = Vector2(x-32,y-32).length()/32
			var fade = (1.0-smoothstep(.06,.98,r))*(.67+noise.get_noise_2d(x,y)*.25)
			haze.set_pixel(x,y,Color(.63,.71,.83,fade))
	for side in [-1,1]:
		var mat = StandardMaterial3D.new()
		mat.albedo_texture = ImageTexture.create_from_image(haze)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = Color(1,1,1,0)
		var quad = QuadMesh.new()
		quad.size = Vector2(1.54,1.13)
		var obj = h.place(self,quad,Vector3(side*.74,1.18,-1.55),mat)
		mist.append([obj,mat,side])
	make_batch(loose,COUNT,texture)
	make_batch(spots,MAX_MARKS,texture)
	var drops = ShaderMaterial.new()
	drops.shader = preload("res://drops.gdshader")
	drops.set_shader_parameter("powder",texture)
	drops.render_priority = 4
	spots.mesh.material = drops
	var glass = QuadMesh.new()
	glass.size = Vector2(1.64,.805)
	var shader = Shader.new()
	shader.code = """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;
uniform sampler2D instruments : source_color, filter_linear;
uniform sampler2D grain : repeat_enable;
uniform float swept = 0.;
uniform float ice = .52;
uniform float fogging = .04;
uniform float wet = 0.;
float blade(vec2 p,float x){
	vec2 q = vec2(x-p.x,p.y+.369);
	return (1.-smoothstep(.704,.735,length(q)))*smoothstep(.112,.14,length(q))*(1.-smoothstep(swept,swept+.016,atan(q.y,q.x)))*step(.001,q.y);
}
void fragment(){
	vec2 uv = UV;
	float edge = max(abs(uv.x-.5)*2., abs(uv.y-.5)*2.);
	vec2 xy = (uv-.5)*vec2(1.64,-.805);
	float wiped = max(blade(xy,-.056),blade(xy,.718));
	float cloud = texture(grain,uv*vec2(7.5,4.)).r;
	float frost = smoothstep(.98-.29*ice,1.10,edge+.118*cloud)*(1.-.84*wiped)*ice;
	float breath = fogging*(.28+.72*smoothstep(.15,.90,edge+cloud*.13));
	float arc = length(vec2(xy.x-(xy.x<-.04 ? -.056 : .718),xy.y+.369));
	float streak = wiped*wet*(.5+.25*sin(arc*730.)+.25*sin(arc*223.))*smoothstep(.15,.68,arc);
	vec2 reflected = (uv-vec2(.28,.778))*vec2(3.55,-4.75)+vec2(.5)+VIEW.xy*.18;
	float mask = (1.-smoothstep(.41,.5,abs(reflected.x-.5)))*(1.-smoothstep(.39,.5,abs(reflected.y-.5)));
	vec3 glow = texture(instruments,reflected).rgb*mask;
	float dust = texture(grain,uv*vec2(19.,9.)).r;
	float bead = texture(grain,uv*vec2(131.,63.)).r*pow(cloud,3.)*(1.-wiped);
	float fresnel = pow(1.-abs(dot(NORMAL,VIEW)),3.);
	ALBEDO = vec3(.085,.135,.205)+glow*.55+frost*.43+breath*.19+streak*.23;
	ALPHA = .012+.018*dust+.33*frost+.35*breath+.16*streak+.27*glow.r+.087*bead+.012*fresnel+.027*cloud*(1.-wiped);
}
"""
	var material = ShaderMaterial.new()
	material.shader = shader
	glass_material = material
	material.set_shader_parameter("instruments",h.instruments.get_viewport().get_texture())
	material.set_shader_parameter("grain",texture)
	h.place(self,glass,CENTER,material,Vector3(rad_to_deg(ANGLE),0,0))
	for x in [-.056,.718]:
		var arm = Node3D.new()
		add_child(arm)
		arm.position = CENTER+Vector3(x,-.369,.012).rotated(Vector3.RIGHT,ANGLE)
		arm.rotation.x = ANGLE
		var pivot = Node3D.new()
		arm.add_child(pivot)
		h.rod(pivot,Vector3.ZERO,Vector3(-.386,.027,.005),.006,h.rubber)
		h.box(pivot,Vector3(-.438,.04,0),Vector3(.581,.013,.01),h.black)
		h.rod(pivot,Vector3(-.446,.04,.008),Vector3(-.626,.04,.002),.004,h.trim)
		h.rod(pivot,Vector3(-.446,.04,.008),Vector3(-.249,.04,.002),.004,h.trim)
		h.box(pivot,Vector3(-.422,.038,.007),Vector3(.048,.019,.016),h.rubber)
		blades.append(pivot)

func set_mode(value):
	mode = value
	passes = 0
	spray_delay = 0.
	wipe_delay = -1.0
	if timer<=0 and mode==Mode.ON: wipe()

func toggle():
	set_mode(Mode.OFF if mode==Mode.ON else Mode.ON)

func mode_name():
	return ["Выкл.", "Авто", "Вкл."][mode]

func set_rate(value):
	var fraction = timer/period
	rate = posmod(value,3)
	period = PERIODS[rate]
	timer = fraction*period

func wash():
	# Two complete cleaning strokes, then honour the selected permanent mode.
	spray = .56
	spray_delay = .27
	passes = 2
	wet = 1.

func wipe():
	period = PERIODS[rate]
	timer = period
	wipe_delay = -1

func launch(side,intensity):
	# A fan of powder rises from the shoulder and breaks against the glass.
	var start = Vector3(side*rng.randf_range(.8,1.04),rng.randf_range(.37,.73),rng.randf_range(-2.39,-1.89))
	var target = Vector3(side*rng.randf_range(-.07,.77),rng.randf_range(-.37,.16+.22*intensity),0)
	var hit = CENTER+target.rotated(Vector3.RIGHT,ANGLE)
	var t = rng.randf_range(.16,.33)/(0.8+intensity*.56)
	var v = (hit-start)/t + Vector3.UP*4.9*t
	var radius = .006+.049*pow(rng.randf(),2.3)
	flying.append([start,v,t,target,radius])

func deposit(point,size,water=false):
	if marks.size()>=MAX_MARKS: return
	var life = rng.randf_range(3.,7.)
	# Glass coordinates, diameter, remaining life, thaw, downward velocity, wind phase.
	marks.append([point,size,life,1. if water else 0.,0.,rng.randf()*TAU])

func weather(dt,speed):
	automatic_lock = maxf(0.,automatic_lock-dt)
	wet = maxf(0.,wet-dt*.24)
	frost = clampf(frost+dt*(.009+.01*snowfall-.061*climate),.0,1.)
	fogging = clampf(fogging+dt*(.014-.074*climate),0.,.9)
	if rain:
		frost = maxf(0.,frost-dt*.17)
		if snowfall>0.: wet = maxf(wet,.38)
	deposition += dt*snowfall*(18.+absf(speed)*2.6 if rain else 1.9+absf(speed)*.95)
	while deposition>=1.:
		deposition -= 1.
		deposit(Vector3(rng.randf_range(-.79,.79),rng.randf_range(-.32,.365),0.),rng.randf_range(.003,.012),rain)
	if spray>0.:
		spray -= dt
		for i in ceili(250.*dt):
			var k = rng.randf()
			var x = rng.randf_range(-.17,.17)*(.5+k)+(.31 if rng.randf()>.5 else -.41)
			deposit(Vector3(x,-.34+k*.56,0.),rng.randf_range(.004,.016),true)
	if spray_delay>0.:
		spray_delay = maxf(0.,spray_delay-dt)
	if spray_delay<=0. and passes>0 and timer<=0.:
		passes -= 1
		wipe()

func advance(dt,offset,speed):
	weather(dt,speed)
	var intensity = smoothstep(2.62,3.8,absf(offset))*smoothstep(1.6,13.0,speed)
	for entry in mist:
		var ratio = intensity if signf(offset)==entry[2] else 0.0
		var strength = lerpf(entry[1].albedo_color.a,ratio*.72,1.0-exp(-dt*9))
		entry[1].albedo_color = Color(1,1,1,strength)
		entry[0].position.y = 1.03+.47*strength
		entry[0].rotation.z += entry[2]*dt*.82
	amount += dt*intensity*1220
	while amount>=1:
		if flying.size()<COUNT: launch(signf(offset),intensity)
		amount -= 1
	for i in range(flying.size()-1,-1,-1):
		var f = flying[i]
		f[0] += f[1]*dt+Vector3.DOWN*4.9*dt*dt
		f[1].y -= 9.8*dt
		f[2] -= dt
		if f[2]<=0:
			hits += 1
			if marks.size()<MAX_MARKS and rng.randf()<.34:
				deposit(f[3],f[4]*rng.randf_range(.65,1.52))
				if mode==Mode.AUTO and wipe_delay<0 and timer<=0: wipe_delay = .68
			flying.remove_at(i)
	loose.visible_instance_count = flying.size()
	for i in flying.size():
		var f = flying[i]
		loose.set_instance_transform(i,Transform3D(Basis.IDENTITY.scaled(Vector3(f[4],f[4]*1.4+.004,1)),f[0]))
		loose.set_instance_color(i,Color(.78,.85,.94,.65))
	if mode==Mode.AUTO and timer<=0 and wipe_delay<0 and automatic_lock<=0 and marks.size()>24: wipe_delay = .68
	if mode==Mode.AUTO and wipe_delay>=0:
		wipe_delay -= dt
		if wipe_delay<=0: wipe()
	if timer>0:
		timer -= dt
		if timer<=0:
			cycles += 1
			automatic_lock = 2.5
			if mode==Mode.ON: timer += period
			else: timer = 0.0
	var angle = .685*(1.0-cos(TAU*timer/period))
	blade_speed = absf(angle-last_angle)/maxf(dt,.001)
	if blade_speed>.1: wet = maxf(wet,minf(.5,marks.size()*.024))
	cleared = maxf(angle,cleared-dt*.032)
	glass_material.set_shader_parameter("ice",frost)
	glass_material.set_shader_parameter("wet",wet)
	glass_material.set_shader_parameter("fogging",fogging)
	glass_material.set_shader_parameter("swept",cleared)
	for blade in blades: blade.rotation.z = -angle
	moving_drops = 0
	for i in range(marks.size()-1,-1,-1):
		var m = marks[i]
		m[2] -= dt
		m[3] = minf(1.,m[3]+dt*(.39+climate*.94))
		if m[3]>.66:
			moving_drops += 1
			m[4] = move_toward(m[4],clampf(m[1]*9.-.032,.003,.22),dt*.18)
			m[0].y -= m[4]*dt*(1.-smoothstep(13.,48.,absf(speed))*1.64)
			m[0].x += dt*m[4]*(.16*sin(m[5]+m[0].y*63.)+.032*absf(speed)*m[0].x)
		for x in [-.056,.718]:
			var q = Vector2(x-m[0].x,m[0].y+.369)
			if (timer>0 or last_angle>0) and q.length()>.12 and q.length()<.744 and q.x>0:
				if q.angle()>=minf(angle,last_angle)-.01 and q.angle()<=maxf(angle,last_angle)+.14:
					m[2] = 0.
		if m[2]<=0 or m[0].y<-.385 or m[0].y>.391 or absf(m[0].x)>.806: marks.remove_at(i)
	last_angle = angle
	spots.visible_instance_count = marks.size()
	for i in marks.size():
		var m = marks[i]
		var point = CENTER+(m[0]+Vector3(0,0,.005)).rotated(Vector3.RIGHT,ANGLE)
		var size = m[1]*lerpf(1.,.51,m[3])
		var rot = Basis(Vector3.RIGHT,ANGLE).scaled_local(Vector3(size,size*(1.+m[4]*3.),1.))
		spots.set_instance_transform(i,Transform3D(rot,point))
		spots.set_instance_color(i,Color(m[3],1.,1.,minf(1.,m[2])))
