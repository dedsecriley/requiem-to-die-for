shader_type spatial;
varying vec2 pos;
void vertex(){
	pos = (MODEL_MATRIX * vec4(VERTEX,1.0)).xz;
}
void fragment(){
	vec2 cell = floor(pos*2.3);
	float seed = fract(sin(dot(cell,vec2(13.31,71.38)))*1421.5);
	float t = fract(TIME*0.79+seed);
	vec2 delta = fract(pos*2.3)-0.5;
	float d = length(delta);
	float ring = sin(76.0*(d-t*0.42))*exp(-abs(d-t*0.42)*24.0)*(1.0-t);
	vec2 slope = delta*ring*0.32 + 0.018*sin(pos.yx*23.0+TIME);
	NORMAL = normalize((VIEW_MATRIX*vec4(slope.x,1.0,slope.y,0.0)).xyz);
	float fresnel = pow(1.0-max(dot(NORMAL,VIEW),0.0),3.0);
	ALBEDO = mix(vec3(0.032,0.047,0.028),vec3(0.18,0.22,0.19),fresnel);
	ROUGHNESS = 0.29;
	SPECULAR = 0.39;
}
