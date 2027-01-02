"""Regression checks for the overlapping coloured faces seen during a camera pan."""
import json
import math
import sys
import unittest
from collections import defaultdict
from pathlib import Path
import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools"))
import street
import xinbai
import mixc
import district
import people
import carry
import vehicles
import wanlimiao
import arcade
import market
import shopfronts
import streetside
from mesh import ROOT, groups


class SurfaceTests(unittest.TestCase):
    def setUp(self):
        groups.clear()

    def check_visible_planes(self, part, materials, min_y):
        """Project co-directed coplanar faces onto their two remaining axes."""
        planes = defaultdict(list)
        for (group, material), blocks in groups.items():
            if (part is not None and group != part) or material not in materials:
                continue
            for x, y, z, w, h, d, co, si, *rgb in blocks:
                self.assertIn((abs(co),abs(si)), ((1,0),(0,1)), "Check assumes axis-aligned blocks")
                if si: w,d=d,w
                if y + h / 2 < min_y:
                    continue
                for axis in range(3):
                    pos, size = [x, y, z], [w, h, d]
                    center, extent = pos.pop(axis), size.pop(axis) / 2
                    u, v = pos
                    a, b = size
                    for side in (-1, 1):
                        key = axis, side, round(center + side * extent, 5)
                        planes[key].append((u-a/2, u+a/2, v-b/2, v+b/2, (material, *rgb)))
        self.assertTrue(planes)
        for key, faces in planes.items():
            faces.sort()
            for i, (_, right, lo, hi, paint) in enumerate(faces):
                for j in range(i + 1, len(faces)):
                    left, _, bottom, top, other = faces[j]
                    if left >= right - 0.00001:
                        break
                    if paint != other and min(hi, top) > max(lo, bottom) + 0.00001:
                        self.fail(f"Overlapping {part} faces on plane {key}: {paint} and {other}")

    def test_vehicle_panels(self):
        # Sloping panes and wheel spokes need a polygon test. Project coplanar
        # quads onto their dominant plane, then check for a separating edge.
        models=json.loads((ROOT/'data/transport.json').read_text())['vehicle_models']
        meshes=vehicles.build(models)
        for (name,role),rows in meshes.items():
            if role!='Kit': continue
            with self.subTest(mesh=name):
                pts,colour,tags=zip(*(rows+meshes.get((name+'Glass','VehicleGlass'),[])))
                p=np.asarray(pts)
                n=np.cross(p[:,1]-p[:,0],p[:,2]-p[:,0])
                self.assertTrue((np.linalg.norm(n,axis=1)>1e-9).all())
                n/=np.linalg.norm(n,axis=1,keepdims=True)
                planes=defaultdict(list)
                for i,key in enumerate(np.round(np.c_[n,(n*p[:,0]).sum(axis=1)],5)):
                    planes[tuple(key)].append(i)
                for plane,ids in planes.items():
                    if len(ids)<2: continue
                    q=np.delete(p[ids],np.abs(plane[:3]).argmax(),axis=2)
                    lo,hi=q.min(axis=1),q.max(axis=1)
                    span=np.minimum(hi[None,:],hi[:,None])-np.maximum(lo[None,:],lo[:,None])
                    for i,j in zip(*np.nonzero(np.tril((span>1e-5).all(axis=2),-1))):
                        a,b=ids[i],ids[j]
                        if (colour[a],tags[a])==(colour[b],tags[b]): continue
                        pair=q[[i,j]]
                        edges=(np.roll(pair,-1,axis=1)-pair).reshape(-1,2)
                        axes=edges[:,::-1]*[-1,1]
                        axes/=np.linalg.norm(axes,axis=1,keepdims=True)
                        proj=pair@axes.T
                        overlap=proj.max(axis=1).min(axis=0)-proj.min(axis=1).max(axis=0)
                        self.assertLessEqual(overlap.min(),1e-5,f'{name} panels {a}, {b} overlap on {plane}')

    def test_people(self):
        for style in people.PALETTE:
            for far in ([False] if style=='Player' else [False, True]):
                with self.subTest(style=style, far=far):
                    groups.clear()
                    people.build(style, far)
                    name = style + ('Far' if far else '')
                    self.check_visible_planes(name, {'Hero','Person'}, 0)
                    # The two upright handles and the bag must move together.
                    if style in ('Shopper','Courier','Commuter'):
                        parts = groups[name,'Person']
                        carried = [b for b in parts if b[0]>.25 and b[1]<.70]
                        self.assertGreaterEqual(len(carried), 3)
                        self.assertTrue(all(b[11]==people.BAG for b in carried))
                        self.assertTrue(all(b[0]-b[3]/2>.22 for b in carried))

    def test_carry(self):
        carry.build()
        for key in ['FirstBody','Phone','MilkTea','UmbrellaOpen','UmbrellaClosed']:
            with self.subTest(mesh=key):
                self.check_visible_planes(key,{'Solid','Hero'},-1.)

    def test_foliage(self):
        street.streetscape()
        self.check_visible_planes("Planes", {"Leaf"}, 0)

    def test_instanced_canopies(self):
        for style in range(3):
            district.sprout(style)
            self.check_visible_planes(f"Canopy{style}", {"Leaf"}, 0)
            self.check_visible_planes(f"Distant{style}", {"Leaf"}, 0)
            groups.clear()

    def test_street_display_kits(self):
        streetside.kits()
        for part,role in groups:
            with self.subTest(part=part):
                self.check_visible_planes(part, {role}, -1)

    def test_shop_surfaces(self):
        for k in range(3):
            groups.clear()
            market.shop(0,-1,k,False,lambda *args: None,wanlimiao.lantern)
            # Steam particles move in the shader. Compare every static part together.
            self.check_visible_planes(None,{mat for _,mat in groups if mat!='Steam'},-1)
        groups.clear()
        arcade.build(json.loads((ROOT/'data/landmarks/mixc.json').read_text())['profile']['arcade'])
        self.check_visible_planes('MixArcade',{mat for _,mat in groups},-1)
        for name in ('中山书店','咖啡','花房','眼镜'):
            groups.clear()
            shopfronts.window_pair(8.29,name,1)
            self.check_visible_planes('Structure',{mat for _,mat in groups},-1)

    def test_lift_crown(self):
        xinbai.tower()
        self.check_visible_planes("LiftTower", {"Solid", "Tower", "Rim"}, 32)

    def test_stepped_office(self):
        street.highrise(-31, -141, 25, 30, 21, 4)
        self.check_visible_planes("Skyline", {"Solid", "Windows"}, 0)

    def test_market_gate(self):
        # Check the actual emitter strips on both faces in gate-local coordinates.
        wanlimiao.gate(0,0,0,False,True)
        self.check_visible_planes("WanPlinth",{"Solid","Rim"},0)
        self.check_visible_planes("WanGate",{"Arcade"},0)
        for x,y,z,w,h,d,*_ in groups["WanGate","Solid"]:
            if abs(x)-w/2<5.7:
                self.assertGreater(y-h/2,3.35,"Insufficient gate clearance")
        for part,material in groups:
            self.assertIn(material,{"Solid","Bronze","Arcade","Light","Rim","Leaf"})

    def test_mall_footprints(self):
        data=json.loads((ROOT/'data/landmarks/mixc.json').read_text())
        policy=json.loads((ROOT/'data/building_scale.json').read_text())
        low,high=policy['footprint_ratio']
        p=data['profile']
        insets=p['rear_insets']
        self.assertEqual([r[0] for r in insets], sorted(set(r[0] for r in insets)))
        self.assertEqual((insets[0][1],insets[-1][1]),(0,0))
        for u,amount in insets:
            self.assertAlmostEqual(mixc.rear(u,p),p['back']-abs(u-p['rear_corner'])-amount)
        for a,b,x,z,_,level in data['paths']:
            if level<0:continue
            for j in range(101):
                u,v=a+(x-a)*j/100,b+(z-b)*j/100
                if p['start']<=u<=p['end']:
                    self.assertGreater(max(mixc.setback(u,p)+v,-v-mixc.rear(u,p)),.75)
        area=0
        edges=[]
        yaw=math.radians(data['yaw'])
        ox,_,oz=data['origin']
        for i in range(p['start'],p['end']):
            near,far=mixc.setback(i+.5,p),mixc.rear(i+.5,p)
            self.assertGreater(far,near)
            area+=far-near
            for x in (i,i+1):
                for depth in (near,far):
                    edges.append((ox+x*math.cos(yaw)-depth*math.sin(yaw),
                                  oz-x*math.sin(yaw)-depth*math.cos(yaw)))
        self.assertTrue(low <= area/data['scale_reference']['footprint_m2'] <= high, area)
        a=xinbai.PLAN
        left=a['x']-a['radius']
        front=a['z']+a['radius']
        north_area=(a['right']-left)*(a['back']+front)-(1-math.pi/4)*a['radius']**2
        north=json.loads((ROOT/'data/landmarks/xinbai.json').read_text())
        self.assertTrue(low <= north_area/north['scale_reference']['footprint_m2'] <= high, north_area)
        # All four corners of each rotated tower must rest on the podium.
        for t in data['towers']:
            angle=math.radians(t['yaw'])
            w,d=t['size']
            for dx in (-w/2,w/2):
                for dz in (-d/2,d/2):
                    x=t['center'][0]+dx*math.cos(angle)+dz*math.sin(angle)
                    depth=-t['center'][1]+dx*math.sin(angle)-dz*math.cos(angle)
                    self.assertTrue(p['start']<x<p['end'])
                    self.assertTrue(mixc.setback(x,p)<depth<mixc.rear(x,p),t)
        # Leave clear lots around both main roofs, including far silhouettes.
        xs,zs=zip(*edges)
        nx,_,nz=north['origin']
        lots=[(min(xs),min(zs),max(xs),max(zs)),(nx+left,nz-a['back'],nx+a['right'],nz+front)]
        street.rng.seed(139)
        street.ground()
        street.streetscape()
        street.background()
        for (part,_),blocks in groups.items():
            if part not in ('Skyline','Haze'):continue
            for x,_,z,w,_,d,*_ in blocks:
                for left,north,right,south in lots:
                    self.assertTrue(x+w/2<=left or x-w/2>=right or z+d/2<=north or z-d/2>=south,
                                    (part,x,z,w,d))


if __name__ == "__main__":
    unittest.main()
