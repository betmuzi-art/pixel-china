shader_type spatial;
render_mode blend_mix, cull_back, depth_draw_never;
uniform float evening = 0.0;

void fragment() {
    float edge = pow(1.0 - abs(dot(NORMAL,VIEW)),3.0);
    ALBEDO = vec3(.17,.46,.55);
    ROUGHNESS = .16;
    SPECULAR = .72;
    EMISSION = mix(vec3(.08,.17,.21),vec3(.12,.24,.32),evening) + .35*edge;
    ALPHA = .23 + .39*edge;
}
