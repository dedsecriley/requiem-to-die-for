shader_type spatial;
render_mode cull_disabled;

// Lip edges share vertices at the corners. Keep the incisors inside the open seam.
void fragment() {
    float x = abs(UV.x - 0.5) * 2.0;
    float y = UV.y;
    float shade = 1.0 - smoothstep(0.45, 0.93, x);
    float teeth = (1.0 - smoothstep(0.15, 0.25, y + 0.12*x*x)) * shade;
    float tongue = smoothstep(0.58, 0.9, y - 0.22*x*x) * shade;
    vec3 inner = mix(vec3(0.029, 0.004, 0.006), vec3(0.19, 0.039, 0.044), tongue);
    ALBEDO = mix(inner, vec3(0.54, 0.40, 0.29), teeth);
    if (OUTPUT_IS_SRGB) { ALBEDO = pow(ALBEDO, vec3(0.4545)); }
    ROUGHNESS = 0.72;
    SPECULAR = 0.12;
}
