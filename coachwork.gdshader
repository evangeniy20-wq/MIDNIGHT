shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D pattern : repeat_enable,filter_linear_mipmap_anisotropic;
#include "res://pbr.gdshaderinc"
uniform int style;
uniform vec3 tint : source_color;
varying vec3 paint_colour;
varying vec3 point;
varying vec3 face;

void vertex(){
	paint_colour=INSTANCE_CUSTOM.rgb;
	point=VERTEX;
	face=NORMAL;
}
float line(float d,float w,float aa) {
	return 1.-smoothstep(w-aa,w+aa,abs(d));
}
void fragment(){
	// Model-space coordinates travel with the car, even during a lane change.
	vec3 p=point;
	vec3 f=abs(normalize(face));
	vec2 uv=f.y>.68?p.xz:(f.x>f.z?p.zy:p.xy);
	float aa=clamp(length(fwidth(uv))*.42,.001,.04);
	vec3 coarse=texture(pattern,uv*vec2(.65,.39)).rgb;
	vec3 fine=texture(pattern,uv*3.71).rgb;
	vec3 streaks=texture(pattern,uv*vec2(4.7,.35)).rgb;
	float slush=1.-smoothstep(.31,.79,p.y+.21*(coarse.r-.5)+.12*(fine.g-.5));
	float drips=smoothstep(.57,.84,streaks.r);
	float spray=smoothstep(.58,.85,coarse.r+.18*streaks.g);
	vec3 salt=vec3(.17,.148,.129)*(.46+fine.r+.4*(coarse.b-.5));
	float grit=(fine.b-.5);
	vec3 colour=tint;
	float rough=.43;
	float metal=0.;
	float highlight=.0;
	vec3 extra=vec3(0.);
	if(style==0){
		colour=paint_colour;
		float dirt=clamp(slush*(.32+.36*spray+.19*drips)+.095*drips+.069*spray,0.,.9);
		float chrome=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);
		float side=smoothstep(.78,.97,f.x);
		float join=max(line(p.z-.43,.006,aa),line(abs(p.z+.03)-1.04,.005,aa))*side;
		float sill=line(p.y-.87,.009,aa)*side;
		float lid=line(p.y-.501,.008,aa)*step(1.82,p.z);
		float gap=clamp((join+sill+lid)*(1.-smoothstep(.017,.044,aa)),0.,1.);
		float flake=pow(fine.b,5.)*smoothstep(.52,.96,fine.g);
		colour=colour*(.72+.25*coarse.r+.26*flake+.43*chrome);
		colour=mix(colour,salt,dirt)*(1.-.73*gap);
		metal=.48*(1.-dirt);
		rough=.254+dirt*.45+.052*grit+.18*gap;
		highlight=.62*(1.-dirt);
	} else if(style==1){
		// Dark laminated glass, heater filaments, and a bead mask at the bottom.
		float heat=line(fract(p.y*24.)-.5,.033,aa*19.)*(1.-smoothstep(.005,.021,aa))*step(.6,f.z)*step(.4,p.z);
		float beads=smoothstep(.78,.92,fine.g)*(.29+.71*coarse.r);
		float frost=smoothstep(.5,.91,drips+.24*coarse.r)*(1.-smoothstep(.96,1.34,p.y));
		colour+=vec3(.049,.067,.082)*(.41*beads+frost)+vec3(.072,.033,.014)*heat;
		rough=.135+.29*frost+.17*beads;
		metal=.46;
		highlight=.84;
		vec3 reflected=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL);
		extra=vec3(.012,.019,.032)*smoothstep(-.16,.52,reflected.y)*(.63+.48*coarse.r);
	} else if(style==2){
		// Rubber sidewalls, channels and cross-cuts on tyre shoulders.
		float tread=smoothstep(.38,.47,abs(fract(p.x*24.)-.5));
		float grooves=smoothstep(.76,.92,sin((p.y+p.z)*139.+abs(p.x)*39.));
		colour=(colour+.011*coarse.r)*mix(1.,.28,max(tread,grooves)*(.96-f.x*.83));
		colour+=salt*slush*.125;
		rough=.78-.18*slush+.074*grit;
	} else if(style==3){
		float rib=sin(uv.x*55.)*(1.-smoothstep(.02,.068,aa));
		float rivet=1.-smoothstep(.012,.02+aa,length((fract(uv*vec2(.5,4.))-.5)*vec2(2.,.25)));
		colour=mix(colour*(.82+.108*rib-.34*rivet),salt,.22*drips+.18*spray);
		metal=.29;
		rough=.48+.095*coarse.r;
	} else if(style==4){
		float micro=sin(uv.y*310.)*(1.-smoothstep(.005,.018,aa));
		colour*=.88+.12*micro;
		rough=.29+.18*slush;
		metal=.78;
	} else {
		float lens=length((fract(uv*vec2(32.,38.))-.5)*2.);
		float led=mix(1.-smoothstep(.32,.94,lens),.55,smoothstep(.001,.019,aa));
		extra=colour*(.94+led*3.97);
		highlight=.78;
		rough=.2;
	}
	if(style==0 || style==3 || style==4){
		vec2 layer=uv*(style==0 ? 3.25 : 1.8);
		vec3 texel=texture(pbr_base,layer).rgb;
		vec3 orm=texture(pbr_orm,layer).rgb;
		vec2 slope=texture(pbr_normal,layer).rg*2.-1.;
		float clean=1.-.75*slush;
		float detail=1.-smoothstep(.015,.04,aa);
		colour*=mix(vec3(1.),texel*(style==0 ? 1.58 : 2.12),.76*clean);
		rough=clamp(rough+(orm.g-(style==0 ? .25 : .33))*clean,.14,.95);
		metal=mix(metal,orm.b,clean*(style==3 ? .24 : .74));
		NORMAL=mapped_normal(NORMAL,VERTEX,layer,slope*detail*clean);
		AO=orm.r;
		AO_LIGHT_AFFECT=.38;
	}
	ALBEDO=colour;
	METALLIC=metal;
	ROUGHNESS=rough;
	CLEARCOAT=highlight;
	CLEARCOAT_ROUGHNESS=style==0 ? clamp(rough*.71,.11,.44) : .28;
	SPECULAR=.32;
	EMISSION=extra;
}
