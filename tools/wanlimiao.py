"""Wanlimiao pedestrian street. Local X runs east from the Zhonghua gate.
All geometry, the map footprints and the walking collision data share this plan.
"""
import json
from math import cos, sin, pi, sqrt
from random import Random

import mesh
import market, streetside, shopfronts
from market import FOOD
from mesh import ASSETS, ROOT, LATIN, IVORY, box, lettering, place, save, span

GOLD, RED, INK, TEAL = 'ffc169', 'c73a31', '19283d', '246465'
TILE, BRASS, PAPER = '344257', 'a56c42', 'ffe9c1'
NAMES = ('燕赵书局','石门礼物','井陉陶坊','北方照相馆','冀味小馆','老街茶社','梨园春',
         '太行花铺','布衣巷','麦香坊','槐安唱片','正太咖啡','平山山货','春秋百货','常山文具',
         '栾城酥饼','赵州茶点','少年书店','铁道模型','一针一线','晚风花店','红星鞋帽','石门影像','桥西糕点')
PALETTE = ('a74639','266c72','b76431','305889','873451','396855','775343','514780')


def sign(text,x,y,z,width,height,colour=PAPER,px=17,latin=False):
    opts={'font':LATIN} if latin else {}
    # Very thin luminous shop lettering is baked as a single outward face.
    # The freestanding crest has actual thickness so its silhouette survives.
    plain=mesh.section.startswith(('StreetBay','Bazaar'))
    with place(name='Type'+mesh.section if plain else mesh.section):
        lettering(text,x,y,z,width,height,colour,'Light',px=px,depth=.061,**opts)


def lantern(x,y,z,r=.36):
    with place(x,y,z):
        for h,f,c in [(-.7,.69,'dc4428'),(-.38,.95,'ff5928'),(0,1,'ff7630'),(.38,.95,'ff5928'),(.7,.69,'dc4428')]:
            box(0,h*r,0,1.73*f*r,.4*r,1.73*f*r,c,'Light')
        for s in (-1,1):box(0,s*.96*r,0,1.02*r,.2*r,1.02*r,GOLD,'Rim')
        box(0,-1.41*r,0,.2*r,.74*r,.2*r,'ed7b2b','Rim')


def gate(x,z,angle,far,primary=False):
    """Two overlapping luminous ribbons. Feet and clear headroom stay independent."""
    group='WanGate' if primary else 'SouthGate'
    with place(x,0,z,angle,group):
        for s in (-1,1):
            with place(name='WanPlinth' if primary else 'SouthPlinth'):
                box(s*8.65,.51,0,4.3,1.02,5.4,'27323e')
                box(s*8.65,1.06,0,4.32,.1,5.43,'a68a69')
                if not far:
                    box(s*8.65,.97,2.73,4.21,.073,.062,GOLD,'Rim')
                    for j in range(4):box(s*8.65,.24+j*.199,2.714,4.23,.022,.027,'485562')
        samples=48 if far else 156
        for layer in (0,1):
            for k in range(samples):
                t=(k+.5)/samples
                m=2*t-1
                wave=.55*sin(t*2.95*pi-.33)+.19*sin(t*6*pi)
                if layer:wave=1.02*cos(t*3.75*pi+.5)+.52*sin(t*2*pi)
                # Arch underside stays open for the two pedestrian lanes.
                outer=1.05+sqrt(max(0,1-m*m))*(9.2+.8*layer)+wave
                inner=1.025+sqrt(max(0,1-(m/.72)**2))*(6.7+.48*layer)+wave*max(0,1-m*m)
                if abs(m)>.72:inner=1.025
                outer=max(outer,inner+.51)
                zz=1.19-2.35*layer
                w=21.24/samples
                u=m*10.62
                box(u,(outer+inner)/2,zz,w,outer-inner,1.96,'383344')
                if far:continue
                for side in [-1,1]:
                    box(u,(outer+inner)/2,zz+side*1.012,w,outer-inner-.29,.095,'57bdf4','Arcade')
                box(u,outer-.056,zz,w,.112,2.16,'ce9660')
                box(u,inner+.03,zz,w,.15,2.15,'674230')
                box(u,inner+.12,zz+1.07,w,.1,.09,'f7c37d','Rim')
        for i in range(5):box(-6.42+i*1.59,10.66,1.34,.112,1.87,.135,'3d4051')
        box(-3.24,11.32,1.64,8.55,1.93,.24,INK)
        if not far:
            sign('湾里庙步行街',-3.24,11.62,1.91,8.02,1.18,'fff7df',34)
            sign('WANLIMIAO PEDESTRIAN STREET',-3.24,10.67,1.93,8.15,.394,'f0fbff',16,True)
            with place(0,7.81,-2.29,180):
                sign('湾里庙',0,1.36,0,4.2,1.21,IVORY,24)
            # Brass plaque, with an unobstructed passage on each side.
            with place(0,0,5.42,name='WanPlaque'):
                box(0,.26,0,5.2,.52,1.15,'584840')
                box(0,.69,0,4.8,.42,.94,'93703e')
                box(0,1.41,0,4.64,1.12,.72,'c69951','Bronze')
                for side in (-1,1):
                    box(0,1.43+side*.56,0,4.72,.09,.86,GOLD,'Rim')
                    box(2.29*side,1.43,0,.075,1.11,.84,GOLD,'Rim')
                lettering('湾 里 庙',0,1.64,.4,2.05,.325,'553621',px=19)
                lettering('全国示范步行街',0,1.16,.41,3.25,.345,'4e3225',px=18)
                for side in (-1,1):
                    box(side*2.95,.27,0,.81,.54,.83,'803e33')
                    for j in range(3):
                        box(side*2.95,.69+.24*j,0,1.13-.26*j,.25,1.13-.25*j,['316755','5a893c','88a74f'][j],'Leaf')
            # Continuous cap fixes the sign silhouette at all detail levels.
        box(-3.24,12.24,1.77,8.59,.12,.13,'c69763')


