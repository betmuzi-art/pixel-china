"""Validate authoring data and imported assets without a GPU."""
import json
import math
import struct
import unittest
from pathlib import Path

ROOT=Path(__file__).resolve().parents[1]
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

    def test_mesh_files(self):
        district=read('assets/district.json')
        paths=[s['model'].replace('res://','') for s in self.sites]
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
