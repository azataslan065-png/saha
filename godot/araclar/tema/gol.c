// GİRİŞ TEMASI: topun ağı gerdiği an, ağın arkasından. gol W H ss out.raw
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

typedef struct{float x,y,z;}P3;
static const float R=.300f,CX=-.27f,CY=.035f,ZC=0,CAM=2.1f,TAB=-.42f;
static float noi(float x,float y,float z){return ns(v(x,y,z))-.5f;}
static V agn(float u,float w){float dx=u-CX,dy=w-CY,ro=sqrtf(dx*dx+dy*dy)+1e-6f,ta=.96f,a=R*sinf(ta),ra=ta*R/1.10f,r,z;float za=ZC+R*cosf(ta)+.006f;
 if(ro<ra){float t=ro*1.10f/R;r=R*1.012f*sinf(t);z=ZC+R*1.012f*cosf(t)+.005f;}
 else{float q=ro-ra;r=ro-(ra-a)*expf(-q/.35f)-.040f*(q/.20f)*expf(1-q/.20f);float eg=tanf(ta);z=TAB+(za-TAB)*(.55f*expf(-(r-a)*eg/((za-TAB)*.40f))+.45f*expf(-(r-a)/.62f));
  float f=atan2f(dy,dx);float k=ss(0,.12f,q)*expf(-q*1.3f);z+=.020f*k*sinf(f*9+1.2f)+.012f*k*sinf(f*17+.4f);z+=.10f*noi(u*2.3f,w*2.3f,3)*ss(.05f,.5f,q);float s=.018f*ss(.05f,.4f,q);dx+=s*noi(u*3.5f,w*3.5f,9)*2;dy+=s*noi(u*3.5f,w*3.5f,19)*2;}
 return v(CX+dx/ro*r,CY+dy/ro*r,z);}
