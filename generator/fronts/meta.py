import pickle,json,numpy as np
D=pickle.load(open('/home/claude/bistro/modl.pkl','rb')); o=[]
for k,d in D.items(): o.append(dict(name=k,w=float(d['w']),H=float(d['H']),eave=float(d['eave']),g=d['g'],zg=np.round(d['zg'],2).tolist()))
json.dump(o,open('/home/claude/bistro/meta.json','w')); print([(x['name'],round(x['w'],1),round(x['H'],1),x['eave']) for x in o])
