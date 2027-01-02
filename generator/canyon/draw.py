import pickle,cv2,numpy as np
d=pickle.load(open('/home/claude/canyon/out/roads.pkl','rb')); im=cv2.imread('/tmp/l.jpg'); S=1640
C=dict(H=(0,0,255),K=(255,0,255),F=(0,255,255),M=(255,255,255),G=(0,120,255),B=(255,200,0))
for n,x in d['X'].items():
    p=((x['p']+4096)/8192*S*8).astype(np.int32); cv2.polylines(im,[p],False,C[x['c']],3,cv2.LINE_AA,3)
    for i in np.where(x['st']>0)[0]: cv2.circle(im,tuple(p[i]//8),4,(0,0,0) if x['st'][i]==1 else (255,80,0),-1)
    q=p[len(p)//2]//8; cv2.putText(im,n,tuple(q),0,.6,(0,0,0),3); cv2.putText(im,n,tuple(q),0,.6,(255,255,255),1)
cv2.imwrite('/tmp/roads.jpg',im[300:1500])
