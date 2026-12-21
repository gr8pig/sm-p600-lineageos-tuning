import os,shutil,zipfile,io,tarfile,random,math,numpy as np
from PIL import Image,ImageDraw,ImageFont,ImageFilter
Sd='/System/Library/Fonts/'
stops=[(1,.72,.80),(1,.80,.65),(1,.93,.65),(.70,.95,.75),(.65,.85,1),(.80,.72,1),(1,.72,.88)]
def grad(t):
    pos=np.linspace(0,1,len(stops)); t=np.asarray(t)
    return np.stack([np.interp(t,pos,[s[i] for s in stops]) for i in range(3)],-1)
tosave=lambda a:Image.fromarray((np.clip(a,0,1)*255).astype('uint8'))
ease=lambda x:x*x*(3-2*x); clamp=lambda x:max(0.,min(1.,x))
def splat(p,cx,cy,r,col,seed):
    r_=random.Random(seed); im=Image.new('RGBA',(W,H),(0,0,0,0)); d=ImageDraw.Draw(im)
    k=ease(clamp(p)); k=k*(1+0.12*math.sin(clamp(p)*math.pi))  # pop overshoot
    N=40; ph=[r_.uniform(0,6.28) for _ in range(3)]
    pts=[(cx+math.cos(2*math.pi*i/N)*r*k*(1+0.22*math.sin(3*2*math.pi*i/N+ph[0])+0.12*math.sin(5*2*math.pi*i/N+ph[1])),
          cy+math.sin(2*math.pi*i/N)*r*k*(1+0.22*math.sin(3*2*math.pi*i/N+ph[0])+0.12*math.sin(5*2*math.pi*i/N+ph[1]))) for i in range(N)]
    d.polygon(pts,fill=col+(235,))
    for q in range(7):
        a=r_.uniform(0,6.28); dist=r*r_.uniform(1.4,2.3)*clamp(p*1.3); rr=r*r_.uniform(.06,.2)*k
        d.ellipse([cx+math.cos(a)*dist-rr,cy+math.sin(a)*dist-rr,cx+math.cos(a)*dist+rr,cy+math.sin(a)*dist+rr],fill=col+(230,))
    return im
def stroke(p,x1,y1,x2,y2,bend,w,col,seed):
    r_=random.Random(seed); im=Image.new('RGBA',(W,H),(0,0,0,0)); d=ImageDraw.Draw(im)
    p=ease(clamp(p)); dx,dy=x2-x1,y2-y1; ln=math.hypot(dx,dy); nx,ny=-dy/ln,dx/ln
    for b in range(16):
        off=(b/15-.5)*w; sh=r_.uniform(.8,1.0); c=tuple(int(v*sh+ (255-v*sh)*0.0) for v in col)
        start=r_.uniform(0,.08); end=r_.uniform(.92,1.0)*p
        pts=[]
        for i in range(41):
            t=i/40
            if t<start or t>end: continue
            cx=x1+dx*t+nx*bend*math.sin(math.pi*t)+nx*off; cy=y1+dy*t+ny*bend*math.sin(math.pi*t)+ny*off
            pts.append((cx,cy))
        alpha=int(r_.uniform(150,235))
        if len(pts)>1: d.line(pts,fill=c+(alpha,),width=int(w/9)+2,joint='curve')
    return im
from PIL.PngImagePlugin import PngInfo
W,H=2560,1600
logo=Image.open('logo.png').convert('RGB')
assert logo.size==(W,H)
def smooth(t):return ease(clamp(t))
def ring(size,R,width,phase,level=None):
    y,x=np.mgrid[:size,:size]-(size-1)/2
    r=np.hypot(x,y)
    a=((np.arctan2(y,x)/math.tau+.25)%1)
    edge=np.clip(width/2+.5-abs(r-R),0,1)
    if level is None:
        t=(phase-a)%1
        color=grad(t)*(.10+.9*(1-t)**1.35)[...,None]
    else:
        color=grad(a)*np.clip((level-a)*R*6.28+.5,0,1)[...,None]
        color=np.maximum(color,[.13,.14,.18])
    return tosave(color*edge[...,None])
