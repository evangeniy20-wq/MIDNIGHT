shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

#define NORMAL_ONLY
#include "res://pbr.gdshaderinc"
uniform float side = 1.;
uniform bool leather = false;
uniform vec3 bend = vec3(0.);
uniform sampler2D leather_diffuse : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D hide : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D pores : repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 mm;
varying vec3 surface_dir;

void vertex(){
	mm = VERTEX * vec3(1000.*side,1000.,1000.);
	surface_dir = NORMAL * vec3(side,1.,1.);
	float t=clamp((VERTEX.z-.037)/.074,0.,1.);
	VERTEX += bend*t*t*(3.-2.*t);
	NORMAL.z -= dot(bend,NORMAL)*(6.*t*(1.-t)/.074);
	NORMAL = normalize(NORMAL);
	if(leather) VERTEX += NORMAL*.0018;
}
float line(float d,float w,float aa){
	return 1.-smoothstep(w-aa,w+aa,abs(d));
}
void fragment(){
	vec3 p=mm;
	vec3 n=normalize(surface_dir);
	vec2 uv=vec2(p.x-.54*p.z,p.y+.32*p.z);
	float aa=clamp(length(fwidth(uv))*.34,.2,3.);
	vec2 leather_uv=uv*.007;
	vec2 fine = texture(hide,leather ? leather_uv : uv*.015).rg-.5;
	float grain = texture(pores,leather ? leather_uv : uv*.019).r;
	vec3 bumped=mapped_normal(NORMAL,VERTEX,uv,fine*(leather ? .97 : .12));
	float variation = texture(pores,uv*.0043).r;
	float knuckles=exp(-pow(abs(p.z-14.)*.05,2.))*smoothstep(24.,38.,p.x);
	float thumb=1.-smoothstep(-15.,-.2,p.x);
	float joint=exp(-pow(abs(p.y-25.)*.23,2.))*thumb;
	float cut=sin(p.y*.38+p.x*.15)*.46;
	float wrinkles = line(p.z-13.+cut,1.,aa)*knuckles + line(p.y-25.+cut+.17*p.x,1.,aa)*thumb;
	float hollow=1.-smoothstep(19.,33.,length(p.xz));
	float edge=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);
	if(leather){
		vec2 seam_uv=vec2(p.x-.26*p.z+.23*p.y,p.y+.53*p.z);
		float seam=line(seam_uv.x-12.,.67,aa)*smoothstep(18.,37.,p.z);
		float stitches=seam*(.51+.48*sin(seam_uv.y*1.16));
		float hole=length(fract(uv*.223)-.5);
		float holes=(1.-smoothstep(.1,.26,hole))*smoothstep(18.,31.,p.x)*(1.-smoothstep(1.,2.,aa));
		vec3 dye=mix(vec3(.042,.027,.02),vec3(.118,.071,.043),smoothstep(6.,46.,p.x));
		float pebble=dot(texture(leather_diffuse,leather_uv).rgb,vec3(.4,.5,.1));
		ALBEDO=dye*clamp(.72+pebble*12.,.43,2.4)*(1.-.62*holes-.25*wrinkles)+vec3(.19,.109,.063)*stitches;
		ROUGHNESS=clamp(.12+.61*grain+.2*holes,.24,.93);
		SPECULAR=.46;
	} else {
		// Capillary colour around the joints, the thumb nail and the wrist crease.
		float veins=line(p.x-28.+3.1*sin(p.z*.134)+.26*p.y,.95,aa+1.)*smoothstep(36.,63.,p.z);
		float fold=line(p.z-77.+.16*p.x+.63*sin(p.y*.22),.73,aa);
		vec3 skin=mix(vec3(.51,.255,.148),vec3(.54,.18,.102),clamp(.65*knuckles+.51*joint+.16*thumb,0.,1.));
		skin *= .865+.24*variation+.19*grain;
		skin=mix(skin,vec3(.214,.163,.119),veins*.24);
		vec2 nail_uv=vec2((p.x+28.)/6.2,(p.y-44.+.24*(p.z-16.))/7.5);
		float nail=(1.-smoothstep(.8,1.08,length(nail_uv)))*smoothstep(.35,.76,n.z);
		skin=mix(skin,vec3(.62,.333,.261),nail);
		ALBEDO=skin*(1.-.18*wrinkles-.084*fold);
		ROUGHNESS=.59+.073*grain-.23*nail;
		SPECULAR=.28+.095*nail;
		BACKLIGHT=vec3(.12,.029,.012);
	}
	NORMAL=bumped;
	AO=1.-.63*hollow;
	AO_LIGHT_AFFECT=.7;
	// Slight reflected sky and instrument light on the upper edge of the fingers.
	EMISSION=ALBEDO*(vec3(.014,.019,.03)+vec3(.032,.014,.006)*edge)*(1.-.63*hollow);
}
