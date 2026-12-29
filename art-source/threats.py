"""Every creature, seen from the chest up. The face is around 0,0. The ordinary ones have two more
poses: hit, as they strike, and hurt, as they are struck."""
from ink import *
def by(pose,idle,hit,hurt): return {'':idle,'hit':hit,'hurt':hurt}[pose]
def shut(x,y,r,s,c='#fffaf0'):
    """An eye squeezed shut. s is the side it is on."""
    p=[(x-s*r*1.15,y+r*.55),(x-s*r*.1,y+r*.05),(x+s*r*1.15,y-r*.75)]
    return path(limb(p,[r*.7,r*1.5,r*.7]),K)+path(limb(p,[.6,r*.5,.6]),c)
def stalker(pose=''):
    sk=('#28454f','#6d9298','#d6ead8'); o=''
    # spines fanned behind the head
    for i,a in enumerate((-162,-146,-130,-112,-94,-78,-60,-44,-28)):
        r=math.radians(a); L=92 if i%2 else 74
        o+=form(limb([(math.cos(r)*22,-8+math.sin(r)*20),(math.cos(r+.12)*L*.6,-8+math.sin(r+.12)*L*.6),(math.cos(r)*L,-6+math.sin(r)*L)],[13,8,.5]),sk,3,2.4,hatch=False)
    # far arm hangs, near arm reaches at us
    far=by(pose,[(38,86),(66,104),(74,160),(60,232)],[(38,86),(86,84),(108,30),(92,-30)],[(38,86),(84,104),(112,70),(114,16)])
    o+=form(limb(far,[30,26,17,14]),sk,6)
    if pose: o+=''.join(form(c,sk,2.6,2.2,hatch=False) for c in claw(far[3][0],far[3][1],by(pose,0,-1.75,-1.3),58,.36,4,10))
    chest=curve([(-50,78),(-24,64),(24,64),(52,80),(48,120),(28,170),(26,300),(-28,300),(-28,170),(-48,120)])
    o+=form(chest,sk,20,3.6)
    hole=curve([(0,88),(22,96),(28,122),(18,156),(0,170),(-18,156),(-28,122),(-22,96)]); o+=path(hole,K)
    heart=curve([(0,104),(13,112),(12,132),(0,152),(-12,134),(-12,112)]); o+=path(heart,'#ff5a1f')+path(curve([(-2,112),(6,118),(4,132),(-3,142),(-7,130),(-7,118)]),'#ffd05a')
    for i in range(5):
        y=94+i*15; w=30-abs(i-1)*3.4
        for s in(-1,1): o+=form(limb([(s*w,y-6),(s*w*.72,y+5),(s*3,y+9)],[8,6.5,2.5]),sk,2.2,1.8,hatch=False)
    if pose!='hurt': arm=form(limb(by(pose,[(-42,86),(-76,108),(-74,150),(-44,186)],[(-42,86),(-96,96),(-98,140),(-54,150)],0),[32,28,by(pose,19,24,0),by(pose,15,24,0)]),sk,7)+g(''.join(form(c,sk,2.6,2.2,hatch=False) for c in claw(-44,188,1.15,66,.36,4,10))+form(curve([(-58,180),(-40,172),(-26,186),(-34,202),(-54,200)]),sk,5,2.6),by(pose,'','translate(24 -156) scale(1.62)',''))
    else: arm=form(limb([(-42,86),(-88,98),(-112,56),(-104,2)],[32,28,19,15]),sk,7)+''.join(form(c,sk,2.6,2.2,hatch=False) for c in claw(-104,0,-1.9,58,.4,4,10))
    if pose!='hit': o+=arm
    body=o; o=''; j=by(pose,0,20,-4)
    # neck, skull, hanging jaw
    o+=form(curve([(-18,30),(18,30),(26,76),(-26,76)]),sk,8,3)
    jaw=curve([(-22,16),(22,16),(24,38+j*.6),(13,66+j),(0,74+j),(-13,66+j),(-24,38+j*.6)]); o+=form(jaw,sk,9,3.4); o+=path(curve([(-16,16),(16,16),(17,36+j*.6),(8,58+j),(0,62+j),(-8,58+j),(-17,36+j*.6)]),K)
    sku=curve([(0,-50),(26,-44),(38,-20),(34,2),(25,14,1),(16,24),(8,19,1),(0,25),(-8,19,1),(-16,24),(-25,14,1),(-34,2),(-38,-20),(-26,-44)]); o+=form(sku,sk,17,3.6)
    for s in(-1,1):
        o+=path(curve([(s*7,-3,1),(s*18,-19),(s*32,-20,1),(s*29,-4),(s*15,2)]),K)
        o+=shut(s*19,-8,7,s,'#ffe27a') if pose=='hurt' else path(curve([(s*11,-4,1),(s*27,-15,1),(s*23,-5)]),'#ffe27a')+path(oval(s*19.5,-8,1.7,3.2),K)
    o+=path('M-4 8L-1 1L-1 10ZM4 8L1 1L1 10Z',K)
    for x,h in((-19,17),(-12,24),(-4.5,20),(4.5,20),(12,24),(19,17)): o+=path(fang(x,17,6.4,h,0),'#f6f0d6',stroke=K,stroke_width=1.3)
    for x,h in((-12,-14),(-5,-19),(5,-19),(12,-14)): o+=path(fang(x,j+(58 if abs(x)<8 else 50),5.4,h,0),'#f6f0d6',stroke=K,stroke_width=1.3)
    for s in(-1,1): o+=ln([(s*20,-40),(s*12,-32),(s*13,-24)],[.6,2.4,.5])
    return body+g(o,by(pose,'','translate(6 6) scale(1.2)','translate(14 6) rotate(20)'))+(arm if pose=='hit' else '')
