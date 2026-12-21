shader_type spatial;
render_mode cull_disabled, skip_vertex_transform, diffuse_lambert_wrap, specular_disabled;
uniform bool rain=false;
uniform float elapsed = 0.0;
uniform float gust = 0.;
uniform vec3 velocity = vec3(0.);
varying float opacity;
varying float exposure;

// Wrap a field of independent world-space flakes. The car moves through it,
// so a change of heading never makes the entire storm turn with the driver.
void vertex() {
	vec4 seed = INSTANCE_CUSTOM;
	float phase = seed.x*182. + elapsed*(.55+seed.y);
	vec3 fall = vec3(.38,-.72-seed.w*.85,-.16);
	if (rain) fall=vec3(.53,-11.-seed.w*6.,-.27);
	vec3 cell = vec3(42.,12.,42.);
	vec3 drift = fall*elapsed+vec3(gust,0.,-.45*gust)+vec3(sin(phase)*.24,0.,cos(phase)*.15);
	vec3 delta = mod(seed.xyz*cell+drift-CAMERA_POSITION_WORLD,cell)-.5*cell;
	vec3 eye = mat3(VIEW_MATRIX)*delta;
	float z = max(.01,-eye.z);
	float radius = .004+.014*seed.w*seed.w;
	if (rain) radius*=.23;
	vec3 relative = mat3(VIEW_MATRIX)*(fall-velocity);
	vec2 streak = relative.xy+relative.z*eye.xy/z;
	float blur = min(.085,length(streak)*.0032);
	if (rain) blur+=.112;
	vec2 axis = normalize(streak+vec2(.0001));
	vec2 cross_axis = vec2(axis.y,-axis.x);
	VERTEX = eye + vec3(cross_axis*VERTEX.x*radius*2. + axis*VERTEX.y*(radius*2.+blur),0.);
	NORMAL = vec3(0.,0.,1.);
	opacity = smoothstep(2.15,3.8,z)*(1.-smoothstep(15.,20.85,length(delta)));
	exposure = rain?.42:radius/(radius+.24*blur);
}
void fragment() {
	vec2 p = UV*2.-1.;
	float soft = 1.-smoothstep(.06,1.,dot(p,p));
	ALBEDO = vec3(.77,.85,.98);
	EMISSION = vec3(.11,.15,.22);
	ROUGHNESS = 1.;
	ALPHA = soft*opacity*(.33+.52*exposure);
}
