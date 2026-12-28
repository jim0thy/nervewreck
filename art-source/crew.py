"""The crew, head and shoulders. The head is around 0,-10."""
from ink import *
SUIT=dict(Marine=('#7a1c14','#e2452a','#ff9a5a'),Medic=('#1c6a5c','#62c2a4','#d4f6e0'),Engineer=('#8a4a10','#f0a828','#ffe48a'),Android=('#2a2f6a','#7c8ae0','#dfe6ff'))
def crew(who):
    c=SUIT[who]; dk=('#20242e','#4a5464','#8a98a8'); o=''
    o+=form(curve([(-54,64),(-50,30),(-30,14),(30,14),(50,30),(54,64)]),c,12,3.4)
    o+=form(box(-20,34,40,30,5),dk,6,2.6)+form(limb([(-20,8),(0,18),(20,8)],[10,13,10]),dk,3,2.4,hatch=False)
    if who=='Marine':
        o+=form(curve([(0,-40),(27,-32),(34,-6),(28,14),(0,20),(-28,14),(-34,-6),(-27,-32)]),c,10,3.4)+form(curve([(-24,-12,1),(24,-12,1),(21,2),(0,5),(-21,2)]),('#ff9a3a','#ffd66a','#fff6d0'),4,3,hatch=False)
        o+=form(box(-5,-45,10,16,3),c,3,2.4,hatch=False)+form(limb([(40,52),(48,-10),(52,-44)],[9,8,5]),dk,3,2.4,hatch=False)
    if who=='Medic':
        o+=form(oval(0,-12,33,33),c,9,3.4)+form(curve([(-24,-20),(0,-32),(24,-20),(25,0),(0,12),(-25,0)]),('#103a4a','#1c7488','#5cd2dc'),8,3)+path('M-16 -20Q-8 -27 2 -27',stroke='#f0ffff',stroke_width=3,stroke_linecap='round')
        o+=path('M-4 40h8v6h6v8h-6v6h-8v-6h-6v-8h6z','#f6f0d6')
    if who=='Engineer':
        o+=form(oval(0,-6,28,27),c,8,3.2)+form(curve([(-22,-8,1),(22,-8,1),(20,8),(0,12),(-20,8)]),dk,5,2.8)+''.join(path(oval(s*10,0,6.5),'#ffd66a',stroke=K,stroke_width=2.4) for s in(-1,1))
        o+=form(curve([(-40,-12,1),(-26,-16),(-22,-36),(0,-44),(22,-36),(26,-16),(40,-12,1),(0,-8)]),c,8,3.4)+form(limb([(-46,56),(-50,0),(-52,-30)],[8,8,8]),dk,3,2.4,hatch=False)+form('M-62 -50L-58 -30L-46 -30L-42 -50L-49 -42L-55 -42Z',dk,3,2.4,hatch=False)
    if who=='Android':
        pl=('#5a6480','#dfe4ee','#ffffff')
        o+=form(curve([(0,-46),(25,-40),(33,-16),(30,8),(17,24),(0,28),(-17,24),(-30,8),(-33,-16),(-25,-40)]),pl,10,3.4)
        for t in(-1,1): o+=form(oval(t*33,-8,6,11),dk,3,2.6,hatch=False)+ln([(t*8,8),(t*13,16),(t*12,24)],[.6,2.2,.6])
        o+=form(curve([(-25,-17,1),(25,-17,1),(22,-1),(0,3),(-22,-1)]),('#101430','#1c2350',None),4,3,hatch=False)+path(box(-17,-11.5,34,5.5,2.5),'#7af0ff')+path(box(-3,-45,6,24),c[1],stroke=K,stroke_width=2.4)
        o+=ln([(-7,14),(0,15),(7,14)],[1,2.4,1])
    return o
