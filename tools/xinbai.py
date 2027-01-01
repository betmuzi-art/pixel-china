"""Xinbai Plaza. The main atrium faces the junction to the south-west.
The outer perforated rain screen, the glass and the sign are separate solids.
"""
from math import sin, cos, atan2, pi, exp, sqrt, floor, ceil
from random import Random
from mesh import *
rng = Random(531)
GLASS = ['477f95','416f8e','6899a9','50839b','55899f','5f94ae']
WHITE='f2efdf'
RED='cf2531'
PLAN=json.loads((ROOT/'data/landmarks/xinbai.json').read_text())['quarter_circle']

def contour():
    """Quarter-circle corner expressed as a staircase of half-metre treads."""
    for i in range((PLAN['back']+PLAN['z'])*4):
        z=-PLAN['back']+i*.25
        yield -36,z+.125,-90,z+.125+20-pi*5
    x,z=-20,0
    while x<0 or z<20:
        dx = x<0 and (z==20 or abs((x+.5)**2+z*z-400) < abs(x*x+(z+.5)**2-400))
        for _ in range(2):
            u,v=(x+.125,z) if dx else (x,z+.125)
            yield u-16,v-20,0 if dx else -90,20*(atan2(u,v)+pi/4)
            if dx: x+=.25
            else: z+=.25
    for i in range(208):
        x=-16+i*.25+.125
        yield x,0,0,pi*5+x+16

def bottom(s):
    # A tall arch over the LED corner and a second low scallop over the east doors.
    return round((8.12+19.55*exp(-(abs(s)/18.35)**2.67)+2.70*exp(-((s-53)/9.3)**2))*2)/2

