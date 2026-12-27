import sys,numpy as np,cv2
raw,W,H,out=sys.argv[1],int(sys.argv[2]),int(sys.argv[3]),sys.argv[4]
D=np.fromfile(raw,np.float32).reshape(H,W,7); B=D[...,:3].copy(); N=D[...,3:6].copy(); A=D[...,6].copy(); k=H/1440
yy,xx=np.mgrid[0:H,0:W].astype(np.float32); X=((xx+.5)/W-.5)*W/H; Y=.5-(yy+.5)/H; r=np.hypot(X+.27,Y-.035)
# ağın topa düşen gölgesi
M=np.float32([[1,0,-7*k],[0,1,9*k]]); g=cv2.GaussianBlur(cv2.warpAffine(A,M,(W,H)),(0,0),3.2*k); top=np.clip((.312-r)/.01,0,1); B*=(1-.62*g*top)[...,None]
# odak: topun çevresi keskin, uzaklaştıkça ağ yumuşar
NA=np.dstack([N,A]); l=[NA]+[cv2.GaussianBlur(NA,(0,0),s*k) for s in (2.2,5.5,11)]; t=np.clip((r-.42)/.95,0,1)*3; O=np.zeros_like(NA)
for i in range(4): O+=l[i]*np.clip(1-np.abs(t-i),0,1)[...,None]
C=B*(1-np.clip(O[...,3:],0,1))+O[...,:3]
# uçuşan çim, damla ve toz: ışıkta parlar
R=np.random.default_rng(21); P=np.zeros((H,W,3),np.float32)
for i in range(430):
    a=R.uniform(0,2*np.pi); d=.27+abs(R.normal(0,.24)); x=-.27+np.cos(a)*d*1.35; y=.035+np.sin(a)*d*.95; 
    if abs(x)>W/H/2 or abs(y)>.5: continue
    z=R.random(); bl=z>.93; rr=(R.uniform(.5,2.0) if not bl else R.uniform(9,30))*k; px,py=int((x*H/W+.5)*W),int((.5-y)*H)
    pw=(.9 if not bl else .035)*R.uniform(.25,1)*(.25+1.4*np.exp(-np.hypot(x-.17,y-.3)*2.2)); c=np.array([1,.74,.40]) if R.random()<.8 else np.array([.45,.65,1])
    L=0 if bl else R.uniform(0,15)*k; th=a+R.normal(0,.25)
    cv2.line(P,(px,py),(int(px+np.cos(th)*L),int(py-np.sin(th)*L)),tuple(float(q) for q in c*pw),max(1,int(rr)),cv2.LINE_AA) if not bl else cv2.circle(P,(px,py),int(rr),tuple(float(q) for q in c*pw),-1,cv2.LINE_AA)
C+=cv2.GaussianBlur(P,(0,0),.9*k)
# parlama
q=cv2.resize(C,(W//4,H//4),interpolation=cv2.INTER_AREA); b=np.maximum(q-.45,0); G=sum(cv2.GaussianBlur(b,(0,0),s*k)*w for s,w in [(4,.30),(16,.22),(55,.20)]); C+=cv2.resize(G,(W,H),interpolation=cv2.INTER_CUBIC)
C*=(1-.62*np.clip((np.sqrt(X*X*.5+Y*Y*1.3)-.30)/.75,0,1)**1.2)[...,None]; C*=(1-.45*np.clip((-Y-.27)/.23,0,1)*np.clip((X+.75)/.5,0,1))[...,None]
C*=1.12; C=np.clip(C*(2.51*C+.03)/(C*(2.43*C+.59)+.14),0,1); C=np.where(C<.0031308,C*12.92,1.055*np.power(np.maximum(C,1e-8),1/2.4)-.055)
C=C*255+R.normal(0,1.2,(H,W,1))+R.random((H,W,3))-.5; cv2.imwrite(out,np.clip(C,0,255).astype(np.uint8)[:,:,::-1],[1,94])
