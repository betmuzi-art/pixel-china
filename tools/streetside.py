"""Small pedestrian-scale props. Each kit is shared across the entire promenade."""
from mesh import box, place, lettering, IVORY
import market

DARK, BRASS, IRON='273641','cf9143','506675'


def recycling():
    for i,c in enumerate(('3478a5','399576')):
        with place((i-.5)*.567):
            box(0,.49,0,.531,.91,.537,DARK)
            box(0,.428,.279,.462,.661,.042,c)
            box(0,.894,.263,.397,.16,.087,'101f2a')
            for s in (-1,1):
                box(s*.133,.443,.308,.026,.211,.03,IVORY)
                box(s*.057,.444,.308,.024,.118,.03,IVORY)
            box(0,.335,.308,.279,.024,.03,IVORY)
            box(0,.562,.308,.333,.032,.03,IVORY)
            box(0,.599,.308,.115,.03,.03,IVORY)
            box(0,1.013,0,.561,.105,.636,c)
    box(0,.056,0,1.18,.112,.59,IRON)


def scooter():
    for s in (-1,1):
        for h,d in ((.49,.28),(.418,.417),(.273,.512)):
            box(0,.27,s*.621,.108,h,d,'172331')
        box(0,.273,s*.621,.128,.307,.31,'819b9f')
        box(0,.273,s*.621,.154,.139,.151,IRON)
        box(.28*s,1.178,.52,.032,.33,.043,DARK)
        box(.28*s,1.35,.52,.16,.122,.059,'a6d4de')
    box(0,.283,0,.391,.13,1.26,'169487')
    box(0,.618,-.41,.421,.564,.597,'30aa9e')
    box(0,.839,-.424,.467,.143,.777,'30323c')
    box(0,.713,.51,.434,.727,.237,'45c5ad')
    box(0,1.083,.544,.663,.072,.096,DARK)
    box(0,1.017,.657,.33,.173,.1,'ffdf9a')
    box(0,.811,.787,.535,.241,.375,IRON)
    box(0,.69,-.773,.329,.171,.042,'ffd775')
    for i in range(4):box((i-1.5)*.062,.688,-.801,.034,.085,.013,DARK)
    box(0,.947,-.787,.568,.132,.438,DARK)
    box(0,1.176,-.793,.58,.408,.437,'ecad28')
    box(0,1.392,-.793,.616,.067,.478,'f6cd42')
    for s in (-1,1):box(s*.156,.16,-.06,.04,.32,.05,IRON)


def kits():
    for i,kind in enumerate(dict.fromkeys(market.STOCK)):
        with place(name='Tray'+kind):market.stock(kind)
        with place(name='Badge'+kind):market.pictogram(i,0,0,0,2.11)
    with place(name='Recycle'):recycling()
    with place(name='DeliveryBike'):scooter()
    with place(name='Drain'):
        box(0,.004,0,.774,.015,.397,DARK)
        for j in range(-5,6):box(.067*j,.015,0,.041,.012,.362,'8f8a7c')
    with place(name='Paving'):
        box(0,0,0,1.99,.012,.344,'cda365')
        for i in (-1,0,1):
            for j in (-1,1):box(j*.5,.009,.101*i,.918,.014,.048,'f4c36e')
    with place(name='MarketTrunk'):
        box(0,2.12,0,.34,4.24,.34,'6d4a36')
        for j in (-1,1):
            box(j*.414,3.09,0,.7,.26,.268,'5d4532')
            box(j*.74,3.33,0,.213,.67,.235,'694c36')
    with place(name='TreeGrate'):
        for s in (-1,1):
            for i in range(8):
                box((i-3.5)*.194,.006,.546*s,.157,.012,.414,IRON)
                box((.411+.18*(i%2))*s,.006,(i//2-1.5)*.157,.146,.012,.14,IRON)


def fixtures(data,hit,add,far):
    # Keep the two central flows and both outer walking lanes clear.
    p=data['street']
    for i,x in enumerate(p['shops']):
        side=(-1,1)[i%2]
        angle=180 if side==1 else 0
        if i>=p['open_shops']:
            for j in (-1,1):
                kind=market.STOCK[i%len(market.STOCK)]
                add('Tray'+kind,x+3*j,1.135,side*2.86,angle)
                add('Badge'+kind,x+6.778*j,2.15,side*7.5,90*j)
        add('Recycle',x+7.56,0,side*6.13,angle)
        hit(x+7.56,side*6.13,1.2,.69,1.07)
        for j in (-1,1):add('Drain',x+j*6.76,.017,side*11.67,angle)
        if i%4==0 and x<1000:
            for n in range(2):
                bx=x+7.75+n*.955
                add('DeliveryBike',bx,0,side*9.47,angle)
                hit(bx,side*9.56,.728,1.966,1.4)
    # Broken at the corners of the two squares, where the paving pattern changes.
    for s in (-1,1):
        for a,b in ((7,652),(721,834),(903,p['length']-5)):
            for x in range(a+1,b,2):
                add('Paving',x,.023,s*12.34,0)
    with place(name='Walkway00'):
        # Small self-service parcel lockers beside the first two shop clusters.
        for x,s in ((37,1),(95,-1)):
            hit(x,9*s,3.25,1.02,2.42)
            if far:continue
            with place(x,0,s*9,180 if s==1 else 0):
                box(0,1.155,0,3.2,2.31,.85,'263744')
                for j in range(6):
                    for r in range(5):
                        u,v=(j-2.5)*.518,.262+.388*r
                        box(u,v,.447,.489,.355,.075,'dc8e34' if j!=2 else '397283')
                        box(u+.17,v,.494,.063,.041,.033,IVORY)
                box(-.26,1.416,.497,.422,.59,.076,'142635')
                box(-.26,1.43,.548,.347,.475,.044,'91d8d4','Rim')
                box(0,2.35,0,3.4,.121,1.23,'e3af54')
                lettering('自助取件',0,2.127,.452,1.66,.231,IVORY,'Light',px=14)
