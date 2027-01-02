"""Street characters. 1 cm grid, Y up, +Z forward. One draw surface per outfit.

The two UV components store the rigid joint and the shirt dye mask. All bags,
including both halves of their handles, belong to a single wrist joint.
"""
from mesh import box, place, mix

TORSO, HEAD, EYES, THIGH, SHIN, SHOE, ARM, FOREARM, BAG = range(9)
NAVY, INK, CREAM, GOLD = '20324a', '252033', 'fff5dc', 'ffbd39'
RED, ORANGE, TEAL, LEATHER = 'b6372b', 'ed592c', '126477', '945233'
# Default shirt colours are visible in the standalone GLB. Only marked fabric
# takes the instance dye in the game. Skin, hair and trousers stay independent.
PALETTE = {
    #             skin      hair      coat      trousers
    'Player':   ('f2b686','292437',ORANGE,  '283f60'),
    'Walker':   ('db9868','342432','396c9c','475369'),
    'Courier':  ('d89060','242738','226084','29374c'),
    'Shopper':  ('f7c597','5c3031','207b80','664050'),
    'Commuter': ('eab084','242737','416378','303847'),
    'Reader':   ('e7a176','41273b','983f60','474067'),
    'Senior':   ('d69d75','b8b5b0','708d4f','715b45'),
    'Runner':   ('bf794f','292435','db5036','253454'),
    'Visitor':  ('edb082','3e2b31','e0b264','49688d'),
}


def build(style, far=False):
    """Keep major colours and accessory silhouettes for the lower detail pass."""
    skin, hair, coat, pants = PALETTE[style]

    role = 'Hero' if style=='Player' else 'Person'

    def put(joint, x, y, z, w, h, d, color, dye=False):
        box(x/100, y/100, z/100, w/100, h/100, d/100, color, role,
            window_grid=(joint, int(dye and style != 'Player')))

    with place(name=style + ('Far' if far else '')):
        head(put, style, far, skin, hair, coat)
        clothes(put, style, far, skin, coat, pants)
        accessories(put, style, far)


