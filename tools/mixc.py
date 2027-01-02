"""A stepped champagne-metal podium, a lantern entrance and four towers."""
from mesh import *
import court
import arcade
import mixc_facades as facades
from mixc_towers import towers, skylights
from random import Random
from math import sin, cos, pi
rng=Random(108)
CREAM='d9c8b1'
COPPER='946444'
EDGE='493c3b'
CHAMPAGNE='ffe4ad'
SLATE='263647'
GLAZE='45708b'

def setback(u,profile):
    if 'front_samples' in profile:
        points=profile['front_samples']
        for (x0,y0),(x1,y1) in zip(points,points[1:]):
            if u<=x1:
                return math.floor((y0+(y1-y0)*(u-x0)/(x1-x0))*2+.5)*.5
        return points[-1][1]
    r=min(abs(u),profile['straight_from'])
    return round(2*(profile['curve']*r*r+profile['flare']*max(r-profile['flare_start'],0)+abs(u)-r))*.5

def rear(u,profile):
    boundary=profile['back']-abs(u-profile['rear_corner'])
    insets=profile.get('rear_insets',[])
    for (a,lo),(b,hi) in zip(insets,insets[1:]):
        if a<=u<=b:
            return boundary-lo-(hi-lo)*(u-a)/(b-a)
    return boundary

def ribbon(u):
    if u<0:
        return 9.9+min(10.5,max(0.,(-u-46)*1.16))
    return 8.1+min(16.5,max(0.,(24.-u)*2.06))+min(10.,max(0.,(u-61.)*1.20))

