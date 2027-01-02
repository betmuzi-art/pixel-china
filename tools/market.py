"""Minzu Road shops. Local +Z faces the customer, all measurements in metres."""
from mesh import box, place, lettering, IVORY, LATIN
from people import head, PALETTE

INK, GOLD, CREAM, WOOD = '202939','ffcf82','fff1cb','945335'
# Shopfront, shaded recess, edge and piping.
TRIMS = [('a63725','582a24','e59a48'), ('117e8b','124653','9fe7da'),
         ('176456','42272c','d69744')]
FOOD = ('缸炉烧饼','老冰糕','正定八大碗','雪梨汤','手作糖画','牛肉板面','鲜花铺','桥头烤串',
        '驴肉火烧','酸枣汁','剪纸工坊','石门邮局','铁板浮雕','炸糕铺','藁城宫面','赵县梨膏')
# A shared counter kit is instanced once per nearby stall, not per item.
STOCK = ('Bread','Ice','Bowls','Drinks','Skewers','Bowls','Flowers','Skewers',
         'Bread','Drinks','Prints','Prints','Prints','Bread','Bowls','Drinks')


def text(label,x,y,z,w,h,c=IVORY,px=17):
    lettering(label,x,y,z,w,h,c,'Light',px=px,depth=.035)


def disc(x,y,z,r,h,c,role='Solid'):
    """Octagonal stack, five non-overlapping strips."""
    for i,ratio in enumerate((.62,.91,1.,.91,.62)):
        box(x,y,z+(i-2)*.4*r,r*2*ratio,h,.4*r,c,role)


def bread(x,y,z,r):
    disc(x,y+.045,z,r,.09,'b85a22')
    disc(x,y+.105,z,r*.92,.03,'f7a842')
    for i in range(4):
        box(x+(i-1.5)*.32*r,y+.126,z+(.33 if i%2 else -.24)*r,.16*r,.012,.24*r,'fff1a2')


def bowl(x,y,z,r,c):
    for j,(s,t) in enumerate(((.6,'354479'),(.82,IVORY),(1,'416ba1'),(.94,IVORY))):
        disc(x,y+(.125+.25*j)*r,z,r*s,r*.25,t)
    for j in range(3):
        box(x+(j-1)*.44*r,y+r*(1.09 if j==1 else 1.04),z,r*.43,r*.35,r*.97,c if j!=1 else '78a847')


def ice_pop(x,y,z,c,scale=1):
    with place(x,y,z):
        def b(v,w,h,d,t):box(0,v*scale,0,w*scale,h*scale,d*scale,t)
        b(.07,.04,.14,.05,'edad69')
        b(.275,.21,.29,.119,c)
        b(.435,.15,.03,.11,c)
        b(.214,.214,.052,.122,IVORY)
        box(-.052*scale,.35*scale,.061*scale,.022*scale,.082*scale,.018*scale,IVORY)


def stock(kind):
    """1.0 m high service top. One material per instanced tray."""
    for i in range(2):
        with place(2.5*i-1.25,0,0):
            if kind=='Bread':
                box(0,.06,0,2.15,.12,.78,'67371e')
                for j in range(-2,3):
                    for side in (-1,1):bread(j*.407,.12,side*.18,.164)
            elif kind=='Ice':
                box(0,.12,0,2.35,.24,.81,'75d5db')
                for j,c in enumerate(('ff756c','ffe9b4','78473a','68c6a4','ffc33b','f69fab')):
                    ice_pop((j-2.5)*.36,.21,0,c)
            elif kind=='Bowls':
                for j in range(4):bowl((j-1.5)*.56,.005,.05,.231,('c8472a','c8934a','824027','d28c37')[j])
            elif kind=='Drinks':
                for j,c in enumerate(('eaa24e','8d3343','ec7e36','8cbd64','eead69')):
                    u=(j-2)*.45
                    box(u,.25,0,.31,.5,.32,c)
                    box(u,.5,0,.34,.06,.34,IVORY)
                    box(u,.26,.166,.22,.14,.02,CREAM)
                    box(u+.08,.61,0,.032,.16,.035,'df5640')
            elif kind=='Skewers':
                box(0,.09,0,2.23,.18,.58,'353648')
                for j in range(-4,5):
                    u=j*.238
                    box(u,.21,.09,.033,.036,.88,'cc9a62')
                    for k in range(3):box(u,.22,-.2+.153*k,.14,.114,.124,'c0542a' if (k+j)%3 else 'eda93a')
            elif kind=='Flowers':
                for j in range(5):
                    u=(j-2)*.44
                    box(u,.14,0,.32,.28,.34,'d88a58')
                    box(u,.43,0,.082,.32,.073,'376844')
                    for s in [-1,1]:box(u+s*.09,.38+s*.04,0,.09,.12,.17,'75ac51')
                    box(u,.65,0,.23,.21,.24,('ff6681','ffbb3d','ffedd8')[j%3])
            else:
                for j in range(4):
                    u=(j-1.5)*.55
                    box(u,.31,0,.51,.62,.12,'662e24')
                    box(u,.31,.07,.44,.53,.041,'cc3d2f' if j%2 else '257875')
                    for k in range(-2,3):box(u+k*.059,.34,.102,.055,.33-abs(k)*.12,.025,'ffe2a4')


