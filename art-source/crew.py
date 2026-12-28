"""The crew, head and shoulders. The head is around 0,-10. mood is how frightened they are: 0 calm,
1 uneasy, 2 terrified, 3 broken. The Android is always 0."""
from ink import *
SUIT=dict(Marine=('#7a1c14','#e2452a','#ff9a5a'),Medic=('#1c6a5c','#62c2a4','#d4f6e0'),Engineer=('#8a4a10','#f0a828','#ffe48a'),Android=('#2a2f6a','#7c8ae0','#dfe6ff'))
def eye(x,y,r,mood,side,lid):
    """An eye behind the glass. It widens and its pupil shrinks as fear grows; lid is the colour round it."""
    if mood==3: # nobody is looking out of it any more
        return path(oval(x,y,r*1.5),'#fffaf0',opacity=.16)+path(oval(x,y,r*(1.05 if side>0 else .75),r*(.8 if side>0 else 1.05)),'#fffaf0',stroke=K,stroke_width=2.2)
    q=(.8,1,1.2)[mood]*r
    o=path(oval(x,y,q),'#fffaf0',stroke=K,stroke_width=2.2)+path(oval(x-side*q*.1+(q*.25 if mood==1 else 0),y+(q*.1 if mood==0 else 0),(.52,.42,.2)[mood]*q),K)
    if mood==0: o+=path(poly([(x-q*1.4,y-q*1.5),(x+q*1.4,y-q*1.5),(x+q*1.4,y-q*(.2 if side<0 else .75)),(x-q*1.4,y-q*(.75 if side<0 else .2))]),lid)+L_((x-q*1.2,y-q*(.75 if side<0 else .2)),(x+q*1.2,y-q*(.2 if side<0 else .75)),2.4)
    else:
        h=(0,1.3,1.35)[mood]*q; t=(0,.35,.6)[mood]*q # the brows go up in the middle
        o+=L_((x-side*q*.9,y-h-t*.5),(x+side*q*.9,y-h+t*.6),2.6)+(L_((x-q*.8,y+q*1.35),(x+q*.7,y+q*1.42),1.7) if mood==2 else '')
    return o
def L_(a,b,w,c=K): return path(f'M{f(a[0])} {f(a[1])}L{f(b[0])} {f(b[1])}',stroke=c,stroke_width=w,stroke_linecap='round')
def sweat(x,y,k=1): return path(f'M{f(x)} {f(y-7*k)}Q{f(x+5*k)} {f(y+1*k)} {f(x)} {f(y+4*k)}Q{f(x-5*k)} {f(y+1*k)} {f(x)} {f(y-7*k)}Z','#bff0ff',stroke=K,stroke_width=2)
def crack(x,y,arms,c='#ffffff'):
    """Broken glass: jagged lines from one point."""
    d=''
    for a,n in arms:
        px,py=x,y; d+=f'M{f(px)} {f(py)}'
        for i in range(3):
            b=a+(.45 if i%2 else -.35); px+=math.cos(b)*n/3; py+=math.sin(b)*n/3; d+=f'L{f(px)} {f(py)}'
    return path(d,stroke=K,stroke_width=4.4,stroke_linejoin='round',stroke_linecap='round')+path(d,stroke=c,stroke_width=1.7,stroke_linejoin='round',stroke_linecap='round')
