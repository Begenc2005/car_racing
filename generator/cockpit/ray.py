import ctypes,numpy as np
L=ctypes.CDLL('/home/claude/cockpit/libray.so'); L.build.restype=ctypes.c_void_p; P=ctypes.c_void_p
def _p(a): return a.ctypes.data_as(P)
class Ray:
    def __init__(s,v,t): s.v=np.ascontiguousarray(v,'f4'); s.t=np.ascontiguousarray(t,'i4'); s.h=P(L.build(_p(s.v),len(s.v),_p(s.t),len(s.t)))
    def cast(s,o,d,tm=10.):
        o=np.ascontiguousarray(o,'f4'); d=np.ascontiguousarray(d,'f4'); n=len(o); t=np.zeros(n,'f4'); i=np.zeros(n,'i4'); L.cast(s.h,_p(o),_p(d),n,ctypes.c_float(tm),_p(t),_p(i)); return t,i
    def light(s,p,n,rays=96,near=.35):
        p=np.ascontiguousarray(p,'f4'); n=np.ascontiguousarray(n,'f4'); o=np.zeros((len(p),3),'f4'); L.light(s.h,_p(p),_p(n),len(p),rays,ctypes.c_float(near),_p(o)); return o
