shader_type spatial;

// Continuous limewash across modular walls. Use world metres for the chair rail.
uniform sampler2D grain : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 world;
varying vec3 face;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
	face = MODEL_NORMAL_MATRIX * NORMAL;
}

void fragment() {
	vec2 wall_uv = vec2(abs(face.x) > 0.5 ? world.z : world.x, world.y) * 0.34;
	vec3 lime = mix(texture(grain,wall_uv).rgb,texture(grain,wall_uv.yx * 1.73).rgb,0.5);
	float y = world.y;
	vec3 paint = mix(vec3(0.082,0.24,0.215),vec3(0.86,0.695,0.45),smoothstep(1.09,1.10,y));
	float stripe = 1.0-smoothstep(0.016,0.021,abs(y-1.145));
	paint = mix(paint,vec3(0.34,0.161,0.065),stripe);
	float edge = min(smoothstep(0.0,0.52,y),smoothstep(0.0,0.52,3.53-y));
	ALBEDO = paint * (0.55+lime*0.43) * mix(0.66,1.0,edge);
	NORMAL_MAP = texture(relief,wall_uv).rgb;
	NORMAL_MAP_DEPTH = 0.32;
	ROUGHNESS = 0.84;
}
