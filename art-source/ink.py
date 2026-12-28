"""The ink look: flat colour, a hard black shadow with a hatched edge, and a thick outline."""
import random
from kit import *
K='#0b0a10'
def form(d,c,k=7,o=3.2,ky=None,hatch=True):
    """Flat colour with a hard black shadow on one side and a hatched edge between."""
    dark,mid,hi=c; h=nid(); ky=k*.55 if ky is None else ky
    s=path(d,K)
    if hatch: s+=f'<pattern id="{h}" width="4" height="4" patternUnits="userSpaceOnUse" patternTransform="rotate(-38)"><rect width="4" height="4" fill="{K}"/><rect width="4" height="2.1" fill="{dark}"/></pattern>'+path(d,f'url(#{h})',transform=f'translate({-k*.45} {-ky*.45})')
    if hi: s+=g(clip(d,path(d,hi)+path(d,mid,transform=f'translate({k*.75} {ky*.75})')),f'translate({-k} {-ky})')
    else: s+=path(d,mid,transform=f'translate({-k} {-ky})')
    line=path(d,'none',stroke=K,stroke_width=o,stroke_linejoin='round')+path(d,'none',stroke=K,stroke_width=o*.8,transform='translate(1 1)',stroke_linejoin='round')
    return path(d,K,transform='translate(1.6 1.6)')+clip(d,s)+line
def ln(p,w,c=K): return path(limb(p,w),c)
def burstrays(cx,cy,c,n=22,r0=60,seed=1):
    R=random.Random(seed); o=''
    for i in range(n):
        a=2*math.pi*i/n+R.uniform(-.08,.08); w=R.uniform(.03,.11); q=R.uniform(.9,1.3)*r0
        o+=path(poly([(cx+math.cos(a)*q,cy+math.sin(a)*q),(cx+math.cos(a-w)*400,cy+math.sin(a-w)*400),(cx+math.cos(a+w)*400,cy+math.sin(a+w)*400)]),c)
    return o