def cook(x,z,style,apron):
    """Reuse the street characters' head proportions, with apron and work cap."""
    skin,hair,coat,pants=PALETTE[style]
    with place(x,.05,z):
        def put(joint,x,y,z,w,h,d,color,dye=False):
            box(x*.01,y*.01,z*.01,w*.01,h*.01,d*.01,color)
        head(put,style,False,skin,hair,coat)
        box(0,1.845,0,.56,.11,.54,IVORY)
        box(0,1.94,0,.49,.09,.47,IVORY)
        box(0,1.808,.282,.57,.045,.05,apron)
        box(0,1.014,0,.48,.61,.32,'ffebd3')
        box(0,.925,.169,.42,.55,.037,apron)
        for s in (-1,1):
            box(s*.14,.37,0,.21,.74,.29,pants)
            box(s*.145,1.25,.17,.049,.118,.03,apron)
            box(s*.33,1.12,0,.17,.37,.29,IVORY)
            box(s*.33,1,.18,.145,.14,.22,skin)
            box(s*.33,1.012,.335,.15,.159,.14,skin)
        box(0,1.13,.19,.119,.063,.02,'f4b633')


def pictogram(kind,x,y,z,size):
    # Legible even when approaching a shop from the end of the street.
    grids=[
        ('...c..c..c.....','..c..c..c......','....ooooooo....','.oooyycyycyoo..',
         'ooyycyycyyyyyo.','oycyyyyyyycyyyo','ooyyycyycyyynno','.nooooooooonnn.','..nnnnnnnnnnn..'),
        ('...cccc...','..crrrrc..','..cprrrc..','..cprrrc..','..cccccc..','..cbbbbc..','...cccc...','....yy....','....yy....'),
        ('..c..c..c..','...c..c..c.','..c..c..c..','..yrygry...','ccccccccccc','.bcbbbbbcb.','..bcccbcb..','...ccccc...','....bbb....'),
        ('......cc..','.....cc...','ccccccccc.','.cgggggc..','.cgygygc..','.cgggggc..','.cyryryc..','..ccccc...'),
        ('........c.','.....rryc.','....ryrr..','...ccyr...','..rryc....','.ryrr.....','.cyr......','c.........'),
        ('...rrr...','.rrryrrr.','.rryyyrr.','...rrr...','g...g...g','ggg.g.ggg','.ggggggg.','..yyyyy..','...yyy...'),
        ('....c....','...ccc...','..ccycc..','.ccyyycc.','ccyyryycc','.ccyyycc.','..ccycc..','...ccc...','....c....')]
    colors=dict(o='d65821',y='ffb635',n='a84822',c='fff1ca',r='ff604a',p='ffcdcc',b='49b5da',g='82b943')
    grid=grids[kind]
    m=size/max(map(len,grid))
    for row,line in enumerate(grid):
        for col,ch in enumerate(line):
            if ch!='.':
                box(x+(col-(len(line)-1)*.5)*m,y+((len(grid)-1)*.5-row)*m,z,m,m,.081,colors[ch],'Poster')


