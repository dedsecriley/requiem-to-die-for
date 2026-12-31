shader_type spatial;
render_mode cull_disabled;
uniform sampler2D channel : filter_linear, repeat_disable;
uniform sampler2D screen_depth : hint_depth_texture, repeat_disable, filter_nearest;
uniform vec4 swell;
uniform vec4 chop;
uniform float seconds;
uniform float tide;
varying vec3 site;
varying float crest;

void vertex(){
	// Keep two-metre spacing nearby, expanding the outer rings to the horizon.
	vec2 q = VERTEX.xz;
	vec2 far_grid = max(abs(q)-vec2(160.),vec2(0.))/96.;
	q += sign(q)*far_grid*far_grid*far_grid*6000.;
	vec2 p = q + floor((CAMERA_POSITION_WORLD.xz-MODEL_MATRIX[3].xz)/2.)*2.;
	float water = smoothstep(.88,1.03,length(p/vec2(1380.,940.))) * smoothstep(70.,190.,distance(p,vec2(-720.,-787.)));
	vec2 phase = vec2(dot(p,swell.xy)-swell.w*seconds,dot(p,chop.xy)-chop.w*seconds);
	crest = dot(sin(phase),vec2(swell.z,chop.z));
	vec2 slope = (swell.xy*swell.z*cos(phase.x)+chop.xy*chop.z*cos(phase.y))*water;
	site = vec3(p.x,water*(tide+crest),p.y);
	VERTEX = site;
	NORMAL = normalize(vec3(-slope.x,1.,-slope.y));
}
void fragment(){
	float s = -site.x;
	if(s>100.0 && s<720.0) {
		vec2 section = texture(channel,vec2((s+.5)/721.,.5)).rg;
		if(abs(site.z-section.x) < section.y) discard;
	}
	float raw = texture(screen_depth,SCREEN_UV).r;
	float depth = 40.0;
	if (raw > 0.00001) {
		#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
		vec3 ndc = vec3(SCREEN_UV,raw)*2.-1.;
		#else
		vec3 ndc = vec3(SCREEN_UV*2.-1.,raw);
		#endif
		vec4 back = INV_PROJECTION_MATRIX*vec4(ndc,1.);
		if (abs(back.w) > 0.0001) {
			depth = clamp(VERTEX.z - back.z / back.w, 0.0, 80.0);
		}
	}
	float ripple = sin(site.x*1.9+seconds*1.7+sin(site.z*2.1))*cos(site.z*3.5+seconds*2.);
	float breaker = 1.-smoothstep(.14,.86,depth+.13*ripple-.8*crest);
	vec3 sea = mix(vec3(.055,.38,.34),vec3(.008,.094,.159),1.-exp(-depth*.18));
	float foam = clamp(breaker*(.72+.28*ripple),0.,1.);
	ALBEDO = clamp(mix(sea,vec3(.84,.94,.91),foam), vec3(0.0), vec3(1.0));
	vec3 n = NORMAL+vec3(.034*ripple,.014*sin(site.x+seconds),0.);
	if (length(n) > 0.001) NORMAL = normalize(n);
	ROUGHNESS = clamp(.19+.48*foam, .19, .95);
	ALPHA = clamp(.35+depth*.14+foam,.35,.99);
}
