"""What is behind the threats, 600 by 340. The panel's own colour shows through, so most of it is black at some strength."""
from ink import *
import random
def sh(d,a): return path(d,K,opacity=a)
def st(d,w=3,a=.8,c=K): return path(d,'none',stroke=c,stroke_width=w,opacity=a,stroke_linejoin='round',stroke_linecap='round')
def hexa(z,cx=300,cy=140): return [(cx+x*z,cy+y*z) for x,y in((-150,-190),(150,-190),(250,-60),(250,120),(170,210),(-170,210),(-250,120),(-250,-60))]
def corridor():
    o=''; zs=[1.32,.92,.62,.4,.26]
    for i,z in enumerate(zs[:-1]):
        a,b=hexa(z),hexa(zs[i+1])
        for k in range(8):
            q=(k+1)%8; o+=sh(poly([a[k],a[q],b[q],b[k]]),[.34,.0,.12,.22,.3,.22,.12,.0][(k+6)%8]*.6+.05*i)
        for k in range(8): o+=st(f'M{f(a[k][0])} {f(a[k][1])}L{f(b[k][0])} {f(b[k][1])}',2.2,.45)
    for i,z in enumerate(zs):
        o+=st(poly(hexa(z)),[13,10,7,5,4][i],.72)
        for x,y in hexa(z*.985): o+=path(oval(x,y,3.4*z+1),K,opacity=.8)
    o+=sh(poly(hexa(.255)),.55)+st('M300 92V192',3,.9)
    for s in(-1,1):
        o+=path(box(300+s*34-9,120,18,7),'#fff0b0',opacity=.75)
        for k,w in((-.62,12),(-.5,7)):
            p=[(300+s*250*z,140+190*z*k) for z in(1.4,.92,.62,.4)]; o+=path(limb(p,[w*1.4,w,w*.6,w*.4]),K,opacity=.62)
        for z in(1.1,.76,.5): x=300+s*250*z; o+=st(f'M{f(x)} {f(140+30*z)}V{f(140+100*z)}',5*z,.5)+st(f'M{f(x-s*26*z)} {f(140+34*z)}V{f(140+98*z)}',5*z,.35)
    return o
def nest():
    o=''; R=random.Random(4)
    o+=sh(box(0,0,600,340),.12)
    for i in range(46):
        x,y=R.uniform(0,600),R.uniform(-10,300); r=R.uniform(15,34); d=curve([(x+math.cos(t)*r*R.uniform(.75,1.15),y+math.sin(t)*r*R.uniform(.75,1.2)) for t in[k*math.pi/4 for k in range(8)]]); o+=sh(d,R.choice((.16,.26,.5)))+st(d,2.6,.5)
    for i in range(15):
        x=i*44-6; l=R.uniform(40,150); o+=path(limb([(x-14,-10),(x,l*.4),(x+R.uniform(-9,9),l)],[34,12,1]),K,opacity=.8)
        if i%3==1: o+=path(oval(x+1,l+5,5,7),'#ffbe58',opacity=.7,stroke=K,stroke_width=2)
    for s in(0,1):
        for k in range(4): x=s*600+(1-2*s)*(20+k*34); o+=path(limb([(x,350),(x+(1-2*s)*20,230),(x-(1-2*s)*14,120),(x+(1-2*s)*40,-10)],[30-k*5,13,10,26-k*4]),K,opacity=.75-.12*k)
    for x,y,r in((40,318,34),(98,330,28),(150,338,20),(470,334,24),(520,320,33),(574,330,30),(232,342,16),(392,342,17)): o+=form(curve([(x,y-r*1.5),(x+r*.8,y-r*.4),(x+r*.7,y+r*.8),(x-r*.7,y+r*.8),(x-r*.8,y-r*.4)]),('#5a3408','#b87a22','#f0c060'),r*.3,3)+path(oval(x,y-r*.2,r*.28,r*.42),'#5a1a10')
    return o
