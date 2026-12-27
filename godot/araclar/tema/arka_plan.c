// r <mod 0 giriş|1 menü> W H ss out.ppm(16bit)
#include <stdio.h>
#include <stdlib.h>
#include <math.h>
#include <omp.h>
typedef struct{float x,y,z;} V;
static inline V v(float x,float y,float z){V r={x,y,z};return r;}
static inline V ad(V a,V b){return v(a.x+b.x,a.y+b.y,a.z+b.z);} static inline V sb(V a,V b){return v(a.x-b.x,a.y-b.y,a.z-b.z);}
static inline V mu(V a,float s){return v(a.x*s,a.y*s,a.z*s);} static inline V mv(V a,V b){return v(a.x*b.x,a.y*b.y,a.z*b.z);}
static inline float dt(V a,V b){return a.x*b.x+a.y*b.y+a.z*b.z;} static inline V nr(V a){return mu(a,1/sqrtf(dt(a,a)));}
static inline float cl(float x,float a,float b){return x<a?a:x>b?b:x;} static inline float ss(float a,float b,float x){x=cl((x-a)/(b-a),0,1);return x*x*(3-2*x);}
static inline float hs(int x,int y,int z){unsigned h=x*374761393u+y*668265263u+z*2147483647u*7u+z*1274126177u;h=(h^(h>>13))*1274126177u;h^=h>>16;return (h&0xffffff)/16777216.f;}
static float ns(V p){int X=floorf(p.x),Y=floorf(p.y),Z=floorf(p.z);float f=p.x-X,g=p.y-Y,h=p.z-Z;f=f*f*(3-2*f);g=g*g*(3-2*g);h=h*h*(3-2*h);float r=0;
 for(int i=0;i<8;i++){int a=i&1,b=i>>1&1,c=i>>2;r+=hs(X+a,Y+b,Z+c)*(a?f:1-f)*(b?g:1-g)*(c?h:1-h);}return r;}
static float fb(V p){float a=.5,r=0;for(int i=0;i<5;i++){r+=a*ns(p);p=mu(p,2.03);a*=.5;}return r;}
static V F[32];static float D[32];
static void kur(){float p=1.6180339f;int n=0;float s[2]={1,-1};
 for(int i=0;i<2;i++)for(int j=0;j<2;j++){F[n++]=nr(v(0,s[i],s[j]*p));F[n++]=nr(v(s[i],s[j]*p,0));F[n++]=nr(v(s[j]*p,0,s[i]));}
 float q=1/p;for(int i=0;i<2;i++)for(int j=0;j<2;j++){for(int k=0;k<2;k++)F[n++]=nr(v(s[i],s[j],s[k]));F[n++]=nr(v(0,s[i]*p,s[j]*q));F[n++]=nr(v(s[i]*p,s[j]*q,0));F[n++]=nr(v(s[j]*q,0,s[i]*p));}
 for(int i=0;i<32;i++)D[i]=i<12?0.9393f:0.9149f;}
static V rot(V a,float x,float y,float z){float c=cosf(x),s=sinf(x);a=v(a.x,a.y*c-a.z*s,a.y*s+a.z*c);c=cosf(y);s=sinf(y);a=v(a.x*c+a.z*s,a.y,-a.x*s+a.z*c);c=cosf(z);s=sinf(z);return v(a.x*c-a.y*s,a.x*s+a.y*c,a.z);}
// yön → panel, dikişe uzaklık
static int yuz(V d,float*dik){float b=-9,c=-9;int k=0;for(int i=0;i<32;i++){float t=dt(d,F[i])/D[i];if(t>b){c=b;b=t;k=i;}else if(t>c)c=t;}*dik=(b-c);return k;}
static float yuk(V d,int*k,float*dik){int f=yuz(d,dik);if(k)*k=f;float s=*dik;float g=1-expf(-s*s/(2*.0085f*.0085f));   // dikiş oluğu
 float kab=ss(0,.09f,s)*.010f; float mik=ns(mu(d,230))*.5f+ns(mu(d,410))*.5f; return g*.013f+kab+mik*.0011f*ss(.004f,.03f,s);}
static float ggx(float nh,float a){float a2=a*a;float d=nh*nh*(a2-1)+1;return a2/(3.14159f*d*d);}
static V isik(V n,V e,V l,V c,float r,V al,float f0,float genis){float nl=dt(n,l);nl=cl((nl+genis)/(1+genis),0,1);if(nl<=0)return v(0,0,0);V h=nr(ad(l,e));float nh=fmaxf(0,dt(n,h)),nv=fmaxf(.03,dt(n,e)),vh=fmaxf(0,dt(e,h));
 float a=r*r,k=a/2+.05f;float G=1/((nl*(1-k)+k)*(nv*(1-k)+k)*4);float Fr=f0+(1-f0)*powf(1-vh,5);float s=ggx(nh,a+genis*.18f)*G*Fr;return v(c.x*nl*(al.x*.318f+s),c.y*nl*(al.y*.318f+s),c.z*nl*(al.z*.318f+s));}
