shader_type canvas_item;
uniform vec4 tint : source_color = vec4(0.015, 0.07, 0.27, 0.92);
void fragment() {
    float alpha = texture(TEXTURE, UV).a;
    COLOR = vec4(tint.rgb, tint.a * alpha);
}
