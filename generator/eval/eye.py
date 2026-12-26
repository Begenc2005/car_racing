import sys,numpy as np,onnxruntime as ort,cv2
from tokenizers import Tokenizer
D='/home/claude/eye/'; o=ort.SessionOptions(); o.intra_op_num_threads=1
V=ort.InferenceSession(D+'vision_model_quantized.onnx',o); X=ort.InferenceSession(D+'text_model_quantized.onnx',o); K=Tokenizer.from_file(D+'tokenizer.json')
PH=['a photo of a city street with cars taken with a real camera','a frame of real dashcam video of a street','a real photograph of a sports car on a road','a film still from a real car chase shot on location']
GM=['a screenshot of a video game','a screenshot from a racing game','a 3D computer graphics render of a street','a low quality CGI scene']
def txt(L):
    n=[i.name for i in X.get_inputs()]; R=[]
    for t in L:
        ids=K.encode(t).ids; d={'input_ids':np.array([ids],np.int64)}
        if 'attention_mask' in n: d['attention_mask']=np.ones((1,len(ids)),np.int64)
        e=X.run(None,d)[0][0]; R.append(e/np.linalg.norm(e))
    return np.array(R)
TP,TG=txt(PH),txt(GM)
def emb(im):   # BGR uint8, any size: centre square
    h,w=im.shape[:2]; s=min(h,w); im=im[(h-s)//2:(h+s)//2,(w-s)//2:(w+s)//2]; im=cv2.resize(im,(224,224),interpolation=cv2.INTER_AREA)[...,::-1].astype(np.float32)/255.; im=(im-[.48145466,.4578275,.40821073])/[.26862954,.26130258,.27577711]; e=V.run(None,{V.get_inputs()[0].name:im.transpose(2,0,1)[None].astype(np.float32)})[0][0]; return e/np.linalg.norm(e)
def real(im):  # >0 = rather a photograph; average over three crops
    h,w=im.shape[:2]; C=[im[int(h*.12):int(h*.80),int(w*a):int(w*a)+int(h*.68)] for a in (.12,.32,.52)]; v=[]
    for c in C: e=emb(c); v.append(100*(np.sort(TP@e)[-2:].mean()-np.sort(TG@e)[-2:].mean()))
    return float(np.mean(v)),v
if __name__=='__main__':
    for f in sys.argv[1:]:
        im=cv2.imread(f); r,v=real(im); print('%-34s %6.2f  '%(f.split('/')[-1],r),' '.join('%5.1f'%x for x in v))
