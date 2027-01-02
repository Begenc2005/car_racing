// sky visibility + bent normal (16 directions) and soft sun shadows of the relief
#include <cstdio>
#include <cmath>
#include <vector>
#include <algorithm>
#include <cstring>
#include <cstdlib>
using namespace std; typedef float F; typedef vector<F> V; const int N=4096;
int main(int ac,char**av){ V h(N*(size_t)N);FILE*f=fopen("out/land.bin","rb");if(fread(h.data(),4,h.size(),f)){}fclose(f); V can(N*(size_t)N,0.f); f=fopen("out/canopy.bin","rb"); if(f){if(fread(can.data(),4,can.size(),f)){}fclose(f);}
  // far relief around the core so that distant ranges also cast shade
  const int B=4096; V b(B*(size_t)B); f=fopen("out/h4096.bin","rb"); if(fread(b.data(),4,b.size(),f)){} fclose(f);
  auto far=[&](F x,F z)->F{F u=(x+16384)/8-.5f,v=(z+16384)/8-.5f;if(u<0||v<0||u>=B-1||v>=B-1)return -50;int X=u,Y=v;F fx=u-X,fy=v-Y;size_t i=Y*(size_t)B+X;return (b[i]*(1-fx)+b[i+1]*fx)*(1-fy)+(b[i+B]*(1-fx)+b[i+B+1]*fx)*fy;};
  auto H=[&](F x,F z)->F{F u=(x+4096)/2-.5f,v=(z+4096)/2-.5f;if(u<0||v<0||u>=N-1||v>=N-1)return far(x,z);int X=u,Y=v;F fx=u-X,fy=v-Y;size_t i=Y*(size_t)N+X;return (h[i]*(1-fx)+h[i+1]*fx)*(1-fy)+(h[i+N]*(1-fx)+h[i+N+1]*fx)*fy;};
  if(!strcmp(av[1],"vis")){ const int M=2048; vector<unsigned char> o(M*M*4); const int D=20;
    #pragma omp parallel for schedule(dynamic,16)
    for(int y=0;y<M;y++)for(int x=0;x<M;x++){F X=(x+.5f)*4-4096,Z=(y+.5f)*4-4096;F h0=max(H(X,Z),0.f)+1.3f; F sv=0,bx=0,by=0,bz=0;
      for(int d=0;d<D;d++){F a=(d+.5f*((x^y)&1))*6.2831853f/D,c=cosf(a),s=sinf(a),m=0;for(F t=6;t<3800;t*=1.32f){F g=(H(X+c*t,Z+s*t)-h0)/t;if(g>m)m=g;} // tan of the horizon
        F sh=m/sqrtf(1+m*m); F v=1-sh*sh; sv+=v; F ch=(1-sh)*.5f+.5f; F el=sqrtf(1-ch*ch); bx+=c*el*(1-sh);bz+=s*el*(1-sh);by+=ch*(1-sh);}
      F l=sqrtf(bx*bx+by*by+bz*bz)+1e-6f; unsigned char*q=&o[(y*(size_t)M+x)*4]; q[0]=255*(bx/l*.5f+.5f);q[1]=255*(bz/l*.5f+.5f);q[2]=255*min(1.f,sv/D);q[3]=255*min(1.f,can[(y*2)*(size_t)N+x*2]);}
    f=fopen("out/vis.bin","wb");fwrite(o.data(),1,o.size(),f);fclose(f);}
  else { F az=atof(av[2])*M_PI/180,el=atof(av[3])*M_PI/180; F sx=sinf(az),sz=-cosf(az),te=tanf(el); vector<unsigned char> o(N*(size_t)N); const F W=atof(av[4]); // width of the penumbra in radians
    #pragma omp parallel for schedule(dynamic,16)
    for(int y=0;y<N;y++)for(int x=0;x<N;x++){F X=(x+.5f)*2-4096,Z=(y+.5f)*2-4096;F h0=max(h[y*(size_t)N+x],0.f)+.25f;F vis=1; for(F t=3;t<9000;){F g=H(X+sx*t,Z+sz*t)-(h0+te*t); F w=W*t+.5f; vis=min(vis,.5f-g/w); if(vis<=0||h0+te*t>2700)break; t+=max(2.2f,min(t*.045f,-g*.55f));} o[y*(size_t)N+x]=255*max(0.f,min(1.f,vis));}
    char nm[64];sprintf(nm,"out/sun_%s.bin",av[1]);f=fopen(nm,"wb");fwrite(o.data(),1,o.size(),f);fclose(f);}
}