def head(p, style, far, skin, hair, coat):
    light = mix(hair, 'ebad81', .16)
    shade = mix(hair, '15122a', .36)
    p(HEAD, 0,154,2, 48,44,42, skin)
    p(HEAD, 0,175,0, 53,17,49, hair)
    long = style in ('Shopper', 'Reader', 'Visitor')
    if long:
        p(HEAD, 0,150,-17, 52,48,17, shade)
    else:
        p(HEAD, 0,159,-15, 52,30,18, shade)
    eye_height = 6 if style in ('Senior','Commuter') else 8
    for s in (-1, 1):
        p(EYES, s*11,154,23.5, 5.5,eye_height,2, INK)
        if far:
            continue
        p(EYES, s*11-1,155.5,24.6, 2.3,2.5,1, 'fffbe8')
        p(HEAD, s*11,162,23.5, 8,2,1.5, shade)
        p(HEAD, s*17,148,23.4, 6,2.5,1.2, mix(skin, 'e66350', .52))
        p(HEAD, s*25,151,0, 4,10,8, skin)
        p(HEAD, s*25,164,-2, 4,16,32, hair)
        p(HEAD, s*23,161,15, 5,13 if long else 9,7, shade)
        if long:
            p(HEAD, s*23,148,-10, 7,34,13, hair)
    if not far:
        if style in ('Reader','Visitor','Shopper'):
            p(HEAD, 0,143,23.5, 7,4,1.5, '963c38')
            p(HEAD, 0,142.5,24, 4,2,1, 'ed7660')
        else:
            p(HEAD, 0,143.5,23.4, 6,2,1.4, '914735')
            if style in ('Player','Walker','Runner'):
                p(HEAD, 3.5,144.5,23.5, 1.5,2,1.5, '914735')
            if style=='Walker':
                p(HEAD, -3.5,144.5,23.5, 1.5,2,1.5, '914735')
        if style in ('Reader', 'Commuter', 'Senior'):
            rim = '653f32' if style=='Reader' else '303244'
            for s in (-1, 1):
                for x in (3,19):
                    p(HEAD, s*x,154,26, 2,12,2, rim)
                for y in (147,161):
                    p(HEAD, s*11,y,26, 18,2,2, rim)
                p(HEAD, s*22,157,21, 5,2.5,10, rim)
            p(HEAD, 0,155,26, 4,2,2, rim)
    if style=='Player':
        # Broken fringe, a swept crown, and gold headphones visible from behind.
        p(HEAD, -6,183,1, 36,7,38, hair)
        p(HEAD, -13,186,3, 15,5,23, light)
        for x,y,w,h in [(-18,168,11,15),(-7,170,11,10),(6,171,15,8),(17,169,7,11)]:
            p(HEAD, x,y,24, w,h,6, hair)
        p(HEAD, -13,176,26, 14,3,3, light)
        p(HEAD, 0,175,-24, 42,9,4, hair)
        for x,y,w in [(-18,150,11),(-6,148,13),(14,151,16)]:
            p(HEAD, x,y,-24, w,10,4, hair)
        p(HEAD, 0,186,-6, 53,4,8, NAVY)
        for s in (-1, 1):
            p(HEAD, s*27,172,-6, 4,28,8, NAVY)
            p(HEAD, s*28,154,-3, 7,21,20, '14273c')
            p(HEAD, s*32,155,-3, 5,17,16, GOLD)
            p(HEAD, s*35,155,-3, 2,8,8, 'ffebaa')
    elif style in ('Courier','Runner'):
        helmet = style=='Courier'
        cap = GOLD if helmet else coat
        p(HEAD, 0,181,0, 56,13,53, cap, not helmet)
        p(HEAD, 0,175,29, 52,5,17, cap, not helmet)
        if not far:
            p(HEAD, 0,188,-1, 41,5,40, cap, not helmet)
            p(HEAD, 0,177,0, 57,3,54, CREAM if helmet else NAVY)
            p(HEAD, 0,182,27, 10,6,2, NAVY if helmet else CREAM)
            if helmet:
                for s in (-1,1):
                    p(HEAD, s*26,158,6, 4,25,5, NAVY)
    elif style=='Visitor':
        p(HEAD, 0,174,1, 64,6,61, 'dfaf68')
        p(HEAD, 0,182,0, 55,14,51, 'ffdf93')
        if not far:
            p(HEAD, 0,180,0, 54,4,52, '99533e')
    elif style in ('Reader','Shopper'):
        if style=='Reader':
            p(HEAD, 0,186,-13, 26,17,24, hair)
            p(HEAD, 0,181,-12, 29,6,27, GOLD)
        else:
            p(HEAD, 0,149,-32, 19,42,15, hair)
            p(HEAD, 0,163,-27, 23,9,10, 'da5762')
        if not far:
            for s in (-1,1):
                p(HEAD, s*15,168,23, 16,10,6, hair)
            p(HEAD, -18,170,26, 9,3,2, GOLD)
            p(HEAD, 0,173,-22, 40,14,9, hair)
    elif not far:
        part = -1 if style=='Commuter' else 1
        p(HEAD, part*9,169,23, 27,11,6, hair)
        p(HEAD, -part*17,171,23, 13,11,5, light)
        p(HEAD, part*5,183,0, 36,6,39, light)
        if style=='Senior':
            p(HEAD, 0,145,23.5, 14,3.5,2, 'ede2cf')


