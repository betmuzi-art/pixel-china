"""Pixel China vehicle kit. Dimensions in cm above the road, local +Z forward.

The opaque parts keep the existing Kit shader and its instance paint/brake data.
Near vehicles have an open cabin, a separate glass shell and rolling wheels.
Distant bodies include fixed wheels and solid glazing, with the same silhouettes.
"""
from math import cos, pi, sin
import numpy as np
from mesh import faces, rgb, glyphs, FONT, HEAVY

INK, RUBBER, TRIM, SEAT = '142131', '101722', '304255', '35495a'
GLASS, METAL, PAINT = ('305269',2), ('bcced3',6), ('c64432',1)
HEAD, TAIL, AMBER = ('fff3d1',3), ('f03731',4), ('ffad32',3)
TEAL, MILK, SUN = '088d88', 'fff5da', 'ffb833'
FRONT, REAR = (4,), (5,)


class Panels:
    """Flat quadrilateral faces. Move the top edge of a block to rake a pillar."""
    def __init__(self, ground=-15):
        self.rows=[]
        self.origin=np.array([0.,ground,0.])

    def quad(self,points,colour):
        c,tag=colour if isinstance(colour,tuple) else (colour,0)
        uv=tag if isinstance(tag,tuple) else (tag,0)
        self.rows.append(((np.asarray(points)+self.origin)*.01,rgb(c),uv))

    def block(self,x,y,z,w,h,d,colour,*,shift=0,inset=0,rake=(0,0),show=range(6)):
        unit=faces.reshape(6,4,3)
        p=unit*(np.array([w,h,d])*.5)+(x,y,z)
        top=unit[:,:,1]>0
        p[:,:,0]+=top*(shift-inset*unit[:,:,0])
        p[:,:,2]+=top*np.where(unit[:,:,2]>0,rake[1],rake[0])
        for i in show: self.quad(p[i],colour)

    def lettering(self,text,x,y,z,w,h,colour,side=1,font=FONT,px=14):
        # Only the visible runs of the display. Reverse X on the rear face.
        mask=glyphs(text,px,font,0)
        ny,nx=mask.shape
        for j,row in enumerate(mask):
            edges=np.where(np.diff(np.r_[False,row,False]))[0]
            for a,b in zip(edges[::2],edges[1::2]):
                self.block(x+side*w*((a+b)*.5/nx-.5),y+h*(.5-(j+.5)/ny),z,
                           w*(b-a)/nx,h/ny,.1,colour,show=FRONT if side==1 else REAR)


def wheel(p, x=0, y=0, z=0, radius=100, side=1, far=False):
    """Axle along X. Near mesh has unit radius with its decorated face at +X."""
    n=10 if far else 20
    def ring(r,offset):
        return [(x+side*offset*radius, y+r*radius*cos(i*2*pi/n),z+r*radius*sin(i*2*pi/n)) for i in range(n)]
    def face(pts,col):
        p.quad(pts if side==1 else pts[::-1],col)
    def join(a,b,col):
        for j in range(n):face([a[j-1],a[j],b[j],b[j-1]],col)
    def cap(edge,col):
        for j in range(1,n-2,2):face([edge[0],*edge[j:j+3]],col)
    inner,outer=ring(1,-.31),ring(1,.25)
    join(inner,outer,RUBBER)
    cap(inner[::-1],RUBBER)
    if far:
        rim=ring(.54,.29)
        join(outer,rim,INK)
        cap(rim,METAL)
        return
    wall,lip,rim=ring(.91,.335),ring(.66,.338),ring(.56,.35)
    join(outer,wall,'253040')
    join(wall,lip,'172130')
    join(lip,rim,METAL)
    cap(rim,'273345')
    spoke,hub=ring(.55,.36),ring(.24,.36)
    for j in range(0,n,4):
        face([spoke[j],spoke[j+2],hub[j+2],hub[j]],'d5dfe1')
    cap(ring(.24,.364),'95adb8')
    cap(ring(.135,.367),INK)


