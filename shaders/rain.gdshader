shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform float amount = 0.;
uniform bool sheltered=false;
// Nearby roof footprints in world space. Keep the street visible through doorways.
uniform vec4 roof_rect[8];
uniform vec4 roof_basis[8];
uniform int roof_count=0;
varying float exposure;

void vertex(){
    float t=mod(TIME*17.+INSTANCE_CUSTOM.x*30.,30.);
    vec3 displacement=vec3(.132*(t-14.),14.-t,0.);
    VERTEX+=displacement;
    vec3 point=MODEL_MATRIX[3].xyz+displacement;
    exposure=1.;
    for(int i=0;i<roof_count;i++){
        vec2 delta=point.xz-roof_rect[i].xy;
        vec2 axis=roof_basis[i].xy;
        vec2 local=vec2(dot(delta,axis),dot(delta,vec2(-axis.y,axis.x)));
        if(point.y<roof_basis[i].z && all(lessThan(abs(local),roof_rect[i].zw))){
            exposure=0.;
            break;
        }
    }
}
void fragment(){
    ALBEDO=vec3(.66,.83,.96);
    ALPHA=amount*.27*exposure*(sheltered ? smoothstep(.85,2.,length(VERTEX)) : 1.);
}
