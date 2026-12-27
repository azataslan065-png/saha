import sys,numpy as np,cv2
raw,W,H,out,mod=sys.argv[1],int(sys.argv[2]),int(sys.argv[3]),sys.argv[4],int(sys.argv[5])
I=np.fromfile(raw,np.float32).reshape(H,W,3)
q=cv2.resize(I,(W//4,H//4),interpolation=cv2.INTER_AREA); b=np.maximum(q-.35,0)
g=sum(cv2.GaussianBlur(b,(0,0),s*W/3200)*k for s,k in [(5,.35),(18,.25),(60,.22)]) if mod==0 else q*0
I=I+cv2.resize(g,(W,H),interpolation=cv2.INTER_CUBIC)
I=I*(1.15 if mod==0 else 1.25); a,bb,c,d,e=2.51,.03,2.43,.59,.14; I=np.clip(I*(a*I+bb)/(I*(c*I+d)+e),0,1) if mod==0 else np.clip(I,0,1)
I=np.where(I<.0031308,I*12.92,1.055*np.power(np.maximum(I,1e-8),1/2.4)-.055)
r=np.random.default_rng(3); n=r.normal(0,1,(H,W,1)).astype(np.float32); I=I*255+n*(1.1 if mod==0 else .7)+r.random((H,W,3))-.5
cv2.imwrite(out,np.clip(I,0,255).astype(np.uint8)[:,:,::-1],[cv2.IMWRITE_JPEG_QUALITY,94])
