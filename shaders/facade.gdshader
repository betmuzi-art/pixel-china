shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;
uniform int kind = 0;
uniform int phase = 0;
uniform float evening = 0.0;
uniform float rain = 0.0;

varying vec3 wp;
varying vec3 local_pos;
varying vec3 wn;
varying flat float part;
varying flat float braking;
float hash(vec2 p) {
    vec3 q = fract(p.xyx * vec3(.1031,.1030,.0973));
    q += dot(q,q.yzx+33.33);
    return fract((q.x+q.y)*q.z);
}
void vertex(){
    part = floor(UV.x+.5);
    braking = INSTANCE_CUSTOM.a;
    if(kind==18){
        if(part==1. || part==7.) COLOR.rgb = INSTANCE_CUSTOM.rgb;
        if(part>=6.){
            float angle = sign(VERTEX.x)*(INSTANCE_CUSTOM.a-.5)*(part==6.?1.03:-.80);
            float pivot = part==6.?.695:1.26;
            float c=cos(angle),s=sin(angle);
            VERTEX.yz=mat2(vec2(c,s),vec2(-s,c))*(VERTEX.yz-vec2(pivot,0))+vec2(pivot,0);
            NORMAL.yz=mat2(vec2(c,s),vec2(-s,c))*NORMAL.yz;
        }
    }
    if(kind==12){
        vec3 root=MODEL_MATRIX[3].xyz;
        float bend=smoothstep(2.9,7.4,VERTEX.y);
        float breeze=sin(TIME*1.28+root.x*.43+root.z*.2)+.35*sin(TIME*2.22+root.z*.51);
        VERTEX.xz += vec2(.117,.047)*bend*breeze*(1.+rain*.8);
    }
    local_pos=VERTEX;
    wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    wn=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment(){
    vec3 c=COLOR.rgb;
    vec2 p=abs(wn.y)>.8?wp.xz:vec2(abs(wn.x)>abs(wn.z)?wp.z:wp.x,wp.y);
    float footprint=max(fwidth(p.x),fwidth(p.y));
    float fine=1.-smoothstep(.08,.38,footprint);
    float grain=mix(.5,hash(floor(p*5.)),fine);
    float night=evening;
    ROUGHNESS=.84;
    SPECULAR=.25;
    if(kind==0 || kind==1){
        float cell=hash(floor(p*(kind==1?.61:1.9)));
        c*=.953+.052*grain+.046*cell;
        if(kind==1){
            // Thin seams between ivory rain-screen panels.
            vec2 grid=abs(fract((p+vec2(.05,.0))/vec2(3.,1.92))-.5);
            float seam=smoothstep(.482,.499,max(grid.x,grid.y));
            c*=1.-.11*seam*fine;
            float h=clamp((wp.y-7.)*.04,0.,1.);
            float wave=.5+.5*sin(p.x*.133+p.y*.19);
            vec3 wash=mix(vec3(.24,.084,.038),vec3(.052,.072,.29),h);
            EMISSION=night*(wash*(.3+.16*wave)+vec3(.014,.010,.024));
            ROUGHNESS=.64;
        }
    } else if(kind==2 || kind==3 || kind==4){
        vec3 ray=reflect(-normalize(CAMERA_POSITION_WORLD-wp),wn);
        float panel=floor(p.x*.76);
        float strip=hash(floor(p*vec2(.68,.31)));
        float tint=hash(vec2(panel,27.));
        float height=smoothstep(-.3,.38,ray.y);
        vec3 glazing=mix(vec3(.016,.057,.084),vec3(.235,.47,.60),height);
        // The plaza reflection probe supplies the actual surrounding skyline.
        c=mix(c,glazing,.55)*(.73+.22*tint+.18*strip);
        ROUGHNESS=.13+.035*strip+rain*.035;
        SPECULAR=.78;
        METALLIC=.36;
        EMISSION=c*.14;
        vec3 lit=mix(vec3(.031,.09,.18),vec3(.87,.396,.108),smoothstep(.22,.8,strip));
        if(kind==3)lit*=vec3(1.4,1.24,1.0);
        if(kind==4)lit=vec3(.01,.315,.69)*(.35+strip);
        EMISSION+=night*lit*.58;
        if(kind==2 && wp.y<2.7)EMISSION*=.28;
    } else if(kind==5){
        float pulse=.5+.5*sin(p.x*.133+p.y*.24+TIME*.27);
        vec3 glow=mix(vec3(.23,.28,1.58),vec3(1.59,.65,.13),pulse);
        EMISSION=night*glow*(.9+.47*hash(floor(p*.5)));
        ROUGHNESS=.36;
    } else if(kind==6){
        EMISSION=mix(c*.15,vec3(1.6,.53,.07),night);
    } else if(kind==7 || kind==8){
        EMISSION=c*((kind==7?.46:.15)+1.38*night);
    } else if(kind==9){
        // Pixel express on the viaduct. All lettering stays on the original geometry.
        vec2 pixel=floor(vec2(72.+dot(local_pos.xz-vec2(-30.85,-5.15),vec2(7.0710678)),250.-local_pos.y*10.));
        float x=mod(pixel.x-floor(mod(TIME*18.+107.,267.))+114.+267.,267.);
        float y=pixel.y-125.;
        if(y>=0. && y<13. && x<105.+floor(y*.5)*2.6 && pixel.x>=0. && pixel.x<144.){
            c=vec3(1.,.91,.72);
            if(y>=3. && y<7. && (x<96.?mod(x,8.)<6.:x>98.))c=vec3(.014,.122,.201);
            if(y>8. && y<11.)c=vec3(.94,.032,.014);
        }
        EMISSION=c*(.97+.12*night);
        c*=.11;
        SPECULAR=0.;
    } else if(kind==11 || kind==13 || kind==20){
        // Tower UVs count bays and floors. Other buildings retain the street grid.
        bool tower=kind==11 && UV.y>0.;
        vec2 coord=tower ? UV : p*vec2(.355,.333);
        if(tower) coord.x+=dot(round(wn.xz*100.),vec2(13.,7.));
        float pane=hash(floor(coord));
        float rim=step(.11,fract(coord.x))*step(tower?.24:.17,fract(coord.y));
        float warm=step(.76,pane);
        c*=.77+.18*pane+.20*smoothstep(0.,68.,wp.y);
        if(tower){
            c*=.80+.24*rim+.12*hash(vec2(floor(coord.x),.7));
        }
        if(kind==13 || kind==20) {
            c=mix(c*1.25,c*.69,rim);
            if(kind==20){
                float band=1.-smoothstep(.18,.23,abs(fract(wp.y/3.+.5)-.5));
                c=mix(c,vec3(.59,.70,.74),band);
                rim*=1.-band;
            }
        }
        EMISSION=night*mix(vec3(.009,.034,.068),vec3(.86,.47,.16),warm*rim)*step(abs(wn.y),.8);
        ROUGHNESS=.38;
        SPECULAR=.38;
    } else if(kind==12){
        // Distant leaf noise rolls off before it can sparkle.
        float cell=hash(floor(p*2.));
        c*=.81+.22*grain+.17*cell;
        c*=mix(vec3(.73,.89,1.02),vec3(1.14,1.06,.88),smoothstep(2.5,6.2,wp.y));
        ROUGHNESS=.77;
        SPECULAR=.16;
        BACKLIGHT=c*.34;
    } else if(kind>=14 && kind<=17){
        int channel=(c.g>c.r)?2:(c.g>.22?1:0);
        if(channel==phase){
            EMISSION=c*(1.34+1.62*night);
        }else{c=vec3(.025,.043,.052);}
    } else if(kind==21){
        float line=hash(vec2(floor(local_pos.y*1.8),floor(local_pos.x*.19)));
        c*=.91+.1*line+.05*grain;
        float gold=mix(.2,.77,1.-smoothstep(6.,24.,local_pos.y));
        EMISSION=vec3(.26,.119,.034)*night*gold;
        ROUGHNESS=.59;
    } else if(kind==19){
        EMISSION=c*(.87+.25*night);
        c*=.14; SPECULAR=0.;
    } else if(kind==18){
        if(part==2.){
            ROUGHNESS=.20; SPECULAR=.6; METALLIC=.24;
            EMISSION=vec3(.009,.025,.031)+night*vec3(.03,.03,.038);
        }else if(part==3. || part==4.){
            EMISSION=c*(.23+night*2.65+(part==4.?braking*1.5:0.));
        }else if(part==1.){
            ROUGHNESS=.46;
        }
    }
    ALBEDO=c;
}