#define MB 260
static float B[MB][7];
int main(int c,char**a){int mod=atoi(a[1]),W=atoi(a[2]),H=atoi(a[3]),S=atoi(a[4]);kur();float asp=(float)W/H;float*I=malloc(W*H*12);
 srand(11);for(int i=0;i<MB;i++){float u=rand()/(float)RAND_MAX,w=rand()/(float)RAND_MAX,r=rand()/(float)RAND_MAX,q=rand()/(float)RAND_MAX,t=rand()/(float)RAND_MAX;
  B[i][0]=(u-.5f)*asp;B[i][1]=w-.5f;float bk=powf(r,5);B[i][2]=.0011f+bk*.030f;B[i][3]=(.75f*q+.08f)/(1+bk*42);B[i][4]=t;}
 V LI=v(.42f,.86f,.20f),EM=v(.05f,.62f,.30f),SG=v(.80f,.95f,1.f);
 #pragma omp parallel for schedule(dynamic,4)
 for(int y=0;y<H;y++)for(int x=0;x<W;x++){V T=v(0,0,0);
  for(int s=0;s<S*S;s++){float X=((x+(s%S+.5f)/S)/W-.5f)*asp,Y=.5f-(y+(s/S+.5f)/S)/H;V C;
   if(mod==0){
    // zemin: topun arkasından gelen ışık, puslu
    float gx=X-(-.42f),gy=Y-.10f;float r=sqrtf(gx*gx+gy*gy);
    float pus=fb(v(X*2.1f+3,Y*2.6f,1.3f));float pus2=fb(v(X*5.f,Y*7.f+pus*2,4.1f));
    C=v(.0018f,.0042f,.0040f);
    C=ad(C,mu(EM,.17f*expf(-powf(fmaxf(0,r-.40f)/.30f,1.0f))*(.45f+.9f*pus)));
    C=ad(C,mu(LI,.13f*expf(-powf(fmaxf(0,r-.42f)/.10f,1.0f))*(.5f+.7f*pus2)));
    // ışık huzmeleri: topun kenarından sağ yukarı açılır
    float an=atan2f(Y+.16f,X+.30f);float rr=sqrtf((X+.30f)*(X+.30f)+(Y+.16f)*(Y+.16f));float hz=0;
    float ac[6]={.10f,.26f,.37f,.55f,.70f,.92f},gn[6]={.030f,.012f,.045f,.018f,.035f,.02f},gu[6]={.7f,1.f,.55f,.8f,.5f,.6f};
    for(int i=0;i<6;i++)hz+=gu[i]*expf(-powf((an-ac[i])/gn[i],2));
    C=ad(C,mu(ad(mu(EM,.5f),mu(LI,.5f)),hz*.085f*expf(-rr*1.15f)*ss(.2f,.5f,rr)*(.35f+1.1f*pus2)));
    // top
    float R=.60f;V o=v(-.42f,-.02f,0);float dx=(X-o.x)/R,dy=(Y-o.y)/R,d2=dx*dx+dy*dy;
    if(d2<1){V n0=v(dx,dy,sqrtf(1-d2));V e=v(0,0,1);
     V d=rot(n0,.50f,-.62f,.34f);int k;float dik;float h0=yuk(d,&k,&dik);float ep=.0016f;
     V tx=nr(v(n0.z,0,-n0.x+1e-5f)),ty=v(n0.y*tx.z-n0.z*tx.y,n0.z*tx.x-n0.x*tx.z,n0.x*tx.y-n0.y*tx.x);float q;
     float hx=yuk(rot(nr(ad(n0,mu(tx,ep))),.50f,-.62f,.34f),0,&q),hy=yuk(rot(nr(ad(n0,mu(ty,ep))),.50f,-.62f,.34f),0,&q);
     V n=nr(sb(n0,ad(mu(tx,(hx-h0)/ep),mu(ty,(hy-h0)/ep))));
     int bes=k<12;V al=bes?v(.008f,.010f,.011f):v(.30f,.33f,.34f);float ru=bes?.26f:.40f;float f0=.045f;
     float dk=1-ss(.0f,.016f,dik);al=mu(al,1-.85f*dk);
     // beşgenin içinde ince yeşil şerit
     float ser=bes?ss(.050f,.054f,dik)*(1-ss(.066f,.070f,dik)):0;al=ad(mu(al,1-ser),mu(v(.20f,.62f,.10f),ser));
     float ao=1-.75f*dk;V c0=v(0,0,0);
     c0=ad(c0,isik(n,e,nr(v(.86f,.52f,-.42f)),mu(ad(mu(LI,.75f),v(.25f,.25f,.22f)),8.5f),ru,al,f0,.05f));   // arkadan ana ışık
     c0=ad(c0,isik(n,e,nr(v(.62f,.70f,.50f)),mu(SG,.62f),ru,al,f0,.15f));
     c0=ad(c0,isik(n,e,nr(v(-.75f,.72f,-.30f)),mu(EM,3.0f),ru,al,f0,.08f));
     c0=ad(c0,isik(n,e,nr(v(.25f,-.95f,.15f)),mu(EM,.22f),ru,al,f0,.4f));
     c0=ad(c0,mu(al,.018f));
     c0=mu(c0,ao);
     float ken=ss(1.f,.9965f,d2);float fr=powf(1-n0.z,3.2f);c0=ad(c0,mu(LI,.10f*fr*ss(-.5f,.9f,dx+dy)));
     C=ad(mu(C,1-ken),mu(c0,ken));}
    // toz
    for(int i=0;i<MB;i++){float bx=B[i][0]-X,by=B[i][1]-Y,r2=bx*bx+by*by,R2=B[i][2];if(r2>R2*R2*1.3f)continue;float t=sqrtf(r2)/R2;float m=(1-ss(.86f,1.06f,t))*(.62f+.38f*t*t);
      float yk=expf(-fabsf(B[i][0]+.1f)*1.1f)*(.3f+.7f*ss(-.5f,.4f,B[i][1]));C=ad(C,mu(B[i][4]>.7f?SG:LI,m*B[i][3]*yk*1.5f));}
    C=mu(C,1-.62f*ss(.20f,.52f,-Y)*ss(-.75f,-.1f,X));
    C=mu(C,1-.55f*ss(.35f,1.25f,sqrtf(X*X*.55f+Y*Y*1.6f)));
   }else{
    // MENÜ: aynı topun yüzeyi, çok yakından; koyu, mat ve düşük karşıtlık. Yazıların arkasında sakin kalır.
    float R=1.75f;V o=v(.35f,-1.02f,0);float dx=(X-o.x)/R,dy=(Y-o.y)/R,d2=dx*dx+dy*dy;C=v(.0032f,.0060f,.0058f);
    float pus=fb(v(X*1.6f+7,Y*2.f,2.2f));C=ad(C,mu(EM,.030f*(.4f+pus)*ss(-.6f,.5f,Y)));
    if(d2<1){V n0=v(dx,dy,sqrtf(1-d2));V e=v(0,0,1);float A=.92f,Bq=.36f,Cq=-.18f;V d=rot(n0,A,Bq,Cq);int k;float dik;float h0=yuk(d,&k,&dik);float ep=.0010f;
     V tx=nr(v(n0.z,0,-n0.x+1e-5f)),ty=v(n0.y*tx.z-n0.z*tx.y,n0.z*tx.x-n0.x*tx.z,n0.x*tx.y-n0.y*tx.x);float q;
     float hx=yuk(rot(nr(ad(n0,mu(tx,ep))),A,Bq,Cq),0,&q),hy=yuk(rot(nr(ad(n0,mu(ty,ep))),A,Bq,Cq),0,&q);
     V n=nr(sb(n0,ad(mu(tx,(hx-h0)/ep*.8f),mu(ty,(hy-h0)/ep*.8f))));
     int bes=k<12;V al=bes?v(.010f,.016f,.015f):v(.022f,.034f,.031f);float ru=bes?.34f:.55f;float dk=1-ss(0,.012f,dik);al=mu(al,1-.7f*dk);
     float ser=bes?ss(.050f,.0525f,dik)*(1-ss(.060f,.0625f,dik)):0;al=ad(mu(al,1-ser),mu(v(.022f,.085f,.022f),ser));
     V c0=isik(n,e,nr(v(.35f,.93f,-.12f)),mu(ad(mu(EM,.7f),mu(LI,.3f)),1.9f),ru,al,.04f,.06f);
     c0=ad(c0,isik(n,e,nr(v(-.80f,.55f,.25f)),mu(SG,.26f),ru,al,.04f,.12f));c0=ad(c0,mu(al,.07f));c0=mu(c0,1-.7f*dk);
     float ken=ss(1.f,.9990f,d2);float u=sqrtf(d2);c0=ad(c0,mu(EM,.05f*powf(u,26.f)));C=ad(mu(C,1-ken),mu(c0,ken));}
    else{float u=(sqrtf(d2)-1)*R;C=ad(C,mu(EM,.055f*expf(-u/.10f)));}
    C=mu(C,1-.45f*ss(.35f,1.2f,sqrtf(X*X*.5f+Y*Y*1.2f)));
   }
   T=ad(T,C);}
  T=mu(T,1.f/(S*S));I[(y*W+x)*3]=T.x;I[(y*W+x)*3+1]=T.y;I[(y*W+x)*3+2]=T.z;}
 FILE*f=fopen(a[5],"wb");fwrite(I,12,W*H,f);fclose(f);return 0;}
