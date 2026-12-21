shader_type spatial;
varying vec3 local;
void vertex(){local=VERTEX;}
void fragment(){
	vec2 p=vec2(local.x+local.z,local.y)/vec2(2.4,3.1);
	vec2 cell=floor(p);
	float seed=fract(sin(dot(cell,vec2(12.345,89.41)))*7345.);
	vec2 window=abs(fract(p)-.5);
	float lit=(1.-smoothstep(.24,.31,window.x))*(1.-smoothstep(.18,.24,window.y));
	ALBEDO=vec3(.043,.056,.076);
	EMISSION=mix(vec3(.24,.36,.53),vec3(.94,.49,.21),step(.15,seed))*lit*(1.-step(.29,seed));
}
