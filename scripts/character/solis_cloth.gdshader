shader_type spatial;
render_mode cull_disabled;
uniform vec3 dye : source_color;
uniform int style;
uniform bool sleeve;

void fragment() {
    vec2 p = vec2(abs(UV.x), mod(UV.y, 2.0));
    float aa = max(0.0008, length(fwidth(p)));
    float close = 1.0 - smoothstep(0.004, 0.014, aa);
    vec3 cloth = dye;
    if (sleeve) {
        float cuff = style == 1 ? 0.66 : 0.30;
        vec3 fabric = style == 1 ? vec3(0.46,0.33,0.22) : vec3(0.64,0.31,0.33);
        float bare = max(smoothstep(cuff-aa,cuff+aa,p.x), 1.0-smoothstep(0.065,0.085,p.x));
        cloth = mix(fabric, dye, bare);
    } else if (style == 7 || style == 10 || style == 9) {
        vec2 cell = fract(UV * 18.0) - 0.5;
        float petal = 0.23 + 0.075*cos(5.0*atan(cell.y,cell.x));
        float motif = style == 9 ? abs(cell.x)+abs(cell.y)-0.32 : length(cell)-petal;
        cloth = mix(dye, vec3(0.94,0.71,0.39), (1.0-smoothstep(-0.04,0.04,motif))*close);
    } else if (UV.y < 2.0) {
        float neck = 1.402 + p.x * 2.1;
        float collar = smoothstep(neck-aa, neck+aa, p.y);
        if (style == 1 || style == 4) collar = 0.0;
        if (style == 1) cloth *= mix(1.0,0.54,smoothstep(0.055,0.078,p.x));
        cloth = mix(cloth, mix(dye,vec3(0.78,0.68,0.51),0.52),collar);
        cloth *= 1.0 - 0.32*(1.0-smoothstep(0.0,aa+0.003,abs(p.y-neck)));
        float seam = abs(p.x-0.012);
        if (style == 0 || style == 2) {
            vec2 pocket = abs(vec2(p.x-0.077,p.y-1.312))-vec2(0.045,0.051);
            seam = min(seam,abs(max(pocket.x,pocket.y)));
        }
        cloth *= 1.0 - 0.38*(1.0-smoothstep(0.0,aa+0.001,seam))*close;
        float button = length(vec2(p.x,mod(p.y,0.069)-0.0345));
        cloth = mix(cloth, vec3(0.24,0.15,0.082), (1.0-smoothstep(0.004,0.006+aa,button))*close);
    }
    ALBEDO = cloth;
    ROUGHNESS = 0.81;
    SPECULAR = 0.16;
}
