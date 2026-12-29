"""One picture for every card, relic, rest and trader's upgrade. Each fits in 80 by 64 around 0,0."""
import math
from ink import *
from crew import SUIT, crew
import threats
CC=dict(red=SUIT['Marine'],blue=('#0c4a78','#2f9ad8','#b8ecff'),yellow=SUIT['Engineer'],dark=('#20242e','#4a5464','#8a98a8'),white=('#8a8a80','#f0ead2','#ffffff'),
    green=SUIT['Medic'],violet=SUIT['Android'],steel=('#3a4658','#94a4b4','#e4eef4'),pink=('#7a1030','#e8506a','#ffb0b0'),brown=('#3a2212','#8a5a34','#d0a070'),gold=('#8a5410','#ffc62e','#fff2a8'),fire=('#a02010','#ff6a24','#ffb84a'))
def F(d,c,k=3.4,o=2.6): return form(d,CC[c],k,o,hatch=False)
def T(s,x=0,y=0,a=0,z=1): return g(s,f'translate({x} {y}) rotate({a}) scale({z})')
def L(p,w=2.4,c=K): return path(limb(p,[w*.4,w,w,w*.4] if len(p)>2 else [w,w]),c)
def star(r,q,n=10,x=0,y=0,a0=-90): return poly([(x+math.cos(math.radians(a0+i*180/n))*(q if i%2 else r),y+math.sin(math.radians(a0+i*180/n))*(q if i%2 else r)) for i in range(2*n)])
def flame(z=1,x=0,y=0,a=0):
    return T(F(curve([(0,26),(-17,18),(-20,0),(-10,-12),(-12,-24,1),(2,-16),(6,-32,1),(18,-10),(20,8),(15,21)]),'fire')+F(curve([(0,24),(-9,16),(-9,4),(-1,-6,1),(8,6),(8,17)]),'gold',2.4,2),x,y,a,z)
def bolt(z=1,x=0,y=0,a=0,c='gold'): return T(F(poly([(6,-28),(-16,4),(-3,4),(-9,28),(17,-6),(3,-6),(14,-28)]),c),x,y,a,z)
def heart(z=1,x=0,y=0,a=0,c='pink'): return T(F(curve([(0,24,1),(-24,0),(-22,-18),(-10,-22),(0,-11,1),(10,-22),(22,-18),(24,0)]),c,4.4),x,y,a,z)
def shield(c='blue',z=1,x=0,y=0): return T(F(curve([(0,-28,1),(12,-22),(25,-21,1),(23,6),(0,28,1),(-23,6),(-25,-21,1),(-12,-22)]),c,4.6),x,y,0,z)
def gear(r,c,x=0,y=0,n=8,hole=.4):
    p=[]
    for i in range(n):
        for d,q in((-.32,.76),(-.2,1),(.2,1),(.32,.76)): t=2*math.pi*(i+d)/n; p.append((x+math.cos(t)*r*q,y+math.sin(t)*r*q))
    return F(poly(p),c)+path(oval(x,y,r*hole),K)
def fist(c='red',z=1,x=0,y=0,a=0): return T(F(box(-18,-14,36,27,7),c)+''.join(F(box(-19+i*9.4,-19,9.6,17,4),c,2,2.2) for i in range(4))+F(limb([(-19,3),(-4,5),(6,2)],[10,10,8]),c,2.4,2.2)+F(box(-13,13,26,12,2),'dark',2.4),x,y,a,z)
def arrow(x,y,a,z=1,c='white'): return T(F(poly([(-14,-4),(2,-4),(2,-12),(17,0),(2,12),(2,4),(-14,4)]),c,2.4),x,y,a,z)
def gun(c='red',barrel=30): return F(limb([(-32,10),(-22,6),(-14,3)],[16,13,9]),c)+F(poly([(-16,-7),(12,-11),(16,4),(-12,10)]),c)+F(poly([(-8,8),(1,6),(4,21),(-5,22)]),'dark')+F(limb([(14,-4),(barrel,-8)],[7,6]),'dark')+F(poly([(-9,-8),(6,-11),(5,-16),(-8,-13)]),'dark')
def muzzle(x,y,z=1): return T(F(curve([(0,0),(8,-12,1),(9,-4),(20,-4,1),(10,1),(14,10,1),(4,6)]),'gold',2),x,y,0,z)
def syringe(c): return F(box(-6,-34,12,7,2),'white')+F(box(-2.5,-28,5,12),'dark')+F(box(-9,-17,18,34,3),c)+F(box(-13,-20,26,6,2),'white')+F(box(-5,17,10,6,1),'white')+F(limb([(0,23),(0,37)],[2.4,.6]),'dark')+L([(-4,-10),(-4,8)],3,'#ffffff')
def snow(z=1,x=0,y=0,c='#d8f4ff'):
    s=''
    for i in range(6): s+=g(''.join(path(d,'none',stroke=q,stroke_width=w,stroke_linecap='round') for q,w in((K,8.4),(c,3.6)) for d in('M0 0V-26M0 -16L-7 -23M0 -16L7 -23',)),f'rotate({i*60})')
    return T(s+g(''.join(path('M0 0V-26M0 -16L-7 -23M0 -16L7 -23','none',stroke=c,stroke_width=3.6,stroke_linecap='round',transform=f'rotate({i*60})') for i in range(6))),x,y,0,z)
