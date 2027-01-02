# sounds of the canyon and its riddles, all computed here
import numpy as np,wave
from scipy.signal import butter,lfilter,fftconvolve,sosfilt
S=44100; O='/home/claude/game/assets/audio/desert/'; r=np.random.default_rng(5); T=lambda s:np.arange(int(S*s))/S
def bp(x,a,b,o=2): return sosfilt(butter(o,[a,b],'bandpass',fs=S,output='sos'),x)
def lp(x,a,o=2): return sosfilt(butter(o,a,'lowpass',fs=S,output='sos'),x)
def rev(x,s=2.,wet=.35,dark=4000): n=int(S*s*1.4); ir=lp(r.standard_normal(n)*np.exp(-np.arange(n)/(S*s/3.)),dark); ir/=np.sqrt((ir**2).sum()); y=fftconvolve(np.r_[x,np.zeros(n)],ir)[:len(x)+n]; return np.r_[x,np.zeros(n)]*(1-wet)+y*wet
def out(n,x,pk=.8,loop=False):
    if loop: k=int(S*.25); w=np.linspace(0,1,k); x=x.copy(); x[:k]=x[:k]*w+x[-k:]*(1-w); x=x[:-k]
    x=x/np.abs(x).max()*pk; f=wave.open(O+n+'.wav','wb'); f.setnchannels(1); f.setsampwidth(2); f.setframerate(S); f.writeframes((x*32767).astype('<i2').tobytes()); f.close(); print(n,round(len(x)/S,2))
t=T(.16); out('beep',np.sin(2*np.pi*1240*t)*np.exp(-t*30)+.3*np.sin(2*np.pi*2480*t)*np.exp(-t*45),.6)
t=T(8.25); h=sum(a*np.sin(2*np.pi*f*t+p)*(1+.35*np.sin(2*np.pi*m*t+p)) for f,a,p,m in((55,1,0,.25),(55.5,.9,1,.125),(82.5,.55,2,.375),(110.25,.45,.4,.25),(165,.18,1.2,.5),(220.5,.10,.2,.625),(331,.05,.9,.75))); out('hum',h+lp(r.standard_normal(len(t)),180)*.8,.7,True)
t=T(10.25); g=np.zeros(len(t)); 
for k,f in enumerate((523.25,587.33,783.99,880,1046.5,1174.66,1567.98)): g+=np.sin(2*np.pi*f*(1+.0007*np.sin(2*np.pi*.11*k*t))*t+k)*np.clip(np.sin(2*np.pi*(t*.1*(1+k%3)+k*.17)),0,1)**2/(1+k*.55)
out('crystal',g+.15*bp(r.standard_normal(len(t)),2500,6000)*np.clip(np.sin(2*np.pi*.1*t),0,1)**3,.5,True)
M=dict(L='.-..',O='---',K='-.-',U='..-',P='.--.'); u=.11; seq=[]
for w in('LOOK','UP'):
    for c in w: 
        for q in M[c]: seq+=[(1,u if q=='.' else 3*u),(0,u)]
        seq+=[(0,2*u)]
    seq+=[(0,4*u)]
seq+=[(0,2.2)]; env=np.concatenate([np.full(int(S*d),v,float) for v,d in seq]); env=lp(env,90); t=np.arange(len(env))/S; out('morse',env*np.sin(2*np.pi*664*t)*.8+bp(r.standard_normal(len(t)),500,2600)*.10*(1+.5*np.sin(2*np.pi*.7*t)),.55)
t=T(2.); am=.5+.5*np.sign(np.sin(2*np.pi*19*t)); b=np.zeros(len(t)); k=int(S/38)
for i in range(int(2*38)): f=(1120,1415)[i%2]; q=T(.35); n=i*k; e=(np.sin(2*np.pi*f*q)+.5*np.sin(2*np.pi*f*2.76*q)+.25*np.sin(2*np.pi*f*5.4*q))*np.exp(-q*16); m=min(len(e),len(b)-n); b[n:n+m]+=e[:m]
out('ring',np.r_[b,np.zeros(int(S*3.2))],.6)
x=np.zeros(int(S*1.1))
for i in range(26): n=int(r.exponential(.10)*S); q=T(.06+.1*r.random()); e=bp(r.standard_normal(len(q)+200),300+900*r.random(),2500+3000*r.random())[200:]*np.exp(-q*(40+60*r.random())); m=min(len(e),max(len(x)-n,0)); x[n:n+m]+=e[:m]*r.uniform(.3,1)
x+=np.r_[lp(r.standard_normal(int(S*.3)),220)*np.exp(-T(.3)*14)*6,np.zeros(len(x)-int(S*.3))]; out('planks',x,.95)
t=T(8.25); f=210+38*np.sin(2*np.pi*.25*t)+9*np.sin(2*np.pi*5.5*t); ph=2*np.pi*np.cumsum(f)/S; out('ufo',np.sin(ph)+.35*np.sin(2*ph)+.5*np.sin(ph*.5+.7*np.sin(2*np.pi*1.25*t))+.25*bp(r.standard_normal(len(t)),150,700)*(1+np.sin(2*np.pi*9*t)),.6,True)
t=T(2.2); f=180*np.exp(t*2.1)*(1+.02*np.sin(2*np.pi*13*t)); ph=2*np.pi*np.cumsum(f)/S; e=np.minimum(t*5,1)*np.exp(-np.maximum(t-.5,0)*2.2); out('ufo_go',rev((np.sin(ph)+.4*np.sin(ph*1.5))*e+bp(r.standard_normal(len(t)),400,5000)*e*.5,1.6,.45),.9)
x=np.zeros(int(S*2.6))
for i,f in enumerate((392.,523.25,659.25,783.99,1174.66)): q=T(1.6); n=int(i*.13*S); x[n:n+len(q)]+=sum(a*np.sin(2*np.pi*f*m*q)*np.exp(-q*d) for m,a,d in((1,1,3),(2.01,.45,5),(3.02,.22,8),(5.1,.1,14)))*(.8+.1*i)
out('found',rev(x,2.4,.42,5200),.8)
import soundfile as sf
h,sr=sf.read('/home/claude/game/assets/audio/sfx/horn.wav'); h=h if h.ndim==1 else h.mean(1); h=np.interp(np.arange(0,len(h),sr/S),np.arange(len(h)),h); out('horn_far',rev(lp(h,1100,3),2.8,.62,1400),.8); h3=np.interp(np.arange(0,len(h),.71),np.arange(len(h)),h); out('horn_reply',rev(lp(np.r_[h3,np.zeros(int(S*.25)),h3,h3*.9],800,3),3.2,.72,1000),.8)
t=T(6.25); x=bp(r.standard_normal(len(t)),120,900)*.25*(1+.5*np.sin(2*np.pi*.7*t))
for i in range(150): n=int(r.random()*(len(t)-3000)); q=T(.02); x[n:n+len(q)]+=r.standard_normal(len(q))*np.exp(-q*300)*r.exponential(1.)
out('fire',x,.7,True)
t=T(9.25); w=bp(r.standard_normal(len(t)),180,520)*(1+.8*np.sin(2*np.pi*t/9*2))+bp(r.standard_normal(len(t)),700,1400)*.4*np.clip(np.sin(2*np.pi*t/9*3+1),0,1)**2; out('wind',w,.5,True)
