extends RefCounted

# Synthesis runs in the same clock as the audio stream, independently of scene FPS.
const RATE = 22050.
const STEP = TAU/RATE
var impact = 0.
var passing = 0.
var echo = PackedFloat32Array()
var cursor = 0
var phase = 0.
var tick_phase = 0.
var motor_phase = 0.
var tick_level = 0.
var last_tick = 0
var rpm = 790.
var wind_l = 0.
var wind_r = 0.
var low = 0.
var grain = 0.
var gain = 0.
var noise = RandomNumberGenerator.new()
var frames = PackedVector2Array()

func render(d,count):
	frames.resize(count)
	if echo.is_empty(): echo.resize(2891)
	var flow = d.traffic.rush
	var doppler = STEP*124.*d.traffic.pitch
	var c = d.controls
	var glass = d.cabin.screen
	var motion = minf(1.,absf(d.speed)/31.)
	var shoulder = smoothstep(2.56,3.54,absf(d.offset))
	if d.highway: shoulder = smoothstep(7.,7.53,absf(d.offset))
	var tyre = sqrt(motion)*(.056+.095*shoulder)
	var fan = .010*(4 if c.defrost else c.fan)
	var breeze = .011+.10*motion*motion+.018*d.weather.storm
	var air_l = (breeze+fan)*(1.+2.5*c.windows[0])
	var air_r = (breeze+fan)*(1.+2.5*c.windows[1])
	var swish = minf(1.3,glass.blade_speed*.27)*(.041 if glass.wet<.2 else .028)
	var pump = .033 if glass.spray>0. else 0.
	var electric = .012 if c.window_motor else 0.
	var tick_hz = 1280. if c.lit else 887.
	if last_tick!=c.tick:
		tick_level = .115
		tick_phase = 0.
		last_tick = c.tick
	var drops = .079*d.cabin.screen.snowfall if d.cabin.screen.rain else 0.
	var target = 0. if d.parked else (.62 if d.stereo.playing and not d.stereo.stream_paused else 1.)
	var load_factor = .050+.026*motion+.021*clampf(d.accel/3.,0.,1.)
	for i in count:
		gain += (target-gain)*.003
		rpm += (d.rpm-rpm)*.0019
		phase = fmod(phase+STEP*rpm/60.,TAU)
		# Three ignition pulses per revolution in a four-stroke inline six.
		var engine = load_factor*(.29*sin(phase)+sin(3.*phase)+.4*sin(6.*phase+.28)+.15*sin(9.*phase))
		var l = noise.randf_range(-1.,1.)
		var r = noise.randf_range(-1.,1.)
		wind_l += .047*(l-wind_l)
		wind_r += .047*(r-wind_r)
		low += .015*(l+r-low)
		grain += .29*(r-grain)
		var crush = tyre*(low+(.21+absf(low))*grain)
		tick_phase = fmod(tick_phase+STEP*tick_hz,TAU)
		var relay = tick_level*(.72*sin(tick_phase)+.46*l)
		tick_level *= .993
		motor_phase = fmod(motor_phase+STEP*219.,TAU)
		var mechanisms = electric*sin(motor_phase)+pump*(.34*sin(motor_phase*2.)+.5*l)+swish*(grain+.21*r)
		var center = engine+crush+mechanisms+relay
		passing = fmod(passing+doppler,TAU)
		var whoosh = (.081*sin(passing)+.51*grain+.18*l)
		center += drops*(.21*r+l*pow(absf(l),26.))
		center += impact*(l+2.*low)+echo[cursor]*d.tunnel*.43
		impact *= .9988
		echo[cursor] = center
		cursor = (cursor+1)%echo.size()
		frames[i] = gain*(Vector2(center+air_l*wind_l,center+air_r*wind_r)+flow*whoosh)
	return frames
