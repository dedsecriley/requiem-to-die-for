shader_type spatial;
render_mode cull_disabled;

uniform float seconds = 0.0;
uniform float wind_strength = 0.25;
uniform vec3 shallow_color : source_color = vec3(0.06, 0.42, 0.46);
uniform vec3 deep_color : source_color = vec3(0.015, 0.12, 0.22);

varying vec3 world_pos;
varying float wave_h;

void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float amp = mix(0.09, 0.26, clamp(wind_strength, 0.0, 1.0));
	float p1 = wp.x * 0.14 + wp.z * 0.06 - seconds * 1.15;
	float p2 = wp.x * 0.28 - wp.z * 0.19 - seconds * 1.65;
	float h = (sin(p1) * 0.65 + cos(p2) * 0.35) * amp;
	float dx = (cos(p1) * 0.14 * 0.65 - sin(p2) * 0.28 * 0.35) * amp;
	float dz = (cos(p1) * 0.06 * 0.65 + sin(p2) * 0.19 * 0.35) * amp;
	VERTEX.y += h;
	NORMAL = normalize(vec3(-dx, 1.0, -dz));
	world_pos = wp + vec3(0.0, h, 0.0);
	wave_h = h;
}

void fragment() {
	// Shore lies along x = -40 (western edge of Puerto Solís sand bank)
	float shore_dist = max(0.0, -40.0 - world_pos.x);
	float depth_t = clamp(1.0 - exp(-shore_dist * 0.032), 0.0, 1.0);
	float ripple = sin(world_pos.x * 1.6 + seconds * 1.5 + sin(world_pos.z * 1.8)) * cos(world_pos.z * 2.4 + seconds * 1.8);
	float foam = clamp((1.0 - smoothstep(0.0, 9.5, shore_dist + ripple * 1.6 - wave_h * 4.5)) * (0.65 + 0.35 * ripple), 0.0, 1.0);
	vec3 sea = mix(shallow_color, deep_color, depth_t);
	ALBEDO = clamp(mix(sea, vec3(0.86, 0.94, 0.92), foam), vec3(0.0), vec3(1.0));
	vec3 n = NORMAL + vec3(0.028 * ripple, 0.0, 0.022 * sin(world_pos.z * 1.3 + seconds));
	if (length(n) > 0.001) {
		NORMAL = normalize(n);
	}
	ROUGHNESS = clamp(0.16 + 0.52 * foam, 0.16, 0.92);
	SPECULAR = 0.55;
	ALPHA = clamp(0.76 + depth_t * 0.22 + foam * 0.18, 0.76, 0.98);
}
