// Landscape evolution: tectonic uplift against stream power incision (implicit Braun-Willett solver), hill slope creep and talus, refined over several resolutions.
#include <cstdio>
#include <cstdlib>
#include <cmath>
#include <vector>
#include <queue>
#include <algorithm>
#include <cstring>
#include <string>
using namespace std; typedef float F; typedef vector<F> V;
static inline unsigned hs(int x,int y,int s){unsigned h=x*374761393u+y*668265263u+s*2147483647u*3u;h=(h^(h>>13))*1274126177u;return h^(h>>16);}
static inline F h01(int x,int y,int s){return hs(x,y,s)/4294967296.f;}
static F gn(F x,F y,int s){int X=floorf(x),Y=floorf(y);F fx=x-X,fy=y-Y;auto g=[&](int i,int j){F a=h01(X+i,Y+j,s)*6.2831853f;return cosf(a)*(fx-i)+sinf(a)*(fy-j);};F u=fx*fx*fx*(fx*(fx*6-15)+10),v=fy*fy*fy*(fy*(fy*6-15)+10);F a=g(0,0),b=g(1,0),c=g(0,1),d=g(1,1);return (a+(b-a)*u+(c-a)*v+(a-b-c+d)*u*v)*1.5f;}
static F fbm(F x,F y,int o,int s,F g=.5f){F a=1,r=0,t=0;for(int i=0;i<o;i++){r+=a*gn(x,y,s+i);t+=a;a*=g;x=x*2.03f+17.3f;y=y*2.03f-9.1f;}return r/t;}
static inline F ss(F a,F b,F x){F t=min(1.f,max(0.f,(x-a)/(b-a)));return t*t*(3-2*t);}
// km from the middle of the playable square, z points south
static F coast(F x,F z){ // >0 land
  F wob=fbm(x*.35f,z*.35f,5,11)*1.5f; F c=2.75f+0.42f*sinf(x*.9f+.6f)-0.05f*x; F bay=1.35f*expf(-(x-1.25f)*(x-1.25f)/.55f); F cape=0.75f*expf(-(x+2.7f)*(x+2.7f)/.22f); return (c+cape-bay-z)+wob*.42f; }
static F upl(F x,F z){ F c=coast(x,z); if(c<0) return 0; F n=fbm(x*.22f+4,z*.22f,5,31);
  F north=ss(-0.2f,-3.6f,z+.9f*n+.25f*x*.3f); F east=ss(1.1f,3.6f,x+1.2f*fbm(x*.3f,z*.3f,4,77)-.15f*z);
  F far=ss(3.8f,9.f,sqrtf(x*x+z*z*.9f)); F m=max(north,east*.85f); F hills=.10f+.09f*(1+fbm(x*.55f,z*.55f,4,55)*2.f);
  // the lake basin: old glacier bed
  F bx=(x+.95f)/1.55f,bz=(z+.15f)/.95f; F basin=1-expf(-(bx*bx+bz*bz)*1.6f)*.93f;
  F ridge=.34f*expf(-powf((z-1.75f+.25f*sinf(x*1.3f))/.42f,2))*ss(-1.6f,-.2f,x);   // coastal range
  F u=(hills+ridge)*ss(0,.5f,c)+m*(.62f+.75f*(n*.5f+.5f))+far*.75f*ss(0,3.f,c)*(.7f+.6f*(n+.5f)); return max(0.f,u*basin)*ss(0.f,.35f,c); }
