"""Purpose-built, low-detail city context. Street grid centred on the southwest junction."""
from random import Random
from math import sin,cos,pi,sqrt
from mesh import *
import layout

rng=Random(139)
ASPHALT, PAINT, OCHRE = '495462','f5f0db','f7ad36'
CEMENT, CURB, IRON, BLACK = 'a8adae','d8d7c8','3c5161','162535'
ROAD=-.15

def ground():
    with place(name='ZhongshanRoad'):
        for a,b,c,d in layout.pavement((-370,-370,370,370)):
            span(a,-.61,b,c,-.19,d,'7c9498')
        cx,cz=layout.traffic['center']
        r=layout.traffic['road_half_width']
        box(cx,-.26,0,2*r,.22,644,ASPHALT,'Road')
        for a,b in [(-236,cx-r),(cx+r,236)]:
            span(a,-.26,cz-r,b,ROAD,cz+r,ASPHALT,'Road')
        for x0,x1 in [(-236,cx-r),(cx+r,236)]:
            for z0,z1 in [(-274,cz-r),(cz+r,322)]:
                for a,b,c,d in layout.pavement((x0,z0,x1,z1)):
                    span(a,-.35,b,c,-.025,d,CEMENT,'Road')
        # The two streets at the far edges of the block are scenery only.
        # Continue the paving behind the southern curb, outside the playable area.
        span(cx+r,-.35,322,236,-.025,369,CEMENT,'Road')
    perimeter(layout.street['perimeter'],cx+r,cz+r)
    with place(name='ZhongshanRoad'):
        # Local +X runs along each road. Paint and raised median rails stop at crossings.
        for ang in (0,90):
            with place(layout.traffic['center'][0],ROAD,layout.traffic['center'][1],ang):
                for sign in [-1,1]:
                    with place(angle=90-sign*90):
                        for i in range(20):
                            box(17.15,.013,(i-9.5)*1.24,4.25,.023,.66,PAINT)
                        box(layout.traffic['stop_distance']-.45,.014,-r/2+.05,.43,.025,r-.6,PAINT)
                        for offset in (.145,-.145):
                            box(110.5,.013,offset,180,.025,.125,OCHRE)
                        for t in (4.03,8.08):
                            for j in range(22):
                                box(22.4+j*7.5,.013,t,3.7,.022,.14,PAINT)
                        box(110.5,.014,11.32,180,.023,.15,PAINT)
                        for j in range(3):
                            for t in (-2.05,-6.06,-10.11):
                                x=26+j*30
                                box(x,.02,t,3.2,.019,.26,PAINT)
                                for i in range(5):
                                    box(x-2+i*.25,.02,t,.25,.019,.28+i*.22,PAINT)
                        for j in range(77):
                            box(r+1.04+j*1.6,.08,r-.13,1.57,.19,.31,
                                'c4c7c1' if j%3 else 'dedcd0')
                            box(r+1.04+j*1.6,.08,-r+.13,1.57,.19,.31,
                                'cdcec3' if j%3 else 'e6dfcd')
                        for j in range(21):
                            x=21+j*2.85
                            box(x,.29,0,.13,.58,.15,'475f73')
                            box(x,.12,0,.38,.23,.44,IRON)
                            box(x,.73,0,.124,.34,.12,IVORY)
                            box(x+1.415,.84,0,2.84,.082,.10,IVORY)
                            box(x+1.415,.3,0,2.84,.08,.1,IVORY)
                            for k in range(1,7):
                                box(x+k*.41,.57,0,.052,.54,.064,'d7e2df')
    with place(name='Forecourt'):
        # Large granite courses extend over the extra setback of the north entrance.
        for j in range(26):
            z=10.25-1.25*j
            for i in range(59):
                x=-44.95+i*1.85
                if z<-21 and x>-10: continue
                color=rng.choice(['bbc0bf','c7c8be','b9beba','c0c3c0','bcbfb7'])
                if j in (1,6,17,24) or i%10==9: color='979fa2'
                box(x,-.036,z,1.82,.072,1.22,color,'Road')
        for i in range(11):
            for j in range(67):
                box(-45.25+i*1.5,-.036,-22.4-j*1.5,1.48,.072,1.46,
                    rng.choice(['b1b7b5','a9afad','b6bcb7']) if i!=2 else '8b969c','Road')
        # Tactile paving follows the two pavements, with a gap for the crossing.
        for i in range(3):
            box(5,.019,8.02+.11*i,96,.032,.085,'e2af59')
            box(-43.6+.11*i,.019,-32,.085,.032,80,'e2af59')
        for x,z,angle in layout.street['bollards']:
            with place(x,0,z,angle):
                for i in range(-23,24):
                    if abs(i*2+46)<4: continue
                    box(i*2,.33,0,.21,.66,.21,'606970')
                    box(i*2,.57,0,.224,.08,.224,'edd8ae')
                    box(i*2,.7,0,.245,.08,.245,'949d9d')