def chassis(p,spec,body,far,bus=False):
    """Split the rocker panels around open wheel wells, keeping axle clearance."""
    b=p.block
    w=spec['width']*100
    r=spec['wheel_radius']*100
    rear,front=[v*100 for v in spec['axles']]
    end=spec['length']*50-10
    arch=r+5
    top=2*r+6
    base=26 if bus else 21
    b(0,(base+top)/2,0,w-2*r*.85,top-base+2,2*end-5,INK)
    for left,right in [(-end,rear-arch),(rear+arch,front-arch),(front+arch,end)]:
        b(0,(base+top)/2,(left+right)/2,w,top-base,right-left,body)
        if not far:
            b(0,base+2,(left+right)/2,w+1,7,right-left-.5,TRIM)
    for axle in (rear,front):
        for s in (-1,1):
            if far:wheel(p,s*spec['track']*50,r,axle,r,s,True)
            # Two small shoulders around the tyre and a dark arch reveal.
            for t in (-1,1):
                b(s*(w/2-9),top-6,axle+t*(arch-4),18,12,8,body)
                if not far:
                    b(s*(w/2+.3),base+(top-base-11)/2,axle+t*(arch+1.2),2,top-base-13,3.5,TRIM)
            if not far:
                b(s*(w/2+.4),top+1.3,axle,1.9,3.6,2*arch-14,TRIM)
    return top


def driver(p,x,y,z,coat):
    """Seated block figure. Y is eye level, Z is the middle of the head."""
    b=p.block
    skin=('e2a070',7)
    b(x,y-31,z,37,38,26,coat)
    b(x,y-14,z,17,7,17,skin)
    b(x,y,z,29,30,27,skin)
    b(x,y+13,z-2,32,10,30,'2b2326')
    b(x,y+7,z-12,31,17,9,'2b2326')
    b(x-6,y+8,z+13,19,5,3,'392c2d')
    for s in (-1,1):
        b(x+s*7,y,z+13.8,3.5,4,1.4,INK)
        b(x+s*15,y-1,z,3,6,6,skin)
        b(x+s*18,y-24,z+12,10,12,34,coat)
        b(x+s*16,y-22,z+30,9,9,9,skin)
    b(x,y-7,z+13.7,7,2,1.2,'a75543')
    b(x,y-24,z+32,39,6,7,INK)
    b(x,y-29,z+34,6,13,6,TRIM)


def number_plate(p,end,y,side,plate,green=False):
    b=p.block
    b(0,y,side*(end-1.8),48,16,2.8,INK)
    b(0,y,side*(end-.45),45,13.5,.7,'94e6bc' if green else '20549c')
    lettering=INK if green else 'f8faf1'
    p.lettering(plate,-6*side,y,side*end,28,10,lettering,side,px=14)
    # Two changing digits. UV.y is the bit mask of digits using each segment.
    segments=[(0,4,4.6,1.4,'02356789'),(0,0,4.6,1.3,'2345689'),(0,-4,4.6,1.4,'0235689'),
              (-1.7,2,1.2,2.6,'045689'),(1.7,2,1.2,2.6,'01234789'),
              (-1.7,-2,1.2,2.6,'0268'),(1.7,-2,1.2,2.6,'013456789')]
    for tag,x in ((9,11.8),(10,17.9)):
        for dx,dy,w,h,digits in segments:
            mask=sum(1<<int(d) for d in digits)
            b(side*(x+dx),y+dy,side*end,w,h,.1,(lettering,(tag,mask)),show=FRONT if side==1 else REAR)


