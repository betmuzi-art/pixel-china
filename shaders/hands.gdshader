shader_type spatial;
render_mode diffuse_lambert, specular_disabled;

uniform bool prop=false;
uniform float model_side=-1.;
uniform float elbow=0.;
uniform float body_lens=0.;

void vertex() {
    // The hero faces +Z and its anatomical right is -X. Each rigid box has
    // a single joint ID, so excluded triangles collapse outside the frame.
    int joint=int(round(UV.x));
    if (prop || (VERTEX.x*model_side>0. && (joint==6 || joint==7))) {
        if (!prop && joint==7) {
            float c=cos(elbow),s=sin(elbow);
            mat2 hinge=mat2(vec2(c,-s),vec2(s,c));
            VERTEX.yz=hinge*(VERTEX.yz-vec2(.96,0.))+vec2(.96,0.);
            NORMAL.yz=hinge*NORMAL.yz;
        }
        vec3 eye=(MODELVIEW_MATRIX*vec4(VERTEX,1.)).xyz;
        // At rest, looking down uses the same perspective as the legs.
        // At eye level, preserve framing of hands and props through zoom.
        float aspect=abs(PROJECTION_MATRIX[1][1]/PROJECTION_MATRIX[0][0]);
        float zoom=1.48256/abs(PROJECTION_MATRIX[1][1]);
        eye.xy*=mix(vec2(zoom*clamp(aspect/1.77778,.58,1.32),zoom),vec2(1.),body_lens);
        // Compress depth only, preserving perspective across the near plane.
        POSITION=PROJECTION_MATRIX*vec4(eye,1.);
        vec4 clip=PROJECTION_MATRIX*vec4(0.,0.,-.115-.135*max(0.,-eye.z),1.);
        POSITION.z=POSITION.w*clip.z/clip.w;
    } else {
        POSITION=vec4(2.,2.,2.,1.);
    }
}

void fragment() {
    ALBEDO=COLOR.rgb;
    ROUGHNESS=.88;
    EMISSION=COLOR.rgb*.055;
}
