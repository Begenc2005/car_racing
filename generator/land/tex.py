# terrain, road and wall layers: albedo+height, normal+roughness+cavity
import cv2,numpy as np,os
P='/home/claude/assets/ph/tex/'; O='/home/claude/game/build_src/land/tex/'; os.makedirs(O,exist_ok=True)
def rd(k,m,g=False):
    f=P+k+'/'+m+'.jpg'
    if not os.path.exists(f): return None
    im=cv2.imread(f,0 if g else 1); return cv2.resize(im,(2048,2048),interpolation=cv2.INTER_AREA) if im.shape[0]!=2048 else im
lin=lambda x:np.where(x<=.04045,x/12.92,((x+.055)/1.055)**2.4); srgb=lambda x:np.where(x<=.0031308,x*12.92,1.055*np.maximum(x,1e-9)**(1/2.4)-.055)
def layer(i,k,sat=1.,mean=None,tint=None,pref='t'):
    a=rd(k,'Diffuse')[...,::-1].astype(np.float32)/255; a=lin(a); g=a.mean(2,keepdims=True)
    # flatten large scale brightness so the tile does not repeat visibly
    b=cv2.GaussianBlur(cv2.copyMakeBorder(g[...,0],512,512,512,512,cv2.BORDER_WRAP),(0,0),180)[512:-512,512:-512,None]; a*= (g.mean()/b)**.75; g=a.mean(2,keepdims=True); a=g+(a-g)*sat
    if tint is not None: a*=np.array(tint,np.float32)
    if mean is not None: a*=mean/a.mean()
    h=rd(k,'Displacement',True); h=np.full((2048,2048),128,np.uint8) if h is None else h; lo,hi=np.percentile(h,[1,99]); h=np.clip((h.astype(np.float32)-lo)/max(hi-lo,1),0,1)
    n=rd(k,'nor_gl'); r=rd(k,'Rough',True); ao=rd(k,'AO',True); ao=np.full((2048,2048),255,np.uint8) if ao is None else ao; r=np.full((2048,2048),220,np.uint8) if r is None else r
    A=np.dstack([np.clip(srgb(np.clip(a,0,1))*255+.5,0,255)[...,::-1],h*255]).astype(np.uint8); cv2.imwrite(O+'%s%02d_a.png'%(pref,i),A); cv2.imwrite(O+'%s%02d_n.png'%(pref,i),np.dstack([r,n[...,1],n[...,2],ao])) # BGRA: b=rough g=ny r=nx a=ao
    m=a.reshape(-1,3).mean(0); print(pref,i,k,'mean',np.round(m,3)); return m
if __name__=='__main__':
    # terrain
    T=[('leafy_grass',.85,.088,(.66,1.0,.50)),('sparse_grass',.80,.058,(.70,1.,.62)),('forest_leaves_02',.62,.060,(1.,.92,.78)),('rocks_ground_01',.75,.190,None),('marble_cliff_03',.34,.215,None),('aerial_rocks_02',.55,.150,None),('coast_sand_01',.85,.300,(1.08,1.,.86)),('rocky_trail',.70,.190,None),('snow_02',.6,.78,None),('withered_grass',.95,.205,(1.05,1.,.74))]
    M=[layer(i,*t) for i,t in enumerate(T)]
    R=[('asphalt_02',.5,.062,None),('worn_asphalt',.35,.055,None),('asphalt_04',.4,.085,None),('road_damaged',.25,.060,None),('gravel_road',.75,.190,(1.,.96,.88)),('rocky_trail',.7,.175,None),('aerial_asphalt_01',.3,.10,None)]
    for i,t in enumerate(R): layer(i,*t,pref='r')
    for i,t in enumerate([('stacked_stone_wall',.35,.16,None),('rustic_stone_wall',.45,.19,None)]): layer(i,*t,pref='w')
    print(np.round(np.array(M),4).tolist())