def cabin(p,glass,spec,kind,body,far):
    van=kind=='Van'
    taxi=kind=='Taxi'
    # Belt height, lower and upper windscreen edges, C pillar and B pillar.
    sill,front,rear,nose,back,post={
        'Sedan':(91,123,-170,47,-103,-22),
        'Taxi':(94,119,-164,64,-114,-17),
        'Van':(105,173,-222,127,-217,41),
    }[kind]
    w=spec['width']*100-13
    top=spec['height']*100-8
    h=top-sill
    inset=4 if van else 9
    b=p.block
    pane=p if far else glass
    pane.block(0,sill+h/2,(front+rear)/2,w,h,front-rear,GLASS,
               inset=inset,rake=(back-rear,nose-front),show=(0,1,4,5))
    roof=MILK if taxi else body
    b(0,top+3,(nose+back)/2,w-2*inset+6,7,nose-back+10,roof)
    b(0,top+7,(nose+back)/2,w-2*inset-6,2,nose-back-6,roof)
    b(0,sill+.7,(front+rear)/2,w+4,3.2,front-rear+6,INK)
    for s in (-1,1):
        x=s*(w/2-1)
        for base,high,width,c in [(front,nose,9,body),(rear,back,14 if van else 19,body),(post,post-4,10,INK)]:
            b(x,sill+h/2,base,7,h+1,width,c,shift=-s*inset,rake=(high-base,high-base))
        if van:
            b(x,sill+h/2,-93,7,h+1,9,INK,shift=-s*inset)
            b(s*67,top+11,-48,6,6,305,TRIM)
            for z in (-192,94):b(s*67,top+8,z,7,8,10,INK)
        if far:continue
        # Sash, door cuts, mirror stalk and a silvered rear face.
        b(s*(w/2+1),sill+2.1,(front+rear)/2,3,2.2,front-rear-3,METAL)
        b(s*(w/2+8),sill+7,front-24,23,4,7,INK)
        b(s*(w/2+15),sill+10,front-24,17,11,12,body)
        b(s*(w/2+15),sill+10,front-30.5,14,8,1.6,GLASS)
        for edge in (post,94 if van else front-27,-96 if van else -89):
            b(s*(w/2+6.8),sill-31,edge,1,56,1.35,TRIM)
        for edge in (post+17,-83):
            b(s*(w/2+7.8),sill-11,edge,3.5,4.5,17,METAL)
    if not far:
        driver_z=76 if van else 16
        for s in (-1,1):
            b(s*38,sill+6,driver_z-22,46,37,14,SEAT)
            b(s*38,sill+25,driver_z-22,27,15,12,TRIM)
            b(s*38,sill+13,rear+44,26,20,12,SEAT)
        b(0,sill+6,rear+41,141,21,15,SEAT)
        b(0,sill+3,front-27,w-15,9,40,TRIM)
        b(0,top-8,nose-3,27,7,4,INK)
        driver(p,38,top-22,driver_z,'237c89' if taxi else ('904a30' if van else '355988'))
        if taxi:
            for s in (-1,1):b(38+s*7,top-22,driver_z+15,12,7,2,INK)
            b(38,top-21,driver_z+15,4,2,2,INK)
        for s in (-1,1): b(s*35,sill+4,front-3,56,2.3,3.4,INK)
    return sill

def taxi_trim(p,far):
    b=p.block
    b(0,158,-19,77,6,32,INK)
    b(0,168,-19,72,17,27,('fff2c0',3))
    for s in (-1,1):
        b(0,168,-19+s*13.5,66,15,2,'08665d')
        if not far:p.lettering('TAXI',0,168,-19+s*14.7,54,11,('fffee5',3),s,HEAVY,10)
        b(s*91.6,52,0,2.2,24,183,'0c7776')
        b(s*91.7,66,0,2,3.2,184,MILK)
        if far:continue
        for i in range(-8,9):
            b(s*93,54+4*(i%2),i*10,1.4,5,9,'f6d365')
        b(s*93.5,75,38,1.5,14,34,MILK)
        b(s*94.5,75,38,1,8,25,'087574')


