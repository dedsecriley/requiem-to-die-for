shader_type canvas_item;
// Controlled eyelid opening aperture + subtle vignette & blackout curtain for Sequence 1 & 5.

uniform float eyelid_open : hint_range(0.0, 1.0) = 0.0;
uniform float vignette_strength : hint_range(0.0, 1.0) = 0.55;
uniform float blackout_alpha : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 uv = UV - vec2(0.5);
	// Elliptical eyelid slit expanding smoothly as eyelid_open goes 0 -> 1
	float open_y = max(0.001, eyelid_open * 0.85);
	float dist_lid = length(vec2(uv.x * 0.95, uv.y / open_y));
	float lid_mask = smoothstep(0.42, 0.72, dist_lid);

	// Soft peripheral cinema vignette
	float vig = smoothstep(0.35, 0.95, length(uv) * 1.35) * vignette_strength;
	float alpha = clamp(max(lid_mask, max(vig, blackout_alpha)), 0.0, 1.0);
	if (eyelid_open <= 0.001) {
		alpha = 1.0;
	}
	COLOR = vec4(0.04, 0.045, 0.05, alpha);
}