def charge():
    n=22; size=420
    data=np.zeros((size,n,size,3),dtype='uint8')
    for i in range(n):
        im=ring(size,182,16,0,1 if i==21 else max(.012,(i-.5)/20))
        d=ImageDraw.Draw(im)
        d.polygon([(218,81),(185,128),(207,128),(201,154),(235,109),(213,109)],fill=(255,223,174))
        data[:,i]=np.array(im)
    info=PngInfo();info.add_text('Frames',str(n))
    Image.fromarray(data.reshape(size*n,size,3)).save('battery_scale.png',pnginfo=info)
charge()
# Draw on a local canvas so the repeating part stays small on the Mali GPU.
W,H=1160,580
colors=[tuple(round(c*255) for c in s) for s in stops]
def paint(f):
    im=Image.new('RGBA',(W,H))
    for j,(x,y,r,k) in enumerate([(195,332,58,1),(914,428,45,4),(305,455,28,2),(994,295,39,6),(851,286,23,3),(146,449,25,5)]):
        p=(f-3-j*6)/10
        if p>0:im=Image.alpha_composite(im,splat(p,x,y,r,colors[k],18+j))
    for j,(a,b,c,d,bend,k) in enumerate([(332,330,805,302,-52,5),(273,383,872,365,45,0),(387,457,769,436,29,2)]):
        p=(f-9-j*10)/18
        if p>0:im=Image.alpha_composite(im,stroke(p,a,b,c,d,bend,44,colors[k],105+j))
    return im
def drops(f):
    im=Image.new('RGB',(1280,800))
    d=ImageDraw.Draw(im)
    def oval(x,y,r,h,c):
        if min(r,h)>.45:d.ellipse((x-r,y-h,x+r,y+h),fill=c)
    for j,(start,x,y,r,k) in enumerate([(0,254,530,250,0),(7,1032,365,286,4),(14,599,257,220,2),(22,83,115,143,5),(26,840,703,286,3),(32,1232,778,179,1),(39,468,750,182,6),(44,785,22,157,5)]):
        t=f-start
        if t<0:continue
        color=colors[k]
        rng=random.Random(83+j)
        if t<16:
            v=(t+1)/17
            cy=-90+(y+90)*v*v
            rd=r*.14
            oval(x,cy,rd,rd*(1+v*.75),color)
            oval(x-rd*.35,cy-rd*.55,rd*.19,rd*.36,(255,246,242))
            oval(x+3,cy-rd*2.35,rd*.31,rd*.48,color)
            oval(x-2,cy-rd*3.6,rd*.12,rd*.2,color)
            continue
        u=t-16
        b=clamp(u/16)
        scale=.15+.85*(1-(1-b)**3)+.09*math.sin(math.pi*b)
        p=clamp(u/26)
        phase=rng.random()*6
        lobes=[(rng.random()*math.tau,rng.uniform(.09,.34),rng.uniform(13,50)) for _ in range(13)]
        def shape(rad,shade):
            pts=[]
            for n in range(360):
                a=n*math.tau/360
                m=1+.088*math.sin(4*a+phase)+.055*math.sin(7*a-phase)
                m+=sum(h*math.exp(w*(math.cos(a-dir)-1)) for dir,h,w in lobes)*(.9-.4*b)
                pts.append((x+rad*m*math.cos(a),y+rad*m*math.sin(a)))
            d.polygon(pts,fill=shade)
        shape(r*scale,tuple(int(c*.86) for c in color))
        shape(r*scale*.96,color)
        for n in range(21):
            a=rng.random()*math.tau
            distance=r*rng.uniform(1.18,1.94)*(1-(1-p)**3)
            radius=r*rng.uniform(.012,.065)*(1-.25*p)
            oval(x+distance*math.cos(a),y+distance*math.sin(a)+50*p*p,radius,radius,color)
        if 0<u<22:
            rr=r*(.14+.68*p)
            d.arc((x-rr,y-rr,x+rr,y+rr),202,256,fill=tuple(int(c+(255-c)*.52) for c in color),width=max(1,int(7*(1-p))))
    # A black ink bloom clears the stage for the looping ring.
    if f>79:
        radius=1010*smooth((f-79)/27)
        pts=[]
        for i in range(400):
            a=i*math.tau/400
            r=radius*(1+.07*math.sin(5*a)+.035*math.cos(9*a))
            pts.append((640+r*math.cos(a),400+r*math.sin(a)))
        d.polygon(pts,fill='black')
    return im

