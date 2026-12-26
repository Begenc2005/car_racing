import sys; sys.path.insert(0,'/home/claude/tools'); from fxcut import *
O='/home/claude/game/assets/audio/pro/ui/'
def cut(n,f,a,b,pk=.8,hp=30,fo=.1,fi=.002): wr(O+n+'.wav',norm(shot(flt(load('ui/'+f,a,b,True),hp),fi,fo),pk=pk))
cut('hover','LV-HTIS_Beeps_Tiny_02*',0,.35,.5,300,.12); cut('click','G4F*Cursor_Click*',.10,.85,.7); cut('back','G4F*Window_Close*',.10,.95,.65); cut('sel','LV-HTIS_Micro_High_Tech_07*',0,.33,.55,150)
cut('buy','G4F*Action_Confirm*',.1,2.9,.8,30,.4); cut('count','Select_heavy*',.2,1.5,.85,40,.5); cut('pickup','UIAlert_Coll*',0,.31,.85); cut('lap','Just_Whoosh_086*',0,1.45,.8,40,.3); cut('whoosh','Just_Whoosh_176*',0,1.8,.8,40,.4)
a=load('ui/Cinematic_Hit_020*',.12,4.5,True); b=load('ui/Select_heavy*',.2,2.4,True); b=b[::2]; b=np.pad(b,((0,len(a)-len(b)),(0,0))); wr(O+'go.wav',norm(shot(flt(a*.7/np.abs(a).max()+b*.6/np.abs(b).max(),28),.001,1.5),pk=.95))
cut('takedown','Cinematic_Hit_009*',1.02,5.5,.95,25,1.5); cut('result','Cinematic_Hit_011*',1.45,6.5,.9,25,1.5); cut('wipe','Cinematic_Transition_015*',.0,3.2,.7,30,1.0); cut('nitro1','LV-HTIS_Energy_B*',0,1.01,.85,30,.3); cut('nitro2','Just_Whoosh_106*',0.05,1.7,.9,30,.4); cut('nitro3','DSGNBass_Bass_Drop_Downer_Fast_12*',0,1.6,.9,22,.5); cut('elim','LV-HTIS_Power_Down*',.1,1.7,.7,30,.4); cut('slow','Sub_Low_Move*',.4,3.5,.8,25,.8)
