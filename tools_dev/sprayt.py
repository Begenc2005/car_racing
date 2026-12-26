import numpy as np, cv2
N=512; rng=np.random.default_rng(4)
def octave(fx,fy,seed):
    g=np.random.default_rng(seed).normal(size=(N,N)); F=np.fft.fft2(g); u=np.fft.fftfreq(N)*N; X,Y=np.meshgrid(u,u)
    r=np.sqrt((X/fx)**2+(Y/fy)**2); return np.real(np.fft.ifft2(F*np.exp(-0.5*((r-1)/0.45)**2)))
def norm(a): a=a-a.mean(); return a/a.std()
# billowing mist: fractal, a little stretched along the travel direction, with a sharp side (curl like filaments)
m=sum(norm(octave(4*2**k*.55,4*2**k,10+k))*0.62**k for k in range(6)); r=1-np.abs(norm(sum(norm(octave(5*2**k*.5,5*2**k,40+k))*0.6**k for k in range(5))))
m=norm(m)*.75+norm(r)*.45; m=np.clip(norm(m)*.21+.5,0,1)
# droplets: thousands of short streaks of very different size
d=np.zeros((N*2,N*2),np.float32)
for i in range(5200):
    x,y=rng.uniform(0,N*2,2); L=rng.uniform(3,10)*(1+3*rng.random()**4); a=rng.normal(0,.10); w=1 if rng.random()<.93 else 2; b=rng.uniform(.25,1)
    for ox in (-N*2,0,N*2):
        for oy in (-N*2,0,N*2):
            p=(x+ox,y+oy); q=(p[0]+L*np.cos(a),p[1]+L*np.sin(a))
            if -40<p[0]<N*2+40 and -40<p[1]<N*2+40: cv2.line(d,(int(p[0]*8),int(p[1]*8)),(int(q[0]*8),int(q[1]*8)),float(b),w,cv2.LINE_AA,3)
d=cv2.resize(d,(N,N),interpolation=cv2.INTER_AREA); d=np.clip(d*1.5,0,1)
lo=np.clip(norm(sum(norm(octave(2.2*2**k,2.2*2**k,70+k))*0.55**k for k in range(4)))*.2+.5,0,1)
o=np.dstack([lo,d,m]); cv2.imwrite('/home/claude/game/assets/fx/spray.png',(o*255+.5).astype(np.uint8)); cv2.imwrite('/tmp/c.jpg',np.hstack([m,d,lo])*255)