def perimeter(data,west,north):
    x,rx=data['liming']
    z,rz=data['ziqiang']
    with place(name='Perimeter'):
        span(x-rx,-.19,north,x+rx,.005,z-rz,ASPHALT,'Road')
        span(west,-.19,z-rz,236,.005,z+rz,ASPHALT,'Road')
        for sign in (-1,1):
            span(x+sign*.12-.055,.015,north+6,x+sign*.12+.055,.038,z-rz-6,OCHRE)
            span(west+5,.015,z+sign*.14-.056,232,.038,z+sign*.14+.056,OCHRE)
            for j in range(int((x-rx-west-14)/7)):
                box(west+7+j*7,.026,z+sign*4.46,3.1,.03,.126,PAINT)
            for j in range(10):
                box(x+sign*(rx+2.78),.031,z+(j-4.5)*1.65,3.37,.031,.68,PAINT)
            for j in range(12):
                box(west+2.51,.033,z+(j-5.5)*1.39,3.75,.031,.62,PAINT)
            span(x+sign*(rx+.24)-.16,-.15,north+2,x+sign*(rx+.24)+.16,.13,z-rz-1,CURB)
            span(west+6,-.15,z+sign*(rz+.18)-.12,x-rx-6,.13,z+sign*(rz+.18)+.12,CURB)
        for i in range(7):
            box(x+(i-3)*1.4,.029,z-rz-2.7,.61,.024,3.53,PAINT)
        for u in range(round(west)+9,round(x)-13,3):
            box(u,.47,z,.13,.91,.13,IRON)
            box(u+1.5,.87,z,3,.089,.125,IVORY)
            box(u+1.5,.29,z,3,.089,.125,IVORY)
            for k in range(1,6):box(u+.5*k,.58,z,.06,.57,.07,SILVER)
    roadname(x-rx-1.7,z-rz-4,90,'黎明街','LIMING JIE')
    roadname(west+9,z-rz-1.5,0,'自强路','ZIQIANG LU')

def lightpole(x,z,a):
    with place(x,0,z,a,'StreetLights'):
        box(0,.39,0,.52,.78,.54,'415469')
        box(0,4.8,0,.205,9.6,.205,'506477')
        box(0,2.1,0,.26,3.2,.26,'516475')
        for k in range(4):
            box(0,9.2+k*.29,.3+k*.62,.18,.205,.8,SILVER)
        box(0,10.09,2.72,.52,.21,1.46,'526275')
        box(0,9.95,2.72,.47,.09,1.38,'ffdf9b','Light')
        box(0,7.65,-.55,.15,.16,1.14,SILVER)
        box(0,7.62,-1.24,.38,.16,.81,STEEL)
        box(0,7.50,-1.24,.31,.08,.74,'ffe6af','Light')

