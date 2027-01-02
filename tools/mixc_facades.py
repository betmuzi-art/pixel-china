"""Street-facing details, in the local frame of each stretch of curtain wall."""
from math import atan2, degrees, hypot, sin

from court import window
import shopfronts
from mesh import IVORY, LATIN, box, lettering, place

METAL='a2aeb2'
BROWN='473b3e'
STONE='e0ccad'
GOLD='ffde9e'
DARK='253542'


def glass_bay(x,width,bottom,top,z,spacing=1.85):
    """Glazing behind metal mullions, with a transom at each storey."""
    h=top-bottom
    n=max(1,round(width/spacing))
    y=(top+bottom)/2
    box(x,y,z,width,h,.36,'41647a','Glass')
    for i in range(n+1):
        box(x+(i/n-.5)*width,y,z+.24,.128,h-.048,.18,'80909a')
    for i in range(1,round(h/3.9)):
        box(x,bottom+i*h/round(h/3.9),z+.28,width,.18,.22,'586674')


def lobby(x,width,label,z=.98):
    with place(x,0,z):
        glass_bay(0,width,.02,8.24,.07)
        box(0,4.54,1.28,width+.4,.43,3.12,BROWN)
        box(0,4.51,2.87,width+.37,.1,.1,GOLD,'Rim')
        box(0,5.43,.58,width-.25,1.55,.34,DARK)
        lettering(label,0,5.46,.83,min(width-1,len(label)*1.08),1,IVORY,'Light',px=21,depth=.15)
        for side in (-1,1):
            box(side*2.12,1.98,.49,3.96,3.92,.21,'996a43','Shop')
            for j in (-1,0,1):
                box(side*2.12+j*1.94,2,.68,.095,4,.21,'b59778')
            box(side*.32,1.81,.89,.072,.92,.12,GOLD)
        box(0,3.99,.65,8.36,.13,.28,'b19067')
        box(0,.054,1.6,8.5,.11,2.62,'844335')


def poster(x,y,z,k):
    """Three original illustrated lightboxes on the Ziqiang Road side."""
    with place(x,y,z):
        base,light,shade,title=[
            ('40284f','ffc969','b56c79','乐'),
            ('325165','f8d497','679da3','映'),
            ('933e40','ffe08b','df8c59','宴')][k]
        box(0,0,0,6.3,10.95,.45,'312d31')
        box(0,0,.26,6.12,10.76,.16,'c8b49b')
        box(0,0,.39,5.8,10.46,.16,base,'Poster')
        for i in range(13):
            j=(i-6)*.27
            box(.83,j+2.59,.51,2*(3.0-j*j)**.5,.27,.09,light,'Poster')
        for j in range(16):
            h=1.35+1.65*(.5+.5*sin(j*.56+k*1.62))
            box((j-7.5)*.36,-5.2+h/2,.57,.36,h,.07,shade,'Poster')
        lettering(title,-1.02,-.32,.69,2.33,2.74,'fff5df','Poster',px=23,depth=.14)
        box(0,-3.82,.69,3.47,.13,.08,IVORY,'Light')
        box(0,-4.25,.7,2.12,.09,.08,GOLD,'Light')


def garage(x,z):
    with place(x,0,z):
        # Shaded opening and a set-back security grille at the edge of the playable street.
        box(0,2.38,.18,11.7,4.76,.56,'101e2b')
        box(0,4.9,.45,12.1,.66,.74,DARK)
        for sign in (-1,1):
            box(sign*5.79,2.33,.39,.45,4.65,.89,'818589')
            box(sign*3.12,4.32,.58,3.7,.07,.13,'ffdc99','Rim')
            for j in range(4):
                box(sign*5.49,.38+j*.48,.96,.25,.22,.24,'f6ba38')
        for j in range(7):
            box(0,.45+j*.49,.468,10.68,.086,.04,'29343c')
        lettering('P',-3.94,5.93,.79,1.07,1.14,'e9f5ff','Light',font=LATIN,px=18)
        lettering('停车场',.18,5.93,.79,4.45,1.11,IVORY,'Light',px=19)
        for i in (-1,0,1):
            box(i*5.04,.48,1.22,.32,.96,.32,'28343a')
            box(i*5.04,.74,1.22,.36,.2,.36,'ffc54c','Rim')
        box(0,3.39,1.16,11.1,.126,.13,'f0ae3b')