int main(int ac,char**av){
  const F L=32.768f; int N=512; V h(N*N); vector<int> rec,ord; V A;
  auto xy=[&](int i,F&x,F&z){x=((i%N)+.5f)/N*L-L/2;z=((i/N)+.5f)/N*L-L/2;};
  for(int i=0;i<N*N;i++){F x,z;xy(i,x,z);F c=coast(x,z);h[i]=c<0?max(-140.f,c*70.f-1.f):5+20*fbm(x*1.7f,z*1.7f,6,5)+upl(x,z)*260;}
  int iters[4]={420,170,70,26}; F K=1.05e-5f*1.f; F dt0=1.f;
  for(int lv=0;lv<4;lv++){
    F dx=L*1000/N; V U(N*N),Kr(N*N); vector<char> sea(N*N);
    #pragma omp parallel for
    for(int i=0;i<N*N;i++){F x,z;xy(i,x,z);U[i]=upl(x,z);sea[i]=coast(x,z)<0; Kr[i]=powf(2.f,fbm(x*.8f+3,z*.8f,4,91)*1.5f)*(1.f+.26f*sinf((x*.35f+z*.8f+1.5f*fbm(x*.33f,z*.33f,4,8))*7.f));} // hard and soft rock, tilted strata
    rec.assign(N*N,0);ord.resize(N*N);A.assign(N*N,0); const int DX[8]={1,-1,0,0,1,1,-1,-1},DY[8]={0,0,1,-1,1,-1,1,-1}; const F DL[8]={1,1,1,1,1.41421356f,1.41421356f,1.41421356f,1.41421356f};
    V fl(N*N); V jx(N*N),jy(N*N); for(int i=0;i<N*N;i++){jx[i]=(h01(i%N,i/N,201)-.5f)*.9f;jy[i]=(h01(i%N,i/N,202)-.5f)*.9f;} auto D=[&](int i,int j){F a=(i%N)+jx[i]-(j%N)-jx[j],b=(i/N)+jy[i]-(j/N)-jy[j];return max(.35f,sqrtf(a*a+b*b));};
    for(int it=0;it<iters[lv];it++){
      // priority flood: every cell drains somewhere, order from the sea upwards
      typedef pair<F,int> P; priority_queue<P,vector<P>,greater<P>> q; vector<char> seen(N*N,0); size_t no=0;
      for(int i=0;i<N*N;i++){int x=i%N,y=i/N;if(sea[i]||x==0||y==0||x==N-1||y==N-1){rec[i]=i;seen[i]=1;fl[i]=max(h[i],0.f);bool e=!sea[i];if(!e)for(int k=0;k<4;k++){int X=x+DX[k],Y=y+DY[k];if(X>=0&&Y>=0&&X<N&&Y<N&&!sea[Y*N+X]){e=true;break;}} if(e)q.push(P(fl[i],i));ord[no++]=i;}}
      while(!q.empty()){P p=q.top();q.pop();int i=p.second,x=i%N,y=i/N;if(rec[i]!=i)ord[no++]=i;
        for(int k=0;k<8;k++){int X=x+DX[k],Y=y+DY[k];if(X<0||Y<0||X>=N||Y>=N)continue;int j=Y*N+X;if(seen[j])continue;seen[j]=1;fl[j]=max(h[j],p.first+1e-3f*DL[k]);rec[j]=i;q.push(P(fl[j],j));}}
      // steepest descent with a little chance: no straight grid valleys
      #pragma omp parallel for
      for(int i=0;i<N*N;i++){if(rec[i]==i)continue;int x=i%N,y=i/N;F b=0;int r=rec[i];for(int k=0;k<8;k++){int X=x+DX[k],Y=y+DY[k];if(X<0||Y<0||X>=N||Y>=N)continue;int j=Y*N+X;F s=(fl[i]-fl[j])/D(i,j)*(.8f+.4f*h01(i,j,it*7+lv));if(s>b){b=s;r=j;}}rec[i]=r;}
      for(int i=0;i<N*N;i++)A[i]=dx*dx;
      // order by flood height so that receivers come first
      sort(ord.begin(),ord.end(),[&](int a,int b){return fl[a]<fl[b]||(fl[a]==fl[b]&&a<b);});
      for(int k=N*N-1;k>=0;k--){int i=ord[k];if(rec[i]!=i)A[rec[i]]+=A[i];}
      F dt=dt0*(lv==0&&it<200?2.2f:1.f);
      for(int k=0;k<N*N;k++){int i=ord[k];int r=rec[i];if(sea[i])continue;if(r==i){h[i]=max(h[i],.2f);continue;}
        F d=D(i,r)*dx; F f=dt*.0105f*Kr[i]*sqrtf(A[i])/d; F u=U[i]*dt*1.15f; F nh=(h[i]+u+f*max(h[r],0.f))/(1+f); F mx=h[r]+d*min(1.7f,max(.62f,1.05f/Kr[i])); if(nh>mx)nh=mx; h[i]=nh;}
      // creep
      static V t;t=h;F cr=lv==0?.03f:(lv==1?.05f:.09f);
      #pragma omp parallel for
      for(int y=1;y<N-1;y++)for(int x=1;x<N-1;x++){int i=y*N+x;if(sea[i])continue;F l=(t[i-1]+t[i+1]+t[i-N]+t[i+N])*.2f+(t[i-N-1]+t[i-N+1]+t[i+N-1]+t[i+N+1])*.05f-t[i];h[i]=t[i]+l*cr;}
    }
    {V t=h;for(int y=1;y<N-1;y++)for(int x=1;x<N-1;x++){int i=y*N+x;if(sea[i])continue;F gx=(t[i+1]-t[i-1])*.5f,gy=(t[i+N]-t[i-N])*.5f;h[i]=t[i]-.8f*(gx*jx[i]+gy*jy[i]);}}
    F mx=0;double s=0;for(F v:h){mx=max(mx,v);s+=v;}fprintf(stderr,"level %d N=%d max %.0f mean %.0f\n",lv,N,mx,s/(N*(double)N));
    char nm[64];sprintf(nm,"out/h%d.bin",N);FILE*f=fopen(nm,"wb");fwrite(h.data(),4,N*N,f);fclose(f);sprintf(nm,"out/a%d.bin",N);f=fopen(nm,"wb");fwrite(A.data(),4,N*N,f);fclose(f);
    if(lv<3){int M=N*2;V g(M*M);
      #pragma omp parallel for
      for(int y=0;y<M;y++)for(int x=0;x<M;x++){F u=(x+.5f)/2-.5f,v=(y+.5f)/2-.5f;u=min(max(u,0.f),N-1.001f);v=min(max(v,0.f),N-1.001f);int X=u,Y=v;F fx=u-X,fy=v-Y;auto c=[](F a,F b,F c,F d,F t){return b+.5f*t*(c-a+t*(2*a-5*b+4*c-d+t*(3*(b-c)+d-a)));};F r[4];for(int j=0;j<4;j++){int q=min(max(Y+j-1,0),N-1);F p[4];for(int i=0;i<4;i++)p[i]=h[q*N+min(max(X+i-1,0),N-1)];r[j]=c(p[0],p[1],p[2],p[3],fx);}F z=c(r[0],r[1],r[2],r[3],fy);if(z>0)z+=(h01(x,y,lv+3)-.5f)*dx*.02f;g[y*M+x]=z;}
      h.swap(g);N=M;
      for(int i=0;i<N*N;i++){F x,z;xy(i,x,z);F c=coast(x,z);if(c<0&&h[i]>-1)h[i]=max(-140.f,c*70.f-1.f);if(c>=0&&h[i]<.2f)h[i]=.2f;}}
  }
}
