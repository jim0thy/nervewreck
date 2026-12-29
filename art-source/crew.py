"""The crew, head and shoulders. The head is around 0,-10. mood is how frightened they are: 0 calm,
1 uneasy, 2 terrified, 3 broken. The Android is always 0."""
from ink import *
SUIT=dict(Marine=('#7a1c14','#e2452a','#ff9a5a'),Medic=('#1c6a5c','#62c2a4','#d4f6e0'),Engineer=('#8a4a10','#f0a828','#ffe48a'),Android=('#2a2f6a','#7c8ae0','#dfe6ff'))
# the second suits, earned by beating the game
SECOND=dict(Marine=('#08080e','#343848','#9a9cb0'),Medic=('#8a6a08','#f0d02a','#fff6b0'),Engineer=('#0e2c5a','#3a7cc8','#b0dcff'),Android=('#4a0c10','#c02a2a','#ff8a7a'))
TRIM=dict(Marine=('#8a5410','#ffc62e','#fff2a8'),Medic=('#20242e','#4a5464','#8a98a8'),Engineer=('#7a4a10','#e0a040','#ffe0a0'))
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
def crew(who,mood=0,second=False):
    c=(SECOND if second else SUIT)[who]; dk=('#20242e','#4a5464','#8a98a8'); o=''; tr=TRIM.get(who,c) if second else c
    o+=form(curve([(-54,64),(-50,30),(-30,14),(30,14),(50,30),(54,64)]),c,12,3.4)
    o+=form(box(-20,34,40,30,5),dk,6,2.6)+form(limb([(-20,8),(0,18),(20,8)],[10,13,10]),dk,3,2.4,hatch=False)
    if who=='Marine':
        o+=form(curve([(0,-40),(27,-32),(34,-6),(28,14),(0,20),(-28,14),(-34,-6),(-27,-32)]),c,10,3.4)+fear(who,mood)
        o+=form(box(-5,-45,10,16,3),tr,3,2.4,hatch=False)+form(limb([(40,52),(48,-10),(52,-44)],[9,8,5]),dk,3,2.4,hatch=False)
    if who=='Medic':
        o+=form(oval(0,-12,33,33),c,9,3.4)+fear(who,mood)
        o+=path('M-4 40h8v6h6v8h-6v6h-8v-6h-6v-8h6z','#f6f0d6')
        if second: o+=''.join(clip(curve([(-54,64),(-50,30),(-30,14),(30,14),(50,30),(54,64)]),path(poly([(x,64),(x+8,64),(x+20,20),(x+12,20)]),K)) for x in(-58,-44,-30,24,38))
    if who=='Engineer':
        o+=form(oval(0,-6,28,27),c,8,3.2)+fear(who,mood)
        o+=form(curve([(-40,-12,1),(-26,-16),(-22,-36),(0,-44),(22,-36),(26,-16),(40,-12,1),(0,-8)]),tr,8,3.4)+form(limb([(-46,56),(-50,0),(-52,-30)],[8,8,8]),dk,3,2.4,hatch=False)+form('M-62 -50L-58 -30L-46 -30L-42 -50L-49 -42L-55 -42Z',dk,3,2.4,hatch=False)
    if who=='Android':
        pl=('#0a0a10','#2c2e3a','#7a7e90') if second else ('#5a6480','#dfe4ee','#ffffff')
        o+=form(curve([(0,-46),(25,-40),(33,-16),(30,8),(17,24),(0,28),(-17,24),(-30,8),(-33,-16),(-25,-40)]),pl,10,3.4)
        for t in(-1,1): o+=form(oval(t*33,-8,6,11),dk,3,2.6,hatch=False)+ln([(t*8,8),(t*13,16),(t*12,24)],[.6,2.2,.6])
        o+=form(curve([(-25,-17,1),(25,-17,1),(22,-1),(0,3),(-22,-1)]),('#101430','#1c2350',None),4,3,hatch=False)+path(box(-17,-11.5,34,5.5,2.5),'#ff4a3a' if second else '#7af0ff')+path(box(-3,-45,6,24),c[1],stroke=K,stroke_width=2.4)
        o+=ln([(-7,14),(0,15),(7,14)],[1,2.4,1])
    return o

