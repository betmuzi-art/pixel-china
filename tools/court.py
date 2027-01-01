"""MixC's outdoor B1 court. +Z faces the intersection, +X is viewer-right."""
from math import ceil, sin, cos, pi
from mesh import box, span, lettering, place, IVORY, STEEL, INK, HEAVY

BRASS = 'bb8954'
LIGHT = 'ffda91'
STONE = 'dad0bb'
DARK = '383038'


def rail(a, b, z, height=1.16):
    if b <= a: return
    n=ceil((b-a)/1.9)
    span(a,-.03,z-.16,b,.18,z+.16,'65564c')
    span(a,.17,z-.046,b,height-.065,z+.046,'86c9df','Balustrade')
    span(a,height-.065,z-.065,b,height,z+.065,'453835')
    span(a,height-.025,z-.069,b,height+.01,z+.069,'dfbc81')
    span(a,.135,z+.161,b,.169,z+.174,LIGHT,'Light')
    span(a,.135,z-.174,b,.169,z-.161,LIGHT,'Light')
    for i in range(n+1):
        u=a+i*(b-a)/n
        box(u,height*.5,z,.07,height,.116,'96836c')
        box(u,.27,z,.104,.17,.144,'e2c48d')
        if i%2==0: box(u,.97,z,.087,.09,.134,'ffe5ae','Rim')


def window(x,y,w,title,panel):
    with place(x,y,0):
        box(0,.22,.25,w,.42,.37,'786047')
        if '花' in title:
            for j in range(3):
                u=(j-1)*.29
                rise=1+.32*((panel+j)%3)
                box(u,.55,.26,.22,.28,.24,'a26246')
                box(u,rise*.5+.28,.26,.068,rise-.56,.076,'658843')
                box(u,rise,.25,.28,.3,.25,'567946','Leaf')
                box(u,rise+.18,.38,.19,.22,.19,['ff9b8a','ffca6e','fadcc4'][j])
        elif '书' in title or '礼' in title or '物' in title:
            for j in range(4):
                box(0,.43+j*.52,.23,w,.06,.23,'a07445')
                for i in range(5):
                    h=.255+((i+panel*2+j*3)%4)*.051
                    box((i-2)*w/5,.47+h*.5+j*.52,.25,w/5-.012,h,.17,
                        [STONE,'97413a','d2a04d','388c87','365677'][(i+j+panel)%5])
        elif '咖' in title or '茶' in title or '烘' in title or '馆' in title:
            box(0,.72,.29,w,.65,.42,'835539')
            box(0,1.08,.31,w+.06,.09,.56,STONE)
            for i in range(3):
                box((i-1)*.28,1.25,.32,.19,.24,.17,'ccaa6a' if i==1 else 'f0e4d3')
            box(0,3.23,.41,.034,1.21,.035,INK)
            box(0,2.66,.41,.39,.25,.42,'bb854a')
            box(0,2.49,.41,.32,.10,.38,LIGHT,'Light')
        else:
            box(0,1.66,.16,w-.11,2.36,.075,'304757')
            box(0,1.66,.23,w-.21,2.22,.075,'437c81' if panel%2 else 'a14e37','Poster')
            box(0,1.88,.29,w*.44,w*.44,.064,'ffcb78','Poster')


def arcade(width, drop, names, entry=False):
    # Pillars, recessed glass bays, lintels and an illuminated soffit.
    length=2*width
    count=len(names)
    span(-width,-drop,-.38,width,-.27,.01,'544942')
    span(-width,-.48,-.025,width,-.025,1.18,STONE)
    span(-width,-.47,1.18,width,-.38,1.21,BRASS)
    span(-width,-.51,.81,width,-.48,1.09,LIGHT,'Light')
    for i in range(count):
        w=length/count
        x=-width+(i+.5)*w
        with place(x,0,0):
            trim=['355756','603a32','31415b','625744','624045'][i%5]
            box(0,-drop*.5-.48,.065,w-.12,drop-.97,.1,'5b8392','Shop')
            for k in range(6):
                u=w*((k+.5)/6-.5)
                if k in (0,1,4,5):
                    window(u,-drop,w/6-.22,names[i],k)
                else:
                    box(u,-drop+1.57,.218,w/6-.11,3.10,.122,'526877','Glass')
                    box(u,-drop+2.97,.31,w/6-.06,.11,.2,BRASS)
                    box(u+(.35 if k==2 else -.35),-drop+1.41,.331,.055,.71,.09,LIGHT,'Rim')
                box(u-w/12,-drop*.5-.6,.185,.083,drop-1.22,.14,DARK)
            box(0,-1.03,.23,w-.14,.91,.52,trim)
            lettering(names[i],0,-1,.51,min(w*.69,4),.54,IVORY,'Light',px=20)
            box(0,-1.51,.37,w-.24,.055,.25,LIGHT,'Rim')
            box(0,-drop+.08,.21,w-.13,.16,.41,'904933' if entry else '726660')
        u=-width+i*w
        box(u,-drop*.5,.76,.6,drop-.1,.7,'cfbda4')
        box(u,-drop*.5,1.125,.095,drop-.24,.04,LIGHT,'Rim')
        for y,h in [(-drop+.26,.52),(-.65,.26)]:
            box(u,y,.76,.67,h,.77,BRASS)


