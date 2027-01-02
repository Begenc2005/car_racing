// Sandstone for the walls beside the roads. The measured ground says where a wall stands; beds, joints and blocks of real size are carved into it as solid rock
// (a density field, so ledges may hang over), then every point learns how much sky and sun reach it.   ./skin out.bin c0 c1
#include <cstdio>
#include <cstdlib>
#include <cmath>
#include <vector>
#include <cstdint>
#include <algorithm>
#include <cstring>
#include <thread>
#include <mutex>
#include <atomic>
#include "meshopt/src/meshoptimizer.h"
using namespace std; typedef float f; const int N=4096; static vector<f> H,RD; const f V=.34f; const int C=64;
static vector<f> rd(const char*p){vector<f>a((size_t)N*N);FILE*q=fopen(p,"rb");if(!q||fread(a.data(),4,a.size(),q)!=a.size()){fprintf(stderr,"%s\n",p);exit(1);}fclose(q);return a;}
static inline uint32_t hs(int x,int y=0,int z=0){uint32_t h=x*374761393u+y*668265263u+z*2147483647u*0+z*1274126177u;h=(h^(h>>13))*1274126177u;return h^(h>>16);} static inline f r1(int x,int y=0,int z=0){return (hs(x,y,z)&0xffffff)/16777216.f;}
static inline f sm(f a,f b,f x){f t=min(1.f,max(0.f,(x-a)/(b-a)));return t*t*(3-2*t);}
static inline f vn(f x,f y,f z){int i=floorf(x),j=floorf(y),k=floorf(z);x-=i;y-=j;z-=k;x=x*x*(3-2*x);y=y*y*(3-2*y);z=z*z*(3-2*z);auto L=[](f a,f b,f t){return a+(b-a)*t;};return L(L(L(r1(i,j,k),r1(i+1,j,k),x),L(r1(i,j+1,k),r1(i+1,j+1,k),x),y),L(L(r1(i,j,k+1),r1(i+1,j,k+1),x),L(r1(i,j+1,k+1),r1(i+1,j+1,k+1),x),y),z);}
static inline f bil(const vector<f>&a,f x,f z){x=(x+4096)/2-.5f;z=(z+4096)/2-.5f;x=min(max(x,0.f),N-1.001f);z=min(max(z,0.f),N-1.001f);int i=x,j=z;f u=x-i,v=z-j;const f*p=&a[(size_t)j*N+i];return (p[0]*(1-u)+p[1]*u)*(1-v)+(p[N]*(1-u)+p[N+1]*u)*v;}
static inline f cr(f a,f b,f c,f d,f t){return b+.5f*t*(c-a+t*(2*a-5*b+4*c-d+t*(3*(b-c)+d-a)));}
static inline f bic(const vector<f>&a,f x,f z){x=(x+4096)/2-.5f;z=(z+4096)/2-.5f;x=min(max(x,1.f),N-3.001f);z=min(max(z,1.f),N-3.001f);int i=x,j=z;f u=x-i,v=z-j,q[4];for(int k=0;k<4;k++){const f*p=&a[(size_t)(j+k-1)*N+i-1];q[k]=cr(p[0],p[1],p[2],p[3],u);}return cr(q[0],q[1],q[2],q[3],v);}
// ---- beds from the river to the rim: thick massive dunes, thin floods and seas
struct Bed{f lo,hi,hard;int mass;}; static vector<Bed> B; static vector<int> BI;
static f massive(f y){return max(sm(408,436,y)*(1-sm(566,592,y)),sm(118,126,y)*(1-sm(146,156,y)));}
static void beds(){f y=-40;int i=0;while(y<1000){f m=massive(y+3);f t=m>.5f?6.f+12.f*r1(i,7):(.85f+3.3f*powf(r1(i,1),1.6f));f hd=r1(i,2);if(m<=.5f&&i%2)hd=hd*.45f;else if(m<=.5f)hd=.45f+.55f*hd;B.push_back({y,y+t,hd,m>.5f});y+=t;i++;}BI.assign(5300,0);int k=0;for(int q=0;q<5300;q++){f z=-40+q*.2f;while(k+1<(int)B.size()&&B[k].hi<=z)k++;BI[q]=k;}}
struct S{f h,g,w,rd,dx,dz;};
// how far the rock stands out at a place, in metres
static f bulge(f x,f y,f z,f lim){
  f wr=(vn(x*.017f,0,z*.017f)-.5f)*3.0f+(vn(x*.07f,3,z*.07f)-.5f)*.7f; f s=y+wr+x*.006f-z*.004f; int qi=(int)((s+40)*5);qi=min(max(qi,0),5299);int b=BI[qi];while(b+1<(int)B.size()&&B[b].hi<=s)b++;const Bed&Q=B[b]; f T=Q.hi-Q.lo,t=s-Q.lo; f up=T-t; 
  f e=min(t*.8f,up*1.9f); f rn=1-expf(-e/(Q.mass?.55f:.20f)); f A=Q.mass?.55f:1.75f; f d=A*(.12f+.88f*Q.hard)*(.25f+.75f*rn);
  // two sets of joints cut every bed into blocks; they do not line up from bed to bed
  const f ca=.9397f,sa=.3420f; f u=x*ca+z*sa,v=-x*sa+z*ca; f L=Q.mass?4.0f+5*r1(b,11):1.9f+T*.9f+2.6f*r1(b,12); u+=(vn(x*.35f,y*.2f,z*.35f)-.5f)*.9f; v+=(vn(x*.35f+40,y*.2f,z*.35f)-.5f)*.9f;
  auto jn=[&](f c,int q,int&id){f k=c/L+q*.5f+r1(b,q,5)*3;int i=floorf(k);f best=9;id=i;for(int o=-1;o<2;o++){f e=(i+o)+.5f+.62f*(r1(i+o,b,q)-.5f);if(k>e)id=i+o+1;best=min(best,fabsf(k-e));}return best*L;}; int iu,iv;f du=jn(u,1,iu),dv=jn(v,2,iv);
  f bo=r1(iu*31+iv,b,9); d+=(bo-.5f)*(Q.mass?1.15f:.75f); f ck=max(expf(-du*du/(Q.mass?.050f:.016f)),expf(-dv*dv/(Q.mass?.050f:.016f))); d-=ck*(Q.mass?1.0f:.45f)*(.35f+.65f*r1(iu,iv,b)); f bev=min(du,dv); d-=.16f*expf(-bev/.22f);
  // sheets that split off leave sharp-edged scars
  {f a=vn(u*.21f+b*3.7f,y*.16f,v*.21f)+.35f*vn(u*.62f,y*.5f,v*.62f+b);f k=sm(.62f,.655f,a)+sm(.80f,.83f,a)*.8f;d-=k*(Q.mass?.60f:.28f);}
  // a block is missing here and there
  if(!Q.mass&&r1(iu,iv*7+b,3)>.86f)d-=.55f*rn;
  d+=(vn(x*.55f,y*.55f,z*.55f)-.5f)*.50f+(vn(x*1.35f,y*1.5f,z*1.35f)-.5f)*.24f+(vn(x*.16f,y*.10f,z*.16f)-.5f)*1.1f; return min(max(d+.62f,.16f),lim);}
