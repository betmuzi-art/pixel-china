"""One self-contained junction plus streamed city blocks and reusable props."""
from mesh import *
import street, life, layout
from random import Random

def sprout(style):
    # The same leaf geometry can have quite different silhouettes via scale, yaw
    # and a small number of asymmetrical tips and dark lower clusters.
    r=Random(118+style)
    palette=[['214c3c','2f693f','468948','72ad4d','96bd51'],
             ['334d2d','496e28','709631','96b437','b6ce57'],
             ['214d49','296249','367c4d','55934b','79af42']][style]
    with place(name='Canopy%d'%style):
        cells={}
        for level in range(5):
            radius=[1.46,2.04,2.32,1.85,1.15][level]
            for i in range(-3,4):
                for j in range(-3,4):
                    shift=.3 if level>2 else 0
                    if math.hypot(i*.74-shift,j*.74+style*.09)>radius+r.uniform(-.38,.24): continue
                    cells[i,j,level]=palette[max(0,min(4,level+r.choice([-1,0,0,0,1])))]
        for (i,j,level),c in cells.items():
            box(.74*i,3.55+.74*level,j*.74,.74,.74,.74,c,'Leaf')
        # Keep a coarse crown for trees outside the walking block.
        with place(name='Distant%d'%style):
            for i,w in enumerate((3.1,4.17,2.95,1.56)):
                box(.0 if i<2 else .27,3.75+.95*i,0,w,.95,w*.91,palette[i+1],'Leaf')

def batch(name,make,mapper):
    """Pack several surface types into one mesh, using UV.x as the part tag."""
    assert not groups
    make()
    all_parts=[]
    for (part,role),boxes in groups.items():
        for item in boxes:
            tag=mapper(role,item)
            all_parts.append((*item,float(tag),0.0))
    groups.clear()
    return ((name,'Kit'),all_parts)

def save_blocks():
    # Low silhouettes stay available even while the next detail block is loading.
    cluster={}
    for t in street.TOWERS:
        x,z,w,d,h,s=t
        cluster.setdefault((math.floor((x+35)/86),math.floor((z+15)/86)),[]).append(t)
    manifest=[]
    folder=ASSETS/'blocks'
    folder.mkdir(exist_ok=True)
    for number,items in enumerate(cluster.values()):
        for t in items: street.highrise(*t)
        name='blocks/sector_%02d.glb'%number
        save(name)
        coords=np.array(items)
        manifest.append([round(coords[:,0].mean(),1),round(coords[:,1].mean(),1),name])
    for number,items in enumerate(cluster.values()):
        with place(name='Sector%02d'%number):
            for x,z,w,d,f,s in items:
                h=f*3
                if s==4:
                    for i in range(-2,3):
                        length=[.65,.93,1.,.93,.65][abs(i)+2]
                        box(x+i*w/5,h/2,z,w/5,h,d*length,'597891','Stripe')
                else:
                    box(x,h/2,z,w,h,d,'608099' if s%2 else '658299','Far')
                box(x,h,z,w+.85,1.10,d+.85,'cad1cc','Far')
                box(x,h+1.9,z,w*.87,3.4,d*.78,'72899a','Far')
                box(x-w*.17,h+3.2,z,w*.30,3.8,d*.57,'aebbbf','Far')
                if s==4:box(x+w*.15,h+6,z,.6,11,.6,STEEL,'Far')
    return manifest

