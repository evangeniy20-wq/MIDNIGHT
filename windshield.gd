extends Node3D
# All coordinates are local to the vehicle. The glass is inclined about X.
const ANGLE = 0.838
const CENTER = Vector3(0,1.357,-.912)
const COUNT = 780
const MAX_MARKS = 104
var loose = MultiMesh.new()
var spots = MultiMesh.new()
var flying = []
var marks = []
var amount = 0.0
enum Mode { OFF, AUTO, ON }
var mode = Mode.AUTO
var timer = 0.0
const PERIOD = 1.32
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
	var glass = QuadMesh.new()
	glass.size = Vector2(1.64,.805)
	var shader = Shader.new()
	shader.code = """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;
uniform sampler2D instruments : source_color, filter_linear;
uniform sampler2D grain : repeat_enable;
uniform float swept = 0.;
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
	float frost = smoothstep(.82,1.06,edge+.085*cloud)*(1.-.84*wiped);
	vec2 reflected = (uv-vec2(.28,.778))*vec2(3.55,-4.75)+vec2(.5)+VIEW.xy*.18;
	float mask = (1.-smoothstep(.41,.5,abs(reflected.x-.5)))*(1.-smoothstep(.39,.5,abs(reflected.y-.5)));
	vec3 glow = texture(instruments,reflected).rgb*mask;
	float dust = texture(grain,uv*vec2(19.,9.)).r;
	float bead = texture(grain,uv*vec2(131.,63.)).r*pow(cloud,3.)*(1.-wiped);
	float fresnel = pow(1.-abs(dot(NORMAL,VIEW)),3.);
	ALBEDO = vec3(.085,.135,.205)+glow*.55+frost*.25;
	ALPHA = .012+.018*dust+.20*frost+.27*glow.r+.087*bead+.012*fresnel+.027*cloud*(1.-wiped);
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
	wipe_delay = -1.0
	if timer<=0 and mode==Mode.ON: wipe()

func toggle():
	set_mode(Mode.OFF if mode==Mode.ON else Mode.ON)

func mode_name():
	return ["Выкл.", "Авто", "Вкл."][mode]

func wipe():
	timer = PERIOD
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

func advance(dt,offset,speed):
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
				marks.append([f[3],f[4]*rng.randf_range(.65,1.52),rng.randf_range(1.8,4.2),rng.randf()*TAU])
				if mode==Mode.AUTO and wipe_delay<0 and timer<=0: wipe_delay = .68
			flying.remove_at(i)
	loose.visible_instance_count = flying.size()
	for i in flying.size():
		var f = flying[i]
		loose.set_instance_transform(i,Transform3D(Basis.IDENTITY.scaled(Vector3(f[4],f[4]*1.4+.004,1)),f[0]))
		loose.set_instance_color(i,Color(.78,.85,.94,.65))
	if mode==Mode.AUTO and timer<=0 and wipe_delay<0 and marks.size()>8: wipe_delay = .68
	if mode==Mode.AUTO and wipe_delay>=0:
		wipe_delay -= dt
		if wipe_delay<=0: wipe()
	if timer>0:
		timer -= dt
		if timer<=0:
			cycles += 1
			timer = timer+PERIOD if mode==Mode.ON else 0.0
	var angle = .685*(1.0-cos(TAU*timer/PERIOD))
	cleared = maxf(angle,cleared-dt*.032)
	glass_material.set_shader_parameter("swept",cleared)
	for blade in blades: blade.rotation.z = -angle
	for i in range(marks.size()-1,-1,-1):
		var m = marks[i]
		m[2] -= dt
		m[0].y -= .025*dt
		for x in [-.056,.718]:
			var q = Vector2(x-m[0].x,m[0].y+.369)
			if timer>0 and q.length()<.765 and q.angle()<angle+.08 and q.x>0: m[2]=0
		if m[2]<=0 or m[0].y<-.385: marks.remove_at(i)
	spots.visible_instance_count = marks.size()
	for i in marks.size():
		var m = marks[i]
		var point = CENTER+(m[0]+Vector3(0,0,.005)).rotated(Vector3.RIGHT,ANGLE)
		var rot = Basis(Vector3.RIGHT,ANGLE)*Basis(Vector3.BACK,m[3])
		spots.set_instance_transform(i,Transform3D(rot.scaled(Vector3.ONE*m[1]),point))
		spots.set_instance_color(i,Color(.67,.75,.88,.68*minf(1,m[2])))
