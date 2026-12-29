shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform float age;
uniform float offset;
uniform float strength;
uniform bool fuel;

float hash(vec2 p) {
	return fract(sin(dot(p,vec2(127.1,311.7))) * 43758.5453);
}
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 u = smoothstep(vec2(0.),vec2(1.),fract(p));
	return mix(mix(hash(i),hash(i+vec2(1,0)),u.x),
		mix(hash(i+vec2(0,1)),hash(i+vec2(1)),u.x),u.y);
}
void vertex(){
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0],INV_VIEW_MATRIX[1],INV_VIEW_MATRIX[2],MODEL_MATRIX[3]);
	VERTEX *= length(MODEL_MATRIX[0].xyz);
}
void fragment(){
	vec2 p = UV*5.0 + vec2(offset,age*1.4);
	float n = noise(p)*0.55+noise(p*2.3)*0.3+noise(p*5.1)*0.15;
	float edge = length(UV-0.5)*2.0 + 0.58*(0.5-n);
	float heat = (1.0-smoothstep(0.04,fuel ? 1.25 : 0.24,age+edge*0.18))*strength;
	vec3 smoke = (fuel ? vec3(0.055,0.047,0.043) : vec3(0.135,0.092,0.058))*(n+0.38);
	ALBEDO = mix(smoke,vec3(2.8,0.32+1.3*n*n,0.045)*n*2.0,heat);
	ALPHA = (1.0-smoothstep(0.38,0.99,edge))*(1.0-smoothstep(0.85,4.1,age))*0.82;
}