def car(p,glass,spec,kind,far):
    b=p.block
    van=kind=='Van'
    taxi=kind=='Taxi'
    w=spec['width']*100
    body=('ffb928',8) if taxi else PAINT
    top=chassis(p,spec,body,far)
    sill=cabin(p,glass,spec,kind,body,far)
    end=spec['length']*50
    b(0,(sill+top)/2,0,w,sill-top,2*end-20,body)
    # Layered shoulders catch the sun on the fenders and bonnet.
    hood=173 if van else 121
    b(0,sill+1,(hood+218)/2,w-21,3,218-hood,body,inset=4,rake=(0,-6))
    if not van:
        b(0,sill+1,-194,w-18,4,55,body,inset=4,rake=(4,0))
    for s in (-1,1):
        b(0,45,s*(end-9),w-9,44,10,body)
        b(0,27,s*(end-7),w-13,9,10,TRIM)
        if far: continue
        b(s*(w/2+.5),32,0,1.8,3,178,METAL if not van else TRIM)
        b(s*(w/2+.5),sill-4,0,1.6,2.5,410,body)
        b(s*(w/2+1.3),77,146,2.1,4.5,12,AMBER)
    # Different grilles, running lights and rear clusters for each body style.
    nose=end-9
    if van:
        b(0,71,nose,w-10,34,8,TRIM)
        for s in (-1,1):
            b(s*67,72,nose+4,35,19,4,HEAD)
            b(s*84,72,nose+4.6,6,19.6,4,AMBER)
            b(s*82,83,-nose,14,55,6,INK)
            b(s*82,93,-nose-3,10,28,3,TAIL)
            b(s*82,71,-nose-3,10,10,3,AMBER)
            if not far:
                b(s*96.2,86,-133,2.5,3.5,151,TRIM)
                b(s*96,42,-36,2,2,145,TRIM)
        b(0,85,-nose,146,42,6,body)
        b(0,100,-nose-3,137,5,4,TRIM)
        b(0,183,-219,58,4,5,TAIL)
        if not far:
            for y in (64,72,80):b(0,y,nose+5,83,3,2.6,METAL)
            b(0,143,-221,5,76,5,TRIM,rake=(5,5))
            b(0,84,-nose-4,33,5.5,4,METAL)
            b(0,112,-223,80,2.5,4,INK)
    else:
        b(0,70,nose,w-11,23,8,INK)
        b(0,44,nose+4,118,14,4,INK)
        b(0,72,-nose,w-14,16,7,'512736' if not taxi else TRIM)
        for s in (-1,1):
            if taxi:
                b(s*63,71,nose+4,41,15,4,HEAD)
                b(s*81,70,nose+5,7,16,4,AMBER)
                b(s*64,72,-nose-4,38,15,4,TAIL)
                b(s*64,71,-nose-6,12,6,2,'ffe9bb')
            else:
                b(s*61,74,nose+4,47,7,4,HEAD)
                b(s*79,67,nose+4,9,9,4,HEAD)
                b(s*67,73,-nose-4,32,9,4,TAIL)
                b(s*78,67,-nose-4,10,7,4,TAIL)
                if not far:
                    b(s*88,74,214,5,6,25,HEAD)
                    b(s*88,73,-214,5,7,24,TAIL)
            if far:continue
            b(s*68,44,nose+4.6,21,10,3.6,TRIM)
            b(s*68,44,nose+6,13,4,2,HEAD)
            b(s*68,37,-nose-5,17,4,3,'b3332e')
        if not taxi:b(0,76,-nose-4,117,3,3,TAIL)
        if not far:
            for y in ((63,70,77) if taxi else (65,70)):
                b(0,y,nose+5,73 if taxi else 66,2.4,2.4,METAL if taxi else TRIM)
            b(0,72,nose+6,10,7,2,METAL)
            b(0,85,-nose,103,2,4,METAL)
            b(0,96,-163,36,3,5,TAIL)
    if taxi:taxi_trim(p,far)
    if van and not far:
        for s in (-1,1):
            b(s*72,43,nose+4,26,10,5,INK)
            b(s*72,43,nose+6,16,5,3,HEAD)
    if not far:
        plate={'Sedan':'冀A·K37','Taxi':'冀A·T20','Van':'冀A·N80'}[kind]
        for s in (-1,1):number_plate(p,end-.4,47 if s>0 else 54,s,plate)


