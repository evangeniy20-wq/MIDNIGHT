shader_type spatial;
#include "res://pbr.gdshaderinc"
#include "res://planar.gdshaderinc"
uniform sampler2D streets : filter_nearest, repeat_disable;
uniform sampler2D snow : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D snow_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D concrete : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap_anisotropic;
uniform float storm;
uniform float rain;
varying vec2 world;

vec4 fetch_road(int i){
	return texelFetch(streets,ivec2(i%1024,i/1024),0);
}
// Both the tyres and this surface use the same capsule union. No coplanar
// strips, doubled kerbs, or raised road edges across junctions.
vec4 street(vec2 p){
	ivec2 cell=ivec2(floor(p/24.))+ivec2(192,160);
	vec2 range=fetch_road(cell.y*384+cell.x).xy;
	vec4 result=vec4(12.,0.,0.,0.);
	for(int j=int(range.x);j<int(range.y);j+=2){
		vec4 line=fetch_road(j);
		vec4 data=fetch_road(j+1);
		vec2 delta=p-line.xy;
		float t=dot(delta,line.zw);
		float edge=length(delta-line.zw*clamp(t,0.,data.x))-data.y;
		if(edge<result.x){
			result=vec4(edge,data.y,dot(p,line.zw),data.z);
		}
	}
	return result;
}
void vertex(){
	// Keep the near grid at 25 cm pitch. 16 m origin updates preserve
	// alignment under the wheels, and the distant mesh covers all mirrors.
	vec2 grid=abs(VERTEX.xz);
	vec2 spatial_grid=min(grid,vec2(192.))*.25+clamp(grid-192.,0.,128.)*.5+max(grid-320.,vec2(0.))*(304./96.);
	VERTEX.xz=sign(VERTEX.xz)*spatial_grid;
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;
	float edge=street(world).x;
	float noise=textureLod(noise_tex,world*.036,1.).r;
	VERTEX.y=.115*smoothstep(-.4,.34,edge)
		+(.12+.46*noise)*smoothstep(-.32,.93,edge)*(1.-smoothstep(.93,2.13,edge))
		+smoothstep(3.,7.,edge)*(.11+.38*noise);
}
void fragment(){
	vec4 road=street(world);
	float edge=road.x;
	float x=abs(road.y+edge);
	float w=road.y;
	vec2 p=world*.53;
	vec3 grain=texture(noise_tex,world*.097).rgb;
	vec3 orm=texture(pbr_orm,p).rgb;
	vec2 bump=texture(pbr_normal,p).xy*2.-1.;
	vec3 frost=texture(snow,world*.32).rgb;
	vec2 crystals=texture(snow_normal,world*.39).xy*2.-1.;
	vec3 paving=texture(concrete,world*.62).rgb;
	vec3 tar=texture(pbr_base,p).rgb*vec3(.76,.83,.94)*(.71+.48*grain.r);
	float aa=clamp(fwidth(x)*.68,.016,.15);
	float stripe=1.-smoothstep(.064-aa,.085+aa,x);
	float dash=1.-smoothstep(3.1,3.37,mod(road.z,8.));
	if(road.w>.5) stripe*=dash;
	if(w>6.) stripe=max(stripe,dash*(1.-smoothstep(.05-aa,.075+aa,abs(x-w*.5))));
	if(w<3.) stripe=0.;
	float paint=max(stripe,(1.-smoothstep(.05-aa,.07+aa,abs(edge+.37)))*step(4.,w));
	float width=w>6. ? w*.5 : w;
	float track=abs(abs(mod(x,width)-width*.5)-.87+.17*(grain.r-.5));
	float rut=1.-smoothstep(.14,.46,track);
	float water=clamp(.19+.32*rut+rain*.34+.64*(grain.r-.48),.04,.91);
	float snowline=smoothstep(-1.6,.15,edge+.6*(grain.r-.5));
	float powder=smoothstep(.28,.82,.54*grain.r+.32*grain.b+.27*storm+.09*step(w,3.6)-.28*rut+.16*crystals.y);
	float cover=mix(powder*.81,1.,snowline);
	float walk=smoothstep(1.38,1.95,edge)*(1.-smoothstep(3.28,3.94,edge));
	vec2 slab=abs(fract(world*1.24)-.5);
	paving*=.8-.22*smoothstep(.473,.5,max(slab.x,slab.y));
	vec3 ice=vec3(.72,.81,.93)*(.47+.57*frost.r+.18*grain.r);
	vec3 base=mix(tar*(1.-water*.43),vec3(.71,.71,.64),paint*(.46+.47*grain.b));
	ALBEDO=mix(base,mix(ice,paving,walk*(.74-.32*grain.r)),cover);
	ROUGHNESS=mix(clamp(orm.g*.65-water*.31,.14,.62),.82,cover);
	SPECULAR=.42;
	AO=orm.r;
	vec2 slope=mix(bump*.39*(1.-water*.6),crystals*.63,cover);
	NORMAL=mapped_normal(NORMAL,VERTEX,p,slope);
	float grazing=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),4.);
	EMISSION=road_reflection(VERTEX,INV_VIEW_MATRIX[3].xyz,slope,ROUGHNESS,(.1+.42*water)*(.23+.77*grazing)*(1.-cover));
}
