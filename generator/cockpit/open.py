# cars whose own body is the cockpit: a buggy and a single seater get instruments and a steering wheel that live
from full import *
class Open(Full):
    def __init__(s,n):
        s.n=n; s.cap=False; s.parts={}; s.m=Mesh(); s.hw=lambda z,y:np.full(np.broadcast(np.asarray(z),np.asarray(y)).shape,1.) if np.ndim(z) or np.ndim(y) else 1.; s.z=np.array([-1.,1.]); s.half=np.array([-62,-61.5]); s.r=s.k=np.zeros((2,2),'f4'); s.ax=.8; s.zb=-9.; s.yb=0.; s.zt=-9.; s.belt=np.array([.8,.8]); s.gO=s.gX=s.gY=np.zeros(3); s.wp=[]
        if n=='jeren': s.c=dict(style='truck'); s.st=dict(S['tuner'],clu='race',wheel='d3',rim='suede',thr=ORG,strip='carbon',amb=(1,.45,.1),scr='small',aux=0); s.e=np.array([-.317,1.435,.13]); s.w=np.array([-.317,1.125,-.335]); s.tau=np.radians(24); s.yd=1.155; s.zd=-.52
        else: s.c=dict(style='proto'); s.st=dict(S['proto'],amb=(.2,.6,1),thr=YEL,clu='race',aux=0); s.e=np.array([-.003,.752,.085]); s.w=np.array([-.006,.548,-.343]); s.tau=np.radians(12); s.yd=.6; s.zd=-.52
        s.rs=(.5,0,.5,.625)
    def build(s):
        if s.n=='jeren':
            s.cluster(); s.wheel(); R=face(.16); c=np.array([s.e[0],max(s.yd+.046,s.e[1]-.155),s.zd-.07]); rbox(s.m,(.05,.16,.025),.006,HARD,BLK,np.eye(3),c+[0,-.12,-.03]); R=face(.25,-.35); c=np.array([0.02,1.20,-.50]); rbox(s.m,(.205,.135,.022),.006,CARBON,CF,R,c); plate(s.m,.185,.1156,.005,R,c+R[:,2]*.0115,SCREEN,(1,1,1),s.rs); rbox(s.m,(.03,.12,.03),.008,HARD,BLK,np.eye(3),c+[0,-.10,-.02])
        else: s.rc=(0,0,.5,.60); s.f1()
        return s
    def f1(s):
        m=Mesh(); W,H=.285,.165; a=np.linspace(0,2*np.pi,120,endpoint=False)
        px=np.sign(np.cos(a))*np.abs(np.cos(a))**.42*W/2*.80; py=np.sign(np.sin(a))*np.abs(np.sin(a))**.42*H/2; py=np.where(py>0,py*(1.0-.10*(px/(W/2))**2),py*(1.05-.35*(px/(W/2*.8))**2)); 
        P=np.stack([np.stack([px*f,py*f,np.full(120,z)],1) for f,z in((.02,.016),(.90,.016),(.965,.0145),(1.,.008),(1.,-.008),(.96,-.016),(.02,-.018))]); grid(m,P,CARBON,CF,cv=True)
        for sg in(-1,1):
            q=spline([(sg*.095,.082,.0),(sg*.128,.072,.004),(sg*.146,.040,.008),(sg*.147,-.005,.010),(sg*.138,-.048,.008),(sg*.112,-.078,.002),(sg*.085,-.080,0)],44); t=np.linspace(0,1,44); r=.0135+.0035*np.sin(t*np.pi)+.0012*np.sin(t*np.pi*9)*(t>.35)*(t<.8); tube(m,q,r,SUEDE,BLK,k=18); n=np.stack([0*t,0*t,1+0*t],1); stitch(m,q+np.stack([-sg*r*.75,0*r,r*.66],1),unit(np.stack([-sg*(1+0*t),0*t,1+0*t],1)),s.st['thr'])
            tt=np.linspace(-1,1,14); yy=tt*.052+.010; xx=sg*(.098+.014*(1-tt**2)); w=.020*(1-.4*np.abs(tt)**3); Q=np.stack([np.stack([xx+w*f,yy,np.full(14,-.036+z)],1) for f,z in((-1,0),(-.9,.002),(.9,.002),(1,0),(1,-.002),(-1,-.002))],1); grid(m,Q,CARBON,CF,cv=True,flip=sg<0)
        plate(m,.124,.0744,.004,np.eye(3),(0,.030,.0185),SCREEN,(1,1,1),s.rc); rbox(m,(.134,.084,.006),.003,GLOSS,BLK,np.eye(3),(0,.030,.0155))
        cols=[RED,BLU,K(.03,.35,.06),YEL,K(.5,.5,.5),ORG,K(.35,.03,.45),K(.5,.5,.5),BLU,RED]
        for i,(x,y) in enumerate([(-.088,.062),(-.088,.036),(-.088,.010),(-.076,-.018),(-.050,-.022),(.088,.062),(.088,.036),(.088,.010),(.076,-.018),(.050,-.022)]): lathe(m,[(0,.0235),(.0062,.0230),(.0076,.0212),(.0080,.016),(.0098,.0168),(.0104,.015)],[HARD]*4+[BRUSHED]*2,[cols[i]]*4+[SIL]*2,np.eye(3),(x,y,0),24)
        for x,c in((-.050,YEL),(0,K(.5,.5,.5)),(.050,ORG)):
            aa=np.linspace(0,2*np.pi,60,endpoint=False); rr=.0118*(1+.05*np.cos(aa*12)); grid(m,np.stack([np.stack([np.cos(aa)*rr*f,np.sin(aa)*rr*f,np.full(60,z)],1)+[x,-.054,0] for f,z in((1.15,.016),(1.15,.0175),(1,.018),(.96,.029),(.85,.0305),(.02,.0305))]),HARD,BLK,cv=True); rbox(m,(.0022,.0105,.0012),.0004,HARD,c,rot((0,0,1),.5 if x<0 else -.4),(x,-.054,.0308)); tube(m,np.stack([np.array([x+np.cos(q)*.0165,-.054+np.sin(q)*.0165,.0165]) for q in np.linspace(.6,2.54,14)]),.0007,HARD,c,k=5)
        rbox(m,(.030,.012,.004),.002,HARD,ANT,np.eye(3),(0,-.020,.017)); s.emblem(m,(0,-.020,.0195),.006); s.parts['wheel']=(m,face(s.tau),s.w)
        R=face(s.tau); tube(s.m,np.stack([s.w-R[:,2]*q for q in(.018,.05,.20,.42)]),np.array([.024,.019,.019,.021]),CARBON,CF,k=24)
    def save(s,out):
        import struct
        s.shopen=True; Full.save(s,out)
if __name__=='__main__':
    for n in sys.argv[1:] or ['jeren','yildirim']: Open(n).build().save('/home/claude/game/build_src/cab/%s.bin'%n)
