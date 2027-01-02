"""MixC ground-floor pilot. The entrance faces local +Z, the central walk runs -Z."""
import math
import mesh
from mesh import box, place, lettering, IVORY, LATIN
from shopfronts import books, pot, cafe
from market import cook, seating

INK='23313a'
OAK='b57948'
GOLD='ffce84'
PAPER='eddbbf'
TEAL='24565b'
WINE='863f30'


def label(s,x,y,z,w,h,c=IVORY,latin=False):
    opt={'font':LATIN} if latin else {}
    with place(name='TypeArcade'):
        lettering(s,x,y,z,w,h,c,'Light',px=22,depth=.044,**opt)


def pendant(x,z,y,scale):
    with place(x,y,z):
        box(0,(4.5-y)*.5,0,.045,4.5-y,.045,INK)
        box(0,.123,0,.46*scale,.19,.46*scale,'ab6840')
        box(0,0,0,.71*scale,.129,.71*scale,OAK)
        box(0,-.146,0,.62*scale,.17,.62*scale,'ffe1a8','Light')


def wall_art(side,style):
    """A train through the foothills, or three illustrated book jackets."""
    with place(side*6.725,2.28,-4.27,-90*side):
        box(0,0,0,5.85,2.64,.091,'734a31')
        box(0,0,.06,5.71,2.5,.051,'e7bd76')
        if side==style:
            # Use a different print on the opposite wall.
            box(0,0,.109,5.52,2.36,.06,'924936' if style>0 else '3a546c')
            label('慢焙' if style>0 else '燕赵风物',-.77,.281,.181,2.26,.785,GOLD)
            label('ZHENGTAI COFFEE' if style>0 else 'HEBEI   /   CHINA',-.79,-.451,.183,2.42,.216,PAPER,True)
            for j in range(12):
                y=(j-5.5)*.135
                box(1.49,y,.194,2*math.sqrt(.667-y*y),.135,.07,'e4a859','Poster')
            for j in range(18):
                h=.589+.12*math.sin(j*.53)+.121*math.cos(j*.74)
                box((j-8.5)*.295,-1.13+h*.26,.273,.294,h*.52,.067,'392e3d')
        elif style>0:
            box(0,0,.109,5.52,2.36,.06,TEAL)
            for j in range(11):
                y=(j-5)*.107
                box(-1.54,.379+y,.172,2*math.sqrt(.366-y*y),.107,.046,'ffbd64','Poster')
            for i in range(36):
                h=.58+.89*abs(math.sin(i*.131+.98))+.139*math.cos(i*.54)
                box((i-17.5)*.152,h*.5-1.17,.211,.152,h,.057,'36606a')
            box(0,-.781,.278,5.47,.126,.057,'e3ac6a')
            for j in (-1,0,1):
                x=.22+j*1.51
                box(x,-.41,.286,1.47,.507,.08,PAPER)
                box(x,-.566,.355,1.454,.102,.07,WINE)
                for k in range(4):box(x+(k-1.5)*.326,-.327,.357,.235,.16,.063,INK)
            label('正太路',1.44,.673,.293,1.86,.441)
        else:
            for j,ch in enumerate('山河集'):
                x=(j-1)*1.88
                box(x,0,.114,1.75,2.39,.078,(TEAL,WINE,INK)[j])
                label(ch,x,.344,.181,.85,.878,GOLD)
                for k in range(9):
                    h=.375+.225*math.sin(.67*k+j)
                    box(x+(k-4)*.184,-1.13+h*.5,.18,.184,h,.051,'eda061' if j==2 else '729d91')
        box(0,1.42,.259,5.953,.146,.576,INK)
        box(0,1.331,.42,5.712,.048,.161,GOLD,'Light')