def podium(profile):
    h=profile['height']
    hall=profile['arcade']
    for index in range(profile['start'],profile['end']):
        x=index+.5
        d=setback(x,profile)
        back=rear(x,profile)
        with place(x,0,-d,0,'MixFacade'):
            # Each horizontal course has its own height range across the bend.
            if abs(x)<hall['half_width']:
                # The floor slab still belongs to the original ground footprint.
                edge=d-hall['depth']
                span(-.5,0,d-back,.5,h-.2,edge,SLATE)
                span(-.5,hall['ceiling'],edge,.5,h-.2,-1.10,SLATE)
                span(-.5,0,edge,.5,.026,-1.10,SLATE)
            else:
                span(-.5,0,d-back,.5,h-.2,-1.10,SLATE)
            span(-.5,h-.2,d-back,.5,h,-1.10,'928b84')
            if x<-74 or x>108:
                box(0,14,-.54,1,28,1.18,'425f73','Glass')
                continue
            stone=['e6d1aa','e5cfaa','e0c9a6','e3cfa9'][(index//8)%4]
            glazing=['405768','516877','344c57','486672','324852'][(index//8)%5]
            if abs(x)<hall['door_width']*.5:
                span(-.5,0,-1.21,.5,.029,.47,SLATE)
                span(-.5,hall['door_height']+.052,-1.21,.5,7.,.07,glazing,'Glass')
                box(0,26.32,-.49,1,3.15,1.55,'b2a490','Bronze')
                box(0,27.97,-.43,1,.34,1.91,'eee0ce')
                box(0,27.66,.36,1,.14,.27,'eecb8c','Rim')
                continue
            box(0,3.5,-.57,1,7.,1.28,glazing,'Glass')
            if index%2==0:
                box(-.38,3.4,.16,.16,6.8,.22,'34343a')
                box(-.38,3.4,.28,.055,6.64,.05,'b7a897')
            box(0,.24,.22,1,.48,.50,'6a625b')
            box(0,6.53,.11,1,.6,.41,EDGE)
            box(0,6.18,.26,1,.12,.20,CHAMPAGNE,'Rim')
            # A staggered bronze reveal wraps around all three elevations.
            box(0,26.32,-.49,1,3.15,1.55,'b2a490' if index>-34 else '4e4d57','Bronze')
            box(0,27.97,-.43,1,.34,1.91,'eee0ce')
            box(0,27.66,.36,1,.14,.27,'eecb8c','Rim')
            if x<-32:
                box(0,26.16,.33,.092,2.81,.18,'e2bb85','Rim')
            if abs(x)<6:continue
            box(0,15.85,-.43,1,17.78,1.40,stone,'Bronze')
            for j in range(6):
                y=8.20+2.90*j
                if not (18<x<52 and y<20): box(0,y,.31,1,.073,.14,'b7a283')
                if index%5==0: box(-.45,y+.94,.298,.055,2.04,.08,'b4a08d')
                if ((index+65)//6+4*j)%7 in (1,3) and abs(x)>9:
                    box(0,y+.94,.34,1,.27,.19,'baa284' if j%3 else COPPER)
            # Tangent ribbons are cut at building stations, then joined across the risers.
            y=round(ribbon(x)*4)*.25
            prev_y=round(ribbon(x-1)*4)*.25
            wide=1.55 if x<0 else 1.18
            box(0,y,.56,1,wide,1.08,EDGE)
            box(0,y+wide*.5-.06,1.14,1,.135,.16,CHAMPAGNE,'Light')
            if abs(prev_y-y)>.1:
                box(-.463,(y+prev_y)*.5,.59,.095,abs(y-prev_y)+.73,1.11,EDGE)
                box(-.46,(y+prev_y)*.5+wide*.5-.06,1.19,.16,abs(y-prev_y)+.12,.16,CHAMPAGNE,'Light')
            if 23<x<47:
                box(0,14.9,.50,1,11.7,.68,'4b3b38','Bronze')
                box(0,20.78,.69,1,.28,.86,'926e4b')
            if -47<x<17:box(0,24.55,.56,1,.29,.59,CHAMPAGNE,'Rim')
            box(0,6.99,.58,1,.35,1.38,'594a40')
            if abs(x)<64:
                box(0,4.4,.28,1,.12,.24,'ac9672')
                box(0,1.12,.165,1,.21,.2,'86684c')
                if index%3!=0:
                    box(0,2.14,.145,.84,1.76,.105,glazing,'Shop')
                    box(.02,1.14,.27,.87,.118,.24,'f2c886','Rim')
                    box(-.17,1.42,.28,.32,.49,.18,'b5865f')
                    box(.19,1.35,.29,.25,.35,.15,'cda979')
                if index%8==0: box(0,3.1,.44,.32,6.2,.59,'514742')
    with place(name='MixEntrance'):
        span(-6,hall['door_height'],-.865,6,24.8,.245,'3a6687','Tower')
        span(-3.03,hall['door_height']-.024,-1.32,3.03,hall['door_height']+.074,1.16,EDGE)
        box(0,hall['door_height']-.038,.538,5.83,.039,.128,CHAMPAGNE,'Rim')
        for j in range(13):
            x=j-6
            box(x,14.7,.45,.18,19.8,.42,'a9b9b5')
            box(x,14.8,.69,.065,19.66,.08,'93c3dd','Rim')
        for j in range(6):
            box(0,6+j*3.57,.68,12,.17,.25,'c2c5c6')
        box(0,24.68,1.,12.2,.22,1.38,CHAMPAGNE,'Light')
        box(0,4.9,1.80,13.2,.49,4.14,EDGE)
        box(0,4.82,3.94,13.26,.15,.165,CHAMPAGNE,'Light')
        box(0,5.65,3.63,10,1.14,.68,SLATE)
        lettering('万 象 城',0,5.66,4.06,4.65,.88,IVORY,'Light',px=27,depth=.14)
        # Deep second line of door frames and a glowing transom below the mullions.
        for k in range(5):
            box(0,7.4+k*3.58,.70,11.94,.056,.19,'b2ccdc','Rim')
        for j in range(6):
            if j not in (0,5):continue
            x=(j-2.5)*1.52
            box(x,2.1,.56,1.44,4.2,.52,'af9671','Shop')
            box(x,3.42,.88,1.4,.12,.17,CHAMPAGNE,'Light')
            box(x+.47,1.85,.93,.07,.91,.13,'f8ce81')
            box(x-.717,2.1,.90,.095,4.18,.12,COPPER)
        for k in range(7):
            if k in (2,3,4):continue
            box((k-3)*1.52,2.14,1.005,.104,4.28,.42,'624d40')
            box((k-3)*1.52,2.14,1.226,.045,4.28,.035,'d9bd8c')
        for k in range(5):
            box(0,4.608,1.07+k*.58,11.72,.089,.117,'f6d693','Rim')
        for x in (-5.8,5.8):
            box(x,2.33,3.4,.36,4.66,.36,EDGE)
            box(x,2.4,3.63,.16,4.5,.095,CHAMPAGNE,'Rim')
        box(0,.035,2,10,.07,3.72,'8f4938')
    facades.wing(profile,rear,setback)
    facades.returns(profile,setback)
    skylights(profile)

def tangent(x,profile):
    return math.degrees(math.atan((setback(x+4,profile)-setback(x-4,profile))/8.))

def mixmark(profile):
    # Individual letters on a flush champagne fascia, with bronze returns.
    with place(11.62,16.95,-setback(11.62,profile),tangent(11.62,profile),'MixLogotype'):
        box(0,0,.13,10.9,6.24,1.02,'e2cfab','Bronze')
        for k in range(6):box(0,(k-2.5)*1.02,.662,10.88,.041,.036,'bdaa8b')
        for txt,x,y,w,h,col,font,px in [
                ('the',-3.6,1.32,1.84,.85,'e6ab59',HEAVY,21),
                ('mi',-3.05,-.43,3.34,2.31,'b9e5ee',HEAVY,30),
                ('X',-.04,-.48,2.31,2.58,'cbf5fa',HEAVY,31),
                ('C',1.90,-1.57,1.83,1.74,'ffad38',HEAVY,28),
                ('万象城',3.09,1.04,3.77,1.15,'ffcf71',FONT,32)]:
            lettering(txt,x,y,.85,w,h,'4d3b32',font=font,px=px,depth=.38)
            lettering(txt,x,y,1.07,w,h,col,'Light',font=font,px=px,depth=.074)


def mural():
    # Original blue-hour poster with pixel moon, river, stone bridge and stars.
    with place(-19.4,17.55,-.12,-5,'MixBridge'):
        box(0,0,-.33,20.9,13.66,.94,EDGE)
        box(0,0,.14,20.55,13.35,.28,'e4bf7f','Rim')
        for j in range(66):
            y=6.5-j*.20
            color=mix('192a69','ec8778',min(1,j/48))
            if j>=47: color=mix('3b81a5','173364',(j-47)/19)
            box(0,y,.312,20.20,.20,.056,color,'Poster')
            if abs(y-1.35)<3.62:
                w=round(math.sqrt(3.62**2-(y-1.35)**2)*5)*.4
                box(3.67,y,.37,w,.20,.068,'ffdb9a','Poster')
        for i in range(51):
            u=-10.+i*.4
            for layer,base in enumerate((-.04,-1.07)):
                h=base+sin(u*.69+layer)*.56+cos(u*1.4+layer)*.30+abs(u)*.07
                box(u,(-2.8+h)*.5,.425+layer*.05,.40,2.8+h,.055,['655288','274878'][layer],'Poster')
            y=-2.08-.018*u*u
            box(u,y,.57,.4,.34,.14,'ffb16e','Poster')
            box(u,y+.25,.61,.40,.11,.1,IVORY,'Poster')
            if i%2==0:
                box(u,y+.41,.58,.11,.27,.07,'ffdf9a','Poster')
            if abs(u)<5:
                v=-2.18-.077*u*u
                box(u,v,.54,.40,.4,.07,'ed966a','Poster')
            if i%3==0:
                box(u,rng.uniform(-6.25,-4.2),.51,rng.choice([.34,.7]),.095,.084,'70bed1','Poster')
        for _ in range(26):
            box(rng.randrange(-23,24)*.4,rng.uniform(3.9,6.35),.425,.09,.105,.06,'ffebbf','Poster')
        for j in range(14):
            box(3.7+rng.uniform(-.33,.33),-3.15-j*.225,.72,rng.uniform(.35,2.7),.098,.08,'ffb379','Poster')
        lettering('滹沱月色',-4.60,3.69,.67,9.02,2.12,'fff5d5','Poster',px=40,weight=1,depth=.12)
        lettering('H U T U O   R I V E R',-4.18,1.61,.67,8.91,.57,IVORY,'Poster',font=LATIN,px=16)
        for s in [-1,1]:box(0,s*6.63,.61,20.64,.105,.18,CHAMPAGNE,'Light')

def galleries(profile):
    for j,(col,label) in enumerate([('a2443c','春'),('1e726c','夏'),('b26334','秋'),('385989','冬')]):
        x=26.4+j*5.5
        z=-setback(x,profile)
        with place(x,15.02,z,tangent(x,profile),'MixGallery'):
            box(0,0,.78,5.36,10.34,1.32,'282327')
            box(0,0,1.48,4.78,9.55,.12,'b0926e')
            box(0,0,1.58,4.52,9.26,.11,col,'Poster')
            lettering(label,0,1.63,1.71,2.47,2.76,'fff6d4','Poster',px=38,depth=.11)
            for i in range(8):
                box((i-3.5)*.51,-3.55+.34*sin(i+j),1.7,.508,1.55+.86*sin(i*.69+j),.10,'efc685','Poster')
            box(0,-.54,1.72,1.39,.1,.07,IVORY,'Rim')
    for i,label in [(-47,'山 河 咖 啡'),(-32,'暮 光 书 店'),(-17,'时 间 里'),(14,'云 朵 花 房'),(30,'西 风 市 集'),(46,'云 上 影 城'),(58,'拾 味')]:
        with place(i,4.97,-setback(i,profile),tangent(i,profile),'MixShops'):
            box(0,0,.42,8.90,1.36,1.19,'25364a')
            lettering(label,0,0,1.095,5.75,.77,IVORY,'Light',px=23)
            box(0,-.83,.7,9.34,.20,2.77,'615047')
            box(0,-.82,2.10,9.32,.083,.069,'ffdfa9','Light')
    with place(54.4,15.1,-setback(54.4,profile),tangent(54.4,profile),'MixCinema'):
        box(0,0,.68,9.1,3.4,.92,'dcc499','Bronze')
        lettering('C I N E M A',0,0,1.26,7.45,1.20,'fff0d9','Light',font=LATIN,px=17)
        box(0,-1.2,1.22,6.6,.14,.15,'69d6ea','Light')
    # The west curtain steps down to the arcade under the cinema signage.
    for u,label in [(69,'餐 厅'),(82,'精 品'),(95,'潮 流')]:
        with place(u,0,-setback(u,profile),tangent(u,profile),'MixGallery'):
            facades.glass_bay(0,14.1,.03,6.74,1.05)
            box(0,4.39,1.73,13.82,.16,1.78,EDGE)
            box(0,4.33,2.69,13.82,.111,.14,CHAMPAGNE,'Rim')
            lettering(label,0,5.49,1.59,4.16,1.22,IVORY,'Light',px=20)
    with place(83,0,-setback(83,profile),tangent(83,profile),'MixGallery'):
        box(0,4.07,2.12,13,8.14,1.28,'566672')
        facades.garage(0,2.74)
    with place(99,0,-setback(99,profile),tangent(99,profile),'MixGallery'):
        for j in range(10):
            box(j-4.5,15.42,.84,.77,13.26,.95,'ab937b','Bronze')
        box(0,15.4,1.57,8.6,9.6,.79,EDGE)
        facades.poster(0,15.41,2.04,1)

def plaza_details(profile):
    with place(name='MixTerrace'):
        # Narrow reveal lines follow the nearby carved stone courses.
        for k in range(-24,26):
            u=k*1.5
            d=setback(u,profile)
            for m in range(7):
                z=-d+1.02+1.5*m
                if u< -11 and z>1.:continue
                if abs(u)<5. and z<4.:continue
                c=['aaa7a2','b3afa9','b8b5ae','b7b4ab'][(k*71+m*23)%4]
                if m in (0,6) or k%8==0:c='898e91'
                box(u,-.018,z,1.48,.065,1.48,c,'Road')
        for x,z in [(-13,6.6),(12,5.6),(24,2)]:
            box(x,.28,z,6.35,.56,1.78,'937967')
            box(x,.55,z,6.52,.15,1.89,'dfcdae')
            box(x,.33,z+.905,6.28,.081,.047,'ffe7aa','Rim')
            for i in range(11):
                for j in (-.38,.38):
                    u=x+(i-5)*.545
                    box(u,.82,z+j,.54,rng.choice([.52,.64,.71]),.73,rng.choice(['517d44','688b39','7c973b']),'Leaf')
                    if i%3!=0:box(u,1.19,z+j,.23,.16,.21,rng.choice(['f89c63','f3d56b','ef8068']))
        for x,z in [(-7.3,7.8),(7,7.4)]:
            for side in (-1,1):box(x+side*.98,.22,z,.20,.44,.59,'654c3b')
            for k in range(4):box(x,.48,z-.24+k*.16,2.7,.12,.14,'b88755')
            for k in range(2):box(x,.72+k*.18,z-.26,2.7,.15,.105,'b88755')
        for x in (-19,-15,16,20):
            box(x,28.82,-29,3.2,1.63,6.84,'838789')
            box(x,29.72,-29,3.34,.22,7.,'bdbdb7')
            for j in range(4):box(x,28.45+j*.27,-25.53,2.8,.14,.16,'475463')

def frontage_colliders():
    """Ground-floor stops for the protruding windows, doors and garage bollards.

    The continuous structural wall still covers the upper storeys. A narrow
    extension behind glazing closes the gap between trim and the main shell.
    """
    stops=[]
    for (part,role),rows in groups.items():
        if part not in ('MixEast','MixSouth','MixCorner','MixGallery'):continue
        for x,y,z,w,h,d,c,s,*_ in rows:
            if y-h/2>.35 or (d<.10 and role!='Balustrade'):continue
            pane=role in ('Glass','Shop','Bronze','Balustrade') and w>1 and h>1.52
            if role=='Balustrade' and part=='MixEast':
                stops.append([round(v,4) for v in (x-s*.46,1.8,z-c*.46,w+.48,3.6,1.28,math.degrees(math.atan2(s,c)))])
                continue
            garage=role=='Solid' and h>3 and w>10
            post=role=='Solid' and abs(w-.32)<.001 and abs(h-.96)<.001
            if not (pane or garage or post):continue
            lip=.18 if pane else .03
            extra=0 if post else 1.15
            height=min(3.5,h)
            stops.append([round(v,4) for v in (x+s*(lip-extra)*.5,height*.5,z+c*(lip-extra)*.5,
                         w,height,d+lip+extra,math.degrees(math.atan2(s,c)))])
    return stops


def build():
    rng.seed(108)
    data=json.loads((ROOT/'data/landmarks/mixc.json').read_text())
    profile=data['profile']
    podium(profile)
    mixmark(profile)
    mural()
    galleries(profile)
    towers(data)
    plaza_details(profile)
    court.build(data['court'])
    fixtures=arcade.build(profile['arcade'])
    (ASSETS/'mixc_frontage.json').write_text(json.dumps(frontage_colliders()+fixtures,separators=(',',':'))+'\n')
    save('mixc.glb')

if __name__=='__main__': build()
