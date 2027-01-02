shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;
uniform int kind = 0;
uniform int phase = 0;
instance uniform float belt_speed = 0.55;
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
    braking = 0.;
    if(kind==18){
        int code=int(round(INSTANCE_CUSTOM.a));
        braking=float(code & 1);
        if(part==1.) COLOR.rgb=INSTANCE_CUSTOM.rgb;
        if(part==7.) COLOR.rgb*=.78+.09*float((code/2)%5);
        if(part==9. || part==10.){
            int number=code/2;
            int digit=(part==9. ? number/10 : number)%10;
            // All four corners of an unused LED segment collapse together.
            if((int(round(UV.y)) & (1<<digit))==0) VERTEX=vec3(0.);
        }
    }
    if(kind==12){
        vec3 root=MODEL_MATRIX[3].xyz;
        float bend=smoothstep(2.9,7.4,VERTEX.y);
        float breeze=sin(TIME*1.28+root.x*.43+root.z*.2)+.35*sin(TIME*2.22+root.z*.51);
        VERTEX.xz += vec2(.117,.047)*bend*breeze*(1.+rain*.8);
    }
    if(kind==22){
        // UV holds the signed run and rise of one escalator tread in local metres.
        float phase_step=fract(TIME*belt_speed/max(.01,abs(UV.x)))-.5;
        VERTEX.zy+=UV*phase_step;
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
            // Match the two diagonal joints to the staggered diamond aperture grid.
            float u=UV.x+clamp(abs(wn.z)>.5 ? local_pos.x-round(local_pos.x*4.-.5)*.25-.125 :
                local_pos.z-round(local_pos.z*4.-.5)*.25-.125,-.125,.125);
            float course=(local_pos.y-9.3)/1.92;
            vec2 seams=abs(fract(vec2(u/3.+course*.5,u/3.-course*.5))-.5);
            float seam=1.-smoothstep(.008,.023,min(seams.x,seams.y));
            c*=1.-.31*seam*fine;
            float h=clamp((wp.y-7.)*.04,0.,1.);
            vec3 wash=mix(vec3(.075,.044,.034),vec3(.037,.048,.089),h);
            EMISSION=night*(wash+smoothstep(31.5,34.,wp.y)*vec3(.18,.14,.08));
            ROUGHNESS=.62;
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
        float pulse=.5+.5*sin(p.x*.094+p.y*.073+TIME*.13);
        vec3 glow=mix(vec3(.035,.79,.66),vec3(1.16,.56,.048),pulse);
        EMISSION=night*glow*(.82+.15*hash(floor(p*.5)));
        ROUGHNESS=.36;
    } else if(kind==6){
        EMISSION=mix(c*.15,vec3(1.40,.012,.009),night);
    } else if(kind==24){
        EMISSION=c*night*2.25;
        c=mix(vec3(.24,.31,.37),c,night);
        ROUGHNESS=.35;
    } else if(kind==25){
        float rim_color=smoothstep(6.,24.,local_pos.y);
        EMISSION=night*mix(vec3(1.12,.8,.62),vec3(1.8,.12,.055),rim_color);
        c*=.84;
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
        // Office floors light in clusters, apartments vary by individual window.
        float group=hash(floor(coord/vec2(3.,1.))+vec2(7.,13.));
        float warm=step(.76,pane);
        if(tower || kind==20)warm=step(.71,.42*pane+.58*group);
        else if(kind==13)warm=step(.68,pane);
        c*=.77+.18*pane+.20*smoothstep(0.,68.,wp.y);
        if(tower){
            c*=.80+.24*rim+.12*hash(vec2(floor(coord.x),.7));
            // Keep a single sky reflection across each curtain wall. Only
            // the explicitly UV-mapped tower panes use this glass treatment.
            vec3 ray=reflect(-normalize(CAMERA_POSITION_WORLD-wp),wn);
            float sky=smoothstep(-.18,.49,ray.y);
            c+=vec3(.043,.076,.108)*sky*(1.-night)*(.66+.34*rim);
            METALLIC=.18;
        }
        if(kind==13 || kind==20) {
            c=mix(c*1.25,c*.69,rim);
            if(kind==20){
                float band=1.-smoothstep(.18,.23,abs(fract(wp.y/3.+.5)-.5));
                c=mix(c,vec3(.59,.70,.74),band);
                rim*=1.-band;
            }
        }
        vec3 lamp=kind==20 ? vec3(.46,.61,.77) : mix(vec3(1.,.53,.185),vec3(.65,.55,.38),step(.59,group));
        EMISSION=night*mix(vec3(.009,.034,.068),lamp,warm*rim)*step(abs(wn.y),.8)*(tower?.63:1.);
        ROUGHNESS=tower?.23:.38;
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
        float joint=smoothstep(.47,.5,abs(fract(local_pos.y*1.57)-.5));
        c*=(.94+.048*line+.035*grain)*(1.-.18*joint*fine);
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
        }else if(part==1. || part==8.){
            ROUGHNESS=.35;
            SPECULAR=.49;
            METALLIC=.12;
        }else if(part==6.){
            ROUGHNESS=.31;
            METALLIC=.55;
        }else if(part==7.){
            EMISSION=c*(.16+.38*night);
        }
    }
    ALBEDO=c;
}
