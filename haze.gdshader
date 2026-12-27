shader_type fog;

// Density only. Forward+ lights and their shadow maps supply the scattering.
// Anchoring both noise layers to the world avoids a cloud moving with the car.
uniform sampler2D turbulence : repeat_enable, filter_linear_mipmap;
uniform float thickness = .01;
uniform float wind = 0.;
uniform bool overhead = false;

void fog() {
	vec3 q = UVW*2.-1.;
	float fade;
	if(overhead) {
		fade=(1.-smoothstep(.38,1.,length(q.xz)))*(1.-smoothstep(.72,1.,abs(q.y)));
	} else {
		fade=(1.-smoothstep(.45,1.,abs(q.x)))*(1.-smoothstep(.44,1.,abs(q.y)));
		fade*=1.-smoothstep(.58,1.,abs(q.z));
	}
	vec2 p = WORLD_POSITION.xz+vec2(.36,-.18)*TIME+vec2(wind,0.);
	float cloud = textureLod(turbulence,p*.047+WORLD_POSITION.y*.034,1.).r;
	float fine = textureLod(turbulence,p*.139-WORLD_POSITION.y*.09,2.).r;
	float scatter = mix(.4,1.36,smoothstep(.3,.72,cloud*.74+fine*.26));
	DENSITY = thickness*fade*scatter;
	ALBEDO = vec3(.91,.935,.98);
}
