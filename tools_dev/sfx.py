import numpy as np,soundfile as sf,subprocess,io,shutil,os
A='/home/claude/assets/audio/'; O='/home/claude/game/assets/audio/'; SR=44100
def rd(n,ch=1): r=subprocess.run(['ffmpeg','-v','error','-i',A+f'fs/{n}.mp3','-f','f32le','-ac',str(ch),'-ar',str(SR),'-'],capture_output=True).stdout; return np.frombuffer(r,np.float32).reshape(-1,ch).copy()
def wr(n,x,g=.9): x=x/np.abs(x).max()*g; sf.write(O+'sfx/'+n+'.wav',x,SR,subtype='PCM_16')
def xloop(x,f): k=int(f*SR); t=np.linspace(0,1,k)[:,None]; y=x[:-k].copy(); y[:k]=y[:k]*np.sqrt(t)+x[-k:]*np.sqrt(1-t); return y
def trim(x,th=.02): e=np.abs(x).max(1); i=np.where(e>th*e.max())[0]; return x[max(0,i[0]-200):i[-1]+2000]
s=rd('skid'); e=np.convolve(np.abs(s[:,0]),np.ones(2205)/2205,'same'); print('skid env',[round(float(v),3) for v in e[::SR//4]])
a=int(np.argmax(np.convolve(e,np.ones(int(2.2*SR)),'valid'))); wr('skid',xloop(s[a:a+int(2.2*SR)],.4),.8)
for n in('crash1','crash2','crash3','crash4','glass','gear','click','hover','buy','horn'): wr(n,trim(rd(n)),.92)
wr('scrape',xloop(trim(rd('scrape')),.3),.7); wr('rain',xloop(rd('rain',2),1.0),.6); wr('city',xloop(rd('city',2),1.5),.6); wr('wind',xloop(rd('wind'),1.0),.6); wr('nitro',trim(rd('nitro')),.8); wr('whoosh',trim(rd('whoosh')),.8); wr('thunder',trim(rd('thunder',2)),.8)
# synthesised cues
t=np.arange(int(.5*SR))/SR; bp=lambda f,d:np.sin(2*np.pi*f*t)*np.exp(-t/d)*np.clip(t/.003,0,1)
wr('count',(bp(440,.13)+.4*bp(880,.09))[:,None],.7); wr('go',(bp(880,.28)+.5*bp(1760,.2)+.3*bp(1320,.25))[:,None],.8); wr('pickup',np.concatenate([bp(660,.06)[:2600],bp(990,.06)[:2600],bp(1480,.16)])[:,None],.6); wr('tick',bp(1500,.012)[:3000][:,None],.4)
t2=np.arange(int(1.1*SR))/SR; b=np.sin(2*np.pi*(120*np.exp(-t2*3)+34)*t2)*np.exp(-t2/.35)+.3*np.random.default_rng(1).normal(0,1,len(t2))*np.exp(-t2/.05); wr('boom',b[:,None],.9)
n=np.random.default_rng(2).normal(0,1,int(2.5*SR)); F=np.fft.rfft(n); f=np.fft.rfftfreq(len(n),1/SR); j=np.fft.irfft(F*(1/(1+(f/900)**2))*(f/(f+90)),len(n))+.25*np.fft.irfft(F*np.exp(-((f-2600)/900)**2),len(n)); wr('jet',xloop(j[:,None],.4),.7); r=np.fft.irfft(F*np.exp(-((np.log(np.maximum(f,1))-np.log(420))/.7)**2),len(n)); wr('road',xloop(r[:,None],.4),.6)
for a,b in dict(menu='midnight-drive',menu2='synth-wave',race1='the-rush',race2='backup-plan',race3='a-flawless-getaway',race4='drum-and-bass',race5='cyberpunk-moonlight-sonata',race6='midnight-cruiser').items(): shutil.copy(A+f'oga/{b}.ogg',O+f'music/{a}.ogg')