def signal(x,z,a):
    with place(x,0,z,a,'TrafficSignal'):
        box(0,3.8,0,.24,7.6,.24,'556978')
        box(0,.75,0,.36,1.5,.36,IRON)
        box(0,7,4.65,.19,.23,9.6,'596c76')
        box(0,7.36,2.55,.09,.10,5.27,'728590')
        for i in range(5): box(0,7.18,.25+i*1.22,.08,.37,.075,'8599a3')
        for d in (3.4,8.6):
            with place(0,6.72,d,90):
                box(0,0,0,1.97,.79,.32,BLACK)
                box(0,0,-.169,1.88,.70,.07,'465567')
                for off in (-.65,0,.65): box(off,0,-.219,.074,.57,.045,'1b2b39')
                for j,c in enumerate(['ff3b22','f9ba43','31eb8d']):
                    group='SignalEW' if a%180==0 else 'SignalNS'
                    box((j-1)*.6,0,.175,.40,.40,.09,c,group)
                    box((j-1)*.6,.25,.245,.5,.085,.33,BLACK)
        with place(0,3.1,.26,0):
            box(0,0,0,.51,1.05,.25,INK)
            group='WalkNS' if a%180==0 else 'WalkEW'
            box(0,.22,.16,.29,.31,.10,'f64437',group)
            box(0,-.22,.16,.29,.31,.10,'31eb8d',group)
        box(0,5.5,-1.25,.13,.12,2.65,'8a989a')
        for k in (0,-1.2):
            box(0,5.31,-1.07+k,.44,.24,.19,'e7ebd9')

def roadname(x,z,a,name,rom):
    with place(x,0,z,a,'StreetNames'):
        box(0,1.98,0,.14,3.96,.14,STEEL)
        box(0,.35,0,.27,.7,.27,IRON)
        box(0,3.88,0,3.48,1.15,.16,'e6f1e8')
        box(0,3.88,.1,3.39,1.06,.09,'16679b')
        lettering(name,0,4.03,.163,2.60,.53,'f6f6e9','Rim',px=20,depth=.04)
        lettering(rom,0,3.58,.169,2.50,.178,'e9f5fe','Rim',font=LATIN,px=11,depth=.04)

def metro(x,z):
    with place(x,0,z,0,'MetroA'):
        box(0,.12,0,8.2,.24,3.8,'999f9d')
        box(0,1.44,-1.29,7.8,2.75,.24,'45788c','Glass')
        for i in range(7):
            for j in (-1.5,1.5):
                box(-3.83+i*1.28,1.55,j,.13,3.1,.13,'6b8796')
        box(0,3.15,0,8.25,.23,3.7,'89a1a9')
        box(0,2.97,1.83,8.25,.52,.25,'14796b')
        box(0,2.598,1.73,7.95,.12,.18,'ffd78e','Light')
        lettering('新百广场站',-.8,2.97,1.98,3.1,.39,IVORY,'Rim',px=19)
        lettering('A',3.52,2.97,1.99,.34,.37,IVORY,'Rim',font=HEAVY,px=15)
        for sign,c,n in [(1.35,'c5322f','1'),(2.06,'4e9f62','3')]:
            box(sign,2.97,1.98,.59,.46,.08,c)
            lettering(n,sign,2.97,2.04,.20,.34,IVORY,'Rim',font=HEAVY,px=12)
        box(0,.63,1.49,7.86,.91,.2,'618494','Glass')
        box(0,1.08,1.49,7.86,.14,.32,SILVER)

def bench(x,z,a):
    with place(x,0,z,a,'StreetFurniture'):
        for i in (-1,1):
            box(i*.9,.25,0,.16,.5,.65,IRON)
            box(i*.9,.48,-.27,.125,.96,.12,IRON)
        for j in range(4):
            box(0,.48,-.21+j*.15,2.42,.125,.13,'b3743f')
        for y in (.735,.93): box(0,y,-.25,2.42,.15,.115,'b3743f')
        for x2,col in [(1.95,'226e7d'),(2.43,'485966')]:
            box(x2,.52,0,.45,1.04,.57,col)
            box(x2,.84,.29,.34,.18,.04,BLACK)
            box(x2,1.055,0,.47,.1,.6,SILVER)

