shader_type sky;
uniform float evening = 0.;
uniform float rain = 0.;
float hash2d(vec2 p){
    vec3 q=fract(p.xyx*vec3(.1031,.1030,.0973));
    q+=dot(q,q.yzx+33.33);
    return fract((q.x+q.y)*q.z);
}
float noise(vec2 p){
    vec2 i=floor(p),u=fract(p);
    u=u*u*(3.-2.*u);
    return mix(mix(hash2d(i),hash2d(i+vec2(1,0)),u.x),mix(hash2d(i+vec2(0,1)),hash2d(i+vec2(1,1)),u.x),u.y);
}
void sky(){
    vec3 d=EYEDIR;
    float y=max(d.y,0.);
    float west=pow(max(0.,dot(d,normalize(vec3(-.91,.13,.40)))),5.);
    vec3 day=mix(vec3(.89,1.12,1.20),vec3(.018,.198,.61),1.-exp(-y*5.8));
    day=mix(day,vec3(.018,.086,.32),smoothstep(.23,1.04,y));
    vec3 dusk=mix(vec3(1.25,.395,.123),vec3(.158,.086,.236),smoothstep(.0,.28,y));
    dusk=mix(dusk,vec3(.008,.021,.102),smoothstep(.12,.57,y));
    vec3 sky=mix(day,dusk,evening)+west*mix(vec3(.45,.29,.135),vec3(1.47,.33,.085),evening);
    if(y>.012){
        vec2 q=d.xz/max(y,.045);
        vec2 drift=vec2(TIME*.0078,TIME*.0032);
        vec2 p=floor((q+drift+vec2(-1.8,2.4))*31.)/31.;
        float n=.55*noise(p*vec2(.76,1.44))+.27*noise(p*2.81)+.13*noise(p*6.3)+.05*noise(p*13.2);
        float cloud=smoothstep(.543,.57,n+rain*.07)*smoothstep(.046,.25,y);
        float level=floor(clamp((n-.545)*10.,0.,2.))*.5;
        vec3 cream=mix(vec3(.54,.74,.922),vec3(1.45,1.39,1.23),level);
        vec3 rose=mix(vec3(.109,.078,.174),vec3(.83,.248,.137),level);
        rose+=vec3(.54,.163,.055)*west;
        sky=mix(sky,mix(cream,rose,evening),cloud*.85);
        float star=step(.99962,hash2d(floor(d.xy*665.)));
        sky+=evening*star*smoothstep(.285,.60,y)*.55;
    }
    COLOR=mix(sky,sky*vec3(.47,.60,.78)+vec3(.052,.066,.095),rain*.74);
}