def fear(who,mood):
    """What shows behind and on the glass."""
    o=''
    if who=='Marine':
        v=curve([(-24,-12,1),(24,-12,1),(21,2),(0,5),(-21,2)]) if mood==0 else curve([(-25,-19,1),(25,-19,1),(23,4),(0,9),(-23,4)])
        o+=form(v,('#a8481a','#ff9a3a','#ffd66a') if mood<3 else ('#3a1410','#7a2c1c','#b0502a'),4,3,hatch=False)+clip(v,''.join(eye(s*11,-4.5 if mood==0 else -5,7,mood,s,'#ff9a3a') for s in(-1,1)))
        if mood==2: o+=clip(v,path(oval(-3,12,24,9),'#fff6d0',opacity=.55))+crack(25,-19,[(2.75,13),(1.75,15)])
        if mood==3: o+=crack(0,-12,[(-.4,26),(.9,24),(2.3,24),(3.5,26)])
        if mood in(1,2): o+=sweat(-29,2,1.1)
        if mood==2: o+=sweat(30,-22,1.1)
    if who=='Medic':
        v=curve([(-24,-20),(0,-32),(24,-20),(25,0),(0,12),(-25,0)])
        o+=form(v,('#103a4a','#1c7488','#5cd2dc') if mood<3 else ('#0a1c26','#14404e','#2c6a78'),8,3)+clip(v,''.join(eye(s*10,-11,7.4,mood,s,'#1c7488') for s in(-1,1))+(path('M-5 4Q0 1 5 4',stroke=K,stroke_width=2.6,stroke_linecap='round') if mood<2 else path(oval(0,5,(0,0,5,6)[mood],(0,0,4,6)[mood]),K)))
        if mood<2: o+=path('M-16 -22Q-8 -28 1 -28',stroke='#f0ffff',stroke_width=3,stroke_linecap='round')
        if mood==2: o+=clip(v,path(oval(-3,13,24,7),'#d4f6e0',opacity=.55))+crack(24,-22,[(3.5,15),(1.75,15)])
        if mood==3: o+=crack(1,-19,[(-.3,26),(.9,30),(2.2,30),(3.5,24)])
        if mood in(1,2): o+=clip(v,sweat(-19,-14,.9))
        if mood==2: o+=clip(v,sweat(20,-8,.9))
    if who=='Engineer':
        dk=('#20242e','#4a5464','#8a98a8')
        o+=form(curve([(-24,-10,1),(24,-10,1),(21,9),(0,14),(-21,9)]),dk,5,2.8)
        for s in(-1,1): o+=path(oval(s*10.5,0,(8,8.6,9.6,9.6)[mood]),'#ffd66a' if mood<3 else '#8a6a2a',stroke=K,stroke_width=2.6)+clip(oval(s*10.5,0,(7,7.6,8.6,8.6)[mood]),eye(s*10.5,.5,(6.2,6,6.2,6.4)[mood],mood,s,'#ffd66a'))
        if mood==2: o+=crack(20,-7,[(3,9),(1.7,12)])
        if mood==3: o+=crack(17,-7,[(1.1,15),(2.4,14)])+crack(-5,8,[(3.6,15),(2.6,10)])
        if mood in(1,2): o+=sweat(-27,8,1.1)
        if mood==2: o+=sweat(28,2,1.1)
    return o
def crew(who,mood=0):
    c=SUIT[who]; dk=('#20242e','#4a5464','#8a98a8'); o=''
    o+=form(curve([(-54,64),(-50,30),(-30,14),(30,14),(50,30),(54,64)]),c,12,3.4)
    o+=form(box(-20,34,40,30,5),dk,6,2.6)+form(limb([(-20,8),(0,18),(20,8)],[10,13,10]),dk,3,2.4,hatch=False)
    if who=='Marine':
        o+=form(curve([(0,-40),(27,-32),(34,-6),(28,14),(0,20),(-28,14),(-34,-6),(-27,-32)]),c,10,3.4)+fear(who,mood)
        o+=form(box(-5,-45,10,16,3),c,3,2.4,hatch=False)+form(limb([(40,52),(48,-10),(52,-44)],[9,8,5]),dk,3,2.4,hatch=False)
    if who=='Medic':
        o+=form(oval(0,-12,33,33),c,9,3.4)+fear(who,mood)
        o+=path('M-4 40h8v6h6v8h-6v6h-8v-6h-6v-8h6z','#f6f0d6')
    if who=='Engineer':
        o+=form(oval(0,-6,28,27),c,8,3.2)+fear(who,mood)
        o+=form(curve([(-40,-12,1),(-26,-16),(-22,-36),(0,-44),(22,-36),(26,-16),(40,-12,1),(0,-8)]),c,8,3.4)+form(limb([(-46,56),(-50,0),(-52,-30)],[8,8,8]),dk,3,2.4,hatch=False)+form('M-62 -50L-58 -30L-46 -30L-42 -50L-49 -42L-55 -42Z',dk,3,2.4,hatch=False)
    if who=='Android':
        pl=('#5a6480','#dfe4ee','#ffffff')
        o+=form(curve([(0,-46),(25,-40),(33,-16),(30,8),(17,24),(0,28),(-17,24),(-30,8),(-33,-16),(-25,-40)]),pl,10,3.4)
        for t in(-1,1): o+=form(oval(t*33,-8,6,11),dk,3,2.6,hatch=False)+ln([(t*8,8),(t*13,16),(t*12,24)],[.6,2.2,.6])
        o+=form(curve([(-25,-17,1),(25,-17,1),(22,-1),(0,3),(-22,-1)]),('#101430','#1c2350',None),4,3,hatch=False)+path(box(-17,-11.5,34,5.5,2.5),'#7af0ff')+path(box(-3,-45,6,24),c[1],stroke=K,stroke_width=2.4)
        o+=ln([(-7,14),(0,15),(7,14)],[1,2.4,1])
    return o
