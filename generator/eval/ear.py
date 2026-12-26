import sys,sherpa_onnx as so,soundfile as sf,numpy as np,glob
so_=None
D='/home/claude/ear/ced/'; m=[f for f in glob.glob(D+'*.onnx') if 'int8' in f]
T=so.AudioTagging(so.AudioTaggingConfig(model=so.AudioTaggingModelConfig(ced=m[0],num_threads=1),labels=glob.glob(D+'*.csv')[0],top_k=12))
def tag(x,sr,k=8):
    s=T.create_stream(); s.accept_waveform(sr,x.astype(np.float32)); return [(e.name,round(e.prob,2)) for e in T.compute(s)][:k]
def load(f,a=0,b=None):
    x,sr=sf.read(f,always_2d=True); x=x.mean(1); return x[int(a*sr):None if b is None else int(b*sr)],sr
if __name__=='__main__':
    for f in sys.argv[1:]:
        x,sr=load(f)
        if len(x)<100: continue
        if len(x)<2*sr: x=np.concatenate([np.zeros(sr//4),x,np.zeros(2*sr-len(x))])
        print('@',f.split('/')[-1],round(len(x)/sr,1),'s',', '.join('%s %.2f'%q for q in tag(x,sr,6)),flush=True)
