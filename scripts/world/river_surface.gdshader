shader_type spatial;
render_mode cull_disabled;
varying vec3 world;
void vertex(){ world = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz; }
void fragment(){
	float range_fade = 1.0-smoothstep(420.,500.,distance(CAMERA_POSITION_WORLD.xz,world.xz));
	float t = UV.x - TIME;
	float ripple = sin(4.3*t + sin(world.z*2.1)) * sin(world.z*3.2 + t*1.7);
	float streak = sin(t*6.1 + 3.2*sin(world.z*9.0) + ripple);
	float foam = max(UV2.y, smoothstep(.81,1.,abs(UV.y))*.35);
	vec3 clear = mix(vec3(.018,.146,.165),vec3(.072,.34,.294),abs(UV.y));
	ALBEDO = clamp(mix(clear,vec3(.75,.91,.86),clamp(foam*(.84+.16*streak)+.026*ripple,0.,1.)), vec3(0.0), vec3(1.0));
	ROUGHNESS = clamp(.24 + foam*.48, .24, .95);
	vec3 n = NORMAL + vec3(.06*ripple,.03*streak,0.);
	if (length(n) > 0.001) NORMAL = normalize(n);
	float bank_fade = 1.0 - smoothstep(.86, 1.0, abs(UV.y));
	ALPHA = mix(.79,.98,foam)*range_fade*bank_fade;
}