def cargo():
    o=''; R=random.Random(9)
    for r,(y,h) in enumerate(((-20,92),(76,92),(172,92))):
        x=-40+r*26
        while x<620:
            w=R.choice((96,132,120))
            if abs(x+w/2-300)>(70 if r==0 else 104):
                a=R.choice((.18,.34,.48)); o+=sh(box(x,y,w-6,h-6),a)+''.join(st(f'M{x+9+k*12} {y+10}V{y+h-16}',3.4,.4) for k in range(int((w-18)/12)))+st(box(x,y,w-6,h-6),5,.8)
                if R.random()<.5: o+=path(box(x+18,y+26,34,20),'#fff0c8',opacity=.5)+text(x+35,y+42,f'{R.randrange(10,99)}',16,K,'Bangers',opacity=.8)
            x+=w
    for x,l in((236,96),(372,62)): o+=''.join(path(oval(x,k*13-4,4.4,7.4),'none',stroke=K,stroke_width=3.4,opacity=.85) for k in range(int(l/13)))+path(f'M{x} {l}v10a13 13 0 1 1 -13 13','none',stroke=K,stroke_width=6,opacity=.9)
    o+=path(curve([(60,345),(150,286),(300,270),(450,286),(540,345)]),K,opacity=.82)
    for i in range(13): x=84+i*36; y=274+abs(x-300)**2/1250; o+=path(limb([(x,y+12),(x+(300-x)*.05,y-14),(x+(300-x)*.12,y-26)],[10,7,.6]),K)
    for x,y,r in((120,312,15),(176,306,19),(424,306,18),(480,314,15),(238,320,14),(366,322,13)): o+=form(oval(x,y,r,r*1.2),('#5a3408','#e09a34','#ffe08a'),r*.3,2.8)
    return o
def quarters():
    """The crew's mess, which has begun to sing."""
    o=sh(box(0,0,600,340),.08)
    for i in range(5):
        x=300+(i-2)*142; d=f'M{x-58} 300V96Q{x-58} 20 {x} 4Q{x+58} 20 {x+58} 96V300Z'; o+=sh(d,.3 if i%2 else .2)+st(d,8,.75)+st(f'M{x-46} 300V98Q{x-46} 34 {x} 20Q{x+46} 34 {x+46} 98V300',2.4,.5)
    R=random.Random(3)
    for i in range(5):
        for r in range(4):
            x=300+(i-2)*142+(r%2-.5)*36+R.uniform(-4,4); y=74+r*50; w=R.uniform(13,18); h=w*R.uniform(.7,1.15)
            o+=path(oval(x,y,w+5,h+5),'#c88098',opacity=.42)+path(oval(x,y,w,h),K,opacity=.92)
            for k in range(-2,3): o+=path(fang(x+k*w*.32,y-h*.92+abs(k)*1.8,5,h*.7),'#fff6e0',opacity=.8)+path(fang(x+k*w*.32+2,y+h*.92-abs(k)*1.8,4.4,-h*.5),'#fff6e0',opacity=.7)
    for s in(-1,1): o+=path(poly([(300+s*70,292),(300+s*310,300),(300+s*330,345),(300+s*96,345)]),K,opacity=.85)+st(f'M{300+s*80} 284L{300+s*310} 290',8,.9)
    for x in(158,442): o+=st(f'M{x} -5V34',3,.9)+path(poly([(x-24,48),(x-12,32),(x+12,32),(x+24,48)]),K,opacity=.9)+path(oval(x,49,20,4),'#fff0b0',opacity=.8)
    return o