def escalators(c):
    run,drop,n=c['run'],c['drop'],c['steps']
    w=c['lane_width']
    dz,dy=run/n,drop/n
    top=c['size'][1]/2
    base=top-run
    for i,x in enumerate(c['lane_x']):
        sign=1 if i else -1
        for j in range(n):
            # A one-pitch shader displacement loops without resetting the whole flight.
            z=base+(j+.5)*dz
            y=-drop+(j+.5)*dy
            travel=(sign*dz,sign*dy)
            box(x,y-.137,z,w-.28,.274,dz-.004,'55606a','Tread',window_grid=travel)
            box(x,y+.008,z-dz*.44,w-.29,.016,.039,'ffce55','Tread',window_grid=travel)
            for k in range(1,8):
                box(x+(k-4)*.235,y+.007,z,.036,.014,dz*.81,'2d3848','Tread',window_grid=travel)
        for upper in (False,True):
            z=top+.77 if upper else base-.77
            y=.022 if upper else -drop+.02
            box(x,y,z,w-.25,.04,1.52,STEEL)
            for k in range(-4,5):box(x+k*.21,y+.024,z,.08,.012,1.44,'87949a')
            # Direction arrows on the comb plates.
            for k in range(5):
                for side in (-1,1):
                    box(x+k*.095*side,y+.046,z+sign*(.23-.107*k),.094,.025,.11,'65efaf','Light')
    for x in [c['lane_x'][0]-w/2,c['lane_x'][0]+w/2,c['lane_x'][1]+w/2]:
        for j in range(n):
            z=base+(j+.5)*dz
            y=-drop+(j+.5)*dy
            box(x,y-.13,z,.245,.67,dz,'6f797c')
            box(x,y+.53,z,.099,.68,dz,'a1d6ed','Balustrade')
            for dy2,mat in [(.20,'Rim'),(.84,'Solid')]:
                box(x,y+dy2,z,.16,.095,dz,LIGHT if mat=='Rim' else 'adbac4',mat)
            for k in range(4):
                box(x,y+.953+(k-1.5)*dy/4,z+(k-1.5)*dz/4,.19,.127,dz/4,INK)
        for z,y in [(base-.53,-drop),(top+.53,0.)]:
            box(x,y+.46,z,.235,.92,1.06,'758890')
            box(x,y+.96,z,.24,.095,1.06,INK)
            box(x,y+.68,z,.247,.06,1.062,'73f1bb','Light')