def facade():
    # The podium has a continuous blue-glass core behind both the flanks and the bends.
    back=PLAN['back']
    with place(name='Atrium'):
        span(-35.05,0,-back+.15,35.9,33.28,-20.0,'426173')
        span(-16,0,-20,35.9,33.28,-.95,'476a7e')
        for i in range(38):
            x=-(i+.5)*.5
            z=sqrt(max(0,19*19-(x-.25)**2))
            span(-16+x-.25,0,-20.1,-16+x+.25,33.28,-20+z,'416c83')
        for x in range(3):
            box(5+x*6,34,-27,4.9,1.6,6,'b8bfc2')
            for k in range(3): box(5+x*6,33.7+.35*k,-23.94,4.65,.18,.11,STEEL)
        span(-23,33.28,-50,15,35,-32,'a2b7bd')
        box(-4,35,-41,38.4,.28,18.4,WHITE)
        # Raised strip skylight and mechanical plant serving the north hall.
        with place(0,33.28,-back+29):
            box(-4,.55,0,18,1.1,35,'a2b7bd')
            box(-4,1.13,0,18.44,.18,35.44,WHITE)
            for row in range(8):
                for x in (-8.2,.2):
                    box(x,1.32,-14+row*4,7.86,.24,3.55,'638396','Glass')
            for z in range(-12,16,7):
                box(20,.92,z,6,1.84,5,'bbc4c7')
                box(20,1.92,z,6.35,.18,5.35,WHITE)
                for x in (18.6,21.4):
                    box(x,2.08,z,2.25,.16,3.86,STEEL)
    for i,(x,z,angle,s) in enumerate(contour()):
        wall=bottom(s)
        # A dark reveal and a thin stepped cap trace the profile without smooth bevels.
        with place(x,0,z,angle,'Cladding'):
            top=33.75
            if i%2==0:
                box(.125,33.87,-.18,.5,.24,1.26,WHITE)
                box(.125,33.57,-.19,.5,.11,1.12,'b6c0c1')
                box(.125,wall-.38,-.39,.5,.72,1.76,'353b44')
                box(.125,wall-.56,.515,.5,.28,.13,'554e4b')
                box(.125,wall-.061,.57,.5,.16,.27,'ffd09c','ArchLight')
                box(.125,wall-.74,-.36,.5,.084,1.5,'211f28')
                if abs(s)<35:box(.125,wall-.657,.24,.5,.085,.24,'ffd49e','Rim')
                box(.125,33.73,.392,.5,.085,.21,'ffe4a5','Rim')
            # Perforations on a staggered lattice. The aluminium is solid between
            # apertures, with a real 34 cm reveal from the face to the glazing.
            holes=[]
            for j in range(13):
                cy=9.3+j*1.92
                offset=1.5*(j%2)
                dx=abs((s-offset+1.5)%3-1.5)
                scale=1-(j/14)**1.55
                hw=.954*scale
                if dx >= hw: continue
                hh=round(1.49*scale*(1-dx/hw)*6)/6
                if hh<=0 or cy-hh<wall+.18: continue
                holes.append((cy-hh,cy+hh,j))
            last=wall
            col='e8e8de'
            def panel(y0,y1):
                # Store the local perimeter and course in UV for the diagonal metal joints.
                if y1>y0:
                    box(0,(y0+y1)*.5,-.04,.25,y1-y0,.62,col,'Ceramic',window_grid=(s,0.))
            for a,b,j in holes:
                panel(last,a)
                # Warm-to-cool pixel lighting stays behind the metal lips.
                tint=['387184','468996','407686','355971'][int((s+99)//3+j)%4]
                span(-.125,a-.01,-.48,.125,b+.01,-.26,tint,'Diamond')
                last=b
            panel(last,top)
        with place(x,0,z,angle,'Curtain'):
            # Glass courses continue inside the stepped reveals.
            if i%2 == 0:
                box(.125,(wall-.69)*.5,-.94,.5,wall-.69,.86,GLASS[int((s+120)//4.5)%6],'Glass')
                box(.125,4.72,-.40,.50,.60,1.2,'1c3140')
                for j in range(1,8):
                    y=4.9+j*3.5
                    if y<wall-.25:
                        box(.125,y,-.38,.50,.16,.24,'2a4859')
                        box(.125,y-.22,-.395,.5,.11,.22,'94b6c4')
                if i%6==0:
                    box(-.045,wall*.5,-.34,.12,wall-.32,.26,'263f52')
                    box(-.05,wall*.5,-.18,.045,wall-.32,.06,'91aeb3')
                if abs(s)<21:
                    box(.125,5.1,.05,.5,.26,2.75,INK)
                    box(.125,5.25,.72,.5,.16,1.55,'b5906d')
                    box(.125,5,1.46,.5,.14,.08,IVORY,'Rim')
    # The arch has a continuous illuminated inner edge across each stair in the shell.
    last=None
    with place(name='ArchJoints'):
        for x,z,a,s in contour():
            y=bottom(s)
            if last is not None and last!=y:
                with place(x,0,z,a):
                    box(-.117,(y+last)*.5-.08,.575,.119,abs(y-last)+.08,.28,'ffe1af','ArchLight')
            last=y
    # Northern return and service walls, parapets and plant.
    with place(name='Returns'):
        box(35.98,16.82,-back/2,.4,33.64,back,'b9c7cc')
        box(0,16.82,-back+.1,72,33.64,.40,'bac6c7')
        for z in range(8-back,-6,4):
            box(36.2,17,z,.25,32.5,.35,'ebeee9')
        for y in (5,12,19,26,32):
            box(36.24,y,-back/2,.28,1.1,back-1,'426077','Glass')
        for x in range(-35,36,4):
            box(x,17,-back-.18,.48,33.6,.35,'dbe0dd')
        for x in range(-30,30,10):
            box(x,3.1,-back-.23,6.8,5.8,.3,'516472')
        box(0,33.64,-back+.5,72,.35,1.25,WHITE)
        box(35.5,33.64,-back/2,1.25,.35,back,WHITE)

def sign(x,y,z,scale):
    with place(x,y,z,0,'XinbaiLetters'):
        k=scale
        # Eight red enamel petals with small ivory counters, derived on a local grid.
        for j in range(-19,20):
            for i in range(-19,20):
                r=sqrt(i*i+j*j)
                t=atan2(j,i)
                if r>16.3+2.25*cos(t*8): continue
                if 9<r<15.8 and abs(sin(t*4))<.23 and cos(t*8)>.65: continue
                if r<2.3: continue
                box((-9+i*.132)*k,j*.132*k,0,.132*k,.132*k,.40*k,RED,'Letter')
        for i,ch in enumerate('新百广场'):
            lettering(ch,(-4.18+i*3.9)*k,.75*k,0,3.48*k,2.86*k,RED,'Letter',px=70,weight=1,depth=.30*k)
        lettering('XINBAI PLAZA',1.65*k,-1.5*k,.02*k,14.9*k,.98*k,RED,'Letter',font=LATIN,px=23,depth=.30*k)

def tower():
    # Stepped, cylindrical glass lift shaft and illuminated crown.
    with place(40.1,0,-3.6,0,'LiftTower'):
        for i in range(-9,10):
            d=round(sqrt(4.75**2-(i*.5)**2)*2)/2
            # Each circular course fills its own height range. On the stepped
            # sides the bright bands and dark backing must never share a face.
            glass=rng.choice(['87abba','669aaa','90b6c1','77a4b6'])
            def course(y0,y1,extra,col,role='Solid'):
                box(i*.5,(y0+y1)/2,0,.5,y1-y0,2*d+extra,col,role)
            previous=0
            for y in range(1,8):
                course(previous,4.7*y-.155,0,glass,'Tower')
                course(4.7*y-.155,4.7*y+.155,.24,'b1c7c9')
                previous=4.7*y+.155
            course(previous,34.3,0,glass,'Tower')
            previous=34.3
            for j in range(8):
                y=34.52+j*.59
                course(previous,y-.085,.24,'415568')
                course(y-.085,y+.085,.34,'83e7eb','Rim')
                previous=y+.085
            course(previous,39.185,.24,'415568')
            course(39.185,39.415,.36,'dedad1')
            if i%3==0:
                box(i*.5,17, d+.06,.09,33.9,.13,'e9e1cb')
        box(.2,2,4.9,4.5,4,.45,INK)
        for i in (-1,1): box(.2+i,1.8,5.12,1.87,3.5,.10,'486476','Shop')
    with place(name='EastWing'):
        box(52,15.2,-17,21,13,12,'386074','Glass')
        for i in range(10):
            box(43.2+2*i,15.2,-10.8,.17,13,.28,'8dabad')
        for i in (9,12.45,15.6,19.1,21.75):
            box(52,i,-10.8,20,.2,.5,'c6cbca')
        box(82,12,-31,40,24,53,'dae1de')
        for x in range(62,102):
            box(x+.5,2.8,-4.3,1,5.6,.45,GLASS[x%6],'Shop')
            if x%2==0:
                for j in range(7):
                    w=1.26-.14*j
                    for k in (-1,0,1):
                        box(x+.4+(j%2)+.3,7.2+2.4*j+k*w*.57,-4.46,w*(1-.5*abs(k)),w*.61,.15,'6194a0','Diamond')
        box(82,5.4,-4.15,40,.4,1.35,'977a67')
        box(82,5.72,-3.5,40,.16,.2,IVORY,'Rim')
        box(82,24,-31,40.5,.45,53.5,WHITE)
        box(83,21.1,-4.12,20,5.6,1.12,INK)
        lettering('S E L F',83,21.1,-3.48,12.6,2.6,'edf7ec','Light',font=HEAVY,px=16)

def entrance(w):
    # All entrance pieces are expressed in the local wall plane.
    box(0,2.45,-.22,w,4.90,.34,'183240')
    for i in range(int(w//1.55)):
        n=int(w//1.55)
        u=w/n
        x=-w*.5+(i+.5)*u
        box(x,2.11,-.02,u-.1,4,.18,rng.choice(['81999a','8dacae','7f9da4','558592']),'Shop')
        box(x,3.23,.085,u-.1,.10,.1,'eee1be')
        box(x,.34,.085,u-.1,.21,.10,'8f9a99')
        box(x+u*.33,1.48,.125,.05,.74,.13,'f6cf87')
        box(x,2.18,.106,u-.12,.09,.07,'a63531')
        box(x,4.30,.07,u-.1,.13,.20,'ffcd72','Light')
        if i%4==0:
            box(x-.6,2.34,.19,.38,4.68,.66,'9c8f80')
            box(x-.6,2.54,.55,.12,4,.08,'ffdb86','Rim')
    box(0,4.82,.83,w+.36,.45,2.65,'394753')
    box(0,4.91,2.18,w+.48,.17,.18,'f0b875','Light')
    box(0,5.81,.55,w+.12,1.76,.53,'433b37')
    box(0,6.76,.01,w+.22,.18,.94,'d3ae79')
    lettering('新 百 广 场',0,5.91,.90,min(w*.67,8.25),1.23,'fff0b9','Light',px=36,weight=0,depth=.13)

def shops():
    with place(-30.02,0,-5.98,-45,'SouthwestDoors'):
        entrance(14)
        for side in (-1,1):
            box(side*7.08,2.47,.49,.38,4.94,2.18,'394653')
            box(side*7.08,2.45,1.61,.22,4.84,.085,'d2aa75','Rim')
        for k in range(7):
            box((k-3)*1.92,4.53,1.26,1.15,.06,.28,'fff1d3','Light')
        for i in range(3):
            box(0,.035-i*.01,2.18+i*.55,14.57,.064,.518,'928e87')
    with place(name='WindowGallery'):
        # A shared transom, with individual displays below the shallow second arch.
        for i in range(9):
            u=-8.25+i*5.05
            tone=['364348','8c4d46','d9c4a5','325a61','b8966f','37424b','6e413a','c0a384','2d3a43'][i]
            box(u,6.11,.32,5.03,2.12,.29,tone)
            box(u,7.24,.49,5.05,.19,.31,'99866c')
            box(u,7.36,.58,5.05,.065,.13,'fed9a4','Rim')
            box(u-2.48,6.15,.52,.067,2.14,.106,'c7c9c1')
            if i in (0,1,2,3,7,8):
                word=['JEWEL','光影','SHIMEN','北 国','春','绽','时光','ATELIER','VISION'][i]
                lettering(word,u,6.13,.552,3.35,.71,'ffe6c6' if i!=2 else '423939','Rim',font=HEAVY if word.isascii() else FONT,px=20,depth=.085)
        for u in (-10,-6,-2):
            box(u,2.24,.197,3.81,4.42,.27,'202b31','Glass')
            for j in range(3):
                box(u+(j-1)*1.1,.61,.46,.99,.87,.45,'97755a')
                box(u+(j-1)*1.1,1.06,.48,1,.058,.37,'ffcf8e','Light')
                box(u+(j-1)*1.1,1.5,.46,.5,.84,.28,['754941','a88461','b9a48e'][j])
            box(u,3.76,.51,3.57,.12,.24,'ffecc0','Light')
    with place(16,0,0,0,'MainDoors'):
        entrance(17.85)
    with place(-36,0,-40,-90,'WestDoors'):
        entrance(11.9)
    for xx,zz,a,txt,band in [
            (2.45,0,0,'金  石  珠  宝','96332e'),(30.35,0,0,'拾光眼镜','182537'),
            (-36,-29.6,-90,'清  风  茶  事','217666'),(-36,-52,-90,'海棠百货','c23d30'),
            (-36,-63.6,-90,'石门书屋','373749')]:
        with place(xx,0,zz,a,'Boutiques'):
            w=9.45
            box(0,2.15,-.15,w,4.3,.48,INK)
            for j in range(5):
                x=(j-2)*1.86
                box(x,1.97,.135,1.75,3.64,.18,'96aaac' if j!=2 else '475767','Shop')
                if j!=2:
                    box(x,.76,.24,1.66,.54,.26,'ae8265')
                    box(x,1.07,.25,1.65,.105,.28,IVORY,'Light')
                    for k in (-1,1):
                        box(x+k*.37,1.34,.235,.33,.54,.13,'eecca2','Rim')
                box(x,3.46,.25,1.50,.15,.23,'f5c77a','Light')
            box(0,4.61,.30,w+.15,1.56,.58,band)
            box(0,5.44,.35,w+.24,.16,.94,'d7ac6f')
            lettering(txt,0,4.64,.63,6,.92,'ffefc8','Light',px=24)

def billboard():
    """Original LED railway poster, drawn with coloured tile runs, no photo texture."""
    with place(-30.85,0,-5.15,-45,'RailwayLED'):
        y=16
        box(0,y,0,15.25,18.92,.70,'192533')
        box(0,y,.355,14.98,18.65,.12,'495e6a')
        box(0,y,.446,14.64,18.36,.15,'0b2936')
        # Summer over the Taihang Mountains. Tiles measure 10 cm on the display.
        width,height=144,180
        paint=[['d44336' for x in range(width)] for j in range(height)]
        def rect(x,y,w,h,c):
            for j in range(max(0,y),min(height,y+h)):
                for i in range(max(0,x),min(width,x+w)): paint[j][i]=c
        for j in range(height):
            v=min(1,j/125)
            rect(0,j,width,1,mix('c82434','ffab52',v))
        for j in range(23,138):
            r=46**2-(j-99)**2
            if r>0:
                w=round(sqrt(r))
                rect(93-w,j,w*2,1,'ffe294')
        for x,j,w in [(0,61,35),(3,64,48),(17,58,12),(108,74,42),(119,70,25),(124,67,13),(11,89,24),(0,92,45),(72,115,38)]:
            rect(x,j,w,2,'fff0b9')
        for x,j in [(76,70),(62,76),(43,68)]:
            for t in range(3):
                for s in [-1,1]: rect(x+s*2*t,j-t,3,1,'764435')
        # Distant ranges with ridgelines, a pagoda and a skyline.
        for x in range(0,width,2):
            for base,amp,phase,t in [(96,9,2,'ee7a4c'),(111,14,4,'b7533e'),(117,13,0,'28576a')]:
                h=int(base+amp*(sin(x*.056+phase)+.5*sin(x*.11+phase)+.13*cos(.44*x)))
                rect(x,h,2,180-h,t)
        for x in range(0,width,5):
            h=rng.randrange(12,35)
            rect(x,145-h,5,h,'143748')
            for j in range(147-h,141,4):
                if rng.random()<.48: rect(x+1,j,2,1,'f5a04c')
        rect(111,76,1,31,'6c413b')
        for k in range(6):
            u=3+k
            rect(112-u,82+k*5,2*u,2,'85332d')
            rect(112-u+2,84+k*5,2*u-4,3,'ae482e')
            rect(111,84+k*5,1,3,'fff1bf')
        rect(0,139,144,41,'112f43')
        # Viaduct and a cream express train with a red belt.
        for x in range(0,144,20):
            rect(x,144,8,30,'25546a')
            rect(x-3,145,14,4,'357184')
        rect(0,140,width,5,'e5793c')
        rect(0,141,width,1,'ffdd88')
        # The express train now runs across this surface in the LED shader.
        for x in range(0,width,3):
            h=int(161+6*sin(.06*x)+1.6*sin(.34*x))
            rect(x,h,3,180-h,'122338')
        for j,row in enumerate(paint):
            start=0
            for x in range(1,width+1):
                if x==width or row[x]!=row[start]:
                    box((x+start-width)*.05,y+(height/2-j-.5)*.1,.533,(x-start)*.1,.1,.035,row[start],'LED')
                    start=x
        lettering('石家庄',0,22.40,.578,11.50,3.34,'fffada','LED',px=52,weight=1)
        lettering('S H I J I A Z H U A N G',0,19.99,.574,10.55,.64,'ffefba','LED',font=HEAVY,px=19)
        lettering('石 门 印 象',0,8.17,.567,6.3,.86,'ffd982','LED',px=18)
        for side in [-1,1]:
            box(side*5,8.17,.566,2.3,.08,.05,'ffcd78','LED')
            box(side*7.39,y,.49,.105,18.45,.075,'ffdd97','Rim')
            box(side*6.4,5.88,.00,.34,1.4,.52,INK)

def build():
    rng.seed(531)
    facade()
    shops()
    billboard()
    sign(17.4,29,.55,.94)
    tower()
    save('xinbai.glb')

if __name__=='__main__': build()
