// small bounding volume tree: nearest hit and blocked/free, used from python
#include <vector>
#include <cmath>
#include <algorithm>
#include <thread>
#include <atomic>
#include <cstdint>
using namespace std; typedef float f;
struct N{f lo[3],hi[3];int a,n;}; struct T{vector<f>c;vector<f>v;vector<int>t,o;vector<N>n;vector<f>e;};
static void bb(T&s,int a,int b,N&q){for(int k=0;k<3;k++){q.lo[k]=1e9;q.hi[k]=-1e9;}for(int i=a;i<b;i++)for(int j=0;j<3;j++)for(int k=0;k<3;k++){f x=s.v[s.t[s.o[i]*3+j]*3+k];q.lo[k]=min(q.lo[k],x);q.hi[k]=max(q.hi[k],x);}}
static int mk(T&s,int a,int b){int id=s.n.size();s.n.push_back({});N q;bb(s,a,b,q);q.a=a;q.n=b-a;if(b-a>4){int k=0;f w=0;for(int i=0;i<3;i++)if(q.hi[i]-q.lo[i]>w){w=q.hi[i]-q.lo[i];k=i;}int m=(a+b)/2;nth_element(s.o.begin()+a,s.o.begin()+m,s.o.begin()+b,[&](int x,int y){f p=s.c[x*3+k],q_=s.c[y*3+k];return p<q_||(p==q_&&x<y);});q.n=0;mk(s,a,m);q.a=mk(s,m,b);}s.n[id]=q;return id;}
static f hit(const T&s,const f*o,const f*d,f tm,int&ti,bool any){f iv[3];for(int k=0;k<3;k++)iv[k]=1.f/(fabsf(d[k])<1e-9f?(d[k]<0?-1e-9f:1e-9f):d[k]);int st[64],sp=0;st[sp++]=0;ti=-1;while(sp){int i=st[--sp];const N&q=s.n[i];f a=0,b=tm;for(int k=0;k<3;k++){f x=(q.lo[k]-o[k])*iv[k],y=(q.hi[k]-o[k])*iv[k];if(x>y)swap(x,y);a=max(a,x);b=min(b,y);}if(a>b)continue;if(q.n){for(int j=q.a;j<q.a+q.n;j++){int t=s.o[j];const f*A=&s.v[s.t[t*3]*3],*B=&s.v[s.t[t*3+1]*3],*C=&s.v[s.t[t*3+2]*3];f e1[3],e2[3],p[3],r[3],u[3];for(int k=0;k<3;k++){e1[k]=B[k]-A[k];e2[k]=C[k]-A[k];r[k]=o[k]-A[k];}
  p[0]=d[1]*e2[2]-d[2]*e2[1];p[1]=d[2]*e2[0]-d[0]*e2[2];p[2]=d[0]*e2[1]-d[1]*e2[0];f dt=e1[0]*p[0]+e1[1]*p[1]+e1[2]*p[2];if(fabsf(dt)<1e-14f)continue;dt=1/dt;f uu=(r[0]*p[0]+r[1]*p[1]+r[2]*p[2])*dt;if(uu<-1e-5f||uu>1.00001f)continue;u[0]=r[1]*e1[2]-r[2]*e1[1];u[1]=r[2]*e1[0]-r[0]*e1[2];u[2]=r[0]*e1[1]-r[1]*e1[0];f vv=(d[0]*u[0]+d[1]*u[1]+d[2]*u[2])*dt;if(vv<-1e-5f||uu+vv>1.00001f)continue;f t0=(e2[0]*u[0]+e2[1]*u[1]+e2[2]*u[2])*dt;if(t0>1e-5f&&t0<tm){tm=t0;ti=t;if(any)return tm;}}}
  else{st[sp++]=i+1;st[sp++]=q.a;}}return tm;}
extern "C"{
T*build(const f*v,int nv,const int*t,int nt){T*s=new T;s->v.assign(v,v+nv*3);s->t.assign(t,t+nt*3);s->o.resize(nt);s->c.resize(nt*3);for(int i=0;i<nt;i++){s->o[i]=i;for(int k=0;k<3;k++)s->c[i*3+k]=s->v[t[i*3]*3+k]+s->v[t[i*3+1]*3+k]+s->v[t[i*3+2]*3+k];}mk(*s,0,nt);return s;}
void drop(T*s){delete s;}
void cast(T*s,const f*o,const f*d,int n,f tm,f*t,int*ti){auto w=[&](int k){for(int i=k;i<n;i+=2){int q;t[i]=hit(*s,o+i*3,d+i*3,tm,q,false);ti[i]=q;}};thread a(w,0),b(w,1);a.join();b.join();}
// light inside a closed body with windows: how much of the upper and of the lower half of the world a point sees, and how open it is close by
void light(T*s,const f*p,const f*nr,int n,int rays,f near_,f*out){vector<f> dr;for(int i=0;i<rays;i++){f u=(i+.5f)/rays,a=i*2.3999632f,r=sqrtf(u);dr.push_back(r*cosf(a));dr.push_back(r*sinf(a));dr.push_back(sqrtf(1-u));}atomic<int> at(0);auto w=[&]{for(;;){int b=at.fetch_add(256);if(b>=n)return;for(int i=b;i<min(n,b+256);i++){const f*N_=nr+i*3;f t[3]={fabsf(N_[0])>.8f?0.f:1.f,fabsf(N_[0])>.8f?1.f:0.f,0},x[3],y[3];f k=t[0]*N_[0]+t[1]*N_[1];for(int q=0;q<3;q++)x[q]=t[q]-N_[q]*k;f l=1/sqrtf(x[0]*x[0]+x[1]*x[1]+x[2]*x[2]);for(int q=0;q<3;q++)x[q]*=l;y[0]=N_[1]*x[2]-N_[2]*x[1];y[1]=N_[2]*x[0]-N_[0]*x[2];y[2]=N_[0]*x[1]-N_[1]*x[0];f up=0,dn=0,ao=0;f rot=(i*0.7548777f);rot=(rot-floorf(rot))*6.2831853f;f cr=cosf(rot),sr=sinf(rot);f o[3]={p[i*3]+N_[0]*.0025f,p[i*3+1]+N_[1]*.0025f,p[i*3+2]+N_[2]*.0025f};for(int r=0;r<rays;r++){f a=dr[r*3]*cr-dr[r*3+1]*sr,b2=dr[r*3]*sr+dr[r*3+1]*cr,c=dr[r*3+2];f d[3];for(int q=0;q<3;q++)d[q]=x[q]*a+y[q]*b2+N_[q]*c;int ti;f h=hit(*s,o,d,6.f,ti,false);if(ti<0){ao+=1;if(d[1]>0)up+=1;else dn+=1;}else ao+=min(1.f,h/near_);}out[i*3]=up/rays;out[i*3+1]=dn/rays;out[i*3+2]=ao/rays;}}};thread a(w),b(w);a.join();b.join();}
}
#include "/home/claude/canyon/skin/meshopt/src/meshoptimizer.h"
extern "C" int thin(unsigned*d,const unsigned*t,int ni,const f*p,int nv,const f*a,int na,const f*w,f err){return (int)meshopt_simplifyWithAttributes(d,t,ni,p,nv,12,a,na*4,w,na,nullptr,0,err,meshopt_SimplifyErrorAbsolute);}
