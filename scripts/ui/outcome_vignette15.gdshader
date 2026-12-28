shader_type canvas_item;
void fragment() {
    vec2 d = abs(UV - vec2(0.5)) * 2.0;
    float edge = smoothstep(0.38, 1.0, max(d.x, d.y));
    COLOR = vec4(0.88, 0.015, 0.025, edge * 0.47);
}
