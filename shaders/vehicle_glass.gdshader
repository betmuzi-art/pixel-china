shader_type spatial;
render_mode cull_back, depth_draw_never, specular_schlick_ggx;

uniform float evening = 0.;
varying vec3 world_normal;
varying vec3 window_position;

void vertex(){
    world_normal=MODEL_NORMAL_MATRIX*NORMAL;
    window_position=VERTEX;
}

void fragment(){
    // A single outward face per pane lets the driver and seat backs stay visible.
    float edge=pow(1.-clamp(dot(VIEW,NORMAL),0.,1.),3.);
    vec3 ray=reflect(-VIEW,NORMAL);
    float sky=smoothstep(-.15,.65,(INV_VIEW_MATRIX*vec4(ray,0.)).y);
    vec3 tint=mix(vec3(.018,.074,.117),vec3(.17,.38,.50),sky);
    float u=abs(world_normal.y)>.15 ? window_position.x : window_position.z;
    float glint=fract((u-.57*window_position.y)*.51+.22*ray.x);
    float stripe=step(.89,glint)*.07+step(.975,glint)*.09;
    ALBEDO=tint;
    EMISSION=tint*(.18+.13*evening)+vec3(.73,.88,1.)*stripe*(1.-.8*evening);
    METALLIC=.24;
    ROUGHNESS=.23;
    SPECULAR=.45;
    ALPHA=.36+.38*edge+.12*sky;
}
