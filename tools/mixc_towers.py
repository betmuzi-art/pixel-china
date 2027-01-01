"""Roof, window modules and tower crowns for the Shijiazhuang MixC."""
from math import sin, sqrt

from mesh import HEAVY, IVORY, box, lettering, mix, place


def apartment_mark():
    # Top of the north end of D's broad west face, visible from the junction.
    box(0,0,-.21,16.25,3.13,.31,'264658')
    lettering('I',-6.95,0,0,.61,2.45,IVORY,'Light',font=HEAVY,px=20)
    for j,row in enumerate(['01100110','11111111','11111111','01111110','00111100','00011000']):
        for k,c in enumerate(row):
            if c=='1':
                box(-4.48+(k-3.5)*.41,(2.5-j)*.41,0,.41,.41,.29,'ff344d','Light')
    lettering('万象城',2.5,0,0,9.35,2.46,'fff3da','Light',px=32,depth=.3)


def apartment(w,d,base,top,floors,letter):
    pitch=(top-base)/floors
    mid=(base+top)/2
    # A blue vertical service pier interrupts the porcelain courses at one end.
    pier=8.2
    for sign in (-1,1):
        with place(0,0,sign*d/2,0 if sign==1 else 180):
            u=sign*(pier-w)*.5
            box(u,mid,.15,pier,top-base,.4,'4a6a7e','Glass')
            box(u+sign*(pier/2-.26),mid,.42,.52,top-base,.22,'253f54')
            for k in range(1,6):
                box(u+(k-3)*1.34,mid,.37,.08,top-base,.1,'7e9baa')
            for j in range(floors):
                y=base+j*pitch
                box(u+1.36*sign,y+pitch*.56,.44,1.25,1.28,.22,'243e51')
                box(u-sign*.23,y+.41,.37,pier-.58,.08,.09,'7891a1')
            # Recessed, narrow ventilation panels alternate with the larger panes.
            for k in range(1,13):
                a=sign*(pier/2+(w-pier)*(.5-k/13))
                box(a,mid,.065,.22,top-base,.17,'a4b1b6')
                if k%3==0:
                    box(a+sign*.54,mid,.075,.84,top-base,.15,'33495b')
    for j in range(floors):
        y=base+j*pitch
        box(pier*.5,y+.53,0,w-pier-.08,1.06,d+.48,'d2d8d8')
        box(pier*.5,y+1.12,0,w-pier-.14,.1,d+.54,'8b9fa9')
        # Narrow end faces have much finer bands and a vertical strip of glass.
        for sign in (-1,1):
            box(sign*(w/2+.12),y+.47,0,.28,.63,d-.02,'94a7b3')
    for sign in (-1,1):
        box(sign*(w/2+.215),mid,-d*.29,.32,top-base,5.4,'365a70','Glass')
        box(sign*(w/2+.4),mid,-d*.29,.1,top-base,.15,'94aaba')
    if letter=='D':
        with place(-w*.5+10.6,top+1.47,d/2+.76):
            apartment_mark()


def office(w,d,base,top,floors,letter):
    pitch=(top-base)/floors
    mid=(base+top)/2
    # Each side has narrow projecting floor edges and one recessed plant floor.
    for j in range(floors):
        y=base+j*pitch
        box(0,y+.32,0,w+.45,.46,d+.45,'3c596b')
        box(0,y+.62,0,w+.74,.16,d+.74,'91a7b3')
        if j==floors//2:
            box(0,y+1.59,0,w+.51,1.66,d+.51,'314654')
            for k in range(4):
                box(0,y+.93+k*.41,0,w+.62,.095,d+.62,'95a5ac')
    for side in (-1,1):
        for width,depth,angle in [(w,d,0),(d,w,90)]:
            with place(angle=angle+(180 if side<0 else 0)):
                for i in range(1,round(width/1.65)):
                    x=width*(i/round(width/1.65)-.5)
                    box(x,mid,depth/2+.05,.077,top-base-.12,.15,'6e8798')
                x=(width/2-6.2)*(1 if letter=='B' else -1)
                box(x,mid,depth/2+.285,1.32,top-base,.37,'1e364a')
                for sign in (-1,1):
                    box(x+.68*sign,mid,depth/2+.49,.125,top-base,.18,'819aaa')
                # The crown is a comb of upright fins, not a solid step pyramid.
                for k in range(round(width/1.04)):
                    x=width*((k+.5)/round(width/1.04)-.5)
                    box(x,top+1.97,depth/2+.2,.255,3.88,.57,'a7bac4')
    if letter=='B':
        with place(-w/2-.85,top+1.65,-d/2+7,-90):
            box(-3.25,0,0,2.64,2.64,.22,'e5a23c','Light')
            lettering('华润',1.33,0,.05,5.8,2.6,'fff7df','Light',px=29,depth=.31)


