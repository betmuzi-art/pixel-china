"""Validate authoring data and imported assets without a GPU."""
import json
import math
import struct
import sys
import unittest
from pathlib import Path

ROOT=Path(__file__).resolve().parents[1]
sys.path.insert(0,str(ROOT/'tools'))
from check_building_scale import Model, check_city

def read(name):
    return json.loads((ROOT/name).read_text())

class CityChecks(unittest.TestCase):
    def setUp(self):
        self.city=read('data/city.json')
        self.transport=read('data/transport.json')
        self.sites=[read('data/landmarks/'+key+'.json') for key in self.city['landmarks']]

    def test_registration(self):
        self.assertEqual(self.city['schema'],1)
        self.assertEqual([s['id'] for s in self.sites],self.city['landmarks'])
        self.assertEqual(len(set(self.city['landmarks'])),len(self.sites))
        self.assertLessEqual(self.city['default_view'],sum(len(s['views']) for s in self.sites)+1)
        self.assertGreater(self.city['default_view'],0)
        for site in self.sites:
            self.assertTrue(site['views'])
            self.assertGreater(site['radius'],0)
            for shot in site['views']:
                self.assertTrue(1<shot['fov']<130)
                self.assertGreater(math.dist(shot['eye'],shot['target']),.1)
            for box in site['boxes']:
                self.assertEqual(len(box),6)
                self.assertGreater(min(box[3:]),0)
            for light in site['lights']:
                self.assertEqual(len(light),6)
                self.assertGreater(min(light[4:]),0)
            for key in ['entry','spawn','look','origin']:
                self.assertEqual(len(site[key]),3)
                self.assertTrue(all(math.isfinite(n) for n in site[key]))
            self.assertRegex(site['id'],r'^[a-z0-9_]+$')

    def test_approaches(self):
        junction=self.transport
        seen=set()
        for lane in junction['approaches']:
            key=(lane['axis'],lane['direction'])
            self.assertNotIn(key,seen)
            seen.add(key)
            self.assertEqual(len(lane['speeds']),len(lane['centers']))
            self.assertLess(max(lane['centers'])+1.30,junction['road_half_width'])
            self.assertGreater(min(lane['speeds']),0)
        self.assertEqual(seen,{(0,1),(0,-1),(1,1),(1,-1)})
        self.assertGreater(junction['stop_distance'],junction['road_half_width'])
        self.assertEqual(len(junction['crossings']),4)
        for x,z,x2,z2,n,axis in junction['crossings']:
            self.assertGreater(n,0)
            self.assertEqual((x,z)[1-axis],(x2,z2)[1-axis])

    def test_route_and_transform(self):
        entrances=[]
        for site in self.sites:
            angle=math.radians(site.get('yaw',0))
            for key in ['spawn','entry']:
                u,_,v=site[key]
                x=site['origin'][0]+math.cos(angle)*u+math.sin(angle)*v
                z=site['origin'][2]-math.sin(angle)*u+math.cos(angle)*v
                x0,z0,x1,z1=self.city['walk_bounds']
                self.assertTrue(x0<x<x1 and z0<z<z1, (site['id'],key,x,z))
                if key=='entry':entrances.append((x,z))
        for endpoint in (self.city['walk_link'][0],self.city['walk_link'][-1]):
            self.assertLess(min(math.dist(endpoint,e) for e in entrances),.1)

    def test_all_building_scales(self):
        check_city()

    def test_court_and_upper_route(self):
        site=next(s for s in self.sites if s['id']=='mixc')
        c=site['court']
        profile=site['profile']
        stations=[r[0] for r in profile['front_samples']]
        self.assertEqual(stations, sorted(set(stations)))
        self.assertLessEqual(stations[0],profile['start'])
        self.assertGreaterEqual(stations[-1],profile['end'])
        self.assertAlmostEqual(c['lane_x'][1]-c['lane_x'][0],c['lane_width'])
        self.assertLess(c['drop']/c['run'],1)
        self.assertLess(c['run']+2,c['size'][1])
        self.assertTrue(all(abs(x)+c['lane_width']/2 < c['size'][0]/2 for x in c['lane_x']))
        model=Model(ROOT/site['model'].removeprefix('res://'))
        grid=model.vertices('CourtEscalators__Tread','TEXCOORD_0')
        self.assertEqual({round(u*c['steps'],4) for u,v in grid},{-c['run'],c['run']})
        self.assertTrue(all(abs(v/u-c['drop']/c['run'])<1e-5 for u,v in grid))
        for name in ['CourtRail__Balustrade','CourtDeck__Road','MixCorner__Glass','MixTowers__Ribbon']:
            self.assertIn(name,model.meshes)
        ox,_,oz=site['origin']
        angle=math.radians(site['yaw'])
        ca,sa=math.cos(angle),math.sin(angle)
        def inside(x,z,margin):
            u=abs(x-c['center'][0])-c['size'][0]/2
            v=abs(z-c['center'][1])-c['size'][1]/2
            return max(u,v)<margin
        for a,b in zip(self.city['walk_link'],self.city['walk_link'][1:]):
            n=math.ceil(math.dist(a,b)*3)
            for k in range(n+1):
                x=a[0]+(b[0]-a[0])*k/n-ox
                z=a[1]+(b[1]-a[1])*k/n-oz
                self.assertFalse(inside(x*ca-z*sa,x*sa+z*ca,.6),'Route enters court')
        for u,v,a,b,n,y in site['paths']:
            self.assertIn(y,(0,-c['drop']))
            for i in range(41):
                x,z=u+(a-u)*i/40,v+(b-v)*i/40
                self.assertEqual(inside(x,z,-1 if y<0 else .6),y<0)

    def test_landmark_dimensions(self):
        # Check the shipped geometry as well as the design data. A stale GLB
        # can still load successfully while its collision and skyline disagree.
        sites={s['id']:s for s in self.sites}
        north=sites['xinbai']
        model=Model(ROOT/north['model'].removeprefix('res://'))
        depth=north['quarter_circle']['back']
        self.assertEqual(depth,120)
        self.assertAlmostEqual(min(z for x,y,z in model.vertices('Curtain__Glass')),-depth)
        south=sites['mixc']
        model=Model(ROOT/south['model'].removeprefix('res://'))
        towers=south['towers']
        self.assertEqual(len(towers),4)
        frontage=read(south['frontage'].removeprefix('res://'))
        self.assertGreater(len(frontage),20)
        for x,y,z,w,h,d,yaw in frontage:
            self.assertTrue(min(w,h,d)>0 and math.isfinite(yaw))
            self.assertAlmostEqual(y-h/2,0,places=3)
        skin=model.vertices('MixTowers__Windows')
        grid=model.vertices('MixTowers__Windows','TEXCOORD_0')
        self.assertEqual(len(grid),len(skin))
        crown=model.vertices('MixTowers__Solid')
        for tower in towers:
            cx,cz=tower['center']
            # Each upper mechanical enclosure is centred on its own tower.
            radius=min(tower['size'])/2
            roof=max(y for x,y,z in crown if math.hypot(x-cx,z-cz)<radius)
            self.assertAlmostEqual(roof,tower['height'],places=3)
            self.assertTrue(130<=roof<=140)
            floors={v for (_,y,_),(_,v) in zip(skin,grid) if abs(y-(roof-4))<.001}
            self.assertIn(tower['floors'],floors)

    def test_lod_silhouettes(self):
        for site in self.sites:
            if 'lod_model' not in site:
                continue
            detailed, distant = (Model(ROOT / site[field].removeprefix('res://'))
                                 for field in ('model', 'lod_model'))
            def stats(model):
                data = model.data
                parts = [p for mesh in model.meshes.values() for p in mesh]
                count = sum(data['accessors'][p['indices']]['count'] for p in parts) // 3
                points = [data['accessors'][p['attributes']['POSITION']] for p in parts]
                return count, [min(p['min'][axis] for p in points) for axis in range(3)], [
                    max(p['max'][axis] for p in points) for axis in range(3)]
            near_count, lo, hi = stats(detailed)
            far_count, base, top = stats(distant)
            self.assertLess(far_count, near_count * .15, site['id'])
            self.assertAlmostEqual(hi[1], top[1], delta=.05)
            x0, z0, x1, z1 = site['local_bounds']
            self.assertTrue(x0 <= lo[0] and z0 <= lo[2] and x1 >= hi[0] and z1 >= hi[2])
            for axis in (0, 2):
                self.assertGreater(top[axis] - base[axis], (hi[axis] - lo[axis]) * .75)
            for tower in site.get('towers', []):
                x, z = tower['center']
                roofs = [y for u, y, v in distant.vertices('MixTowers__Solid')
                         if abs(u-x) < tower['size'][0]/2 and abs(v-z) < tower['size'][1]/2]
                self.assertAlmostEqual(max(roofs), tower['height'], delta=.05)

    def test_mixc_tower_plan(self):
        site=next(row for row in self.sites if row['id']=='mixc')
        towers={t['id']:t for t in site['towers']}
        self.assertEqual(set(towers),set('ABCD'))
        self.assertTrue(site['scale_reference']['tower_layout_source'])
        xz={}
        for key,t in towers.items():
            cx,cz=t['center']
            yaw=math.radians(site['yaw'])
            xz[key]=(cx*math.cos(yaw)+cz*math.sin(yaw),-cx*math.sin(yaw)+cz*math.cos(yaw))
            # The long sides of both residential slabs run north to south.
            self.assertEqual(t['use'],'apartment' if key in 'CD' else 'office')
            self.assertAlmostEqual((site['yaw']+t['yaw'])%180,90 if key in 'CD' else 0)
            if key in 'CD':self.assertGreater(t['size'][0],1.6*t['size'][1])
        self.assertLess(xz['B'][0],xz['C'][0])
        self.assertLess(xz['C'][0],xz['D'][0])
        self.assertLess(xz['D'][1],xz['C'][1])
        self.assertLess(xz['C'][1],min(xz['A'][1],xz['B'][1]))
        self.assertGreater(xz['A'][0]-xz['B'][0],70)
        self.assertLess(abs(xz['A'][1]-xz['B'][1]),20)
        for field in ('model','lod_model'):
            model=Model(ROOT/site[field].removeprefix('res://'))
            skin=model.vertices('MixTowers__Windows')
            grid=model.vertices('MixTowers__Windows','TEXCOORD_0')
            self.assertTrue({'MixCorner__Glass','MixEast__Glass','MixSouth__Glass'}<=model.meshes.keys())
            for key,t in towers.items():
                yaw=math.radians(t['yaw'])
                for i in (-.5,.5):
                    for j in (-.5,.5):
                        u,v=i*t['size'][0],j*t['size'][1]
                        corner=(t['center'][0]+u*math.cos(yaw)+v*math.sin(yaw),t['height']-4,
                                t['center'][1]-u*math.sin(yaw)+v*math.cos(yaw))
                        self.assertTrue(any(math.dist(p,corner)<.002 and uv[1]==t['floors']
                                            for p,uv in zip(skin,grid)),(field,key,corner))

    def test_promenade_and_walk_routes(self):
        site=next(s for s in self.sites if s['id']=='wanlimiao')
        plan=read(site['layout'].removeprefix('res://'))
        self.assertEqual(site['street']['length'],1080)
        self.assertEqual(len(set(site['street']['shops'])),32)
        start,end=site['street']['canopy']
        self.assertEqual(end-start,160)
        self.assertEqual(len({v['id'] for v in site['views']}),len(site['views']))
        self.assertEqual(len(plan['plots']),len({tuple(r) for r in plan['plots']}))
        self.assertGreater(len(plan['plots']),60)
        for x,z,u,v,count,height in plan['paths']:
            self.assertGreater(count,0)
            self.assertTrue(x==u or z==v)
            for a,y,b,w,h,d in plan['boxes']:
                if y-h/2>height+1.9:continue
                self.assertTrue(max(x,u)<=a-w/2-.66 or min(x,u)>=a+w/2+.66 or
                                max(z,v)<=b-d/2-.66 or min(z,v)>=b+d/2+.66,
                                ('Pedestrian route hits furniture',(x,z,u,v),(a,b)))
        routes=self.city['walk_routes']
        self.assertEqual(routes['mixc_loop'][0],routes['mixc_loop'][-1])
        self.assertIn(routes['mixc_loop'][0],self.city['walk_link'])
        self.assertIn(routes['minzu'][0],self.city['walk_link'])
        self.assertIn(routes['south_gate'][0],routes['minzu'])
        gate=[site['origin'][0],site['origin'][2]]
        self.assertIn(gate,routes['minzu'])
        self.assertEqual(routes['minzu'][-1][0]-gate[0],1080)
        for path in list(routes.values())+[self.city['walk_link']]:
            for a,b in zip(path,path[1:]):
                steps=math.ceil(math.dist(a,b))
                for k in range(steps+1):
                    x,z=[u+(v-u)*k/steps for u,v in zip(a,b)]
                    self.assertTrue(any(l<=x<=r and t<=z<=bottom for l,t,r,bottom in self.city['walk_areas']))

    def test_customer_routes(self):
        for site in self.sites:
            for visit in site.get('customers',[]):
                self.assertIn(visit['style'],self.transport['pedestrian_styles'])
                self.assertGreater(visit['pause'],0)
                a,b=visit['from'],visit['counter']
                self.assertGreater(math.dist(a,b),1.5)
                stops=list(site['boxes'])
                if 'layout' in site:stops+=read(site['layout'].removeprefix('res://'))['boxes']
                if 'frontage' in site:stops+=read(site['frontage'].removeprefix('res://'))
                for x,y,z,w,h,d,*angle in stops:
                    if y-h/2>2:continue
                    theta=math.radians(angle[0] if angle else 0)
                    for i in range(51):
                        dx,dz=[a[j]+(b[j]-a[j])*i/50 for j in (0,2)]
                        dx,dz=dx-x,dz-z
                        u=dx*math.cos(theta)-dz*math.sin(theta)
                        v=dx*math.sin(theta)+dz*math.cos(theta)
                        self.assertGreater(max(abs(u)-w/2,abs(v)-d/2),.35,(visit,x,z))

    def test_street_displays_and_interiors(self):
        sites={s['id']:s for s in self.sites}
        site=sites['wanlimiao']
        plan=read(site['layout'].removeprefix('res://'))
        east=site['street']
        assets=Model(ROOT/'assets/street_life.glb')
        near=Model(ROOT/'assets/wanlimiao.glb')
        far=Model(ROOT/'assets/lod/wanlimiao_far.glb')
        self.assertEqual(east['open_shops'],3)
        for i,centre in enumerate(east['shops'][:east['open_shops']]):
            side=1 if i%2 else -1
            self.assertIn([centre,7.5*side],[room[:2] for room in plan['rooms']])
            self.assertIn('CloseShop%d__Solid'%i,near.meshes)
            if i!=1:self.assertIn('CloseShop%d__Steam'%i,near.meshes)
            # Check the door all the way to the seating aisle, at capsule width.
            for x,y,z,w,h,d in plan['boxes']:
                if y-h/2>2:continue
                if z*side+d/2<0 or z*side-d/2>9:continue
                self.assertGreater(abs(centre-4.36*side-x)-w/2,.35)
        self.assertFalse(any(k.startswith('CloseShop') for k in far.meshes))
        self.assertEqual(len(plan['displays']),len(set(map(tuple,plan['displays']))))
        trays=0
        for name,x,y,z,yaw in plan['displays']:
            role='Leaf' if name.startswith('Canopy') else 'Solid'
            if name.startswith('Badge'):role='Poster'
            self.assertIn(name+'__'+role,assets.meshes)
            self.assertTrue(all(math.isfinite(n) for n in (x,y,z,yaw)))
            if name.startswith('Tray'):trays+=1
        self.assertEqual(trays,2*(len(east['shops'])-east['open_shops']))
        self.assertIn('TreeGrate__Solid',assets.meshes)
        mall=sites['mixc']
        hall=mall['profile']['arcade']
        self.assertGreater(hall['door_height'],1.81)
        self.assertGreater(hall['door_width'],2*.29)
        self.assertLess(hall['door_width'],2*hall['half_width'])
        self.assertLess(hall['ceiling'],mall['profile']['height'])
        model=Model(ROOT/'assets/mixc.glb')
        self.assertIn('MixArcade__Solid',model.meshes)
        self.assertIn('TypeArcade__Light',model.meshes)
        # A reintroduced facade, opaque slab or glazing in the doorway must fail.
        for key in model.meshes:
            if not key.startswith(('MixFacade__','MixEntrance__','MixArcade__')):continue
            points=model.vertices(key)
            for i in range(0,len(points),4):
                xs,ys,zs=zip(*points[i:i+4])
                if max(ys)<.13 or min(ys)>2.1:continue
                if max(zs)<-hall['depth']+1 or min(zs)>4:continue
                self.assertTrue(min(xs)>.93 or max(xs)<-.93,key+' blocks central aisle')

    def test_vehicle_meshes(self):
        model=Model(ROOT/'assets/street_life.glb')
        specs=self.transport['vehicle_models']
        self.assertEqual(set(specs),{'Sedan','Taxi','Van','Bus'})
        wheel=model.vertices('Wheel__Kit')
        self.assertAlmostEqual(max(math.hypot(y,z) for x,y,z in wheel),1.,places=5)
        for kind,spec in specs.items():
            with self.subTest(vehicle=kind):
                r=spec['wheel_radius']
                self.assertEqual(len(spec['axles']),2)
                self.assertTrue(spec['axles'][0]<0<spec['axles'][1])
                self.assertLess(max(map(abs,spec['axles']))+r,spec['length']/2)
                self.assertLess(spec['track']/2+r*max(x for x,y,z in wheel),spec['width']/2)
                glass=model.vertices(kind+'Glass__VehicleGlass')
                self.assertEqual(len(glass),16)
                near=kind+'__Kit'
                far=kind+'Far__Kit'
                self.assertLess(len(model.vertices(far)),.5*len(model.vertices(near)))
                self.assertAlmostEqual(min(y for x,y,z in model.vertices(far)),-.15,places=4)
                for name in (near,far):
                    points=model.vertices(name)
                    self.assertTrue(all(math.isfinite(v) for p in points for v in p))
                    self.assertLessEqual(max(abs(z) for x,y,z in points),spec['length']/2+.001)
                    tags=model.vertices(name,'TEXCOORD_0')
                    lights=[z for (x,y,z),(part,_) in zip(points,tags) if part==4]
                    self.assertTrue(lights and max(lights)<0, 'Brake light must face the rear')
                    self.assertEqual(any(part==1 for part,_ in tags),kind in ('Sedan','Van'))
                    if name==near:
                        self.assertTrue({3,4,7,9,10}<={part for part,_ in tags})

    def test_people_meshes(self):
        model=Model(ROOT/'assets/street_life.glb')
        styles=self.transport['pedestrian_styles']
        self.assertEqual(len(styles),len(set(styles)))
        self.assertNotIn('Player',styles)
        for style in ['Player',*styles]:
            hero=style=='Player'
            near=style+('__Hero' if hero else '__Person')
            for name in ([near] if hero else [near,style+'Far__Person']):
                with self.subTest(mesh=name):
                    points=model.vertices(name)
                    tags=model.vertices(name,'TEXCOORD_0')
                    self.assertEqual(len(points),len(tags))
                    self.assertAlmostEqual(min(y for x,y,z in points),0.,places=5)
                    self.assertTrue(1.8<max(y for x,y,z in points)<2.)
                    expected=set(range(8))
                    if style in ('Shopper','Courier','Commuter'):expected.add(8)
                    self.assertEqual({joint for joint,dye in tags},expected)
                    self.assertEqual({dye for joint,dye in tags},{0} if hero else {0,1})
                    if name!=near:
                        self.assertLess(len(points),.6*len(model.vertices(near)))

    def test_held_items(self):
        model=Model(ROOT/'assets/street_life.glb')
        for key in ('Phone','MilkTea','UmbrellaOpen','UmbrellaClosed'):
            points=model.vertices(key+'__Solid')
            self.assertTrue(all(math.isfinite(x) for point in points for x in point))
            self.assertLess(min(y for x,y,z in points),.01)
            self.assertGreater(max(y for x,y,z in points),.16)
        hero=model.vertices('Player__Hero')
        tags=model.vertices('Player__Hero','TEXCOORD_0')
        legs={p for p,(joint,_) in zip(hero,tags) if joint in [3,4,5]}
        lower=model.vertices('FirstBody__Hero')
        lower_tags=model.vertices('FirstBody__Hero','TEXCOORD_0')
        self.assertEqual({j for j,_ in lower_tags},{0,3,4,5})
        self.assertEqual({p for p,(j,_) in zip(lower,lower_tags) if j!=0},legs)
        self.assertLess(max(y for x,y,z in lower),1.)

    def test_mesh_files(self):
        district=read('assets/district.json')
        paths=[s['model'].replace('res://','') for s in self.sites]
        paths+=[s['lod_model'].removeprefix('res://') for s in self.sites if 'lod_model' in s]
        paths+=['assets/'+row[2] for row in district['sectors']]
        paths+=['assets/junction.glb','assets/street_life.glb']
        for name in paths:
            data=(ROOT/name).read_bytes()
            magic,version,size,n,kind=struct.unpack_from('<4sIII4s',data)
            self.assertEqual((magic,version,size,kind),(b'glTF',2,len(data),b'JSON'))
            glb=json.loads(data[20:20+n])
            for mesh in glb['meshes']:
                self.assertIn('__',mesh['name'])
                for prim in mesh['primitives']:
                    self.assertEqual(glb['accessors'][prim['indices']]['count']%3,0)
                    self.assertIn('COLOR_0',prim['attributes'])

if __name__=='__main__':
    unittest.main()