def screamer(pose=''):
    sk=('#4a3a62','#a594c0','#f3e9f6'); fr=('#0a3a48','#127a88','#6ee0d0'); o=''; pts=[]
    N=20
    for i in range(N*2):
        a=math.pi*(-1.33+2*.83*i/(N*2-1)); L=(94+6*math.sin(i*2.3)) if i%2==0 else 76; pts.append((math.cos(a)*L*.8,math.sin(a)*L,1))
    pts=[(math.cos(a)*L*.82,math.sin(a)*L,1) for i in range(N*2) for a in [math.radians(118+304*i/(N*2-1))] for L in [(98+7*math.sin(i*1.7)) if i%2==0 else 80]]
    o+=form(curve(pts,t=.6),fr,10,3.4)
    for i in range(0,N*2,2):
        a=math.radians(118+304*i/(N*2-1)); o+=ln([(math.cos(a)*36,math.sin(a)*46),(math.cos(a)*56,math.sin(a)*70),(math.cos(a)*74,math.sin(a)*92)],[5,3,.6])
    if pose: o=g(o,by(pose,'','scale(1.2)','translate(-10 4) rotate(-16) scale(.86)'))
    for q in by(pose,([(-24,100),(-62,112),(-84,160),(-70,226)],[(24,100),(62,112),(84,160),(74,226)]),([(-24,100),(-74,112),(-112,70),(-118,10)],[(24,100),(74,112),(112,70),(118,10)]),([(-24,100),(-70,120),(-74,70),(-46,34)],[(24,100),(70,120),(82,78),(50,30)])):
        q_=form(limb(q,[24,22,14,11]),sk,6)+(''.join(form(c,sk,2.4,2.2,hatch=False) for c in claw(*q[3],by(pose,0,-1.6,-1.6 if q[3][0]<0 else -1.9),44,.34,4,8)) if pose else '')
        if pose=='hurt': late=late+q_ if q[0][0]>0 else q_
        else: o+=q_
    o+=form(curve([(-22,56),(22,56),(38,92),(28,150),(24,300),(-24,300),(-28,150),(-38,92)]),sk,10,3.4)
    for i in range(3):
        for s in(-1,1): o+=ln([(s*8,112+i*16),(s*19,108+i*16),(s*27,99+i*16)],[1,3.4,.6])
    body=o; o=''; z=by(pose,1,1.26,.62)
    head=curve([(0,-66),(28,-58),(42,-24),(43,22),(32,58),(0,74),(-32,58),(-43,22),(-42,-24),(-28,-58)]); o+=form(head,sk,18,3.8)
    face=o; o=''
    m=curve([(0,-26),(20,-16),(30,14),(24,46),(0,60),(-24,46),(-30,14),(-20,-16)]); o+=path(m,K)
    o+=path(oval(0,20,17,28),'#7a1030')+path(oval(0,22,11,20),'#e0305a')+path(oval(0,24,5.5,12),'#ffd0a0')
    for ring,(rx,ry,n,L) in enumerate(((28,41,18,15),(18,28,12,9))):
        for i in range(n):
            a=2*math.pi*(i+.5*ring)/n; x,y=math.cos(a)*rx,18+math.sin(a)*ry; ux,uy=-math.cos(a),-math.sin(a); v=4.6-ring*1.4
            o+=path(poly([(x-uy*v*.5,y+ux*v*.5),(x+uy*v*.5,y-ux*v*.5),(x+ux*L,y+uy*L)]),'#f6f0d6',stroke=K,stroke_width=1)
    o=face+g(o,f'translate(0 {f(17*(1-z)+by(pose,0,10,4))}) scale({by(pose,1,1.1,.8)} {z})' if pose else '')
    for s in(-1,1):
        o+=shut(s*20,-40,8,s,'#fff6c0') if pose=='hurt' else path(curve([(s*6,-34,1),(s*18,-50),(s*33,-44,1),(s*24,-33)]),K)+path(oval(s*20,-41,4.2,3.4),'#fff6c0')+path(oval(s*20,-41,1.3,2.6),K)
        o+=ln([(s*36,-14),(s*31,-6),(s*36,4)],[.5,2.4,.5])
    return body+g(o,by(pose,'','translate(0 6) scale(1.18)','translate(-10 6) rotate(-16)'))+(late if pose=='hurt' else '')
def crawler(pose=''):
    sh=('#5a1a12','#b8481e','#ffa648'); fl=('#420f1c','#842430','#e06a50'); o=''
    legs=[((-30,40),(-74,-34),(-84,40),(-70,150)),((-28,50),(-58,-66),(-92,-20),(-96,90)),((-24,64),(-56,14),(-66,90),(-48,178))]
    if pose=='hit': legs=[((-30,40),(-80,-20),(-112,-70),(-92,-120)),((-28,50),(-86,20),(-120,60),(-112,140)),((-24,64),(-88,70),(-84,10),(-52,-88))]
    if pose=='hurt': legs=[((-30,40),(-70,-60),(-40,-104),(-14,-84)),((-28,50),(-90,-10),(-112,-50),(-84,-84)),((-24,64),(-70,96),(-100,60),(-88,18))]
    for L in legs[:2]:
        for q in(L,mir(L,0)): o+=form(limb(q,[17,19,14,1]),fl,5,3)
    body=curve([(0,-42),(34,-34),(60,0),(56,38),(30,60),(0,66),(-30,60),(-56,38),(-60,0),(-34,-34)]); o+=form(body,sh,22,4)
    for y,w in((-20,40),(0,52),(20,56)): o+=ln([(-w,y+16),(-w*.5,y+2),(0,y-3),(w*.5,y+2),(w,y+16)],[.5,3.6,2.4,4.4,.5])
    for x,y,h in((-34,-28,20),(0,-40,30),(34,-28,20)): o+=form(fang(x,y+6,13,-h,x*.18),sh,3,2.4,hatch=False)
    face=curve([(0,34),(28,38),(36,60),(24,84),(0,92),(-24,84),(-36,60),(-28,38)]); o+=form(face,fl,9,3.4)
    for x,y,r in((-10,60,7.5),(10,60,7.5),(-25,55,4.6),(25,55,4.6),(-7,45,3.4),(7,45,3.4)): o+=shut(x,y,r,1 if x>0 else -1,'#ffdf4a') if pose=='hurt' else path(oval(x,y,r+2.2),K)+path(oval(x,y,r),'#ffdf4a')+path(oval(x+.6,y,r*.24,r*.8),K)
    if pose=='hit': o+=path(curve([(-24,78,1),(0,72),(24,78,1),(30,112),(0,132),(-30,112)]),K)+path(oval(0,112,15,12),'#c02850')+''.join(path(fang(x,77,8,h),'#f6f0d6',stroke=K,stroke_width=1.3) for x,h in((-15,16),(-5,12),(5,12),(15,16)))
    for s in(1,-1): o+=form(limb(by(pose,[(s*18,78),(s*32,98),(s*22,120),(s*3,126)],[(s*20,76),(s*54,96),(s*54,134),(s*24,152)],[(s*18,78),(s*36,88),(s*40,104),(s*26,116)]),by(pose,[15,14,9,.5],[18,18,12,.5],[13,12,8,.5])),sh,4,2.8)
    for L in legs[2:]:
        for q in(L,mir(L,0)): o+=form(limb(q,[19,20,by(pose,15,22,15),1]),fl,6,3)
    return g(o,by(pose,'','translate(0 8) scale(1.12)','translate(8 -4) rotate(15) scale(.96)')) if pose else o
BONE='#f6f0d6'
def eye(x,y,a,b=None,c='#ffdf4a',slit=True):
    b=b or a; return path(oval(x,y,a+2.2,b+2.2),K)+path(oval(x,y,a,b),c)+(path(oval(x+.6,y,a*.24,b*.8),K) if slit else path(oval(x,y,a*.3),K))
