# MENÜ TEMASI: tebeşirle çizilmiş taktik tahtası (üstten yarım saha, koşu ve pas okları)
import sys,numpy as np,cv2
W,H,out=int(sys.argv[1]),int(sys.argv[2]),sys.argv[3]; S=2; w,h=W*S,H*S; k=h/1440; R=np.random.default_rng(5)
def gur(sx,sy,s): n=R.random((max(2,int(h/sy/k)+2),max(2,int(w/sx/k)+2))).astype(np.float32); return cv2.resize(n,(w,h),interpolation=cv2.INTER_CUBIC)*s
M=np.zeros((h,w),np.float32)   # tebeşir örtüsü
V=np.zeros((h,w),np.float32)   # vurgu (tek pas)
sx=.94*w/105; sy=.80*h/68; m=sy   # tahta ekrana yayılır; daireler sy ölçeğiyle yuvarlak kalır (üstte menü çubuğu payı)
def P(x,y): return (.5*w+x*sx, .565*h+y*sy)
def yol(H_,pts,kal,g=1.0,kes=None,tit=1.4):
    p=np.array(pts,np.float32); d=np.r_[0,np.cumsum(np.hypot(*np.diff(p,axis=0).T))]; n=int(d[-1]/(3*k))+2; t=np.linspace(0,d[-1],n); q=np.c_[np.interp(t,d,p[:,0]),np.interp(t,d,p[:,1])]
    a=np.cumsum(R.normal(0,1,(n,2)),0); a-=np.linspace(0,1,n)[:,None]*a[-1]; a=cv2.GaussianBlur(a.astype(np.float32),(1,0+61),18); q+=a*tit*.32*k
    for i in range(n-1):
        if kes and (t[i]%(kes[0]+kes[1]))>kes[0]: continue
        b=kal*(.82+.36*np.sin(i*.13+kal)*.5+.1*R.random()); cv2.line(H_,tuple((q[i]*16).astype(int).tolist()),tuple((q[i+1]*16).astype(int).tolist()),float(g*(.86+.14*R.random())),max(1,int(b*k)),cv2.LINE_AA,4)
    return q
def yay(cx,cy,r,a0,a1): t=np.radians(np.linspace(a0,a1,120)); X0,Y0=P(cx,cy); return [(X0+r*sy*np.cos(x),Y0+r*sy*np.sin(x)) for x in t]
C=6.5
kut=lambda x0,y0,x1,y1:[P(x0,y0),P(x1,y0),P(x1,y1),P(x0,y1),P(x0,y0)]
yol(M,kut(-52.5,-34,52.5,34),C,.75); yol(M,[P(0,-34),P(0,34)],C,.7); yol(M,yay(0,0,9.6,-80,282),C,.7); cv2.circle(M,tuple(int(q) for q in P(0,0)),int(7*k),.8,-1,cv2.LINE_AA)
for s_ in(-1,1):
    yol(M,kut(s_*52.5,-20.2,s_*38,20.2)[:4],C,.72); yol(M,kut(s_*52.5,-9.2,s_*47.6,9.2)[:4],C,.68); yol(M,kut(s_*52.5,-4.2,s_*54.3,4.2)[:4],C,.6)
    cv2.circle(M,tuple(int(q) for q in P(s_*42.4,0)),int(6*k),.8,-1,cv2.LINE_AA)
    e=np.degrees(np.arccos((4.4*sx)/(9.6*sy))); yol(M,yay(s_*42.4,0,9.6,-e,e) if s_<0 else yay(s_*42.4,0,9.6,180-e,180+e),C,.68)
def ku(x,y): return P(x,y)
def O(x,y,g=.95):
    t=np.radians(np.linspace(-70,305,70)); r=1.9*sy*(1+.02*np.sin(t*3)); X0,Y0=P(x,y); yol(M,[(X0+q*np.cos(b),Y0+q*np.sin(b)*.97) for q,b in zip(r,t)],9,g,tit=.7)
def X(x,y,g=.95):
    X0,Y0=P(x,y); q=1.6*sy; yol(M,[(X0-q,Y0-q),(X0+q,Y0+q*.98)],9,g,tit=.8); yol(M,[(X0+q*.98,Y0-q*1.03),(X0-q,Y0+q)],9,g,tit=.8)
