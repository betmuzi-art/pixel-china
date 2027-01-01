"""A stepped champagne-metal podium, a tall lantern entrance and three towers."""
from mesh import *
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
    return round(2*(profile['curve']*u*u+profile['flare']*max(abs(u)-profile['flare_start'],0)))*.5

def podium(profile):
    for index in range(profile['start'],profile['end']):
        x=index+.5
        d=setback(x,profile)
        with place(x,0,-d,0,'MixFacade'):
            # Each horizontal course has its own height range across the bend.
            span(-.5,.0,d-profile['back'],.5,27.85,-1.10,SLATE)
            stone=rng.choice(['d8c9b7','d8c7b1','d4c3ae','dfcdb4'])
            box(0,3.5,-.57,1,7.,1.28,rng.choice(['5e8799','5b8092','557988']),'Glass')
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
            if abs(x)<5:continue
            box(0,15.85,-.43,1,17.78,1.40,stone,'Bronze')
            for j in range(6):
                y=8.20+2.90*j
                box(0,y,.31,1,.105,.14,'9a8772')
                if index%5==0: box(-.45,y+.94,.298,.055,2.04,.08,'b4a08d')
                if ((index+65)//6+4*j)%7 in (1,3) and abs(x)>9:
                    box(0,y+.94,.34,1,.27,.19,'baa284' if j%3 else COPPER)
            if x<0:
                line=8.1+min(12.,max(0.,(-x-41.)*1.35))
            else:
                line=8.1+min(16.,max(0.,(19.-x)*2.45))+min(9.,max(0.,(x-48.)*1.56))
            if x<0 and x>-30:line=8.1
            y=round(line*2)*.5
            box(0,y,.54,1,1.24,1.04,EDGE)
            box(0,y+.55,1.12,1,.19,.19,CHAMPAGNE,'Light')
            if index>-64:
                prev=abs(x-1)
                last=8.1+min(12.,max(0.,(prev-41.)*1.35)) if x<0 else 8.1+min(16.,max(0.,(19.-prev)*2.45))+min(9.,max(0.,(prev-48.)*1.56))
                last=round(last*2.)/2.
                if abs(y-last)>.5:
                    box(-.42,(y+last)*.5,.67,.25,abs(y-last)+.12,1.19,EDGE)
                    box(-.42,(y+last)*.5+.55,1.30,.17,abs(y-last)+.10,.12,CHAMPAGNE,'Light')
            if abs(x)<32:box(0,24.55,.56,1,.29,.59,CHAMPAGNE,'Rim')
            box(0,6.99,.58,1,.35,1.38,'594a40')
            if index%3==0:
                box(0,2.55,.10,.78,3.25,.24,'b2a18a','Shop')
                box(0,4.19,.27,.8,.125,.08,'ffdb95','Light')
    with place(name='MixEntrance'):
        box(0,12.4,-.31,10,24.8,1.11,'5688a4','Tower')
        for j in range(11):
            x=j-5
            box(x,14.7,.45,.18,19.8,.42,'a9b9b5')
            box(x,14.8,.69,.085,19.66,.08,'ffdfbb','Rim')
        for j in range(6):
            box(0,6+j*3.57,.38,10,.14,.25,'c2c5c6')
        box(0,24.68,1.,10.2,.22,1.38,CHAMPAGNE,'Light')
        box(0,4.9,1.80,13.2,.49,4.14,EDGE)
        box(0,4.82,3.94,13.26,.15,.165,CHAMPAGNE,'Light')
        box(0,5.65,3.63,10,1.14,.68,SLATE)
        lettering('万 象 城',0,5.66,4.06,4.65,.88,IVORY,'Light',px=27,depth=.14)
        for j in range(6):
            x=(j-2.5)*1.52
            box(x,2.1,.56,1.44,4.2,.52,'af9671','Shop')
            box(x,3.42,.88,1.4,.12,.17,CHAMPAGNE,'Light')
            box(x+.47,1.85,.93,.07,.91,.13,'f8ce81')
            box(x-.717,2.1,.90,.095,4.18,.12,COPPER)
        for x in (-5.8,5.8):
            box(x,2.33,3.4,.36,4.66,.36,EDGE)
            box(x,2.4,3.63,.16,4.5,.095,CHAMPAGNE,'Rim')
        box(0,.035,2,10,.07,3.72,'8f4938')
    # Roof, perimeter and service edge.
    with place(name='MixRoof'):
        box(0,27.97,-57,96,.15,38,'968b80')
        for s in [-1,1]:
            box(s*63.96,13.9,-63.75,.24,27.8,36.5,'9c9188')
        for x in range(-58,64,12):
            box(x,14,-82.18,11.75,28,.45,'918a83')
            for y in (3,11,19,25):box(x,y,-82.49,11.68,.92,.24,'425b6f','Windows')

def mixmark():
    with place(10.25,16.4,-.32,0,'MixLogotype'):
        box(0,0,-.94,10.55,6.60,2.2,'695953','Bronze')
        lettering('the',-3.31,1.49,.43,2.18,1.11,'fff0da','Light',font=HEAVY,px=22,depth=.34)
        lettering('mi',-2.65,-.72,.43,3.88,2.90,'fff1da','Light',font=HEAVY,px=31,depth=.34)
        lettering('X',.27,-1.08,.51,2.61,2.61,'f8c37a','Light',font=HEAVY,px=30,depth=.37)
        lettering('C',2.50,-1.43,.48,2.5,2.55,'ffe4b7','Light',font=HEAVY,px=30,depth=.36)
        lettering('万象城',2.72,1.57,.47,4.69,1.41,'fff2d6','Light',px=30,depth=.38)

def mural():
    # Original blue-hour poster with pixel moon, river, stone bridge and stars.
    with place(-17.5,16.96,.86,0,'MixBridge'):
        box(0,0,-2.91,20.9,13.66,5.98,EDGE)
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
        x=21+j*5
        z=-setback(x,profile)+1.38
        with place(x,16.5,z,0,'MixGallery'):
            box(0,0,-1.33,5.06,10.58,3.46,'332e32')
            box(0,0,.5,4.41,9.65,.40,'b0926e')
            box(0,0,.72,4.08,9.23,.17,col,'Poster')
            lettering(label,0,1.63,.85,2.47,2.76,'fff6d4','Poster',px=38,depth=.14)
            for i in range(8):
                box((i-3.5)*.49,-3.55+.34*sin(i+j),.85,.48,1.55+.86*sin(i*.69+j),.10,'efc685','Poster')
            box(0,-.54,.87,1.39,.1,.07,IVORY,'Rim')
    for i in (-46,-34,45,56):
        z=-setback(i,profile)
        with place(i,4.6,z,0,'MixShops'):
            box(0,0,-.9,8.90,1.43,3.65,'25364a')
            lettering({-46:'山 河 咖 啡',-34:'暮 光 书 店',45:'云 上 影 城',56:'拾 味'}[i],0,0,1.02,6.26,.88,IVORY,'Light',px=24)
    with place(44.4,17,-15,0,'MixCinema'):
        box(0,0,-2.,9.45,4.0,5.18,'776254','Bronze')
        lettering('C I N E M A',0,0,.72,7.2,1.15,IVORY,'Light',font=LATIN,px=17)
        box(0,-1.15,.66,6.2,.13,.1,'69d6ea','Light')

def towers():
    for i,(x,z,w,d,top) in enumerate([(-34,-48,23,19,66),(-2,-51,22,22,72),(35,-52,27,21,68)]):
        with place(x,0,z,[12,-23,-12][i],'MixTowers'):
            box(0,(top+28)/2,0,w,top-28,d,['3d5870','405c72','233f5a'][i],'Windows')
            if i<2:
                for u in (-w*.5+1.4,w*.5-1.4):
                    box(u,(top+27)/2,d*.5+.44,1.65,top-29,.42,'71869a')
                    box(u-.48,(top+27)/2,d*.5+.68,.13,top-29,.13,'c4d8d7')
            for j in range(29,top-2,3):
                box(0,j,0,w+.44,.67 if i<2 else .24,d+.44,'9cb2bc' if i<2 else '8399ab')
                if i<2:
                    for u in (-1,1): box(u*(w/2-1.54),j+1.31,d*.5+.15,2.75,2.22,.38,'50667b')
            for k in range(1,int(w/2)):
                u=2*k-w*.5
                box(u,(top+26)/2,d*.5+.29,.13 if i<2 else .075,top-30,.26,'7391a6')
            for sign in (-1,1):
                box(sign*(w*.5-.18),(top+28)/2,0,.68,top-28,d+.69,'7c99aa')
                for k in range(1,int(d/3)):
                    box(sign*(w/2+.225),(top+26)/2,k*3-d/2,.21,top-30,.28,'587489')
            box(0,top-.7,0,w+.66,1.55,d+.58,SLATE)
            box(0,top+.17,0,w+.80,.18,d+.72,'d8e1e0','Rim')
            box(0,top+.85,0,w*.82,1.29,d*.78,'52697d')
            if i==0:
                with place(-2,top-2,d*.5+.69):
                    box(.0,.0,-.23,17.55,3.6,.72,'283845')
                    lettering('I',-6.93,0,.26,.59,2.17,IVORY,'Light',font=HEAVY,px=20)
                    for j,row in enumerate(['01100110','11111111','11111111','01111110','00111100','00011000']):
                        for k,c in enumerate(row):
                            if c=='1':box(-4.50+(k-3.5)*.365,(2.5-j)*.365,.3,.365,.365,.25,'ff383e','Light')
                    lettering('万象城',2.48,0,.3,8.79,2.14,'ffefce','Light',px=32,depth=.32)
            elif i==2:
                lettering('M I X C',5,top-1.22,d*.5+.44,8.7,1.39,'ffebbd','Light',font=HEAVY,px=16,depth=.25)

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
    profile=json.loads((ROOT/'data/landmarks/mixc.json').read_text())['profile']
    podium(profile)
    mixmark()
    mural()
    galleries(profile)
    towers()
    plaza_details(profile)
    save('mixc.glb')

if __name__=='__main__': build()