def drop(z,x,y,c='blue',a=0): return T(F(curve([(0,-20,1),(12,2),(10,14),(0,19),(-10,14),(-12,2)]),c,3),x,y,a,z)
def helmet(who,z=.62,x=0,y=8): return T(crew(who),x,y,0,z)
def turret(c='yellow'): return ''.join(F(limb([(0,6),(s*22,28)],[7,5]),'dark',2) for s in(-1,1))+F(limb([(0,4),(0,28)],[8,6]),'dark',2)+F(box(-18,-16,30,22,5),c)+F(box(10,-13,22,6,2),'dark',2)+F(box(10,-4,22,6,2),'dark',2)+path(oval(-6,-5,5.4),'#ff5a4a',stroke=K,stroke_width=2.4)
def bottle(c,w=11): return F(box(-5,-29,10,10,2),'dark',2)+F(curve([(-5,-19),(5,-19),(w+3,-6),(w+3,24,1),(-w-3,24,1),(-w-3,-6)]),c,4)
def gauge(c,a): return F(oval(0,2,27),c)+F(oval(0,2,20),'white')+''.join(path(limb([(math.cos(t)*13,2+math.sin(t)*13),(math.cos(t)*18,2+math.sin(t)*18)],[2.6,2.6]),K) for t in[math.radians(v) for v in range(150,400,35)])+T(F(limb([(-7,0),(19,0)],[6,1]),'red',1,2),0,2,a)+F(oval(0,2,4.5),'dark',1.6)
def crystal(c,z=1,x=0,y=0,a=0): return T(F(poly([(-9,24),(-12,-12),(0,-28),(12,-12),(9,24)]),c)+L([(0,-26),(2,-8),(1,22)],2)+L([(-11,-11),(2,-8),(11,-11)],2),x,y,a,z)
def lungs(c): return ''.join(F(curve([(s*4,-8,1),(s*14,-22),(s*24,-4),(s*27,18),(s*18,25),(s*5,16)]),c) for s in(-1,1))+F(limb([(0,-30),(0,-6)],[8,8]),'white',2)
def tank(c,x=0,a=0): return T(F(box(-9,-18,18,44,8),c)+F(box(-4,-28,8,11,2),'dark',2)+F(limb([(-10,-24),(10,-24)],[4,4]),'dark',1.4,2)+path(box(-7,2,14,6),'#f6f0d6'),x,0,a)
def boot(c): return F(curve([(-14,-26,1),(8,-26,1),(8,2),(26,10),(29,22,1),(-16,22,1)]),c,5)+F(box(-18,20,48,8,2),'dark',2)+''.join(L([(-8,y),(0,y+2),(8,y)],3) for y in(-12,-3,6))
def nut(c,r=26): return F(poly([(math.cos(math.radians(a))*r,math.sin(math.radians(a))*r) for a in range(0,360,60)]),c,4.4)+path(oval(0,0,r*.45),'#efe6cf',stroke=K,stroke_width=3)
def syr(c): return T(syringe(c),0,0,38,.86)
def saw(): return gear(22,'steel',0,0,12,.3)
CARDS=dict(
 tracer=lambda: T(gun('red',24),-12,12,-18,.8)+''.join(path(limb([(6+i*3,-4+i*7),(38,-24+i*7)],[1,5,1]),'#ffd02e',stroke=K,stroke_width=1.6) for i in range(2))+path(oval(24,-17,11),'none',stroke=K,stroke_width=6)+path(oval(24,-17,11),'none',stroke='#ff4a3a',stroke_width=2.8)+path('M24 -31V-23M24 -11V-3M10 -17H18M30 -17H38',stroke='#ff4a3a',stroke_width=2.6),
 cover=lambda: shield('red',.92,-13,2)+T(gun('dark'),8,-2,-6,.82)+muzzle(33,-10,.7),
 auto=lambda: T(gun('red',26),-12,0,0,.92)+''.join(muzzle(15+i*3,y,z) for i,(y,z) in enumerate(((-22,.6),(-8,.95),(9,.6))))+''.join(T(F(box(-2.6,-6,5.2,12,1),'gold',1.4,1.8),x,y,a) for x,y,a in((-20,-20,-30),(-6,-26,20),(-30,-8,-70))),
 triage=lambda: T(F(box(-14,-22,28,42,2),'white',4)+path(box(-9,-15,18,5),'#e8304a')+path(box(-9,-7,18,5),'#ffc62e')+path(box(-9,1,18,5),'#1f9a62')+F(oval(0,-24,4),'dark',1.4,2),-14,2,-10)+T(F('M-6 -17H6V-6H17V6H6V17H-6V6H-17V-6H-6Z','green',4),15,3,0,1.05),
 button=lambda: F(box(-27,4,54,22,5),'yellow',5)+''.join(clip(box(-27,4,54,22,5),path(poly([(x,28),(x+7,28),(x+19,2),(x+12,2)]),K)) for x in(-38,-20,-2,16))+F(box(-18,-3,36,11,3),'dark',3)+F(curve([(-15,-2,1),(-14,-16),(0,-22),(14,-16),(15,-2,1)]),'red',4)+''.join(L([(math.cos(a)*24,-6+math.sin(a)*22),(math.cos(a)*32,-6+math.sin(a)*29)],3) for a in(-2.7,-2.1,-1.57,-1,-.45)),
 relay=lambda: T(turret(),-15,4,0,.7)+T(turret(),19,7,0,.52)+path('M-14 -13Q2 -34 19 -9','none',stroke=K,stroke_width=7.4)+path('M-14 -13Q2 -34 19 -9','none',stroke='#7af0ff',stroke_width=3)+bolt(.4,2,-23,10,'white'),
 life=lambda: F(box(-24,-12,48,38,4),'yellow',5)+F(oval(0,6,14),'white',3)+path('M-12 7H-5L-2 0L2 13L5 7H12','none',stroke='#1f9a62',stroke_width=3)+F(box(-16,-22,12,10,2),'green',2)+F(box(4,-22,12,10,2),'blue',2)+path('M-10 -22Q-10 -31 0 -31Q10 -31 10 -22','none',stroke=K,stroke_width=6)+path('M-10 -22Q-10 -31 0 -31Q10 -31 10 -22','none',stroke='#e4eef4',stroke_width=2.6),
 shaped=lambda: F(poly([(-30,-18),(-12,-18),(4,-6),(4,8),(-12,20),(-30,20)]),'yellow',4)+F(box(-34,-12,8,26,2),'red',2)+T(F(poly([(-4,-7),(34,0),(-4,7)]),'fire',2),5,1)+F(poly([(24,-28),(30,-28),(29,-8),(24,-5)]),'steel',2)+F(poly([(24,30),(30,30),(29,10),(24,6)]),'steel',2)+''.join(L([(32,y),(38,y*1.6)],2.4) for y in(-6,8)),
 lockdown=lambda: F(box(-28,-26,56,52,3),'steel',5)+''.join(F(poly([(-26,y),(26,y),(26,y+9),(0,y+15),(-26,y+9)]),'dark',2,2.2) for y in(-22,-10))+F(box(-12,2,24,20,3),'violet',3)+path('M-7 3V-3Q-7 -10 0 -10Q7 -10 7 -3V3','none',stroke=K,stroke_width=8)+path('M-7 3V-3Q-7 -10 0 -10Q7 -10 7 -3V3','none',stroke='#dfe6ff',stroke_width=3.4)+path(oval(0,11,3.4),K)+path('M0 11V17',stroke=K,stroke_width=3),
 purge=lambda: ''.join(T(flame(.62),x,y,a) for x,y,a in((-20,10,-14),(22,10,14)))+flame(.95,0,4)+F(poly([(-32,-30),(32,-30),(26,-20),(-26,-20)]),'violet',3)+''.join(F(box(x-4,-21,8,7,1),'dark',1.6,2) for x in(-18,0,18)),
 slowburn=lambda: F(curve([(-12,28,1),(-13,-2),(13,-2),(12,28,1)]),'white',4)+L([(0,-2),(0,-9)],2.6)+flame(.5,0,-18)+F(curve([(-13,0),(-8,-3),(-6,10),(-10,13)]),'white',1.4,2)+F(curve([(-26,30,1),(-20,22),(20,22),(26,30,1)]),'gold',2),
 scav=lambda: F(curve([(-24,-2),(-14,-18),(14,-18),(24,-2),(20,26),(-20,26)]),'brown',5)+F(box(-16,-24,32,9,2),'gold',2)+T(F('M-4 -11H4V-4H11V4H4V11H-4V4H-11V-4H-4Z','green',2.4),0,6)+T(nut('steel',8),-22,-20)+T(gear(9,'steel'),22,-22),
 held=lambda: F(oval(0,-1,25,27),'blue',5)+L([(-15,-8),(-9,-5),(-3,-8)],2.8)+L([(3,-8),(9,-5),(15,-8)],2.8)+F(curve([(-23,3),(-16,-1),(-13,10),(-20,14)]),'pink',2,2)+F(curve([(23,3),(16,-1),(13,10),(20,14)]),'pink',2,2)+path(oval(0,11,3.4),K)+''.join(path(oval(x,y,r),'#e0f6ff',stroke=K,stroke_width=2) for x,y,r in((27,-20,5),(33,-6,3),(-29,-22,4))),
 barbs=lambda: ''.join(T(F(poly([(-5,0),(5,0),(0,-13)]),'steel',2,2.2),math.cos(math.radians(a))*22,math.sin(math.radians(a))*22,a+90) for a in range(0,360,40))+T(F(oval(0,0,24),'yellow',5)+F(oval(0,0,11),'steel',3),0,0)+T(F(poly([(-5,3),(5,3),(0,-15)]),'steel',2,2.2),0,0),
 echo=lambda: ''.join(path(oval(-8,0,r,r*1.05),'none',stroke=K,stroke_width=7)+path(oval(-8,0,r,r*1.05),'none',stroke=c_,stroke_width=3.2) for r,c_ in((31,'#7c8ae0'),(22,'#62c2a4')))+T(F(box(-10,-15,20,30,3),'red',3),-8,0,-6)+T(F(box(-10,-15,20,30,3),'yellow',3),14,2,10),
 crowbar=lambda: T(path('M-3 30V-14Q-3 -28 11 -26L15 -20Q5 -20 5 -12V30Z','#d8281a',stroke=K,stroke_width=3.4,stroke_linejoin='round')+path('M-3 30L-6 36H8L5 30Z','#94a4b4',stroke=K,stroke_width=2.6)+path('M0 24V-12','none',stroke='#ff9a7a',stroke_width=2.4),-8,0,28)+T(F(curve([(0,-16,1),(10,-2),(8,11),(-8,11),(-10,-2)]),'gold',3)+path('M-8 0L-3 -4L0 2L5 -4L9 0','none',stroke=K,stroke_width=2.4),20,14),
 burst=lambda: T(gun(),-6,0)+muzzle(27,-8,.7),
 shotgun=lambda: ''.join(T(F(box(-8,-24,16,34,3),'red')+F(box(-9,8,18,16,2),'yellow')+F(box(-8,-24,16,6,2),'dark'),x,y,a) for x,y,a in((-15,-1,-12),(16,-1,10),(0,4,-2))),
 flare=lambda: F(poly([(4,-28),(22,-16),(12,-10),(27,-1,),(10,0),(14,14),(3,3),(-6,14),(-6,0),(-20,0),(-8,-10),(-16,-22),(-2,-16)]),'gold')+T(F(box(-6,-2,12,34,3),'red')+F(box(-6,6,12,6),'white',1.6,2),-6,4,28),
 brace=lambda: shield('red')+T(F(box(-20,-4,40,8,2),'dark',2),0,-6,-24)+T(F(box(-20,-4,40,8,2),'dark',2),0,8,-24),
 butt=lambda: T(F(poly([(-30,-9),(-8,-6),(20,-8),(22,4),(-6,6),(-28,16)]),'brown')+F(box(16,-7,18,9,2),'dark',2),-2,4,-32)+T(F(star(13,6,7),'gold',2),-26,17),
 breach=lambda: F(box(-24,-13,48,32,4),'dark')+''.join(F(box(-20+i*14,-18,12,34,3),'red') for i in range(3))+F(box(-22,-5,44,8,2),'dark',2)+path(limb([(6,-18),(14,-30),(24,-22),(28,-28)],[3,3,3,3]),K)+F(star(8,3.4,6,28,-27),'gold',1.6,2),
 sedate=lambda: syr('blue'), adren=lambda: syr('red')+bolt(.5,-24,-14),
 pulse=lambda: heart(1.05)+path('M-34 2H-15L-9 -10L-1 14L6 -4L10 2H34','none',stroke=K,stroke_width=8,stroke_linejoin='round')+path('M-34 2H-15L-9 -10L-1 14L6 -4L10 2H34','none',stroke='#fffaf0',stroke_width=3.4,stroke_linejoin='round'),
 rivet=lambda: F(poly([(-20,-14),(16,-16),(18,2),(-18,2)]),'green')+F(poly([(-16,2),(-2,2),(-6,26),(-20,24)]),'dark')+F(box(16,-13,14,10,2),'steel',2)+F(box(-24,-20,14,8,2),'dark',2)+''.join(F(limb([(x,22),(x,12)],[5,8]),'steel',1.4,2) for x in(8,18,28)),
 dress=lambda: T(F(box(-28,-12,56,24,11),'white',4)+F(box(-11,-12,22,24),'pink',2)+''.join(path(oval(x,y,1.7),K) for x in(-20,20) for y in(-5,5)),0,0,-28)+T(path('M-3 -9H3V-3H9V3H3V9H-3V3H-9V-3H-3Z','#fffaf0'),0,0,-28),
 bandage=lambda: F(oval(-6,0,22,24),'white',5)+F(oval(-6,0,10,11),'brown',2)+path(oval(-6,0,4.6,5),K)+F(poly([(6,14),(30,10),(34,22),(8,26)]),'white',2)+T(path('M-3 -9H3V-3H9V3H3V9H-3V3H-9V-3H-3Z','#e8304a',stroke=K,stroke_width=1.6),22,-14),
 breath=lambda: lungs('green'),
 turret=lambda: turret(),
 vent=lambda: F(box(-27,-23,54,44,4),'yellow')+path(box(-21,-17,42,32,2),K)+''.join(F(poly([(-20,y),(20,y),(18,y+6),(-18,y+6)]),'steel',1.6,1.6) for y in(-15,-4.5,6))+''.join(F(limb([(x,30),(x-4,24),(x+3,19)],[1,4,1]),'white',1,1.8) for x in(-14,0,14)),
 plate=lambda: F(curve([(-26,-22,1),(20,-26,1),(27,-18,1),(27,20,1),(21,26,1),(-22,24,1),(-28,17,1),(-29,-14,1)]),'yellow')+F(poly([(-15,-12),(13,-14),(14,12),(-14,12)]),'yellow')+''.join(F(oval(x,y,2.6),'dark') for x,y in((-22,-15),(21,-19),(21,19),(-21,17))),
 over=lambda: gauge('yellow',-38),
 coil=lambda: F(box(-20,16,40,11,2),'dark')+F(limb([(0,18),(0,-12)],[10,8]),'dark',2)+''.join(F(limb([(-w,y),(0,y+3),(w,y)],[4,7,4]),'yellow',2,2.2) for y,w in((10,16),(2,14),(-6,12)))+F(oval(0,-18,9),'steel')+bolt(.42,-24,-14,24,'blue')+bolt(.42,24,-12,-24,'blue'),
 shield=lambda: shield('yellow')+bolt(.6,0,-1,0,'white'),
 servo=lambda: F(limb([(-32,18),(-14,10),(0,0)],[17,14,14]),'steel')+fist('violet',.92,12,-6,62),
 rail=lambda: F(limb([(-32,14),(-20,9)],[17,11]),'violet')+F(poly([(-22,-6),(4,-12),(8,6),(-18,12)]),'violet')+''.join(T(F(box(0,y,34,5,1),'dark',1.6,2),2,-3,-12) for y in(-8,3))+T(path(box(4,-2.4,30,4.8),'#7af0ff'),2,-3,-12)+F(star(9,4,6,33,-10),'blue',1.6,2),
 frame=lambda: ''.join(F(d,'violet') for d in(box(-28,-26,10,52,2),box(18,-26,10,52,2)))+T(F(box(-30,-5,60,10,2),'steel'),0,0,40)+T(F(box(-30,-5,60,10,2),'steel'),0,0,-40)+F(oval(0,0,7),'dark',2),
 scan=lambda: F(curve([(-32,0,1),(-16,-17),(0,-21),(16,-17),(32,0,1),(16,17),(0,21),(-16,17)]),'white',3)+F(oval(0,0,14),'violet')+path(oval(0,0,6),K)+path(oval(4,-5,2.6),'#ffffff')+path('M-34 -14V-27H-20M34 -14V-27H20M-34 14V27H-20M34 14V27H20','none',stroke=K,stroke_width=4),
 sweep=lambda: F(poly([(-10,-26),(10,-26),(34,26),(-34,26)]),'blue',5)+snow(.62,0,8)+F(box(-13,-32,26,10,3),'violet',2),
 coolant=lambda: bottle('blue')+snow(.44,0,8),
 suppress=lambda: T(gun(),-10,8,0,.86)+''.join(F(limb([(x,y),(x+15,y-3)],[6,1]),'gold',1.4,2) for x,y in((18,-6),(14,-19),(22,12)))+shield('steel',.5,-20,-13),
 defib=lambda: ''.join(T(F(box(-11,-6,22,30,4),'green')+F(box(-13,20,26,8,2),'steel',2)+F(limb([(0,-6),(0,-22)],[7,7]),'dark',2),s*17,-2,-s*12) for s in(-1,1))+bolt(.6,0,8),
 mine=lambda: F(curve([(-30,18,1),(-22,0),(0,-8),(22,0),(30,18,1),(24,25),(-24,25)]),'dark',4)+F(oval(0,-4,13,7),'yellow',2)+path(oval(0,-6,5.6,4),'#ff4a3a',stroke=K,stroke_width=2)+''.join(T(path(limb([(0,-12),(0,-20)],[1,3.4]),K),0,-6,a) for a in(-50,0,50))+path(limb([(-38,20),(-26,16)],[2.4,2.4]),K)+path(limb([(38,20),(26,16)],[2.4,2.4]),K),
 core=lambda: F(poly([(0,-29),(26,-14),(26,14),(0,29),(-26,14),(-26,-14)]),'violet',5)+path(oval(0,0,15),K)+path(oval(0,0,12),'#2fb0e8')+path(oval(-1,-1,7),'#c8f8ff'),
 drone=lambda: ''.join(F(limb([(0,-4),(s*26,-14)],[7,5]),'dark',2)+F(oval(s*26,-19,15,4),'steel',1.6,2.2) for s in(-1,1))+F(curve([(-16,-8),(0,-14),(16,-8),(18,6),(0,18),(-18,6)]),'yellow',4)+eye_(0,2,7),
 steady=lambda: T(syringe('blue'),-12,0,24,.8)+T(F(box(-3,-18,6,36,2),'steel',2)+F(poly([(-9,-18),(9,-18),(7,-26),(-7,-26)]),'green',2),16,2,-20),
 fireball=lambda: T(F(curve([(-32,-10,1),(-10,-20),(12,-20),(26,-4),(24,14),(8,24),(-10,18),(-34,20,1),(-18,8),(-38,6,1),(-20,-2)]),'fire',5)+F(oval(10,2,11),'gold',3),0,0,-18),
 berserk=lambda: helmet('Marine',.66,0,12)+path('M-20 -4L-3 3L-3 9L-19 4ZM20 -4L3 3L3 9L19 4Z','#ffffff',stroke=K,stroke_width=2)+''.join(F(limb([(s*22,-14),(s*32,-20),(s*30,-31)],[9,7,.6]),'white',2,2.4) for s in(-1,1)),
 digin=lambda: ''.join(F(box(x,y,23,12,5),'brown',3) for x,y in((-36,14),(-11.5,14),(13,14),(-24,3),(1,3),(-11.5,-8)))+T(helmet('Marine',.36,0,0),0,-18),
 stabil=lambda: bottle('green',12)+path('M-4 -4h8v7h7v8h-7v7h-8v-7h-7v-8h7z','#fffaf0',stroke=K,stroke_width=2),
 close=lambda: gauge('red',52)+T(F(poly([(0,-10),(9,7),(-9,7)]),'gold',1.6,2),24,-20,0,1.2),
 sentry=lambda: turret('steel')+shield('yellow',.5,-22,12),
 freezer=lambda: F(box(-24,-28,48,54,4),'steel',5)+path(box(-17,-21,34,30,2),K)+path(box(-15,-19,30,26),'#1f7ab0')+snow(.44,0,-6)+F(box(8,14,12,5,2),'dark',1.4,2),
 bulwark=lambda: T(F(box(-32,-22,22,46,3),'yellow')+F(box(-11,-26,22,52,3),'yellow')+F(box(10,-22,22,46,3),'yellow'),0,0)+path(oval(0,-4,6),'#7af0ff',stroke=K,stroke_width=3)+''.join(path(oval(x,y,1.8),K) for x in(-21,21) for y in(-15,15)),
 drive=lambda: gear(20,'yellow',-12,6,8)+gear(14,'steel',18,-12,7)+bolt(.5,16,16),
 execute=lambda: T(CARDS['rail'](),0,0,0,.94)+T(path(oval(0,0,13),'none',stroke=K,stroke_width=6)+path(oval(0,0,13),'none',stroke='#ff4a3a',stroke_width=2.6)+path('M0 -18V-8M0 18V8M-18 0H-8M18 0H8','none',stroke=K,stroke_width=3.4),20,14),
 firing=lambda: ''.join(L([(x-26,y-3),(x-14,y-3)],3.4,'#ffc62e')+L([(x-23,y+4),(x-14,y+4)],3.4,'#ffc62e')+T(F(curve([(-11,-7,1),(7,-7),(21,0,1),(7,7),(-11,7,1)]),'gold',3)+F(box(-12,-7.5,6,15,1),'red',1.6,2),x,y) for x,y in((-4,-20),(12,0),(-4,20))),
 cornered=lambda: helmet('Marine',.56,0,8)+''.join(T(F(poly([(-5,-13),(5,-13),(0,11)]),'white',2,2.2),x,y,a) for x,y,a in((-33,-20,-50),(-14,-25,-14),(14,-25,14),(33,-20,50),(-35,4,-85),(35,4,85))),
 finish=lambda: T(threats.stalker(),0,8,0,.3)+path(oval(0,0,25),'none',stroke=K,stroke_width=10)+path(oval(0,0,25),'none',stroke='#ff4a3a',stroke_width=4.6)+path('M0 -32V-19M0 32V19M-32 0H-19M32 0H19','none',stroke=K,stroke_width=8)+path('M0 -31V-20M0 31V20M-31 0H-20M31 0H20','none',stroke='#ff4a3a',stroke_width=3.4),
 shock=lambda: F(oval(-4,6,19,21),'dark',4)+F(box(-11,-20,14,9,2),'steel',2)+path(limb([(2,-17),(16,-20),(17,2)],[3,3,3]),K)+path(box(-22,2,37,8),'#ffc62e',stroke=K,stroke_width=2)+bolt(.6,24,-10,12,'blue')+bolt(.42,-28,-12,-24,'blue'),
 cry=lambda: helmet('Marine',.56,-10,6)+''.join(path(f'M{14+i*7} {-10-i*5}Q{22+i*9} 2 {14+i*7} {14+i*5}','none',stroke=K,stroke_width=8,stroke_linecap='round')+path(f'M{14+i*7} {-10-i*5}Q{22+i*9} 2 {14+i*7} {14+i*5}','none',stroke='#ffc62e',stroke_width=3.6,stroke_linecap='round') for i in range(3)),
 grit=lambda: F(curve([(-30,-10),(0,-18),(30,-10),(28,12),(0,20),(-28,12)]),'red',4)+''.join(F(box(-21+i*10.6,-9,9.6,10,2),'white',1.4,2) for i in range(4))+''.join(F(box(-21+i*10.6,3,9.6,9,2),'white',1.4,2) for i in range(4)),
 weak=lambda: T(threats.stalker(),0,3,0,.2)+path(oval(0,2,15),'none',stroke=K,stroke_width=7)+path(oval(0,2,15),'none',stroke='#3ddc97',stroke_width=3.2)+T(arrow(0,0,0,.8,'green'),-28,2)+T(arrow(0,0,180,.8,'green'),28,2),
 scalpel=lambda: T(F(poly([(-4,-2),(4,-2),(4,30),(-4,30)]),'green',2)+F(curve([(-5,-4,1),(-4,-24),(6,-34,1),(6,-4,1)]),'white',2),0,2,38),
 transfuse=lambda: F(curve([(-20,-28,1),(2,-28,1),(3,4),(-9,10),(-21,4)]),'white',3)+path(curve([(-17,-14,1),(-1,-14,1),(0,2),(-9,7),(-18,2)]),'#3ddc97')+path('M-9 10V20Q-8 28 4 25T14 6','none',stroke=K,stroke_width=6)+path('M-9 10V20Q-8 28 4 25T14 6','none',stroke='#3ddc97',stroke_width=2.4)+heart(.62,21,-4),
 mask=lambda: F(curve([(-18,-16),(0,-22),(18,-16),(20,4),(8,20),(-8,20),(-20,4)]),'green',4)+F(oval(0,4,9),'dark',2)+path(oval(0,4,4),'#7af0ff')+path('M-18 -8L-34 -16M18 -8L34 -16','none',stroke=K,stroke_width=5)+F(limb([(0,20),(6,30),(22,28)],[7,7,7]),'steel',1.6,2),
 numb=lambda: helmet('Medic',.62,0,8)+''.join(snow(.34,x,y) for x,y in((-28,-16),(28,-18),(30,14),(-30,14))),
 arc=lambda: F(box(-26,2,16,24,3),'yellow',3)+F(box(10,2,16,24,3),'yellow',3)+F(oval(-18,-5,7),'steel',2)+F(oval(18,-5,7),'steel',2)+F(poly([(-14,-10),(-3,-20),(0,-8),(14,-16),(4,2),(0,-4),(-6,2)]),'gold',2)+bolt(.4,0,-26,60,'blue'),
 tools=lambda: F(box(-30,-8,60,34,4),'red',5)+path(limb([(-12,-8),(-12,-19),(12,-19),(12,-8)],[5,5,5,5]),K)+F(box(-31,-10,62,9,2),'dark',2)+F(box(-6,-6,12,11,2),'yellow',2)+T(F(box(-3,-20,6,20,2),'steel',2),20,-10,18)+T(F(poly([(-3,-18),(3,-18),(2,0),(-2,0)]),'yellow',2),-22,-10,-16),
 decoy=lambda: F(box(-3,2,6,28,1),'brown',2)+F(box(-22,-2,44,7,2),'brown',2)+helmet('Engineer',.42,0,-8)+path('M-26 26H26','none',stroke=K,stroke_width=5,stroke_linecap='round')+''.join(L([(s*24,-22),(s*31,-28)],3.4,'#ffc62e') for s in(-1,1)),
 barricade=lambda: ''.join(T(F(box(-34,-5,68,11,2),'yellow',3)+''.join(path(poly([(x,-5),(x+8,-5),(x+2,6),(x-6,6)]),K) for x in(-24,-6,12)),0,y,a) for y,a in((-14,-5),(2,3),(17,-3)))+''.join(F(box(x,-28,8,56,2),'steel',2) for x in(-26,18)),
 scrubber=lambda: F(box(-24,-22,48,46,5),'yellow',5)+F(oval(0,0,17),'dark',2)+''.join(T(F(curve([(0,0),(7,-6),(5,-15),(-3,-13)]),'steel',1.4,2),0,0,a) for a in(0,90,180,270))+F(oval(0,0,4.6),'white',1.4,2)+''.join(F(oval(x,y,r),'blue',1.4,2) for x,y,r in((30,-18,5),(34,-4,3.4),(29,8,4))),
 scream=lambda: F(curve([(0,-29),(19,-20),(22,2),(12,26),(0,30),(-12,26),(-22,2),(-19,-20)]),'green',5)+path(oval(0,13,8.5,12),K)+path(curve([(-5,17),(0,13),(5,17),(0,23)]),'#e8506a')+''.join(path(oval(s*9,-8,5.6,7),K)+path(oval(s*9,-8,3.6,5),'#fffaf0')+path(oval(s*9,-8,1.5),K)+L([(s*4,-20),(s*15,-17)],3) for s in(-1,1))+''.join(path(f'M{s*(28+i*6)} {-7-i*5}Q{s*(33+i*7)} 6 {s*(28+i*6)} {19+i*5}','none',stroke=q,stroke_width=w,stroke_linecap='round') for q,w in((K,7),('#ffc62e',3)) for s in(-1,1) for i in(0,1)),
 radio=lambda: F(limb([(17,-14),(25,-31)],[3.4,2]),'steel',1.2,2)+F(box(-28,-15,56,40,5),'yellow',5)+F(oval(-11,5,13),'dark',3)+''.join(path(oval(-11+x,5+y,1.7),'#8a98a8') for x in(-6,0,6) for y in(-6,0,6))+path(box(7,-8,16,9,1),'#7af0ff',stroke=K,stroke_width=2.4)+L([(12,-6),(12,-1)],2.2,'#d42222')+F(oval(10,13,4),'white',1.2,2)+F(oval(21,13,4),'white',1.2,2),
 distress=lambda: F(poly([(-5,-10),(5,-10),(15,29),(-15,29)]),'steel',3)+L([(-9,9),(9,9)],3)+L([(-12,19),(12,19)],3)+F(oval(0,-14,9),'red',2)+path(oval(-2,-17,2.6),'#ffffff')+''.join(path(f'M{s*(15+i*9)} {-24-i*4}Q{s*(22+i*11)} -14 {s*(15+i*9)} {-4+i*4}','none',stroke=q,stroke_width=w,stroke_linecap='round') for q,w in((K,7.6),('#ff4a3a',3.6)) for s in(-1,1) for i in(0,1)),
 o2=lambda: T(F(box(-13,-14,26,43,10),'red',4)+F(box(-5,-24,10,11,2),'steel',2)+F(limb([(-12,-24),(12,-24)],[5,5]),'dark',1.4,2)+path(box(-13,0,26,13),'#fffaf0',stroke=K,stroke_width=2)+text(0,11.4,'O2',13,K,'Bangers'),-6,0,-10)+F(oval(22,8,10),'white',2)+T(path(limb([(0,0),(0,-7)],[1,3]),'#d42222'),22,8,50),
 overheat=lambda: F(limb([(-32,20),(-16,10),(0,0)],[17,14,14]),'violet')+fist('red',.86,10,-4,56)+''.join(flame(.5,x,y,a) for x,y,a in((24,-20,14),(4,-24,-6),(32,0,40))),
 drillarm=lambda: F(limb([(-34,16),(-18,9),(-8,5)],[17,15,15]),'violet')+T(F(poly([(-12,-15),(-12,15),(34,0)]),'steel',4)+''.join(L([(-6+i*10,-12+i*3.4),(-1+i*10,11-i*3)],3) for i in range(4)),4,0,-20),
 protocol=lambda: F(box(-29,-24,58,42,4),'dark',4)+path(box(-24,-19,48,32,2),'#3a1020')+T(path(oval(0,0,11),'none',stroke='#ff4a3a',stroke_width=3)+path('M0 -16V-6M0 16V6M-16 0H-6M16 0H6','none',stroke='#ff4a3a',stroke_width=3),0,-3)+F(box(-10,18,20,8,1),'violet',2),
 calc=lambda: helmet('Android',.56,-11,8)+''.join(F(box(14+i*8.4,18-h,6.6,h,1),c,1.4,2) for i,(h,c) in enumerate(((12,'white'),(24,'gold'),(40,'red')))),
 reserve=lambda: F(box(-26,-15,48,30,4),'dark',4)+F(box(22,-7,8,14,2),'steel',2)+''.join(path(box(-21+i*13.4,-10,11,20,1.6),c) for i,c in enumerate(('#b07aff','#b07aff','#3a3448')))+bolt(.5,-2,0,8,'white'),
 redline=lambda: gauge('dark',38)+path('M18 -6A20 20 0 0 1 17 13L10 9A12 12 0 0 0 11 -2Z','#ff3b22',stroke=K,stroke_width=2),
 tags=lambda: path(limb([(-12,-14),(-16,-28),(6,-32),(14,-16)],[2.6,2.6,2.6,2.6]),K)+T(F(box(-10,-14,20,36,6),'steel',3)+''.join(L([(-5,y),(5,y)],2.6) for y in(0,7,14)),-12,4,14)+T(F(box(-10,-14,20,36,6),'steel',3)+''.join(L([(-5,y),(5,y)],2.6) for y in(0,7,14)),12,4,-14),
 wind=lambda: lungs('blue')+arrow(0,14,-90,.8,'gold'),
 exhale=lambda: helmet('Medic',.56,-13,6)+''.join(F(curve([(x,y),(x+9,y-7),(x+17,y-3),(x+17,y+5),(x+4,y+6)]),'white',2,2.2) for x,y in((12,2),(20,-12),(20,16))),
 skin=lambda: F(limb([(-32,20),(-12,16),(2,2)],[20,19,18]),'pink',4)+fist('steel',.86,13,-9,48)+''.join(L([(x,22-x*.1),(x+4,14),(x+2,8)],2.6) for x in(-24,-14)),
 ice=lambda: F(poly([(-20,-20),(20,-20),(15,26),(-15,26)]),'white',4)+path(poly([(-16,-8),(16,-8),(12.5,22),(-12.5,22)]),'#5cc4f0')+T(F(box(-7,-7,14,14,2),'blue',2,2),-5,-6,18)+T(F(box(-7,-7,14,14,2),'blue',2,2),7,4,-14),
 battery=lambda: F(box(-17,-20,34,46,4),'dark',4)+F(box(-7,-28,14,9,2),'steel',2)+path(box(-12,-2,24,22,2),'#ffc62e',stroke=K,stroke_width=2)+bolt(.5,0,6,0,'white'),
 quiet=lambda: boot('brown'),
 spill=lambda: F(curve([(-26,-26,1),(-2,-26,1),(-2,-4),(-8,6),(-24,4)]),'red',3)+F(curve([(-10,2),(4,-2),(14,8),(30,12),(34,22),(16,27),(-14,26),(-24,20),(-20,10)]),'fire',4)+drop(.5,16,-14,'fire')+drop(.4,28,-4,'fire'),
 fuse=lambda: F(oval(-6,6,21),'dark',6)+F(box(4,-19,12,9,2),'steel',2)+path(limb([(11,-19),(18,-28),(25,-20)],[3.4,3.4,3.4]),K)+F(star(11,4.6,8,27,-16),'gold',2,2)+text(-7,14,'3',26,'#fffaf0','Bangers'),
 chorus=lambda: ''.join(helmet(w,.4,x,y) for w,x,y in(('Medic',-20,-3),('Engineer',20,-3),('Marine',0,11))),
 airline=lambda: tank('blue',-14,-6)+path(limb([(-16,-28),(6,-34),(14,-6),(30,-2)],[6,6,6,6]),K)+path(limb([(-16,-28),(6,-34),(14,-6),(30,-2)],[2.6,2.6,2.6,2.6]),'#ffc62e')+F(oval(22,10,13,12),'dark',3)+path(oval(20,10,5),'#7af0ff',stroke=K,stroke_width=2),
 sleep=lambda: F(curve([(-6,-28,1),(-24,-14),(-27,8),(-10,26),(14,24),(26,8,1),(6,10),(-6,-6)]),'gold',5)+text(14,-4,'Z',26,'#fffaf0','Bangers',stroke=K,stroke_width=5,paint_order='stroke')+text(29,-17,'Z',17,'#fffaf0','Bangers',stroke=K,stroke_width=4,paint_order='stroke'),
 settle=lambda: F(poly([(-24,-6),(20,-6),(14,24),(-18,24)]),'white',4)+path('M20 0C36 -2 34 18 16 16','none',stroke=K,stroke_width=8)+path('M20 0C36 -2 34 18 16 16','none',stroke='#f0ead2',stroke_width=3)+path(oval(-2,-6,22,5),K)+path(oval(-2,-5,18,3),'#8a4a24')+''.join(F(limb([(x,-12),(x-5,-20),(x+3,-30)],[1,5,.6]),'steel',1,1.8) for x in(-12,0,12)),
 wire=lambda: ''.join(T(eye_(0,0,11),s*17,-2) for s in(-1,1))+''.join(L([(s*30,y),(s*22,y+3),(s*12,y+1)],3) for s in(-1,1) for y in(16,21))+bolt(.46,0,-18),
 magnet=lambda: F('M-25 24V-4A25 25 0 0 1 25 -4V24H10V-4A10 10 0 0 0 -10 -4V24Z','red',4)+F(box(-25,14,15,12),'steel',2)+F(box(10,14,15,12),'steel',2)+bolt(.34,-34,-16,20)+bolt(.34,34,-16,-20),
 miser=lambda: F(curve([(-12,-18,1),(12,-18,1),(28,8),(22,25),(-22,25),(-28,8)]),'brown',6)+F(curve([(-13,-18,1),(-20,-29),(0,-25),(20,-29),(13,-18,1)]),'brown',3)+path(limb([(-15,-18),(15,-18)],[5,5]),'#ffc62e',stroke=K,stroke_width=2)+T(nut('gold',12),0,8),
 trophy=lambda: F(curve([(-22,-20),(0,-29),(22,-20),(24,6),(0,30),(-24,6)]),'brown',4)+T(clip('M-110 -120H110V38L30 82H-30L-110 38Z',threats.stalker()),0,1,0,.36),
 wedge=lambda: gear(23,'steel',-8,4,9,.3)+T(F(poly([(-20,7),(20,-9),(20,9)]),'yellow',3),14,-10,-24),
 primer=lambda: F(curve([(-16,26,1),(-16,-6),(0,-28,1),(16,-6),(16,26,1)]),'gold',5)+F(box(-18,8,36,7,1),'red',2)+F(box(-18,20,36,8,2),'steel',2),
 lamp=lambda: F(limb([(-30,-14),(0,-26),(30,-14)],[8,8,8]),'dark',2)+F(oval(0,0,20),'steel',4)+F(oval(0,0,13),'gold',3)+path(oval(-4,-4,4),'#ffffff')+''.join(T(path(poly([(-3,27),(3,27),(0,36)]),K),0,0,a) for a in(-50,-25,0,25,50)),
 plating=lambda: F(box(-23,-29,46,58,3),'steel',5)+F(box(-16,-22,32,17,2),'blue',3)+F(oval(0,10,9),'dark',2)+path('M-9 10H9M0 1V19','none',stroke='#94a4b4',stroke_width=3)+''.join(path(oval(x,y,1.8),K) for x in(-18,18) for y in(-3,24)),
 flask=lambda: F(curve([(-20,-14,1),(20,-14,1),(23,20),(16,26),(-16,26),(-23,20)]),'steel',5)+F(box(-7,-28,14,14,2),'dark',2)+F(box(-13,-4,26,16,2),'red',2)+L([(-8,1),(8,1)],2.4)+L([(-8,7),(8,7)],2.4),
 tank=lambda: tank('blue',-11)+tank('blue',12),
 vest=lambda: F(curve([(-12,-27,1),(-24,-22),(-29,-4,1),(-20,0,1),(-21,27,1),(21,27,1),(20,0,1),(29,-4,1),(24,-22),(12,-27,1),(0,-16)]),'dark',5)+F(poly([(-13,-8),(13,-8),(11,8),(-11,8)]),'yellow',2)+F(box(-13,12,11,10,1),'steel',2)+F(box(2,12,11,10,1),'steel',2),
 hand=lambda: ''.join(T(F(box(-12,-19,24,38,3),c,3),x,y,a) for x,y,a,c in((-17,2,-18,'red'),(0,-3,0,'green'),(17,2,18,'yellow'))),
 drill=lambda: path(oval(0,0,28),K)+F(oval(0,0,25),'dark',3)+path(oval(0,0,17),'#0f3a44',stroke=K,stroke_width=2)+T(threats.crawler(),0,-3,0,.13)+path('M0 -29V-9M0 29V9M-29 0H-9M29 0H9','none',stroke='#ff4a3a',stroke_width=2.6)+path(oval(0,0,17),'none',stroke='#ff4a3a',stroke_width=2),
 vault=lambda: F(box(-27,-26,54,50,4),'steel',5)+F(box(-20,-19,40,36,2),'steel',3)+F(oval(0,-1,12),'dark',2)+''.join(T(path(limb([(0,0),(0,-13)],[3,4.4]),'#ffc62e',stroke=K,stroke_width=1.6),0,-1,a) for a in(0,120,240))+F(box(-24,24,12,5),'dark',1.6,2)+F(box(12,24,12,5),'dark',1.6,2),
 deal=lambda: F(limb([(-36,16),(-18,8),(-4,2)],[19,16,14]),'red',4)+F(limb([(36,16),(18,8),(4,2)],[19,16,14]),'blue',4)+F(curve([(-14,-9),(6,-13),(17,-3),(12,11),(-6,14),(-16,5)]),'brown',4)+''.join(L([(-3+i*6,-5),(1+i*6,3),(-2+i*6,10)],2.4) for i in range(3)),
 remove=lambda: T(F(box(-15,-23,30,46,3),'white',4)+F(box(-10,-17,20,18,1),'red',2),0,0,-8)+path('M-26 -22L26 22M26 -22L-26 22','none',stroke=K,stroke_width=11)+path('M-26 -22L26 22M26 -22L-26 22','none',stroke='#ff3b22',stroke_width=5.4),
)
def eye_(x,y,r): return path(oval(x,y,r+3),K)+path(oval(x,y,r),'#fffaf0')+path(oval(x,y,r*.5),'#ff4a3a')+path(oval(x,y,r*.2),K)
# what an attack does, drawn in 24 by 24
MARKS=dict(
 hit=lambda: path('M-8 9Q-6 0 -5 -10Q0 0 -4 10ZM-1 9Q2 0 2 -10Q7 0 3 10ZM6 9Q9 0 9 -10Q14 0 10 10Z','#d42222',transform='translate(-2 0)'),
 panic=lambda: path('M4 -11L-8 2L-1 2L-4 11L8 -2L1 -2Z','#d98200'),
 shell=lambda: path('M0 -11L10 -7Q10 6 0 11Q-10 6 -10 -7Z','#2a6a8a'),
 choke=lambda: path(curve([(0,-11,1),(7,1),(6,8),(0,11),(-6,8),(-7,1)]),'#1f86c4')+path('M-10 9L10 -9','none',stroke='#fffaf0',stroke_width=5)+path('M-10 9L10 -9','none',stroke=K,stroke_width=2.6),
 heal=lambda: path('M-3.6 -10H3.6V-3.6H10V3.6H3.6V10H-3.6V3.6H-10V-3.6H-3.6Z','#1f9a62'),
 grow=lambda: path('M0 -11L10 0H4V10H-4V0H-10Z','#8a2a9a'),
 exit=lambda: path('M-10 -11H4V11H-10Z',K)+path('M-7 -8H1V8H-7Z','#ffd02e')+path('M-4 -2.6H4V-7L11 0L4 7V2.6H-4Z','#fffaf0',stroke=K,stroke_width=2),
 egg=lambda: path('M0 -11Q9 -4 9 3Q8 11 0 11Q-8 11 -9 3Q-9 -4 0 -11Z','#d98200')+path('M-7 1L-3 -2L0 3L4 -2L7 1','none',stroke=K,stroke_width=2.2))