def maw(x,y,a,b,c,n=16):
    """A mouth where there shouldn't be one."""
    s=form(oval(0,0,a+7,b+7),('#5a1030','#b83050','#ff96a0'),6,3.4)+path(oval(0,0,a,b),K)+path(oval(0,4,a*.52,b*.6),c[0])+path(oval(0,6,a*.34,b*.42),c[1])+path(oval(0,8,a*.16,b*.24),c[2])
    for i in range(n):
        t=2*math.pi*i/n; u,v=math.cos(t),math.sin(t); L=.42 if i%2 else .3
        s+=path(poly([(u*a-v*4,v*b+u*4),(u*a+v*4,v*b-u*4),(u*a*(1-L),v*b*(1-L))]),BONE,stroke=K,stroke_width=1.3)
    return g(s,f'translate({x} {y})')
def bloom(pose=''):
    """A flower of flesh: six thick petals round a mouth, on a stalk with thorned vines."""
    pt=('#5a0f34','#c4306a','#ff9ab0'); st=('#1c3a1c','#4c8a3a','#c4e07a'); o=''
    for q in by(pose,([(-14,90),(-60,120),(-92,80),(-84,20),(-104,-24)],[(-12,120),(-70,160),(-96,150),(-90,226)]),([(-14,90),(-70,130),(-118,70),(-112,-30),(-66,-104)],[(-12,120),(-76,150),(-128,120),(-126,40)]),([(-14,90),(-50,130),(-100,130),(-108,170),(-88,196)],[(-12,120),(-50,180),(-84,200),(-90,250)])):
        for p in(q,mir(q,0)):
            o+=form(limb(p,[20,17,13,9,.5]),st,5,3)
            for k in(1,2,3): x,y=p[k]; o+=path(fang(x,y+3,7,-14,4 if x>0 else -4),BONE,stroke=K,stroke_width=1.6)
    o+=form(limb([(0,40),(-8,110),(8,180),(0,300)],[34,38,42,54]),st,12,3.6)
    for y in(108,140,174): o+=ln([(-14,y),(0,y+7),(16,y-2)],[.6,3,.6])
    stalk=o; o=''; z=by(pose,1,1.16,.8)
    for i in range(7):
        a=math.radians(-90+i*360/7+26); u=lambda r,t:(math.cos(a+t)*r,math.sin(a+t)*r*1.02)
        o+=form(curve([u(24,-.5),u(70,-.42),u(96,-.12),(*u(112,.05),1),u(92,.2),u(66,.42),u(24,.5)]),pt,11,3.6); o+=ln([u(40,0),u(68,.02),u(92,.03)],[3.4,3,.5])+ln([u(46,-.24),u(64,-.2),u(78,-.14)],[2,2,.5])
    for i in range(7):
        a=math.radians(-90+i*360/7); u=lambda r,t:(math.cos(a+t)*r,math.sin(a+t)*r)
        o+=form(curve([u(18,-.6),u(54,-.4),(*u(74,0),1),u(54,.4),u(18,.6)]),('#7a1a1a','#e8603a','#ffd08a'),8,3.2)
    q=by(pose,1,1.2,.7); petals=o; o=''
    o+=path(oval(0,0,40),K)
    for n,r,L,w in((16,38,17,8),(11,26,12,6)):
        for i in range(n):
            a=2*math.pi*(i+.5*(n<12))/n; x,y=math.cos(a),math.sin(a); o+=path(poly([(x*r-y*w/2,y*r+x*w/2),(x*r+y*w/2,y*r-x*w/2),(x*(r-L),y*(r-L))]),BONE,stroke=K,stroke_width=1.2)
    o+=path(oval(0,0,14),'#7a1030')+path(oval(0,1,9),'#ffb03a')+path(oval(0,2,4.6),'#fff0b0')
    o=petals+(g(o,f'scale({q})') if pose else o)
    for i,(x,y,r) in enumerate(((-54,-50,6),(58,-44,7),(50,52,5.5),(-58,44,6.5))): o+=shut(x,y,r+1,1 if x>0 else -1,'#d8ff7a') if pose=='hurt' else eye(x,y,r,None,'#d8ff7a')
    return stalk+(g(o,by(pose,'',f'scale({z})',f'translate(16 14) rotate(28) scale({z*1.02} {z*.9})')) if pose else o)
def captain(open_=False):
    """What wears the Captain: peaked cap and long coat, and arms that are not arms."""
    sk=('#2a4a44','#7eb09a','#e4f6d0'); ct=('#141a34','#2c3c74','#7a94d8'); gd=('#8a5410','#f4b830','#fff0a8'); o=''
    # the arms come from behind, like cables with hooks
    for q in ([(-34,96),(-92,60),(-104,-16),(-72,-74)],[(-36,120),(-104,130),(-116,60),(-108,4)],[(-30,150),(-86,186),(-112,160),(-100,232)]):
        for p in(q,mir(q,0)):
            o+=form(limb(p,[22,18,13,7]),sk,6,3.2)
            x,y=p[3]; s=1 if x>0 else -1; dy=-1 if y<150 else 1
            for t in(-1,0,1): o+=form(limb([(x,y),(x+t*11,y+dy*14),(x+t*13-s*6,y+dy*30)],[8,6,.5]),(BONE,BONE,None),2,2.2,hatch=False)
    o+=form(curve([(-20,54),(20,54),(66,74),(78,120),(80,310),(-80,310),(-78,120),(-66,74)]),ct,22,4)
    o+=form(curve([(-17,60,1),(17,60,1),(22,110),(0,290,1),(-22,110)]),('#3a0c14','#9a2030','#f07058'),8,3)
    for s in(-1,1):
        o+=form(curve([(s*14,54,1),(s*38,66),(s*34,120),(s*6,190,1),(s*20,110)]),ct,5,3.2)
        o+=form(curve([(s*36,66),(s*74,72),(s*82,92),(s*46,88)]),gd,5,3)+''.join(path(limb([(s*(46+i*9),88),(s*(47+i*9),102)],[5,3.5]),gd[1],stroke=K,stroke_width=1.8) for i in range(4))
        for y in(140,170,200): o+=path(oval(s*(56 if open_ else 36),y,5),gd[1],stroke=K,stroke_width=2.4)
    if open_: o+=maw(0,168,42,62,('#7a1030','#e0305a','#ffd0a0'))
    o+=form(curve([(-24,30),(24,30),(22,72),(0,84),(-22,72)]),sk,8,3)
    # a long drowned face with a beard of feelers
    for i,(x,l,b) in enumerate(((-30,66,-22),(30,66,22),(-20,86,-10),(20,86,10),(-8,102,4),(9,100,-2))):
        o+=form(limb([(x*.8,24),(x*1.12,l*.55+14),(x+b*.6,l*.8+18),(x+b*1.4,l+18)],[15,13,9,1]),sk,4.5,2.8)
        for k in(.35,.55): o+=path(oval(x*1.05-2,24+l*k,2),'#e4f6d0')
    o+=form(curve([(0,-52),(34,-44),(42,-14),(36,14),(20,34),(0,40),(-20,34),(-36,14),(-42,-14),(-34,-44)]),sk,16,3.8)
    for s in(-1,1):
        o+=path(curve([(s*3,2,1),(s*12,-16),(s*36,-25,1),(s*36,-2),(s*18,8)]),K)+path(curve([(s*9,-1,1),(s*32,-15,1),(s*28,0),(s*18,3)]),'#ff7a2a' if open_ else '#fff0a0')+path(oval(s*22,-5,1.7,5),K)
        o+=ln([(s*36,8),(s*28,14),(s*25,27)],[.5,3,.6])
    o+=path(curve([(-20,16,1),(0,12),(20,16,1),(14,28),(0,31),(-14,28)]),K)+''.join(path(fang(x,15,5.4,h),BONE,stroke=K,stroke_width=1.1) for x,h in((-13,9),(-6.5,13),(0,11),(6.5,13),(13,9)))
    o+=form(curve([(-48,-28,1),(-30,-37),(0,-41),(30,-37),(48,-28,1),(34,-20),(0,-27),(-34,-20)]),('#0b0a10','#1c2036','#5a6aa0'),5,3.2)
    o+=form(curve([(-40,-34,1),(-60,-66),(-34,-88),(0,-96),(34,-88),(60,-66),(40,-34,1),(0,-44)]),ct,13,3.8)
    o+=form(curve([(-41,-34,1),(0,-45),(41,-34,1),(42,-46,1),(0,-58),(-42,-46,1)]),gd,4,2.8)
    o+=form('M0 -88L6 -76L19 -75L9 -66L13 -53L0 -60L-13 -53L-9 -66L-19 -75L-6 -76Z',gd,3.4,2.6,hatch=False)
    return o
