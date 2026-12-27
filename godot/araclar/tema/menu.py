# MENÜ TEMASI: falsolu bir vuruşun izi. Sol altta incecik başlayıp sağa doğru açılan, ışığı geçiren kavisli şeritler; ortası boş ve koyu. menu.py W H cikti
import sys,numpy as np,cv2
W,H,out=int(sys.argv[1]),int(sys.argv[2]),sys.argv[3]; R=np.random.default_rng(4); S=2; w,h=W*S,H*S; asp=W/H
yy,xx=np.mgrid[0:h,0:w].astype(np.float32); X=((xx+.5)/w-.5)*asp; Y=.5-(yy+.5)/h
c=lambda *v:np.array(v,np.float32)
Z=c(.0042,.0088,.0165); C=np.empty((h,w,3),np.float32); C[:]=Z; C*=(1+.35*np.exp(-(X**2*.35+Y**2*1.4)*2))[...,None]
def ss(a,b,x): x=np.clip((x-a)/(b-a),0,1); return x*x*(3-2*x)
MX,MY=-.36,1.06; dx,dy=X-MX,Y-MY; r=np.sqrt(dx*dx+dy*dy); an=np.degrees(np.arctan2(dy,dx))   # -115 sol alt … 0 sağ
def serit(C,q0,q1,gen,a0,faz,burgu,k0,k1,yog):
    t=np.clip((an-a0)/(2-a0),0,1.25); ac=t**1.25                     # vuruştan uzaklaştıkça açılır
    mer=1.375+q0*.10+(q1-.02)*ac+.012*np.sin(t*5+faz); g=np.maximum(gen*ac**.9,1e-4)*(.80+.20*np.sin(t*4.2+faz*1.7)); u=(r-mer)/g; px=1.5/h/g
    m=(1-ss(1-px,1+px,np.abs(u)))*ss(0,.05,t); d=u*1.15+burgu*t+faz
    isik=.16+.84*(.5+.5*np.sin(d*1.5))**1.8; w=ss(.05,1.0,t)[...,None]; ren=k0*(1-w)+k1*w
    e=(1-np.abs(u))*g; ken=np.exp(-(e/.0013)**2)*.75*ss(-.2,1,np.sin(d*.8+1))+np.exp(-e/.012)*.10
    gol=np.exp(-np.maximum(np.abs(u)-1,0)*g/.030)*(1-m)*.38*ss(.1,.5,t); C=C*(1-gol[...,None]*yog)
    a=(m*yog)[...,None]; return C*(1-a*.82)+(ren*isik[...,None]+(ren*1.1+.012)*ken[...,None])*a
ZUM,TUR,LAC,LIM,GEC=c(.008,.150,.085),c(.005,.105,.150),c(.010,.036,.120),c(.120,.300,.035),c(.012,.020,.070)
YG=1.3; ZUM,TUR,LAC,LIM,GEC=[q*YG for q in (ZUM,TUR,LAC,LIM,GEC)]
for z in [(.0,.36,.20,-116,.3,1.6,GEC,LAC,.80),(.0,.10,.17,-118,1.9,2.2,LAC,TUR,.85),(.0,.27,.10,-114,.9,2.8,TUR,ZUM,.90),(.0,-.10,.11,-119,2.6,1.9,LAC,ZUM,.85),(.0,.02,.062,-117,.2,3.0,ZUM,TUR,.92),(.0,-.045,.020,-120,1.2,2.0,LIM,ZUM,.95),(.0,.165,.013,-118,.4,2.4,LIM,TUR,.80)]: C=serit(C,*z)
# izin başladığı yerde yumuşak ışık
bx,by=MX+1.375*np.cos(np.radians(-113)),MY+1.375*np.sin(np.radians(-113)); C=C+c(.05,.16,.05)*(np.exp(-np.hypot(X-bx,Y-by)/.05)*.28)[...,None]
C=cv2.resize(C,(W,H),interpolation=cv2.INTER_AREA); q=cv2.resize(C,(W//4,H//4),interpolation=cv2.INTER_AREA); C=C+cv2.resize(cv2.GaussianBlur(np.maximum(q-.05,0),(0,0),30*H/1440),(W,H),interpolation=cv2.INTER_CUBIC)*.35
C=np.clip(C,0,1); C=np.where(C<.0031308,C*12.92,1.055*np.power(np.maximum(C,1e-8),1/2.4)-.055)
cv2.imwrite(out,np.clip(C*255+R.normal(0,.6,(H,W,1))+R.random((H,W,3))-.5,0,255).astype(np.uint8)[:,:,::-1],[1,95])
