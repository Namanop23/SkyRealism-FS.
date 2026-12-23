shader_type spatial;
render_mode unshaded, blend_add, cull_front, depth_draw_never, shadows_disabled;

void fragment() {
    float rim = pow(1.0 - abs(dot(normalize(NORMAL), normalize(VIEW))), 2.4);
    ALBEDO = vec3(0.24, 0.52, 1.0) * rim * 1.35;
    ALPHA = clamp(rim * 0.95, 0.0, 1.0);
}
