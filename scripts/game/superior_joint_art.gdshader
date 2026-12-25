shader_type canvas_item;
render_mode unshaded;

// A continuous sampled sleeve and fist, rather than a stack of overlapping
// joint cutouts. The shoulder is a normal Node2D pivot; this material bends
// the coherent arm texture around its elbow and wrist. All parameters are in
// the original portrait's pixel coordinates, not screen coordinates.
uniform vec2 source_size = vec2(273.0, 215.0);
uniform vec2 bend_pivot = vec2(65.0, 72.0);
uniform vec2 hand_pivot = vec2(52.0, 108.0);
uniform vec2 proximal_pivot = vec2(65.0, 72.0);
uniform float bend_angle = 0.0;
uniform float hand_angle = 0.0;
varying vec4 vertex_tint;

void vertex() { vertex_tint = COLOR; }

vec2 rotate_around(vec2 p, vec2 pivot, float angle) {
    float c = cos(angle), s = sin(angle);
    vec2 d = p - pivot;
    return pivot + vec2(c * d.x - s * d.y, s * d.x + c * d.y);
}

float axial_weight(vec2 p, vec2 start, vec2 end, float lower, float upper) {
    vec2 axis = end - start;
    float t = dot(p - start, axis) / max(dot(axis, axis), 0.0001);
    return smoothstep(lower, upper, t);
}

void fragment() {
    vec2 p = UV * source_size;
    // Inverse map: the distal end rotates fully, blending smoothly back to
    // the fixed upper arm. This keeps the gripping hand on the elbow pivot.
    float elbow_weight = axial_weight(p, bend_pivot, hand_pivot, 0.04, 0.90);
    p = rotate_around(p, bend_pivot, -bend_angle * elbow_weight);
    float hand_weight = axial_weight(p, proximal_pivot, hand_pivot, 0.54, 0.98);
    p = rotate_around(p, hand_pivot, -hand_angle * hand_weight);
    vec2 uv = p / source_size;
    if (uv.x < 0.0 || uv.y < 0.0 || uv.x > 1.0 || uv.y > 1.0) {
        COLOR = vec4(0.0);
    } else {
        COLOR = texture(TEXTURE, uv) * vertex_tint;
    }
}
