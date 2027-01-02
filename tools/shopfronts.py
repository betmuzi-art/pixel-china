"""Window displays share a metre-scale shop frame. The front pane sits at Z=0."""
from mesh import box, place, IVORY

OAK='ad7048'
BRASS='d4914d'
DARK='29333e'
TEAL='24645c'
PAPER='f4deb6'
SPINES=('365979','e5ac51','b54433','50847c','d7804d','dfd3ac','4c3e58','608692')


def books(w,offset=0,tiers=4):
    box(0,tiers*.245,-.122,w,tiers*.49,.129,'523530')
    for s in (-1,1):box(s*(w*.5-.043),tiers*.245,.1,.086,tiers*.49,.311,OAK)
    for j in range(tiers):
        y=.15+j*.49
        box(0,y,.105,w-.172,.069,.308,'ca945e')
        m=max(3,round((w-.23)/.139))
        step=(w-.23)/m
        for i in range(m):
            h=.24+((i*5+j*3+offset)%7)*.027
            u=(i-(m-1)*.5)*step
            box(u,y+.036+h*.5,.135,step-.012,h,.18,SPINES[(i*3+j+offset)%8])
            if (i+j)%3!=0:box(u,y+h-.043,.231,step-.036,.033,.016,PAPER)


def pot(x,y,z,variant,scale=1.):
    with place(x,y,z):
        def part(u,v,w,a,b,d,c,m='Solid'):
            box(u*scale,v*scale,w*scale,a*scale,b*scale,d*scale,c,m)
        part(0,.21,0,.43,.42,.43,'cc7643' if variant%2 else PAPER)
        part(0,.438,0,.492,.075,.494,'f8ba73')
        for i in range(5):
            u=(i-2)*.143
            v=1.14-abs(i-2)*.187+.086*((i+variant)%3)
            z=(i%3-1)*.14
            part(u,.44+(v-.44)*.5,z,.05,v-.44,.057,'406039')
            part(u,v-.15,z,.217,.238,.19,('35754d','86aa59','5d984b')[i%3],'Leaf')
            part(u,v+.039,z,.177,.164,.168,('fa6b6c','ffe5bd','f6ae39','eda6b9')[(i+variant)%4])


def cafe(w):
    box(0,.49,0,w,.943,.72,OAK)
    box(0,1.,0,w+.04,.102,.83,PAPER)
    box(-.25,1.368,-.074,.79,.641,.51,'883932')
    box(-.25,1.398,.177,.668,.43,.133,DARK)
    box(-.25,1.582,.29,.732,.124,.148,'c8b18e')
    for i in (-1,1):
        box(-.25+i*.124,1.253,.254,.151,.18,.15,IVORY)
        box(-.25+i*.118,1.457,.284,.052,.112,.083,'d5cdc2')
    for j in range(3):
        box(.377+j*.213,1.239,.16,.172,.372,.18,'f1e5ca')
        box(.377+j*.213,1.44,.16,.188,.043,.19,TEAL)
        box(.377+j*.213,1.237,.253,.16,.117,.035,'ad4f31')


def display(w,label,seed):
    """Two metres of real parallax, a suspended lamp and a recessed shop window."""
    box(0,1.825,-1.88,w,3.65,.12,'6b4238' if seed%2 else '364957')
    box(0,.139,-.91,w-.04,.27,1.84,OAK)
    box(0,3.548,-.96,w-.035,.21,1.97,'b89b79')
    for s in (-1,1):
        box(s*(w/2-.052),1.821,-.91,.105,3.641,1.97,'876753')
        box(s*(w/2-.071),1.831,.059,.114,3.614,.127,BRASS)
    box(0,1.862,.034,w-.17,3.17,.039,'accbd5','Balustrade')
    box(0,3.183,-.68,.037,.67,.04,DARK)
    box(0,2.889,-.68,.54,.196,.5,BRASS)
    box(0,2.76,-.68,.43,.079,.399,'ffe4a2','Light')
    box(0,.274,.1,w,.144,.27,DARK)
    box(0,3.48,.118,w,.13,.24,'ffc994','Rim')
    if any(c in label for c in '书物文照影礼'):
        with place(0,.295,-1.48):books(w-.22,seed)
        box(.07,.565,-.53,w*.65,.57,.59,OAK)
        for j in (-1,0,1):
            box(.06+j*w*.195,1.075,-.52,w*.17,.46,.09,SPINES[(seed+j)%8])
            box(.06+j*w*.195,1.169,-.464,w*.12,.087,.038,PAPER)
    elif any(c in label for c in '花陶'):
        for j in range(3):
            y=.29+j*.39
            box(0,y,-.504-j*.48,w-.26,.143,.448,'b58154')
            for u in range(-1,2):pot(u*w*.29,y+.072,-.5-j*.48,j+seed+u,.72+.064*((u+j)%3))
    elif any(c in label for c in '啡茶馆糕烤饼酥面点'):
        with place(0,.277,-.676):cafe(w-.22)
        for j in range(2):
            box(0,1.88+.53*j,-1.594,w-.18,.077,.37,OAK)
            for i in range(6):
                box((i-2.5)*w*.139,2.11+.53*j,-1.595,w*.112,.37,.215,SPINES[(i+j+seed)%8])
    else:
        for j in range(3):
            box(0,.57+.61*j,-1.13,w-.21,.105,.781,'dbb383')
            for i in range(4):
                u=(i-1.5)*(w-.19)*.25
                box(u,.812+.61*j,-1.04,w*.179,.38,.42,SPINES[(seed+i*3+j)%8])
                box(u,.823+.61*j,-.813,w*.106,.07,.052,IVORY)
        pot(-w*.265,.28,-.421,seed,.95)
    # Small business-hours plate on the inside of the front pane.
    box(w*.308,1.58,-.086,.42,.382,.038,DARK)
    for v in (1.677,1.571,1.514):box(w*.308,v,-.06,.276,.029,.024,IVORY)


def window_pair(width,label,seed):
    w=(width-3.14)*.5
    for s in (-1,1):
        with place(s*(1.41+w*.5),0,0):
            display(w,label,seed+int(s==1))
    box(0,1.832,-.385,2.82,3.668,.154,'2f4453','Shop')
    for s in (-1,1):
        box(s*1.355,1.843,-.158,.117,3.684,.461,DARK)
        box(s*.077,1.838,-.251,.089,3.65,.133,'926645')
        box(s*.221,1.361,-.11,.062,.812,.074,'f0c07f')
        box(s*.711,2.691,-.191,1.236,.088,.151,'dcaf77')
    box(0,.039,-.14,2.75,.078,.73,'783e34')
    box(0,3.751,-.701,width,.274,2.49,'5a453c')


def end_wall(w,h,seed):
    """Brick piers, a rain leader and window-mounted condensers on the blank gable."""
    box(0,h*.5,0,w-.1,h-.02,.17,'a07862' if seed%2 else '70818b')
    for i in range(1,int(h/3.69)):
        y=3.69*i
        box(0,y,.149,w,.164,.27,'ceab86')
        for j in (-1,0,1):
            u=j*w*.29
            box(u,y+1.616,.205,w*.188,2.021,.203,'3b5565','Windows')
            box(u,y+1.616,.335,.107,2.1,.146,'d1bfa7')
            box(u,y+.617,.309,w*.196,.155,.74,'d5c5aa')
        if i%2:
            box(.17*w,y+.96,.465,1,.583,.47,'c8c1ab')
            for k in range(4):box(.17*w,y+.799+k*.104,.713,.782,.037,.051,DARK)
    box(-w*.43,h*.48,.255,.18,h*.96,.179,'7c593f')