def egg(holds=''):
    """Something is folded up inside, and it is awake. In a nest it is wrapped around a prize."""
    sh=('#6a4a10','#d8a83a','#fff0b0'); rt=('#3a1a3a','#7a3a72','#d08ac0'); o=''
    for q in([(-30,132),(-70,142),(-104,176),(-140,186)],[(-24,140),(-56,184),(-50,236),(-88,300)],[(-10,140),(-18,190),(-4,240),(-22,300)]):
        for p in(q,mir(q,0)): o+=form(limb(p,[34,26,20,15]),rt,5,3)
    o+=form(curve([(0,-86),(44,-58),(66,6),(68,76),(44,130),(0,148),(-44,130),(-68,76),(-66,6),(-44,-58)]),sh,20,4)
    w=curve([(0,-54),(28,-34),(44,12),(46,68),(28,104),(0,116),(-28,104),(-46,68),(-44,12),(-28,-34)]); o+=path(w,'#e8702a',stroke=K,stroke_width=3)
    c='' if holds else path(oval(0,52,30,36),K)
    for q in([(-10,40),(-34,0),(-30,-26),(-6,-34)],[(-14,60),(-46,50),(-40,14),(-18,2)],[(-10,76),(-40,90),(-22,108),(4,104)]): c+=''.join(path(limb(p,[11,9,6,1]),K) for p in(q,mir(q,0)))
    o+=clip(w,path(oval(0,40,52,46),'#fff0a8' if holds else '#ffa83a')+('' if holds else c))
    if holds: o+=clip(w,burstrays(0,42,'#ffffff',14,16,90))+PRIZES[holds]()+clip(w,g(c,'translate(0 58) scale(1 .62)',opacity=.85))
    else: o+=eye(-11,44,6,None,'#fff6c0')+eye(11,44,6,None,'#fff6c0')
    o+=ln([(-26,-50),(-14,-36),(-20,-22),(-8,-8)],[.6,4,3,.6])+ln([(-14,-36),(-2,-34),(4,-22)],[2.6,2.4,.5])+ln([(50,60),(40,76),(46,92)],[.6,3.4,.6])
    o+=path(limb([(-38,-30),(-50,2),(-52,40)],[2,6,1]),'#fff6d0')
    for x,y,r in((-86,150,17),(90,158,20),(-40,166,14),(34,172,16)): o+=form(oval(x,y,r,r*1.2),sh,r*.34,3)
    return o
def _nut(): return form(poly([(math.cos(k*math.pi/3+.2)*34,38+math.sin(k*math.pi/3+.2)*34) for k in range(6)]),('#4a5868','#a8b8c8','#f0f8ff'),9,4)+path(oval(0,38,14),K)
def _cross(): return form('M-11 4H11V27H34V49H11V72H-11V49H-34V27H-11Z',('#0e6a42','#2fd08c','#c8ffe0'),7,4)
def _tank(): return form(box(-19,8,38,66,16),('#0c4a78','#4ab8f0','#e0f6ff'),9,4)+form(box(-8,-6,16,14,3),('#30363e','#8a98a8','#e0e8f0'),3,3.4)+path(box(-19,34,38,9),'#fffaf0',stroke=K,stroke_width=2.6)
def _gem(): return form(poly([(-24,6),(24,6),(38,28),(0,76),(-38,28)]),('#7a1a6a','#e05ad0','#ffe0ff'),10,4)+path('M-38 28H38M-24 6L-12 28L0 76L12 28L24 6M-12 28L0 6L12 28','none',stroke=K,stroke_width=2.4,stroke_linejoin='round')
PRIZES=dict(scrap=_nut,heal=_cross,air=_tank,relic=_gem)
def shell():
    """What is left of an egg that has been broken open."""
    sh=('#6a4a10','#d8a83a','#fff0b0'); o=path(curve([(-60,96),(0,78),(60,96),(44,128),(0,140),(-44,128)]),'#3a1408',stroke=K,stroke_width=4)
    o+=form(poly([(-68,76),(-48,98),(-34,80),(-14,104),(4,86),(24,106),(40,82),(56,98),(68,76),(58,118),(34,140),(0,148),(-34,140),(-58,118)]),sh,14,4)
    for p in([(-98,120),(-74,112),(-82,136)],[(84,132),(110,122),(104,146)],[(-24,158),(-4,150),(-6,170)]): o+=form(poly(p),sh,5,3)
    return o