# ---- the moment someone breaks, as a full page of 600 by 760. The middle 350 always shows.
def hand(x,y,a,c,spread=.3,ln_=34,z=1.,n=4):
    """A gloved hand, its fingers pointing the way of a, in degrees."""
    r=math.radians(a); o=''
    for i in range(n):
        b=r+(i-(n-1)/2)*spread; L=ln_*(1-.1*abs(i-(n-1)/2)); o+=form(limb([(x+math.cos(b)*5,y+math.sin(b)*5),(x+math.cos(b)*L*.6,y+math.sin(b)*L*.6),(x+math.cos(b)*L*.92,y+math.sin(b)*L*.92),(x+math.cos(b)*L,y+math.sin(b)*L)],[9,8.6,8,3.4]),c,2.6,2,hatch=False)+path(limb([(x+math.cos(b-.08)*L*.52,y+math.sin(b-.08)*L*.52),(x+math.cos(b+.1)*L*.52,y+math.sin(b+.1)*L*.52)],[1.4,1.4]),K)
    return g(o+form(oval(x,y,12.5,11.5),c,3.4,2.2),'')
def shards(pts,c):
    R=random.Random(5); o=''
    for x,y,z in pts: p=[(x+math.cos(a+R.uniform(-.4,.4))*z*R.uniform(.6,1.2),y+math.sin(a+R.uniform(-.4,.4))*z*R.uniform(.6,1.2)) for a in(0,1.6,3.4)]; o+=path(poly(p),c,stroke=K,stroke_width=2.4,stroke_linejoin='round')
    return o
def shout(x,y,t,size,a,fill='#ffd02e'):
    return g(text(0,0,t,size,K,'Bangers',stroke=K,stroke_width=size*.2,stroke_linejoin='round')+text(0,0,t,size,fill,'Bangers'),f'translate({x} {y}) rotate({a})')