def shell(k,lantern):
    color,dark,trim=TRIMS[k]
    # Recessed upper storey, masonry ends, timber transoms and cornice.
    box(0,5.63,0,12.4,4.18,7.8,dark)
    box(0,1.77,-3.76,12.4,3.54,.28,color)
    for s in (-1,1):
        box(s*6.03,1.77,0,.34,3.54,7.8,color)
        with place(s*6.21,0,0,90*s):
            box(0,3.72,.08,7.74,7.31,.23,dark)
            box(0,2.09,.22,7.36,3.72,.18,color)
            box(0,2.09,.334,6.98,3.35,.077,trim)
            box(0,2.09,.388,6.85,3.22,.078,dark)
            for j in (-1,1):
                for i in range(4):
                    box(j*(2.19+.31*i),2.08,.46,.09,3.11,.09,trim)
            pictogram(k,0,2.22,.489,3.31)
            box(0,5.91,.25,7.4,2.04,.32,color)
            text(FOOD[k],0,6.04,.442,5.5,1.1,px=23)
            lettering('MINZU   0'+str(k+1),0,5.22,.44,3.17,.34,trim,'Light',font=LATIN,px=14)
            box(0,4.38,.42,7.89,.23,1.17,INK)
            box(0,4.26,1.02,7.8,.078,.093,GOLD,'Rim')
        box(0,5.87,s*3.936,12.17,2.41,.16,'3c7381' if k==1 else '484154','Windows')
        for j in range(-6,7):box(j*.972,5.93,s*4.063,.118,2.54,.17,trim)
        box(0,7.22,s*4,12.52,.24,.45,color)
        box(0,7.34,s*4.22,12.66,.096,.148,trim,'Rim')
    box(0,7.78,0,12.94,.28,8.57,INK)
    for i in (-1,0,1):box(i*3.75,7.99,0,3.42,.17,5.7,'435565')
    box(0,4.17,4.05,12.8,1.22,.55,color)
    for h in (3.65,4.68):box(0,h,4.34,12.74,.056,.11,trim,'Rim')
    text(FOOD[k],-.04,4.17,4.42,len(FOOD[k])*1.12,.83,px=25)
    for s in (-1,1):
        box(s*5.89,1.796,4.06,.33,3.55,.49,dark)
        box(s*5.89,1.79,4.32,.07,3.49,.076,trim)
        for y in (.23,3.08):box(s*5.89,y,4.06,.41,.28,.55,trim)
    if k==1:
        # Scalloped ice-cream awning in mint and vanilla.
        for i in range(22):
            u=(i-10.5)*.58
            c=trim if i%2 else IVORY
            for j in range(4):box(u,3.54-j*.107,4.07+j*.371,.578,.13,.39,c)
            box(u,3.075,5.31,.579,.28,.14,c)
            box(u,2.916,5.31,.44,.06,.124,c)
    else:
        for i in range(-16,17):
            u=i*.394
            lift=(abs(i)/16)**6*(.54 if k==2 else .18)
            for j in range(3):
                box(u,3.77-j*.13+lift,4.18+.42*j,.394,.163,.52,
                    ('30404d','435366')[i%2] if k==2 else ('7c2a1b','a33e27')[i%2])
            box(u,3.40+lift,5.27,.389,.19,.21,trim)
        for u in (-5.29,-3.97,2.27,5.29):
            box(u,3.05,4.88,.041,.75,.041,dark)
            lantern(u,2.675,4.88,.338)
    # Back panel and return form a service area. The public door is +X.
    box(-1.45,1.819,.43,9.18,3.602,.19,dark)
    box(2.98,1.79,1.88,.17,3.58,2.93,color)
    box(2.98,1.729,3.93,.24,3.41,1.22,trim)
    box(4.36,3.03,4.05,2.52,.55,.39,dark)
    text('入 口',4.36,3.05,4.283,1.56,.36,trim)
    box(4.36,.048,3.89,2.46,.034,1.47,color)
    for j in range(3):
        for s in (-1,1):box(4.36+s*.14*j,.071,3.62+j*.15,.16,.015,.14,IVORY)
    for j in range(4):
        u=-4.85+j*2.2
        box(u,2.365,.56,1.97,.88,.106,trim)
        box(u,2.365,.62,1.88,.79,.061,color)
        label=(('原味','芝麻','椒盐','红糖'),('牛奶','红豆','香芋','山楂'),('扣肉','酥肉','丸子','蒸碗'))[k][j]
        text(label,u,2.39,.674,1.19,.48)
    box(-1.49,1.67,.78,8.61,.134,.56,WOOD)
    box(-1.49,1.59,.87,8.55,.05,.31,GOLD,'Light')
    for j in range(17):
        box(-5.46+j*.498,1.061,.73,.39,.97,.21,trim if j%3 else color)
    # Customer-facing counter, far enough back to clear both pedestrian lanes.
    box(-1.48,.504,3.98,8.77,1.,1.06,color)
    for i in range(31):box(-5.65+i*.278,.514,4.543,.208,.85,.085,dark if i%3 else color)
    box(-1.48,1.02,3.98,8.88,.128,1.18,CREAM)
    box(-1.48,.887,4.591,8.74,.047,.062,trim,'Rim')
    box(-1.48,.15,4.595,8.74,.078,.08,trim)
    for u in (-4.65,-.36,1.76):
        box(u,3.093,3.32,.043,.91,.043,INK)
        box(u,2.666,3.32,.44,.182,.446,trim)
        box(u,2.541,3.32,.38,.07,.38,'fff5cf','Light')


