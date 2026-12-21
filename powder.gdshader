shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
uniform sampler2D powder : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D grain : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform bool road = false;

void fragment(){
	vec2 p = (UV-vec2(.5,0.))*8.;
	vec2 a = p*.274;
	vec2 b = mat2(vec2(.81,.59),vec2(-.59,.81))*p*.67;
	vec3 snow = max(texture(powder,a).rgb,texture(powder,b).rgb);
	float density = clamp(snow.r*1.63,.48,1.);
	float wobble = .024*sin(p.y*.7854);
	float u = abs(p.x+wobble)-.905;
	float rut = road ? 1.-smoothstep(.128,.233,abs(u)) : 0.;
	float center = road ? 1.-smoothstep(1.65,3.8,abs(p.x)) : 0.;
	float tread = sin(6.283185*(p.y*9.+abs(u)*3.2));
	float ribs = smoothstep(.76,.97,cos(u*146.));
	float imprint = (.46*tread-.36*ribs)*rut;
	vec3 n = texture(grain,a).xyz*2.-1.;
	vec3 fine = texture(grain,b).xyz*2.-1.;
	vec3 crystals = texture(grain,p*2.35).xyz*2.-1.;
	vec2 slope = n.xy*.51+fine.xy*.32+crystals.xy*.19;
	slope *= 1.-.53*rut;
	slope.y += .083*imprint;
	slope.x += .048*rut*sin(u*146.);
	NORMAL_MAP = vec3(.5+.5*slope,1.);
	float dust = smoothstep(.44,.67,crystals.x*crystals.y+fine.x*.25);
	float packed = (.14+.12*ribs-.075*tread)*rut;
	ALBEDO = vec3(.785,.84,.91)*mix(.62,1.,density)*(1.-packed-center*.135);
	ROUGHNESS = clamp(.76-.29*rut+.07*imprint-.34*dust,.25,.93);
	SPECULAR = .43+.19*rut;
}
