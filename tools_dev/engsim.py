"""offline copy of the in-game loop mixer: rpm sweep up (on) and down (off) -> wav + spectrogram"""
import sys,json,numpy as np,wave
B='/home/claude/build/snd/out/'; SR=48000
def rd(p):
    w=wave.open(p); return np.frombuffer(w.readframes(w.getnframes()),'<i2').astype(np.float32)/32768
def sim(k,r0,r1,T,layer):
    J=json.load(open(B+k+'.json'))[layer]; R=np.array(J['rpm']); L=[rd(B+f'{k}_{layer}_{i}.wav') for i in range(len(R))]; n=int(T*SR); t=np.arange(n)/n; rpm=r0*(r1/r0)**t; ph=np.cumsum(rpm/120/SR); y=np.zeros(n,np.float32); x=np.interp(np.log(rpm),np.log(R),np.arange(len(R)))
    db=np.array(J['db'])*.5
    for i in range(len(R)):
        w=np.clip(1-np.abs(x-i),0,1); m=np.where(w>0)[0]
        if len(m)==0: continue
        N=len(L[i]); p=(ph[m]/J['cyc'][i]%1)*N; a=np.floor(p).astype(int); f=(p-a).astype(np.float32); y[m]+=w[m]**.8*10**(db[i]/20)*(L[i][a%N]*(1-f)+L[i][(a+1)%N]*f)
    return y
if __name__=='__main__':
    for k in sys.argv[1:]:
        J=json.load(open(B+k+'.json')); a=sim(k,J['on']['rpm'][0],J['on']['rpm'][-1],7,'on'); b=sim(k,J['off']['rpm'][-1],J['off']['rpm'][0],7,'off'); y=np.concatenate([a,b]); w=wave.open(f'/tmp/sim_{k}.wav','wb'); w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((np.clip(y,-1,1)*32767).astype('<i2').tobytes())
