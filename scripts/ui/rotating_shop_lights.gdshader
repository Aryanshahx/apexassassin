shader_type canvas_item;
render_mode unshaded;

// Rotating, fading rays are separate from the stationary transparent icon.
// One material per currency keeps the effect independent of reward logic.
uniform vec4 light_color : source_color = vec4(0.12, 0.9, 1.0, 1.0);
uniform float rotation_speed = 0.28;

void fragment() {
	vec2 p = UV - vec2(0.5);
	float radius = length(p);
	float angle = atan(p.y, p.x) - TIME * rotation_speed;
	float spokes = pow(max(0.0, 0.5 + 0.5 * cos(12.0 * angle)), 1.6);
	// Fade fully before the stage edges: the rotating light stays bright but
	// never draws a hard square background behind the transparent icon.
	float falloff = 1.0 - smoothstep(0.25, 0.49, radius);
	float brightness = 0.24 + spokes * 0.76;
	COLOR = vec4(light_color.rgb * (0.70 + 0.30 * spokes), light_color.a * brightness * falloff);
}
