// shade of every tree and rock on the ground: 25 cm tiles along the roads, 2 m everywhere else
#include <cstdio>
#include <cmath>
#include <vector>
#include <algorithm>
#include <cstring>
#include <cstdlib>
#include <string>
using namespace std; typedef float F; const int N=4096; struct Sil{int W,NB,NR;F ext,bmin,res,top,rad;vector<unsigned char> d;}; struct P{F k,x,z,s,r,y;};
int main(int ac,char**av){ string t=av[1]; F az=atof(av[2])*M_PI/180,el=atof(av[3])*M_PI/180; vector<F> h(N*(size_t)N),rd(N*(size_t)N); FILE*f=fopen("out/land.bin","rb"); if(fread(h.data(),4,h.size(),f)){} fclose(f); f=fopen("out/rd.bin","rb"); if(fread(rd.data(),4,rd.size(),f)){} fclose(f);
  f=fopen(("out/sil_"+t+".bin").c_str(),"rb"); int nk; if(fread(&nk,4,1,f)){} vector<Sil> S(nk); for(auto&s:S){ if(fread(&s.W,4,3,f)&&fread(&s.ext,4,5,f)){} s.d.resize(s.NR*(size_t)s.NB*s.W*2); if(fread(s.d.data(),1,s.d.size(),f)){} } fclose(f);
  vector<P> T; f=fopen("out/place_f.bin","rb"); fseek(f,0,SEEK_END); T.resize(ftell(f)/24); fseek(f,0,SEEK_SET); if(fread(T.data(),24,T.size(),f)){} fclose(f);
  F sx=sinf(az),sz=-cosf(az),te=tanf(el),ce=cosf(el),se=sinf(el); auto H=[&](F x,F z){F u=(x+4096)/2-.5f,v=(z+4096)/2-.5f; u=min(max(u,0.f),N-1.01f);v=min(max(v,0.f),N-1.01f);int X=u,Y=v;F a=u-X,b=v-Y;size_t i=Y*(size_t)N+X;return (h[i]*(1-a)+h[i+1]*a)*(1-b)+(h[i+N]*(1-a)+h[i+N+1]*a)*b;};
  const int C=128; vector<vector<int>> cell(C*C); vector<F> by(T.size()); for(size_t i=0;i<T.size();i++){ if(T[i].k>=nk)continue; int X=min(max(int((T[i].x+4096)/64),0),C-1),Z=min(max(int((T[i].z+4096)/64),0),C-1); cell[Z*C+X].push_back(i); by[i]=(T[i].k>=26&&T[i].k<44)?T[i].y:H(T[i].x,T[i].z)-.12f; }
  auto bake=[&](F x0,F z0,F st,int n,int ch,vector<unsigned char>&o){ vector<F> hy(n*n),tr(n*n,1.f); F ylo=1e9,yhi=-1e9; for(int j=0;j<n;j++)for(int i=0;i<n;i++){F y=H(x0+(i+.5f)*st,z0+(j+.5f)*st);hy[j*n+i]=y;ylo=min(ylo,y);yhi=max(yhi,y);} F w=n*st,cx=x0+w/2,cz=z0+w/2,hd=w*.7072f; F Lm=min(27.f/te*1.5f+12.f,230.f);
    F bx0=min(x0,x0+sx*Lm)-9,bx1=max(x0+w,x0+w+sx*Lm)+9,bz0=min(z0,z0+sz*Lm)-9,bz1=max(z0+w,z0+w+sz*Lm)+9; int c0=max(int((bx0+4096)/64),0),c1=min(int((bx1+4096)/64),C-1),d0=max(int((bz0+4096)/64),0),d1=min(int((bz1+4096)/64),C-1);
    for(int cj=d0;cj<=d1;cj++)for(int ci=c0;ci<=c1;ci++)for(int id:cell[cj*C+ci]){ const P&p=T[id]; const Sil&s=S[(int)p.k]; F sc=p.s; F dx=p.x-cx,dz=p.z-cz; F al=dx*sx+dz*sz, la=-dx*sz+dz*sx; F R=s.ext*sc; F Lt=(s.top*sc+max(by[id]-ylo,0.f))/te+R; if(fabsf(la)>hd+R||al<-hd-R||al>hd+min(Lt,Lm))continue;
      F iR=1.f/(s.res*sc); int rot=((int)p.r)*s.NR/256; const unsigned char*im=&s.d[rot*(size_t)s.NB*s.W*2]; int z0i=0,z1i=n; // rows
      for(int j=z0i;j<z1i;j++){ F gz=z0+(j+.5f)*st-p.z; // a = gx*r.x + gz*r.z , r=(-sz,0,sx)
        F ra=-sz,rc=sx; F lo=0,hi=n; if(fabsf(ra)>1e-3f){ F q0=(-R-gz*rc)/ra,q1=(R-gz*rc)/ra; if(q0>q1)swap(q0,q1); lo=max(0.f,(q0+p.x-x0)/st-.5f); hi=min((F)n,(q1+p.x-x0)/st+1.f);} for(int i=(int)lo;i<(int)hi;i++){ F gx=x0+(i+.5f)*st-p.x; F gy=hy[j*n+i]-by[id]; F along=gx*sx+gz*sz; if(along>R*.8f)continue; F a=gx*ra+gz*rc, b=gy*ce-along*se; F u=(a+R)*iR-.5f,v=(b-s.bmin*sc)*iR-.5f; if(u<0||v<0||u>=s.W-1||v>=s.NB-1)continue; int U=u,V=v;F fu=u-U,fv=v-V; const unsigned char*q=im+(V*(size_t)s.W+U)*2+ch; F m=(q[0]*(1-fu)+q[2]*fu)*(1-fv)+(q[s.W*2]*(1-fu)+q[s.W*2+2]*fu)*fv; if(m>0.5f) tr[j*n+i]*=1.f-m*(.95f/255.f); } } }
    o.resize(n*n); for(int i=0;i<n*n;i++)o[i]=255*tr[i]+.5f; };
  // coarse
  { vector<unsigned char> o(N*(size_t)N); 
    #pragma omp parallel for schedule(dynamic,4)
    for(int b=0;b<32*32;b++){ vector<unsigned char> q; int X=b%32,Z=b/32; bake(-4096+X*256.f,-4096+Z*256.f,2,128,1,q); for(int j=0;j<128;j++)memcpy(&o[(Z*128+j)*(size_t)N+X*128],&q[j*128],128);} f=fopen(("out/shade_"+t+".bin").c_str(),"wb");fwrite(o.data(),1,o.size(),f);fclose(f); }
  if(ac>4)return 0;
  const int G=265; const F TW=31; vector<int> L; for(int z=0;z<G;z++)for(int x=0;x<G;x++){ F m=1e9; for(int j=0;j<=16;j++)for(int i=0;i<=16;i++){ int X=min(int((x*TW+i*TW/16)/2),N-1),Z=min(int((z*TW+j*TW/16)/2),N-1); m=min(m,rd[Z*(size_t)N+X]); } if(m<atof(getenv("RD")?getenv("RD"):"26"))L.push_back(z*G+x);} 
  vector<vector<unsigned char>> O(L.size()); 
  #pragma omp parallel for schedule(dynamic,8)
  for(size_t i=0;i<L.size();i++) bake(-4096+(L[i]%G)*TW-.5f,-4096+(L[i]/G)*TW-.5f,.25f,128,0,O[i]);
  vector<unsigned short> ix(G*G,0xFFFF); int n=0; vector<int> keep; for(size_t i=0;i<L.size();i++){ int lo=255; for(auto v:O[i])lo=min(lo,(int)v); if(lo>=246)ix[L[i]]=0xFFFE; else {ix[L[i]]=n++; keep.push_back(i);} } int rows=(n+63)/64; printf("%s tiles %zu kept %d rows %d\n",t.c_str(),L.size(),n,rows);
  vector<unsigned char> A(8192*(size_t)rows*128,255); for(int k=0;k<n;k++){ int X=k%64,Y=k/64; for(int j=0;j<128;j++)memcpy(&A[(Y*128+j)*(size_t)8192+X*128],&O[keep[k]][j*128],128);} f=fopen(("out/tiles_"+t+".bin").c_str(),"wb");fwrite(&rows,4,1,f);fwrite(ix.data(),2,ix.size(),f);fwrite(A.data(),1,A.size(),f);fclose(f); }
