shader_type canvas_item;
render_mode unshaded;

// Sample the selected character without stretching, and clip it to a smooth
// circular medallion so no rectangular cutout can overlap the result ring.
void fragment() {
    vec2 dims = vec2(textureSize(TEXTURE, 0));
    float aspect = dims.x / max(dims.y, 1.0);
    vec2 draw_size = vec2(min(aspect, 1.0), min(1.0 / max(aspect, 0.001), 1.0));
    vec2 uv = (UV - vec2(0.5)) / draw_size + vec2(0.5);
    float inside = step(0.0, uv.x) * step(uv.x, 1.0) * step(0.0, uv.y) * step(uv.y, 1.0);
    float circle = 1.0 - smoothstep(0.93, 0.965, length((UV - vec2(0.5)) * 2.0));
    vec4 image = texture(TEXTURE, clamp(uv, vec2(0.0), vec2(1.0)));
    COLOR = vec4(image.rgb, image.a * inside * circle);
}