def frame(f):
    base=Image.new('RGB',(2560,1600))
    if f<60:
        base=logo.copy()
        step=min(6,max(0,(f-9)//8))
        caret=[2144,2054,1910,1855,1711,1565,1395][step]
        draw=ImageDraw.Draw(base)
        if step:draw.rectangle((caret,520,2410,1110),fill='black')
        if f>=9:
            a=smooth((f-8)/4)*smooth((60-f)/4)
            draw.rounded_rectangle((caret-3,767,caret+3,954),3,fill=tuple(int(c*a) for c in colors[5]))
    elif f<120:
        # Tilt follows the slant of the script. Soften the tip of the erase.
        y,x=np.ogrid[550:1090,250:1395]
        t=clamp((f-64)/56)
        front=1420-1130*(.76*t+.24*ease(t))
        mask=Image.fromarray(np.uint8(255*np.clip((front-x-.36*(y-820))/48+.5,0,1)))
        base.paste(logo.crop((250,550,1395,1090)),(250,550),mask)
    if 110<=f<120:
        first=drops(f-110).resize(base.size)
        return Image.fromarray(np.maximum(np.asarray(base),np.asarray(first)))
    if 120<=f<222:
        im=drops(min(106,f-110))
        if f>=197:
            spin=ring(176,74,14,((f-180)%32)/32).resize((88,88))
            im.paste(spin.point(lambda v:v*smooth((f-197)/12)),(596,356))
        return im
    if f<120:return base
    f-=180
    if f>=30:
        fade=smooth((f-30)/12)
        im=ring(176,74,14,(f%32)/32).point(lambda v:v*fade)
        cy=round(800-166*smooth((f-42)/22))
        base.paste(im,(1192,cy-88))
    if 64<=f<136:
        art=paint(f-64)
        opacity=1-smooth((f-118)/17)
        if opacity<1:art.putalpha(art.getchannel('A').point(lambda a:a*opacity))
        base.paste(art,(700,510),art)
    return base
sheet=Image.new('RGB',(1536,640))
with zipfile.ZipFile('bootanimation.zip','w',zipfile.ZIP_STORED) as z:
    z.writestr('desc.txt','2560 1600 24\np 1 0 part0\np 0 0 part1\n')
    for p,start,end in [('part0',0,244),('part1',244,340)]:
        trims=[]
        for f in range(start,end):
            # Leave quiet time with the spinner between paint cycles.
            a=frame(f)
            if f in (0,35,91,191,290):
                j=(0,35,91,191,290).index(f)
                sheet.paste(a.resize((512,320)),(j%3*512,j//3*320))
            factor=2560//a.width
            x,y,r,b=a.getbbox() or (0,0,4,4)
            x=x//4*4;r=(r+3)//4*4
            trims.append(f'{(r-x)*factor}x{(b-y)*factor}+{x*factor}+{y*factor}\n')
            buf=io.BytesIO();tile=a.crop((x,y,r,b))
            if f>=244 and tile.width>480:tile=tile.resize((tile.width//2,tile.height//2))
            tile.save(buf,'PNG',compress_level=3)
            z.writestr(f'{p}/{f-start:04d}.png',buf.getvalue())
        z.writestr(p+'/trim.txt',''.join(trims))
a=Image.fromarray(np.asarray(Image.open('battery_scale.png'))[16::22])
d=ImageDraw.Draw(a);d.text((210,210),'78%',font=ImageFont.truetype(Sd+'Helvetica.ttc',76),anchor='mm',fill='white')
sheet.paste(a.resize((240,240)),(1160,360));sheet.save('preview.png')
