shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D pattern : repeat_enable,filter_linear_mipmap_anisotropic;
uniform float rain = 0.;
#include "res://pbr.gdshaderinc"
#include "res://planar.gdshaderinc"

float stripe(float d,float w,float aa) {
	return 1.-smoothstep(w-aa,w+aa,abs(d));
}
void fragment() {
	vec2 p=UV;
	// Complete periods across the 192 m road UV wrap.
	vec2 uv=p*.625;
	vec3 gravel=texture(pbr_base,uv).rgb;
	vec3 orm=texture(pbr_orm,uv).rgb;
	vec2 g=texture(pbr_normal,uv).rg*2.-1.;
	vec2 n=texture(pbr_normal,p*vec2(.25,.125)).rg*2.-1.;
	float pools=texture(pattern,p*vec2(.1875,.09375)).x;
	float wet=rain*COLOR.r;
	vec3 stone=texture(pattern,p*vec2(.5,.5)).rgb;
	vec3 mineral=texture(pattern,p*vec2(2.,2.)).rgb;
	vec3 repaired=texture(pattern,p*vec2(.078125,.046875)).rgb;
	float water=smoothstep(.54,.81,pools+.13*n.x+.34*wet+.25*(1.-orm.r));
	water=mix(water*.54,.28+.72*water,wet);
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
	vec3 tar=gravel*vec3(.91,.97,1.07)*(.68+.24*wear+.16*n.y+.31*pools);
	tar*=(.76+.31*stone.r+.22*mineral.b+.14*mineral.g)*(1.-.57*fissure-.31*water);
	tar+=vec3(.039)*smoothstep(.81,.95,mineral.g);
	ALBEDO=mix(mix(tar,vec3(.68,.69,.66),paint),vec3(.45,.51,.6),salt);
	float dry=mix(orm.g*.76+.078*wear-.095,.53,paint);
	ROUGHNESS=mix(mix(dry,.13,water),.78,salt);
	METALLIC=orm.b;
	AO=mix(orm.r,1.,water*.7)*(1.-.26*fissure);
	AO_LIGHT_AFFECT=.38;
	NORMAL_MAP=vec3(.5+(.34*g+.075*n)*(1.-.88*water)*(1.-.4*paint),1.);
	SPECULAR=.44;
	CLEARCOAT=(.12+.78*water)*(1.-salt);
	CLEARCOAT_ROUGHNESS=mix(.32,.08,water);
	// A thin thaw film survives on polished wheel paths. Standing water
	// gives a much sharper return than dry grit or retroreflective paint.
	float grazing=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),4.);
	float film=.038+.076*(1.-wear)+.49*water;
	float response=film*(.24+.84*grazing)*(1.-salt)*(1.-.78*paint);
	vec2 ripple=(g*.73+n*.27)*(1.-.61*water)+.09*(stone.gb-.5);
	EMISSION=road_reflection(VERTEX,INV_VIEW_MATRIX[3].xyz,ripple,ROUGHNESS,response);
}
