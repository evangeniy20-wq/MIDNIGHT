// The projection takes main camera view space to the reflected clip space.
// Projecting each fragment keeps the pattern fixed on bends and slopes.
uniform sampler2D planar_image : source_color, repeat_disable, filter_linear;
uniform mat4 planar_projection;
uniform vec3 planar_eye;
uniform bool planar_enabled = false;

vec3 road_reflection(vec3 point, vec3 eye_world, vec2 ripples, float rough, float amount) {
	float distance_m = length(point);
	// The driver and the rear-view cameras share the road material.
	if (!planar_enabled || distance(eye_world,planar_eye)>.05 || distance_m>68. || amount<.001) {
		return vec3(0.);
	}
	vec4 clip = planar_projection*vec4(point,1.);
	if (clip.w<=0.) return vec3(0.);
	vec2 uv = clip.xy/clip.w*vec2(.5,-.5)+.5;
	vec2 edge = min(uv,1.-uv);
	float fade = smoothstep(.003,.047,min(edge.x,edge.y))*(1.-smoothstep(27.,68.,distance_m));
	// Break up reflected lamps along the viewing direction as the surface
	// gets rougher. Keep the centre sample to preserve silhouettes.
	uv += ripples*vec2(.043,.106)*(.38+rough);
	vec2 spread = vec2(.0009*ripples.x,.0013+.035*rough*rough);
	vec3 rgb = textureLod(planar_image,uv,0.).rgb*.34;
	rgb += textureLod(planar_image,uv+spread,0.).rgb*.23;
	rgb += textureLod(planar_image,uv-spread,0.).rgb*.23;
	rgb += textureLod(planar_image,uv+spread*2.35,0.).rgb*.1;
	rgb += textureLod(planar_image,uv-spread*2.35,0.).rgb*.1;
	return rgb*fade*amount;
}
