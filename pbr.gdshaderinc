#ifndef NORMAL_ONLY
uniform sampler2D pbr_base : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D pbr_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D pbr_orm : repeat_enable, filter_linear_mipmap_anisotropic;

#endif

// Reconstruct the tangent frame from the actual projected coordinates.
// This also works for scaled instances and car panels with no mesh UVs.
vec3 mapped_normal(vec3 n, vec3 position_vs, vec2 uv, vec2 slope) {
	vec3 dp1 = dFdx(position_vs);
	vec3 dp2 = dFdy(position_vs);
	vec2 du1 = dFdx(uv);
	vec2 du2 = dFdy(uv);
	vec3 v1 = cross(dp2,n);
	vec3 v2 = cross(n,dp1);
	vec3 t = v1*du1.x+v2*du2.x;
	vec3 b = v1*du1.y+v2*du2.y;
	float inv = inversesqrt(max(0.000000000000000001,max(dot(t,t),dot(b,b))));
	inv *= sign(dot(cross(dp1,dp2),n));
	return normalize(n+(t*slope.x-b*slope.y)*inv);
}
