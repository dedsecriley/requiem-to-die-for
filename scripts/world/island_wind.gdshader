shader_type spatial;
render_mode cull_disabled, world_vertex_coords;
uniform float height = 8.0;
void vertex() {
	vec3 world = VERTEX;
	float gust = sin(TIME * 1.35 + dot(world.xz, vec2(.13,.071)));
	float denom = max(height * length(MODEL_MATRIX[1].xyz), 0.001);
	float weight = smoothstep(height > 2.0 ? .52 : .05, 1.0, clamp((world.y - MODEL_MATRIX[3].y) / denom, 0.0, 1.0));
	world.xz += vec2(.91,.41) * weight * gust * min(.14, height * .045);
	VERTEX = world;
}
void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = .92;
}