def lantern_row(x,w):
    with place(x,0,0,-90):
        for i in range(-9,10):
            y=7.04+1.45*(i/9)**2
            box(i*w/19,y,0,w/19+.012,.068,.075,'533e36')
            if i%2==0:
                box(i*w/19,y-.33,0,.04,.72,.04,BRASS)
                lantern(i*w/19,y-.85,0,.43)
            else:box(i*w/19,y-.12,0,.135,.21,.135,'ffe498','Light')


def flower(u,y,z,r):
    with place(u,y,z):
        for j in range(8):
            a=j*pi/4
            box(r*.59*cos(a),r*.59*sin(a),0,r*.61,r*.61,.15,'ff776b' if j%2 else 'f35254','Light')
        box(0,0,.17,.76*r,.76*r,.23,'ffc36b','Light')


def theatre(x,far):
    """Vermilion balconies, bracket sets, three stepped roofs and a crane mural."""
    with place(x,0,-16.9,0,'Tongle'):
        box(0,8,-4.1,29,16,9,'923c30')
        box(0,3.06,1,28.6,6.12,2.9,'773327')
        box(0,5.3,3.28,27.55,.82,4.64,'73332a')
        box(0,10.44,.85,14.1,9.42,.67,'a92c28')
        for center,width,eave in [(0,16.8,15.25),(-10.8,7.4,13.19),(10.8,7.4,13.19),(0,28.9,5.52)]:
            with place(center,eave,3.02):
                step=width/(12 if far else round(width/.34))
                for j in range(round(width/step)):
                    u=(j+.5)*step-width/2
                    lift=1.24*(abs(u)/(width/2))**5
                    box(u,lift,0,step,.45,5.3,TILE)
                    if far:continue
                    for k in range(4):
                        box(u,lift+.37+k*.25,-.43-k*.46,step,.36,4.44-.88*k,'3d495a' if j%2 else '505868')
                    box(u,lift-.19,2.72,step,.16,.23,GOLD,'Rim')
                    if j%2==0:box(u,lift+.16,2.63,.15,.19,.39,'ba874f')
                box(0,1.65,-1.65,width-.14,.32,.54,'ba8951')
                if far:continue
                for v,h,c in [(-.4,.24,RED),(-.69,.32,TEAL),(-.94,.13,GOLD)]:
                    box(0,v,1.39,width-.68,h,1.1,c)
                for k in range(round(width/1.27)):
                    u=(k+.5)*width/round(width/1.27)-width/2
                    for j in range(3):box(u,-1.22+j*.24,1.71,.39+j*.28,.22,.77+j*.16,[TEAL,'327599',GOLD][j])
        if far:return
        for i in range(-3,4):
            box(i*3.83,2.23,2.46,3.51,4.35,.21,'673b2b','Shop')
            for k in range(4):box(i*3.83+(k-1.5)*.78,2.34,2.61,.08,4.26,.12,'cd9a63')
        for i in (-13.35,-7.17,7.17,13.35):
            box(i,8.05,4.1,.6,14.7,.6,RED)
            for y in (.48,5.25,11.72):box(i,y,4.1,.81,.42,.81,BRASS)
            lantern(i*.92,10.42,4.77,.62)
        for s in [-1,1]:
            for j in range(9):
                box(s*(7.5+j*.68),7.48,4.04,.112,2.22,.16,RED)
            for y in [6.72,8.41]:box(s*10.19,y,4.08,6.4,.16,.27,GOLD,'Rim')
            for j in range(6):
                box(s*(6.34-.18*j),9.46,1.9,1.51-.13*j,7.32,.37,'872427' if j%2 else 'c1362c')
        with place(0,9.9,1.37):
            for j in range(26):
                v=(j-12.5)*.22
                box(-1.7,v,0,2*sqrt(8-v*v),.22,.12,'fcb456','Poster')
            for j in range(54):
                u=(j-26.5)*.2
                rise=.52+.58*cos(u*1.36)+.83*(1+sin(u*.79))
                box(u,-4.12+rise*.5,.22,.2,rise,.18,'206179','Poster')
                box(u,-4.22+rise*.26,.39,.2,rise*.52,.18,'224051','Poster')
            for j in range(18):
                u=(j-8.5)*.32
                v=.5+abs(u)*.72+.2*sin(u*2.3)
                box(u,v,.42,.32,1.18-abs(u)*.31,.12,IVORY,'Light')
            box(.8,.95,.49,2.52,.24,.14,IVORY,'Light')
            box(2.08,1.11,.49,.29,.21,.12,RED,'Light')
            box(2.58,.97,.49,.81,.105,.13,GOLD)
        box(0,14,4.95,9.56,2.8,.47,'5f2726')
        for y in (12.66,15.34):box(0,y,5.24,9.55,.13,.16,GOLD,'Rim')
        sign('同 乐 戏 院',0,14,5.28,8.47,1.71,'ffcf69',29)
        for i in range(6):
            box(0,.105+i*.195,6.88-i*.36,16.2,.21,.39,'b28872')
            box(0,.2+i*.195,7.06-i*.36,16.2,.045,.054,'ffdf91','Rim')
        box(0,2.94,2.64,11.95,3.13,.28,'6b2525')
        sign('燕 赵 戏 韵',0,3.04,2.89,7.3,1.29,IVORY,23)