def tree(x,z,h=1,planter=True):
    with place(x,0,z,0,'Planes'):
        if planter:
            box(0,.2,0,2.65,.40,2.65,'928f84')
            box(0,.45,0,2.83,.15,2.83,'dfd6bd')
            box(0,.56,0,2.47,.13,2.47,'515c37')
            # One tuft per grid cell. Preserve the RNG sequence for the rest of the street.
            shrubs={}
            for i in range(16):
                cell=(round(rng.randrange(-5,6)*.4),round(rng.randrange(-5,6)*.4))
                shrubs[cell]=(rng.choice([.3,.44,.55]),rng.choice(['719637','54762e','9eac42']))
            for (u,v),(height,tint) in shrubs.items():
                box(u*.46,.7,v*.46,.46,height,.46,tint,'Leaf')
        box(0,h*2.23,0,.53*h,h*4.46,.53*h,'72503a')
        for j in [-1,1]:
            box(j*.53*h,3.05*h,0,1.07*h,.41*h,.40*h,'6b4e37')
            box(j*1.02*h,3.58*h,0,.39*h,1.28*h,.39*h,'5c4937')
        tone=rng.choice([['426d31','628f36','81ac3e','9fc347'],['285e3f','357b44','559942','8ebe52'],['2c673f','427d3b','75a844','9cbc4a']])
        # Store the crown as non-overlapping vertical columns. Nested cubes
        # with identical side planes used to swap colours when the camera moved.
        cells={}
        k=.5*h
        for j in range(4):
            r=[2,2.5,2.1,1.35][j]
            for u in range(-4,5,2):
                for v in range(-4,5,2):
                    if u*u+v*v>4*(r+rng.uniform(-.5,.48))**2: continue
                    m=(rng.choice([1.5,2,2.5,3]) if j==3 else rng.choice([2,3,3.5]))
                    tint=tone[max(0,min(3,j+rng.choice([-1,0,0,1])))]
                    cells[u,v,j]=(m,tint)
        for (u,v,j),(height,tint) in cells.items():
            center=8.4+j*1.8
            bottom=center-(.9 if (u,v,j-1) in cells else height*.5)
            top=center+(.9 if (u,v,j+1) in cells else height*.5)
            box(u*k,(bottom+top)*.5*k,v*k,2*k,(top-bottom)*k,2*k,tint,'Leaf')

def streetscape():
    for x,z,a in layout.street['poles']:
        signal(x,z,a)
    for i in range(7):
        lightpole(-44.5,-75+i*12,-90)
        lightpole(-24+i*15,10.15,0)
    for i in range(5):
        lightpole(-74.3,-55+15*i,90)
        lightpole(-30+19*i,38.3,180)
    for i in range(10):
        tree(-40.6,-79+i*6.9,rng.uniform(.75,1.2))
    for i in (-26,-19,-9,5,26,38,49,56,71,86):
        tree(i,5.15,rng.uniform(.76,1.05))
    for j in range(14):
        tree(-78,-86+j*7.0,rng.uniform(.95,1.50),False)
        tree(-24+j*8.5,43,rng.uniform(.82,1.21),False)
    for x,z in [(-83,52),(-79,59),(-101,45),(-92,49),(-84,45)]:
        tree(x,z,1.3,False)
    # Continue the planted avenues past the two newly exposed side elevations.
    for z in range(-78,-121,-7):
        tree(-41.3,z,rng.uniform(.92,1.12),False)
    for j in range(19):
        z=70+j*9
        if z>101:tree(-41.5,z,rng.uniform(.95,1.18),False)
        tree(-78.5,z,rng.uniform(1.,1.3),False)
    # Secondary allees frame the long side elevations without crossing the plaza.
    for z in range(112,265,14):
        tree(-22,z+6 if z==182 else z,rng.uniform(.89,1.22),False)
    for x in range(55,128,13):
        tree(x,53,rng.uniform(.94,1.19),False)
    for x,z,a in layout.street['benches']: bench(x,z,a)
    for s in layout.street['signs']: roadname(*s)
    metro(*layout.street['subway'])

def perimeter_props():
    # Append to the existing prop pool so canopy variants in the core stay stable.
    data=layout.street['perimeter']
    x,rx=data['liming']
    z,rz=data['ziqiang']
    for i,along in enumerate(data['east_trees']):
        tree(x-rx-2.15,along,1.03+(i%4)*.085,False)
    for i,along in enumerate(data['south_trees']):
        tree(along,z-rz-2.44,1.04+(i%3)*.13,False)
    for along in range(270,306,9):
        tree(-22,along,1.12,False)
    for along in range(69,310,26):lightpole(x-rx-.91,along,90)
    for along in range(-18,141,29):lightpole(along,z-rz-.91,0)
    from life import bike
    for i in range(14):
        bike(x-rx-2.6,187+i*.92,72,('eca833','36889c','577689')[i%3])

