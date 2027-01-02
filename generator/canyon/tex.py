# ground layers of the canyon: every layer is neutral (mean .20 in each colour), the hue comes from the aerial photograph
import cv2,numpy as np,os
O='/home/claude/game/build_src/canyon/tex/'; os.makedirs(O,exist_ok=True); PH='/home/claude/assets/ph/tex/'; AC='/home/claude/assets/acg/'
def rd(k,m,g=False):
    f=PH+k+'/'+m[0]+'.jpg' if os.path.isdir(PH+k) else AC+k+'_2K-JPG/'+k+'_2K-JPG_'+m[1]+'.jpg'
    if not os.path.exists(f): return None
    im=cv2.imread(f,0 if g else 1); return cv2.resize(im,(2048,2048),interpolation=cv2.INTER_AREA) if im.shape[0]!=2048 or im.shape[1]!=2048 else im
lin=lambda x:np.where(x<=.04045,x/12.92,((x+.055)/1.055)**2.4); srgb=lambda x:np.where(x<=.0031308,x*12.92,1.055*np.maximum(x,1e-9)**(1/2.4)-.055)
PRE='t'
def layer(i,k,sat=.6,flat=180,con=1.,ng=1.):
    a=lin(rd(k,('Diffuse','Color'))[...,::-1].astype(np.float32)/255); g=a.mean(2); b=cv2.resize(cv2.GaussianBlur(np.tile(cv2.resize(g,(256,256),interpolation=cv2.INTER_AREA),(3,3)),(0,0),flat/8)[256-8:512+8,256-8:512+8],(2176,2176),interpolation=cv2.INTER_CUBIC)[64:-64,64:-64]; a=a*((g.mean()/b)**.8)[...,None]; a/=a.reshape(-1,3).mean(0); l=a.mean(2,keepdims=True); a=(l+(a-l)*sat)**con; a=a/a.reshape(-1,3).mean(0)*.20
    h=rd(k,('Displacement','Displacement'),True); h=np.full((2048,2048),128,np.uint8) if h is None else h; lo,hi=np.percentile(h,[1,99]); h=np.clip((h.astype(np.float32)-lo)/max(hi-lo,1),0,1); n=rd(k,('nor_gl','NormalGL')); r=rd(k,('Rough','Roughness'),True); ao=rd(k,('AO','AmbientOcclusion'),True); ao=np.full((2048,2048),255,np.uint8) if ao is None else ao
    if ng!=1: n=np.clip((n.astype(np.float32)-127.5)*ng+127.5,0,255).astype(np.uint8)
    cv2.imwrite(O+PRE+'%02d_a.png'%i,np.dstack([np.clip(srgb(np.clip(a,0,1))*255+.5,0,255)[...,::-1],h*255]).astype(np.uint8)); cv2.imwrite(O+PRE+'%02d_n.png'%i,np.dstack([r,n[...,1],n[...,2],ao])); print(i,k,round(float(a.std()),3))
if __name__=='__main__':
    for i,t in enumerate([('red_mud_stones',.5),('cracked_red_ground',.5),('rock_boulder_cracked',.5),('rocks_ground_01',.5),('sandstone_cracks',.5),('cliff_side',.75,500),('Ground097',.5),('dry_ground_rocks',.5),('mud_cracked_dry_riverbed_002',.5),('Rock060',.6,500),('Rock061',.6,500)]): layer(i,*t)
