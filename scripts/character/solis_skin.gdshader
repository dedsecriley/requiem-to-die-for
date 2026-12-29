shader_type spatial;
render_mode cull_disabled;
uniform sampler2D atlas : source_color, filter_linear_mipmap, repeat_disable;
uniform vec3 complexion : source_color;
uniform vec2 closure = vec2(0.0);
// Eye midpoint, eye separation and lip seam in atlas pixels.
uniform vec4 landmarks;
uniform float tilt;

void fragment() {
    vec2 face = UV * 1254.0 - vec2(627.0, 448.0);
    float side = abs(face.x);
    float blink = face.x > 0.0 ? closure.x : closure.y;
    float lid = 1.0 - smoothstep(0.8, 1.3, length(vec2(side - 90.0, face.y) / vec2(54.0, 23.0)));
    float x = face.x * landmarks.z / 180.0;
    float y = face.y * (landmarks.w - landmarks.y) / 194.0;
    vec2 sample_px = landmarks.xy + vec2(x, y + tilt * x);
    vec3 painted = texture(atlas, sample_px / vec2(textureSize(atlas, 0))).rgb;
    float edge = max(side + max(face.y - 85.0, 0.0) * 0.38, -face.y * 1.28);
    float fade = max(smoothstep(124.0, 177.0, edge), smoothstep(242.0, 300.0, face.y));
    vec3 skin = mix(painted * 0.91 + complexion * 0.09, complexion, fade);
    skin = mix(skin, complexion * 0.84, lid * smoothstep(0.2, 0.83, blink));
    ALBEDO = skin;
    SPECULAR = 0.21;
    ROUGHNESS = 0.66;
}
