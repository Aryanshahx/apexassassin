shader_type canvas_item;
uniform float rotation_angle = 0.0;
uniform vec4 ray_color : source_color = vec4(0.12, 0.67, 1.0, 0.38);
void fragment() {
    vec2 p = UV * 2.0 - vec2(1.0);
    float radius = length(p);
    float a = atan(p.y, p.x) + rotation_angle;
    float beam = pow(max(0.0, cos(a * 10.0)), 2.0);
    float falloff = 1.0 - smoothstep(0.18, 1.0, radius);
    COLOR = vec4(ray_color.rgb, ray_color.a * beam * falloff);
}