def clothes(p, style, far, skin, coat, pants):
    hero = style=='Player'
    trim = RED if hero else NAVY
    short = style in ('Walker','Senior','Visitor','Runner')
    p(TORSO, 0,101,0, 45,53,32, coat, True)
    p(TORSO, 0,129,0, 18,15,20, skin)
    p(TORSO, 0,75,0, 43,10,29, pants)
    for s in (-1, 1):
        x = s*11.5
        p(THIGH, x,60,0, 21,36,25, pants)
        p(SHIN, x,31,0, 19,33,22, pants)
        p(SHOE, x,10,3, 21,13,30, NAVY if not hero else '17465e')
        p(SHOE, x,3,4, 22,6,33, CREAM)
        p(ARM, s*31.5,111,0, 17,31,26, coat, True)
        p(FOREARM, s*31.5,87,0, 15,24,19, skin if short else coat, not short)
        p(FOREARM, s*31.5,73,1, 14,14,16, skin)
        if far:
            continue
        p(ARM, s*31.5,100,0, 18,5,27, CREAM if short or hero else trim)
        p(SHIN, x,19,0, 20,6,23, mix(pants, 'aab6bc', .31))
        p(SHOE, x,9,15, 21.5,7,10, CREAM if hero or style=='Runner' else '405367')
        if not short:
            p(FOREARM, s*31.5,79,0, 16,5,20, trim)
        if hero:
            p(ARM, s*31.5,106,0, 18,3,27, GOLD)
            p(ARM, s*40,118,0, 2,8,10, RED)
            p(ARM, s*41,118,0, 1.5,4,6, CREAM)
            p(SHOE, x,10,-11, 21.5,9,6, ORANGE)
            p(SHOE, s*22,10,2, 2,4,10, CREAM)
            p(SHOE, x,16,12, 10,4,4, CREAM)
        elif style=='Runner':
            p(THIGH, s*22,59,0, 2,32,5, CREAM)
            p(SHIN, s*21,32,0, 3,25,4, CREAM)
    if hero:
        # Padded hood wraps around the neck, above the pack.
        p(TORSO, 0,125,-13, 50,13,21, RED)
        p(TORSO, 0,129,-10, 46,9,23, ORANGE)
        p(TORSO, 0,126,9, 35,10,21, 'ff9b37')
        p(TORSO, 0,77,0, 46,7,33, RED)
        p(TORSO, 0,102,16.5, 3,44,2, NAVY)
        p(TORSO, 0,115,18, 4,6,2, GOLD)
        for s in (-1,1):
            p(TORSO, s*7,116,19, 2,15,2, CREAM)
            p(TORSO, s*7,109,19, 3,3,3, NAVY)
            p(TORSO, s*12,89,16, 15,12,4, 'd4422a')
            p(TORSO, s*12,94,18, 14,3,2, 'ff8c3d')
    elif style=='Courier':
        p(TORSO, 0,116,0, 46,20,33, GOLD)
        p(TORSO, 0,105,0, 47,5,34, CREAM)
        if not far:
            p(TORSO, 0,101,17, 3,51,2, NAVY)
            p(TORSO, 12,117,17, 12,7,2, NAVY)
    elif style=='Commuter':
        p(TORSO, 0,116,16, 17,24,3, CREAM)
        if not far:
            p(TORSO, 0,109,18, 6,34,3, 'a32d36')
            p(TORSO, 0,124,18, 9,6,4, 'cc4750')
            for s in (-1,1):
                p(TORSO, s*11,118,18, 6,19,3, NAVY)
    elif style=='Reader':
        p(TORSO, 0,126,4, 46,10,31, 'd95243')
        p(TORSO, -9,110,18, 11,29,7, 'f27748')
        if not far:
            for y in (100,106):
                p(TORSO, -9,y,22, 12,2,2, CREAM)
    elif style=='Shopper':
        p(TORSO, 0,108,16, 14,38,3, CREAM)
        p(TORSO, 0,82,0, 49,13,35, coat, True)
        if not far:
            for y in (96,105,114):
                p(TORSO, 0,y,18, 3,3,2, LEATHER)
    elif style=='Runner':
        p(TORSO, 0,112,0, 46,9,33, CREAM)
        if not far:
            p(TORSO, 0,113,17, 16,12,2, NAVY)
            p(TORSO, 0,113,18, 9,6,2, GOLD)
    elif not far:
        p(TORSO, 0,126,5, 28,6,26, CREAM)
        if style=='Walker':
            p(TORSO, 0,101,16, 16,47,3, CREAM)
            for i in range(7):
                p(TORSO, -18+6*i,123-6*i,18, 7,8,3, LEATHER)
        if style=='Senior':
            p(TORSO, -13,107,16, 12,11,3, 'e2c8a2')
            p(TORSO, 0,115,16, 4,19,2, CREAM)


