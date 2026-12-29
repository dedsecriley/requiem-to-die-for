shader_type spatial;
render_mode cull_disabled;

// The two corneas share the 1254 px portrait UV layout.
uniform vec2 gaze = vec2(0.0);
uniform vec2 closure = vec2(0.0);

void fragment() {
    vec2 p = UV * 1254.0 - vec2(627.0, 448.0);
    float side = sign(p.x);
    float t = (abs(p.x) - 90.0) / 47.0;
    float lid = (p.y + 5.0 * t) / max(1.0, 15.0 * pow(max(0.0, 1.0 - t*t), 0.78));
    float blink = side > 0.0 ? closure.x : closure.y;
    vec2 local = vec2(p.x - side * 90.0, p.y * (1.0 - blink));
    vec2 iris = (local - gaze + vec2(0.0, 2.0)) / vec2(16.0, 19.0);
    float radius = length(iris);
    float edge = clamp(fwidth(radius), 0.035, 0.4);
    vec3 sclera = vec3(0.62, 0.55, 0.49) * (1.0 - 0.42 * abs(t));
    vec3 brown = mix(vec3(0.018, 0.008, 0.005), vec3(0.13, 0.052, 0.017),
                     smoothstep(-0.6, 0.9, iris.y));
    brown *= 1.0 - 0.78 * smoothstep(0.72, 1.0, radius);
    brown = mix(vec3(0.005), brown, smoothstep(0.46-edge, 0.46+edge, radius));
    vec3 color = mix(brown, sclera, smoothstep(1.0-edge, 1.0+edge, radius));
    float rim = smoothstep(0.60, 0.95, -lid) + 0.42 * smoothstep(0.76, 1.0, lid);
    ALBEDO = mix(color, vec3(0.029, 0.012, 0.008), rim);
    ROUGHNESS = mix(0.32, 0.65, rim);
    SPECULAR = 0.24;
    float glint = 1.0 - smoothstep(0.05, 0.15 + edge, length(iris - vec2(-0.28, -0.31)));
    EMISSION = color * 0.22 * (1.0 - rim) + vec3(0.65, 0.60, 0.53) * glint * (1.0 - rim) * (1.0 - blink);
}
