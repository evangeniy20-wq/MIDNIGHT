shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix, fog_disabled;
uniform sampler2D powder;
uniform sampler2D scene : hint_screen_texture, repeat_disable, filter_linear;
void fragment() {
	vec2 p = (UV-.5)*2.;
	float thaw = COLOR.r;
	float ragged = texture(powder,UV).a;
	float r = length(p);
	float mask = (1.-smoothstep(.72,.96,r+.10*(1.-ragged)));
	if (max(mask,ragged)<.01) discard;
	vec3 background = textureLod(scene,clamp(SCREEN_UV+p*.005*(1.-.6*r),vec2(.001),vec2(.999)),0.).rgb;
	float glint = pow(max(0.,1.-length(p-vec2(-.34,-.42))*1.6),6.);
	float lip = smoothstep(.47,.86,r);
	vec3 water = background*(1.-lip*.53)+vec3(.48,.62,.82)*(glint*1.25+.13*lip*max(0.,p.y));
	ALBEDO = mix(vec3(.48,.56,.67)*(.53+.47*ragged),water,thaw);
	ALPHA = COLOR.a*mix(ragged*.78,mask*.86,thaw);
}
