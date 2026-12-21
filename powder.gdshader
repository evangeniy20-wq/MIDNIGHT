shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
uniform sampler2D powder : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D grain : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform bool road = false;
uniform int detail = 2;

void fragment(){
	vec2 p = (UV-vec2(.5,0.))*8.;
	vec2 a = p*.274;
	vec2 b = mat2(vec2(.81,.59),vec2(-.59,.81))*p*.67;
	vec3 snow = texture(powder,a).rgb;
	if (detail>0) snow = mix(snow,texture(powder,b).rgb,.38);
	float density = clamp(snow.r*1.63,.48,1.);
	float wobble = .024*sin(p.y*.7854);
	float u = abs(p.x-wobble)-.905;
	float wear = smoothstep(.16,.76,snow.g);
	u += (wear-.5)*.045;
	float rut = road ? 1.-smoothstep(.128,.233,abs(u)) : 0.;
	float center = road ? 1.-smoothstep(1.65,3.8,abs(p.x)) : 0.;
	float fade = 1.-smoothstep(.15,.55,fwidth(p.y)*9.);
	float tread = fade*sin(6.283185*(p.y*9.+abs(u)*3.2));
	float ribs = fade*smoothstep(.76,.97,cos(u*146.));
	float imprint = (.46*tread-.36*ribs)*rut;
	vec3 n = texture(grain,a).xyz*2.-1.;
	vec3 fine = detail>0 ? texture(grain,b).xyz*2.-1. : vec3(0.);
	vec3 crystals = detail>1 ? texture(grain,p*2.35).xyz*2.-1. : vec3(0.);
	vec2 slope = n.xy*.73+fine.xy*.44+crystals.xy*.26;
	slope *= 1.-.53*rut;
	slope.y += .083*imprint;
	slope.x += .048*rut*sin(u*146.)*fade;
	slope.x -= .16*sign(p.x)*sign(u)*rut*(1.-rut)*4.;
	float ice = rut*smoothstep(.18,.78,wear+n.x*.25);
	AO = 1.-.21*rut-.12*(1.-density);
	AO_LIGHT_AFFECT = .48;
	NORMAL_MAP = vec3(.5+.5*slope,1.);
	float dust = smoothstep(.44,.67,crystals.x*crystals.y+fine.x*.25);
	float packed = (.15+.12*ribs-.075*tread+.09*(1.-wear))*rut;
	ALBEDO = vec3(.785,.84,.91)*mix(.62,1.,density)*(1.-packed-center*.135);
	ROUGHNESS = clamp(.8-.22*rut-.25*ice+.07*imprint-.42*dust,.19,.94);
	SPECULAR = .41+.15*rut;
	if (detail==2) {
		// A second, smoother lobe for the translucent crust in the tyre tracks.
		CLEARCOAT = .62*ice+.08*dust;
		CLEARCOAT_ROUGHNESS = .24+.17*wear;
	}
}
