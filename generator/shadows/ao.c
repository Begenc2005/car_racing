#include <stdio.h>
#include <stdlib.h>
#include <math.h>
#include <string.h>
#include <stdint.h>
// contact shadow of a car: share of the sky that each point of the road below and around it cannot see
#define C 0.02f
int main(int ac,char**av){ FILE*f=fopen(av[1],"rb"); float W=atof(av[3]),L=atof(av[4]); int TW=128,TH=256;
 fseek(f,0,SEEK_END); long n=ftell(f)/36; rewind(f); float*t=malloc(n*36); if(fread(t,36,n,f)!=n) return 1; fclose(f);
 int NX=(int)((W+.4f)/C),NZ=(int)((L+.4f)/C); float*lo=malloc(4*NX*NZ),*hi=malloc(4*NX*NZ); for(int i=0;i<NX*NZ;i++){lo[i]=1e9;hi[i]=-1e9;}
 for(long k=0;k<n;k++){ float*p=t+k*9; // point-sample the triangle densely enough
  float ax=p[3]-p[0],ay=p[4]-p[1],az=p[5]-p[2],bx=p[6]-p[0],by=p[7]-p[1],bz=p[8]-p[2]; float la=sqrtf(ax*ax+az*az),lb=sqrtf(bx*bx+bz*bz); int m=(int)(fmaxf(la,lb)/(C*.6f))+1;
  for(int i=0;i<=m;i++)for(int j=0;j<=m-i;j++){ float u=(float)i/m,v=(float)j/m; float x=p[0]+ax*u+bx*v,y=p[1]+ay*u+by*v,z=p[2]+az*u+bz*v; int xi=(int)((x+(W+.4f)/2)/C),zi=(int)((z+(L+.4f)/2)/C); if(xi<0||zi<0||xi>=NX||zi>=NZ) continue; int q=zi*NX+xi; if(y<lo[q])lo[q]=y; if(y>hi[q])hi[q]=y; } }
 float top=0,x0=1e9,x1=-1e9,z0=1e9,z1=-1e9,cl=0; int cn=0; for(int z=0;z<NZ;z++)for(int x=0;x<NX;x++){ int q=z*NX+x; if(hi[q]<-1e8)continue; if(hi[q]>top)top=hi[q]; float X=(x+.5f)*C-(W+.4f)/2,Z=(z+.5f)*C-(L+.4f)/2; x0=fminf(x0,X);x1=fmaxf(x1,X);z0=fminf(z0,Z);z1=fmaxf(z1,Z); if(lo[q]<0)lo[q]=0; cl+=lo[q];cn++; }
 // an underside: nothing between the sills may be higher than the engine tray
 for(int z=0;z<NZ;z++){ int a=-1,b=-1; for(int x=0;x<NX;x++) if(hi[z*NX+x]>-1e8){ if(a<0)a=x; b=x; } for(int x=a+4;a>=0&&x<=b-4;x++){ int q=z*NX+x; if(hi[q]<-1e8){hi[q]=.5f;lo[q]=.26f;} else if(lo[q]>.30f&&(z*C-(L+.4f)/2)>z0+.35f&&(z*C-(L+.4f)/2)<z1-.35f) lo[q]=.28f; } }
 int S=640; float*dx=malloc(4*S),*dy=malloc(4*S),*dz=malloc(4*S); for(int i=0;i<S;i++){ float u=(i+.5f)/S,a=i*2.399963f; float r=sqrtf(u); dx[i]=r*cosf(a);dz[i]=r*sinf(a);dy[i]=sqrtf(1-u); }
 uint8_t*o=malloc(TW*TH);
 #pragma omp parallel for schedule(dynamic,4)
 for(int j=0;j<TH;j++)for(int i=0;i<TW;i++){ float X=((i+.5f)/TW-.5f)*W,Z=((j+.5f)/TH-.5f)*L; int hit=0; float ro=((i*7+j*13)%16)/16.f*6.2831853f,cr=cosf(ro),sr=sinf(ro);
  for(int s=0;s<S;s++){ float ddx=dx[s]*cr-dz[s]*sr,ddz=dx[s]*sr+dz[s]*cr; float h=sqrtf(ddx*ddx+ddz*ddz)+1e-6f; float st=C*.9f/h; float sy=dy[s]*st,sx=ddx*st,sz=ddz*st; float x=X,y=0.002f,z=Z; 
   while(y<top){ int xi=(int)((x+(W+.4f)/2)/C),zi=(int)((z+(L+.4f)/2)/C); if(xi<0||zi<0||xi>=NX||zi>=NZ) break; int q=zi*NX+xi; if(y+sy>=lo[q]&&y<=hi[q]){hit++;break;} x+=sx;y+=sy;z+=sz; if((x>x1&&sx>0)||(x<x0&&sx<0)||(z>z1&&sz>0)||(z<z0&&sz<0))break; } }
  float a=(float)hit/S; float ex=fminf(i+.5f,TW-i-.5f)/TW*W,ez=fminf(j+.5f,TH-j-.5f)/TH*L; float e=fminf(ex/.45f,1)*fminf(ez/.55f,1); e=e*e*(3-2*e); a*=e; o[j*TW+i]=(uint8_t)(fminf(a,1)*255+.5f); }
 f=fopen(av[2],"wb"); fprintf(f,"P5\n%d %d\n255\n",TW,TH); fwrite(o,1,TW*TH,f); fclose(f); printf("%s top %.2f clear %.3f box %.2f %.2f %.2f %.2f\n",av[2],top,cl/cn,x0,x1,z0,z1); }
