shader_type fog;

// World-anchored drifting spindrift, feathered inside each verge volume.
uniform float strength = 1.;
uniform sampler2D turbulence : repeat_enable, filter_linear;
void fog() {
	vec3 d = UVW*2.0-1.0;
	float envelope = max(0.0,1.0-dot(d,d));
	vec2 p = WORLD_POSITION.xz + vec2(0.94,-0.36)*TIME;
	float n = textureLod(turbulence, p*.028, 0.).r;
	n += .36*textureLod(turbulence, p*.076 + WORLD_POSITION.y*.052, 0.).r;
	DENSITY = strength*.029*envelope*envelope*smoothstep(.43,.88,n);
	ALBEDO = vec3(.79,.855,.96);
}
