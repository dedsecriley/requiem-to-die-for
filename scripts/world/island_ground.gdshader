shader_type spatial;
uniform float tide;
uniform sampler2D cliff : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D rock_roughness : repeat_enable, filter_linear_mipmap;
uniform sampler2D rock_normal : hint_normal, repeat_enable, filter_linear_mipmap;
varying vec3 site;
varying vec3 slope;
void vertex() {
	site = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	slope = NORMAL;
}
vec3 cliff_at(vec3 p, vec3 weights) {
	return texture(cliff,p.zy).rgb * weights.x + texture(cliff,p.xz).rgb * weights.y + texture(cliff,p.xy).rgb * weights.z;
}
vec3 rock_roughness_at(vec3 p, vec3 weights) {
	return texture(rock_roughness,p.zy).rgb * weights.x + texture(rock_roughness,p.xz).rgb * weights.y + texture(rock_roughness,p.xy).rgb * weights.z;
}
vec3 rock_normal_at(vec3 p, vec3 weights) {
	return texture(rock_normal,p.zy).rgb * weights.x + texture(rock_normal,p.xz).rgb * weights.y + texture(rock_normal,p.xy).rgb * weights.z;
}
void fragment() {
	vec3 base = pow(max(COLOR.rgb, vec3(0.0001)), vec3(2.2));
	ROUGHNESS = .97;
	ALBEDO = base;
	if (COLOR.a > .001) {
		vec3 a = abs(slope);
		vec3 w = (a * a) * (a * a);
		w /= max(.001, dot(w, vec3(1.0)));
		vec3 p = site*.095;
		vec3 rock = cliff_at(p,w);
		float blend = smoothstep(.06,.98,COLOR.a + (rock.g-.28)*.32);
		ALBEDO = mix(base,rock*vec3(.76,.86,.85),blend);
		ROUGHNESS = mix(.97,rock_roughness_at(p,w).r,blend);
		vec2 bump = rock_normal_at(p,w).rg * 2.0 - 1.0;
		vec3 jitter = vec3(bump.yx,0.0)*w.z + vec3(0.0,bump.yx)*w.x + vec3(bump.x,0.0,bump.y)*w.y;
		vec3 n = NORMAL + mat3(VIEW_MATRIX) * jitter * blend * .38;
		if (length(n) > 0.001) NORMAL = normalize(n);
	}
	float beach = UV.y*(1.-smoothstep(tide+.08,tide+.58,site.y));
	float wet = max(UV.x,beach);
	ROUGHNESS = mix(ROUGHNESS,.28,wet);
	ALBEDO *= 1.0-.29*wet;
}
