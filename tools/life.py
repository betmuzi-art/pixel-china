"""Shared street kit entry point. Vehicle panels are built in vehicles.py."""
from mesh import box, place, INK, STEEL

TIRE='111d29'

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
