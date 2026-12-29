"""Paint masks for body details, drawn in car space. top half: seen from behind (x -1.1..1.1, y 0..1.6), bottom half: seen from the side (z -2.5..2.5). R gloss black, G panel gap, B red reflector"""
import numpy as np,cv2
W,H,S=1024,512,4
def sheet():
    return np.zeros((2*H*S,W*S,3),np.uint8)
def rp(p): return np.array([[(x/2.2+.5)*W*S,(1-y/1.6)*H*S] for x,y in p],np.float32)
def sp(p): return np.array([[(z/5+.5)*W*S,H*S+(1-y/1.6)*H*S] for z,y in p],np.float32)
def poly(im,p,ch): m=np.zeros(im.shape[:2],np.uint8); cv2.fillPoly(m,[p.round().astype(np.int32)],255,cv2.LINE_AA); im[...,ch]=np.maximum(im[...,ch],m)
def line(im,p,w,ch=1,closed=False): m=np.zeros(im.shape[:2],np.uint8); cv2.polylines(m,[p.round().astype(np.int32)],closed,255,max(1,int(w)),cv2.LINE_AA); im[...,ch]=np.maximum(im[...,ch],m)
def smooth(p,n=3,closed=False):
    p=np.array(p,float)
    for _ in range(n):
        q=[] if closed else [p[0]]; m=len(p)
        for i in range(m if closed else m-1): a,b=p[i],p[(i+1)%m]; q+=[a*.75+b*.25,a*.25+b*.75]
        if not closed: q.append(p[-1])
        p=np.array(q)
    return p
def ring(c,r,a0,a1,n=40): return [(c[0]+r*np.cos(a),c[1]+r*np.sin(a)) for a in np.linspace(a0,a1,n)]
def save(im,n): cv2.imwrite('/home/claude/game/assets/cars/trim/%s.png'%n,cv2.resize(im,(W,2*H),interpolation=cv2.INTER_AREA)[...,::-1])
mir=lambda p:[(-x,y) for x,y in p]
# ---- kestrel
k=sheet()
poly(k,rp(smooth([(-.455,.775),(-.42,.70),(-.365,.612),(-.30,.592),(.30,.592),(.365,.612),(.42,.70),(.455,.775)],2)),0)                      # plate recess
poly(k,rp(smooth([(-1.0,.10),(-1.0,.30),(-.86,.335),(-.70,.405),(-.45,.425),(.45,.425),(.70,.405),(.86,.335),(1.0,.30),(1.0,.10)],2)),0)      # lower bumper
line(k,rp(smooth([(-.52,.775),(-.44,.70),(-.385,.598),(-.30,.572),(.30,.572),(.385,.598),(.44,.70),(.52,.775)],2)),9)                       # tailgate gap
line(k,rp(smooth([(-.70,.95),(-.66,1.0),(-.60,1.24)],2)),6); line(k,rp(smooth(mir([(-.70,.95),(-.66,1.0),(-.60,1.24)]),2)),6)
for s in(1,-1): poly(k,rp([(s*.50,.352),(s*.71,.338),(s*.70,.372),(s*.52,.385)]),2)
line(k,rp([(-.62,.500),(.62,.500)]),5)
for c in(-1.32,1.32): poly(k,sp(ring((c,.30),.425,-.15,np.pi+.15)+ring((c,.30),.30,np.pi+.15,-.15)),0)
poly(k,sp([(-.96,.0),(-.96,.205),(-.6,.235),(.6,.235),(.92,.205),(.92,.0)]),0); poly(k,sp([(1.70,.0),(1.70,.30),(2.0,.345),(2.4,.345),(2.4,.0)]),0); poly(k,sp([(-2.4,.0),(-2.4,.19),(-1.72,.17),(-1.72,.0)]),0)
line(k,sp(smooth([(1.60,.62),(1.70,.565),(1.90,.58)],2)),6)
save(k,'kestrel')
# ---- vesper: wide mesh band, side vents, boot gap
v=sheet()
poly(v,rp(smooth([(-.80,.50),(-.72,.615),(-.40,.645),(.40,.645),(.72,.615),(.80,.50),(.55,.455),(-.55,.455)],2,True)),0)
line(v,rp(smooth([(-.86,.80),(-.60,.72),(.60,.72),(.86,.80)],2)),7)
for s in(1,-1): poly(v,rp([(s*.56,.335),(s*.74,.32),(s*.745,.345),(s*.565,.362)]),2)
poly(v,rp([(-1.0,.0),(-1.0,.30),(-.75,.29),(-.5,.33),(.5,.33),(.75,.29),(1.0,.30),(1.0,.0)]),0)
save(v,'vesper')
# ---- nocturne: four doors, flush handles, filler cap, boot lid
n=sheet()
line(n,sp(smooth([(-1.10,1.15),(-1.12,.95),(-1.07,.62),(-1.00,.40),(-.94,.335)],2)),6)
line(n,sp(smooth([(-.94,.335),(-.30,.325),(.30,.325),(.70,.345)],1)),6)
line(n,sp(smooth([(.02,1.15),(.03,.90),(.015,.60),(.0,.328)],2)),6)
line(n,sp(smooth([(1.28,1.15),(1.24,1.02),(1.10,.86),(.93,.70),(.80,.50),(.70,.345)],2)),6)
for z0 in(-.27,.84): line(n,sp(smooth([(z0-.0,.985),(z0+.20,.985),(z0+.215,.970),(z0+.20,.955),(z0,.955),(z0-.015,.970),(z0,.985)],1)),4)
line(n,rp(smooth([(-.78,1.02),(-.74,.90),(-.66,.80),(-.55,.77),(.55,.77),(.66,.80),(.74,.90),(.78,1.02)],2)),6)
save(n,'nocturne')
# ---- alabay: unpainted lower cladding and wheel arches
a=sheet()
for c in(-1.79,1.57): poly(a,sp(ring((c,.46),.655,-.25,np.pi+.25)+ring((c,.46),.30,np.pi+.25,-.25)),0)
poly(a,sp(smooth([(-1.26,.0),(-1.26,.60),(-1.0,.56),(.80,.56),(1.05,.60),(1.05,.0)],1)),0); poly(a,sp([(2.05,.0),(2.05,.60),(2.5,.62),(2.5,.0)]),0); poly(a,sp([(-2.5,.0),(-2.5,.58),(-2.30,.58),(-2.30,.0)]),0)
poly(a,rp([(-1.1,.0),(-1.1,.62),(-.8,.66),(.8,.66),(1.1,.62),(1.1,.0)]),0)
save(a,'alabay')
