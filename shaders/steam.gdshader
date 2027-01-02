shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled;
uniform float evening = 0.;
varying float opacity;

void vertex() {
    // A whole voxel rises as one, starting and ending transparent.
    float seed = UV.x;
    float age = fract(TIME * UV.y + seed);
    VERTEX.y += age * 1.13;
    VERTEX.x += (.048 + age * .108) * sin(4. * age + seed * 37.);
    VERTEX.z += .095 * age * cos(seed * 12. + 3. * age);
    opacity = smoothstep(0., .14, age) * (1. - smoothstep(.31, 1., age));
}

void fragment() {
    ALBEDO = mix(vec3(.94,.89,.76), vec3(.86,.73,.53), evening);
    ALPHA = .24 * opacity;
}
