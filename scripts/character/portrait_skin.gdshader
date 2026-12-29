shader_type spatial;
render_mode cull_disabled;
uniform sampler2D portrait : source_color, filter_linear_mipmap;
uniform vec3 tint : source_color;
uniform vec2 closure = vec2(0.0);

void fragment() {
    vec2 px = UV * 1254.0;
    vec2 eye = vec2(abs(px.x - 627.0) - 90.0, px.y - 448.0);
    float blink = px.x > 627.0 ? closure.x : closure.y;
    float lid = 1.0 - smoothstep(0.85, 1.18, length(eye / vec2(52.0, 20.0)));
    vec3 skin = texture(portrait, UV).rgb;
    vec3 eyelid = texture(portrait, vec2(UV.x, 481.0 / 1254.0)).rgb;
    float crease = 1.0 - smoothstep(3.0, 9.0, abs(eye.y + eye.x * 0.1));
    skin = mix(skin, eyelid * (0.96 - 0.68 * crease), lid * smoothstep(0.25, 0.88, blink));
    // Fade fine skin variation before it aliases at gameplay distance.
    float detail = 1.0 - smoothstep(1.0, 5.0, length(fwidth(px)));
    float grain = fract(52.982 * fract(dot(floor(px), vec2(0.06711, 0.00584)))) - 0.5;
    ALBEDO = skin * tint * (1.0 + grain * detail * 0.045);
    ROUGHNESS = 0.63 + grain * detail * 0.12;
    SPECULAR = 0.23;
}
