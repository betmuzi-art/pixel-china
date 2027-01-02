"""Indexed box and panel mesh baker. Coordinates are in metres, +Y up, +Z south.
A local basis lets shop signs face either street.
"""
import json
import math
import struct
from pathlib import Path
from contextlib import contextmanager
from functools import lru_cache
import numpy as np
from optimize import filter_group
from PIL import ImageFont

ROOT = Path(__file__).resolve().parent.parent
ASSETS = ROOT / 'assets'
FONT = '/System/Library/Fonts/STHeiti Medium.ttc'
LATIN = '/System/Library/Fonts/Supplemental/Arial Bold.ttf'
HEAVY = '/System/Library/Fonts/Supplemental/Arial Black.ttf'
INK, STEEL, SILVER, IVORY, GOLD = '18283b', '455c6e', 'a4b6be', 'fff5dd', 'ffbc5a'
groups = {}
origin = (0,0,0)
rot = (1,0)
section = 'Structure'

@contextmanager
def place(x=0,y=0,z=0,angle=0,name=None):
    """Local +Z points outside the shop. Angles are measured towards +X."""
    global origin,rot,section
    parent = origin,rot,section
    a,b = rot
    origin = (origin[0]+x*a+z*b,origin[1]+y,origin[2]-x*b+z*a)
    t = math.radians(angle)
    c,s = round(math.cos(t),7),round(math.sin(t),7)
    rot = (a*c-b*s,a*s+b*c)
    if name: section = name
    try: yield
    finally: origin,rot,section = parent

@lru_cache(None)
def rgb(value):
    n = int(value.lstrip('#'),16)
    return (n>>16,(n>>8)&255,n&255)

def mix(a,b,v):
    return ''.join('%02x'%round(x+(y-x)*v) for x,y in zip(rgb(a),rgb(b)))

def box(x,y,z,w,h,d,color,mat='Solid',*,window_grid=()):
    if min(w,h,d) < .00001: return
    a,b = rot
    cx = origin[0]+x*a+z*b
    cz = origin[2]-x*b+z*a
    groups.setdefault((section,mat),[]).append((cx,y+origin[1],cz,w,h,d,a,b,*rgb(color),*window_grid))

def span(x0,y0,z0,x1,y1,z1,c,m='Solid'):
    box((x0+x1)/2,(y0+y1)/2,(z0+z1)/2,x1-x0,y1-y0,z1-z0,c,m)

@lru_cache(None)
def glyphs(txt,px,font,weight):
    # The native font rasterizer supplies only the contours for raised block letters.
    f=ImageFont.truetype(font,px,index=1 if font==FONT else 0)
    g=f.getmask(txt,mode='L')
    data=np.array(g).reshape(g.size[1],g.size[0])>108
    if weight:
        data=np.pad(data,weight)
        data=np.logical_or.reduce([np.roll(data,(a,b),(0,1)) for a in range(-weight,weight+1) for b in range(-weight,weight+1)])
    yy,xx=np.nonzero(data)
    return data[yy.min():yy.max()+1,xx.min():xx.max()+1]

def lettering(txt,x,y,z,w,h,c,mat='Solid',font=FONT,px=32,weight=0,depth=.065):
    """Extrude each horizontal run. Retains the square pixel ends even at street level."""
    data=glyphs(txt,px,font,weight)
    ny,nx=data.shape
    for j,row in enumerate(data):
        edges=np.where(np.diff(np.r_[False,row,False]))[0]
        for a,b in zip(edges[::2],edges[1::2]):
            box(x+w*((a+b)/2/nx-.5),y+h*(.5-(j+.5)/ny),z,
                w*(b-a)/nx,h/ny,depth,c,mat)