def steam(x,y,z):
    for i in range(15):
        side=(i%3-1)*.128
        box(x+side,y,z+(i%4-1.5)*.074,.095+i%4*.023,.101+i%3*.031,.097,
            IVORY,'Steam',window_grid=(i/15,.626+(i%5)*.031))


def service(k):
    color,_,trim=TRIMS[k]
    cook(-.79,2.96,('Walker','Shopper','Senior')[k],color)
    # Register and customer display.
    box(-.08,1.125,3.98,.48,.08,.33,INK)
    box(-.08,1.325,3.98,.44,.34,.12,INK)
    box(-.08,1.34,4.048,.36,.22,.032,'6ebdba','Rim')
    for j in range(3):box(-.19+.109*j,1.31,4.07,.065,.06,.03,IVORY)
    if k==0:
        steam(-4.41,2.228,3.87)
        with place(-4.41,1.084,3.87):
            for y,r,h,c in ((.12,.77,.24,'63342a'),(.461,.7,.442,'b04424'),(.72,.742,.08,'442d2d'),
                            (.853,.63,.186,'c25d2e'),(.985,.69,.078,'393239'),(1.065,.56,.082,'e8a85b')):
                disc(0,y,0,r,h,c)
            disc(0,1.115,0,.46,.037,'492b29')
            disc(0,1.14,0,.35,.031,'f87222','Light')
            box(0,.425,.698,.82,.42,.12,'322932')
            for j in range(-2,3):
                h=.19+.095*(j%2)
                box(j*.119,.28+h*.5,.772,.11,h,.06,'ff8725' if j%2 else 'ffd036','Light')
            for j in range(-3,4):box(j*.113,.42,.814,.035,.391,.047,'43303a')
        for u in (-2.53,1.51):
            for j in range(2):
                y=1.115+j*.348
                box(u,y,4,1.87,.063,.88,'6b412d')
                for i in range(-2,3):
                    for z in (3.81,4.19):bread(u+i*.343,y+.034,z,.153)
                for s in (-1,1):box(u+s*.908,y+.168,3.64,.052,.31,.052,WOOD)
        for i in range(3):
            u=-1.51+i*.19
            box(u,1.297,4,.177,.421,.135,'e7ba7c')
            box(u,1.52,4,.13,.043,.13,'f6cca2')
            box(u,1.302,4.072,.093,.112,.02,color)
    elif k==1:
        for u,c in [(-4.66,'8ecccf'),(-2.58,'ff8774'),(1.51,'65b4be')]:
            box(u,1.279,3.985,1.87,.39,1.015,c)
            box(u,1.285,4.5,1.65,.243,.047,IVORY)
            for j in range(5):
                ice_pop(u+(j-2)*.326,1.398,3.94,('fc5a48','79bc7b','ffb43a','8a4839','ffaab2')[j],1.18)
            for s in (-1,1):
                box(u+s*.89,1.724,4,.075,.51,.98,IVORY)
                box(u,1.977,3.97+s*.463,1.87,.068,.09,trim)
            box(u,1.708,4.45,1.711,.452,.023,'b2e5f3','Balustrade')
            box(u,1.967,3.96,1.72,.03,.81,'b2e5f3','Balustrade')
            for i in range(7):box(u+(i-3)*.12,.55,4.618,.073,.29,.066,'92d7cb')
    else:
        steam(-5.01,2.123,3.99)
        steam(-3.31,1.894,3.99)
        for i,n in enumerate((4,2,3)):
            with place(-5.01+i*.85,1.085,3.99):
                for j in range(n):
                    disc(0,.101+j*.22,0,.389,.202,'d99a47')
                    disc(0,.211+j*.22,0,.398,.018,'86421c')
                disc(0,n*.22+.039,0,.361,.078,'f3bf67')
                box(0,n*.22+.11,0,.19,.069,.082,'89512e')
        for r in range(2):
            for j in range(4):bowl(.447+j*.656,1.086,3.711+.54*r,.245,('cf4e24','ad5d21','f99d21','eecc7a')[(r+j)%4])
        for j in range(5):
            disc(-2.18,1.143+j*.113,4,.258+j*.008,.112,IVORY)
            disc(-2.18,1.19+j*.113,4,.269+j*.008,.028,'416ba1')


