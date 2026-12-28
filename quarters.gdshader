shader_type spatial;
render_mode cull_disabled;
#include "res://pbr.gdshaderinc"
uniform sampler2D boards : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D powder : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
float hash(vec2 p){
	vec3 q=fract(p.xyx*vec3(.1031,.1021,.0973));
	q+=dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
void fragment(){
	int style=int(round(UV2.x));
	float seed=UV2.y;
	vec2 panel=UV/vec2(style==6?2.36:3.18,3.12);
	vec2 part=fract(panel)-.5;
	vec2 box=abs(part);
	vec2 cell=floor(panel);
	float aa=clamp(length(fwidth(panel))*.24,.003,.085);
	float r=hash(cell+floor(seed*324.));
	vec2 base_uv=UV*vec2(.31,.28);
	vec3 orm=texture(pbr_orm,base_uv).rgb;
	vec3 grain=texture(pbr_base,base_uv).rgb;
	vec2 n=texture(pbr_normal,base_uv).rg*2.-1.;
	vec3 wall=mix(vec3(.48,.47,.42),vec3(.68,.58,.41),seed);
	if(style==1)wall=vec3(.47,.44,.38);
	if(style==2)wall=vec3(.46,.129,.072);
	if(style==3)wall=cell.y<4. ? vec3(.61,.133,.066) : vec3(.94,.61,.27);
	if(style==5)wall=vec3(.24,.31,.39);
	if(style==6)wall=vec3(.87,.75,.56);
	if(style==7)wall=vec3(.82,.53,.27);
	float bay=step(2.4,mod(cell.x+floor(seed*3.),4.));
	if(style==3 && (bay>.5 || mod(cell.y,5.)==4.))wall*=vec3(1.,.72,.59);
	if(style==2 || style==3){
		vec2 brick=UV*vec2(3.83,11.4);
		brick.x+=.5*mod(floor(brick.y),2.);
		vec2 gap=abs(fract(brick)-.5);
		wall=mix(wall,vec3(.6,.52,.45),.33*smoothstep(.43,.5,max(gap.x,gap.y))*(1.-smoothstep(8.,34.,length(VERTEX))));
	}
	wall*=.58+grain*1.1;
	if(style==4)wall=texture(boards,UV*vec2(.17,.48)).rgb*mix(vec3(.71,.48,.36),vec3(1.1,1.22,1.4),seed);
	float seams=smoothstep(.481-aa,.49+aa,max(box.x,box.y));
	wall*=1.-.33*seams;
	bool shop=cell.y<1. && (style==3 || style==5 || style==7);
	vec2 size=shop?vec2(.426,.358):vec2(.254,.264);
	if(style==6)size=vec2(.34,.38);
	if(bay>.5 && (style==2 || style==3))size.x=.411;
	float edge=max(box.x-size.x,box.y-size.y);
	float window=1.-smoothstep(-aa,aa,edge);
	float frame=1.-smoothstep(.021-aa,.033+aa,edge);
	float mullion=1.-smoothstep(.009-aa,.016+aa,abs(part.x+.073));
	float horizontal=1.-smoothstep(.009-aa,.014+aa,abs(part.y-.136));
	float glass=window*(1.-max(mullion,horizontal));
	float sill=1.-smoothstep(.005,.032+aa,abs(part.y+size.y+.029));
	wall=mix(wall,vec3(.61,.58,.54),frame);
	wall*=.48+.52*smoothstep(.0,.91,UV.y);
	wall=mix(wall,vec3(.85,.89,.96),sill*frame);
	vec3 colour=mix(vec3(1.,.52,.23),vec3(.42,.64,1.),step(.72,fract(r*13.53)));
	float glow=1.-smoothstep(.253,.265,r);
	float curtains=.78+.15*sin(part.x*23.+r*47.)+.07*sin(part.y*67.);
	if(shop)glow=.62+.28*r;
	ALBEDO=mix(wall,vec3(.017,.041,.086),glass);
	NORMAL=mapped_normal(NORMAL,VERTEX,base_uv,n*.36*(1.-glass));
	ROUGHNESS=mix(orm.g,.158,glass);
	AO=orm.r;
	EMISSION=colour*glow*curtains*glass*(.55+.81*fract(r*11.))+.029*wall;
	if(style==8){
		ALBEDO=vec3(.72,.79,.92)*(.67+.47*texture(powder,UV*.21).r);
		ROUGHNESS=.79;
		EMISSION=vec3(0.);
	}
}
