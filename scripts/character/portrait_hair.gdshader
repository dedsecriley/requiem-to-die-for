shader_type spatial;
render_mode cull_disabled;

uniform vec3 hair_tint : source_color = vec3(0.13335, 0.11207, 0.12316);

void fragment() {
    float sweep = UV.y * 260.0 + sin(UV.x * 10.0) * 5.0;
    float strand = sin(sweep * 2.3) * 0.12 + sin(sweep * 5.1) * 0.06;
    float detail = 1.0 - smoothstep(0.18, 1.4, fwidth(sweep));
    ALBEDO = hair_tint * (1.0 + 0.18 * sin(sweep) + detail * strand);
    ROUGHNESS = 0.54 + 0.08 * sin(sweep) + detail * strand * 0.4;
    SPECULAR = 0.26;
}