def water_square(x,far):
    with place(x,0,0,0,'Shuilinglong'):
        for j in range(-20,20):
            v=(j+.5)*.5
            width=2*sqrt(100-v*v)
            box(0,.18,v,width,.36,.5,'c2afa0')
            if not far:
                box(0,.4,v,width-.35,.11,.5,'365683')
                box(0,.48,v,width-.74,.09,.5,'477daf','Arcade')
        # Petals spring from the outside rim and meet over the water curtain.
        for i in range(6):
            with place(angle=i*60):
                n=10 if far else 36
                for j in range(n):
                    f=(j+.5)/n
                    u=(f-.5)*9.8
                    y=1.26+6.63*sqrt(1-(2*f-1)**2)
                    v=8.42-1.77*sin(f*pi)
                    box(u,y,v,10/n+.038,.58+1.5*abs(2*f-1)**5,.84,'dfedfa','Rim')
                    if far:continue
                    box(u,y-.23,v-.57,10/n+.04,.26,.35,'ff93c0','Light')
                    box(u,y+.25,v-1.63*sin(f*pi),10/n+.05,.34,.43,'bbdeef')
                    if j%4==0:box(u,y,v-.5,.24,.22,1.78,'ccdfec')
                for s in [-1,1]:
                    box(s*4.72,1.77,8.22,.89,3.32,1.08,'d9e8ec')
        if far:return
        for i in range(52):
            a=i*pi/26
            for ring,height in [(5.6,4.1),(3.5,5.8)]:
                with place(ring*cos(a),.53,ring*sin(a)):
                    box(0,height/2,0,.112,height,.112,'58dcff','Fountain',window_grid=(a,height))
        for j in range(7):
            a=2*pi*j/7
            box(.48*cos(a),4.66,.48*sin(a),.21,8.26,.21,'ffdaed','Fountain',window_grid=(a,8.26))
        for i in range(24):
            a=pi*i/12
            box(9.47*cos(a),.56,9.47*sin(a),.34,.19,.34,'9ee9ff','Light')


def canopy(a,b,far):
    with place((a+b)/2,0,0,0,'Tianmu'):
        length=b-a
        box(0,13.62,0,length,.52,25.4,INK)
        box(0,13.31,0,length-.36,.16,24.3,'2677af','Skyshow')
        for s in (-1,1):
            for i in range(4):
                box(0,13.05-i*.22,s*(12.2+i*.44),length,.19,.45,'5792a7' if i%2 else '9ce4fa','Rim')
        for j in range(11):
            x=-length/2+j*length/10
            for s in (-1,1):
                box(x,6.53,s*12.65,.61,13.06,.69,INK)
                if far:continue
                box(x,6.51,s*12.26,.22,12.69,.12,'6ce8ff','Light')
                for k in range(10):
                    box(x,9.2+k*.38,s*(12.3-k*.24),.535,.43,.44,'b3c7cb')
            if not far:
                box(x,13.98,0,.44,.32,24.76,'809499')
                box(x,13.195,0,.098,.082,23.99,'8bb1ce')
        if not far:
            for s in (-1,1):
                with place(length/2*s,12.59,0,s*90):
                    box(0,0,.33,25.6,1.95,.71,INK)
                    sign('浪 潮 天 幕',0,0,.85,7.85,1.16,'c4f1ff',25)
                    for k in (-1,1):
                        for j in range(3):box(8.39*k,.27*j-.27,.75,7.39-.87*j,.105,.12,'8ddcef','Light')


def counter(width):
    # Visible stock behind the open counter, assembled in the shop's local frame.
    box(0,.52,.46,width,1.03,.88,'80543c')
    box(0,1.07,.51,width+.14,.13,1.02,'e9c192')
    box(0,.21,.93,width-.12,.12,.07,'f9a557','Rim')
    for s in (-1,1):
        box(s*width*.34,2.98,.73,.042,.72,.042,INK)
        box(s*width*.34,2.56,.73,.44,.23,.4,BRASS)
        box(s*width*.34,2.41,.73,.35,.086,.32,'ffda83','Light')


