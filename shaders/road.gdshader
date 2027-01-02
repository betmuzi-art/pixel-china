shader_type spatial;
render_mode diffuse_lambert;
uniform sampler2D mirror : source_color, filter_linear, repeat_disable;
uniform float evening = 0.;
uniform float rain = 0.;
uniform vec2 junction;
uniform float half_width;
varying vec3 wp;
float hash(vec2 p) {
    vec3 q = fract(p.xyx * vec3(.1031,.1030,.0973));
    q += dot(q,q.yzx+33.33);
    return fract((q.x+q.y)*q.z);
}
float noise(vec2 p){
    vec2 i=floor(p),u=fract(p);
    u=u*u*(3.-2.*u);
    return mix(mix(hash(i),hash(i+vec2(1,0)),u.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),u.x),u.y);
}
void vertex(){wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
    vec2 p=wp.xz;
    vec3 base=COLOR.rgb;
    bool asphalt=wp.y<-.10;
    float fw=max(fwidth(p.x),fwidth(p.y));
    float chips=mix(.5,hash(floor(p*18.)),1.-smoothstep(.03,.12,fw));
    float fleck=mix(.5,hash(floor(p*4.1)),1.-smoothstep(.12,.5,fw));
    float patches=noise(p*.47);
    float wet=rain*smoothstep(.19,.74,patches*.82+fleck*.18);
    float wheel=0.;
    if(asphalt){
        float u=abs(wp.x-junction.x)<half_width?wp.x-junction.x:wp.z-junction.y;
        wheel=1.-smoothstep(.24,.72,abs(abs(mod(u,4.)-2.)-.81));
        base*=.78+.19*chips+.17*fleck+.16*patches-.116*wheel;
        base*=vec3(.82,.89,.97);
    }else{
        vec2 cut=abs(fract(p/vec2(1.5,1.25))-.5);
        base*=.824+.16*chips+.126*fleck+.058*patches;
        float joints = 1.-smoothstep(.05,.17,fw);
        if(wp.y<-.01 || abs(wp.y-.014)<.001){
            // Broad granite courses stay legible at eye level, then fade before aliasing.
            float groove=smoothstep(.485,.498,max(cut.x,cut.y));
            base*=1.-.24*groove*joints;
            base*=1.+.038*(hash(floor(p/vec2(1.5,1.25)))-.5)*joints;
        }
        base*=vec3(1.02,1.,.97);
    }
    SPECULAR=.28+.12*wet;
    ROUGHNESS=.83-.36*wet;
    if(rain>.005){
        vec2 uv=vec2(SCREEN_UV.x,1.-SCREEN_UV.y);
        float flow=noise(vec2(p.x*.9,p.y*1.9)+vec2(0.,TIME*.21))-.5;
        float spread=.0025+.012*(1.-wet);
        uv+=vec2(.0025*flow,(flow+.38*(fleck-.5))*spread*3.);
        vec3 value=texture(mirror,uv).rgb*.4;
        value+=texture(mirror,uv+vec2(0.,spread)).rgb*.3+texture(mirror,uv-vec2(0.,spread)).rgb*.3;
        float fresnel=pow(1.-abs(normalize(CAMERA_POSITION_WORLD-wp).y),3.);
        float k=(asphalt?.78:.31)*rain*(.20+wet*.74)*(.45+fresnel*.85);
        EMISSION=value*k*(.69+evening*.90);
        base*=1.-k*.77;
    }
    ALBEDO=base;
}
