shader_type spatial;
uniform sampler2D channel : filter_linear,repeat_disable;
varying vec3 site;
void vertex(){site=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;}
void fragment(){
	// Cut out only the estuary and lake footprint below sea level.
	float s = -site.x;
	if(s>100.0 && s<720.0) {
		vec2 section = texture(channel,vec2((s+.5)/721.,.5)).rg;
		if(abs(site.z-section.x) < section.y) discard;
	}
	ALBEDO=vec3(.032,.198,.279);
	ROUGHNESS=.35;
}