def kiosk(x,side,k,far):
    with place(x,0,side*7.5,180 if side==1 else 0,'Bazaar%02d'%(x//108)):
        color=PALETTE[k%len(PALETTE)]
        box(0,3.77,0,12.4,7.54,7.8,color)
        box(0,7.63,0,12.98,.29,8.38,INK)
        box(0,5.83,0,12.47,2.61,7.98,'375673','Glass')
        box(0,4.28,0,12.93,.19,8.3,GOLD,'Rim')
        if far:return
        for s in (-1,1):
            with place(angle=0 if s==1 else 180):
                for u in range(-5,6,2):
                    box(u,5.91,4.06,.13,2.68,.21,'c1956e')
                box(0,7.32,4.07,12.55,.16,.38,'ffd899','Rim')
                box(0,2,4.01,11.87,3.67,.21,'3a6171','Shop')
                box(0,4.07,4.34,12.31,1.03,.53,color)
                for j in range(15):
                    tone=IVORY if (j+k)%2 else color
                    if k%3==0:
                        for r in range(3):box((j-7)*.82,3.61-r*.159,4.06+.547*r,.819,.18,.566,tone)
                    else:
                        box((j-7)*.82,3.47,4.58,.819,.15,1.54,tone if k%3==1 else INK)
                        if k%3==1:box((j-7)*.82,3.31,5.27,.816,.197,.09,tone)
                box(0,3.35,5.31,12.35,.096,.075,'ffcc85','Rim')
                for p in [-5.9,-.1,5.9]:
                    box(p,1.78,4.22,.22,3.42,.46,INK)
                if s>0:
                    name=FOOD[k%len(FOOD)]
                    sign(name,0,4.12,4.65,len(name)*1.03,.81)
                    with place(-3,0,4.13):counter(5.15)
                    with place(3,0,4.13):counter(5.18)
                    for u in (-5.6,5.6):lantern(u,2.87,5.14,.315)
                else:
                    for i in range(5):box((i-2)*2.1,1.71,4.19,.087,3.36,.157,BRASS)
        for s in [-1,1]:
            with place(s*6.24,0,0,s*90):
                box(0,3.51,.04,7.92,6.93,.23,color)
                box(0,2.2,.17,6.78,3.84,.24,'315465','Shop')
                for j in range(-2,3):box(j*1.27,2.2,.35,.12,3.86,.21,'e0aa75')
                box(0,4.28,.54,7.47,.21,1.37,INK)
                box(0,4.19,1.26,7.52,.11,.12,GOLD,'Light')
                box(0,5.74,.24,6.83,2.19,.23,INK)
                sign(FOOD[k%len(FOOD)],0,5.98,.42,5.54,1.05,IVORY,16)
                sign('MINZU  '+str(k+1).zfill(2),0,5.12,.44,3.39,.3,GOLD,11,True)
        for j in range(3):
            box((j-1)*3.76,7.89,0,3.65,.19,5.81,'314254')
        if k%3==0:
            for n in range(3):
                box(0,8.13+n*.25,0,12.61-n*.89,.25,7.78-n*1.94,'344257')
            box(0,8.813,0,11.13,.21,.426,'af7548')
        elif k%3==1:
            for s in (-1,1):
                box(0,8.187,3.38*s,12.94,.84,.24,color)
                box(0,8.63,3.38*s,12.98,.097,.34,'b7e8dd','Rim')


def block(x,z,width,depth,height,angle,k,far,heritage=False):
    """Continuous street wall. Each bay has an arcade, sign and display window."""
    section='StreetBay%02d'%int(x//108)
    with place(x,0,z,angle,section):
        wall=['b89d83','ac6551','9f9386','9aafae','5a7684','c7b99f','b9b7aa'][k%7]
        if heritage:wall='ad4a35'
        recessed=x<100 and not far
        if recessed:
            # The first south plots have just 2.15 m before Xinbai's north wall.
            box(0,(height+3.84)/2,-depth/2,width,height-3.84,depth,wall)
            box(0,1.92,-(depth+1.754)/2,width,3.84,depth-1.754,wall)
            for s in (-1,1):box(s*(width*.5-.158),1.91,-.846,.315,3.82,2.13,wall)
            if x<25 and depth>6:
                with place(-width/2,0,-depth/2,-90):shopfronts.end_wall(depth,height,k)
        else:
            box(0,height/2,-depth/2,width,height,depth,wall)
        box(0,height+.3,-depth/2,width+.24,.61,depth+.31,'455361')
        if not recessed:box(0,2.51,.07,width-.3,4.96,.25,'33546c','Glass')
        box(0,5.06,.28,width+.12,.29,.81,'fcce8f','Rim')
        if height>8:
            box(0,(height+5.72)/2,.045,width-.75,height-6.48,.24,'477181' if k%2 else '304858','Windows')
        if far:return
        floors=max(1,round((height-5.9)/3.8))
        for j in range(floors):
            y=5.65+j*(height-5.82)/floors
            box(0,y,.21,width,.53,.49,wall)
            if j%2==0:box(0,y+.27,.47,width,.069,.095,GOLD,'Rim')
        count=round(width/5)
        for j in range(count+1):
            u=(j/count-.5)*(width-.36)
            box(u,(height+5.13)/2,.28,.48,height-5.13,.52,wall)
            if k%3==1:box(u,(height+5.1)/2,.57,.083,height-5.34,.085,'a5dcf2','Rim')
        box(0,height-.29,.63,width+.32,.23,.48,GOLD,'Rim')
        if depth>6:
            box(0,height+1.34,-depth*.5,width*.54,1.61,depth*.48,'607482')
            for j in range(3):
                box((j-1)*3,height+2.26,-depth/2,2.55,.34,2.65,'93a2a4')
        bays=max(1,round(width/10.8))
        step=width/bays
        for j in range(bays):
            index=(k*3+j)%len(NAMES)
            name=NAMES[index]
            col=PALETTE[(k+j)%len(PALETTE)]
            with place((j+.5)*step-width/2,0,.31):
                box(0,4.46,.2,step-.21,1.19,.56,col)
                sign(name,0,4.46,.53,min(len(name)*.97,step*.75),.82,IVORY,16)
                box(0,3.77,.42,step-.14,.16,1.28,INK)
                box(0,3.73,1.13,step-.12,.088,.1,GOLD,'Light')
                if recessed:
                    with place(name='ArcadeWindow%02d'%(x//36)):
                        shopfronts.window_pair(step-.34,name,index)
                for s in [-1,1]:
                    box(s*(step/2-.22),1.9,.03,.39,3.8,.65,wall)
                    if recessed:continue
                    box(s*.75,1.72,.045,1.43,3.41,.22,'456574','Shop')
                    box(s*.1,1.53,.25,.046,.88,.073,'edd69f')
                    box(s*step*.31,1.86,.06,step*.22,2.59,.18,INK)
                    box(s*step*.31,1.88,.19,step*.205,2.4,.12,PALETTE[(index+j+2*s)%8],'Poster')
                    box(s*step*.31,2.19,.27,1.03,1.06,.07,'f8c880','Poster')
                    box(s*step*.31,1.09,.27,1.19,.078,.07,'ffde98','Rim')
            if j==0 or (j==bays-1 and k%2):
                with place((j+.5)*step-width/2,0,.61):
                    box(0,9.34,.07,step*.6,6.42,.24,INK)
                    box(0,9.32,.27,step*.55,6.04,.18,PALETTE[(k+j+4)%8],'Poster')
                    for n in range(6):
                        box((n-2.5)*step*.082,7.17+.34*sin(n+k),.41,step*.078,1.45,.14,'ffb677','Poster')
                    if heritage:
                        for n,ch in enumerate('同乐街'):sign(ch,0,11.3-n*1.17,.43,1,1.05,'ffcf8b',17)
                    else:
                        if k%3==0:
                            flower(0,10.33,.48,1.34)
                        elif k%3==1:
                            for dx in range(-5,6):
                                box(dx*.26,10.43,.48,.258,2*sqrt(2.1-(dx*.26)**2),.14,'ffe19e','Poster')
                            for dx in range(-6,7):
                                box(dx*.35,9.31+.55*sin(.68*dx),.61,.35,.67,.12,'4aabbb','Poster')
                        else:
                            sign('石门',0,10.72,.51,3.14,1.51,'ffd694',17)
                            sign('SHIMEN',0,9.31,.51,3.35,.69,IVORY,12,True)
        if heritage:
            for j in range(3):
                box(0,5.53+j*.24,1.03-j*.24,width+.51,.23,1.49-j*.36,TILE)
            for i in range(bays*2):
                lantern((i+.5)*width/(2*bays)-width/2,4.46,1.79,.35)
            for i in range(bays):
                box((i+.5)*step-width/2,7.11,.71,step-.1,.21,.35,'a72a22')
        if k%3==0 and depth>8:
            with place(0,height+1.27,-.35):
                box(0,0,0,15.1,2.43,.31,INK)
                sign(['民族商场','金桥百货','石门广场','新华商厦','燕赵商都'][k//3%5],0,0,.21,12.7,1.82,'ffeabb',20)


def furniture(x,side,k):
    with place(x,0,side*14.05,180 if side==1 else 0,'Walkway%02d'%(x//108)):
        box(0,.29,0,3.38,.58,1.45,'9b8d81')
        box(0,.62,0,3.5,.11,1.56,'e0caaf')
        for i in range(5):
            box((i-2)*.64,.81,0,.63,.34+((k+i)%3)*.1,1.16,['507b42','467147','83a046'][(k+i)%3],'Leaf')
            box((i-2)*.64,1.1,.21,.21,.2,.23,['f58c94','f3b955','dc5c6f'][i%3])
        if k%2==0:
            for j in (-1,1):
                for n in range(3):
                    u=j*(.57+n*.389)
                    box(u,1.102,-.32,.32,.238+n*.095,.31,'3f7752','Leaf')
                    box(u,1.27+n*.048,-.34,.168,.14,.171,('ffc355','ffe195','e36b6c')[(n+k)%3])
        else:
            box(0,2.81,0,.17,5.62,.17,INK)
            box(0,5.17,0,.47,1.44,.48,'ffe3a3','Light')
            box(0,5.98,0,.8,.18,.81,INK)
            box(0,4.41,0,.61,.17,.66,BRASS)
            box(0,3.99,.07,2.32,.12,.13,BRASS)
            for s in (-1,1):lantern(.95*s,3.4,.13,.32)
        for i in range(4):
            box(3.6,.51,(i-1.5)*.165,2.77,.12,.156,'ab6743')
        for u in (2.53,4.67):box(u,.24,0,.095,.48,.59,INK)



def snack_cart(x,z,angle,k):
    """Striped, single-storey gift-box carts, distinct from the shopping pavilions."""
    with place(x,0,z,angle,'MarketCarts'):
        box(0,1.63,0,3.79,3.26,2.42,'b04430')
        with place(0,1.63,-1.24,180):
            box(0,0,0,2.92,2.64,.12,'712a24')
            market.pictogram((0,0,0,3)[k%4],0,0,.13,2.54)
        box(0,1.91,1.24,3.49,1.66,.12,'43242c')
        for j in range(14):
            u=(j-6.5)*.266
            box(u,.55,1.28,.21,1.05,.14,'db5b32')
            colour='ffedce' if j%2 else 'cf392b'
            for i in range(4):
                box(u,2.79-i*.114,1.32+.26*i,.266,.13,.28,colour)
            box(u,2.34,2.13,.265,.21,.1,colour)
        box(0,1.09,1.5,3.81,.14,.68,'eeac61')
        for j in range(6):
            box((j-2.5)*.52,1.37,1.52,.35,.43,.32,['bb5538','e7ba4c','fcce84'][j%3])
            box((j-2.5)*.52,1.61,1.52,.24,.07,.25,'fff6da')
        box(0,3.11,1.29,3.86,.8,.29,'a02420')
        sign(['胡桃酥','烤红薯','牛肉饼','甜梨汤'][k%4],0,3.12,1.48,2.51,.51,IVORY,16)
        box(0,3.62,0,3.94,.19,2.7,'f06432')
        box(0,3.57,0,.41,.39,2.77,'f8dc98')
        for side in (-1,1):
            for j in range(10):
                u=(j+.5)*.116
                y=.84*sqrt(1-((u-.58)/.58)**2)
                box(u*side,3.74+y,0,.12,.14,.36,'ffe7a2','Rim')
        box(0,3.88,0,.37,.38,.52,'ffa13c')


def water_frontage(x,far):
    # A dark glazed tower and lower curved retail plinth frame the water pavilion.
    # These are estimated skyline masses, outside the gate's measurement groups.
    with place(x+45,0,54,0,'WaterTower'):
        box(0,65,0,28,130,31,'365673','Windows',window_grid=(16,32,18))
        box(0,130.77,0,27,1.58,30,'93a9b0')
        box(0,132.11,0,21,1.11,25,'4a626c')
        if far:return
        for j in range(32):
            y=4.05*j+1.35
            box(0,y,0,28.39,.37,31.42,'233d52')
            box(0,y+.26,0,28.54,.154,31.55,'89dafa' if j<24 else 'ffcd94','Ribbon')
        for s in (-1,1):
            for j in range(17):
                box(s*14.06,65,(j-8)*1.78,.13,129.87,.096,'66879a')
                box((j-8)*1.61,65,s*15.55,.09,129.85,.122,'7290a0')
        with place(-14.27,128.34,-5,-90):
            sign('石家庄',0,0,0,10.6,2.39,'ffd08a',22)
        for j in range(5):
            box(0,131.55,(j-2)*3.5,17,.34,2.68,'63727b')


def corner_screen(x,side):
    # Hand-authored moon, bridge spans and a river reflection in a stepped border.
    with place(x,12.17,side*16.41,180 if side==1 else 0,'RiverScreen'):
        box(0,0,0,16.82,10.41,.62,'243b52')
        box(0,0,.38,16.29,9.97,.26,'2f9ccc','Rim')
        for j in range(36):
            y=4.68-j*.268
            box(0,y,.55,15.86,.268,.12,mesh.mix('122456','ea7263',min(1,j/25)) if j<26 else '275576','Poster')
            if abs(y-1.53)<2.43:
                box(3.16,y,.69,2*sqrt(2.43**2-(y-1.53)**2),.268,.1,'ffd489','Poster')
            if j>=26:box(3.16+.55*sin(j),y,.74,1.88+.55*cos(j*2),.21,.087,'eeb063','Poster')
        for i in range(50):
            u=(i-24.5)*.31
            y=-1.63-.014*u*u
            box(u,y,.73,.31,.36,.136,'fce3a3','Poster')
            if abs(u)<5.2:
                box(u,-1.89-.064*u*u,.77,.31,.29,.16,'ffa77b','Poster')
            if i%3==1:box(u,y+.36,.75,.114,.41,.128,'ffe4c5','Rim')
        sign('石 门 印 象',-3.25,2.51,.79,7,1.38,'ffdda3',21)
        sign('SHIJIAZHUANG',-3.28,1.22,.81,6.81,.42,IVORY,12,True)


def promenade(data,far):
    p=data['street']
    length=p['length']
    edge=p['front']
    sky_a,sky_b=p['canopy']
    stage,water=p['theatre'],p['water']
    depth=p['south_gate']
    layout={'boxes':[], 'paths':[], 'plots':[], 'displays':[], 'rooms':[]}
    def add(name,x,y,z,angle):
        layout['displays'].append([name,round(x,3),y,round(z,3),angle])
    def hit(x,z,w,d,h=1,y=0):
        layout['boxes'].append([round(a,3) for a in (x,y+h/2,z,w,h,d)])
    def building(x,z,w,d,h,angle,k,heritage=False):
        block(x,z,w,d,h,angle,k,far,heritage)
        co,si=round(cos(angle*pi/180)),round(sin(angle*pi/180))
        a=x-si*d/2
        b=z-co*d/2
        dx,dz=(w,d) if co else (d,w)
        hit(a,b,dx,dz,h)
        if x<100:hit(x,z+co*.194,w,.388,3.8)
        layout['plots'].append([round(v,2) for v in (a,b,dx,dz,h)])
    def path(x,z,u,v,n):
        layout['paths'].append([x,z,u,v,n,0])
    gate(0,0,-90,far,True)
    gate(water,depth,0,far)
    for side in (-1,1):
        hit(0,side*8.65,5.4,4.3,5.7)
        hit(water+side*8.65,depth,4.3,5.4,5.7)
    hit(-5.42,0,1.4,6.8,2.06)
    hit(water,depth+5.42,6.8,1.4,2.06)
    hit(0,0,4.45,14,3.4,7)
    hit(water,depth,14,4.45,3.4,7)
    theatre(stage,far)
    hit(stage,-19.1,29,9.3,16)
    hit(stage,-11.4,16.3,5.2,1.3)
    water_square(water,far)
    for j in range(-5,5):
        v=j*2+1
        hit(water,v,2*sqrt(100-v*v),2,.78)
    canopy(sky_a,sky_b,far)
    layout['rooms'].append([(sky_a+sky_b)/2,0,sky_b-sky_a,25.4,13.62])
    for s in [-1,1]:
        for j in range(11):hit(sky_a+(sky_b-sky_a)*j/10,s*12.65,.64,.72,13.53)
    water_frontage(water,far)
    # Shopfronts along the theatre and across from the neon gate.
    for i,(at,side) in enumerate([(44,-1),(71,1),(768,1),(774,-1),(795,1),(797,-1)]):
        if not far:snack_cart(at,side*7.35,180 if side==1 else 0,i)
        hit(at,side*7.32,3.98,3.29,3.81)
    if not far:
        for at,side in [(20,-1),(53,1),(321,-1),(586,1),(751,-1),(929,1)]:
            corner_screen(at,side)
    # The main pedestrian axis is continuous. Its two paving rectangles meet
    # along an edge, so overlapping transparent surfaces are never needed.
    with place(name='WanPaving'):
        span(-15,-.17,-39,length+12,.014,39,'c6b9a6','Road')
        span(water-24,-.14,39,water+24,.014,173,'c6b9a6','Road')
        if not far:
            for a,b in [(0,water-24),(water+24,length)]:
                for s in [-1,1]:
                    for u,width,c in [(2.56,.12,'95735a'),(3.02,.31,'76685a'),(11.68,.22,'978775'),(15.72,.57,'887465')]:
                        box((a+b)/2,.021,u*s,b-a,.012,width,c,'Road')
                    for j in range(a,b-3,4):
                        box(j+1.91,.03,s*3.02,2.76,.022,.096,'ffce88','Rim')
                for j in range(a+1,b-4,8):
                    box(j,.022,0,.21,.012,4.6,'9f8972','Road')
            for s in (-1,1):
                for u in [4.63,5.1,10.4]:
                    box(water+u*s,.024,94,.17,.021,152,'9c806c','Road')
            for r in (12.7,16.3,20.2):
                for k in range(64):
                    with place(water,0,0,k*360/64):
                        box(0,.029,r,r*.091,.025,.31,'846f66','Road')
                        box(0,.046,r,r*.068,.009,.076,'f9cb91','Rim')
            for x in (13,64,124,194,264,345,536,611,646,729,794,920,988,1051):
                lantern_row(x,34)
    # Modular buildings remain behind the existing Xinbai north wall at the west end.
    rng=Random(1953)
    for side in (-1,1):
        intervals=[(5,181),(190,355),(360,538),(547,657),(714,829),(902,1080)]
        if side==1:intervals.insert(4,(657,714))
        else:intervals.extend([(657,714),(829,902)])
        for a,b in intervals:
            count=max(1,round((b-a)/29))
            for i in range(count):
                step=(b-a)/count
                x=a+(i+.5)*step
                back=2.15 if x<85 and side==1 else rng.choice((12,16,19))
                h=rng.choice((14.3,17.6,20.4,24.6,27.7))
                if x<85 and side==1:h=13.6
                front=32.3 if 829<x<902 else 24.7 if 657<x<714 else edge
                k=round(x*.21)+(1 if side==1 else 7)
                building(x,side*front,step-.27,back,h,180 if side==1 else 0,k,620<x<740)
        for i in range(4):
            building(water+side*(28 if i==0 else 16.8),34+i*32,31.81,14.1,17.81+i*2.25,
                     -90 if side==1 else 90,3+i+8*side)
        for i in range(7):
            x=water+side*14.54
            z=41+i*16
            if not far:
                with place(x,0,z,0,'SouthWalk'):
                    box(0,2.9,0,.21,5.77,.24,INK)
                    box(0,5.58,0,.53,1.22,.53,'ffe8bb','Light')
                    lantern(-side*.72,4.72,0,.42)
                    box(-side*.48,5.35,0,1.17,.15,.18,BRASS)
            hit(x,z,.3,.3,5.98)
        for i in range(49):
            x=13+i*22+(3 if side==1 else 0)
            if x>length-9 or abs(x-water)<36 or abs(x-stage)<22:continue
            k=i+int(side==1)
            if not far:furniture(x,side,k)
            if k%2==0:
                for kind in ('MarketTrunk','Canopy%d'%((k//2)%3)):
                    add(kind,x,0,side*14.05,((k//2+int(side>0))%4)*90)
            hit(x,side*14.05,3.48,1.57,1.1)
            hit(x-3.6*side,side*14.05,2.79,.67,.55)
            if k%2==0:hit(x,side*14.05,.35,.35,4.65)
            else:hit(x,side*14.05,.2,.2,5.94)
    for i,x in enumerate(p['shops']):
        side=(-1,1)[i%2]
        if i<p['open_shops']:
            layout['rooms'].append([x,side*7.5,12.4,7.8,7.92])
            market.shop(x,side,i,far,hit,lantern)
            continue
        kiosk(x,side,i,far)
        hit(x,7.5*side,12.53,8.21,7.81)
        hit(x,3.02*side,12.42,1.04,1.94)
    streetside.fixtures(data,hit,add,far)
    for side in [-1,1]:
        for i in range(4):
            x=water+side*11.61
            z=43+i*32
            if not far:snack_cart(x, z, -90 if side==1 else 90,i)
            hit(x,z,3.69,3.98,3.75)
    with place(length-4,0,0,-90,'EastGate'):
        for s in (-1,1):
            box(s*11,5.12,0,1.08,10.24,2.16,'925235')
            box(s*11,5.16,1.15,.54,9.63,.2,'fcb362','Rim')
            hit(length-4,s*11,2.16,1.22,10.2)
        box(0,9.1,0,23.19,2.14,2.13,'903b2b')
        for k in range(4):
            box(0,10.23+.21*k,0,24.27-k*.51,.23,3.42-k*.57,TILE)
        if not far:
            for s in (-1,1):
                with place(angle=0 if s==1 else 180):
                    sign('湾 里 庙 步 行 街',0,9.13,1.13,11.82,1.48,'ffdd93',26)
                    for k in (-1,1):lantern(8.58*k,7.39,1.11,.57)
    # Skyline masses behind the shopping frontage and the far terminus.
    with place(name='WanSkyline'):
        for i in range(33):
            x=17+33*i
            for side in (-1,1):
                if side==1 and (x<240 or abs(x-water)<74):continue
                h=rng.randrange(9,23)*3.25
                z=side*rng.uniform(60,90)
                residential=i%4 in (1,2)
                tint=('56748a','a89380','b4a28a','5d7987')[i%4]
                box(x,h/2,z,27,h,24,tint,'Far' if residential else 'Stripe')
                box(x,h+1,z,22,2,19,'a5b2b8')
                if residential:
                    for dx in (-8,0,8):
                        box(x+dx,h*.494,z-side*12.32,2.64,h*.988,1.22,'dac7ae')
                    box(x+4,h+2.63,z,9,1.51,6,'685b52')
                else:
                    box(x-3,h+2.9,z,12,2.03,14,'677986')
                    box(x-3,h+4.13,z,12.61,.47,14.58,'b6c5c8')
        for z in range(-70,191,27):
            box(1123,19.5,z,35,39,24,'6e8391','Far')
        span(245,-.62,-112,1145,-.15,211,'a0a9a3','Road')
        span(water-115,-.14,173,water+117,-.12,201,'4e5861','Road')
        for i in range(7):box(water-98+29*i,16.4,202,25,32.8,16,'657c91','Windows')
    # Short independent strolls can sleep while the player is at the opposite end.
    for a,b in [(5,97),(97,188),(188,282),(282,364),(364,444),(444,524),(524,620),
                (620,668),(668,712),(712,814),(814,848),(885,974),(974,1079)]:
        path(a,-.67,b,-.67,6 if a<100 or a==668 else 4)
        path(a,1.23,b,1.23,4)
        for s in (-1,1):
            lane=7.25 if s==-1 and a==668 else 15.74
            path(a,lane*s,b,lane*s,3)
    for s in [-1,1]:
        path(water-29,s*13.72,water+29,s*13.72,6)
        path(water+12.15*s,-12,water+12.15*s,36,5)
        path(water+4.1*s,19,water+4.1*s,151,9)
        path(stage-17,5*s,stage+17,5*s,5)
    path(-10,-4.85,15,-4.85,5)
    path(-11,4.8,16,4.8,4)
    return layout


def build():
    data=json.loads((ROOT/'data/landmarks/wanlimiao.json').read_text())
    detail=promenade(data,False)
    save('wanlimiao.glb')
    distant=promenade(data,True)
    assert detail==distant
    (ASSETS/'lod').mkdir(exist_ok=True)
    save('lod/wanlimiao_far.glb')
    (ASSETS/'wanlimiao_layout.json').write_text(json.dumps(detail,separators=(',',':'))+'\n')


if __name__=='__main__':
    build()
