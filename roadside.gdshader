shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D pattern : repeat_enable,filter_linear_mipmap_anisotropic;
#include "res://pbr.gdshaderinc"
uniform int style;
uniform vec3 tint : source_color;
varying vec3 p;
varying vec3 face;
varying float seed;

void vertex(){
	vec3 scale_m=vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
	p=VERTEX*scale_m;
	face=abs(NORMAL);
	seed=fract(dot(MODEL_MATRIX[3].xz,vec2(.0357,.1642)));
}
float line(float d,float w,float aa){
	return 1.-smoothstep(w-aa,w+aa,abs(d));
}
void fragment(){
	vec2 uv=face.y>.75?p.xz:(face.x>.75?p.zy:p.xy);
	vec2 q=uv+vec2(seed*31.7,seed*6.28);
	vec3 clouds=texture(pattern,q*.23).rgb;
	vec3 pores=texture(pattern,q*2.7).rgb;
	float run=texture(pattern,q*vec2(1.69,.13)).r;
	float drip=smoothstep(.55,.88,run+.24*clouds.r);
	float aa=clamp(length(fwidth(uv))*.42,.001,.11);
	float near_mask=1.-smoothstep(.024,.099,aa);
	vec3 col=tint;
	float rough=.77;
	float metal=.0;
	vec3 emission=vec3(0.);
	vec2 bump=vec2(0.);
	if(style==0){
		// Shuttered concrete: alternating pours, form ties and mineral runs.
		vec2 repeat_m=vec2(2.,1.04);
		vec2 g=fract(uv/repeat_m);
		vec2 border=min(g,1.-g)*repeat_m;
		float seam=line(min(border.x,border.y),.013,aa);
		float tie=length((abs(g-.5)-vec2(.34,.27))*repeat_m);
		float hole=1.-smoothstep(.022,.035+aa,tie);
		float scale=1.-smoothstep(.01,.14,border.y);
		float pore=smoothstep(.72,.93,pores.g);
		float wash=.61+.57*clouds.r+.36*pores.r+.18*(pores.b-.5)-.24*drip;
		col*=wash*(1.-near_mask*(.42*seam+.5*hole+.14*scale+.16*pore));
		col=mix(col,vec3(.056,.043,.039),.29*drip*clouds.g);
		rough=.83-.28*drip+.09*(pores.g-.4);
		bump=(pores.rb-.5)*.11+vec2(.0,sign(g.y-.5)*scale*.17)*near_mask;
	} else if(style==1){
		// Zinc spangle, oxide spotting, fine horizontal scuffing.
		float patina=smoothstep(.59,.87,clouds.r+.24*pores.g);
		float scratches=texture(pattern,q*vec2(.23,9.)).r;
		col*=.67+.34*pores.r+.4*scratches+.22*(clouds.g-.5);
		col=mix(col,vec3(.119,.06,.021),patina*drip*.72);
		metal=.69-.33*patina;
		rough=.31+.23*patina+.15*drip;
		bump=(pores.rg-.5)*.09;
	} else if(style==2){
		// Retroreflective blue enamel with a fine prismatic surface.
		float prism=(pores.b-.5)*.33;
		col*=1.+prism-.22*drip;
		rough=.38;
		emission=col*.48;
	} else if(style==3){
		// Warm glazing on service buildings and wooden cabins.
		float blinds=sin(uv.x*42.+2.*clouds.r)*.15*(1.-smoothstep(.031,.085,aa));
		float frame=1.-smoothstep(.01,.04+aa,min(min(UV.x,1.-UV.x),min(UV.y,1.-UV.y)));
		float curtain=.64+.29*clouds.r+blinds+.27*seed;
		float shade=.28+.73*smoothstep(.07,.58,UV.x+.22*seed);
		emission=col*curtain*shade*(1.-.86*frame)*1.46;
		col*=.27;
		rough=.22;
	} else {
		// Damp insulation panels under the tunnel ceiling.
		float join=line(fract(uv.x*.5)-.5,.009,aa*.5);
		col*=(.73+.47*clouds.r+.25*pores.g)*(1.-join*near_mask*.51);
		rough=.52+.31*run;
		metal=.24;
	}
	float ao=1.;
	if(style==0 || style==1 || style==4){
		vec2 layer=q*(style==0 ? .55 : 1.65);
		vec3 texel=texture(pbr_base,layer).rgb;
		vec3 orm=texture(pbr_orm,layer).rgb;
		vec2 micro=texture(pbr_normal,layer).rg*2.-1.;
		ao=orm.r;
		col*=mix(vec3(1.),texel*(style==0 ? 5.85 : 2.15),.79);
		rough=mix(rough,orm.g,style==4 ? .35 : .72)-.077*drip;
		metal=orm.b*(style==4 ? .35 : 1.-.33*drip);
		bump+=micro*(style==0 ? .46 : .34);
	}
	AO=ao;
	AO_LIGHT_AFFECT=.4;
	NORMAL=mapped_normal(NORMAL,VERTEX,uv,bump*2.);
	ALBEDO=col;
	ROUGHNESS=clamp(rough,.15,.98);
	METALLIC=metal;
	EMISSION=emission;
}
