shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
varying flat float brake;
uniform float night = 0.;
uniform float wet = 0.;
void vertex(){brake=INSTANCE_CUSTOM.x;}
void fragment(){
    // One shared horizontal patch per vehicle. UV.y=0 is local -Z.
    float x=abs(UV.x-.5)*2.;
    float z=UV.y;
    float contact=(1.-smoothstep(.30,.52,x))*(1.-smoothstep(.128,.20,abs(z-.293)));
    float t=clamp((z-.44)*1.86,0.,1.);
    float twin=(1.-smoothstep(.036,.20+.36*t,abs(x-.27-.08*t)));
    float beam=twin*smoothstep(.43,.55,z)*(1.-smoothstep(.64,1.,z))*(.22+wet*.11);
    float red=(1.-smoothstep(.12,.27,abs(x-.26)))*(1.-smoothstep(.0,.16,z))*.21*(.26+brake);
    float shade=contact*.49;
    float intensity=shade+night*(beam+red);
    ALBEDO=(vec3(.006,.008,.015)*shade+night*(vec3(1.,.77,.388)*beam+vec3(1.,.035,.008)*red))/max(.0001,intensity);
    ALPHA=min(intensity,.63);
}
