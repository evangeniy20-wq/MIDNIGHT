extends SceneTree
# Offline material baker. Run from the project directory with Godot 4.8.
# Heights are in texels. All finite differences wrap across the tile edges.
const OUT = "res://textures/pbr/"
var failed = false

func field(n:int, frequency:float, key:int, cellular=false, rows=0) -> PackedByteArray:
	var noise = FastNoiseLite.new()
	noise.seed = key
	noise.frequency = frequency
	noise.fractal_octaves = 5
	noise.fractal_gain = .54
	if cellular:
		noise.noise_type = FastNoiseLite.TYPE_CELLULAR
		noise.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
		noise.cellular_distance_function = FastNoiseLite.DISTANCE_EUCLIDEAN
		noise.fractal_type = FastNoiseLite.FRACTAL_NONE
	var im = noise.get_seamless_image(rows if rows else n,n,false,false,.15)
	if rows: im.resize(n,n,Image.INTERPOLATE_CUBIC)
	return im.get_data()

func write_map(label:String,im:Image,lossy=false):
	if im.save_webp(OUT+label+".webp",lossy,.94)!=OK:
		push_error(label)
		failed = true

func bake(kind:String,n:int,key:int):
	var grit = field(n,.255,key)
	var ridges = field(n,.123,key+1,true)
	var clouds = field(n,.012,key+2)
	var detail = field(n,.077,key+3)
	var lines = field(n,.31,key+4,false,n/16)
	var height = PackedFloat32Array()
	height.resize(n*n)
	var base = Image.create_empty(n,n,false,Image.FORMAT_RGB8)
	var normal = Image.create_empty(n,n,false,Image.FORMAT_RGB8)
	var orm = Image.create_empty(n,n,false,Image.FORMAT_RGB8)
	var source = kind in ["snow","boards","trunk","vinyl"]
	if source:
		var file = {"snow":"powder","vinyl":"vinyl_diff"}.get(kind,kind)
		var data = FileAccess.get_file_as_bytes("res://textures/"+file+".webp")
		if base.load_webp_from_buffer(data)!=OK:
			failed = true
			return
		base.resize(n,n,Image.INTERPOLATE_LANCZOS)
	var rng = RandomNumberGenerator.new()
	rng.seed = key
	for i in n*n:
		var x:int = i%n
		var y:int = i/n
		var g:float = grit[i]/255.-.5
		var edge:float = ridges[i]/255.
		var c:float = clouds[i]/255.-.5
		var d:float = detail[i]/255.-.5
		var brush:float = lines[i]/255.-.5
		var fine:float = rng.randf()-.5
		var shade:float = 1.
		var ao:float = 1.
		var rough:float = .7
		var metal:float = 0.
		var h:float = 0.
		var hue = Color.WHITE
		match kind:
			"asphalt":
				# Broken aggregate protrudes from darker, smoother bitumen.
				var stone = smoothstep(.024,.23,edge+.17*g+.16*d)
				var pit = smoothstep(.19,.41,-g-.35*d)*(1.-stone)
				h = .59*stone+.54*g+.32*d+1.6*c-.72*pit+.14*fine
				shade = .196+.099*stone+.085*c+.11*g+.05*d+.075*fine-.068*pit
				hue = Color(.96,.986,1.034).lerp(Color(1.13,1.04,.94),smoothstep(.2,.48,d+g))
				rough = .44+.25*stone+.15*g+.13*fine+.18*pit
				ao = .81+.19*stone-.26*pit
			"concrete":
				var voids = smoothstep(.23,.39,-g-.44*d-.28*c)
				var lime = smoothstep(.11,.38,c+.3*d)
				h = .31*g+.22*d+.72*c+.15*brush-.94*voids+.095*fine
				shade = .44+.21*c+.14*d+.085*g+.062*fine-.14*voids+.045*lime
				hue = Color(1.034,1.016,.983)
				rough = .76+.22*d+.14*g+.13*voids-.1*lime
				ao = 1.-.44*voids
			"steel":
				var scuff = smoothstep(.18,.37,-brush+.17*g)
				var oxide = smoothstep(.21,.41,c+.39*d+.22*g)
				h = .088*brush-.11*scuff+.092*g+.35*oxide+.069*edge
				shade = .702+.11*edge+.23*brush-.17*oxide+.07*fine
				hue = Color(.964,.988,1.).lerp(Color(.78,.455,.259),oxide)
				rough = .31+.16*brush+.26*oxide+.16*scuff+.09*g
				metal = .93-.89*oxide
				ao = 1.-.13*scuff
			"paint":
				# Orange peel in the lacquer and flakes below it.
				var flake = smoothstep(.38,.57,fine+.41*g)
				h = .085*d+.051*g+.026*fine
				shade = .812+.08*d+.061*g+.15*flake
				rough = .257+.112*g+.083*d-.05*flake
				metal = .38+.44*flake+.068*d
			"snow":
				var crust = smoothstep(.53,.73,base.get_pixel(x,y).r)
				ao = .76+.24*crust
				rough = .59+.28*crust+.18*g+.14*d+.092*fine
			"trunk","boards","vinyl":
				var lum = base.get_pixel(x,y).get_luminance()
				var grain = lum-(.58 if kind=="vinyl" else .32)
				h = grain*(1.17 if kind=="vinyl" else 3.35)
				ao = 1.+minf(grain,0.)*.83
				rough = .73-grain*.51+.21*c+.11*g
		height[i] = h
		if not source: base.set_pixel(x,y,hue*shade)
		orm.set_pixel(x,y,Color(ao,rough,metal))
	if kind!="snow":
		for i in n*n:
			var x:int = i%n
			var y:int = i/n
			var l:float = height[y*n+(x+n-1)%n]
			var r:float = height[y*n+(x+1)%n]
			var u:float = height[((y+n-1)%n)*n+x]
			var b:float = height[((y+1)%n)*n+x]
			var v = Vector3(l-r,b-u,2.).normalized()
			normal.set_pixel(x,y,Color(.5+.5*v.x,.5+.5*v.y,.5+.5*v.z))
			var cavity = maxf(0.,(l+r+u+b)*.25-height[i])
			var packed = orm.get_pixel(x,y)
			packed.r *= 1.-minf(.31,cavity*.39)
			orm.set_pixel(x,y,packed)
		write_map(kind+"_nor_gl",normal)
	if kind!="vinyl": write_map(kind+"_orm",orm)
	if not source: write_map(kind+"_base",base,true)
	print("Baked ",kind," ",n)

func _initialize():
	DirAccess.make_dir_recursive_absolute(OUT)
	bake("asphalt",1024,73)
	bake("concrete",1024,821)
	bake("steel",512,502)
	bake("paint",512,267)
	bake("snow",1024,507)
	bake("boards",1024,325)
	bake("trunk",1024,811)
	bake("vinyl",1024,420)
	quit(int(failed))