def hatchling(pose=''):
    """New, wet and hungry: too many legs, one eye, a mouth that is most of it."""
    sk=('#7a5a5a','#f0c8a8','#fff6e0'); o=''
    for q in by(pose,([(-24,40),(-66,-8),(-84,40),(-76,110)],[(-24,56),(-54,40),(-66,96),(-50,156)],[(-28,24),(-60,-52),(-98,-34),(-106,30)]),([(-24,40),(-80,20),(-110,50),(-96,120)],[(-24,56),(-70,80),(-90,130),(-60,170)],[(-28,24),(-76,-20),(-96,-70),(-70,-112)]),([(-24,40),(-66,30),(-60,80),(-30,100)],[(-24,56),(-54,90),(-40,130),(-10,134)],[(-28,24),(-70,-40),(-50,-80),(-20,-86)])):
        for p in(q,mir(q,0)): o+=form(limb(p,[13,14,10,.6]),sk,4.5,3)
    o+=form(curve([(0,-52),(36,-42),(56,-4),(50,50),(26,82),(0,88),(-26,82),(-50,50),(-56,-4),(-36,-42)]),sk,18,3.8)
    o+=form(curve([(-46,-30),(-20,-54),(14,-56),(30,-44,1),(16,-36),(8,-42,1),(-4,-30),(-20,-36,1),(-30,-18),(-44,-14,1)]),('#6a4a10','#d8a83a','#fff0b0'),5,3)
    if pose=='hurt': o+=shut(-2,-4,15,1,'#ffd05a')
    else: o+=path(oval(0,-4,21,18),K)+path(oval(0,-4,17,14),'#ff5a4a')+path(oval(0,-4,10,10),'#ffd05a')+path(oval(1,-4,2.6,8),K)
    j=by(pose,0,34,-6)
    m=curve([(-38,26,1),(0,20),(38,26,1),(28,58+j),(0,72+j),(-28,58+j)]); o+=(form(curve([(-44,22,1),(0,16),(44,22,1),(36,62+j),(0,82+j),(-36,62+j)]),sk,8,3.4) if pose=='hit' else '')+path(m,K)+clip(m,path(oval(0,62+j,20,14),'#c02850'))
    for x,h in((-27,14),(-17,21),(-6,17),(6,17),(17,21),(27,14)): o+=path(fang(x,24,8,h),BONE,stroke=K,stroke_width=1.3)
    for x,h in((-18,-13),(-7,-18),(7,-18),(18,-13)): o+=path(fang(x,64+j-abs(x)*.3,7,h),BONE,stroke=K,stroke_width=1.3)
    for x,y in((-34,84),(30,92),(6,98)): o+=path(limb([(x,y-16),(x,y),(x,y+8)],[2,5,6.5]),sk[1],stroke=K,stroke_width=1.8) if not pose else ''
    return g(o,by(pose,'','translate(0 -8) scale(1.14)','translate(-6 0) rotate(-17)')) if pose else o
def runner(pose=''):
    """A small gold thing with a sack of stolen scrap, looking back over its shoulder."""
    sh=('#8a4a08','#ffb81e','#fff2a0'); fl=('#7a3a08','#e88a18','#ffd86a'); o=''
    for q in by(pose,([(24,54),(70,16),(82,70),(66,128)],[(20,70),(56,60),(64,120),(40,170)],[(26,40),(74,-34),(98,6),(104,64)]),([(24,54),(84,50),(112,90),(90,150)],[(20,70),(64,90),(56,140),(20,176)],[(26,40),(84,0),(120,-40),(104,-96)]),([(24,54),(70,70),(96,40),(110,0)],[(20,70),(50,110),(80,120),(100,160)],[(26,40),(70,-20),(66,-80),(40,-110)])):
        for p in(q,mir(q,0)): o+=form(limb(p,[14,15,11,.8]),fl,4.5,3)
    o+=form(curve([(-6,-30),(34,-46),(70,-28),(78,12),(52,40),(10,34),(-14,4)]),('#3a2a20','#8a6844','#d8b888'),13,3.6)
    for x,y,a in((22,-44,-14),(46,-50,8),(62,-34,40))+by(pose,(),(),((-60,-84,30),(-92,-20,-40),(100,-90,60),(4,-104,12),(112,60,80))): o+=g(form(box(-6,-14,12,22,2),('#20242e','#6a7888','#c0d0d8'),3,2.4,hatch=False),f'translate({x} {y}) rotate({a})')
    o+=ln([(4,-24),(30,-14),(66,-20)],[2,4,1.5])
    o+=form(curve([(-10,-22),(24,-16),(42,14),(38,46),(16,66),(-16,68),(-42,50),(-48,18),(-36,-12)]),sh,16,3.8)
    for y,w in((0,30),(16,38)): o+=ln([(-w-4,y+14),(-w*.4,y),(w*.4,y),(w,y+12)],[.5,3.4,3.4,.5])
    o+=form(curve([(-4,28),(26,32),(34,56),(20,80),(-4,88),(-28,80),(-42,56),(-34,32)]),fl,8,3.4)
    if pose=='hurt': o+=shut(-17,54,10,-1,'#fff8d0')+shut(12,54,10,1,'#fff8d0')+shut(-32,42,4,-1,'#fff8d0')+shut(26,42,4,1,'#fff8d0')
    else: o+=eye(-17,54,11,None,'#fff8d0')+eye(12,54,11,None,'#fff8d0')+eye(-32,42,4.4)+eye(26,42,4.4)
    if pose=='hit': o+=path(curve([(-24,74,1),(-3,70),(18,74,1),(20,98),(-3,112),(-26,98)]),K)+''.join(path(fang(x,73,7,h),BONE,stroke=K,stroke_width=1.3) for x,h in((-16,13),(-7,10),(2,10),(11,13)))
    for s in(-1,1): o+=form(limb(by(pose,[(s*13-3,76),(s*22-3,92),(s*13-3,106),(s*2-3,106)],[(s*17-3,74),(s*42-3,94),(s*40-3,122),(s*16-3,132)],[(s*13-3,76),(s*26-3,88),(s*28-3,100),(s*18-3,110)]),[10,10,7,.5]),sh,3,2.6,hatch=False)
    for x,y,r in((-78,-40,9),(-60,-78,6),(92,-62,8),(4,-86,5)): o+=path(f'M{x} {y-r}L{x+r*.24} {y-r*.24}L{x+r} {y}L{x+r*.24} {y+r*.24}L{x} {y+r}L{x-r*.24} {y+r*.24}L{x-r} {y}L{x-r*.24} {y-r*.24}Z','#fff6b0',stroke=K,stroke_width=1.8)
    return g(o,by(pose,'','translate(-2 4) scale(1.12)','translate(4 0) rotate(16)')) if pose else o
