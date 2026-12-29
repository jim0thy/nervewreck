"""The Trader, who sells from a backpack bigger than they are. The head is around 0,-20.
mood is calm, glad when you buy, or keen when you pay with your nerve."""
from ink import *
from crew import L_
COAT=('#2a1c4a','#5a4290','#a58ae0'); STEEL=('#20242e','#4a5464','#9aa8b8'); RED=('#6a1218','#c8302a','#ff8a5a'); GOLD=('#7a4a10','#f0a828','#ffe48a'); WOOD=('#3c2412','#8a5628','#d89a54')
def lens(x,mood,side):
    o=form(oval(x,-22,23,23),STEEL,5,3.2)+path(oval(x,-22,16.5,16.5),'#ffd02e' if mood!='keen' else '#ff5a2a',stroke=K,stroke_width=3)
    c=oval(x,-22,15,15)
    if mood=='glad': return o+clip(c,path(poly([(x-20,-42),(x+20,-42),(x+20,-24),(x-20,-24)]),'#8a5a10',opacity=.55))+path(f'M{x-10} -17Q{x} -32 {x+10} -17',stroke=K,stroke_width=5,stroke_linecap='round')
    r=5.5 if mood=='calm' else 3
    return o+clip(c,path(oval(x,-15,15,8),'#fffaf0',opacity=.28)+path(oval(x+(2 if mood=='calm' else 0),-21,r,r*1.25),K)+path(poly([(x-15,-34),(x-4,-37),(x-14,-20)]),'#fffaf0',opacity=.75))+(L_((x-side*18,-43),(x+side*14,-(36 if mood=='calm' else 31)),5) if mood!='glad' else '')
def trader(mood='calm'):
    o=''
    # what is on the backpack
    for x,y,a in((-86,-58,-18),(80,-66,16)): o+=g(form(box(-9,-34,18,70,4),WOOD,4,3)+form(box(-14,-46,28,16,3),STEEL,4,3),f'translate({x} {y}) rotate({a})')
    o+=form(curve([(-88,120),(-98,10),(-78,-62),(0,-88),(78,-62),(98,10),(88,120)]),('#241a14','#6a4a2c','#b08a54'),16,4)
    for y in(-34,24): o+=path(f'M-96 {y}Q0 {y-22} 96 {y}',stroke=K,stroke_width=7)+path(f'M-96 {y}Q0 {y-22} 96 {y}',stroke='#c89a4a',stroke_width=2.6)
    o+=form(limb([(-92,-20),(-106,14),(-98,44)],[3,3,3]),STEEL,1,2,hatch=False)+form(oval(-98,60,15,17),GOLD,5,3)+path(oval(-98,60,7,9),'#fffaf0')
    o+=form(limb([(92,-10),(106,20),(104,36)],[3,3,3]),STEEL,1,2,hatch=False)+form(box(88,36,32,24,4),RED,5,3)+path('M100 42h8v4h4v7h-4v4h-8v-4h-4v-7h4z','#fffaf0')
    # the coat
    o+=form(curve([(-84,120),(-74,58),(-40,30),(40,30),(74,58),(84,120)]),COAT,14,4)
    o+=form(box(-58,78,30,24,3),COAT,4,2.6)+path('M-58 86H-28',stroke=K,stroke_width=2.4)+form(box(30,76,28,28,3),GOLD,5,2.6)+path('M34 80L54 100M54 80L34 100',stroke=K,stroke_width=2)
    o+=path('M0 60V120',stroke=K,stroke_width=3.4)
    # the hood, and the dark in it
    o+=form(curve([(0,-104,1),(38,-82),(62,-30),(56,24),(0,48),(-56,24),(-62,-30),(-38,-82)]),COAT,13,4)
    o+=path(curve([(0,-72),(36,-58),(46,-20),(38,20),(0,34),(-38,20),(-46,-20),(-36,-58)]),K)
    o+=lens(-20,mood,-1)+lens(20,mood,1)+form(box(-6,-26,12,8,3),STEEL,2,2.4,hatch=False)
    # the breather
    for s in(-1,1): o+=form(limb([(s*12,14),(s*34,20),(s*42,30)],[9,9,9]),STEEL,3,2.6,hatch=False)+form(oval(s*42,30,12,12),RED,4,3)+path(oval(s*42,30,4,4),K)
    o+=form(curve([(-19,2),(19,2),(16,24),(0,32),(-16,24)]),STEEL,5,3)+''.join(path(f'M{x} 9V24',stroke=K,stroke_width=3,stroke_linecap='round') for x in(-8,0,8))
    # the scarf
    o+=form(curve([(-52,34),(0,50),(52,34),(56,54),(0,72),(-56,54)]),RED,7,3.4)+ln([(-40,48),(-14,58),(10,58)],[.6,3,.6])+form(poly([(24,58),(44,54),(54,98),(42,94),(34,104)]),RED,5,3)
    return o
