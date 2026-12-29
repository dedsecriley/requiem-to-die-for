shader_type spatial;
render_mode cull_disabled;
uniform sampler2D atlas : source_color, filter_linear_mipmap, repeat_disable;
uniform vec3 complexion : source_color;
uniform vec2 closure = vec2(0.0);
// Eye midpoint, eye separation and lip seam in atlas pixels.
uniform vec4 landmarks;
uniform bool spectacles;
uniform float whisker_scale;


void fragment() {
    vec2 face = UV * 1254.0 - vec2(627.0, 448.0);
    float side = abs(face.x);
    float blink = face.x > 0.0 ? closure.x : closure.y;
    float lid = 1.0 - smoothstep(0.8, 1.3, length(vec2(side - 90.0, face.y) / vec2(54.0, 23.0)));
    float x = face.x * landmarks.z / 180.0;
    float y = face.y * (landmarks.w - landmarks.y) / 194.0;
    // Compress wide painted frames and moustaches inside the cheek UV seam.
    if (spectacles) {
        x *= 1.0 + 0.29 * smoothstep(95.0, 166.0, side);
    }
    float upper_lip = smoothstep(98.0, 142.0, face.y) * (1.0 - smoothstep(197.0, 226.0, face.y));
    x *= 1.0 + whisker_scale * upper_lip;
    vec2 sample_px = landmarks.xy + vec2(x, y);
    vec3 painted = texture(atlas, sample_px / vec2(textureSize(atlas, 0))).rgb;
    float edge = max(side + max(face.y - 85.0, 0.0) * 0.38, -face.y * 1.28);
    float fade = max(smoothstep(124.0, 177.0, edge), smoothstep(242.0, 300.0, face.y));
    // Stop the compressed moustache UVs before they sample the ears.
    if (whisker_scale > 0.0) {
        fade = max(fade, smoothstep(0.86, 1.02, abs(x) / landmarks.z));
    }
    if (spectacles) {
        fade *= max(smoothstep(165.0, 187.0, side), smoothstep(76.0, 130.0, abs(face.y)));
    }
    // Match the portrait shading to the neck without washing out inked features.
    vec2 cheek_uv = landmarks.xy + vec2(-0.53 * landmarks.z, 0.42 * (landmarks.w - landmarks.y));
    vec3 cheek = textureLod(atlas, cheek_uv / vec2(textureSize(atlas, 0)), 2.0).rgb;
    vec3 tint = clamp(complexion / max(cheek, vec3(0.025)), vec3(0.3), vec3(1.35));
    vec3 skin = mix(painted * tint, complexion, fade);
    skin = mix(skin, complexion * 0.84, lid * smoothstep(0.2, 0.83, blink));
    ALBEDO = skin;
    SPECULAR = 0.23;
    ROUGHNESS = 0.63;
}