def crown(w,d,top,apartment):
    # Four metres between the last occupied floor and the top of the plant.
    box(0,top+1.38,0,w+.15,2.76,d+.15,'425a6c' if apartment else '405568','Glass')
    box(0,top+.09,0,w+.86,.18,d+.86,'bdcdd1')
    box(0,top+2.84,0,w+.46,.16,d+.46,'bac8cc')
    box(0,top+2.99,0,w-2,.19,d-2,'657987')
    box(0,top+3.54,0,w*.42,.92,d*.36,'9ca8ac')
    for j in range(5):
        box((j-2)*w*.074,top+3.79,d*.24,w*.061,.35,1.45,'455765')
    for sign in (-1,1):
        box(0,top+3.25,sign*(d*.5-.85),w-1.28,.56,.35,'adbec6')
        box(sign*(w*.5-.76),top+3.25,0,.35,.56,d-2,'adbec6')
        for k in range(3):
            box(sign*w*.34,top+3.38,(k-1)*3.65,4.2,.62,2.92,'475b64')
            for j in range(3):
                box(sign*w*.34,top+3.73,(k-1)*3.65+(j-1)*.81,3.65,.09,.35,'85969d')
    if apartment:
        for sign in (-1,1):
            for k in range(round(w/1.2)):
                x=w*((k+.5)/round(w/1.2)-.5)
                box(x,top+1.5,sign*(d/2+.16),.115,2.5,.19,'7998ab')


def towers(data):
    base=data['profile']['height']
    for t in data['towers']:
        x,z=t['center']
        w,d=t['size']
        residential=t['use']=='apartment'
        top=t['height']-4
        floors=t['floors']
        pitch=(top-base)/floors
        with place(x,0,z,t['yaw'],'MixTowers'):
            box(0,(top+base)/2,0,w,top-base,d,'536e81' if residential else '36556d',
                'Windows',window_grid=(round(w/1.85) if residential else round(w/1.65),floors,round(d/1.65)))
            if residential:
                apartment(w,d,base,top,floors,t['id'])
            else:
                office(w,d,base,top,floors,t['id'])
            for j in range(floors):
                # One continuous strand per floor, with a shared night gradient.
                tint=mix('65b9ff','fb8676',.5+.47*sin(j*.17+.06*x))
                box(0,base+j*pitch+.69,0,w+1.04,.116,d+1.04,tint,'Ribbon')
            crown(w,d,top,residential)


def skylights(p):
    # Lanterns on the arc between the parapet and the two residential towers.
    h=p['height']
    with place(p['rear_corner'],h,-p['back'],135,'MixRoof'):
        for x,z,r in [(-79,-170,9),(-111,-88,7)]:
            with place(x,0,z):
                for k in range(-int(2*r),int(2*r)):
                    v=(k+.5)*.5
                    width=2*sqrt(r*r-v*v)
                    rise=1.45-.67*(v/r)**2
                    box(0,.32,v,width,.62,.5,'5e696e')
                    box(0,(rise+.64)/2,v,width-.33,rise-.64,.5,'a9c6cd','Glass')
                    if k%4==0: box(0,rise+.041,v,width,.096,.17,'f4dba3','Rim')
                for i in range(12):
                    with place(angle=i*15):
                        box(0,1.52,0,2*r-.6,.15,.155,'e3dac4')
                        box(r-.35,.78,0,.23,1.5,.194,'947e64')
                        box(.35-r,.78,0,.23,1.5,.194,'947e64')
        for x,z,angle in [(-52,-198,52),(-100,-138,22),(-110,-112,13)]:
            with place(x,0,z,angle):
                box(0,.4,0,11,.8,24,'666969')
                for k in range(8):
                    box(0,1,k*3-10.5,10,.48,2.82,'7393a0','Glass')
                for k in range(4):box(k*3.32-4.98,1.26,0,.14,.2,24,'b4c3c7')
        # Low maintenance paths and ducts connect the plant rooms.
        for x,z,w,d in [(-72,-71,46,3),(-57,-45,2.5,51),(-45,-161,2.5,102),
                         (-61,-199,40,2.5),(-81,-136,3,55),(-38,-96,15,3)]:
            box(x,.076,z,w,.115,d,'aeaba0')
        for x,z,angle,count in [(-70,-38,90,5),(-47,-160,90,6),(-102,-67,0,4)]:
            with place(x,0,z,angle):
                for k in range(count):
                    box(5*k,1.18,0,4.96,.97,2.25,'8b9698')
                    box(5*k,1.34,0,.21,1.1,2.39,'bac0bd')
                    box(5*k,.42,0,.28,.79,2.04,'455464')
        for x,z in [(-70,-55),(-56,-25),(-29,-211),(-103,-61),(-67,-135),(-27,-74)]:
            with place(x,0,z):
                box(0,.36,0,15,.7,8,'69767b')
                for i in range(4):
                    u=i*3.6-5.4
                    box(u,1.41,0,3.12,1.55,6.14,'98a5a8')
                    for j in (-1,1):
                        box(u,2.21,1.51*j,2.56,.14,2.56,'445966')
                        for k in range(4):box(u,2.32,1.51*j+(k-1.5)*.57,2.35,.12,.16,'89989c')
