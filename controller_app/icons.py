# icons (Material Design Icons, Apache 2.0) to plain move/line/curve numbers
import svgelements as sv,re
A=dict(acc='car-speed-limiter',brk='car-brake-alert',left='chevron-left',right='chevron-right',drift='car-brake-parking',nitro='fire',cam='camera-switch',look='car-back',reset='car-lifted-pickup',rewind='rewind',gup='chevron-double-up',gdn='chevron-double-down',mode='car-cog',lamps='car-light-dimmed',beam='car-light-high',hazard='hazard-lights',sig_l='arrow-left-bold',sig_r='arrow-right-bold',cruise='car-cruise-control',cr_up='plus',cr_dn='minus',height='arrow-expand-vertical',air='car-tire-alert',winch='hook',horn='bullhorn',photo='camera',pause='pause',wiper='wiper',ok='check-bold',back='arrow-left-top-bold',up='chevron-up',down='chevron-down',
 wifi='wifi',usb='usb',bt='bluetooth',ble='bluetooth-audio',gear='cog',edit='pencil',play='play',add='plus-circle',bin='delete',dup='content-copy',undo='undo',redo='redo',save='content-save',share='share-variant',imp='import',close='close',wheel='steering',tilt='screen-rotation',slider='arrow-left-right-bold',stick='gamepad-circle',pedal='car-clutch',dash='speedometer',touch='gesture-tap',layers='layers',rotate='rotate-right',vib='vibrate',palette='palette',target='crosshairs-gps',info='information',signal='signal',mirror='flip-horizontal',lang='translate',grid='grid',vol='volume-high',shake='cellphone-wireless',pc='monitor',phone='cellphone',battery='battery',ring='circle-outline',square='square-rounded-outline',lock='lock',copy='content-copy',eye='eye',flag='flag-checkered',bolt='lightning-bolt',star='star',hand='hand-back-left')
out=[]
for k,f in A.items():
    d=re.search(r' d="([^"]+)"',open('package/svg/%s.svg'%f).read()).group(1); o=[]; n=lambda v:('%.2f'%v).rstrip('0').rstrip('.')
    for s in sv.Path(d):
        t=type(s).__name__
        if t=='Move': o.append('M'+n(s.end.x)+' '+n(s.end.y))
        elif t=='Line': o.append('L'+n(s.end.x)+' '+n(s.end.y))
        elif t=='Close': o.append('Z')
        elif t=='CubicBezier': o.append('C'+' '.join(n(v) for p in(s.control1,s.control2,s.end) for v in(p.x,p.y)))
        elif t=='QuadraticBezier': o.append('Q'+' '.join(n(v) for p in(s.control,s.end) for v in(p.x,p.y)))
        elif t=='Arc':
            for c in s.as_cubic_curves(): o.append('C'+' '.join(n(v) for p in(c.control1,c.control2,c.end) for v in(p.x,p.y)))
    out.append(k+'='+''.join(o))
open('assets/icons.txt','w').write('\n'.join(out)); print(len(out))
