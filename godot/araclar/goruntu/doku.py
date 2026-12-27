# assets/goruntu dokuları: seyirci atlası (sey_*), çim (cim.c), beton ayrıntısı, gökyüzü (Poly Haven, CC0; yalnız üst yarı)
import numpy as np,cv2,sys
C='assets/goruntu/'; PH='/tmp/ph/'
A=np.zeros((1120,768,4),np.float32); B=np.zeros((1120,768,4),np.float32)
def oku(t,g): return cv2.imread(f'/tmp/sey_{t}_{g}.png',-1).astype(np.float32)/255
for t in range(7):
    r,m,n=oku(t,0),oku(t,1),oku(t,2)
    if t==0:
        for d,k in((r,0),(m,1),(n,2)): d[:,:384]=oku(5,k)[:,:384]
    H,W=r.shape[:2]; yy,xx=np.mgrid[0:H,0:W]; ym=2.33-yy/H*2.4; xm=((xx%192)-96)/192*1.44; p=xx//192
    bel=np.where(p<2,.62,.98); bac=(ym<bel)&(np.abs(xm)<np.where(p<2,.26,.20))&(r[...,3]>.05)&(m[...,0]>.4*1)&(m[...,2]<.4)   # BGR: mavi=0 → ten bölgesi (alt gövde) pantolon olur
    m[bac]=[0,1,0,1]; gri=np.full(3,.78); r[bac,:3]=gri; r[(m[...,1]>.5)&(r[...,3]>.05),:3]*=.95
    a=r[...,3:]; 
    ic=cv2.erode((a[...,0]>.5).astype(np.uint8),np.ones((3,3)))
    dol=cv2.inpaint((np.clip(r[...,:3],0,1)*255).astype(np.uint8),1-ic,5,cv2.INPAINT_TELEA).astype(np.float32)/255; nd=cv2.inpaint((np.clip(n[...,:3],0,1)*255).astype(np.uint8),1-ic,5,cv2.INPAINT_TELEA).astype(np.float32)/255; _,lb=cv2.distanceTransformWithLabels(1-ic,cv2.DIST_L2,5,labelType=cv2.DIST_LABEL_PIXEL)   # boş alan en yakın dolu pikselin değerini alır: uzak mip'lerde renk ağarmaz
    en=np.zeros(lb.max()+1,np.int64); iy,ix=np.nonzero(ic); en[lb[iy,ix]]=iy*W+ix; nk=en[lb]; dol=np.clip(r[...,:3],0,1).reshape(-1,3)[nk]; nd=n[...,:3].reshape(-1,3)[nk]; md=m[...,:3].reshape(-1,3)[nk]
    kc=lambda i:cv2.resize(i,(768,160),interpolation=cv2.INTER_AREA)
    A[t*160:t*160+160]=np.dstack([kc(dol),kc(a[...,0])]); B[t*160:t*160+160]=np.dstack([kc(nd[...,2]),kc(md[...,1]),kc(md[...,2]),kc(nd[...,1])])   # BGRA: B=nx G=pantolon R=forma A=ny
cv2.imwrite(C+'seyirci.png',np.clip(A*255,0,255).astype(np.uint8)); cv2.imwrite(C+'seyirci_b.png',np.clip(B*255,0,255).astype(np.uint8))
cv2.imwrite(C+'cim.png',cv2.imread(PH+'cim.png',-1))
g=lambda f:cv2.resize(cv2.imread(PH+f).astype(np.float32)/255,(512,512),interpolation=cv2.INTER_AREA)
d,n,r=g('brushed_concrete_03_diff.jpg').mean(2),g('brushed_concrete_03_nor_gl.jpg'),g('brushed_concrete_03_rough.jpg').mean(2)
cv2.imwrite(C+'beton.png',np.clip(np.dstack([n[...,1],n[...,2],np.clip(d/d.mean()*.5,0,1),r])*255,0,255).astype(np.uint8))   # R ton, G nx, B ny, A pürüz
b=g('bi_stretch_nor_gl.jpg'); cv2.imwrite(C+'kumas.png',np.clip(b*255,0,255).astype(np.uint8))
for ad,k in dict(gunduz='kloofendal_48d_partly_cloudy_puresky',aksam='belfast_sunset_puresky',gece='kloppenheim_02_puresky',kapali='kloofendal_overcast_puresky',yagmur='overcast_soil_puresky').items():
    i=cv2.imread(PH+k+'.hdr',-1); h=i.shape[0]//2; i=i[:h]; L=i@np.array([.0722,.7152,.2126],np.float32); y,x=np.unravel_index(cv2.GaussianBlur(L,(0,0),6).argmax(),L.shape)
    el=90-(y+.5)/h*90; az=(x+.5)/i.shape[1]*360; s=np.sin(np.radians(90-(np.arange(h)+.5)/h*90)); w=np.cos(np.radians(90-(np.arange(h)+.5)/h*90))
    q=np.minimum(i,12*np.median(L)+4); E=(q.mean(1)*(s*w)[:,None]).sum(0)/(s*w).sum(); print(ad,'gunes az %.0f yuk %.0f'%(az,el),'ort RGB',E[::-1].round(3)); cv2.imwrite(C+f'gok_{ad}.hdr',cv2.resize(q,(1536,384),interpolation=cv2.INTER_AREA))