def snap(who,second=False):
    c=(SECOND if second else SUIT)[who]; tr=TRIM[who] if second else c; dk=('#20242e','#4a5464','#8a98a8'); sk=('#4a2430','#d89a80','#ffe0c8')
    low=(K,c[0],c[1]) # lit from in front, so that only the face stands out
    back,ray=dict(Marine=('#d8281a','#5a0a0a'),Medic=('#2aa08a','#0a3a3a'),Engineer=('#f08a18','#6a2408'))[who]
    b=path(box(0,0,600,760),back)+burstrays(300,320,ray,30,150,7)+burstrays(300,320,K,17,230,3)
    o=form(curve([(-110,150),(-88,52),(-54,34),(-28,22),(28,22),(54,34),(88,52),(110,150)]),low,16,2.8)+form(poly([(-46,34),(-30,28),(-16,150),(-40,150)]),('#08080c','#262a34','#4a5464'),4,2.4)+form(poly([(46,34),(30,28),(16,150),(40,150)]),('#08080c','#262a34','#4a5464'),4,2.4)+form(box(-40,66,80,13,2),('#08080c','#262a34','#4a5464'),4,2.4)+form(limb([(-20,12),(0,24),(20,12)],[12,16,12]),dk,3,2.4,hatch=False)
    if who=='Marine':
        b+=shout(204,120,'RA',108,-12)+shout(386,126,'AH!',108,9)
        for s in(-1,1): o+=form(limb([(s*66,74),(s*88,40),(s*74,2),(s*50,-14)],[27,25,19,15]),low,6,3)
        o+=form(curve([(0,-42),(27,-34),(35,-6),(32,20),(20,36),(0,40),(-20,36),(-32,20),(-35,-6),(-27,-34)]),c,10,3.4)
        v=curve([(-27,-20,1),(27,-20,1),(25,2),(0,7),(-25,2)]); o+=form(v,('#3a1410','#8a2c1a','#c0502a'),4,3,hatch=False)+clip(v,path(oval(-11,-7,14,11)+oval(11,-7,14,11),K,opacity=.55)+eye(-11,-7,8,2,-1,c[1])+eye(11,-7,8,2,1,c[1]))
        o+=crack(3,-14,[(-.4,26),(.9,16),(2.3,20),(3.5,28)])
        m=curve([(-21,10,1),(0,5),(21,10,1),(17,30),(0,37),(-17,30)]); o+=path(m,K,stroke=K,stroke_width=3)+clip(m,path(oval(0,35,13,9),'#c02850')+''.join(path(box(x,5,5.4,7.4,1.4),'#fffaf0',stroke=K,stroke_width=1) for x in(-17,-11.4,-5.8,-.2,5.4,11))+''.join(path(box(x,30,5.2,8,1.4),'#fffaf0',stroke=K,stroke_width=1) for x in(-11,-5.5,0,5.5)))
        o+=form(box(-5,-47,10,16,3),tr,3,2.4,hatch=False)
        o+=hand(-46,-17,-32,dk,.27,30)+hand(46,-17,212,dk,.27,30)
        o+=shards([(-46,30,8),(48,28,9),(-34,48,6),(38,50,7),(58,2,5),(-62,-34,6),(60,-40,7)],'#ff9a5a')
        t='rotate(-7)'
    if who=='Medic':
        b+=shout(208,124,'NO',112,-14,'#fffaf0')+shout(392,120,'NO',104,12,'#fffaf0')+shout(96,250,'NO',90,-8,'#fffaf0')+shout(516,240,'NO',90,10,'#fffaf0')
        o+=form(oval(0,-10,38,39),c,10,3.4)
        v=curve([(-29,-20),(0,-38),(29,-20),(30,2),(0,25),(-30,2)]); o+=form(v,('#0a1c26','#1a5a6a','#3a9aa8'),8,3)+clip(v,path(oval(-11,-13,15,13)+oval(11,-13,15,13),K,opacity=.55)+eye(-11,-13,9,2,-1,'#1c7488')+eye(11,-13,9,2,1,'#1c7488')+path(oval(0,11,8,11),K,stroke=K,stroke_width=2)+path(oval(0,17,5,4.4),'#c02850')+path(oval(0,20,30,8),'#d4f6e0',opacity=.35)+path('M-6 1h12v2.6h-12z','#fffaf0'))
        o+=crack(2,-30,[(.6,30),(1.5,18),(2.6,32),(3.6,18)])+sweat(-40,-34,1.2)+sweat(42,-30,1.2)+sweat(48,-14,1)
        for s in(-1,1): o+=form(limb([(s*66,110),(s*72,74),(s*58,46),(s*40,26)],[26,23,18,15]),low,6,3)
        o+=hand(-37,20,-96,dk,.27,34)+hand(37,20,-84,dk,.27,34)
        t='rotate(5)'
    if who=='Engineer':
        b+=shout(212,104,'HA',104,-14)+shout(92,210,'HA',80,-8)+shout(512,250,'HA',90,10)
        for s in(-1,1): o+=form(limb([(s*66,74),(s*90,46),(s*76,20),(s*50,14)],[27,24,19,15]),low,6,3)
        o+=''.join(form(limb([(math.cos(a)*18,-14+math.sin(a)*16),(math.cos(a)*30,-12+math.sin(a)*32),(math.cos(a+.12)*38,-10+math.sin(a+.12)*(47 if i%2 else 40))],[10,7,.5]),('#2a1408','#7a3c18','#c0703a'),3,2.6,hatch=False) for i,a in enumerate([math.radians(v) for v in range(-165,-10,19)]))
        o+=form(curve([(0,-34),(26,-26),(31,-2),(27,22),(14,38),(0,42),(-14,38),(-27,22),(-31,-2),(-26,-26)]),sk,9,3.4)
        o+=form(curve([(-31,-12,1),(31,-12,1),(29,4),(0,7),(-29,4)]),dk,5,2.8)
        for s,big in((-1,11.4),(1,10)): o+=path(oval(s*12.5,-3,big),'#ffd66a',stroke=K,stroke_width=3)+path(oval(s*12.5,-3,big*.72),'#fffaf0',stroke=K,stroke_width=2)+path(oval(s*12.5+s*2,-5,1.9),K)
        o+=crack(16,-9,[(1.1,15),(2.4,14),(-.6,12)])+crack(-15,3,[(3.6,14),(2.2,10),(-1.2,10)])
        m=curve([(-20,13,1),(0,17),(20,13,1),(15,30),(0,36),(-15,30)]); o+=path(m,'#fffaf0',stroke=K,stroke_width=3)+clip(m,path('M-22 24Q0 29 22 24',stroke=K,stroke_width=2.2)+''.join(path(f'M{x} 8V40',stroke=K,stroke_width=1.6) for x in(-14,-8.4,-2.8,2.8,8.4,14)))
        o+=hand(-43,16,-62,dk,.27,27)+hand(43,16,-118,dk,.27,27)
        o+=g(form(curve([(-40,-12,1),(-26,-16),(-22,-36),(0,-44),(22,-36),(26,-16),(40,-12,1),(0,-8)]),tr,8,3.4),'translate(18 -52) rotate(22) scale(.8)')
        o+=g(form('M-4 26V-8Q-14 -12 -12 -26L-5 -19H5L12 -26Q14 -12 4 -8V26Z',dk,4,3),'translate(-64 -4) rotate(-30) scale(.6)')
        o+=''.join(form(poly([(x+math.cos(k*math.pi/3)*5,y+math.sin(k*math.pi/3)*5) for k in range(6)]),dk,1.6,2.2,hatch=False) for x,y in((-34,-52),(48,-66),(60,-14)))
        t='rotate(-4)'
    return b+g(g(o,t),'translate(300 338) scale(3.75)')
