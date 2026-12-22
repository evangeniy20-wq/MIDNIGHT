shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D pattern : repeat_enable,filter_linear_mipmap_anisotropic;
uniform float rain = 0.;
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
	vec3 stone=texture(pattern,p*vec2(.5,.5)).rgb;
	vec3 mineral=texture(pattern,p*vec2(2.,2.)).rgb;
	vec3 repaired=texture(pattern,p*vec2(.078125,.046875)).rgb;
	float water=clamp(smoothstep(.57,.84,pools+.17*n.x)+rain*.54,0.,1.);
	float fracture=1.-smoothstep(.0,.017+fwidth(p.x)*.056,repaired.g);
	fracture*=smoothstep(.41,.64,stone.r)*(1.-smoothstep(.025,.16,fwidth(p.y)));
	float tarline=abs(abs(p.x)-5.49-.55*(repaired.r-.52)-.33*sin(p.y*.392699));
	float patch=(1.-smoothstep(.013,.035+fwidth(p.x),tarline))*smoothstep(.48,.62,repaired.r);
	float fissure=max(fracture,patch);
	float x=abs(p.x+.019*g.x);
	float aa=clamp(fwidth(p.x)*.55,.006,.12);
	float line=max(stripe(x-.135,.068,aa),stripe(x-7.45,.094,aa));
	float lane=stripe(x-3.77,.087,aa)*stripe(mod(p.y+6.,12.)-6.,2.,min(1.5,.04+fwidth(p.y)));
	float paint=clamp((lane+line)*(.86+.4*g.x+.14*n.y),0.,1.);
	float chips=smoothstep(.71,.91,stone.g+.24*mineral.g);
	paint*=1.-.6*chips-.32*fissure;
	float wear=smoothstep(.16,.35,abs(abs(mod(x,3.75)-1.875)-.84));
	float salt=smoothstep(7.56,8.9,x+.35*n.y+.12*g.x);
	vec3 tar=vec3(.044,.053,.065)*(.74+.29*wear+.31*g.x+.23*n.y+.34*pools);
	tar*=(.73+.37*stone.r+.29*mineral.b+.19*mineral.g)*(1.-.57*fissure-.21*rain);
	tar+=vec3(.039)*smoothstep(.81,.95,mineral.g);
	ALBEDO=mix(mix(tar,vec3(.68,.69,.66),paint),vec3(.45,.51,.6),salt);
	ROUGHNESS=clamp(.24+.09*wear-.13*water+.17*g.x+.19*paint+.37*salt-.064*fissure,.1,.79);
	NORMAL_MAP=vec3(.5+(.21*g.xy+.083*n.xy+.071*(mineral.gb-.5))*(1.-.78*water),1.);
	SPECULAR=.41;
	CLEARCOAT=.18+.31*water;
	CLEARCOAT_ROUGHNESS=.24+.095*wear;
}
