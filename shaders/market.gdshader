shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;
uniform int kind = 26;
uniform float evening = 0.;
varying vec3 local;

float sparkle(vec2 p) {
    vec3 q=fract(p.xyx*vec3(.1031,.103,.0973));
    q+=dot(q,q.yzx+33.33);
    return fract((q.x+q.y)*q.z);
}

void vertex(){
    if(kind==28) {
        // UV.x is the nozzle angle and UV.y the full rise, in local metres.
        float beat=.5+.5*sin(1.84*TIME+UV.x*3.+.7*UV.y);
        float top=clamp((VERTEX.y-.53)/UV.y,0.,1.);
        VERTEX.y=.53+(VERTEX.y-.53)*(.29+.71*beat);
        VERTEX.xz+=vec2(cos(UV.x),sin(UV.x))*.54*top*(1.-beat);
    }
    local=VERTEX;
}

void fragment(){
    vec3 col;
    if(kind==28){
        float q=.5+.5*sin(UV.x*2.+TIME*.9);
        col=mix(vec3(.04,.66,1.),vec3(1.,.125,.47),q);
        col+=vec3(.26,.33,.35)*step(.73,fract(local.y*2.7-TIME*2.2+UV.x));
        ROUGHNESS=.21;
        SPECULAR=.72;
    } else {
        bool canopy=kind==27;
        vec2 st=canopy?local.xz:vec2(local.x+local.z,local.y);
        vec2 uv=floor(st*(canopy?6.:11.))/(canopy?6.:11.);
        float t=.51*TIME;
        float y=uv.y+(canopy?2.1:.76)*sin(.36*uv.x+t)+.31*cos(uv.x*.91-.8*t);
        float band=sin(y*.61+t+.14*uv.x);
        float wave=.5+.5*sin(.13*uv.x-.5*t+band);
        col=mix(vec3(.007,.045,.27),vec3(.018,.36,.89),wave);
        col=mix(col,vec3(.23,.035,.52),.53+.39*band);
        col+=vec3(.015,.54,.64)*pow(max(0.,1.-abs(band)),3.);
        float stream=abs(fract(.26*y+.047*uv.x-.08*t)-.5);
        col+=vec3(.36,.72,.64)*pow(max(0.,1.-stream*17.),2.);
        float star=sparkle(uv);
        col+=step(.983,star)*vec3(.94,.86,.47)*(.65+.35*cos(uv.y*2.+t*4.));
        if(canopy){
            vec2 ring=vec2(mod(uv.x-2.*t,30.)-15.,uv.y+2.*sin(t+uv.x*.14));
            float r=length(ring);
            float a=atan(ring.y,ring.x+.0001);
            float flower=abs(r-4.8-1.41*cos(6.*a+t));
            col+=vec3(.94,.21,.39)*(1.-smoothstep(0.,.67,flower));
            col+=vec3(.99,.56,.17)*(1.-smoothstep(.12,2.,r));
        }
        ROUGHNESS=.37;
    }
    ALBEDO=col*.35;
    EMISSION=col*mix(.82,1.57,evening);
}
