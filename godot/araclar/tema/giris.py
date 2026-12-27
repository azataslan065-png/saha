# GİRİŞ TEMASI: ışığa karşı yumruğunu kaldıran oyuncu. giris.py W H kahraman.png cikti
import sys,numpy as np,cv2
W,H,kp,out=int(sys.argv[1]),int(sys.argv[2]),sys.argv[3],sys.argv[4]; k=H/1440; R=np.random.default_rng(8); asp=W/H
yy,xx=np.mgrid[0:H,0:W].astype(np.float32); X=((xx+.5)/W-.5)*asp; Y=.5-(yy+.5)/H
def gur(o,s,t): 
    r=np.zeros((H,W),np.float32); a=.5
    for i in range(o): n=R.random((int(H/(s*k))+3,int(W/(t*k))+3)).astype(np.float32); r+=a*cv2.resize(n,(W,H),interpolation=cv2.INTER_CUBIC); s/=2; t/=2; a/=2
    return r
c=lambda *v:np.array(v,np.float32); LIM,ZUM,TUR,LAC=c(.62,1,.22),c(.03,.62,.34),c(.02,.42,.60),c(.012,.030,.060)
pus=gur(5,520,760); pus=(pus-pus.min())/np.ptp(pus); lx,ly=-.46,.20; r=np.hypot(X-lx,Y-ly)
C=LAC*(.35+.5*np.clip(.5+Y,0,1))[...,None]
C=C+ZUM*(.24*np.exp(-(r/.52)**1.5)*(.45+.7*pus))[...,None]+TUR*(.15*np.exp(-((X-.75)**2*.7+(Y+.05)**2*2.2)*2.0)*(.35+.9*pus))[...,None]+LIM*(.42*np.exp(-(r/.20)**2)+.085*np.exp(-r/.22))[...,None]
C=C+c(1,1,.86)*(.75*np.exp(-(r/.085)**2))[...,None]
# ışık halkaları: orta yuvarlak yayları gibi ince, eksik çemberler
hal=np.zeros((H,W),np.float32); cx,cy=int((lx/asp+.5)*W),int((.5-ly)*H)
for q,kl,a0,a1,g in[(.33,5,205,345,.9),(.42,2,190,372,.55),(.50,9,300,392,.55),(.585,2,215,405,.42),(.70,3.5,318,412,.5),(.83,2,300,420,.33),(.98,6,328,408,.33),(1.16,2,318,420,.25),(1.38,3,330,412,.2)]:
    t=np.clip((kl*k*.5+.5-np.abs(r-q)*H),0,1)
    an=(np.degrees(np.arctan2(yy-cy,xx-cx))-a0)%360/(a1-a0); hal+=t*g*(an<1)*np.clip(np.minimum(an,1-an)*5,0,1)
ren=np.clip((X+.35)/1.3,0,1)[...,None]; HC=hal[...,None]*(LIM*(1-ren)+c(.05,.75,.95)*ren)*.55; HC=HC+cv2.GaussianBlur(HC,(0,0),10*k)*.9; C=C+HC*(.45+.8*pus[...,None])
# huzmeler
an=np.arctan2(Y-ly,X-lx); hz=sum(g*np.exp(-((an-a)/s)**2) for a,s,g in[(-.10,.05,.8),(.06,.018,1),(.21,.07,.6),(-.32,.03,.7),(.43,.03,.6),(2.6,.06,.4),(2.95,.03,.5)]); C=C+(LIM*.35+ZUM*.8)*(hz*.10*np.exp(-r*.9)*np.clip(r*3.2-.4,0,1)*(.35+.9*pus))[...,None]
def lin(i): return np.where(i<.04045,i/12.92,((i+.055)/1.055)**2.4)
# oyuncu
p=cv2.imread(kp,-1); st=np.where(p[...,3].max(1)>20)[0][0]; p=p[st:].astype(np.float32)/255; h2=int(H*1.18); w2=int(h2*p.shape[1]/p.shape[0]); a=p[...,3:]; pm=np.dstack([lin(p[...,2::-1])*a,a]).astype(np.float32); pm=cv2.resize(pm,(w2,h2),interpolation=cv2.INTER_AREA)
x0=int((lx/asp+.5)*W-w2*.455); y0=int(H*.105); L=np.zeros((H,W,4),np.float32); ya=min(H,y0+h2)-y0; xa=max(0,x0); L[y0:y0+ya,xa:min(W,x0+w2)]=pm[:ya,xa-x0:min(W,x0+w2)-x0]
al=np.clip(L[...,3:],0,1); sis=cv2.GaussianBlur(C,(0,0),30*k); ic=cv2.GaussianBlur(al[...,0],(0,0),7*k)[...,None]   # ışığın siluetin kenarına sarması
ayak=np.clip((yy/H-.72)/.28,0,1)[...,None]; P_=L[...,:3]*1.35+al*sis*(.16+.42*np.clip(1-ic,0,1)*1.5); P_=P_*(1-ayak*.85)+al*sis*ayak*.35; C=C*(1-al)+P_
# ışıltılı kâğıt ve toz
T=np.zeros((H,W,3),np.float32); B=np.zeros_like(T)
for i in range(330):
    x,y=R.uniform(-asp/2,asp/2),R.uniform(-.5,.5); d=np.hypot(x-lx,y-ly); g=(.25+1.6*np.exp(-d*1.8))*R.uniform(.15,1); co=[LIM,c(1,1,.9),c(.1,.85,1)][R.choice(3,p=[.5,.25,.25])]*g; px,py=(x/asp+.5)*W,(.5-y)*H
    if i%9==0: s=R.uniform(12,34)*k; cv2.circle(B,(int(px),int(py)),int(s),tuple(map(float,co*.05)),-1,cv2.LINE_AA)
    elif i%3==0:
        s=R.uniform(4,10)*k; e=R.uniform(.25,1); th=R.uniform(0,np.pi); u=np.array([np.cos(th),np.sin(th)]); v=np.array([-u[1],u[0]])*e*.55; q=np.array([[px,py]+u*s+v*s,[px,py]+u*s-v*s,[px,py]-u*s-v*s,[px,py]-u*s+v*s]); cv2.fillConvexPoly(T,(q*16).astype(np.int32),tuple(map(float,co*.42)),cv2.LINE_AA,4)
    else: cv2.circle(T,(int(px*16),int(py*16)),int(R.uniform(.8,2.2)*k*16),tuple(map(float,co*.8)),-1,cv2.LINE_AA,4)
C=C+cv2.GaussianBlur(T,(0,0),.8*k)+cv2.GaussianBlur(B,(0,0),2*k)
q=cv2.resize(C,(W//4,H//4),interpolation=cv2.INTER_AREA).astype(np.float32); b=np.maximum(q-.42,0); C=C+cv2.resize(sum(cv2.GaussianBlur(b,(0,0),s*k)*g for s,g in[(5,.25),(20,.2),(70,.2)]),(W,H),interpolation=cv2.INTER_CUBIC)
C=C*(1-.60*np.clip((np.sqrt(X*X*.42+Y*Y*1.2)-.32)/.75,0,1)**1.2)[...,None]
C=C*(1.05); C=np.clip(C*(2.51*C+.03)/(C*(2.43*C+.59)+.14),0,1); C=np.where(C<.0031308,C*12.92,1.055*np.power(np.maximum(C,1e-8),1/2.4)-.055)
cv2.imwrite(out,np.clip(C*255+R.normal(0,1.0,(H,W,1))+R.random((H,W,3))-.5,0,255).astype(np.uint8)[:,:,::-1],[1,94])
