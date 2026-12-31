"""The opening and the title screen: the sky, the ship from the side, what is waiting, and the lettering."""
from ink import *
from scenes import st

def sky():
    """600 by 600. Stars, and the edge of a planet along the bottom."""
    R=random.Random(11); o=path(box(0,0,600,600),'#0a0b16')
    for c,p in(('#12152a',[(-20,150),(140,90),(330,170),(620,60),(620,240),(380,300),(180,230),(-20,330)]),('#181a36',[(-20,200),(150,140),(330,210),(620,110),(620,190),(380,250),(180,190),(-20,270)])): o+=path(curve(p),c)
    for _ in range(150):
        x,y=R.uniform(0,600),R.uniform(0,520); o+=path(oval(x,y,R.choice((.7,.9,1.3,2))),R.choice(('#fffaf0','#fffaf0','#8fb0ba','#ffd66a')),opacity=.9)
    for x,y in((92,84),(498,204),(236,40)): o+=path(poly([(x,y-9),(x+1.6,y-1.6),(x+9,y),(x+1.6,y+1.6),(x,y+9),(x-1.6,y+1.6),(x-9,y),(x-1.6,y-1.6)]),'#fffaf0')
    d=oval(330,860,430); o+=form(d,('#0f2c38','#1f5a66','#4a9aa0'),26,5)
    o+=clip(d,''.join(path(limb([(-60,y+40),(180,y-16),(330,y-24),(520,y-10),(760,y+50)],[2,w,w*.5,w,2]),K,opacity=.3) for y,w in((478,9),(506,17),(548,12),(584,20))))
    return o

def ship():
    """480 by 200, nose to the right. Dark windows but for one, and a hole in its side."""
    c=('#26323e','#566a7a','#a9c0c8'); dk=('#181c26','#39424f','#6a7888'); red=('#4a1218','#9c2a30','#e06a5a'); o=''
    for y,h in((62,30),(100,38),(140,28)): o+=form(poly([(44,y-h/2),(12,y-h/2-6),(12,y+h/2+6),(44,y+h/2)]),dk,5,3.4)
    o+=form(curve([(96,58,1),(132,14,1),(214,14,1),(240,58,1)],t=.5),dk,8,3.6)+form(box(150,2,8,16),dk,2,2.6,hatch=False)+st('M154 2V-20M146 -12H162',2.6,1)
    o+=form(curve([(110,150,1),(92,188,1),(196,188,1),(232,150,1)],t=.5),dk,8,3.6)
    hull=curve([(38,48,1),(250,48,1),(300,62,1),(388,66,1),(446,86),(462,106),(440,126),(380,142,1),(296,144,1),(246,156,1),(38,156,1)],t=.6)
    o+=form(hull,c,16,4.6)
    i=''.join(st(f'M{x} 40V170',2.6,.35) for x in(84,136,188,250,300,346,388))+st('M30 102H300',2.6,.3)+path(box(30,116,226,13),red[1])+path(box(30,116,226,13),'none',stroke=K,stroke_width=2.6)
    R=random.Random(4)
    for _ in range(18): i+=path(box(R.uniform(44,410),R.uniform(56,146),R.uniform(8,24),R.uniform(3,7)),K,opacity=.24)
    for x in(58,74,102,118,154,170,206,222): i+=path(box(x-5,76,10,10,2),'#0a0b16',stroke=K,stroke_width=2.4)
    i+=path(box(165,76,10,10,2),'#ffd66a',stroke=K,stroke_width=2.4)
    o+=clip(hull,i)+form(curve([(398,82,1),(438,92),(448,104),(396,104,1)],t=.6),('#0c2430','#143c4c','#2f7a8a'),5,3,hatch=False)
    p=[(322+math.cos(a)*r,104+math.sin(a)*r*.8) for a,r in((2*math.pi*k/14,(29 if k%2 else 17)*R.uniform(.88,1.12)) for k in range(14))]
    o+=path(poly(p),'#07080f',stroke=K,stroke_width=5)
    for k in range(1,14,4): x,y=p[k]; o+=path(poly([(x-3,y-3),(x+4,y),(x-(x-322)*.4,y-(y-104)*.4)]),c[1],stroke=K,stroke_width=2)
    for x,y,a,z in((336,34,20,1),(362,18,70,.7),(306,18,-20,.8),(386,40,0,.5)): o+=g(path(poly([(-9,-5),(4,-8),(10,2),(-3,7)]),c[1],stroke=K,stroke_width=2.6),f'translate({x} {y}) rotate({a}) scale({z})')
    return o+st(hull,4.6,1)

def eyes():
    """Only what shines in the dark, in the same place as on the Stalker's own picture."""
    o=''
    for s in(-1,1): o+=path(curve([(s*11,-4,1),(s*27,-15,1),(s*23,-5)]),'#ffe27a')+path(oval(s*19.5,-8,1.7,3.2),K)
    return o

LETTERS=[('N',0),('E',-2),('R',1),('V',-1),('E',2),('W',-2),('R',2),('E',-3),('C',3),('K',-4)]
def logo():
    """1000 by 230. Steady at the start and coming apart by the end, in the colours of the panic meter."""
    W=[104,86,100,98,94,138,102,88,104,104]; cols=['#fffaf0']*5+['#ffe48a','#ffc62e','#ff9a4a','#ff6a2c','#ff3b22']; o=''; x=36; at=[]
    for n,((ch,a),w) in enumerate(zip(LETTERS,W)):
        q=n/9; at.append((x+w/2,184+(10*q*(1 if n%2 else -1) if n>4 else 0),a*(1+q*.8),1+.16*q)); x+=w+3
    k=936/(x-36)
    def every(f_): return g(''.join(g(f_(ch,n),f'translate({f(cx)} {f(y)}) rotate({f(a)}) scale({f(z)})') for n,((ch,_),(cx,y,a,z)) in enumerate(zip(LETTERS,at))),f'translate({f(36-36*k)} {f(184-184*k)}) scale({f(k)})')
    T=lambda fill,**kw: (lambda ch,n: text(0,0,ch,196,fill(n),'Bangers',**kw))
    line=dict(stroke_linejoin='round',paint_order='stroke')
    o+=g(every(T(lambda n:K,stroke=K,stroke_width=34,**line)),'translate(9 11)')
    o+=g(every(T(lambda n:'#d42222',stroke='#d42222',stroke_width=9,**line)),'translate(8 9)')
    o+=every(T(lambda n:K,stroke=K,stroke_width=15,**line))+every(T(lambda n:cols[n]))
    return o

TITLE=dict(sky=(sky,(0,0,600,600),2.4),ship=(ship,(0,-26,480,230),3),eyes=(eyes,(-140,-128,280,390),2.6),logo=(logo,(0,0,1006,230),1.4))
# The iPhone launch screen. Square, with room at the sides, because iOS fits the whole picture to the screen.
LAUNCH=(logo,(-115,-510,1260,1260),1)
