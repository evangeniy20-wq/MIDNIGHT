shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;
uniform bool plume=false;
uniform bool rear=false;
uniform sampler2D cloud : repeat_enable, filter_linear_mipmap;
void fragment(){
	vec2 p=UV*2.-1.;
	float d=length(p);
	float a=1.-smoothstep(.0,1.,d);
	vec3 col=rear?vec3(1.,.026,.007):vec3(.68,.81,1.);
	if(plume){
		float n=texture(cloud,UV+vec2(TIME*.15,TIME*-.45)).r;
		col=vec3(.27,.34,.45);
		a*=n*n*.28;
	} else {
		a*=a*a*(rear?.39:1.75);
		a+=.12*exp(-abs(p.y)*47.)*(1.-abs(p.x));
		a*=smoothstep(.12,.69,abs(dot(NORMAL,VIEW)));
	}
	ALBEDO=col;
	ALPHA=a;
}
