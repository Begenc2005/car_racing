"""Physically inspired engine synthesis: firing order -> exhaust pulses -> pipe resonances -> muffler -> loops."""
import numpy as np,soundfile as sf,os
SR=44100; O='/home/claude/game/assets/audio/engine/'; rng=np.random.default_rng(1)
# angle (deg of 720) , bank, per firing event
E={
 'i4':dict(f=[(0,0),(180,0),(360,0),(540,0)],pipe=[(1.1,.62),(2.6,.35)],cut=2600,grit=.55,res=[(110,3,.5),(240,3,.8),(520,2.5,.5)],turbo=1,rpms=[950,1800,3000,4300,5600,7000]),
 'v8':dict(f=[(0,0),(90,1),(180,0),(270,0),(360,1),(450,0),(540,1),(630,1)],pipe=[(1.5,.70),(3.1,.42)],cut=1700,grit=.9,res=[(75,3,1.0),(150,3,.9),(310,2.5,.6)],turbo=0,rpms=[750,1500,2600,3700,4900,6200]),
 'v10':dict(f=[(i*72,i%2) for i in range(10)],pipe=[(.72,.66),(1.6,.38)],cut=5200,grit=.6,res=[(180,3,.5),(430,3,.9),(900,2.2,.8),(1700,2,.4)],turbo=0,rpms=[1000,2200,3700,5200,6900,8500]),
 'v12':dict(f=[(i*60,i%2) for i in range(12)],pipe=[(.8,.60),(1.8,.36)],cut=4600,grit=.45,res=[(160,3,.6),(380,3,.9),(820,2.4,.7),(1500,2,.35)],turbo=0,rpms=[900,2000,3500,5000,6700,8700]),
 'v6t':dict(f=[(i*120+(6 if i%2 else 0),i%2) for i in range(6)],pipe=[(1.0,.64),(2.1,.38)],cut=3300,grit=.65,res=[(130,3,.7),(290,3,.8),(640,2.4,.6)],turbo=1,rpms=[950,2000,3400,4900,6400,8100]),
 'v8t':dict(f=[(i*90,i%2) for i in range(8)],pipe=[(.85,.68),(1.9,.40)],cut=4200,grit=.7,res=[(140,3,.7),(340,3,.9),(760,2.3,.7)],turbo=1,rpms=[1000,2200,3800,5400,7200,9000]),
}
def bp(f,fc,q): w=f/fc; return 1/np.sqrt(1+(q*(w-1/np.maximum(w,1e-6)))**2)
def loop(c,rpm,on):
    cyc=120./rpm; m=max(4,int(round(1.9/cyc))); N=int(round(m*cyc*SR)); n=np.arange(N); f=np.fft.rfftfreq(N,1/SR); out=np.zeros(N)
    banks=[np.zeros(N),np.zeros(N)]; tau=(.00105 if on else .0016)*(3500/ max(rpm,1400))**.35
    L=int(.03*SR); tt=np.arange(L)/SR; cylg=1+rng.normal(0,.07,len(c['f'])); 
    for k in range(m):
        for j,(a,b) in enumerate(c['f']):
            t0=(k+a/720.)*cyc*SR+rng.normal(0,.00006*SR*(1.6 if on else 3)); i0=int(np.floor(t0)); fr=t0-i0; amp=cylg[j]*(1+rng.normal(0,.05 if on else .22)); t=np.maximum(tt-fr/SR,0)
            p=(t/tau)*np.exp(1-t/tau)-.42*(t/(tau*2.6))*np.exp(1-t/(tau*2.6)); 
            if on: p=p+ .10*c['grit']*rng.normal(0,1,L)*np.exp(-t/(tau*2.2))*(t>0)
            idx=(i0+np.arange(L))%N; banks[b][idx]+=amp*p
    # bank dependent header length, pipe comb
    H=np.zeros_like(f,dtype=complex)
    for b in(0,1):
        X=np.fft.rfft(banks[b]); 
        for ln,g in c['pipe']:
            D=2*ln*(1+.07*b)/420.; lp=1/(1+1j*f/1500.); X=X/(1+g*lp*np.exp(-2j*np.pi*f*D))
        H+=X*(1 if b==0 else .92)
    eq=.35+sum(g*bp(f,fc,q) for fc,q,g in c['res']); cut=c['cut']*(1 if on else .42)*(0.75+.5*rpm/c['rpms'][-1]); H*=eq*(1/np.sqrt(1+(f/cut)**4))*(f/(f+28))
    x=np.fft.irfft(H,N); x/=np.sqrt((x**2).mean())+1e-9; dr=1.6+1.6*c['grit'] if on else 1.0; x=np.tanh(x*.42*dr)/np.tanh(.42*dr*2.2)
    # intake + mechanical noise, synchronous
    nz=np.fft.irfft(np.fft.rfft(rng.normal(0,1,N))*bp(f,900 if on else 600,1.1)*(1/np.sqrt(1+(f/3800)**4)),N); env=.6+.4*np.sin(2*np.pi*n/N*m*len(c['f'])); x+=nz/nz.std()*env*(.050 if on else .028)*(.5+rpm/c['rpms'][-1])
    ph=2*np.pi*n/N*m; x+=.012*np.sin(ph*len(c['f'])*4.0+.6*np.sin(ph))*(rpm/c['rpms'][-1])
    if not on:  # overrun crackle
        for _ in range(int(rng.integers(3,7)) if c['grit']>.5 and rpm>2500 else 0):
            i0=int(rng.integers(0,N)); L2=int(.05*SR); b=rng.normal(0,1,L2)*np.exp(-np.arange(L2)/SR/.007); b=np.convolve(b,np.ones(9)/9,'same'); x[(i0+np.arange(L2))%N]+=b*rng.uniform(.8,1.8)
    x=x-x.mean(); return x/np.abs(x).max()*(.80 if on else .52)
