shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;
uniform sampler2D grain : hint_normal, repeat_enable, filter_linear_mipmap;
uniform float strength = 1.;
uniform bool rear = true;
varying vec3 world_pos;
void vertex(){
	world_pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
	vec2 n=texture(grain,world_pos.xz*.87).rg-.5;
	float dist=UV.y;
	float blur=mix(.11,.29,dist);
	float lateral=abs(UV.x-.5)+n.x*.093;
	float shape=exp(-pow(lateral/blur,2.))*smoothstep(.0,.13,dist)*(1.-smoothstep(.15,.96,dist));
	ALBEDO=rear?vec3(.39,.009,.002):vec3(.081,.128,.187);
	ALPHA=strength*shape*clamp(.49+n.y*2.,.09,1.);
}
