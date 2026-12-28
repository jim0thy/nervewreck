"""Flat drawing tools. Everything is a 2D outline drawn by hand as points; no models, no renders."""
import math, random, itertools
import numpy as np
_id=itertools.count()
def nid(): return 'i%d'%next(_id)
def f(x): return ('%.1f'%x).rstrip('0').rstrip('.')
def curve(p,closed=True,t=1.):
    """Smooth line through points. A third item 'c' makes a point a sharp corner."""
    n=len(p); P=[np.array(q[:2],float) for q in p]; C=[len(q)>2 for q in p]
    def tan(i):
        if C[i]: return np.zeros(2)
        if closed: return (P[(i+1)%n]-P[i-1])/6*t
        return (P[min(i+1,n-1)]-P[max(i-1,0)])/6*t
    s='M%s %s'%tuple(map(f,P[0]))
    for i in range(n if closed else n-1):
        j=(i+1)%n; a=P[i]+tan(i); b=P[j]-tan(j); s+='C%s %s %s %s %s %s'%tuple(map(f,(*a,*b,*P[j])))
    return s+('Z' if closed else '')
def spline(p,n=8):
    P=[np.array(q,float) for q in p]; P=[2*P[0]-P[1]]+P+[2*P[-1]-P[-2]]; o=[]
    for i in range(1,len(P)-2):
        a,b,c,d=P[i-1:i+3]
        for k in range(n):
            t=k/n; o.append(.5*(2*b+(c-a)*t+(2*a-5*b+4*c-d)*t*t+(3*b-a-3*c+d)*t**3))
    return np.array(o+[P[-2]])
def limb(p,w,n=6):
    """A tapering shape around a centre line; also the brush stroke."""
    q=spline(p,n); W=np.interp(np.linspace(0,1,len(q)),np.linspace(0,1,len(w)),w); d=np.gradient(q,axis=0); d/=np.maximum(np.linalg.norm(d,axis=1,keepdims=True),1e-6); N=np.stack([-d[:,1],d[:,0]],1)
    a=q+N*W[:,None]/2; b=(q-N*W[:,None]/2)[::-1]; pts=np.vstack([a,b])
    return 'M'+'L'.join('%s %s'%(f(x),f(y)) for x,y in pts)+'Z'
def poly(p): return 'M'+'L'.join('%s %s'%(f(x),f(y)) for x,y in p)+'Z'
def oval(x,y,a,b=None): b=b or a; return f'M{f(x-a)} {f(y)}A{f(a)} {f(b)} 0 1 1 {f(x+a)} {f(y)}A{f(a)} {f(b)} 0 1 1 {f(x-a)} {f(y)}Z'
def box(x,y,w,h,r=0):
    return f'M{f(x+r)} {f(y)}h{f(w-2*r)}a{r} {r} 0 0 1 {r} {r}v{f(h-2*r)}a{r} {r} 0 0 1 -{r} {r}h-{f(w-2*r)}a{r} {r} 0 0 1 -{r} -{r}v-{f(h-2*r)}a{r} {r} 0 0 1 {r} -{r}Z'
def mir(p,cx): return [(2*cx-q[0],*q[1:]) for q in p]
def path(d,fill='none',**k): return f'<path d="{d}" fill="{fill}"'+''.join(f' {a.replace("_","-")}="{v}"' for a,v in k.items())+'/>'
def g(s,t='',**k): return f'<g'+(f' transform="{t}"' if t else '')+''.join(f' {a.replace("_","-")}="{v}"' for a,v in k.items())+f'>{s}</g>'
def clip(d,s): i=nid(); return f'<clipPath id="{i}"><path d="{d}"/></clipPath><g clip-path="url(#{i})">{s}</g>'
def text(x,y,t,size,fill,font,an='middle',w=400,**k): return f'<text x="{f(x)}" y="{f(y)}" font-size="{size}" fill="{fill}" font-family="{font}" font-weight="{w}" text-anchor="{an}"'+''.join(f' {a.replace("_","-")}="{v}"' for a,v in k.items())+f'>{t}</text>'
def fang(x,y,w,h,bend=0): return f'M{f(x-w/2)} {f(y)}Q{f(x-w*.2+bend*.3)} {f(y+h*.55)} {f(x+bend)} {f(y+h)}Q{f(x+w*.45+bend*.3)} {f(y+h*.5)} {f(x+w/2)} {f(y)}Z'
def claw(x,y,ang,ln,sp=.35,n=4,w=6):
    """A hand of long hooked fingers. Returns outlines."""
    o=[]
    for i in range(n):
        a=ang+(i-(n-1)/2)*sp; L=ln*(1-.12*abs(i-(n-1)/2)); k=1 if i>=(n-1)/2 else -1
        p=[(x,y),(x+math.cos(a)*L*.42,y+math.sin(a)*L*.42),(x+math.cos(a-k*.12)*L*.72,y+math.sin(a-k*.12)*L*.72),(x+math.cos(a-k*.3)*L,y+math.sin(a-k*.3)*L)]
        o.append(limb(p,[w,w*.72,w*.8,.3],5))
    return o