int main(int c,char**a){int W0=atoi(a[1]),H0=atoi(a[2]),S=atoi(a[3]),W=W0*S,H=H0*S;kur();float asp=(float)W/H;
 float*I=calloc(W*(size_t)H*3,4),*Z=malloc(W*(size_t)H*4),*A=calloc(W*(size_t)H,4),*N=calloc(W*(size_t)H*3,4);for(size_t i=0;i<W*(size_t)H;i++)Z[i]=-9;
 V AM=v(1.f,.50f,.13f),AL=v(1.f,.78f,.45f),MA=v(.10f,.24f,.62f),LA=v(.03f,.055f,.13f);
 #pragma omp parallel for schedule(dynamic,8)
 for(int y=0;y<H;y++)for(int x=0;x<W;x++){float X=((x+.5f)/W-.5f)*asp,Y=.5f-(y+.5f)/H;V C=v(.0030f,.0052f,.0115f);
  float gx=X-.17f,gy=Y-.30f,g=sqrtf(gx*gx+gy*gy);float p1=fb(v(X*1.7f+2,Y*2.2f,.7f)),p2=fb(v(X*4+p1*2,Y*5,5));
  C=ad(C,mu(AL,.55f*expf(-g*g/(.13f*.13f))));C=ad(C,mu(AM,.26f*expf(-g/.26f)*(.55f+.8f*p2)));C=ad(C,mu(MA,.045f*(.3f+p1)*expf(-fabsf(X+.75f)*.9f)));
  C=ad(C,mu(AM,.035f*expf(-powf((Y+.42f)/.20f,2))*(.3f+p1)*expf(-fabsf(X-.2f)*1.2f)));
  float dx=X-CX,dy=Y-CY;   // perspektif küre
  V o=v(0,0,CAM),dr=nr(v(X,Y,-CAM));V oc=sb(o,v(CX,CY,ZC));float b=dt(oc,dr),q=b*b-dt(oc,oc)+R*R;(void)dx;(void)dy;
  if(q>0){V h=ad(o,mu(dr,-b-sqrtf(q)));V n0=nr(sb(h,v(CX,CY,ZC)));V e=mu(dr,-1);
   #define RT(n) rot(n,-.32f,.55f,.22f)
   int k;float dik;float h0=yuk(RT(n0),&k,&dik);float ep=.0016f;V tx=nr(v(n0.z,0,-n0.x+1e-5f)),ty=v(n0.y*tx.z-n0.z*tx.y,n0.z*tx.x-n0.x*tx.z,n0.x*tx.y-n0.y*tx.x);float qq;
   float hx=yuk(RT(nr(ad(n0,mu(tx,ep)))),0,&qq),hy=yuk(RT(nr(ad(n0,mu(ty,ep)))),0,&qq);V n=nr(sb(n0,ad(mu(tx,(hx-h0)/ep),mu(ty,(hy-h0)/ep))));
   int bes=k<12;V al=bes?v(.010f,.011f,.014f):v(.62f,.61f,.58f);float ru=bes?.24f:.36f;float dk=1-ss(0,.016f,dik);al=mu(al,1-.8f*dk);
   if(!bes){float le=ss(.52f,.72f,fb(mu(RT(n0),5)))*.5f;al=mv(al,ad(v(1,1,1),mu(v(-.35f,-.55f,-.75f),le)));}   // çim ve toprak izi
   V c0=isik(n,e,nr(v(.62f,.55f,-.62f)),mu(AL,13.f),ru,al,.045f,.06f);c0=ad(c0,isik(n,e,nr(v(-.85f,.18f,-.12f)),mu(MA,5.0f),ru,al,.045f,.12f));
   c0=ad(c0,isik(n,e,nr(v(.25f,.75f,.62f)),mu(v(.75f,.82f,1.f),.42f),ru,al,.045f,.3f));c0=ad(c0,isik(n,e,nr(v(.3f,-.9f,.1f)),mu(AM,.35f),ru,al,.045f,.3f));c0=ad(c0,mu(mv(al,v(.5f,.65f,1.f)),.022f));c0=mu(c0,1-.75f*dk);
   C=c0;}
  I[(y*(size_t)W+x)*3]=C.x;I[(y*(size_t)W+x)*3+1]=C.y;I[(y*(size_t)W+x)*3+2]=C.z;}
 // ağ: bükümlü ipler
 float AR=.098f;float ip=.0036f;int nu=(int)(asp*1.5f/AR)+2,nw=(int)(1.6f/AR)+2;
 for(int yon=0;yon<2;yon++)for(int i=-nu;i<=nu;i++){float s0=-asp,s1=asp;int NS=1500;V p0;float yol=0;for(int j=0;j<=NS;j++){float t=s0+(s1-s0)*j/NS;float k=i*AR+.021f;
   // köşegen ağ
   float u=yon?(k+t)*.7071f:(k-t)*.7071f,w=yon?(t-k)*.7071f:(k+t)*.7071f;V p=agn(u,w);if(j){V d=sb(p,p0);yol+=sqrtf(dt(d,d));
    float f0=CAM/(CAM-p0.z),f1=CAM/(CAM-p.z);float x0=(p0.x*f0/asp+.5f)*W,y0=(.5f-p0.y*f0)*H,x1=(p.x*f1/asp+.5f)*W,y1=(.5f-p.y*f1)*H;float rr=ip*(f0+f1)*.5f*H;
    if(!((x0<-9&&x1<-9)||(x0>W+9&&x1>W+9)||(y0<-9&&y1<-9)||(y0>H+9&&y1>H+9))){float X0=fminf(x0,x1)-rr-1,X1=fmaxf(x0,x1)+rr+1,Y0=fminf(y0,y1)-rr-1,Y1=fmaxf(y0,y1)+rr+1;float lx=x1-x0,ly=y1-y0,L2=lx*lx+ly*ly+1e-6f,L=sqrtf(L2);V yn=nr(d);
     for(int yy=fmaxf(0,Y0);yy<=fminf(H-1,Y1);yy++)for(int xx=fmaxf(0,X0);xx<=fminf(W-1,X1);xx++){float tt=cl(((xx+.5f-x0)*lx+(yy+.5f-y0)*ly)/L2,0,1);float ex=xx+.5f-(x0+lx*tt),ey=yy+.5f-(y0+ly*tt);float dd=sqrtf(ex*ex+ey*ey);if(dd>rr+.5f)continue;
      size_t id=yy*(size_t)W+xx;float side=(ex*ly-ey*lx)/L/rr;side=cl(side,-1,1);float zz=p.z+ip*sqrtf(1-side*side);if(zz<Z[id])continue;Z[id]=zz;
      V sd=nr(v(ly/L,lx/L,0));sd=v(ly/L,lx/L,0);V nn=nr(ad(mu(sd,side),v(0,0,sqrtf(fmaxf(0,1-side*side))+.02f)));
      float bk=sinf((yol/ip)*1.55f+side*2.2f);nn=nr(ad(nn,mu(yn,bk*.45f)));V e=v(0,0,1);V al=v(.74f,.74f,.72f);
      V cc=isik(nn,e,nr(v(.62f,.62f,-.42f)),mu(AL,8.5f),.55f,al,.04f,.35f);cc=ad(cc,isik(nn,e,nr(v(-.85f,.2f,.05f)),mu(MA,2.6f),.55f,al,.04f,.3f));cc=ad(cc,isik(nn,e,nr(v(.2f,.6f,.75f)),mu(v(.8f,.88f,1),.40f),.55f,al,.04f,.3f));cc=mu(cc,.72f+.28f*bk);
      float us=sqrtf((p.x-.20f)*(p.x-.20f)*.8f+(p.y-.2f)*(p.y-.2f));cc=mu(cc,.35f+.95f*expf(-us*1.7f));
      N[id*3]=cc.x;N[id*3+1]=cc.y;N[id*3+2]=cc.z;A[id]=1;}}}
   p0=p;}}
 // ipin topa düşen gölgesi: kaydırılmış örtü
 float*O=calloc(W0*(size_t)H0*7,4);
 #pragma omp parallel for
 for(int y=0;y<H0;y++)for(int x=0;x<W0;x++){float t[7]={0};for(int j=0;j<S;j++)for(int i=0;i<S;i++){size_t id=(y*S+j)*(size_t)W+x*S+i;for(int k=0;k<3;k++)t[k]+=I[id*3+k];float al=A[id];for(int k=0;k<3;k++)t[3+k]+=N[id*3+k]*al;t[6]+=al;}for(int k=0;k<7;k++)O[(y*(size_t)W0+x)*7+k]=t[k]/(S*S);}
 FILE*f=fopen(a[4],"wb");fwrite(O,28,W0*(size_t)H0,f);fclose(f);return 0;}
