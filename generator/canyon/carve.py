# fit the ground to the roads: road bed, shoulders, cuttings, embankments, clearance under bridges
import numpy as np,pickle
from scipy.spatial import cKDTree
from scipy.ndimage import gaussian_filter,distance_transform_edt
d=pickle.load(open('out/roads.pkl','rb')); X,N,ENDS=d['X'],d['N'],d['ENDS']
H=np.fromfile('out/core.bin',np.float32).reshape(4096,4096).astype(np.float64); n=4096
def norm(p): a=np.gradient(p,axis=0); a/=np.linalg.norm(a,axis=1)[:,None]; return np.stack([-a[:,1],a[:,0]],1)   # to the right of travel (x east, z south)
hi=np.full((n,n),1e9); lo=np.full((n,n),-1e9); core=np.zeros((n,n)); cw=np.zeros((n,n)); rd=np.full((n,n),1e3,np.float32); rz=np.zeros((n,n),np.float32); brg=np.full((n,n),1e9)
R=70.
for nm,x in X.items():
    p=x['p']; z=x['z']; m=len(p); r=norm(p); t=np.arange(m); T=np.linspace(0,m-1,(m-1)*2+1); P=np.stack([np.interp(T,t,p[:,k]) for k in (0,1)],1); Z=np.interp(T,t,z); RR=np.stack([np.interp(T,t,r[:,k]) for k in (0,1)],1); B=np.interp(T,t,x['bank']); S=x['st'][np.clip(np.round(T).astype(int),0,m-1)]; hw=x['hw']
    a=np.maximum(((P.min(0)-R+4096)/2).astype(int),0); b=np.minimum(((P.max(0)+R+4096)/2).astype(int)+2,n); xs=(np.arange(a[0],b[0])+.5)*2-4096; zs=(np.arange(a[1],b[1])+.5)*2-4096; gx,gz=np.meshgrid(xs,zs); q=np.stack([gx.ravel(),gz.ravel()],1)
    for grp in (0,2):
        idx=np.where(S==grp)[0]
        if not len(idx): continue
        dd,ii=cKDTree(P[idx]).query(q,distance_upper_bound=R); ok=np.isfinite(dd); j=idx[np.minimum(ii,len(idx)-1)]; v=q-P[j]; lat=(v*RR[j]).sum(1); alo=np.sqrt(np.maximum((v**2).sum(1)-lat**2,0)); D=np.where(alo<3.2,np.abs(lat),dd); zr=Z[j]+np.clip(lat,-hw-1,hw+1)*-B[j]*np.where(True,1,1)
        sl=(slice(a[1],b[1]),slice(a[0],b[0])); sh=gx.shape; ok=ok.reshape(sh); D=D.reshape(sh); zr=zr.reshape(sh); al=alo.reshape(sh); W=hw+1.5
        if grp==0:
            e=np.maximum(D-W,0); cut=zr-.35*np.clip(e/1.2,0,1)*np.clip((3.2-e)/2.,0,1)+np.maximum(e-1.6,0)*1.05; fil=zr-.16-e*(1.3 if x['c'] in 'TS' else .75)
            cut=cut+np.maximum(e-1.6,0)*(1.6 if x['c'] in 'TSG' else .9); hi[sl]=np.where(ok,np.minimum(hi[sl],cut),hi[sl]); lo[sl]=np.where(ok,np.maximum(lo[sl],fil),lo[sl])
            w=np.where(ok&(D<W+.8)&(al<4),np.exp(-(D/hw)**2*2.)+1e-3,0); core[sl]+=w*(zr-.16); cw[sl]+=w
        else: brg[sl]=np.where(ok&(D<hw+4)&(al<6),np.minimum(brg[sl],zr-2.6),brg[sl])
        rd[sl]=np.where(ok&(D-hw<rd[sl]),D-hw,rd[sl]); 
    print(nm,flush=True)
h=H.copy(); m=np.where(lo>hi,.5*(lo+hi),0); lo2=np.where(lo>hi,m,lo); hi2=np.where(lo>hi,m,hi)
def smin(a,b,k): 
    q=np.clip(.5+.5*(b-a)/k,0,1); return b+(a-b)*q-k*q*(1-q)
h=np.where(hi2<1e8,smin(h,hi2,1.6),h); h=np.where(lo2>-1e8,-smin(-h,-lo2,1.6),h); q=cw>0; h[q]=core[q]/cw[q]
# rough up the fresh slopes a little so that cuttings look like rock, not like planed wood
rng=np.random.default_rng(3); ns=sum(gaussian_filter(rng.standard_normal((n,n)),s)*s*a for s,a in((1.2,.9),(3,.8),(7,.7))); ch=np.clip(np.abs(h-H)/3.,0,1)*np.clip((rd-2.2)/4.,0,1); h+=ns*ch*.9
h=np.minimum(h,brg)
# level ground for what was built, blended into the slope; roads stay as they are
import os
if os.path.exists('out/pads.npy'):
    for x,z,w_,l_,a in np.load('out/pads.npy'):
        R_=int((max(w_,l_)*.75+22)/2); i,j=int((x+4096)/2),int((z+4096)/2); sl=(slice(max(j-R_,0),min(j+R_,n)),slice(max(i-R_,0),min(i+R_,n))); gz,gx=np.mgrid[sl]; X_=(gx+.5)*2-4096-x; Z_=(gz+.5)*2-4096-z; u=np.abs(X_*np.cos(a)+Z_*np.sin(a))-w_/2; v=np.abs(-X_*np.sin(a)+Z_*np.cos(a))-l_/2; dd=np.hypot(np.maximum(u,0),np.maximum(v,0)); ins=(dd<=0)&(rd[sl]>1); y=float(np.median(h[sl][ins])); b=max(8.,abs(h[sl][ins]-y).max()*1.6); k=np.clip(1-dd/b,0,1); k=k*k*(3-2*k)*np.clip((rd[sl]-1.2)/7.,0,1); h[sl]=h[sl]*(1-k)+y*k
if os.path.exists('out/site.json'):      # the scar of the fallen thing: a furrow and a shallow crater with a rim
    import json
    x,z=json.load(open('out/site.json'))['site']['sat'][:2]; gz,gx=np.mgrid[int((z+4096)/2)-45:int((z+4096)/2)+46,int((x+4096)/2)-45:int((x+4096)/2)+46]; X_=(gx+.5)*2-4096-x; Z_=(gz+.5)*2-4096-z; r=np.hypot(X_,Z_); u=X_*-.6+Z_*-.8; v=np.abs(X_*.8-Z_*.6); w_=np.clip(1-r/8.,0,1); rim=np.exp(-((r-9.5)/2.4)**2)*.8; f=np.clip(1-v/3.6,0,1)*np.clip(u/8,0,1)*np.clip((62-u)/40,0,1); h[gz,gx]+=-1.7*w_*w_*(3-2*w_)+rim*np.where((v<4)&(u>0),.2,1.)-1.1*f+np.exp(-((v-5)/1.5)**2)*.35*np.clip(u/8,0,1)*np.clip((62-u)/40,0,1)
h.astype(np.float32).tofile('out/land.bin'); rd.astype(np.float32).tofile('out/rd.bin'); np.clip(np.abs(h-H)*(rd>1.),0,50).astype(np.float32).tofile('out/cut.bin'); print('done',h.min(),h.max())
