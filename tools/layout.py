"""Shared input for the asset pipeline and the Godot world loader."""
from pathlib import Path
import json
data=Path(__file__).resolve().parent.parent/'data'
city=json.loads((data/'city.json').read_text())
street=city['street']
traffic=json.loads((data/'transport.json').read_text())


def cut_rectangle(bounds, hole):
    """Split a flat ground rectangle around a world-space opening."""
    x0,z0,x1,z1 = bounds
    l,t,r,b = hole
    if r<=x0 or l>=x1 or b<=z0 or t>=z1:
        return [bounds]
    l,t,r,b = max(l,x0),max(t,z0),min(r,x1),min(b,z1)
    return [(a,c,d,e) for a,c,d,e in [(x0,z0,l,z1),(r,z0,x1,z1),
            (l,z0,r,t),(l,b,r,z1)] if a<d and c<e]


def pavement(bounds):
    """The landmark provides a rotated apron that covers the four corners."""
    from math import radians, sin, cos
    rects=[bounds]
    for key in city['landmarks']:
        site=json.loads((data/'landmarks'/(key+'.json')).read_text())
        if 'court' not in site: continue
        court=site['court']
        a=radians(site['yaw'])
        c,s=cos(a),sin(a)
        x,_,z=site['origin']
        u,v=court['center']
        x,z=x+u*c+v*s,z-u*s+v*c
        w,d=court['size']
        rx=(abs(c)*w+abs(s)*d)/2
        rz=(abs(s)*w+abs(c)*d)/2
        rects=[piece for rect in rects for piece in cut_rectangle(rect,(x-rx,z-rz,x+rx,z+rz))]
    return rects
