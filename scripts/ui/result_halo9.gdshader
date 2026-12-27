shader_type canvas_item;
render_mode unshaded;

// A continuous rotating sunburst and smooth circular frame. Decorative only:
// no animation callback reads or changes the player's result, wallet or save.
uniform vec4 light_color : source_color = vec4(0.0, 0.75, 1.0, 1.0);
uniform vec4 disk_color : source_color = vec4(0.0, 0.12, 0.23, 1.0);
uniform float spin_speed = 0.65;

void fragment() {
    vec2 p = (UV - vec2(0.5)) * 2.0;
    float r = length(p);
    float a = atan(p.y, p.x) - TIME * spin_speed;
    float rays = pow(max(0.0, 0.5 + 0.5 * cos(a * 12.0)), 1.8);
    float disk = 1.0 - smoothstep(0.675, 0.705, r);
    float glow = smoothstep(0.58, 0.70, r) * (1.0 - smoothstep(0.73, 1.0, r));
    float outer_alpha = glow * (0.10 + 0.54 * rays);
    float alpha = max(disk, outer_alpha);
    vec3 color = mix(disk_color.rgb, light_color.rgb, glow * (0.24 + 0.44 * rays));
    float ring_inner = 1.0 - smoothstep(0.006, 0.014, abs(r - 0.602));
    float ring_outer = 1.0 - smoothstep(0.006, 0.014, abs(r - 0.649));
    float h = (1.0 - smoothstep(0.009, 0.018, abs(p.y))) * smoothstep(0.60, 0.63, abs(p.x)) * (1.0 - smoothstep(0.72, 0.74, abs(p.x)));
    float v = (1.0 - smoothstep(0.009, 0.018, abs(p.x))) * smoothstep(0.60, 0.63, abs(p.y)) * (1.0 - smoothstep(0.69, 0.71, abs(p.y)));
    float ring = max(max(ring_inner, ring_outer * 0.8), max(h, v));
    float glint = pow(max(0.0, cos(a)), 16.0);
    color = mix(color, mix(light_color.rgb, vec3(1.0), 0.30 + 0.45 * glint), ring);
    alpha = max(alpha, ring);
    // Keep the dynamic rays clear of the title and the performance/count text.
    alpha *= smoothstep(0.12, 0.18, UV.y) * (1.0 - smoothstep(0.82, 0.88, UV.y));
    COLOR = vec4(color, alpha);
}