def seating(x,z,color):
    with place(x,0,z):
        box(0,.392,0,.17,.78,.17,INK)
        box(0,.119,0,.55,.14,.56,INK)
        box(0,.826,0,1.21,.113,.88,'d8a06e')
        for s in (-1,1):
            box(s*.996,.29,0,.437,.49,.53,WOOD)
            box(s*.996,.553,0,.561,.106,.64,color)
            box(s*1.248,.851,0,.075,.54,.62,color)
            box(s*.261,.979,.06,.127,.194,.129,IVORY)
        box(0,.979,-.24,.38,.19,.138,INK)
        box(0,1.1,-.24,.24,.082,.047,IVORY)


def lunch_room(k):
    color,dark,trim=TRIMS[k]
    box(0,.022,0,12.066,.023,7.77,'caa06c' if k!=1 else 'd4e3d8')
    for j in range(15):
        box(0,.035,-3.545+j*.498,11.99,.004,.018,'896846' if k!=1 else '8ca7ac')
    box(0,1.802,-3.59,11.72,3.526,.079,dark)
    for j in range(28):box((j-13.5)*.416,.674,-3.515,.39,1.25,.052,color)
    for u in (-3.47,1.11):
        seating(u,-1.588,color)
        box(u,2.19,-3.47,3.04,1.97,.14,trim)
        box(u,2.19,-3.374,2.89,1.82,.09,color)
        pictogram(k,u,2.19,-3.276,1.83)
        box(u,3.27,-1.63,.06,.6,.06,dark)
        box(u,2.943,-1.63,.81,.15,.65,trim)
        box(u,2.84,-1.63,.71,.081,.56,'ffe7b1','Light')
    box(4.35,1.93,-3.42,2.36,2.3,.23,color)
    for i,ch in enumerate(('趁热吃','老味道','坐会儿')[k]):
        text(ch,4.34,2.62-i*.674,-3.289,.53,.51,px=19)
    with place(4.36,0,3.804,180):
        text('出 口',0,3.034,0,1.36,.31,IVORY)
    # A continuous chair rail and local menu break up the inside wall.
    with place(-1.53,0,.288,180):
        box(0,1.069,0,8.68,.107,.076,trim)
        for j in range(4):
            x=(j-1.5)*2.09
            box(x,2.16,.071,1.79,1.39,.095,trim)
            box(x,2.16,.139,1.69,1.29,.071,color)
            label=(('现烤','芝麻','椒盐','红糖'),('牛奶','红豆','香芋','山楂'),('扣肉','酥肉','丸子','蒸碗'))[k][j]
            text(label,x,2.26,.201,1.13,.51)
            for i in range(2):box(x,1.915-.131*i,.206,.971-i*.33,.038,.042,trim)


def shop(x,side,k,far,hit,lantern):
    """Keep furniture and pedestrian blockers in the same rotated shop frame."""
    angle=180 if side>0 else 0
    with place(x,0,7.5*side,angle,'Bazaar%02d'%(x//108)):
        if far:
            box(0,3.84,0,12.4,7.68,7.8,TRIMS[k][0])
            box(0,7.78,0,12.94,.28,8.57,INK)
            box(0,4.17,4.23,12.67,.23,.3,GOLD,'Rim')
        else:
            shell(k,lantern)
            with place(name='CloseShop%d'%k):
                service(k)
                lunch_room(k)
    def stop(u,v,w,d,h,y=0):
        hit(x-side*u,side*(7.5-v),w,d,h,y)
    stop(0,0,12.4,7.8,4.25,3.54)
    stop(0,-3.76,12.4,.38,3.56)
    for s in (-1,1):
        stop(6.12*s,0,.58,7.88,3.56)
        stop(5.89*s,4.06,.35,.54,3.56)
    stop(-1.45,.43,9.18,.19,3.62)
    stop(2.98,2.39,.24,4.34,3.42)
    stop(-1.48,3.98,8.88,1.24,2.15)
    # The service well is staff-only; prevent jumping over the open counter.
    stop(-1.47,1.93,8.85,2.95,2.2)
    stop(4.36,4.05,2.52,.81,.55,2.755)
    for u in (-3.47,1.11):stop(u,-1.588,2.59,.94,1.06)
