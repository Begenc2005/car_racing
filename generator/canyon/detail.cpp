// 8.192 km core at 2 m: gullies that follow the slope (erosion noise), ledges, rain drops that carry soil, lake bed, shore.
#include <cstdio>
#include <cmath>
#include <vector>
#include <algorithm>
using namespace std; typedef float F; typedef vector<F> V; const int N=4096; const F DX=2;
static inline unsigned hs(int x,int y,int s){unsigned h=x*374761393u+y*668265263u+s*2147483647u*3u;h=(h^(h>>13))*1274126177u;return h^(h>>16);}
static inline F h01(int x,int y,int s){return hs(x,y,s)/4294967296.f;}
static F gn(F x,F y,int s){int X=floorf(x),Y=floorf(y);F fx=x-X,fy=y-Y;auto g=[&](int i,int j){F a=h01(X+i,Y+j,s)*6.2831853f;return cosf(a)*(fx-i)+sinf(a)*(fy-j);};F u=fx*fx*fx*(fx*(fx*6-15)+10),v=fy*fy*fy*(fy*(fy*6-15)+10);F a=g(0,0),b=g(1,0),c=g(0,1),d=g(1,1);return (a+(b-a)*u+(c-a)*v+(a-b-c+d)*u*v)*1.5f;}
static F fbm(F x,F y,int o,int s,F g=.5f){F a=1,r=0,t=0;for(int i=0;i<o;i++){r+=a*gn(x,y,s+i);t+=a;a*=g;x=x*2.03f+17.3f;y=y*2.03f-9.1f;}return r/t;}
static inline F ss(F a,F b,F x){F t=min(1.f,max(0.f,(x-a)/(b-a)));return t*t*(3-2*t);}
static F cub(const V&h,int M,F u,F v){u=min(max(u,0.f),M-1.001f);v=min(max(v,0.f),M-1.001f);int X=u,Y=v;F fx=u-X,fy=v-Y;auto c=[](F a,F b,F c,F d,F t){return b+.5f*t*(c-a+t*(2*a-5*b+4*c-d+t*(3*(b-c)+d-a)));};F r[4];for(int j=0;j<4;j++){int q=min(max(Y+j-1,0),M-1);F p[4];for(int i=0;i<4;i++)p[i]=h[q*M+min(max(X+i-1,0),M-1)];r[j]=c(p[0],p[1],p[2],p[3],fx);}return c(r[0],r[1],r[2],r[3],fy);}
int main(){
  const int B=4096; V b(B*(size_t)B); {FILE*f=fopen("out/h4096.bin","rb");if(fread(b.data(),4,b.size(),f)){}fclose(f);}
  V h(N*(size_t)N);
  #pragma omp parallel for schedule(dynamic,64)
  for(int y=0;y<N;y++)for(int x=0;x<N;x++){F wx=(x+.5f)*DX,wz=(y+.5f)*DX; F ax=fbm(wx/90,wz/90,4,301)*9,az=fbm(wx/90+7,wz/90-3,4,302)*9; h[y*(size_t)N+x]=cub(b,B,(wx+ax)/8.f-.5f+B/2-512,(wz+az)/8.f-.5f+B/2-512);}
  b=V();
  // --- the lake
  const F LK=27.f;
  #pragma omp parallel for
  for(int y=0;y<N;y++)for(int x=0;x<N;x++){F X=(x+.5f)*DX/1000-4.096f,Z=(y+.5f)*DX/1000-4.096f;F&q=h[y*(size_t)N+x]; F ex=(X+.98f)/.78f,ez=(Z+.13f+.16f*(X+.9f))/.40f;F r=sqrtf(ex*ex+ez*ez)+fbm(X*2.6f,Z*2.6f,5,71)*.42f; F bed=LK-26.f*ss(1.f,.25f,r)*1.f-1.5f*ss(1.02f,.9f,r); F k=ss(1.25f,.92f,r); q=q+(bed-q)*k; if(r>1.f&&r<1.6f)q=max(q,LK+.6f+5.f*(r-1.f)); }
  // --- height above the sea: shore with cliffs where the land is steep, beaches in the bays
  #pragma omp parallel for
  for(int y=0;y<N;y++)for(int x=0;x<N;x++){F&q=h[y*(size_t)N+x];F wx=(x+.5f)*DX,wz=(y+.5f)*DX; F n=fbm(wx/260,wz/260,6,401); if(q<30){F t=q+n*9*ss(30.f,4.f,fabsf(q)); q=t; } if(q<0)q=q*(.8f+.2f*ss(-20.f,-90.f,q))-0.6f*ss(0.f,-1.f,q);}
  // --- erosion noise: gullies of falling size, always running down the slope
  V g=h; F wl[6]={150,76,39,20,11,6.5f}; F am[6]={.115f,.120f,.125f,.125f,.115f,.10f}; V gx(N*(size_t)N),gy(N*(size_t)N);
  {V t(N/4*(size_t)(N/4)); // smooth slope from a blurred quarter size copy
    int Q=N/4; for(int y=0;y<Q;y++)for(int x=0;x<Q;x++){F s=0;for(int j=0;j<4;j++)for(int i=0;i<4;i++)s+=h[(y*4+j)*(size_t)N+x*4+i];t[y*Q+x]=s/16;}
    for(int k=0;k<6;k++){V u=t;for(int y=1;y<Q-1;y++)for(int x=1;x<Q-1;x++)t[y*Q+x]=(u[y*Q+x]*4+2*(u[y*Q+x-1]+u[y*Q+x+1]+u[(y-1)*Q+x]+u[(y+1)*Q+x])+u[(y-1)*Q+x-1]+u[(y-1)*Q+x+1]+u[(y+1)*Q+x-1]+u[(y+1)*Q+x+1])/16;}
    V tx(Q*Q),ty(Q*Q);for(int y=1;y<Q-1;y++)for(int x=1;x<Q-1;x++){tx[y*Q+x]=(t[y*Q+x+1]-t[y*Q+x-1])/(8*DX);ty[y*Q+x]=(t[(y+1)*Q+x]-t[(y-1)*Q+x])/(8*DX);}
    #pragma omp parallel for
    for(int y=0;y<N;y++)for(int x=0;x<N;x++){F u=(x+.5f)/4-.5f,v=(y+.5f)/4-.5f;gx[y*(size_t)N+x]=cub(tx,Q,u,v);gy[y*(size_t)N+x]=cub(ty,Q,u,v);}}
  #pragma omp parallel for schedule(dynamic,32)
  for(int y=0;y<N;y++)for(int x=0;x<N;x++){size_t i=y*(size_t)N+x; if(h[i]<.5f)continue; F sx=gx[i],sy=gy[i],sl=sqrtf(sx*sx+sy*sy); F k=ss(.10f,.55f,sl)*ss(.5f,6.f,h[i]); if(k<=0)continue; F px=(x+.5f)*DX,py=(y+.5f)*DX; F dx=sx,dy=sy,e=0,fade=1; F hard=.5f+.5f*fbm(px/700,py/700,3,77)*2; 
    for(int o=0;o<6;o++){F L=wl[o];F u=px/L,v=py/L;F dl=sqrtf(dx*dx+dy*dy)+1e-4f;F nx=-dy/dl,ny=dx/dl; int X=floorf(u),Y=floorf(v);F va=0,vb=0,w=0;for(int j=-1;j<=2;j++)for(int q=-1;q<=2;q++){F ox=X+q+(h01(X+q,Y+j,500+o)-.5f)*.8f,oy=Y+j+(h01(X+q,Y+j,600+o)-.5f)*.8f;F rx=u-ox,ry=v-oy;F ww=expf(-(rx*rx+ry*ry)*2.f);F ph=(rx*nx+ry*ny)*6.2831853f*1.0f+h01(X+q,Y+j,700+o)*0.f;va+=ww*cosf(ph);vb+=ww*-sinf(ph);w+=ww;}
      va/=w;vb/=w; F a=am[o]*L*min(sl,.95f)*fade; e+=va*a; F dg=vb*6.2831853f/L*a; dx+=nx*dg*.9f;dy+=ny*dg*.9f; fade*=.62f+.38f*ss(-.6f,.5f,va); }
    // ledges of hard rock on very steep faces
    F st=ss(.75f,1.15f,sl); if(st>0){F lay=(h[i]+e+fbm(px/60,py/60,4,808)*12)/11.f; F fr=lay-floorf(lay); F stp=(floorf(lay)+ss(.25f,.75f,fr)-lay)*11.f; e+=stp*st*.45f; e+=fbm(px/14,py/14,4,809)*2.6f*st;}
    g[i]=h[i]+k*e*(.75f+.5f*hard)+fbm(px/9,py/9,3,900)*.28f*ss(.04f,.4f,sl); }
  h.swap(g);
  // --- rain: drops pick soil up on steep ground and leave it where they slow down
  V sed(N*(size_t)N,0.f),flow(N*(size_t)N,0.f); const int R=3; vector<int> bo;vector<F> bw;{F s=0;for(int j=-R;j<=R;j++)for(int i=-R;i<=R;i++){F d=sqrtf(i*i+j*j);if(d<R){bo.push_back(j*N+i);bw.push_back(R-d);s+=R-d;}}for(F&w:bw)w/=s;}
  const int ND=5200000; 
  #pragma omp parallel for schedule(dynamic,4096)
  for(int n=0;n<ND;n++){F x=4+h01(n,1,3)*(N-9),y=4+h01(n,2,3)*(N-9),dx=0,dy=0,sp=1,wa=1,se=0;
    for(int t=0;t<70;t++){int X=x,Y=y;F u=x-X,v=y-Y;size_t i=Y*(size_t)N+X;F a=h[i],b1=h[i+1],c=h[i+N],d=h[i+N+1];F gX=((b1-a)*(1-v)+(d-c)*v)/DX,gY=((c-a)*(1-u)+(d-b1)*u)/DX;F H=a*(1-u)*(1-v)+b1*u*(1-v)+c*(1-u)*v+d*u*v; if(H<.3f)break;
      dx=dx*.12f-gX*.88f;dy=dy*.12f-gY*.88f;F l=sqrtf(dx*dx+dy*dy);if(l<1e-5f)break;dx/=l;dy/=l;x+=dx;y+=dy;if(x<4||y<4||x>N-5||y>N-5)break;int X2=x,Y2=y;F u2=x-X2,v2=y-Y2;size_t i2=Y2*(size_t)N+X2;F H2=h[i2]*(1-u2)*(1-v2)+h[i2+1]*u2*(1-v2)+h[i2+N]*(1-u2)*v2+h[i2+N+1]*u2*v2;F dh=(H2-H)/DX;
      flow[i]+=wa; F cap=max(-dh,.015f)*sp*wa*2.6f; if(se>cap||dh>0){F q=dh>0?min(dh*DX,se):(se-cap)*.28f;se-=q;h[i]+=q*(1-u)*(1-v);h[i+1]+=q*u*(1-v);h[i+N]+=q*(1-u)*v;h[i+N+1]+=q*u*v;sed[i]+=q;}
      else{F q=min((cap-se)*.22f,-dh*DX);se+=q;for(size_t k=0;k<bo.size();k++)h[i+bo[k]]-=q*bw[k];sed[i]-=q;}
      sp=sqrtf(max(.01f,sp*sp-dh*2.2f));wa*=.985f;}}
  // --- loose slopes settle
  for(int it=0;it<6;it++){V t=h;
    #pragma omp parallel for
    for(int y=1;y<N-1;y++)for(int x=1;x<N-1;x++){size_t i=y*(size_t)N+x;if(t[i]<-2)continue;F l=(t[i-1]+t[i+1]+t[i-N]+t[i+N])*.25f-t[i];h[i]=t[i]+l*(fabsf(l)>1.1f?.32f:.07f);}}
  FILE*f=fopen("out/core.bin","wb");fwrite(h.data(),4,h.size(),f);fclose(f);f=fopen("out/sed.bin","wb");fwrite(sed.data(),4,h.size(),f);fclose(f);f=fopen("out/flow.bin","wb");fwrite(flow.data(),4,h.size(),f);fclose(f);
}
