"""Personal items, local +Y upright, +Z the display face. Units in metres."""
from mesh import box, place
from people import NAVY, CREAM, GOLD, TEAL, RED, ORANGE, PALETTE, clothes, THIGH, SHIN, SHOE, TORSO


def lower_body():
    # Use the actual hero jeans, cuffs and trainers. Only the bottom of the
    # jacket belongs inside this view, so the camera never sees a cut neck.
    def legs(joint, x, y, z, w, h, d, color, dye=False):
        if joint in (THIGH, SHIN, SHOE):
            box(x/100,y/100,z/100,w/100,h/100,d/100,color,'Hero',window_grid=(joint,0))

    with place(name='FirstBody'):
        skin, _, coat, pants = PALETTE['Player']
        clothes(legs, 'Player', False, skin, coat, pants)
        def waist(x,y,z,w,h,d,color):
            box(x,y,z,w,h,d,color,'Hero',window_grid=(TORSO,0))
        waist(0,.76,0,.43,.12,.28,pants)
        waist(0,.865,-.048,.445,.17,.28,ORANGE)
        waist(0,.796,-.038,.455,.055,.29,RED)
        waist(0,.88,.094,.027,.143,.016,NAVY)
        for side in (-1,1):
            waist(.125*side,.875,.096,.149,.092,.018,'d4422a')
            waist(.125*side,.92,.105,.148,.022,.023,'ff9b42')


def phone():
    with place(name='Phone'):
        shell='142337'
        box(0,.092,0,.115,.214,.021,shell)
        box(0,.092,0,.123,.202,.019,shell)
        box(0,.094,.011,.106,.191,.005,'77bbaa')
        box(0,.095,.014,.091,.109,.002,'bde2c1')
        # A tiny street atlas with an interchange, wayfinding pin and dock.
        for x in (-.034,-.012,.022):
            box(x,.095,.0155,.005,.109,.001,'fff1cf')
        for y in (.059,.097,.136):
            box(0,y,.0156,.091,.006,.0012,'fff1cf')
        box(-.014,.077,.017,.006,.045,.002,'2275c6')
        box(.004,.099,.017,.042,.006,.002,'2275c6')
        box(.023,.112,.017,.006,.031,.002,'2275c6')
        box(.023,.132,.019,.023,.022,.003,'ef5744')
        box(.023,.120,.0192,.012,.01,.0034,'ef5744')
        box(.023,.133,.021,.009,.009,.002,CREAM)
        box(0,.17,.015,.094,.025,.003,TEAL)
        for x in (-.032,-.021,-.003,.008,.019):
            box(x,.17,.017,.007,.009,.002,CREAM)
        for x,c in [(-.032,'146c91'),(0,'fff9df'),(.032,'f5ac43')]:
            box(x,.019,.015,.020,.017,.003,c)
        box(0,.19,.015,.034,.006,.0016,shell)
        box(.062,.126,0,.005,.038,.007,GOLD)
        box(-.033,.157,-.012,.033,.041,.009,'334962')
        for y in (.148,.165):
            box(-.033,y,-.018,.012,.012,.005,'0b172b')


def tea():
    with place(name='MilkTea'):
        # Warm tea, cream seal, stepped straw and a paper sleeve with a sprout.
        box(0,.065,0,.113,.17,.113,'c77a3d')
        box(0,.118,0,.126,.125,.126,'e7a95c')
        box(0,.102,0,.129,.089,.129,'ffedbf')
        box(0,.179,0,.142,.019,.142,TEAL)
        box(0,.192,0,.132,.012,.132,CREAM)
        box(-.018,.233,0,.014,.078,.014,'e36236')
        box(-.018,.273,0,.015,.006,.015,'98382c')
        for s in (-1,1):
            box(s*.013,.107,s*.065,.025,.019,.004,TEAL)
            box(0,.09,s*.065,.006,.026,.005,'39845c')
            box(-s*.014,.113,s*.065,.019,.024,.004,'71a958')
            for i in range(4):
                box(-.043+.028*i,.034+.011*(i%2),s*.057,.017,.016,.005,'532d29')


def umbrella(opened):
    with place(name='UmbrellaOpen' if opened else 'UmbrellaClosed'):
        box(0,0,0,.044,.18,.044,'263647')
        box(0,-.081,0,.051,.019,.051,GOLD)
        if not opened:
            box(0,.28,0,.025,.42,.025,'c2d8d6')
            box(0,.26,0,.075,.345,.078,TEAL)
            box(0,.25,0,.088,.24,.053,'209194')
            box(0,.235,0,.091,.038,.084,GOLD)
            box(0,.45,0,.038,.036,.039,NAVY)
            return
        box(0,.53,0,.024,.89,.024,'a7c4c8')
        box(0,.74,0,.039,.064,.039,NAVY)
        # Stepped concentric octagonal rings, with alternating colour panels.
        for i in range(-6,7):
            for j in range(-6,7):
                ring=max(abs(i),abs(j),int((abs(i)+abs(j))*.72))
                if ring>6:continue
                y=1.-[0,.006,.016,.034,.062,.099,.145][ring]
                c='197e86' if abs(i)>abs(j) else '32a7a0'
                if abs(i)==abs(j) or i*j==0:c='146372'
                box(i*.103,y,j*.103,.103,.048,.103,c)
                if ring==6:
                    box(i*.103,y-.031,j*.103,.103,.014,.103,'ffca61')
        box(0,1.046,0,.05,.065,.05,NAVY)


def build():
    lower_body()
    phone()
    tea()
    umbrella(False)
    umbrella(True)
