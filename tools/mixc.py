"""A stepped champagne-metal podium, a lantern entrance and four towers."""
from mesh import *
import court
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
    return profile['back']-abs(u-profile['rear_corner'])

def ribbon(u):
    if u<0:
        return 9.9+min(10.5,max(0.,(-u-46)*1.16))
    return 8.1+min(16.5,max(0.,(24.-u)*2.06))+min(10.,max(0.,(u-61.)*1.20))

def podium(profile):
    h=profile['height']
    for index in range(profile['start'],profile['end']):
        x=index+.5
        d=setback(x,profile)
        back=rear(x,profile)
        with place(x,0,-d,0,'MixFacade'):
            # Each horizontal course has its own height range across the bend.
            span(-.5,0,d-back,.5,h-.2,-1.10,SLATE)
            span(-.5,h-.2,d-back,.5,h,-1.10,'928b84')
            stone=['e7d4ae','e4d2b2','ddc8a4','e2d0ae'][(index//8)%4]
            glazing=['405768','516877','344c57','486672','324852'][(index//8)%5]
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
        box(0,12.4,-.31,12,24.8,1.11,'3a6687','Tower')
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
            x=(j-2.5)*1.52
            box(x,2.1,.56,1.44,4.2,.52,'af9671','Shop')
            box(x,3.42,.88,1.4,.12,.17,CHAMPAGNE,'Light')
            box(x+.47,1.85,.93,.07,.91,.13,'f8ce81')
            box(x-.717,2.1,.90,.095,4.18,.12,COPPER)
        for k in range(7):
            box((k-3)*1.52,2.14,1.005,.104,4.28,.42,'624d40')
            box((k-3)*1.52,2.14,1.226,.045,4.28,.035,'d9bd8c')
        for k in range(5):
            box(0,4.608,1.07+k*.58,11.72,.089,.117,'f6d693','Rim')
        for x in (-5.8,5.8):
            box(x,2.33,3.4,.36,4.66,.36,EDGE)
            box(x,2.4,3.63,.16,4.5,.095,CHAMPAGNE,'Rim')
        box(0,.035,2,10,.07,3.72,'8f4938')
    # The two back walls meet at the block's southeast corner. Continuous
    # cladding covers the half-metre steps left by the diagonal strips.
    with place(name='MixRoof'):
        for side,end in [(-1,profile['start']),(1,profile['end'])]:
            center=(profile['rear_corner']+end)/2
            length=abs(end-profile['rear_corner'])*math.sqrt(2)
            with place(center,0,-rear(center,profile),side*135):
                box(0,h/2,.02,length,h,1.02,'9c9188')
                box(0,h+.27,.05,length+.4,.54,1.28,CREAM)
                bays=round(length/10)
                for j in range(bays):
                    u=length*((j+.5)/bays-.5)
                    for y in (3.5,10,16,22):
                        box(u,y,.55,length/bays-.65,1.54,.18,'425b6f','Windows')
                    box(u,h-.25,.58,length/bays-.15,.10,.16,CHAMPAGNE,'Rim')
            depth=rear(end,profile)-setback(end,profile)
            box(end,h/2,-rear(end,profile)+depth/2,.24,h,depth+1,'9c9188')
        # Skylights follow the long mall gallery between the two pairs of towers.
        for x,z in [(2,-115),(42,-161),(70,-189)]:
            with place(x,h,z,-45):
                box(0,.5,0,16,1,25,'746f6b')
                for j in range(6):
                    for i in (-1,1):
                        box(i*3.8,1.12,4*j-10,7.23,.24,3.7,'627e8d','Glass')
                for i in (-1,1):box(i*7.8,1.15,0,.33,.32,25,CREAM)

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
    # Side elevations run parallel to the roads past the curved entrance.
    # Recessed blue bays, bronze fins and warm shop canopies break up long runs.
    for u in (-86,-65,78,119):
        with place(u,0,-setback(u,profile),tangent(u,profile),'MixGallery'):
            box(0,11.9,.43,16.8,23.8,1.56,SLATE)
            box(0,12,1.24,15.6,23,.22,'3b6676','Glass')
            for i in range(-5,6):
                box(i*1.5,12,1.52,.22,23.2,.48,CREAM)
            for y in (5.3,10,14.6,19.2,23.6):
                box(0,y,1.47,16,.27,.37,'ae906b','Bronze')
            box(0,4.7,2.23,17.6,.56,3.56,EDGE)
            box(0,4.73,4.07,17.65,.2,.15,CHAMPAGNE,'Light')
            box(0,6.5,1.93,10.4,2.45,.60,'273742')
            lettering('万 象 城',0,6.52,2.32,6.89,1.35,IVORY,'Light',px=22)
    for u in (67,91,103,132):
        with place(u,0,-setback(u,profile),tangent(u,profile),'MixGallery'):
            box(0,4.78,1.2,13.32,.54,2.6,'5b473b')
            box(0,4.78,2.54,13.36,.105,.14,'ffcd8f','Rim')
            for i in (-1,1):
                box(i*6.24,11.51,.77,.55,9.48,.60,COPPER,'Bronze')
                box(i*6.24,11.51,1.12,.16,9.48,.14,CHAMPAGNE,'Rim')
            box(0,11.62,.64,11.7,6.85,.8,'635549','Bronze')
            for k in range(7):
                box((k-3)*1.55,11.62,1.17,1.42,6.5,.47,'44667b','Windows')

def corner_gallery(profile):
    # The south-west return has an open diamond lattice and a full-height glass seam.
    def wall(u,yaw,width,screen):
        with place(u,0,-setback(u,profile),yaw,'MixCorner'):
            box(0,13.7,.32,width,27.4,1.73,'334456','Glass')
            for j in range(round(width/1.8)):
                box(-width/2+j*1.8+.2,13.6,1.26,.115,27.2,.21,'859797')
            for j in range(5):box(0,3.6+j*4.63,1.31,width,.16,.15,'b9bcad')
            box(0,25.72,1.59,width,4.48,.91,CREAM,'Bronze')
            box(0,7.13,1.64,width,.38,1.67,EDGE)
            box(0,7.07,2.53,width,.085,.095,CHAMPAGNE,'Rim')
            if screen:
                # Staggered ivory diagonals, stepped in 25 cm increments.
                for i in range(int(width*4)):
                    for direction in (-1,1):
                        for j in range(3):
                            y=7.54+5.33*j+((i*direction)%14)*.38
                            box((i+.5)/4-width/2,y,1.68,.248,.63,.31,'e1e4d5')
                lettering('万 象 城',0,25.7,2.19,8,1.44,'fff3d1','Light',px=28,depth=.22)
    wall(146,45,24,True)
    wall(159,45,11,False)
    end=profile['end']
    a,b=setback(end,profile),rear(end,profile)
    with place(end,0,-(a+b)*.5,90,'MixCorner'):
        box(0,13.7,.36,b-a,27.4,1.29,'44606c','Glass')
        for i in range(7): box(0,2.4+i*3.91,1.07,b-a,.17,.21,'a6bdbe')
    with place(end-10,0,-rear(end-10,profile),135,'MixCorner'):
        box(0,13.6,.91,26,27.2,1.25,'dac5a3','Bronze')
        box(0,3.4,1.68,26,6.8,.38,'3f5d76','Glass')
        box(0,15.1,1.97,21,12,.69,EDGE)
        for i in range(4):
            box((i-1.5)*4.95,15.1,2.46,4.48,10.65,.33,['986543','d4ac71','88555c','5e8686'][i],'Poster')
        box(0,21.2,2.5,22,.33,2.7,'473e3d')

def towers(data):
    base=data['profile']['height']
    for i,t in enumerate(data['towers']):
        x,z=t['center']
        w,d=t['size']
        apartment=t['use']=='apartment'
        # Heights are measured from the pavement to the top of the plant screen.
        roof=t['height']
        top=roof-4
        mid=(top+base)/2
        rise=top-base
        pitch=rise/t['floors']
        with place(x,0,z,t['yaw'],'MixTowers'):
            glass=['547184','567382','274356','244257'][i]
            box(0,mid,0,w,rise,d,glass,'Windows',
                window_grid=(round(w/2),t['floors'],round(d/3)))
            for j in range(t['floors']):
                y=base+j*pitch
                box(0,y+.42,0,w+.49,.91 if apartment else .27,d+.49,
                    'c1ced1' if apartment else '587181')
                tint=mix('4abaff','ff8972',.5+.48*sin(i*1.46+j*.127))
                box(0,y+.74,0,w+.62,.135 if apartment else .1,d+.62,tint,'Ribbon')
                if apartment:
                    for side in (-1,1):
                        box(side*(w/2-2.2),y+pitch*.57,d*.5+.15,3.25,pitch-.94,.38,'50667b')
                elif j in (0,t['floors']//2):
                    box(0,y+.92,0,w+.54,.81,d+.54,'364f61')
                    box(0,y+1.4,0,w+.60,.12,d+.60,CHAMPAGNE,'Rim')
            # Continuous fins and recessed piers keep the faces legible from the junction.
            for side in (-1,1):
                if apartment:
                    u=side*(w*.5-2.2)
                    box(u,mid-.85,d*.5+.5,1.65,rise-1.7,.42,'71869a')
                    box(u-.48,mid-.85,d*.5+.73,.13,rise-1.7,.13,'c4d8d7')
                for k in range(1,round(w/2)):
                    u=w*(k/round(w/2)-.5)
                    box(u,mid-.85,side*(d*.5+.29),.14 if apartment else .10,rise-1.7,.26,'7391a6')
                for end in (-1,1):
                    box(side*(w*.5-.18),mid,end*d*.5,.82,rise,.92,'91aabb')
                for k in range(1,round(d/3)):
                    box(side*(w/2+.225),mid-.85,d*(k/round(d/3)-.5),.24,rise-1.7,.31,'68849a')
            # Shadow band, illuminated cornice and stepped rooftop mechanical enclosure.
            box(0,top-.75,0,w+.84,1.64,d+1.02,SLATE)
            box(0,top+.19,0,w+1,.22,d+1.18,'d8e1e0','Rim')
            box(0,top+1.33,0,w*.89,2.06,d*.88,'52697d')
            for j in range(3):
                box(0,top+.68+j*.51,0,w*.89+.14,.19,d*.88+.14,'344f66')
            box(0,top+2.5,0,w*.90,.28,d*.9,'a7bec7')
            box(0,top+3.32,0,w*.57,1.36,d*.56,'667f91')
            if i==0:
                with place(-2,top-2,d*.5+.98):
                    box(.0,.0,-.23,17.55,3.6,.72,'283845')
                    lettering('I',-6.93,0,.26,.59,2.17,IVORY,'Light',font=HEAVY,px=20)
                    for j,row in enumerate(['01100110','11111111','11111111','01111110','00111100','00011000']):
                        for k,c in enumerate(row):
                            if c=='1':box(-4.50+(k-3.5)*.365,(2.5-j)*.365,.3,.365,.365,.25,'ff383e','Light')
                    lettering('万象城',2.48,0,.3,8.79,2.14,'ffefce','Light',px=32,depth=.32)
            elif i==2:
                lettering('M I X C',5,top-1.63,d*.5+.76,12.5,1.88,'ffebbd','Light',font=HEAVY,px=16,depth=.25)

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

def build():
    rng.seed(108)
    data=json.loads((ROOT/'data/landmarks/mixc.json').read_text())
    profile=data['profile']
    podium(profile)
    mixmark(profile)
    mural()
    galleries(profile)
    corner_gallery(profile)
    towers(data)
    plaza_details(profile)
    court.build(data['court'])
    save('mixc.glb')

if __name__=='__main__': build()