for p,draw in threats.PRIZES.items(): MARKS['haul-'+p]=lambda draw=draw: g(draw(),'translate(0 -11.6) scale(.29)')
# what is in a room, drawn in 26 by 26 for the map
def rib(): return path('M-9 11V-3Q-9 -11 0 -11Q9 -11 9 -3V11','none',stroke='#fffaf0',stroke_width=3.4)
W='#fffaf0'
ROOMS=dict(
 fight=lambda: path('M-12 -7Q0 -13 12 -7L9 2L6 -3L3 5L0 -3L-3 5L-6 -3L-9 2Z',W)+path('M-9 6L-6 11L-3 6L0 12L3 6L6 11L9 6Q0 9 -9 6Z',W),
 nest=lambda: path(curve([(0,-12),(7,-3),(8,5),(0,11),(-8,5),(-7,-3)]),W)+path(curve([(1,-5),(4,1),(2,6),(-3,5),(-3,0)]),K)+path(oval(-9.5,8,3,4),W)+path(oval(9.5,8,3,4),W),
 salvage=lambda: T(path('M-3 -2V11H3V-2Q9 -4 8 -11L3 -7L-3 -7L-8 -11Q-9 -4 -3 -2Z',W),0,0,40),
 airlock=lambda: path(oval(0,0,12),W)+path(oval(0,0,8.4),K)+path('M-9 0H9M0 -9V9','none',stroke=W,stroke_width=2.8)+path(oval(0,0,3.4),W),
 signal=lambda: path('M-1.8 -2H1.8L5 12H-5Z',W)+path(oval(0,-4,3.2),W)+path('M-6 -10A9 9 0 0 0 -6 2M6 -10A9 9 0 0 1 6 2M-10 -13A14 14 0 0 0 -10 5M10 -13A14 14 0 0 1 10 5','none',stroke=W,stroke_width=2.4),
 bridge=lambda: path('M-11 8L-12 -7L-5 -1L0 -11L5 -1L12 -7L11 8Z',W)+path('M-11 10.5H11V13H-11Z',W),
 shop=lambda: T(path(poly([(math.cos(math.radians(a))*12,math.sin(math.radians(a))*12) for a in range(0,360,60)]),W)+path(oval(0,0,5),K)))