def bake_street():
    street.rng.seed(139)
    street.ground()
    street.streetscape()
    street.background()
    street.perimeter_props()
    # Haze and streamed high-rise bodies need collision where the new routes
    # have opened up. Ignore railings, parapets and the large ground backdrop.
    def in_walk_area(x,z,w,d):
        return any(x+w/2>=west and x-w/2<=east and z+d/2>=north and z-d/2<=south
                   for west,north,east,south in layout.city['walk_areas'])
    blockers=[[round(x,3),round(y,3),round(z,3),w,h,d]
              for (part,role),rows in groups.items() if part in ('Skyline','Haze')
              for x,y,z,w,h,d,*_ in rows if min(w,d)>5 and h>5 and y-h/2<.3 and in_walk_area(x,z,w,d)]
    # Extract exact tree anchors from the trunk boxes before converting leaves to instances.
    tree_sites=[[round(x,3),round(z,3),round(w/.53,4),int(i < 20)] for i,(x,y,z,w,h,d,*_) in
                enumerate(row for row in groups['Planes','Solid'] if abs(row[4]/row[3]-4.46/.53)<.001)]
    lamps=[]
    for row in groups['StreetLights','Solid']:
        x,y,z,w,h,d,c,s,*_=row
        if h==9.6: lamps.append([x,z,round(math.degrees(math.atan2(s,c)))])
    del groups['Planes','Leaf']
    for k in list(groups):
        if k[0] in ('Skyline','StreetLights'): del groups[k]
    # Retain low, wind-free planter shrubs, also full-height trunks at every distance.
    for i,(x,z,h,planted) in enumerate(tree_sites):
        if not planted: continue
        with place(x,0,z,0,'Flowerbeds'):
            for j in range(5):
                for k in range(5):
                    if abs(j-2)<2 and abs(k-2)<2: continue
                    box((j-2)*.46,.70,(k-2)*.46,.46,.34+(j+k)%2*.1,.46,['688438','537533','8caa42'][(j+k*i)%3],'Leaf')
                    if (j+k+2*i)%3==0:
                        box((j-2)*.46,.968,(k-2)*.46,.2,.13,.2,['ff9863','ffe59b','ef7156'][i%3])
    # Stop shelter with cantilevered roof, line marker and a timber waiting seat.
    bx,bz=layout.traffic['bus_stop']['position']
    with place(bx,0,bz,180,'BusStop'):
        for s in (-1,1): box(3.45*s,1.52,-.63,.16,3.04,.16,STEEL)
        box(0,3,0,7.8,.22,2.15,'285962')
        box(0,2.87,.93,7.75,.085,.12,'ffe4ab','Light')
        box(0,1.6,-.67,6.88,2.3,.11,'577689','Glass')
        box(0,2.62,.95,7.80,.53,.16,'156960')
        lettering('新百广场  ·  中山路',0,2.64,1.07,4.7,.39,IVORY,'Rim',px=20)
        for j in range(5):box(0,.48,-.42+j*.14,4.22,.11,.12,'af7346')
        for j in (-1,1):box(j*1.72,.235,-.12,.1,.47,.58,STEEL)
    with place(name='SouthAvenue'):
        poles=layout.street['south_lamps']
        for idx in range(poles['count']):
            z=poles['start']+idx*poles['spacing']
            for side in poles['sides']:
                box(side,3.35,z,.18,6.68,.18,STEEL)
                box(side,6.72,z,.85,.24,.50,'62798a')
                box(side,6.57,z,.78,.1,.47,'ffe3a6','Light')
        hedge=layout.street['south_hedges']
        for idx in range(hedge['count']):
            x=hedge['x']
            z=hedge['start']+idx*hedge['spacing']
            for k in range(6):
                box(x,.28,z+k*.72,.66,.56,.695,'847664')
                box(x,.71,z+k*.72,.72,.43,.71,'728d3a','Leaf')
    base=groups.copy()
    groups.clear()
    blocks=save_blocks()
    groups.update(base)
    save('junction.glb')
    (ASSETS/'district.json').write_text(json.dumps(dict(trees=tree_sites,lamps=lamps,sectors=blocks,blockers=blockers),indent=1))
    print(len(tree_sites),'trees',len(lamps),'lamps',len(blocks),'sectors')

def bake_kits():
    life.rng.seed(38)
    kits={}
    def vehicle_tag(role,b):
        if role=='Glass':return 2
        if role in ['Light','Rim']: return 4 if b[2]<-1 else 3
        if b[8:11]==rgb('ebedf0'):return 1
        return 0
    for name,fn in [('Sedan',lambda:life.car(0,0,0,'ebedf0')),
                    ('Taxi',lambda:life.car(0,0,0,'edac26',True)),
                    ('Van',lambda:life.car(0,0,0,'ebedf0',False,True)),
                    ('Bus',lambda:life.bus(0,0,0)),
                    ('Lamp',lambda:street.lightpole(0,0,0))]:
        key,items=batch(name,fn,vehicle_tag)
        kits[key]=items
    for i in range(3):
        sprout(i)
        kits.update(groups)
        groups.clear()
    # +Z is the front. The shader rotates limbs around separate shoulder/hip pivots.
    for name,hat,hair in [('Walker',False,'382c2c'),('Courier',True,'292c31'),('Shopper',False,'482827')]:
        life.person(0,0,0,'ebedf0',hat=hat)
        items=[]
        for row in groups['Pedestrians','Solid']:
            x,y,z,w,h,d,c,s,*col=row
            tag=0
            if y<.62 and abs(x)<.24:
                z=.032 if y<.15 else 0
                tag=6
            elif .24<abs(x)<.40 and y<1.25:
                z=0
                tag=7 if y>1.0 else 8
            elif tuple(col)==rgb('ebedf0'):tag=1
            if name=='Shopper' and y>1.60 and d>.4:col=rgb(hair)
            items.append((x,y,z,w,h,d,c,s,*col,tag,0))
        groups.clear()
        if name=='Shopper':
            box(0,1.54,-.24,.53,.46,.13,hair)
            box(.37,.55,0,.25,.31,.31,'ecb163')
        elif name=='Courier':
            box(0,1.02,-.30,.52,.51,.28,'e59a2b')
            box(0,1.14,-.45,.48,.068,.05,IVORY)
        for rows in groups.values():items.extend([(*row,0,0) for row in rows])
        groups.clear()
        kits[name,'Kit']=items
    bx,_,bz,*_=layout.street['bikes'][0]
    for i in range(10):life.bike(bx-3.4+i*.75,bz,15,'f4b734' if i%3 else '3bb9b7')
    bx,_,bz,*_=layout.street['bikes'][1]
    for i in range(6):life.bike(bx,bz+1.82-i*.72,112,'4dc1cd')
    groups.update(kits)
    save('street_life.glb')
