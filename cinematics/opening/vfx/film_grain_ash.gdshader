shader_type canvas_item;
// Subtle 35mm film grain & warm smoke-charcoal vignette for Sequence 6 Title Reveal.

uniform float grain_amount : hint_range(0.0, 0.15) = 0.035;
uniform float time_seed = 0.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453123);
}

void fragment() {
	vec2 uv = UV;
	float g = (hash(uv * 512.0 + vec2(time_seed * 17.3, time_seed * 9.1)) - 0.5) * grain_amount;
	float vig = smoothstep(0.30, 0.92, length(uv - vec2(0.5)) * 1.28) * 0.55;
	COLOR = vec4(vec3(0.08 + g, 0.085 + g, 0.09 + g), clamp(vig + abs(g) * 0.8, 0.0, 0.72));
}
