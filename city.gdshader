shader_type spatial;
uniform sampler2D pattern : repeat_enable,filter_linear_mipmap_anisotropic;
varying vec3 local;
varying float seed;
void vertex(){
	// A unit cube stretched per tower still has metre-scaled windows.
	local=VERTEX*vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
	seed=fract(dot(MODEL_MATRIX[3].xz,vec2(.0468,.1472)));
}
float hash(vec2 p){
	vec3 q=fract(p.xyx*vec3(.1031,.1021,.0973));
	q+=dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
void fragment(){
	vec2 wall=vec2(local.x+local.z,local.y);
	vec2 p=wall/vec2(2.62+seed*.57,3.11);
	vec2 cell=floor(p);
	float room=hash(cell+floor(seed*313.));
	vec2 uv=fract(p)-.5;
	vec2 edge=abs(uv);
	float aa=clamp(length(fwidth(p))*.28,.004,.09);
	float frame=max(edge.x*.89,edge.y);
	float glass=1.-smoothstep(.242-aa,.242+aa,frame);
	float mullion=smoothstep(.013,.017+aa,abs(uv.x+.072));
	float floorband=smoothstep(.337,.389,edge.y);
	float join=smoothstep(.472,.5,max(edge.x,edge.y));
	float light=1.-smoothstep(.24,.256,room);
	float curtain=smoothstep(-.25,.25,uv.x*sign(fract(room*44.)-.5));
	float blind=.78+.22*sin(uv.y*52.);
	vec3 shade=mix(vec3(.33,.52,.79),vec3(1.,.51,.204),step(.082,room));
	float stain=texture(pattern,wall*vec2(.135,.021)).r;
	vec3 base=mix(vec3(.053,.068,.084),vec3(.17,.14,.12),seed)*(.56+.67*stain);
	base*=1.-.29*join-.32*floorband;
	ALBEDO=mix(base,vec3(.009,.021,.036),glass);
	ROUGHNESS=.79-.56*glass;
	EMISSION=shade*light*glass*mullion*(.34+.67*curtain)*blind;
}
