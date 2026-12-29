# the road network: nodes in km, edges with a class and way points
NODES=dict(C1=(-3.40,2.40),C2=(-1.72,2.20),C3=(.38,2.40),C4=(1.40,1.24),C5=(2.04,2.12),L1=(.10,-.56),L2=(-1.60,-.58),L3=(-1.80,.24),L4=(-.12,.30),V1=(.80,.40),N1=(.90,-1.70),R1=(-1.66,1.00),W1=(-3.55,.15),G1=(-.12,1.22),C7=(-.20,2.56))
#        class: max grade, turn cost, side slope cost, max turn step, keep away, longest bridge/tunnel
CLS=dict(H=(.055,55,1.2,1,30.,300),K=(.075,18,.7,1,30.,420),F=(.078,22,.8,1,30.,320),M=(.085,8,.40,2,30.,430),G=(.12,10,.5,2,30.,0))
E=[('h1','H',['C1',(-2.45,2.72),'C2']),('h2a','H',['C2','C7']),('h2b','H',['C7','C3']),
('v1','F',['C5','C4']),('v2','F',['C4','V1']),('k1','M',['C5',(2.72,2.38),(3.66,2.08),(2.45,2.56),'C4']),('v3','F',['V1','L4']),
('l1','F',['L4','L1']),('l2','F',['L1','L2']),('l3','F',['L2','L3']),('l4','F',['L3',(-1.0,.48),'L4']),('r1','F',['L3','R1']),('r2','F',['R1','C2']),
('n1','F',['L1','N1']),('s1','M',['N1',(1.22,-1.12),(1.45,-.45),'V1']),('t1','M',['N1',(-.35,-1.55),'L2']),
('w1','F',['L2',(-2.75,-.20),'W1']),('w2','F',['W1','L3']),('w3','F',['W1',(-3.40,1.25),'C1']),
('g1','G',['R1','G1']),('g2','G',['G1','V1']),('g3','G',['G1','C7'])]
P=lambda q:NODES[q] if isinstance(q,str) else q
if __name__=='__main__':
    import subprocess,numpy as np,cv2,sys,pickle
    s=''.join('%s %g %g %g %d %g %g %d %s\n'%((n,)+CLS[c]+(len(w),' '.join('%g %g'%P(q) for q in w))) for n,c,w in E)
    r=subprocess.run(['./route'],input=s,capture_output=True,text=True); print(r.stderr); L=r.stdout.split('\n'); i=0; R={}
    while i<len(L) and L[i].strip(): n,k=L[i].split(); k=int(k); R[n]=np.array([[float(v) for v in l.split()] for l in L[i+1:i+1+k]]); i+=k+1
    pickle.dump(R,open('out/route.pkl','wb')); im=cv2.imread('/tmp/l.jpg'); S=1640
    for (n,c,w) in E:
        if len(R.get(n,[]))>2: Q=R[n]; R[n]=Q[:,:2]; [cv2.line(im,*[tuple(((Q[i,:2]+4096)/8192*S).astype(int)) for i in (k-1,k)],(255,80,0) if Q[k,2]==2 else (0,0,0),11,cv2.LINE_AA) for k in range(1,len(Q)) if Q[k,2]>0]; print(n,[('tunnel' if Q[k,2]==1 else 'bridge',int(np.hypot(*(Q[k,:2]-Q[k-1,:2])))) for k in range(1,len(Q)) if Q[k,2]>0]); cv2.polylines(im,[((R[n]+4096)/8192*S*8).astype(np.int32)],False,dict(H=(0,0,255),K=(255,0,255),F=(0,255,255),M=(255,255,255),G=(0,120,255))[c],3,cv2.LINE_AA,3); d=np.linalg.norm(np.diff(R[n],axis=0),axis=1).sum(); print(n,c,round(d)); m=R[n][len(R[n])//2]; cv2.putText(im,n,tuple(((m+4096)/8192*S).astype(int)),0,.7,(0,0,0),3); cv2.putText(im,n,tuple(((m+4096)/8192*S).astype(int)),0,.7,(255,255,255),1)
    cv2.imwrite('/tmp/roads.jpg',im)