def command():
    """The bridge: a wide window onto nothing, and the chair."""
    R=random.Random(12); w=poly([(70,22),(530,22),(590,120),(548,206),(52,206),(10,120)]); o=sh(box(0,0,600,340),.35)+path(w,'#0a0c1c')
    s=''.join(path(oval(R.uniform(10,590),R.uniform(20,206),R.choice((1,1.3,2.2))),'#e8f0ff',opacity=R.uniform(.5,1)) for _ in range(90))
    s+=path(oval(452,196,92),'#2a3a5a')+path(oval(430,180,92),'#6a88a8',opacity=.8)+path(oval(462,206,88),'#22304e')+path(limb([(300,232),(452,190),(600,120)],[1,9,1]),'#c0d0e0',opacity=.8)
    o+=clip(w,s)+st(w,13,.95)
    for a,b in((190,150),(410,450)): o+=st(f'M{a} 22L{b} 206',9,.95)
    for s in(-1,1):
        o+=path(poly([(300+s*120,238),(300+s*310,222),(300+s*310,345),(300+s*150,345)]),K,opacity=.92)
        for i in range(12): o+=path(box(300+s*(160+(i%6)*24)-6,250+(i//6)*22+(6-(i%6)*2),12,8,2),R.choice(('#ff5a3a','#ffc62e','#7af0ff')),opacity=.85)
    o+=path(curve([(238,345,1),(226,240),(238,112),(300,92),(362,112),(374,240),(362,345,1)]),K,opacity=.88)+path(curve([(256,345,1),(246,240),(256,134),(300,116),(344,134),(354,240),(344,345,1)]),'#3a0c14',opacity=.9)
    return o
def cabins():
    """The way past the crew's cabins: round arches, and a sleeping pod behind each."""
    def arch(z): return curve([(300-215*z,140+215*z,1),(300-250*z,140+40*z),(300-190*z,140-130*z),(300,140-190*z),(300+190*z,140-130*z),(300+250*z,140+40*z),(300+215*z,140+215*z,1)],t=.9)
    o=sh(box(0,0,600,340),.14); zs=[1.3,.92,.64,.43,.28]
    for i,z in enumerate(zs): o+=sh(arch(z),.13+.03*i)
    # floor boards run into the dark
    for x in(-215,-110,0,110,215): o+=st(f'M{f(300+x*1.4)} {f(140+215*1.4)}L{f(300+x*.28)} {f(140+215*.28)}',2.6,.5)
    for s in(-1,1):
        for z,q in((1.12,.94),(.79,.67),(.54,.46)):
            x=300+s*232*(z+q)/2; w=30*z; h=74*z; y=140+66*z
            o+=form(box(x-w,y-h,w*2,h*2,w*.9),('#161a2c','#48527c','#98a8dc'),6*z,3.6*z+1)
            open_=(s,z) in((1,1.12),(-1,.54)); o+=path(box(x-w*.66,y-h*.78,w*1.32,h*1.5,w*.6),K if open_ else '#8ae0f0',opacity=1 if open_ else .85,stroke=K,stroke_width=3*z)
            if not open_: # someone is still in it
                o+=path(oval(x,y-h*.4,w*.3,w*.38),K,opacity=.8)+path(curve([(x-w*.5,y+h*.6,1),(x-w*.44,y-h*.02),(x,y-h*.16),(x+w*.44,y-h*.02),(x+w*.5,y+h*.6,1)]),K,opacity=.8)+path(limb([(x-w*.4,y-h*.55),(x-w*.44,y+h*.3)],[1,5*z,1]),'#fffaf0',opacity=.8)
            else: o+=path(poly([(x-w*1.1,y-h*.5),(x-w*.7,y-h*.7),(x-w*.8,y+h*.5),(x-w*1.3,y+h*.4)]),'#8ae0f0',stroke=K,stroke_width=3*z,opacity=.8)
            o+=path(oval(x,y-h*1.17,5*z),'#ff5a4a' if open_ else '#5cf0a0',stroke=K,stroke_width=2.4*z)
    for i,z in enumerate(zs): o+=st(arch(z),[17,12,9,6,4][i],.82)+st(arch(z*.95),[3,2.4,2,1.4,1][i],.5)
    o+=path(arch(.27),K,opacity=.7)
    for z in(1.02,.7,.47): o+=path(oval(300,140-184*z,26*z,8*z),'#fff0b0',opacity=.85,stroke=K,stroke_width=3*z)+path(poly([(300-26*z,140-180*z),(300+26*z,140-180*z),(300+70*z,140+20*z),(300-70*z,140+20*z)]),'#fff0b0',opacity=.07)
    return o
def bridgeway():
    """The last corridor: glass on both sides with nothing behind it, and the bridge at the end."""
    R=random.Random(6)
    def cut(z): return [(300+x*z,140+y*z) for x,y in((-120,-180),(120,-180),(270,-90),(230,130),(170,210),(-170,210),(-230,130),(-270,-90))]
    o=sh(box(0,0,600,340),.3); zs=[1.36,.94,.64,.43,.29]
    for i,z in enumerate(zs[:-1]):
        a,b=cut(z),cut(zs[i+1])
        for k in(2,6):
            q=(k+1)%8; w=poly([a[k],a[q],b[q],b[k]]); o+=path(w,'#0a0c1c')+clip(w,''.join(path(oval(R.uniform(0,600),R.uniform(10,300),R.choice((1,1.5,2.4))),'#e8f0ff') for _ in range(70)))
        if i<2: w=poly([a[2],a[3],b[3],b[2]]); o+=clip(w,path(oval(560,200,86),'#7a3a4a')+path(oval(544,186,80),'#c87a6a')+path(limb([(440,240),(560,196),(660,140)],[1,8,1]),'#ffe0b0'))
        for k,v in((0,.5),(1,.3),(7,.3),(4,.25),(3,.55),(5,.55)): q=(k+1)%8; o+=sh(poly([a[k],a[q],b[q],b[k]]),v)
        for k in range(8): o+=st(f'M{f(a[k][0])} {f(a[k][1])}L{f(b[k][0])} {f(b[k][1])}',6-i,.85)
        for t in(.33,.66): # the glazing bars
            for k in(2,6): p=[a[k][j]*(1-t)+b[k][j]*t for j in(0,1)]; q=[a[(k+1)%8][j]*(1-t)+b[(k+1)%8][j]*t for j in(0,1)]; o+=st(f'M{f(p[0])} {f(p[1])}L{f(q[0])} {f(q[1])}',4-i*.7,.9)
        # hazard stripes along the floor, on both sides
        for s in(-1,1):
            for n in range(6):
                u,v=[z+(zs[i+1]-z)*w for w in((n)/6,(n+.5)/6)]; o+=path(poly([(300+s*150*u,140+210*u),(300+s*122*u,140+210*u),(300+s*122*v,140+210*v),(300+s*150*v,140+210*v)]),'#ffd02e',opacity=.85)
    for i,z in enumerate(zs): o+=st(poly(cut(z)),[19,13,9,6,4][i],.92)
    d=cut(.285); o+=path(poly(d),'#1a0c12')+path('M300 88V200',stroke='#ff5a3a',stroke_width=4)+path(box(284,72,32,9,2),'#ff5a3a',stroke=K,stroke_width=2.4)+st(poly(d),5,1)
    for z in(1.1,.74,.5):
        for s in(-1,1): o+=path(poly([(300+s*30*z,140-180*z),(300+s*90*z,140-180*z),(300+s*82*z,140-168*z),(300+s*34*z,140-168*z)]),'#ff8a5a',opacity=.9,stroke=K,stroke_width=2.6*z)
    for q,w in(([(120,-10),(170,60),(250,20),(330,-10)],7),([(330,-10),(400,74),(470,30),(500,-10)],9),([(386,40),(392,90),(380,122)],5)): o+=path(limb(q,[w,w,w,w*.6]),K,opacity=.95)
    o+=path(poly([(380,118),(371,132),(380,129),(384,142),(388,127),(397,128)]),'#fff6c0',stroke=K,stroke_width=2)
    return o
# ---- what is wrong with a corridor
def steam():
    o=path(limb([(-10,40),(150,34),(300,42),(450,34),(610,40)],[17,17,17,17,17]),'#4a5464',stroke=K,stroke_width=3.6)
    for x in(70,232,404,540): o+=path(box(x-7,24,14,30,2),'#8a98a8',stroke=K,stroke_width=3)
    for x,s in((150,1),(322,-1),(478,1)):
        o+=path(poly([(x-9,46),(x-2,36),(x+3,44),(x+10,38),(x+6,50)]),K)
        o+=path(curve([(x,48,1),(x+s*16,84),(x+s*8,120),(x+s*34,156),(x+s*22,206),(x+s*62,232),(x+s*92,196),(x+s*76,150),(x+s*88,112),(x+s*52,88),(x+s*30,66)]),'#fffaf0',opacity=.82,stroke=K,stroke_width=3)+st(f'M{x+s*30} 104Q{x+s*48} 122 {x+s*40} 146M{x+s*50} 170Q{x+s*66} 180 {x+s*58} 204',2.6,.6)
    return o
def cold():
    R=random.Random(2); o=''
    for i in range(26):
        x=i*24.5-4; l=R.uniform(26,96); o+=path(fang(x,-6,23,l),'#c8ecff',stroke=K,stroke_width=2.6,opacity=.92)+path(limb([(x-4,0),(x-3,l*.4)],[4,.6]),'#ffffff')
    o+=path(curve([(-10,300),(80,284),(170,300),(290,288),(420,302),(520,286),(610,298),(610,360,1),(-10,360,1)]),'#d8f2ff',opacity=.85,stroke=K,stroke_width=3)
    for _ in range(26): x,y=R.uniform(0,600),R.uniform(70,280); o+=path(oval(x,y,R.uniform(1.6,3.6)),'#ffffff',opacity=.85)
    return o
def thin():
    o=''
    for x in(96,504):
        o+=path(box(x-62,62,124,84,5),'#4a5464',stroke=K,stroke_width=4)+path(box(x-50,72,100,64),K)+''.join(path(poly([(x-48,y),(x-14+k*5,y+2),(x-22+k*9,y+9),(x-48,y+8)]),'#8a98a8',stroke=K,stroke_width=2) for k,y in enumerate((76,92,108,124)))+''.join(path(poly([(x+48,y),(x+20-k*4,y-3),(x+26,y+10),(x+48,y+8)]),'#8a98a8',stroke=K,stroke_width=2) for k,y in enumerate((78,94,110,126)))
    for i,y in enumerate((172,190,206,226)):
        for s in(-1,1): o+=path(limb([(300+s*20,y+20),(300+s*110,y+26-i*4),(300+s*(196-i*8),152)],[.6,4,1]),'#fffaf0',opacity=.7)
    return o
def fuel():
    o=path(curve([(20,322),(120,290),(250,300),(330,284),(470,296),(590,318),(560,360),(40,360)]),'#1a1014',stroke=K,stroke_width=4)
    for x,y,w in((130,314,44),(300,306,56),(470,316,46)): o+=path(limb([(x-w,y),(x,y-7),(x+w,y+2)],[1,7,1]),'#c050a0',opacity=.75)+path(limb([(x-w*.7,y+8),(x,y+2),(x+w*.8,y+9)],[1,5,1]),'#4ab8d0',opacity=.75)
    for x,y,a in((74,262,78),(548,250,-68)):
        o+=g(form(box(-27,-38,54,76,5),('#6a1410','#d8381f','#ff8a5a'),9,3.6)+path(box(-27,-16,54,5),K)+path(box(-27,12,54,5),K)+path('M0 -9L11 9H-11Z','#ffd02e',stroke=K,stroke_width=2.4),f'translate({x} {y}) rotate({a})')
    return o
def breach():
    R=random.Random(8); p=[]
    for i in range(22): a=2*math.pi*i/22; r=(1 if i%2 else .74)*R.uniform(.9,1.1); p.append((446+math.cos(a)*142*r,104+math.sin(a)*96*r))
    o=path(poly(p),'#07080f',stroke=K,stroke_width=7,stroke_linejoin='miter')+clip(poly(p),''.join(path(oval(R.uniform(300,590),R.uniform(10,200),R.choice((1.1,1.6,2.6))),'#f0f6ff') for _ in range(60)))
    for i in range(1,22,2): x,y=p[i]; u=(x-446)/142; v=(y-104)/96; o+=path(poly([(x-v*9,y+u*9),(x+v*9,y-u*9),(x-u*24,y-v*22)]),'#94a4b4',stroke=K,stroke_width=2.6)
    for x,y,a,z in((250,120,20,1),(190,200,-30,1.3),(292,56,60,.8),(130,104,10,.7),(270,230,40,.9)): o+=g(path(poly([(-13,-6),(4,-10),(14,2),(-3,9)]),'#94a4b4',stroke=K,stroke_width=2.6),f'translate({x} {y}) rotate({a}) scale({z})')+path(limb([(x-50,y+22),(x-18,y+8)],[.6,3]),'#fffaf0',opacity=.7)
    return o
def stall():
    """The Trader's corner: shelves of salvage and lamps on wires."""
    o=sh(box(0,0,600,340),.12)
    for y in(96,190,284): o+=sh(box(-10,y,620,11),.75)+sh(box(-10,y+11,620,16),.25)
    R=random.Random(4)
    for y in(96,190,284):
        x=-6
        while x<600:
            w=R.uniform(16,46); h=R.uniform(18,66); k=R.randrange(4)
            d=box(x,y-h,w,h,3) if k<2 else curve([(x,y),(x+w*.1,y-h*.6),(x+w*.35,y-h),(x+w*.65,y-h),(x+w*.9,y-h*.6),(x+w,y)]) if k==2 else oval(x+w/2,y-w/2,w/2,w/2)
            o+=sh(d,R.uniform(.3,.6))+st(d,3,.7)
            if k==0: o+=st(f'M{f(x)} {f(y-h*.5)}H{f(x+w)}',2.4,.6)
            x+=w+R.uniform(2,22)
    for x,y in((70,46),(210,30),(390,34),(534,50)): o+=st(f'M{x} -4V{y}',3,.9)+path(poly([(x-20,y+14),(x-8,y),(x+8,y),(x+20,y+14)]),K)+path(oval(x,y+17,9,8),'#fff0b0',stroke=K,stroke_width=2.6)+path(poly([(x-20,y+22),(x+20,y+22),(x+70,340),(x-70,340)]),'#fff0b0',opacity=.07)
    return o
SCENES=dict(stall=stall,corridor=corridor,cabins=cabins,bridgeway=bridgeway,nest=nest,cargo=cargo,quarters=quarters,command=command,steam=steam,cold=cold,thin=thin,fuel=fuel,breach=breach)
# ---- the ship from above, 390 by 560, with nine rows of three rooms
def deck(n):
    c=[('#26323e','#4a6272','#8fb0ba'),('#2c1f44','#5a4484','#a892d8'),('#3a1420','#7e2c3c','#d8707a')][n-1]; tr=['#f0a828','#62c2a4','#ffc62e'][n-1]; o=''
    hull=[[(40,540,1),(28,470),(24,300),(30,110,1),(92,44,1),(150,14,1),(195,8)],[(60,544,1),(26,470),(18,330),(30,180),(84,74),(140,22),(195,6)],[(52,540,1),(18,500,1),(40,400),(34,260),(66,130),(130,46),(195,-6,1)]][n-1]
    wings=[[(26,250,1),(2,262,1),(0,420,1),(28,440,1)],[(20,300,1),(0,350),(4,430),(28,456,1)],[(38,330,1),(0,470,1),(4,520,1),(34,500,1)]][n-1]
    for x in(100,195,290): o+=form(curve([(x-24,528,1),(x+24,528,1),(x+15,538),(x,558,1),(x-15,538)]),('#a02010','#ff6a24','#ffd05a'),6,3)
    for w in(wings,mir(wings,195)): o+=form(curve(w,t=.6),c,8,4)
    h=hull+mir(hull[:-1],195)[::-1]; d=curve(h,t=.7); o+=form(d,c,20,5)
    i=''
    for r in range(1,9): y=560-560*r/9; i+=st(f'M20 {f(y)}H370',2.6,.3)
    for x in(133,257): i+=st(f'M{x} 70V540',2.6,.22)
    R=random.Random(n)
    for _ in range(26): x,y=R.choice((50,133,195,257,340))+R.uniform(-16,16),R.uniform(70,530); i+=sh(box(x,y,R.uniform(10,30),R.uniform(4,10)),.22)
    i+=''.join(path(box(x,y,5,14),tr,opacity=.85,stroke=K,stroke_width=1.6) for x in(43,342) for y in range(150,500,62))
    o+=clip(d,i); o+=st(d,5,1)
    return o
