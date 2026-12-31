"""The mission commander, who talks new players through the game over the radio. The head is around
0,-10. mood is calm, talk (the same with the mouth open) or alarm."""
from ink import *
from crew import L_
COAT=('#101a2e','#2c4468','#6a92c0'); GOLD=('#7a4a10','#f0b030','#ffe89a'); SKIN=('#4a2414','#b87448','#eeb488'); HAIR=('#5a6070','#c4cad4','#ffffff'); STEEL=('#20242e','#4a5464','#9aa8b8')
def commander(mood='calm'):
    al=mood=='alarm'; o=''
    # the uniform
    o+=form(curve([(-60,66),(-56,40),(-34,26),(34,26),(56,40),(60,66)]),COAT,11,3.4)
    for s in(-1,1): o+=form(poly([(s*36,29),(s*57,39),(s*59,49),(s*35,40)]),GOLD,3,2.6,hatch=False)
    o+=form(box(-15,12,30,26,4),SKIN,6,2.6)
    for s in(-1,1): o+=form(poly([(s*17,22),(s*27,30),(s*12,54),(0,42)]),COAT,3,2.8,hatch=False)
    o+=form(poly([(0,42),(6,49),(0,60),(-6,49)]),GOLD,2,2.4,hatch=False)
    # the head
    for s in(-1,1): o+=form(oval(s*31,-8,6,9),SKIN,3,2.6,hatch=False)
    o+=form(curve([(0,-46),(24,-40),(31,-18),(29,6),(17,25),(0,31),(-17,25),(-29,6),(-31,-18),(-24,-40)]),SKIN,8,3.4)
    # the beard, with the mouth in it
    b=curve([(-30,-6,1),(-22,2),(-13,5),(0,2),(13,5),(22,2),(30,-6,1),(29,12),(18,29),(0,36),(-18,29),(-29,12)])
    o+=form(b,HAIR,6,3)
    if mood=='calm': o+=ln([(-9,15),(0,16.5),(9,14)],[1,3.4,1])
    else:
        h=9 if al else 6.5; m=curve([(-10,12,1),(0,10.5),(10,12,1),(6,12+h),(-6,12+h)])
        o+=path(m,K,stroke=K,stroke_width=2.4)+clip(m,path(box(-8,9,16,4.6),'#fffaf0')+path(oval(0,14+h,7,4),'#c02850'))
    for s in(-1,1): o+=form(limb([(s*1,6),(s*9,6.5),(s*16,11)],[6,6,1.5]),HAIR,2,2.2,hatch=False) # moustache
    # nose, eyes and brows
    o+=ln([(3,-16),(6,-3),(-2,0)],[1,2.6,1])
    for s in(-1,1):
        x=s*12; y=-13; r=6.8 if al else 5.6
        e=curve([(x-7.5,y,1),(x,y-r),(x+7.5,y,1),(x,y+r*.72)])
        o+=path(e,'#fffaf0',stroke=K,stroke_width=2.4)+clip(e,path(oval(x-(0 if al else 1),y-.5,2.4 if al else 3.4),K))
        o+=L_((x-7,y+6.5),(x+5,y+7.5),1.5,'#5a2c18')
        i,out=((x-s*8,y-(8 if al else 9.5)),(x+s*9,y-(14 if al else 9)))
        o+=path(limb([i,((i[0]+out[0])/2,(i[1]+out[1])/2-1.5),out],[5.5,6.5,2.5]),HAIR[1],stroke=K,stroke_width=2.2)
    o+=L_((-6,-29),(7,-30),1.6,'#5a2c18')+(L_((-9,-34),(9,-35),1.6,'#5a2c18') if al else '')
    o+=path('M19 -29L15 -20M23 -4L19 3',stroke='#7a2c1c',stroke_width=2.2,stroke_linecap='round') # an old scar
    # hair, cropped short
    o+=form(curve([(-31,-12,1),(-34,-32),(-18,-50),(4,-53),(27,-45),(34,-28),(31,-12,1),(26,-29),(12,-38),(-8,-37),(-24,-30)]),HAIR,6,3.2)
    # the headset
    o+=form(limb([(-34,-12),(-34,-44),(0,-62),(34,-44),(34,-12)],[5,5,6,5,5]),STEEL,2,2.4,hatch=False)
    for s in(-1,1): o+=form(box(s*35-7,-20,14,24,5),STEEL,4,2.8)
    o+=path(oval(-35,-8,3.4),'#ff5a3a' if al else '#5ae0a8',stroke=K,stroke_width=1.8)
    o+=form(limb([(-35,3),(-33,20),(-19,25)],[3.4,3.4,3.4]),STEEL,1,2,hatch=False)+form(oval(-16,24,5.4,4),STEEL,2,2.4,hatch=False)
    return o