def south_wall(w,h):
    # Looking north, B is on the left, A on the right.
    box(0,14.1,.65,w,27.8,.41,STONE,'Bronze')
    for j in range(13):
        box(0,7.8+j*1.51,.89,w,.071,.092,'b3a592')
    for i in range(12):
        box(((i*37)%91)-44,10+((i*7)%12)*1.25,.97,7+(i%4)*2,.24,.102,'aa9989')
    for x,width in [(-58,18),(52,30)]:
        glass_bay(x,width,0,h+.08,1.19)
        box(x,27.94,1.4,width+.36,.47,.87,METAL)
    # A broad folded chocolate fascia rises around the illuminated posters.
    for i in range(87):
        x=i-48.5
        upper=8.9+min(12.8,max(0.,(x+24)*1.32))
        base=6.52
        box(x,(upper+base)/2,1.09,1,upper-base,.52,BROWN)
        box(x,upper+.16,1.42,1,.31,.84,'78695e')
        box(x,upper+.31,1.91,1,.12,.11,GOLD,'Rim')
    box(-2.8,21.97,1.97,29,.46,2.56,DARK)
    for i in range(3):
        poster(-13.4+8.4*i,15.13,1.64,i)
    for i in range(85):
        box(i-47.5,3.25,1.16,1,6.5,.44,'9fabae' if i%2 else '626e75')
    glass_bay(-33,29.6,.03,7.6,1.63)
    glass_bay(15.2,16.9,.02,21.73,1.76)
    glass_bay(30.7,12.7,.02,15.39,1.57)
    for x in [-41,-32,-23,31]:
        with place(x,0,2.1):
            box(0,3.78,.13,8.72,.25,1.59,'443f41')
            box(0,3.63,.93,8.72,.1,.11,GOLD,'Rim')
            for j in range(3):
                window(2.68*(j-1),.06,2.2,'花' if x<0 else '咖啡',j)
    box(15.1,21.86,2.49,18.75,.48,4.42,DARK)
    box(15.1,21.59,4.7,18.69,.13,.15,GOLD,'Rim')
    box(15.1,25.01,1.58,17.92,5.83,.56,'a5b3b9')
    garage(-5.5,1.64)
    lobby(-55,13.2,'华润大厦  B',1.8)
    lobby(15.1,15.75,'万 象 城',2.19)
    lobby(49.4,16.5,'华润大厦  A',1.79)
    box(-5.5,.006,6.6,11.12,.038,10.4,'52606a','Road')
    for dx in (-5.26,0,5.26):
        box(-5.5+dx,.035,6.6,.13,.016,10.32,'e6d5ad','Road')