def bez(a,b,c,d,n=90): t=np.linspace(0,1,n)[:,None]; a,b,c,d=map(np.array,(a,b,c,d)); q=(1-t)**3*a+3*(1-t)**2*t*b+3*(1-t)*t*t*c+t**3*d; return [P(*z) for z in q]
def ok(H_,pts,kal,g,kes=None):
    p=np.array(pts); d=np.r_[0,np.cumsum(np.hypot(*np.diff(p,axis=0).T))]; pay=2.9*sy; i=(d>pay)&(d<d[-1]-(pay if H_ is M else 0)); q=yol(H_,p[i],kal,g,kes); u=q[-1]-q[-min(18,len(q))]; u/=np.hypot(*u); L=34*k; n=np.array([-u[1],u[0]]); e=q[-1]
    yol(H_,[tuple(e-u*L+n*L*.62),tuple(e),tuple(e-u*L*1.05-n*L*.58)],kal,g,tit=.5)
D=(30*k,24*k)
# sola hücum eden kırmızı değil: O'lar sağa hücum eder (4-3-3), X'ler karşılar
OO=dict(k=(-49.8,0),b1=(-31,-25),s1=(-35,-9),s2=(-35,9),b2=(-31,25),o1=(-14,-14),o2=(-19,2),o3=(-13,16),f1=(13,-26),f2=(20,-2),f3=(14,25))
XX=[(49.8,0),(31,-23),(34,-8),(33.5,8.5),(31,22),(4,-16),(5.5,12),(-6,1.5),(27,3.5),(17,15),(18,-11)]
for q in OO.values(): O(*q)
for q in XX: X(*q)
ok(M,bez(OO['o2'],(-17,-6),(-18,-10),OO['o1']),8,.85); ok(M,bez(OO['o1'],(-4,-24),(4,-28),OO['f1']),8,.85)
ok(M,bez(OO['f1'],(22,-32),(34,-32),(44,-25)),7.5,.85,D); ok(M,bez(OO['f3'],(22,24),(30,17),(40,12)),7.5,.85,D); ok(M,bez(OO['b1'],(-26,-31),(-14,-31),(-2,-29)),7.5,.8,D)
ok(M,bez(OO['o3'],(-6,22),(4,26),OO['f3']),8,.8)
ok(M,bez(OO['f2'],(25,-7),(29,-9),(29.5,-15)),7.5,.8,D)
ok(V,bez(OO['f1'],(20,-22),(26,-16),(41,-13)),10,1.0)
# tebeşir dokusu: pürüzlü tahta, boşluklar, silinmiş izler
tane=gur(2.2,2.2,1)*.6+gur(5,5,1)*.4; iri=gur(120,90,1)
def tebesir(m_): return np.clip(m_*1.5-(tane*1.05-.10),0,1)*np.clip(m_*3,0,1)*(.72+.45*iri)
def toz(m_,s,g): q=cv2.resize(m_,(w//4,h//4),interpolation=cv2.INTER_AREA); return cv2.resize(cv2.GaussianBlur(q,(0,0),s*k/4),(w,h),interpolation=cv2.INTER_LINEAR)*g
T=tebesir(M)+toz(M,9,.16)+toz(M,34,.10); U=tebesir(V)+toz(V,9,.22)+toz(V,40,.22)
sil=cv2.GaussianBlur(gur(420,70,1),(0,0),6*k); sil=np.clip(sil-.52,0,1)*1.1
yy,xx=np.mgrid[0:h,0:w].astype(np.float32); X_=(xx/w-.5)*w/h; Y_=yy/h
isik=np.exp(-((X_-.15)**2*.55+(Y_-.18)**2*1.6)*1.6)
z=np.array([.0085,.0125,.0165])[None,None]*(.55+1.05*isik)[...,None]; z=z*(.90+.20*gur(300,220,1)+.10*tane)[...,None]+sil[...,None]*np.array([.0040,.0046,.0052])
I=z+T[...,None]*np.array([.105,.118,.128])*(.40+.75*isik)[...,None]+U[...,None]*np.array([.17,.40,.075])*(.55+.6*isik)[...,None]
I=cv2.resize(I.astype(np.float32),(W,H),interpolation=cv2.INTER_AREA); I=np.where(I<.0031308,I*12.92,1.055*np.power(np.maximum(I,1e-8),1/2.4)-.055)
cv2.imwrite(out,np.clip(I*255+R.normal(0,.6,(H,W,1))+R.random((H,W,3))-.5,0,255).astype(np.uint8)[:,:,::-1],[1,94])