def matron(split=False):
    """The brood mother: a wide armoured crest, four eyes, scythe arms and a belly of eggs."""
    sh=('#2c1840','#6a3a86','#d49ae8'); fl=('#5a1030','#b83058','#ff96a0'); o=''
    for q in ([(48,70),(106,10),(118,-62),(84,-112)],[(54,100),(116,96),(126,170),(92,232)]):
        for p in(q,mir(q,0)):
            o+=form(limb(p,[30,28,20,.8]),sh,8,3.4)
            x,y=p[1]; o+=form(fang(x,y,12,-20,6 if x>0 else -6),sh,3,2.4,hatch=False)
    o+=form(curve([(0,56),(56,70),(74,120),(70,200),(66,310),(-66,310),(-70,200),(-74,120),(-56,70)]),fl,20,4)
    if split: o+=maw(0,178,46,66,('#5a3a08','#ffa62a','#fff2b8'),18)
    else:
     for x,y,r in((-28,126,19),(17,120,22),(-4,166,22),(38,162,17),(-40,176,16),(20,206,20),(-20,214,18)):
         o+=form(oval(x,y,r,r*1.12),('#a05a18','#ffbe58','#fff2b8'),r*.34,3)+path(curve([(x-4,y-r*.4),(x+5,y-r*.1),(x+2,y+r*.4),(x-6,y+r*.2)]),'#8a3a18')
    for s in(-1,1): o+=form(curve([(s*8,66,1),(s*58,64),(s*84,98),(s*76,150,1),(s*54,112),(s*26,98)]),sh,9,3.6)
    crest=[(0,-104,1),(22,-74),(56,-108,1),(58,-68),(100,-74,1),(82,-34),(108,-2,1),(70,10),(46,34),(0,42)]
    o+=form(curve(crest+mir(crest,0)[::-1][1:-1]),sh,18,4)
    if split:
        for q in(((2,-100),(-8,-74),(6,-58),(-4,-34)),((56,-70),(44,-52),(50,-40),(34,-22)),((-86,-60),(-62,-46),(-60,-32),(-36,-16)),((90,-8),(70,-8),(60,4),(44,4))): o+=path(limb(q,[15,9,11,3],2),K)+path(limb(q,[9,4.5,6,1],2),'#ffb03a')
    for s in(-1,1):
        for e in((22,-58),(58,-48),(84,-14)): o+=ln([(s*e[0]*.42,e[1]*.42),(s*e[0]*.75,e[1]*.8),(s*e[0]*1.0,e[1]*1.15)],[5,3.6,.6])
    o+=form(curve([(0,-40),(30,-32),(42,-4),(34,28),(18,58),(0,66),(-18,58),(-34,28),(-42,-4),(-30,-32)]),fl,14,3.8)
    for s in(-1,1):
        o+=path(curve([(s*4,2,1),(s*16,-16),(s*36,-18,1),(s*30,2),(s*14,8)]),K)+path(curve([(s*9,1,1),(s*31,-13,1),(s*25,1)]),'#ffb03a' if split else '#d8ff5a')+path(oval(s*21,-4,1.8,4),K)+eye(s*14,-25,4.4,None,'#ffb03a' if split else '#d8ff5a')
    o+=path(curve([(-20,22,1),(0,14),(20,22,1),(15,46),(0,54),(-15,46)]),K)
    for x,h in((-14,14),(-7,19),(0,15),(7,19),(14,14)): o+=path(fang(x,20,6,h),BONE,stroke=K,stroke_width=1.2)
    for x,h in((-9,-12),(-3,-15),(4,-15),(10,-12)): o+=path(fang(x,50,5,h),BONE,stroke=K,stroke_width=1.2)
    for s in(-1,1): o+=form(limb([(s*28,34),(s*44,58),(s*32,86),(s*10,92)],[15,15,10,.5]),sh,4.5,3)
    return o
def choir(split=False):
    """Many mouths, one voice: pale faces grown together under one robe of flesh."""
    sk=('#3a4660','#b4c4d0','#ffffff'); rb=('#300f2a','#7a2450','#e06a8a'); o=''
    def face(x,y,s,a,m=1.):
        f=form(curve([(0,-34),(22,-28),(28,-4),(22,24),(11,42),(0,46),(-11,42),(-22,24),(-28,-4),(-22,-28)]),sk,9/max(s,.6),3.4/max(s,.7))
        for t in(-1,1): f+=path(curve([(t*4,-7,1),(t*13,-15),(t*22,-10,1),(t*13,-3)]),K)+path(oval(t*13,-8.6,2.6),'#ff5a4a')+ln([(t*17,2),(t*14,12),(t*18,22)],[.5,1.9,.5])
        f+=path(curve([(0,4),(11*m,8),(12*m,24),(0,38*m**.3),(-12*m,24),(-11*m,8)]),K)+path(oval(0,25,6*m,7),'#c02850')
        for t in(-6,0,6): f+=path(fang(t*m,7,4.6,7),BONE)
        for t in(-4,4): f+=path(fang(t*m,35,4,-6),BONE)
        return g(f,f'translate({x} {y}) rotate({a}) scale({s})')
    o+=form(curve([(0,-96),(44,-86),(88,-40),(104,30),(98,120),(118,310),(-118,310),(-98,120),(-104,30),(-88,-40),(-44,-86)]),rb,24,4)
    for s in(-1,1):
        for a,b in((40,20),(66,60),(24,130)): o+=ln([(s*a,b-60),(s*(a+10),b),(s*(a+6),b+70)],[.6,4.4,.6])
    for x,y,s,a in((-62,-38,.66,-16),(64,-34,.66,15),(-28,-66,.58,-7),(30,-66,.58,8),(-78,34,.72,-9),(78,38,.72,9),(-46,110,.8,-6),(50,114,.8,7),(0,168,.86,0),(-82,176,.66,-8),(84,180,.66,8)): o+=face(x,y,s,a)
    if split:
        # the great face has come apart, and there is another mouth behind it
        o+=maw(0,22,42,70,('#7a1030','#e0305a','#ffd0a0'),18); big=face(0,0,1.45,0,1.12)
        for t in(-1,1): o+=g(clip(poly([(0,-60),(t*8,-34),(t*2,-12),(t*10,12),(t*3,36),(t*9,80),(t*70,80),(t*70,-60)]),big)+path('M'+'L'.join(f'{t*a} {b}' for a,b in((0,-48),(8,-34),(2,-12),(10,12),(3,36),(9,64))),'none',stroke=K,stroke_width=3.4),f'translate({t*26} 14) rotate({t*13})')
    else: o+=face(0,14,1.45,0,1.12)
    for s in(-1,1):
        o+=form(limb([(s*92,206),(s*70,186),(s*40,196),(s*20,214)],[24,20,14,12]),sk,5,3)+''.join(form(limb([(s*20,212+i*5),(s*8,204+i*8),(s*-4,200+i*9)],[7,6,.8]),sk,2,2,hatch=False) for i in(-1,0,1))
    return o