struct Vx{f p[3];int8_t n[4];uint8_t c[4];}; struct Out{vector<Vx>v;vector<uint32_t>i[3];};
static f SUN[4][3]; static f E0=.052f;
static void col(f x,f z,S&s){s.h=bic(H,x,z);f e=1.6f;f gx=(bic(H,x+e,z)-bic(H,x-e,z))/(2*e),gz=(bic(H,x,z+e)-bic(H,x,z-e))/(2*e);e=3.2f;f wx=(bil(H,x+e,z)-bil(H,x-e,z))/(2*e),wz=(bil(H,x,z+e)-bil(H,x,z-e))/(2*e);f st=hypotf(wx,wz)*.5f+hypotf(gx,gz)*.5f;s.g=sqrtf(1+gx*gx+gz*gz);s.h=max(s.h,bil(H,x,z))+.04f*s.g;s.rd=bil(RD,x,z);s.w=sm(.50f,.98f,st+(vn(x*.12f,1,z*.12f)-.5f)*.35f+(vn(x*.4f,5,z*.4f)-.5f)*.20f)*(1-sm(34,49,s.rd))*sm(.6f,2.0f,s.rd)*sm(1.5f,4.f,s.h);s.dx=-gx;s.dz=-gz;}
static void chunk(int ci,Out&OU){
  int cx=ci%128,cz=ci/128; f ox=-4096+cx*C,oz=-4096+cz*C; const int M=ceilf(C/V)+1; const int P=10; const int W=M+2*P; f v=(f)C/(M-1); 
  // columns: ground, slope, weight
  vector<S> co((size_t)W*W); f lo=1e9,hi=-1e9;bool any=false;
  for(int k=0;k<W;k++)for(int i=0;i<W;i++){f x=ox+(i-P)*v,z=oz+(k-P)*v;S&s=co[(size_t)k*W+i];col(x,z,s);
    if(s.w>.02f&&i>=P-1&&i<=M+P&&k>=P-1&&k<=M+P){any=true;lo=min(lo,s.h);hi=max(hi,s.h);}}
  if(!any)return; lo-=5;hi+=5;int Ny=(hi-lo)/v+2; if(Ny>1400)Ny=1400; vector<f> D((size_t)W*W*Ny,-9.f);
  #define ID(i,j,k) ((size_t)(k)*W*Ny+(size_t)(i)*Ny+(j))
  for(int k=0;k<W;k++)for(int i=0;i<W;i++){const S&s=co[(size_t)k*W+i];f x=ox+(i-P)*v,z=oz+(k-P)*v;f hh=1e-3f;f mn=s.h,mx=s.h;
    for(int j=0;j<Ny;j++){f y=lo+j*v;f d=(s.h-y)/s.g; if(d>2.6f){D[ID(i,j,k)]=9;continue;} if(d<-2.6f){D[ID(i,j,k)]=-9;continue;} f q=-.35f; if(s.w>.004f){f lim=min(2.9f,max(.10f,(s.rd-.9f)*.55f));q=s.w*bulge(x,y,z,lim)-(1-s.w)*.35f;} D[ID(i,j,k)]=d+q;}}
  // surface nets
  vector<int> ix((size_t)W*W*Ny,-1); vector<Vx> vs; auto den=[&](int i,int j,int k){return D[ID(i,j,k)];};
  auto vert=[&](int i,int j,int k)->int{size_t id=ID(i,j,k);if(ix[id]>=0)return ix[id];f a[8];int m=0;for(int c=0;c<8;c++){a[c]=den(i+(c&1),j+((c>>1)&1),k+(c>>2));if(a[c]>0)m|=1<<c;}f p[3]={0,0,0};int n=0;static const int E[12][2]={{0,1},{2,3},{4,5},{6,7},{0,2},{1,3},{4,6},{5,7},{0,4},{1,5},{2,6},{3,7}};for(auto&e:E)if(((m>>e[0])^(m>>e[1]))&1){f t=a[e[0]]/(a[e[0]]-a[e[1]]);for(int q=0;q<3;q++){f u=(e[0]>>q)&1,w=(e[1]>>q)&1;p[q]+=u+(w-u)*t;}n++;}if(!n)return ix[id]=-1;
    Vx o;for(int q=0;q<3;q++)p[q]/=n;f g[3]={0,0,0};for(int c=0;c<8;c++)for(int q=0;q<3;q++)g[q]+=((c>>q)&1?1:-1)*max(-3.f,min(3.f,a[c]));f l=sqrtf(g[0]*g[0]+g[1]*g[1]+g[2]*g[2])+1e-6f;o.p[0]=ox+(i-P+p[0])*v;o.p[1]=lo+(j+p[1])*v;o.p[2]=oz+(k-P+p[2])*v;for(int q=0;q<3;q++)o.n[q]=(int8_t)lrintf(-g[q]/l*127);o.n[3]=0;memset(o.c,255,4);vs.push_back(o);return ix[id]=vs.size()-1;};
  vector<uint32_t> tr; auto wt=[&](int i,int k){return co[(size_t)k*W+i].w;};
  auto quad=[&](int a,int b,int c,int d,bool fl){if(a<0||b<0||c<0||d<0)return;if(fl)swap(b,d);uint32_t q[6]={(uint32_t)a,(uint32_t)b,(uint32_t)c,(uint32_t)a,(uint32_t)c,(uint32_t)d};tr.insert(tr.end(),q,q+6);};
  for(int k=P;k<P+M-1;k++)for(int i=P;i<P+M-1;i++){if(wt(i,k)<.01f&&wt(i+1,k)<.01f&&wt(i,k+1)<.01f&&wt(i-1,k)<.01f&&wt(i,k-1)<.01f)continue;for(int j=1;j<Ny-2;j++){f a=den(i,j,k);if(a>=8&&den(i,j+1,k)>=8&&den(i+1,j,k)>=8&&den(i,j,k+1)>=8)continue;if(a<=-8&&den(i,j+1,k)<=-8&&den(i+1,j,k)<=-8&&den(i,j,k+1)<=-8)continue;
      f b=den(i+1,j,k);if((a>0)!=(b>0))quad(vert(i,j,k),vert(i,j-1,k),vert(i,j-1,k-1),vert(i,j,k-1),a>0);
      b=den(i,j+1,k);if((a>0)!=(b>0))quad(vert(i,j,k),vert(i,j,k-1),vert(i-1,j,k-1),vert(i-1,j,k),a>0);
      b=den(i,j,k+1);if((a>0)!=(b>0))quad(vert(i,j,k),vert(i-1,j,k),vert(i-1,j-1,k),vert(i,j-1,k),a>0);}}
  if(tr.empty())return; for(size_t t=0;t<tr.size();t+=3){const Vx&a=vs[tr[t]],&b=vs[tr[t+1]],&c=vs[tr[t+2]];} 
  // light: solid or not, straight from the field; further out the measured ground
  auto solid=[&](f x,f y,f z){f i=(x-ox)/v+P,k=(z-oz)/v+P,j=(y-lo)/v;int a=lrintf(i),b=lrintf(j),c=lrintf(k);if(a>=0&&a<W&&c>=0&&c<W&&b>=0&&b<Ny)return D[ID(a,b,c)]>0;return bil(H,x,z)>y;};
  static f DR[40][3];static once_flag of;call_once(of,[]{for(int i=0;i<40;i++){f y=(i+.5f)/40,a=i*2.399963f,r=sqrtf(1-y*y);DR[i][0]=r*cosf(a);DR[i][1]=y;DR[i][2]=r*sinf(a);}});
  for(auto&o:vs){f nx=o.n[0]/127.f,ny=o.n[1]/127.f,nz=o.n[2]/127.f;f px=o.p[0]+nx*v*.9f,py=o.p[1]+ny*v*.9f,pz=o.p[2]+nz*v*.9f;f sw=0,sh=0;int i0=(int)(fabsf(o.p[0]*7.3f+o.p[1]*3.1f+o.p[2]*5.7f))%7;
    for(int q=0;q<40;q++){f dx=DR[q][0],dy=DR[q][1]*2-1,dz=DR[q][2];f l=sqrtf(dx*dx+dy*dy+dz*dz);dx/=l;dy/=l;dz/=l;f c=dx*nx+dy*ny+dz*nz;if(c<=.05f)continue;sw+=c;f t=v*(1.0f+.1f*i0);bool hit=false;while(t<7.f){if(solid(px+dx*t,py+dy*t,pz+dz*t)){hit=true;break;}t*=1.38f;}if(!hit)sh+=c;else sh+=c*min(1.f,t/7.f)*.55f;} f ao=sw>0?sh/sw:1;o.n[3]=(int8_t)lrintf(ao*127);
    for(int s=0;s<4;s++){f*d=SUN[s];f c=d[0]*nx+d[1]*ny+d[2]*nz;f vis=1;if(c<-.15f)vis=0;else{f mn=1;for(f t=v*.8f;t<1100.f&&py+d[1]*t<880;t+=max(v*.8f,t*.15f)){f x=px+d[0]*t,y=py+d[1]*t,z=pz+d[2]*t;if(solid(x,y,z)){mn=0;break;}}vis=mn;}o.c[s]=(uint8_t)lrintf(vis*255);}}
  size_t nv=vs.size(); vector<f> at(nv*5); vector<uint8_t> lk(nv),l2(nv); for(size_t i=0;i<nv;i++){const Vx&o=vs[i];for(int q=0;q<3;q++)at[i*5+q]=o.n[q]/127.f;at[i*5+3]=o.n[3]/127.f;at[i*5+4]=o.c[0]/255.f; f x=o.p[0]-ox,z=o.p[2]-oz;bool e=x<v*1.01f||z<v*1.01f||x>C-v*1.01f||z>C-v*1.01f;lk[i]=e;l2[i]=e||bil(RD,o.p[0],o.p[2])<15;}
  f wg[5]={.10f,.10f,.10f,.07f,.05f}; auto simp=[&](vector<uint32_t>&in,f err,const vector<uint8_t>&L,vector<f>&A,vector<Vx>&P,size_t lo){vector<uint32_t> o(in.size());f e;size_t n=meshopt_simplifyWithAttributes(o.data(),in.data(),in.size(),P[0].p,P.size(),sizeof(Vx),A.data(),20,wg,5,L.data(),lo,err,meshopt_SimplifyErrorAbsolute|meshopt_SimplifyPrune,&e);o.resize(n);return o;};
  tr=simp(tr,.16f,l2,at,vs,0); tr=simp(tr,E0,lk,at,vs,0); if(tr.size()<60)return; vector<uint32_t> rm(nv); size_t m=meshopt_optimizeVertexFetchRemap(rm.data(),tr.data(),tr.size(),nv); vector<Vx> w(m); vector<f> a2(m*5); vector<uint8_t> k2(m); for(size_t i=0;i<nv;i++)if(rm[i]!=~0u){w[rm[i]]=vs[i];memcpy(&a2[rm[i]*5],&at[i*5],20);k2[rm[i]]=lk[i];} for(auto&t:tr)t=rm[t];
  OU.i[1]=simp(tr,.22f,k2,a2,w,0);OU.i[2]=simp(OU.i[1],.75f,k2,a2,w,0);OU.i[0].swap(tr);for(auto&q:OU.i){if(q.size()<3)continue;vector<uint32_t> z(q.size());meshopt_optimizeVertexCache(z.data(),q.data(),q.size(),m);q.swap(z);}OU.v.swap(w);}