# Quads in glTF winding, 4 corners per face to keep normals perfectly flat.
faces=np.array([
 [[1,-1,1],[1,-1,-1],[1,1,-1],[1,1,1]],
 [[-1,-1,-1],[-1,-1,1],[-1,1,1],[-1,1,-1]],
 [[-1,1,1],[1,1,1],[1,1,-1],[-1,1,-1]],
 [[-1,-1,-1],[1,-1,-1],[1,-1,1],[-1,-1,1]],
 [[-1,-1,1],[1,-1,1],[1,1,1],[-1,1,1]],
 [[1,-1,-1],[-1,-1,-1],[-1,1,-1],[1,1,-1]]
],dtype='f').reshape((1,24,3))
normals=np.repeat(np.array([[1,0,0],[-1,0,0],[0,1,0],[0,-1,0],[0,0,1],[0,0,-1]],dtype='f'),4,axis=0)
def save(filename, panels=None):
    """Write a self-contained GLB with linear vertex colours, usable outside Godot too."""
    root={'asset':{'version':'2.0','generator':'Stone Gate / plaza kit'},'scene':0,
          'scenes':[{'nodes':[]}],'nodes':[],'meshes':[],'bufferViews':[],'accessors':[],
          'materials':[]}
    binary=bytearray()
    def accessor(arr,kind,ctype=5126,bounds=False):
        view=len(root['bufferViews'])
        root['bufferViews'].append(dict(buffer=0,byteOffset=len(binary),byteLength=arr.nbytes))
        binary.extend(arr.tobytes())
        info=dict(bufferView=view,componentType=ctype,count=len(arr),type=kind)
        if bounds: info.update(min=arr.min(axis=0).tolist(),max=arr.max(axis=0).tolist())
        root['accessors'].append(info)
        return len(root['accessors'])-1
    def emit(part,role,attrs,q):
        idx=(np.arange(q,dtype='I')[:,None]*4+np.array([0,1,2,0,2,3],'I')).ravel()
        k=len(root['nodes'])
        name=part+'__'+role
        material={'name':name,'pbrMetallicRoughness':{'metallicFactor':0,'roughnessFactor':.8}}
        if role=='VehicleGlass':
            material['alphaMode']='BLEND'
            material['pbrMetallicRoughness']['baseColorFactor']=[1.,1.,1.,.38]
        root['materials'].append(material)
        root['nodes'].append({'name':name,'mesh':k})
        root['scenes'][0]['nodes'].append(k)
        root['meshes'].append({'name':name,'primitives':[{'attributes':attrs,'indices':accessor(idx,'SCALAR',5125),'material':k}]})
    boxes=0
    quads=0
    for (part,role),items in groups.items():
        A=np.asarray(items,dtype='f')
        n=len(A)
        boxes+=n
        p=faces*A[:,None,3:6]*.5
        normal=np.tile(normals,(n,1,1))
        co,si=A[:,None,6],A[:,None,7]
        for points in [p,normal]:
            x,z=points[:,:,0].copy(),points[:,:,2].copy()
            points[:,:,0],points[:,:,2]=co*x+si*z,-si*x+co*z
        p+=A[:,None,:3]
        srgb=A[:,8:11]/255
        col=np.where(srgb<.04045,srgb/12.92,((srgb+.055)/1.055)**2.4)
        cols=np.repeat(col,24,axis=0).astype('f')
        keep=filter_group(part,role,A,p,normal)
        mask=np.repeat(keep.ravel(),4)
        q=int(keep.sum())
        quads+=q
        attrs={'POSITION':accessor(p.reshape(-1,3)[mask],'VEC3',bounds=True),
               'NORMAL':accessor(normal.reshape(-1,3)[mask],'VEC3'),
               'COLOR_0':accessor(cols[mask],'VEC3')}
        if A.shape[1]==14:
            # Window counts along local X/Y/Z. Face-local coordinates keep
            # the glowing panes aligned with the mullions after rotation.
            grid=(faces+1)*.5*A[:,None,11:14]
            across=np.where(abs(normals[:,0])>.5,grid[:,:,2],grid[:,:,0])
            uv=np.stack((across,grid[:,:,1]),axis=2).reshape(-1,2)
            attrs['TEXCOORD_0']=accessor(uv[mask],'VEC2')
        elif A.shape[1]==13:
            tags=np.repeat(A[:,11:13],24,axis=0).astype('f')
            attrs['TEXCOORD_0']=accessor(tags[mask],'VEC2')
        emit(part,role,attrs,q)
    # Unshared, flat-shaded quads for raked panels, window openings and wheels.
    for (part,role),rows in (panels or {}).items():
        points,colours,tags=zip(*rows)
        p=np.asarray(points,dtype='f')
        normal=np.cross(p[:,1]-p[:,0],p[:,2]-p[:,0])
        length=np.linalg.norm(normal,axis=1,keepdims=True)
        if np.any(length<1.e-9): raise ValueError(f"Degenerate panel in {part}")
        srgb=np.asarray(colours,dtype='f')/255.
        col=np.where(srgb<.04045,srgb/12.92,((srgb+.055)/1.055)**2.4)
        attrs={'POSITION':accessor(p.reshape(-1,3),'VEC3',bounds=True),
               'NORMAL':accessor(np.repeat(normal/length,4,axis=0),'VEC3'),
               'COLOR_0':accessor(np.repeat(col,4,axis=0),'VEC3'),
               'TEXCOORD_0':accessor(np.repeat(np.asarray(tags,dtype='f'),4,axis=0),'VEC2')}
        emit(part,role,attrs,len(rows))
        quads+=len(rows)
    root['buffers']=[{'byteLength':len(binary)}]
    info=json.dumps(root,separators=(',',':')).encode()
    info+=b' '*(-len(info)%4)
    with (ASSETS/filename).open('wb') as f:
        f.write(struct.pack('<4sII',b'glTF',2,28+len(info)+len(binary)))
        f.write(struct.pack('<I4s',len(info),b'JSON')+info)
        f.write(struct.pack('<I4s',len(binary),b'BIN\0')+binary)
    print(filename, boxes,'blocks',len(root['meshes']),'meshes',2*quads,'triangles',len(binary)//1024,'KiB')
    groups.clear()
