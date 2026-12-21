shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// Sample the scans in material space. The coordinates rotate with each part,
// including the steering wheel. Object scale affects the repeat count, not grain size.
uniform sampler2D colour_map : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D normal_map : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D finish_map : repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 dye : source_color;
uniform vec3 repeat_m;
uniform float midtone;
uniform float relief;
uniform float satin;
uniform float lacquer;
uniform float grain_contrast;
uniform bool veneer;
varying vec3 local_point;
varying vec3 local_normal;
varying mat3 frame;

void vertex() {
	vec3 axis_scale = vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
	local_point = VERTEX*axis_scale*repeat_m;
	local_normal = normalize(NORMAL/axis_scale);
	frame = mat3(normalize(MODELVIEW_MATRIX[0].xyz),normalize(MODELVIEW_MATRIX[1].xyz),normalize(MODELVIEW_MATRIX[2].xyz));
}

vec3 blend_scans(sampler2D tex,vec3 p,vec3 w) {
	return texture(tex,p.zy).rgb*w.x + texture(tex,p.xz).rgb*w.y + texture(tex,p.xy).rgb*w.z;
}

void fragment() {
	vec3 p = local_point + vec3(.5,.5,.5);
	vec3 n = normalize(local_normal);
	vec3 w = pow(abs(n),vec3(5.));
	w /= max(.0001,w.x+w.y+w.z);
	vec3 raw = blend_scans(colour_map,p,w);
	float level = dot(raw,vec3(.42,.43,.15));
	float tone = clamp(1.+(level-midtone)*grain_contrast,.22,1.9);
	vec2 nx = texture(normal_map,p.zy).rg*2.-1.;
	vec2 ny = texture(normal_map,p.xz).rg*2.-1.;
	vec2 nz = texture(normal_map,p.xy).rg*2.-1.;
	vec3 grad = vec3(0.,nx.y,nx.x)*w.x + vec3(ny.x,0.,ny.y)*w.y + vec3(nz,0.)*w.z;
	grad -= n*dot(n,grad);
	NORMAL = normalize(frame*(n+grad*relief));
	float finish = blend_scans(finish_map,p,w).r;
	ALBEDO = dye*tone;
	if (veneer) ALBEDO *= pow(raw/max(.1,level),vec3(1.7));
	ROUGHNESS = clamp(satin+(finish-.58)*.76-.045*(tone-1.),.19,.96);
	SPECULAR = .4;
	CLEARCOAT = lacquer;
	CLEARCOAT_ROUGHNESS = .18+.24*finish;
	AO = min(1.,.53+tone*.52);
	AO_LIGHT_AFFECT = .37;
}