def build(q):
    """Bake collision stops in the same coordinate frame as each fixture."""
    stops=[]
    def stop(w,h,d):
        x,_,z=mesh.origin
        yaw=math.degrees(math.atan2(mesh.rot[1],mesh.rot[0]))
        stops.append([round(n,4) for n in (x,h/2,z,w,h,d,yaw)])
    w,depth,ceil=q['half_width'],q['depth'],q['ceiling']
    with place(name='MixArcade'):
        box(0,.013,-depth*.5,2*w,.05,depth,'c9b7a4')
        # Cut stone flooring, brass inlays and an uninterrupted path to the back.
        for x in range(-2,3):
            for j in range(13):
                box(1.16*x,.043,-.706-1.25*j,1.147,.009,1.232,'e8dac3' if (x+j)%2==0 else 'dfcfb9')
        for s in (-1,1):
            box(s*2.71,.05,-depth/2,.052,.013,depth-.09,'b78049')
        box(0,ceil-.157,-depth/2,w*2,.29,depth,'d8c8ae')
        for j in range(17):
            z=-.5-j
            box(0,ceil-.35,z,5.9,.17,.163,'794828')
            if j%3==0:
                box(0,ceil-.47,z,4.5,.076,.111,'ffe3a7','Light')
        for x in (-2.78,2.78):box(x,ceil-.392,-depth*.5,.096,.22,depth-.045,GOLD,'Rim')
        # Back wall and a circular sunrise over the Taihang ridges.
        with place(0,0,-depth+.11):
            box(0,2.55,0,2*w-.04,5.1,.205,'68452f')
            box(0,2.61,.129,7.87,4.53,.119,'ca9456')
            box(0,2.61,.207,7.71,4.37,.078,TEAL)
            for j in range(20):
                v=(j-9.5)*.106
                box(1.73,3.13+v,.28,2*math.sqrt(1.124-v*v),.106,.046,'ffb65a','Poster')
            for n in range(38):
                x=(n-18.5)*.198
                for j,c in enumerate(('48867e','264b57','192f45')):
                    h=1.82-.47*j+.29*math.sin(x*1.85+j)+.27*math.sin(x*3.21-j)+.28*abs(x)
                    box(x,.48+h*.5,.337+.078*j,.198,h,.072,c)
            label('太 行 山',-1.23,3.55,.532,2.67,.69)
            label('SHIJIAZHUANG',-1.22,2.86,.532,2.51,.201,GOLD,True)
            for x in (-4.35,4.35):
                with place(x,0,.68):
                    pot(0,.059,0,2,1.67)
                    stop(.91,1.57,.86)
        # Paired units have their own floor finishes, signs and open portals.
        for side,title,sub,tint in [(-1,'中山书店','BOOKS',TEAL),(1,'正太咖啡','COFFEE',WINE)]:
            with place(3.16*side,0,-9.76,-90*side):
                box(0,.048,-4.394,13.98,.016,8.86,'c08e68' if side<0 else 'bda383')
                for j in range(19):
                    box(0,.059,-.15-j*.47,13.99,.007,.017,'8b614b')
                box(0,2.54,-8.653,14.17,5.06,.31,'85634b' if side<0 else '326062')
                box(0,4.83,-4.238,14.11,.61,8.62,'dec39f')
                box(0,4.1,0,13.55,1.09,.46,tint)
                box(0,3.513,.052,13.68,.14,.76,'b98654')
                box(0,3.431,.399,13.58,.062,.079,'ffe09a','Light')
                label(title,0,4.083,.279,4.4,.737)
                label(sub,4.61,4.144,.271,2.3,.386,GOLD,True)
                for s in (-1,1):
                    with place(s*6.59,0,0):
                        box(0,2.29,0,.45,4.52,.593,'885a40')
                        box(0,1.83,.349,.087,3.59,.09,'ffcc79','Rim')
                        stop(.46,4.54,.66)
                    # The end walls face both the shop and the entrance vestibule.
                    with place(s*6.86,0,-4.36):
                        box(0,2.32,0,.224,4.64,8.83,'b69776')
                        stop(.23,4.63,8.85)
                    wall_art(s,side)
                    for n in range(3):pendant(s*(1.55+1.75*n),-3.27,3.155+.28*(n%2),1.19)
                if side<0:
                    for j in range(-2,3):
                        with place(j*2.52,.076,-8.06):
                            books(2.5,j,6)
                            stop(2.49,3.11,.73)
                    label('城市阅读   ·   石家庄',0,3.624,-8.413,6.5,.65)
                    for s in (-1,1):
                        with place(s*4.32,0,-1.94):
                            box(0,.634,0,3.39,1.236,.67,TEAL)
                            for face in (0,180):
                                with place(0,.062,.32 if not face else -.32,face):
                                    books(3.27,int(s),2)
                            box(0,1.291,0,3.48,.111,1.268,OAK)
                            for j in range(-2,3):
                                box(j*.57,1.604,0,.479,.518,.116,['d64e3c','1f7072','e4952d'][j%3])
                                box(j*.57,1.683,.066,.32,.082,.042,PAPER)
                            stop(3.52,1.91,1.26)
                    with place(0,0,-5.27):
                        box(0,.503,0,2.53,.901,1.41,'684031')
                        box(0,1.006,0,2.71,.135,1.53,'f1cc93')
                        for j in range(4):
                            for r in range(2):
                                for n in range(2+(j+r)%3):
                                    box((j-1.5)*.555,1.124+.094*n,(r-.5)*.621,.49,.086,.55,('27537c','c65932','e9bf68')[j%3])
                        stop(2.73,1.5,1.57)
                else:
                    label('正 太 咖 啡',0,3.221,-8.44,5.1,.78)
                    for j,word in enumerate(('美式','拿铁','果茶')):
                        x=2.52*(j-1)
                        box(x,2.109,-8.43,2.3,1.01,.18,INK)
                        label(word,x,2.16,-8.31,1.29,.53,GOLD)
                    with place(0,0,-6.385):
                        box(0,.599,0,9,1.133,1.26,'62382c')
                        for j in range(45):box((j-22)*.198,.59,.64,.119,1.016,.11,OAK)
                        box(0,1.171,0,9.21,.132,1.49,PAPER)
                        for x in (-2.67,2.67):
                            with place(x,.197,.18):cafe(2.34)
                        cook(.5,-1.175,'Reader',WINE)
                        with place(.5,0,-1.142):stop(.87,1.92,.693)
                        stop(9.24,1.86,1.52)
                    for s in (-1,1):
                        with place(s*3.96,0,-2):
                            seating(0,0,TEAL)
                            stop(2.62,1.16,.95)
                for s in (-1,1):
                    with place(s*5.92,0,-.55):
                        pot(0,.058,0,1,1.34)
                        stop(.69,1.25,.69)
            # Close the shallow construction gap between the units and outer glazing.
            with place(side*7.48,0,-2.07):
                box(0,2.516,0,8.912,5.02,1.324,'875438')
                stop(8.925,5.03,1.33)
            # Coloured corner signs visible when walking straight through the door.
            with place(side*5.51,0,-1.294):
                box(0,2.39,0,4.073,4.74,.25,tint)
                label(title,0,2.83,.168,3.3,.708)
                label(sub,0,2.05,.161,2.19,.341,GOLD,True)
                for j in (-1,1):
                    for i in range(6):box(side*(.295-.115*i),1.196+j*i*.092,.16,.143,.107,.095,GOLD,'Rim')
                stop(4.11,4.75,.27)
        with place(0,0,-.56,180):
            box(0,4.53,.795,6.59,.681,.211,TEAL)
            label('出 口    ·    中山西路',0,4.541,.926,4.84,.438)
    return stops