def accessories(p, style, far):
    if style in ('Courier','Shopper','Commuter'):
        # Hold the grip on the outer half of the palm to clear the knee.
        bag, rim = {'Courier':('e3a250','98532f'), 'Shopper':('ffcd74','ab5634'),
                    'Commuter':('633f35','322738')}[style]
        width,depth = (17,39) if style=='Commuter' else (23,26)
        p(BAG, 35,45,1, width,29,depth, bag)
        for z in (-6,8):
            p(BAG, 35,65,z, 3,15,3, rim)
        if not far:
            p(BAG, 35,72,1, 3,3,17, rim)
            p(BAG, 35,57,1, width+1,4,depth+2, rim)
            if style=='Shopper':
                for x,z in [(47,1),(35,15)]:
                    p(BAG, x,44,z, 3,13,3, 'df5741')
                    p(BAG, x,44,z, 12 if z==15 else 3,4,12 if z==1 else 3,'df5741')
                    p(BAG, x,44,z, 4,5,4, CREAM)
            elif style=='Courier':
                p(BAG, 35,46,14, 4,18,2, 'ffedbd')
            else:
                p(BAG, 44,53,1, 2,7,8, GOLD)
    if style in ('Player','Reader','Courier'):
        hero = style=='Player'
        base = TEAL if hero else (GOLD if style=='Courier' else LEATHER)
        width = 48 if style=='Courier' else 37
        p(TORSO, 0,99,-25, width,42,20, base)
        if far:
            return
        for s in (-1,1):
            p(TORSO, s*17,113,17, 5,30,6, NAVY)
            p(TORSO, s*17,126,0, 5,5,34, NAVY)
            p(TORSO, s*17,105,20, 6,5,2, GOLD if hero else CREAM)
        if style=='Courier':
            p(TORSO, 0,116,-25, 50,10,22, 'ffda65')
            p(TORSO, 0,105,-25, 49,6,21, CREAM)
            p(TORSO, 0,92,-35, 24,8,3, NAVY)
        else:
            p(TORSO, 0,118,-25, 30,9,17, base)
            p(TORSO, 0,98,-35, 31,30,6, '258695' if hero else 'af6945')
            p(TORSO, 0,85,-37, 32,11,5, NAVY)
            p(TORSO, 0,91,-38, 30,2,4, GOLD)
            p(TORSO, 11,88,-40, 3,6,2, GOLD)
        if hero:
            # Small Taihang ridge and sun woven into the back panel.
            p(TORSO, 8,109,-38, 6,6,2, GOLD)
            for x,h in [(-10,4),(-6,9),(-2,13),(2,8),(6,4),(10,7)]:
                p(TORSO, x,94+h/2,-38, 4,h,2, CREAM)
            p(TORSO, -20,95,-24, 7,22,11, '8bdad3')
            p(TORSO, -20,106,-24, 6,4,8, NAVY)
            p(TORSO, -20,89,-24, 9,12,13, NAVY)
    elif style=='Walker':
        p(TORSO, 14,86,20, 21,19,10, LEATHER)
        if not far:
            p(TORSO, 14,90,25, 22,9,4, 'c17c48')
            p(TORSO, 14,86,27, 5,5,2, GOLD)
    elif style=='Visitor':
        p(TORSO, 0,100,21, 26,17,10, NAVY)
        if not far:
            for s in (-1,1):
                p(TORSO, s*10,115,17, 3,26,3, LEATHER)
            p(TORSO, 0,100,27, 14,14,4, 'b4bdb7')
            p(TORSO, 0,100,30, 10,10,4, '1e4455')