def highrise(x,z,w,d,floors,style):
    """Broad bands, office piers and voxel crowns for the receding skyline."""
    palette=[('bfc8cb','506f87'),('9baebc','385a71'),('c7bdae','4d6a80'),('a0bac3','3e6882')]
    pale,dark=palette[style%4]
    h=floors*3
    with place(x,0,z,0,'Skyline'):
        if style==4:
            for i in range(-5,6):
                dz=round(sqrt(30.25-i*i)*d/11)
                # Alternate spandrels and glass vertically. On a stepped corner
                # a continuous glass core would sit flush with each band on X.
                for f in range(floors+1):
                    box(i*w/11,3*f,0,w/11,1.28,dz*2+.6,pale)
                    if f < floors:
                        box(i*w/11,3*f+1.5,0,w/11,1.72,dz*2,dark,'Windows')
            box(0,h+1.7,0,w*.79,3.4,d*.73,pale)
            box(w*.15,h+4,0,w*.36,4,d*.43,STEEL)
            box(w*.15,h+6,0,.6,11,.6,STEEL)
            return
        if style==0:
            # Older apartments with projecting balcony stacks, railings and AC boxes.
            box(0,h*.5,0,w,h,d,'aa8974','Far')
            for side in (-1,1):
                with place(0,0,side*d/2,180 if side<0 else 0):
                    for j in range(floors):
                        y=j*3
                        for s in (-1,1):
                            u=s*w*.258
                            box(u,y+1.51,.09,w*.317,2.29,.26,'526474','Windows')
                            box(u,y+.1,.591,w*.34,.199,1.262,'e9d6bf')
                            box(u,y+.581,1.14,w*.34,.797,.16,'c5977d')
                            box(u,y+1.04,1.15,w*.348,.117,.228,'513e38')
                            box(u,y+1.789,.297,.103,1.17,.19,'d0c2a8')
                            if j%3==1:box(u+.31,y+1.18,1.291,1.69,.341,.24,'65875e')
                        box(0,y+1.7,.27,1.19,.74,.615,'cec5b2')
                        box(0,y+1.68,.602,.869,.423,.111,'645f5a')
                    box(w*.45,h*.495,.166,.164,h*.986,.19,'786252')
            box(0,h+.27,0,w+.88,.55,d+.68,'755a4f')
            for j in (-1,1):box(j*w*.275,h+1.31,0,w*.28,1.67,d*.58,'9f8373')
            return
        box(0,(h-.25)*.5,0,w,h-.25,d,dark,'Windows')
        for j in range(floors):
            if style==1 and j%5: continue
            box(0,j*3+.5,0,w+.46,.54 if style!=2 else 1.26,d+.46,pale)
        for s in (-1,1):
            for end in (-1,1):
                box(s*(w/2-.55),h*.5,end*(d/2-.53),1.5,h,1.64,pale)
            if style==3:
                box(0,h*.5,s*(d/2-.52),w+.7,h,1.35,pale)
        for i in range(int(w/3)+1):
            box(-w*.5+i*3,h*.5,d*.5+.32,.43 if style!=2 else .92,h,.34,pale)
        for i in range(int(d/3)):
            box(-w*.5-.22,h*.5,-d*.5+i*3,.36,h,.48,pale)
        if style==3:
            box(0,h*.52,d*.5+.4,w*.8,h*.91,.72,dark,'Windows')
            for j in range(floors): box(0,j*3+.8,d*.5+.8,w*.82,.92,.84,pale)
        box(0,h,0,w+.94,1.11,d+.84,pale)
        box(0,h+1.95,0,w*.87,3.4,d*.78,'6f8799')
        box(-w*.17,h+3.2,0,w*.30,3.8,d*.57,pale)
        if style==2:
            for j in range(-2,3):
                box(j*w*.137,h+4.36,0,w*.113,1.42,d*.58,'7b8c91')
                for i in (-1,0,1):box(j*w*.137,h+4.35+i*.33,d*.297,w*.089,.138,.265,'384652')
        elif style==3:
            with place(-w*.5-.67,h*.62,0,-90):
                box(0,0,0,3.54,14.3,.741,'473942')
                for n,ch in enumerate('石门酒店'):
                    lettering(ch,0,4.76-n*3.16,.42,2.41,2.44,'ffda8e','Light',px=19)
        if style%2:
            for edge in [-1,1]:
                box(edge*(w/2-.4),h+2,0,.84,4,d+.51,pale)
                box(edge*(w/2-.4),h+4.25,0,.38,.52,.38,'fc7564','Rim')

