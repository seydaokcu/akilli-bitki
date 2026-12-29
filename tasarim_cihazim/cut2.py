import sys, cv2, numpy as np
from PIL import Image
R=r'C:/Users/ŞEYDA OKCU/OneDrive/Masaüstü/bitki değişim/cihazım/Yeni klasör (2)/f341a04c-7dd0-4753-865e-73f3d9c64ec2.webp'
OUT=sys.argv[1]
img=np.array(Image.open(R).convert('RGB'))
def cut(box, inner, name, iters=10):
    x0,y0,x1,y1=box; crop=img[y0:y1,x0:x1].copy()
    mask=np.zeros(crop.shape[:2],np.uint8)
    ix0,iy0,ix1,iy1=[v-o for v,o in zip(inner,(x0,y0,x0,y0))]
    bg=np.zeros((1,65)); fg=np.zeros((1,65))
    cv2.grabCut(cv2.cvtColor(crop,cv2.COLOR_RGB2BGR),mask,(ix0,iy0,ix1-ix0,iy1-iy0),bg,fg,iters,cv2.GC_INIT_WITH_RECT)
    m=np.where((mask==1)|(mask==3),255,0).astype(np.uint8)
    n,lab,st,_=cv2.connectedComponentsWithStats(m)
    keep=np.zeros_like(m); areas=sorted([(st[i,4],i) for i in range(1,n)],reverse=True)
    for a,i in areas:
        if a>areas[0][0]*0.03: keep[lab==i]=255
    keep=cv2.morphologyEx(keep,cv2.MORPH_CLOSE,np.ones((5,5),np.uint8))
    ff=keep.copy(); h,w=ff.shape; mm=np.zeros((h+2,w+2),np.uint8); cv2.floodFill(ff,mm,(0,0),255); keep=keep|cv2.bitwise_not(ff)
    keep=cv2.erode(keep,np.ones((3,3),np.uint8)); alpha=cv2.GaussianBlur(keep,(5,5),0)
    rgba=np.dstack([crop,alpha]); ys,xs=np.where(alpha>10); rgba=rgba[ys.min():ys.max()+1, xs.min():xs.max()+1]
    Image.fromarray(rgba).save(OUT+'/'+name+'.png')
    Image.fromarray(rgba).save(OUT+'/'+name+'.webp','WEBP',quality=92,method=6)
cut((95,318,368,500),(102,324,362,494),'leafy_nem_kart')
cut((290,525,730,815),(298,532,722,808),'leafy_cihaz')
cut((780,318,922,492),(786,322,916,488),'kavanoz')
