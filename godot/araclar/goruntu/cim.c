// çim dokusu: 1,5 m'lik döşenebilir kare, tek tek bıçaklar. çıktı: nx ny yükseklik ton (RGBA8, 1024)
#include <stdio.h>
#include <stdlib.h>
#include <math.h>
#include <string.h>
#define N 2048
static float Z[N][N],A[N][N][3];
static float r(){return rand()/(float)RAND_MAX;}
int main(){srand(5);for(int i=0;i<N;i++)for(int j=0;j<N;j++){Z[i][j]=0;A[i][j][0]=A[i][j][1]=0;A[i][j][2]=.35f;}
 int M=120000;float px=N/1.5f;
 for(int b=0;b<M;b++){float x=r()*N,y=r()*N,a=r()*6.2832f,L=(.010f+.022f*r()*r())*px,w=(.0011f+.0010f*r())*px,h0=.25f+.55f*r(),kv=(r()-.5f)*1.1f,ton=.30f+.55f*r();if(r()<.035f)ton=.97f;   // kuru bıçak
  int S=(int)(L*1.5f)+2;for(int s=0;s<=S;s++){float t=s/(float)S,aa=a+kv*t;float cx=x+cosf(a+kv*t*.5f)*L*t,cy=y+sinf(a+kv*t*.5f)*L*t,ww=w*(1-.75f*t*t);float h=h0+.35f*sinf(t*2.2f);
   int R=(int)ww+1;for(int j=-R;j<=R;j++)for(int i=-R;i<=R;i++){float u=(-i*sinf(aa)+j*cosf(aa))/ww;if(u*u>1||i*i+j*j>ww*ww*1.4f)continue;int X=((int)(cx+i)%N+N)%N,Y=((int)(cy+j)%N+N)%N;float hh=h-.10f*u*u;if(hh<Z[Y][X])continue;Z[Y][X]=hh;
    float nu=u*.75f;A[Y][X][0]=-sinf(aa)*nu+cosf(aa)*(t-.4f)*.55f;A[Y][X][1]=cosf(aa)*nu+sinf(aa)*(t-.4f)*.55f;A[Y][X][2]=ton;}}}
 FILE*f=fopen("cim.raw","wb");fwrite(A,1,sizeof A,f);fwrite(Z,1,sizeof Z,f);fclose(f);}
