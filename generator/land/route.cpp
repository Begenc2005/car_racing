// road finder: cheapest line over the terrain for a given class of road; state = cell (8 m) + heading (16)
#include <cstdio>
#include <cmath>
#include <vector>
#include <queue>
#include <algorithm>
#include <cstring>
using namespace std; typedef float F; const int M=1024; const F G=8;
static vector<F> h(M*M),slx(M*M),sly(M*M),taken(M*M,0.f);
int main(int ac,char**av){ // stdin: class params + waypoints ; stdout: polylines
  {const int N=4096;vector<F> c(N*(size_t)N);FILE*f=fopen("out/core.bin","rb");if(fread(c.data(),4,c.size(),f)){}fclose(f);
   for(int y=0;y<M;y++)for(int x=0;x<M;x++){F s=0;for(int j=0;j<4;j++)for(int i=0;i<4;i++)s+=c[(y*4+j)*(size_t)N+x*4+i];h[y*M+x]=s/16;}
   for(int k=0;k<11;k++){vector<F> t=h;for(int y=1;y<M-1;y++)for(int x=1;x<M-1;x++){int i=y*M+x;h[i]=(t[i]*4+2*(t[i-1]+t[i+1]+t[i-M]+t[i+M])+t[i-M-1]+t[i-M+1]+t[i+M-1]+t[i+M+1])/16;}}
   for(int y=1;y<M-1;y++)for(int x=1;x<M-1;x++){int i=y*M+x;slx[i]=(h[i+1]-h[i-1])/(2*G);sly[i]=(h[i+M]-h[i-M])/(2*G);}}
  const int DX[16]={2,2,1,1,0,-1,-1,-2,-2,-2,-1,-1,0,1,1,2},DY[16]={0,1,1,2,2,2,1,1,0,-1,-1,-2,-2,-2,-1,-1}; // 22.5 deg steps (diagonals as (1,1))
  char nm[64];F gm,wt,wl,avoid;int maxt,nw;F maxjump; vector<F> best(M*M*16);vector<int> from(M*M*16);
  while(scanf("%63s %f %f %f %d %f %f %d",nm,&gm,&wt,&wl,&maxt,&avoid,&maxjump,&nw)==8){ vector<F> px(nw),py(nw);for(int i=0;i<nw;i++){if(scanf("%f %f",&px[i],&py[i])!=2)return 1;}
    vector<int> path; int startdir=-1; int x0=(px[0]+4.096f)*1000/G,y0=(py[0]+4.096f)*1000/G; double tot=0;
    for(int w=0;w+1<nw;w++){int sx=(px[w]+4.096f)*1000/G,sy=(py[w]+4.096f)*1000/G,gx=(px[w+1]+4.096f)*1000/G,gy=(py[w+1]+4.096f)*1000/G; if(path.size()){sx=(path.back()/16)%M;sy=(path.back()/16)/M;}
      fill(best.begin(),best.end(),1e18f);typedef pair<F,int> P;priority_queue<P,vector<P>,greater<P>> q; for(int d=0;d<16;d++)if(startdir<0||d==startdir){int s=(sy*M+sx)*16+d;best[s]=0;from[s]=-1;q.push(P(0,s));}
      int end=-1; F rad=w+2<nw?16.f:1.5f;
      while(!q.empty()){P p=q.top();q.pop();int s=p.second,c=s/16,d=s%16,x=c%M,y=c/M;F hx=x-gx,hy=y-gy;F hd=sqrtf(hx*hx+hy*hy);if(p.first>best[s]+hd*G*1.0f+1e-2f)continue;if(hd<=rad){end=s;break;}
        {F U=sqrtf(DX[d]*DX[d]+DY[d]*DY[d]); for(int n=int(9/U);n*U*G<=maxjump;n+=max(1,int(3/U))){int X=x+DX[d]*n,Y=y+DY[d]*n;if(X<4||Y<4||X>=M-4||Y>=M-4)break;int j=Y*M+X;if(h[j]<2.5f)continue;F L=n*U*G,g=fabsf(h[j]-h[c])/L;if(g>gm*.62f)continue; F lo=1e9,hi=-1e9;int in=0;for(int q=1;q<n*2;q++){F t=q/(2.f*n);int qx=x+DX[d]*n*t+.5f,qy=y+DY[d]*n*t+.5f;F e=h[qy*M+qx]-(h[c]+(h[j]-h[c])*t);lo=min(lo,e);hi=max(hi,e);in++;}
          F sl1=slx[c]*DX[d]/U+sly[c]*DY[d]/U,sl2=slx[j]*DX[d]/U+sly[j]*DY[d]/U; F cst; if(lo>=0&&hi>18){if(sl1<.22f||sl2>-.22f)continue;cst=900+L*7.f;} else if(hi<=1.f&&lo<-9){if(L>420||lo<-85||lo>-13)continue;cst=700+L*7.f-lo*4;} else continue;
          int k=j*16+d;F nn=best[s]+cst;if(nn<best[k]-1e-3f){best[k]=nn;from[k]=s;F ax=X-gx,ay=Y-gy;q.push(P(nn+sqrtf(ax*ax+ay*ay)*G,k));}}}
        for(int t=-maxt;t<=maxt;t++){int e=(d+t+16)%16;int X=x+DX[e],Y=y+DY[e];if(X<3||Y<3||X>=M-3||Y>=M-3)continue;int j=Y*M+X;if(h[j]<1.6f)continue; if(h[j]<28.6f){F kx=(X+.5f)*G/1000-4.096f,ky=(Y+.5f)*G/1000-4.096f;F ex=(kx+.98f)/.80f,ez=(ky+.13f+.16f*(kx+.9f))/.42f;if(ex*ex+ez*ez<1.10f)continue;}
          F L=sqrtf(DX[e]*DX[e]+DY[e]*DY[e])*G; F g=fabsf(h[j]-h[c])/L; F r=g/gm; F ux=DX[e]*G/L,uy=DY[e]*G/L; F lat=fabsf(-uy*slx[j]+ux*sly[j]); F at=abs(t); F cst=L*(1+1.2f*r*r+(r>1?14*(r-1)+30*(r-1)*(r-1):0)+wl*lat+wl*1.5f*max(0.f,lat-.45f)*4)+wt*at*at*(at>1?1.6f:1.f)+(taken[j]>0&&((X-gx)*(X-gx)+(Y-gy)*(Y-gy)>(w+2<nw?0:120))&&((X-x0)*(X-x0)+(Y-y0)*(Y-y0)>120)?taken[j]*taken[j]*avoid*L:0.f);
          int k=j*16+e;F n=best[s]+cst;if(n<best[k]-1e-3f){best[k]=n;from[k]=s;F ax=X-gx,ay=Y-gy;q.push(P(n+sqrtf(ax*ax+ay*ay)*G,k));}}}
      if(end<0){fprintf(stderr,"%s leg %d: no way\n",nm,w);break;} tot+=best[end];vector<int> seg;for(int s=end;s>=0;s=from[s])seg.push_back(s);reverse(seg.begin(),seg.end());if(path.size())path.pop_back();path.insert(path.end(),seg.begin(),seg.end());startdir=end%16; if(w+2<nw)for(size_t z=0;z+14<path.size();z++){int c=path[z]/16,x=c%M,y=c/M;for(int j=-9;j<=9;j++)for(int i=-9;i<=9;i++)if(i*i+j*j<=81){int X=x+i,Y=y+j;if(X>=0&&Y>=0&&X<M&&Y<M)taken[Y*M+X]=max(taken[Y*M+X],1.6f-sqrtf(i*i+j*j)/8.f);}}}
    // keep later roads at a distance
    for(int s:path){int c=s/16,x=c%M,y=c/M;for(int j=-7;j<=7;j++)for(int i=-7;i<=7;i++)if(i*i+j*j<=49){int X=x+i,Y=y+j;if(X>=0&&Y>=0&&X<M&&Y<M)taken[Y*M+X]=max(taken[Y*M+X],1.f-sqrtf(i*i+j*j)/8.f);}}
    printf("%s %zu\n",nm,path.size());{int pc=-1;for(int s:path){int c=s/16;int st=0;if(pc>=0){int ax=c%M-pc%M,ay=c/M-pc/M;if(ax*ax+ay*ay>9){F m=0;for(int q=1;q<20;q++){F t=q/20.f;int qx=pc%M+ax*t+.5f,qy=pc/M+ay*t+.5f;m+=h[qy*M+qx]-(h[pc]+(h[c]-h[pc])*t);}st=m>0?1:2;}}printf("%.1f %.1f %d\n",((c%M)+.5f)*G-4096,((c/M)+.5f)*G-4096,st);pc=c;}} fprintf(stderr,"%s pts %zu cost %.0f\n",nm,path.size(),tot);}
}