def build(c):
    x,z=c['center']
    w,d=[s*.5 for s in c['size']]
    drop=c['drop']
    apron=w+d+.5
    with place(x,0,z,0,'CourtDeck'):
        # Four slabs cover the corners of the world-axis aligned ground cut.
        for side in (-1,1):
            box(0,-.145,side*(apron+d)*.5,2*apron,.296,apron-d,'beb8ae','Road')
            box(side*(w+apron)*.5,-.145,0,apron-w,.296,2*d,'b7b1a8','Road')
            for i in (1.1,1.44,4.6):
                box(0,.008,side*(d+i),2*(w+i),.01,.15,'928877','Road')
                box(side*(w+i),.008,0,.15,.01,2*(d+i)-.15,'928877','Road')
        # Geometric pattern in warm limestone on the lower level.
        box(0,-drop-.125,0,2*w,.25,2*d,'a9a29a')
        for i in range(-int(w),int(w)):
            for j in range(-int(d),int(d)):
                color=['cfc4ae','d9cdb7','ded1bc','e9dcc4'][(i*37+j*53)%4]
                if w-abs(i+.5) in (2.5,3.5) or d-abs(j+.5) in (2.5,3.5):color='9e8e82'
                box(i+.5,-drop-.02,j+.5,.978,.058,.978,color)
        for u,y,v in c['benches']:
            with place(u,y,v,0,'CourtGarden'):
                box(0,.29,-.24,3.66,.58,.92,'936549')
                box(0,.57,-.24,3.77,.12,1.03,'e1cca2')
                box(0,.245,.48,3.50,.37,.39,'4c403a')
                for k in range(4):
                    box(0,.46,.32+k*.11,3.68,.085,.103,'bf8254')
                for j in range(12):
                    h=.29+(j*7%5)*.066
                    box((j-5.5)*.292,.63+h/2,-.24,.288,h,.74,
                        ['5b8b42','477a4b','84a549'][j%3],'Leaf')
                    if j%3!=0:box((j-5.5)*.292,.68+h,-.08,.155,.124,.144,
                        ['ff8c54','eecca7'][j%2])
                box(0,.32,.751,3.6,.062,.056,LIGHT,'Rim')
        # Garden lights and a fine line of amber dots guide the way around the opening.
        for u,v in c['lamps']:
            with place(u,0,v,0,'CourtLights'):
                box(0,.19,0,.55,.38,.55,'494448')
                box(0,2.32,0,.189,4.54,.19,'554642')
                box(0,4.42,0,.66,.15,.65,BRASS)
                box(0,4.78,0,.45,.62,.46,'ffdf9a','Light')
                box(0,5.18,0,.78,.14,.78,DARK)
                for a in (-1,1):
                    for b in (-1,1):box(a*.23,4.8,b*.23,.061,.72,.061,'775d43')
        for side in (-1,1):
            for k in range(-6,7):
                box(side*(w+1.7),.019,k*1.94,.105,.023,.46,'fbd595','Light')
            for k in range(-9,10):
                if side==1 and 5<=k<=8:continue
                box(k*1.96,.019,side*(d+1.7),.46,.023,.105,'fbd595','Light')
        for u,y,v in c['markers']:
            with place(u,y,v,0 if y==0 else 180,'CourtSigns'):
                box(0,1.17,0,1.32,2.34,.23,INK)
                box(0,.09,0,1.47,.18,.42,BRASS)
                lettering('B1' if y==0 else '1F',0,1.88,.17,.94,.48,'c6e8ea','Rim',font=HEAVY,px=21)
                lettering('下行' if y==0 else '上行',0,1.34,.17,.88,.36,LIGHT,'Rim',px=24)
                for i in range(5):
                    for sign in (-1,1):
                        box(sign*.077*i,.69+i*.077*(1 if y==0 else -1),.162,.08,.082,.06,'73febc','Light')
        with place(name='CourtRail'):
            rail(-w,w,-d)
            rail(-w,c['lane_x'][0]-c['lane_width']/2,d)
            rail(c['lane_x'][-1]+c['lane_width']/2,w,d)
            for side in (-1,1):
                with place(w*side,0,0,90*side):rail(-d,d,0)
        with place(name='CourtArcade'):
            with place(0,0,-d):
                arcade(w,drop,['燕 赵 书 局','香 山 茶 屋','万 象 城   B1','向 阳 咖 啡','风 物 集'],True)
            for side in (-1,1):
                with place(side*w,0,0,-90*side):
                    arcade(d,drop,['云 栖 花 房','光 影 馆','石 门 小 馆'])
            # North retaining wall is interrupted at the two escalator heads.
            with place(0,0,d,180):
                left=-c['lane_x'][0]+c['lane_width']/2
                with place((w+left)/2,0,0):
                    arcade((w-left)/2,drop,['地 铁   1   3','城 市 礼 物','拾 光 烘 焙','手 作 坊'])
                r=c['lane_x'][-1]+c['lane_width']/2
                span(-w,-drop,-.26,-r,0,.12,'b4a082')
                span(-r,-drop,-.23,left,-.035,.065,'455361')
        with place(name='CourtEscalators'):escalators(c)
        # A low plinth and three bronze arches mark the lower meeting point.
        with place(-5,-drop,0,0,'CourtLantern'):
            for i in range(15):
                length=2*round((3.8**2-((i-7)*.5)**2)**.5*2)*.5
                box((i-7)*.5,.18,0,.5,.36,length,'845843')
                box((i-7)*.5,.405,0,.5,.09,length+.12,'d3a975')
            for k in range(3):
                with place(0,0,0,k*60):
                    for i in range(44):
                        theta=2*pi*i/44
                        r=2.15-.3*k
                        box(r*cos(theta),2.74+r*sin(theta),0,.32,.32,.18,BRASS)
                        box(r*cos(theta),2.74+r*sin(theta),.106,.19,.19,.04,LIGHT,'Light')
            box(0,.72,0,1.17,.54,1.15,BRASS)
            box(0,.997,0,1.07,.035,1.07,LIGHT,'Rim')
            box(0,1.38,0,.23,.77,.25,'ad835f')
            for k in range(7):
                box(0,1.74+.32*k,0,.29+.13*(3-abs(3-k)),.323,.68,'ffa947','Light')