def bus(p,glass,spec,far):
    b=p.block
    w=spec['width']*100
    end=spec['length']*50
    top=chassis(p,spec,TEAL,far,True)
    # Split the window belt into solid posts and a clear continuous cabin.
    b(0,(top+137)/2,0,w,137-top,2*end-20,TEAL)
    b(0,128,0,w+1,19,2*end-18,MILK)
    b(0,114,0,w+1,7,2*end-17,SUN)
    b(0,141,0,w-1,8,2*end-20,INK)
    pane=p if far else glass
    pane.block(0,217,0,w-5,144,2*end-23,GLASS,rake=(0,-11),show=(0,1,4,5))
    b(0,288,0,w,10,2*end-21,INK)
    b(0,301,0,w+1,18,2*end-18,MILK)
    b(0,311,0,w-10,3,2*end-38,'dce6de')
    b(0,322,-129,187,20,440,'a3bac0')
    b(0,332,-129,176,5,421,'d1dedb')
    for s in (-1,1):
        x=s*w/2
        for z in (-498,-397,-290,-182,-41,72,184,295,491):
            b(x,214,z,6.5,144,8 if abs(z)<490 else 13,INK)
        b(s*119,215,501,10,147,12,TEAL,rake=(-11,-11))
        b(s*120,216,-501,10,147,12,TEAL)
        b(s*119,116,501,14,48,16,TEAL)
        # Mirror arm and housing, set back from the foremost bumper.
        b(s*137,271,478,31,6,8,INK)
        b(s*149,251,478,10,39,12,TRIM)
        if far:continue
        b(s*149,251,471,7,32,3,METAL)
        for z in (-447,-344,-236,-110,16,128,239,395):
            b(x,265,z,3,3.5,106,TRIM)
        for z in (-491,-224,151,491):b(x,94,z,3,6,12,AMBER)
        for z in (-476,-373,3,111,208,370):
            b(x,68,z,1.2,73,2,TRIM)
        for z in (-422,58,161):b(x,92,z,2,5,14,METAL)
        for j in range(4):b(x,46+j*10,-425,2.2,4,61,TRIM)
        for z in (-462,0,451):b(s*112,302,z,31,7,8,AMBER)
        for z in (-221,64):b(s*50,335,z,67,3,89,'82999e')
    # The pavement is on the vehicle's right (-X).
    for z in (-111,397):
        b(-129,148,z,6,245,131,INK)
        for s in (-1,1):
            b(-133,157,z+31*s,3,185,54,GLASS)
            if not far:
                b(-135,145,z+11*s,2.5,79,3.5,SUN)
                b(-134.8,84,z+30*s,2,4,47,'a5c7cb')
        b(-134,31,z,3,5,123,SUN)
    # Full width windscreen header, destination and rear dot-matrix repeater.
    b(0,271,495,233,44,15,INK,rake=(-3,-3))
    b(0,260,-497,214,41,15,INK)
    b(0,117,504,w-20,53,8,'15434a')
    b(0,92,503,w-9,13,11,MILK)
    b(0,55,503,w-6,59,11,TEAL)
    b(0,54,-503,w-6,57,11,TEAL)
    b(0,110,-503,w-2,57,10,MILK)
    b(0,147,-503,w-8,18,11,TEAL)
    for s in (-1,1):
        b(s*91,63,509,50,38,6,INK)
        b(s*91,70,512,39,11,3,HEAD)
        b(s*93,55,512,32,6,3,HEAD)
        b(s*111,55,512.6,6,9,2.5,AMBER)
        b(s*103,94,-508,27,79,7,TRIM)
        b(s*103,116,-512,20,24,3,TAIL)
        b(s*103,91,-512,20,14,3,AMBER)
        b(s*103,72,-512,20,13,3,TAIL)
        b(0,32,s*507,w-13,10,11,TRIM)
    b(0,286,-504,94,7,6,TAIL)
    if far:
        b(0,271,504,115,12,3,AMBER)
        b(0,260,-505,55,11,3,AMBER)
        return
    p.lettering('石家庄公交',0,121,508.5,123,17,'e1f2df',px=17)
    p.lettering('1 路   新百广场',0,271,504,193,28,AMBER,px=18)
    p.lettering('1 路',0,260,-505.5,74,27,AMBER,-1,px=16)
    for i in range(6):b(0,90+i*8,-509,143,4,3,TRIM)
    for i in range(3):b(0,60+i*6,509,109,3,4,TRIM)
    for s in (-1,1):
        number_plate(p,end-.2,47,s,'冀A·D106',True)
        b(s*55,152,503,94,3.5,4,INK)
        b(s*55,148,504,6,10,4,INK)
    # Driver partition, handrails and rows of high-backed passenger seats.
    b(0,147,456,233,13,82,TRIM)
    b(67,169,362,67,74,13,SEAT)
    driver(p,66,193,397,'385e9e')
    b(66,210,397,34,8,31,'264367')
    b(66,208,415,33,3,10,INK)
    b(66,211,413,9,3,2,SUN)
    for z in (-427,-341,-255,-169,-83,3,89,175,261):
        for s in (-1,1):
            if s<0 and -200<z<-20:continue
            b(s*84,156,z,61,47,13,'216080')
            b(s*84,179,z,62,6,14,'f2b44d')
    # Seated riders sit just forward of their seat backs, clear of the aisle.
    for x,z,coat,hair in [(-88,113,'ee9940','43292d'), (84,199,'b93f35','262433'),
                          (86,-142,'1f8877','b8afa2'), (-86,-314,'dd6c55','202938')]:
        b(x,170,z,41,42,29,coat)
        b(x,202,z,33,33,32,('d69464',7))
        b(x,216,z-1,36,12,35,hair)
        b(x,204,z-12,34,26,13,hair)
        for s in (-1,1):
            b(x+s*8,202,z+16,4,5,2,INK)
            b(x+s*21,170,z+7,10,34,14,coat)
    for z in (-290,-41,184,295):
        for s in (-1,1):b(s*51,212,z,4,145,4,SUN)
    for s in (-1,1):b(s*51,253,-45,5,5,805,SUN)


def build(specs):
    meshes={}
    tyre=Panels(0)
    wheel(tyre)
    meshes['Wheel','Kit']=tyre.rows
    for kind,spec in specs.items():
        for far in (False,True):
            shell,glass=Panels(),Panels()
            if kind=='Bus':bus(shell,glass,spec,far)
            else:car(shell,glass,spec,kind,far)
            meshes[kind+('Far' if far else ''),'Kit']=shell.rows
            if not far:meshes[kind+'Glass','VehicleGlass']=glass.rows
    return meshes