def stowaway(pose=''):
    """A crate that was never on the cargo list. The lid is its jaw."""
    wd=('#3c3a18','#8a8c3a','#dede8a'); st=('#20242e','#5a6878','#b0c0cc'); fl=('#4a0f38','#a8306e','#ff8ac0'); o=''
    up=by(pose,0,-20,12); tilt=by(pose,-7,-9,9)
    for q in by(pose,([(-50,120),(-104,96),(-112,160),(-92,236)],[(-46,170),(-86,190),(-84,240),(-60,290)]),([(-50,110),(-110,70),(-126,0),(-98,-70)],[(-46,170),(-104,170),(-110,230),(-76,290)]),([(-50,130),(-98,150),(-122,110),(-116,60)],[(-46,170),(-90,206),(-110,250),(-80,296)])):
        for p in(q,mir(q,0)): o+=form(limb(p,[28,24,18,1]),fl,6,3.2)+''.join(ln([(x-6,y-2),(x,y+3),(x+6,y-2)],[.6,2.6,.6]) for x,y in p[1:3])
    # the dark inside, and what lives in it
    o+=path(poly([(-74,-34+up),(74,-34+up),(80,66),(-80,66)]),K)
    if pose=='hurt': o+=shut(-30,8,15,-1,'#ffe27a')+shut(30,8,15,1,'#ffe27a')+shut(0,-10,8,1,'#ffe27a')
    else:
        for x,y,r in((-31,2+up*.4,15),(31,2+up*.4,15),(0,-14+up*.5,8),(-58,16,5),(58,16,5)): o+=eye(x,y,r,r*.86,'#ffe27a')
    # the box
    b=poly([(-84,58),(84,58),(78,190),(-78,190)]); o+=form(b,wd,16,4)
    o+=clip(b,''.join(path(f'M-90 {y}H90',stroke=K,stroke_width=3.4,opacity=.75) for y in(102,146))+ln([(-60,74),(-30,80),(-8,74)],[.6,3,.6])+ln([(20,120),(48,126),(66,120)],[.6,3,.6])+ln([(-50,166),(-20,170),(4,164)],[.6,3,.6]))
    for x in(-68,54): o+=form(poly([(x,56),(x+15,56),(x+14,192),(x+1,192)]),st,4,3)+''.join(path(oval(x+7.5,y,3),K) for y in(70,124,178))
    o+=g(path(box(-33,104,66,40,3),'#ffd02e',stroke=K,stroke_width=3.4)+path('M0 109L15 138H-15Z',K)+path('M-2 118H2L1.4 129H-1.4ZM-1.6 131.5H1.6V134.5H-1.6Z','#ffd02e'),'rotate(-3)')
    # its tongue comes out over the front
    tg=by(pose,[(6,50),(12,78),(34,100),(28,138),(44,160)],[(4,46),(6,90),(-22,130),(10,180),(-8,226)],[(-6,52),(-14,70),(-34,78),(-44,96)])
    o+=form(limb(tg,[34,30,22,12,1] if len(tg)>4 else [30,24,14,1]),fl,7,3.2)+ln(tg[:-1],[3,2.6,.6])
    for i in range(9):
        x=-72+i*18
        if abs(x)>14 or pose=='hurt': o+=path(fang(x,64,15,-(24 if i%2 else 17)),BONE,stroke=K,stroke_width=2)
    # the lid
    l=form(poly([(-88,-36),(-78,-78),(78,-78),(88,-36)]),wd,12,4)+path('M-82 -57H82',stroke=K,stroke_width=3.2,opacity=.75)
    for x in(-66,52): l+=form(poly([(x-2,-34),(x+1,-80),(x+13,-80),(x+16,-34)]),st,4,3)+path(oval(x+7,-46,3),K)+path(oval(x+7,-68,3),K)
    l+=''.join(path(fang(-72+i*18,-38,15,20 if i%2 else 27),BONE,stroke=K,stroke_width=2) for i in range(9))
    o+=g(l,f'translate(0 {up}) rotate({tilt} -80 -40)')
    return g(o,by(pose,'','translate(0 12) scale(1.06)','translate(4 6) rotate(6)')) if pose else o
def sleeper(pose=''):
    """One of the crew, a hundred years asleep and a metre off the floor. The hair moves as if under water."""
    sk=('#4a5478','#aab8d8','#f2f6ff'); gw=('#2a3a5e','#6e94c4','#d8ecff'); hr=('#120e24','#2e2650','#6a5aa0'); o=''
    for i,(a,l) in enumerate(((-168,96),(-150,112),(-131,100),(-112,116),(-92,104),(-72,116),(-52,100),(-32,112),(-12,94))):
        a=math.radians(a+by(pose,0,0,14)); w=by(pose,1,1.12,.94); s=1 if i%2 else -1
        o+=form(limb([(math.cos(a)*20,-8+math.sin(a)*22),(math.cos(a+s*.16)*l*.5*w,-8+math.sin(a+s*.16)*l*.5*w),(math.cos(a-s*.14)*l*.8*w,-8+math.sin(a-s*.14)*l*.8*w),(math.cos(a+s*.06)*l*w,-8+math.sin(a+s*.06)*l*w)],[34,26,15,.6]),hr,6,3)
    arms=by(pose,([(-34,84),(-70,120),(-64,176),(-84,232)],[(34,84),(72,116),(74,176),(60,240)]),([(-34,84),(-92,84),(-112,34),(-92,-24)],[(34,84),(92,84),(112,34),(92,-24)]),([(-34,84),(-80,100),(-116,120),(-132,160)],[(34,84),(80,72),(114,50),(124,10)]))
    def hand(q,a): return ''.join(form(c,sk,2.2,2.2,hatch=False) for c in claw(*q[3],a,by(pose,54,60,48),.2,4,9))
    way=by(pose,(1.75,1.4),(-1.2,-1.95),(1.9,-1.2))
    if pose!='hit': o+=''.join(form(limb(q,[24,18,14,12]),sk,5,3)+hand(q,a) for q,a in zip(arms,way))
    o+=form(curve([(-20,58),(20,58),(48,78),(52,130),(70,210),(84,320),(-84,320),(-70,210),(-52,130),(-48,78)]),gw,18,4)
    for x in(-30,-8,16,38): o+=ln([(x*.5,130),(x,190),(x*1.5,262)],[.6,4,.8])
    # the straps of the pod still hang from it
    for y,w in((112,50),(150,56)): o+=form(limb([(-w,y),(0,y+9),(w,y-3)],[11,11,11]),('#4a1218','#c0443a','#ff9a8a'),3,2.8,hatch=False)+path(box(-9,y+1,18,15,2),'#c0d0d8',stroke=K,stroke_width=2.8)
    if pose=='hit': o+=''.join(form(limb(q,[24,20,17,15]),sk,5,3)+hand(q,a) for q,a in zip(arms,way))
    body=o; o=''
    o+=form(curve([(-13,30),(13,30),(20,72),(-20,72)]),sk,7,3)
    o+=form(curve([(0,-52),(26,-46),(36,-18),(30,16),(15,42),(0,48),(-15,42),(-30,16),(-36,-18),(-26,-46)]),sk,14,3.8)
    for s in(-1,1):
        if pose=='hit': o+=path(oval(s*15,-6,12,13),K)+path(oval(s*15,-6,9.5,10.5),'#fffaf0')+path(oval(s*15,-6,2,2.4),K)
        elif pose=='hurt': o+=shut(s*15,-6,9,s,'#fffaf0')
        else: o+=path(curve([(s*4,-7),(s*15,-15),(s*28,-9),(s*16,2)]),sk[0],opacity=.7)+ln([(s*4,-5),(s*15,1),(s*28,-7)],[1,4.2,1])+''.join(L_(s*x,y) for x,y in((9,0),(16,1),(23,-2)))
        o+=ln([(s*24,8),(s*19,18),(s*20,28)],[.5,2,.5])
    k=by(pose,1,2.3,1.5); o+=path(oval(0,by(pose,26,29,25),7*min(k,1.7),5*k),K,stroke=K,stroke_width=2)+(path(oval(0,34,6,5),'#6a7ad0') if pose=='hit' else '')
    # hair over the brow
    for q in([(-4,-54),(-24,-44),(-37,-20),(-40,18)],[(0,-55),(20,-46),(36,-24),(41,10)],[(-2,-54),(-6,-40),(-16,-32),(-22,-20)]): o+=form(limb(q,[20,17,11,.6]),hr,4,2.8)
    return body+g(o,by(pose,'','translate(0 4) scale(1.2)','translate(-12 4) rotate(-20)'))
