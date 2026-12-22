shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform sampler2D threads : repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D fibres : hint_normal,repeat_enable,filter_linear_mipmap_anisotropic;
void fragment(){
	vec2 p=UV*vec2(.365,.46);
	float grain=texture(threads,p*6.).r;
	vec2 n=texture(fibres,p*6.).rg-.5;
	float cuff=1.-smoothstep(.036,.054,UV.y);
	float rib=.5+.5*cos(UV.x*301.593);
	float welt=1.-smoothstep(.002,.007,abs(UV.y-.155));
	float stitching=smoothstep(.15,.55,sin(UV.x*571.77))*welt;
	vec3 wool=mix(vec3(.029,.039,.056),vec3(.043,.047,.048),cuff);
	ALBEDO=wool*(.29+1.6*grain)*mix(1.,.51+rib*.69,cuff)+vec3(.021)*stitching;
	NORMAL=normalize(NORMAL+vec3(n*.24,0.));
	ROUGHNESS=.86;
	SPECULAR=.18;
}
