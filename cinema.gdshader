shader_type canvas_item;
render_mode unshaded, blend_disabled;

// Work on the display-referred image, after HDR bloom and the filmic tonemapper.
// The HUD is drawn on the following canvas layer and keeps its native colours.
uniform sampler2D scene : hint_screen_texture, repeat_disable, filter_linear;
uniform int profile = 1;
uniform float amount = 1.;
uniform float stock = .55;

float grain(vec2 pixel, float frame) {
	vec3 seed = fract(vec3(pixel,frame)*vec3(.1031,.1030,.0973));
	seed += dot(seed,seed.yzx+33.33);
	return fract((seed.x+seed.y)*seed.z)-.5;
}

vec3 grade(vec3 source, float luma) {
	// Split tone is strongest in the midrange. Protect blacks, neutral
	// whites and red/amber signals from the blue shadow tint.
	float rise = smoothstep(.015,.23,luma);
	float low = rise*(1.-smoothstep(.21,.62,luma));
	float high = smoothstep(.28,.79,luma)*(1.-smoothstep(.81,1.,luma));
	float red = smoothstep(.025,.19,source.r-source.b);
	float cool = 1.-red;
	vec3 shadows = vec3(-.045,.011,.036);
	vec3 highlights = vec3(.064,.021,-.035);
	float sat = 1.07;
	if(profile==2) {
		shadows=vec3(-.05,.006,.073);
		highlights=vec3(-.019,.014,.042);
		sat=.89;
	} else if(profile==3) {
		shadows=vec3(.016,-.004,-.027);
		highlights=vec3(.079,.029,-.069);
		sat=.98;
	}
	float curve = luma+.17*luma*(1.-luma)*(2.*luma-.83);
	curve += .008*(1.-rise)-.025*smoothstep(.71,1.,luma);
	vec3 result = vec3(curve)+(source-vec3(luma))*mix(sat,.97,red);
	result += shadows*low*(.12+.88*cool)+highlights*high;
	result += vec3(.026,.004,-.009)*red*rise;
	return clamp(result,vec3(0.),vec3(1.));
}

void fragment() {
	vec3 rgb = textureLod(scene,SCREEN_UV,0.).rgb;
	float luma = dot(rgb,vec3(.2126,.7152,.0722));
	if(profile>0) rgb = mix(rgb,grade(rgb,luma),amount);
	if(stock>0.) {
		vec2 lens = (SCREEN_UV-vec2(.5,.46))*vec2(1.48,1.24);
		float edge = smoothstep(.085,.91,dot(lens,lens));
		rgb *= 1.-.33*stock*edge*(1.-.65*smoothstep(.46,.93,luma));
		float tick = floor(TIME*24.);
		vec2 p = floor(FRAGCOORD.xy);
		float noise = grain(p,tick)+grain(p+vec2(37.,17.),tick+53.);
		rgb += stock*.033*noise*(.15+.85*sqrt(max(0.,4.*luma*(1.-luma))));
	}
	COLOR=vec4(clamp(rgb,vec3(0.),vec3(1.)),1.);
}
