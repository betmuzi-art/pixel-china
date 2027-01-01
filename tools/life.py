"""Reusable voxel figures, bicycles and traffic for the Xinbai intersection."""
from mesh import *
from random import Random
rng=Random(38)
TIRE,CHROME,GLAZING='111d29','bac6c9','254054'
skins=['f0ba86','dda573','efc18e','c18561']
tops=['eda32f','e75134','548ab2','207a83','e9e7d0','9b5269','234863','f68c55','e9cc98']

def person(x,z,a,top=None,k=1,street=False,hat=False):
    with place(x,-.15 if street else 0,z,a,'Pedestrians'):
        def brick(x,y,z,w,h,d,c): box(x*k,y*k,z*k,w*k,h*k,d*k,c)
        skin=rng.choice(skins)
        hair=rng.choice(['432c29','352c2a','222835','393035'])
        shirt=top or rng.choice(tops)
        pants=rng.choice(['243750','3f5064','322e38','665a53','294b66'])
        step=rng.choice([0,.07,.15,.18])
        for s in [-1,1]:
            brick(s*.116,.40,step*s*.54,.205,.63,.253,pants)
            brick(s*.116,.097,.04+step*s,.224,.172,.32,'202c39')
            brick(s*.116,.033,.045+step*s,.229,.056,.34,'edeee3')
            brick(s*.326,1.108,-.46*step*s,.19,.35,.30,shirt)
            brick(s*.326,.842,-step*s,.171,.26,.19,skin)
        brick(0,.99,0,.478,.60,.34,shirt)
        brick(0,.735,0,.475,.074,.361,mix(shirt,'241e30',.35))
        brick(0,1.28,0,.20,.15,.22,skin)
        brick(0,1.555,.02,.50,.48,.464,skin)
        brick(0,1.77,0,.535,.18,.51,hair)
        brick(0,1.586,-.145,.53,.286,.218,hair)
        brick(-.145,1.674,.234,.219,.106,.057,hair)
        for s in (-1,1): brick(s*.116,1.545,.259,.067,.077,.022,'2c2930')
        if hat:
            brick(0,1.87,0,.56,.17,.55,shirt)
            brick(0,1.815,.32,.561,.071,.27,shirt)
        if rng.random()<.46:
            brick(0,1.0,-.234,.382,.495,.21,'935340')
            brick(0,1.13,-.352,.375,.116,.066,'c17a49')
            for s in (-1,1): brick(s*.17,1.162,.174,.05,.29,.031,'81533b')
        elif rng.random()<.55:
            brick(.335,.47,-step,.28,.36,.28,'ffda81')
            for s in (-1,1): brick(.335+s*.07,.669,-step,.02,.138,.03,'825335')

def tire(x,y,z,scale=1):
    for h,d in [(.69,.32),(.55,.55),(.33,.69)]:
        box(x,y,z,.29*scale,h*scale,d*scale,TIRE)
    s=-1 if x<0 else 1
    box(x+.152*s*scale,y,z,.035*scale,.365*scale,.365*scale,CHROME)
    box(x+.18*s*scale,y,z,.025*scale,.182*scale,.18*scale,'526473')

def car(x,z,a,c,taxi=False,van=False):
    with place(x,-.15,z,a,'Traffic'):
        l=4.65 if van else 4.42
        roof='fcb628' if taxi else c
        dark='142c40' if taxi else mix(c,'26364a',.31)
        box(0,.435,0,1.78,.36,l-.13,dark)
        box(0,.74,0,1.90,.47,l,c)
        box(0,1.001,.02,1.80,.11,l-.11,roof)
        box(0,1.075,-.35,1.74,.093,l-.96,roof)
        box(0,1.285,-.305,1.68,.472,2.78 if not van else 3.47,GLAZING,'Glass')
        if not van:
            box(0,1.17,1.123,1.65,.271,.44,GLAZING,'Glass')
            box(0,1.13,-1.772,1.63,.204,.35,GLAZING,'Glass')
        else:
            box(0,1.53,-.305,1.67,.31,3.47,GLAZING,'Glass')
        box(0,1.574 if not van else 1.76,-.37,1.71,.15,2.54 if not van else 3.48,roof)
        for s in (-1,1):
            for t in (-1,1): tire(s*.866,.355,t*1.412)
            for k in [-1.52,-.27,1.0]:
                box(s*.842,1.307,k,.09,.49 if not van else .71,.106,roof if k!=-.27 else TIRE)
            box(s*.934,1.135,.878,.27,.143,.216,roof)
            box(s*.961,.884,.0,.04,.091,4.05,'ffcd50' if taxi else dark)
            box(s*.962,.936,-.57,.04,.054,.23,CHROME)
            box(s*.962,.936,.62,.04,.054,.23,CHROME)
            box(s*.633,.798,l/2+.05,.51,.206,.106,'fff3cc','Light')
            box(s*.66,.8,-l/2-.05,.525,.218,.104,'e8372b','Light')
        box(0,.715,l/2+.045,.66,.248,.104,TIRE)
        box(0,.575,l/2+.065,1.82,.064,.09,CHROME)
        for t in [-1,1]: box(0,.511,t*(l/2+.105),.486,.15,.04,'285590')
        if taxi:
            box(0,1.76,-.315,.81,.234,.418,'fff4d7','Rim')
            box(0,1.80,-.311,.795,.163,.44,'217968')
            lettering('TAXI',0,1.80,-.080,.60,.121,IVORY,'Light',font=HEAVY,px=10,depth=.024)

def bus(x,z,a):
    with place(x,-.15,z,a,'CityBus'):
        box(0,.855,0,2.55,1.17,10.18,'168884')
        box(0,1.383,0,2.57,.39,10.19,'f1eed7')
        box(0,2.25,0,2.54,1.39,10.16,'224057','Glass')
        box(0,3.04,0,2.62,.26,10.29,'f4f0d8')
        box(0,3.27,-1.5,2.1,.21,5.13,'a6bbc2')
        for s in (-1,1):
            tire(s*1.18,.465,3.13,1.32)
            tire(s*1.18,.465,-3.13,1.32)
            for j in range(10):
                box(s*1.281,2.265,-4.99+j*1.1,.067,1.43,.082,'12283c')
            box(s*1.28,1.34,0,.04,.13,10.19,'f6b343')
            box(s*.85,.83,5.13,.58,.25,.13,'ffe8a0','Light')
        box(0,2.748,5.15,2.49,.43,.16,'112230')
        lettering('1  路',0,2.75,5.25,1.16,.28,'ffb329','Light',px=15)
        for z in (-1.,3.86):
            box(-1.298,1.55,z,.076,2.26,1.38,'132535')
            for k in [-1,1]: box(-1.352,1.8,z+.33*k,.052,1.66,.54,'345671','Glass')

def bike(x,z,a,c):
    with place(x,0,z,a,'BicycleStand'):
        for t in (-1,1):
            for u,v in [(.55,.22),(.44,.44),(.23,.55)]:
                box(0,.28,.59*t,.084,u,v,TIRE)
            box(0,.28,.59*t,.10,.34,.34,'788f99')
            box(0,.28,.59*t,.12,.125,.125,c)
        box(0,.36,0,.112,.115,1.12,c)
        box(0,.585,-.30,.082,.53,.086,c)
        box(0,.65,.5,.09,.79,.084,c)
        box(0,.821,-.28,.224,.113,.35,INK)
        box(0,1.02,.48,.519,.068,.084,STEEL)
        box(0,.811,.695,.434,.262,.313,c)

def build():
    from district import bake_kits
    bake_kits()

if __name__=='__main__': build()