for k,c in E.items():
    for i,r in enumerate(c['rpms']):
        for on in(1,0): sf.write(f'{O}{k}_{"on" if on else "off"}_{i}.wav',loop(c,r,on).astype(np.float32),SR,subtype='PCM_16')
# electric drive : orders of motor + inverter
for i,r in enumerate([1500,4000,7000,10000,13000,15500]):
    N=int(round(SR*1.6)); w=2*np.pi*np.arange(N)/N; base=round(r/60.*1.6); x=sum(a*np.sin(w*base*o+p) for o,a,p in((2,.18,0),(4,.30,1),(8,.42,2),(12,.12,.5),(16,.10,1.5),(24,.08,.2),(48,.05,.9))); x*=1+.10*np.sin(w*base/2); f=np.fft.rfftfreq(N,1/SR); nz=np.fft.irfft(np.fft.rfft(rng.normal(0,1,N))*bp(f,300+r*.08,1.5),N); x=x/np.abs(x).max()+.10*nz/nz.std()
    for on,g in((1,.55),(0,.30)): y=x/np.abs(x).max()*g; sf.write(f'{O}ev_{"on" if on else "off"}_{i}.wav',y.astype(np.float32),SR,subtype='PCM_16')
# turbo whistle loop
N=SR*2; f=np.fft.rfftfreq(N,1/SR); nz=np.fft.irfft(np.fft.rfft(rng.normal(0,1,N))*(bp(f,6200,14)+.35*bp(f,3100,5)),N); sf.write(O+'turbo.wav',(nz/np.abs(nz).max()*.5).astype(np.float32),SR,subtype='PCM_16')
N=int(SR*.55); t=np.arange(N)/SR; b=np.random.default_rng(3).normal(0,1,N); F=np.fft.rfft(b); f=np.fft.rfftfreq(N,1/SR); b=np.fft.irfft(F*(bp(f,2400,1.2)+.4*bp(f,900,1)),N); b*=np.exp(-t/.13)*(1+.55*np.sin(2*np.pi*t*(34-18*t)))*np.clip(t/.008,0,1); sf.write(O+'bov.wav',(b/np.abs(b).max()*.6).astype(np.float32),SR,subtype='PCM_16')