def L_(x,y): return path(f'M{f(x)} {f(y)}v5',stroke=K,stroke_width=2,stroke_linecap='round')
def sentinel(pose=''):
    """The ship's own guard, still on duty. Something has grown into it."""
    mt=('#2e3038','#84808e','#dedae6'); dk=('#14161e','#3a3c48','#7a7c8c'); rd=('#6a1410','#d8381f','#ff9a6a'); o=''
    for s in(-1,1):
        a=by(pose,0,-12,16)*s
        q=[(s*50,96),(s*96,by(pose,84,70,110)),(s*104,by(pose,128,40,150))]
        o+=form(limb(q,[26,24,22]),dk,6,3.4)+form(oval(s*96,by(pose,84,70,110),15),mt,5,3.4)
        # three barrels on each arm
        gun=form(box(-22,-14,44,40,6),mt,8,3.8)+''.join(form(box(x-6,20,12,34,2),dk,3,3)+path(oval(x,54,4.6,2.6),K) for x in(-13,0,13))+form(box(-26,24,52,9,2),rd,3,3)
        o+=g(gun,f'translate({s*106} {by(pose,140,34,160)}) rotate({f(by(pose,s*-6,s*172,s*-40))})')
        if pose=='hit': o+=g(form(poly([(math.cos(t*math.pi/8)*(26 if t%2 else 12),math.sin(t*math.pi/8)*(26 if t%2 else 12)) for t in range(16)]),('#ff6a24','#ffc62e','#fff6c0'),4,3),f'translate({s*98} -30)')
    o+=form(curve([(-34,64,1),(34,64,1),(66,82,1),(60,170,1),(30,204,1),(26,310,1),(-26,310,1),(-30,204,1),(-60,170,1),(-66,82,1)],t=.4),mt,20,4)
    o+=path(poly([(-34,100),(34,100),(28,150),(-28,150)]),K)+''.join(path(box(-28+i*3,107+i*14,56-i*6,7,2),'#ff6a24' if pose=='hit' or i==1 else '#8a2a14') for i in range(3))
    for x,y in((-52,96),(52,96),(-48,160),(48,160)): o+=path(oval(x,y,4),K)
    # vines through the plates
    for q in([(-60,120),(-40,170),(-56,220),(-30,270)],[(44,86),(64,130),(40,180),(52,240)]): o+=form(limb(q,[9,13,10,1]),('#1c3a1c','#4c8a3a','#c4e07a'),4,2.8)
    body=o; o=form(limb([(0,30),(0,76)],[26,30]),dk,6,3.4)+''.join(path(f'M-15 {y}H15',stroke=K,stroke_width=3) for y in(50,60))
    for s in(-1,1): o+=form(curve([(s*40,-32,1),(s*66,-40,1),(s*70,10,1),(s*42,14,1)],t=.4),dk,5,3.4)+''.join(path(box(s*56-8,y,16,4,1),K) for y in(-24,-14,-4))+form(poly([(s*44,-34),(s*62,-84),(s*66,-104),(s*70,-82),(s*64,-36)]),mt,4,3)
    o+=form(curve([(-30,-56,1),(30,-56,1),(50,-34,1),(50,18,1),(28,42,1),(-28,42,1),(-50,18,1),(-50,-34,1)],t=.4),mt,16,4)
    o+=path(oval(0,-2,27),K)+path(oval(0,-2,22),'#3a0c10')
    if pose=='hurt': o+=path('M-13 -13L13 9M13 -13L-13 9',stroke='#ff5a4a',stroke_width=6,stroke_linecap='round')+''.join(path(f'M{x} {y}l{a} {b}l{c} {d}',stroke=c_,stroke_width=w,stroke_linejoin='round') for x,y,a,b,c,d in((-30,-40,-16,-14,4,-20),(36,20,18,8,2,18),(28,-44,20,-10,6,-16)) for c_,w in((K,8),('#ffe27a',3.6)))
    else: r=by(pose,15,20,0); o+=path(oval(0,-2,r),'#ff3b22')+path(oval(0,-2,r*.62),'#ff9a4a')+path(oval(0,-2,r*.3),'#fff6c0')
    # heavy plates hang over the lens, so that it glares
    d=by(pose,0,-3,5)
    for s in(-1,1): o+=form(poly([(0,-14+d),(s*46,-34+d),(s*50,-56),(0,-60)]),rd,6,3.4)+form(poly([(s*50,16),(s*22,24),(s*8,40),(s*28,48)]),mt,4,3)
    o+=ln([(-44,-20),(-34,-6),(-40,8),(-30,24)],[.6,3,3,.6])
    o+=form(limb([(-48,30),(-30,10),(-40,-20),(-28,-50)],[2,9,8,1]),('#1c3a1c','#4c8a3a','#c4e07a'),3,2.6)
    return body+g(o,by(pose,'','translate(0 2) scale(1.12)','translate(10 8) rotate(17)'))
def shade():
    """The Matron on her way back: nothing to see of her yet but her eyes."""
    e=''.join(path(curve([(s*9,1,1),(s*31,-13,1),(s*25,1)]),'#d8ff5a')+path(oval(s*14,-25,4),'#d8ff5a') for s in(-1,1))
    return g(matron(),style='filter:brightness(0)')+e
POSED=dict(stalker=stalker,screamer=screamer,crawler=crawler,bloom=bloom,hatchling=hatchling,runner=runner,stowaway=stowaway,sleeper=sleeper,sentinel=sentinel)
THREATS=dict(**POSED,**{f'{n}-{p}':(lambda d=d,p=p:d(p)) for n,d in POSED.items() for p in('hit','hurt')},shade=shade,captain=captain,matron=matron,choir=choir,egg=egg,captain2=lambda:captain(True),matron2=lambda:matron(True),choir2=lambda:choir(True),**{'egg-'+p:(lambda p=p:egg(p)) for p in PRIZES},**{'egg-empty':shell})