TOWERS = [(-28,-226,25,30,21,4),(-89,-155,23,24,10,0),(7,-223,19,19,15,2),(57,-104,15,23,12,0),(-94,-65,25,26,9,2),
              (-115,-117,32,25,15,1),(-92,-172,29,24,12,0),(32,-220,23,21,14,2),
              (66,-225,30,24,13,2),(80,-118,21,23,14,1),(79,-96,19,19,21,2),
              (103,-104,23,23,12,3),(130,-45,19,24,21,1),(146,-20,26,29,13,3),
              (116,-96,22,20,19,0),(175,195,27,22,12,3),(-162,96,23,24,15,0),
              (-138,-26,24,23,11,2),(-140,-7,21,22,8,0),(176,132,33,27,13,3)]

def background():
    for t in TOWERS:
        highrise(*t)
    with place(name='Haze'):
        # Close the horizon behind the four-tower overlook. Leave the centre
        # open so the distant ground never cuts across the below-grade court.
        for x,z,w,d in [(595,0,450,1640),(-595,0,450,1640),(0,595,740,450),(0,-595,740,450)]:
            box(x,-.56,z,w,.72,d,'788b94')
        horizon=Random(117)
        for east in (244,302,380,464):
            for south in range(-178,450,33):
                if abs(south-layout.traffic['center'][1])<18 or south<-110:continue
                h=horizon.randrange(9,27)*3.3
                x=east+horizon.uniform(-5,5)
                z=south+horizon.uniform(-4,4)
                w=horizon.randrange(17,31)
                d=horizon.randrange(15,25)
                kind=(south+east)%5
                office=kind<2
                box(x,h/2,z,w,h,d,horizon.choice(['697e8c','8a989d','728796']) if office else horizon.choice(['a28e7f','b9a895','9e9288']),'Stripe' if office else 'Far')
                box(x,h+.97,z,w*.76,2.1,d*.7,'9ca9a9')
                if kind==0:box(x-1,h+3.6,z,w*.43,3.34,d*.57,'62778a')
                if kind==3:
                    for edge in (-1,1):box(x-w/2,h*.5,z+edge*d*.27,1.6,h,d*.21,'ceb498')
        for x in range(-122,223,27):
            h=horizon.randrange(7,19)*3.3
            box(x,h/2,423,22,h,23,'718695','Far')
        for j,height in enumerate((27,31,40,18,33,42,26,39,33)):
            box(224,height/2,-38+j*16,19,height,15,'6c879b','Windows')
        for j in range(5):
            box(166+j*18,8.6,52,16,17.2,23,'8093a3','Windows')
            box(128+j*18,8.,-5,16,16.,18,'71899b','Windows')
        # Close the southern horizon with individually stepped urban blocks.
        for i,h in enumerate([27,42,37,56,32,26,49,23,34,41,25,36]):
            x=-165+20*i
            if abs(x-layout.traffic['center'][0])<24:continue
            box(x,h*.5,218 if x<-60 else 390,19,h,22,'738599','Windows')
        for j,h in enumerate((24,31,33,40)):
            box(-126,h*.5,119+j*24,26,h,22,'697f91','Windows')

        for i,h in enumerate([21,31,23,29,40,34,23,46,37]):
            box(-122+i*16,h/2,-258,15,h,12,'7d939e','Windows')
        for i in range(6):
            box(-82,4.6,-81-i*18,15,9.2,16,'929fa9','Windows')
        for a in range(48):
            theta=a*pi/24.
            if abs(191*cos(theta)+59)<27 or abs(191*sin(theta)-24)<26: continue
            h=rng.randint(11,52)
            x,z=191*cos(theta),191*sin(theta)
            if z>40 and -45<x<150:z=362
            elif z>40 and 150<=x<172:x=172
            if -64<x<192 and z<-111:z-=141
            box(x,h/2,z,rng.randrange(12,25),h,rng.randrange(15,33),
                rng.choice(['7f91a1','a4aeb4','7290a5']),'Windows')

def build():
    from district import bake_street
    bake_street()

if __name__=='__main__': build()
