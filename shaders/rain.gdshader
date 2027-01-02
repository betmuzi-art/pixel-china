shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform float amount = 0.;
uniform bool sheltered=false;
void vertex(){
    vec3 anchor=MODEL_MATRIX[3].xyz;
    float t=mod(TIME*17.+INSTANCE_CUSTOM.x*30.,30.);
    VERTEX.y-=t-14.;
    VERTEX.x+=.132*(t-14.)-.132*VERTEX.y*.05;
}
void fragment(){
    ALBEDO=vec3(.66,.83,.96);
    ALPHA=amount*.27*(sheltered ? smoothstep(.85,2.,length(VERTEX)) : 1.);
}
