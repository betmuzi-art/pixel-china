"""Offline removal of buried cuboid faces, without merging colour boundaries."""
import numpy as np

def visible_faces(points, normals):
    """Drop opposite quads sharing an entire footprint. The remaining unpaired
    faces are kept, including bevel-free stepped outlines and all partial contacts.
    Planar screen elements are dealt with in the authoring code, not by tolerance.
    """
    q = points.reshape(-1,4,3)
    lo,hi = q.min(axis=1),q.max(axis=1)
    # Millionths of a metre are below GLB float precision at the edge of the block.
    keys = np.rint(np.hstack([lo,hi])*10000).astype('i')
    keep = np.ones(len(q),dtype=bool)
    pending = {}
    vectors=normals.reshape(-1,4,3)[:,0,:]
    for n,key in enumerate(keys):
        k=key.tobytes()
        prev=pending.get(k)
        if prev is not None and np.dot(vectors[prev],vectors[n]) < -.9999:
            keep[prev]=keep[n]=False
            del pending[k]
        else:
            pending[k]=n
    return keep.reshape(-1,6)

def filter_group(part,role,A,p,normal):
    if part.startswith('Type') and role=='Light':
        keep=np.zeros((len(A),6),dtype=bool)
        keep[:,4]=True
        return keep
    keep=visible_faces(p,normal)
    # Covered by the opaque backing of the display, the pavement or the wall.
    if role=="LED" and part=="RailwayLED":
        keep[:,5]=False
        keep[A[:,5]<.04,0:4]=False
    if role=="Letter":
        keep[:,5]=False
    if role=="Diamond" and part=="Cladding":
        keep[:,5]=False
    if role=="Road":
        if part=="Forecourt": keep[:,[0,1,3,4,5]]=False
        else: keep[:,3]=False
    if part=="ZhongshanRoad" and role=="Solid":
        flat=(A[:,1] < -.11)
        keep[flat]=False
        keep[flat,2]=True
    if role=="Ceramic":
        # The straight flanks are backed by the continuous, opaque atrium.
        keep[(A[:,0]<-35.8)|(A[:,2]>-.16),5]=False
    return keep
