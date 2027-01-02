shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled, cull_disabled;
void fragment() {
    vec2 delta = (UV - vec2(.5)) * 2.;
    float shade = 1. - smoothstep(.03, 1., dot(delta,delta));
    ALBEDO = vec3(.012,.009,.019);
    ALPHA = shade * .32;
}
