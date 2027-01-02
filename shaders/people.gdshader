shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;

uniform bool hero = false;
uniform vec2 grip_angles=vec2(0.);
uniform float evening = 0.;
varying flat float coverage;

// Local +Z is forward. Angles are positive when a hanging limb swings forward.
mat2 swing(float a) {
    float c=cos(a), s=sin(a);
    return mat2(vec2(c,-s),vec2(s,c));
}

void vertex() {
    // Queues stay put. Hide a nearby pedestrian before the eye enters the
    // mesh, including when the player backs into one or changes cameras.
    coverage=1.;
    if (!hero) {
        vec3 to_eye=CAMERA_POSITION_WORLD-MODEL_MATRIX[3].xyz;
        to_eye.y-=clamp(to_eye.y,0.,1.95*length(MODEL_MATRIX[1].xyz));
        coverage=smoothstep(.47,.73,length(to_eye));
    }
    // Matches tools/people.py. Left and right never share a limb vertex.
    int joint=int(round(UV.x));
    float side=sign(VERTEX.x);
    // Pedestrians carry linear fabric RGB and phase (-1 at rest). The hero
    // has authored colours, leaving all four components for locomotion.
    vec4 pose=hero ? INSTANCE_CUSTOM : vec4(INSTANCE_CUSTOM.a,step(0.,INSTANCE_CUSTOM.a),0.,0.);
    if (!hero && UV.y>.5) COLOR.rgb=INSTANCE_CUSTOM.rgb;
    float phase=pose.x, stride=pose.y, run=pose.z*stride, air=pose.w;
    float wave=cos(phase)*stride;
    float passing=sin(phase)*side;
    float forward=wave*side;
    // The torso and its centre-line details must share one vertical offset.
    float flight=.105*run*smoothstep(.60,1.,abs(wave));
    float bob=flight-(.065+.028*run)*wave*wave-.026*run*(1.-wave*wave);
    float seed=dot(INSTANCE_CUSTOM.rgb,vec3(11.,19.,31.));
    if (hero) seed=3.2;
    float breath=.006*sin(TIME*2.4+seed)*(1.-stride)*(1.-air);

    if (joint>=3 && joint<=5) {
        // Equal 32 cm leg links. Solve backwards from the ankle to keep
        // the support sole flat while the free foot clears the pavement.
        float lift=max(0.,-passing);
        float reach=forward*(.27+.055*run)+air*side*.12;
        float rise=flight+lift*lift*(.115*stride+.125*run)+air*(.11+.045*side);
        vec2 hip=vec2(.76+bob,0.);
        vec2 ankle=vec2(.12+rise,reach);
        vec2 delta=ankle-hip;
        float mid=atan(delta.y,-delta.x);
        float flex=acos(clamp(length(delta)/.64,0.,1.));
        mat2 upper=swing(mid+flex);
        mat2 lower=swing(mid-flex);
        vec2 knee=hip+upper*vec2(-.32,0.);
        if (joint==3) {
            VERTEX.yz=hip+upper*(VERTEX.yz-vec2(.76,0.));
            NORMAL.yz=upper*NORMAL.yz;
        } else if (joint==4) {
            VERTEX.yz=knee+lower*(VERTEX.yz-vec2(.44,0.));
            NORMAL.yz=lower*NORMAL.yz;
        } else {
            mat2 toe=swing(-rise*(1.45+.50*run));
            VERTEX.yz=ankle+toe*(VERTEX.yz-vec2(.12,0.));
            NORMAL.yz=toe*NORMAL.yz;
        }
    } else {
        if (joint>=6) {
            float arm=-forward*(.39+.23*run)-.22*run+.23*air*side;
            bool held=hero && side<0. && grip_angles.y>0.;
            mat2 sleeve=swing(held ? grip_angles.x : arm);
            mat2 cuff=swing(held ? grip_angles.y : arm+.045+.18*stride+.61*run+.41*air);
            vec2 shoulder=vec2(1.22,0.);
            vec2 elbow=shoulder+sleeve*vec2(-.26,0.);
            if (joint==6) {
                VERTEX.yz=shoulder+sleeve*(VERTEX.yz-shoulder);
                NORMAL.yz=sleeve*NORMAL.yz;
            } else if (joint==7) {
                VERTEX.yz=elbow+cuff*(VERTEX.yz-vec2(.96,0.));
                NORMAL.yz=cuff*NORMAL.yz;
            } else {
                vec2 grip=elbow+cuff*vec2(-.23,.01);
                mat2 bag=swing(.28*arm-.075*passing*stride);
                VERTEX.yz=grip+bag*(VERTEX.yz-vec2(.73,.01));
                NORMAL.yz=bag*NORMAL.yz;
            }
        } else if (joint==1 || joint==2) {
            if (joint==2) {
                float blink=1.-smoothstep(.012,.085,abs(mod(TIME+seed,3.87)-1.93));
                VERTEX.y=mix(VERTEX.y,1.54,blink*.92);
            }
            mat2 look=swing(.045*sin(TIME*1.27+seed)*(1.-stride));
            VERTEX.xz=look*VERTEX.xz;
            NORMAL.xz=look*NORMAL.xz;
        }
        mat2 lean=swing(-.045*stride-.12*run);
        VERTEX.yz=lean*(VERTEX.yz-vec2(.76,0.))+vec2(.76+bob+breath,0.);
        NORMAL.yz=lean*NORMAL.yz;
    }
}

void fragment() {
    if (coverage<1.) {
        float threshold=fract(52.982*fract(dot(floor(FRAGCOORD.xy),vec2(.06711,.00584))));
        if (coverage<=threshold) discard;
    }
    ALBEDO=COLOR.rgb;
    ROUGHNESS=.87;
    SPECULAR=.18;
    EMISSION=COLOR.rgb*evening*.065;
}