def east_shops(w,h):
    # North is to the right when seen from Liming Street.
    last=w/2
    glass_bay(last-11,21.9,.04,h-.55,.96)
    for i in range(11):
        box(last-22.9-i*1.29,4.36,.88,1.28,8.72,.76,'66727b' if i%2 else 'abaeaa')
    box(last-29.5,17.7,.95,14.6,17.91,.5,'e7d5b7','Bronze')
    box(last-29.5,17.8,1.3,8.68,12.43,.39,BROWN)
    poster(last-29.5,17.8,1.72,1)
    # Apartments carry their white courses all the way down to the shop lintels.
    left=-w/2
    run=60.
    wall=left+run/2
    box(wall,17.91,.91,run,20.23,.43,'526473','Windows')
    for j in range(6):
        box(wall,8.58+3.35*j,1.24,run,.92,.47,'cbd3d5')
    for j in range(27):
        x=left+(j+.5)*run/27
        box(x,18,1.17,.32,19.9,.24,'9caab1')
        if j%4==0:box(x+.85,18,1.15,1.07,19.96,.17,'374453')
    for j in range(8):
        x=left+run+1.4+j*2.71
        box(x,13.83,1.04,2.69,27.64,.61,'89979e')
        for y in (10.3,15.8,21.3):
            box(x,y,1.39,2.68,1.59,.27,'3b515f','Glass')
    signs=['咖啡','面包工坊','花房','中山书店','茶铺','眼镜','便利店','石门小馆']
    for j,label in enumerate(signs):
        x=left+17.1+j*8.35
        with place(x,0,1.61):
            box(0,5.86,.06,8.32,4.12,.67,'d9c8ac','Bronze')
            glass_bay(0,7.46,3.84,7.64,.59)
            with place(0,0,1.11):
                shopfronts.window_pair(8.29,label,j)
            for sign in (-1,1):
                box(sign*4.015,1.915,.12,.316,3.83,2.34,'c1ae94')
                box(sign*4.015,1.896,1.32,.111,3.777,.115,'a27a54')
            box(0,4.36,1.12,7.7,1.13,.36,['344144','795038','526951','304563'][j%4])
            box(0,4.99,1.36,7.89,.14,1.48,'6a6261')
            lettering(label,0,4.38,1.36,len(label)*.82,.74,IVORY,'Light',px=18,depth=.15)
            box(0,3.822,1.16,7.79,.082,.55,GOLD,'Rim')
            if j%2==0:
                for n in range(13):
                    box((n-6)*.584,3.768,1.977,.58,.129,1.08,IVORY if n%2 else ['884038','306249','33414e','845d32'][j//2])
    lobby(left+6.62,12.2,'万象城  D',1.66)
    lobby(last-12,14.3,'北 门',1.53)


def wing(p,rear,front,far=False):
    # Normal points out of the podium. Follow every vertex of the loading court.
    stations=[p['start']]+[q[0] for q in p['rear_insets']]+[p['rear_corner'],p['end']]
    h=p['height']
    for a,b in zip(stations,stations[1:]):
        da,db=rear(a,p),rear(b,p)
        length=hypot(b-a,db-da)
        angle=180+degrees(atan2(db-da,b-a))
        south=a==p['rear_corner']
        name='MixSouth' if south else 'MixEast'
        with place((a+b)/2,0,-(da+db)/2,angle,name):
            box(0,h/2,.0,length+.14,h,1.19,STONE if south else 'b8ad9f','Bronze')
            box(0,h+.21,.03,length+.25,.48,1.41,'c4c2b9')
            if far:
                box(0,3.59,.72,length,7.17,.3,'4c6374','Glass')
                if south:
                    box(-3,14,.83,36,12,.81,BROWN)
                continue
            if south:
                south_wall(length,h)
            elif a==p['start']:
                east_shops(length,h)
            else:
                # Split service walls, silver fins, a lower glass link and grilles.
                for j in range(1,6):
                    box(0,2.28+j*4.03,.78,length-.74,1.18,.41,'476275','Glass')
                for j in range(round(length/3)):
                    x=length*((j+.5)/round(length/3)-.5)
                    box(x,14.15,1.05,.23,27.64,.41,'bdafa2')
                glass_bay(0,length-.13,.02,5.5,1.09)
                box(0,7.12,1.73,length,.52,2.48,'394854')
                box(0,6.91,3.03,length-.15,.079,.15,GOLD,'Rim')
                if b==p['rear_corner']:
                    glass_bay(-length*.5+13,25,0,h+.09,1.44)
                    lobby(-length*.5+12.98,15,'华润大厦  A',2.03)
                elif a==0:
                    lobby(0,13.96,'万象城  C',1.67)
                elif a<0:
                    for k in range(16):
                        box(0,1.5+k*.15,1.48,length-1.55,.113,.38,'41505b')
    for end in (p['start'],p['end']):
        a,b=front(end,p),rear(end,p)
        with place(end,0,-(a+b)/2,90 if end>0 else -90,'MixCorner'):
            box(0,h/2,0,b-a+.35,h,.58,'436070','Glass')
            if not far:
                for i in range(7): box(0,2.4+i*3.91,.41,b-a+.53,.17,.33,'a6bdbe')


def lattice(length,low,high,distance,phase):
    # Pixel-stepped diagonals continue through panel joints on the curved return.
    pitch=(high-low)/(2 if high<19 else 3)
    n=round(length/.23)
    for i in range(n):
        a=(i+.5)*length/n
        x=a-length/2
        for sign in (-1,1):
            y=low+((sign*(a+phase)/3.38) % 1)*pitch
            while y<high:
                box(x,y,distance+sign*.031,length/n,.56,.26,'cdd6d8')
                y+=pitch


def returns(p,front,far=False):
    # Glass turns the corner at the north entrance. The long west screen is flat.
    for side,stations in [('north',[p['start'],-98,-91,-83,-74]),('west',[108,117,154,p['end']])]:
        phase=0.
        for a,b in zip(stations,stations[1:]):
            da,db=front(a,p),front(b,p)
            w=hypot(b-a,db-da)
            angle=degrees(atan2(db-da,b-a))
            north=side=='north'
            with place((a+b)/2,0,-(da+db)/2,angle,'MixCorner'):
                box(0,13.83,.32,w+.24,27.64,1.79,'364f62','Glass')
                if far:
                    box(0,12.17,1.27,w,8.72 if north else 13.57,.21,'8298a4')
                    continue
                glass_bay(0,w,.04,27.28,1.15)
                screen=north or a==117
                if screen:
                    top=15.91 if north else 22.3
                    lattice(w,7.27,top,1.81,phase)
                    box(0,top+.17,1.73,w+.15,.29,.81,'cdd8d5')
                    box(0,top+.34,2.11,w+.14,.125,.14,GOLD,'Rim')
                    box(0,7.03,1.64,w+.15,.29,1.11,'b2b9b6')
                    box(0,6.91,2.24,w+.14,.113,.16,GOLD,'Light')
                    if not north or b==-83:
                        lobby(0,min(w-1,14),'万 象 城',1.67)
                    if not north:
                        for flank in (-1,1):
                            with place(13.2*flank,0,1.76):
                                for n in range(4):
                                    window(2.27*(n-1.5),.04,1.87,'咖啡' if flank<0 else '花店',n)
                        box(0,24.97,1.45,w+.12,4.88,.77,STONE,'Bronze')
                        box(0,27.51,1.31,w+.18,.24,1.29,'e9dfd0')
                        lettering('the',9.07,25.94,2.04,2.46,.88,IVORY,'Light',font=LATIN,px=19)
                        lettering('miX',10.2,24.57,2.12,5.74,1.94,'c4e3ef','Light',font=LATIN,px=28)
                        lettering('C',13.86,24.1,2.21,1.74,1.84,'ffb142','Light',font=LATIN,px=28)
                        lettering('万象城',16.9,25.37,2.13,4.36,1.49,IVORY,'Light',px=23)
                if north:
                    box(0,26.04,1.4,w+.18,3.77,.92,'44414b','Bronze')
                    box(0,24.14,1.74,w+.15,.28,.97,'ebe4d8')
                    box(0,24,2.19,w+.1,.094,.19,GOLD,'Rim')
                    if b==-74:
                        lettering('万象城',0,26.05,2.04,8.82,1.89,'f5e8cd','Light',px=26)
                elif a==108:
                    box(0,17.52,1.33,w+.02,20.21,.75,STONE,'Bronze')
                    for j in range(10):
                        box(0,9+j*1.84,1.79,w,.094,.22,'ae9584')
                elif a==154:
                    box(0,6.44,1.89,w,.4,.96,'c4c7c4')
                    box(0,6.31,2.43,w,.11,.23,IVORY,'Rim')
            phase+=w