int main(int c,char**a){H=rd("/home/claude/canyon/out/land.bin");RD=rd("/home/claude/canyon/out/rd.bin");beds();f az[4]={214.3f,218.5f,217.4f,130.f},el[4]={48,11,9,42};for(int i=0;i<4;i++){f p=az[i]*M_PI/180,e=el[i]*M_PI/180;SUN[i][0]=sinf(p)*cosf(e);SUN[i][1]=sinf(e);SUN[i][2]=-cosf(p)*cosf(e);}
  if(!strcmp(a[1],"carve")){vector<uint8_t> K((size_t)N*N);auto w=[&](int t){for(int j=t;j<N;j+=2)for(int i=0;i<N;i++){size_t q=(size_t)j*N+i;if(RD[q]>57||RD[q]<.5f)continue;S s;col(-4096+i*2+1,-4096+j*2+1,s);K[q]=(uint8_t)lrintf(min(9.9f,1.5f*s.g)*sm(.42f,.72f,s.w)*25.5f);}};thread A(w,0),B2(w,1);A.join();B2.join();FILE*o=fopen(a[2],"wb");fwrite(K.data(),1,K.size(),o);fclose(o);return 0;}
  FILE*o=fopen(a[1],"wb");vector<int> ids;if(c>2)for(int i=2;i<c;i++)ids.push_back(atoi(a[i]));else for(int i=0;i<128*128;i++)ids.push_back(i);atomic<size_t> nx(0);mutex mu;size_t tv=0,tt[3]={0,0,0};int nc=0;
  auto w=[&]{for(;;){size_t i=nx++;if(i>=ids.size())return;Out O_;chunk(ids[i],O_);if(O_.v.empty())continue;lock_guard<mutex> g(mu);int h[5]={ids[i],(int)O_.v.size(),(int)O_.i[0].size(),(int)O_.i[1].size(),(int)O_.i[2].size()};fwrite(h,4,5,o);fwrite(O_.v.data(),sizeof(Vx),O_.v.size(),o);for(auto&q:O_.i)fwrite(q.data(),4,q.size(),o);tv+=O_.v.size();for(int q=0;q<3;q++)tt[q]+=O_.i[q].size()/3;nc++;if(nc%200==0){printf("%d %zu %zu %zu %zu\n",nc,tv,tt[0],tt[1],tt[2]);fflush(stdout);}}};
  vector<thread> t;for(int i=0;i<2;i++)t.emplace_back(w);for(auto&q:t)q.join();fclose(o);printf("chunks %d verts %zu tris %zu %zu %zu\n",nc,tv,tt[0],tt[1],tt[2]);}
