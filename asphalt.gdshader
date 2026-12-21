shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D grain : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D patches : repeat_enable, filter_linear_mipmap_anisotropic;

float stripe(float d,float w,float aa) {
	return 1.-smoothstep(w-aa,w+aa,abs(d));
}
void fragment() {
	vec2 p=UV;
	vec3 g=texture(grain,p*1.71).rgb*2.-1.;
	vec3 n=texture(grain,p*vec2(.7,.19)).rgb*2.-1.;
	float pools=texture(patches,p*vec2(.183,.091)).x;
	float water=smoothstep(.57,.84,pools+.17*n.x);
	float x=abs(p.x+.019*g.x);
	float aa=clamp(fwidth(p.x)*.55,.006,.12);
	float line=max(stripe(x-.135,.068,aa),stripe(x-7.45,.094,aa));
	float lane=stripe(x-3.77,.087,aa)*stripe(mod(p.y+6.,12.)-6.,2.,min(1.5,.04+fwidth(p.y)));
	float paint=clamp((lane+line)*(.86+.4*g.x+.14*n.y),0.,1.);
	float wear=smoothstep(.16,.35,abs(abs(mod(x,3.75)-1.875)-.84));
	float salt=smoothstep(7.56,8.9,x+.35*n.y+.12*g.x);
	vec3 tar=vec3(.044,.053,.065)*(.74+.29*wear+.31*g.x+.23*n.y+.34*pools);
	ALBEDO=mix(mix(tar,vec3(.68,.69,.66),paint),vec3(.45,.51,.6),salt);
	ROUGHNESS=clamp(.24+.09*wear-.13*water+.17*g.x+.19*paint+.37*salt,.1,.79);
	NORMAL_MAP=vec3(.5+(.21*g.xy+.083*n.xy)*(1.-.78*water),1.);
	SPECULAR=.55;
	CLEARCOAT=.34+.38*water;
	CLEARCOAT_ROUGHNESS=.14+.095*wear;
}
