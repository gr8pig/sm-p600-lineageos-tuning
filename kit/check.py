from PIL import Image,ImageChops
import re,zipfile,io,subprocess
z=zipfile.ZipFile('bootanimation.zip')
assert z.testzip()==None and all(m.compress_type==0 for m in z.infolist())
out=subprocess.Popen(['ffmpeg','-loglevel','error','-y','-f','rawvideo','-pix_fmt','rgb24','-s','1280x800','-r','24','-i','-','-vcodec','libx264','-threads','4','-crf','16','-pix_fmt','yuv420p','-movflags','+faststart','Boot.mp4'],stdin=subprocess.PIPE)
for p in ('part0','part1'):
    size=0;frames=[];blanks=[]
    for i,line in enumerate(z.read(p+'/trim.txt').decode().splitlines()):
        w,h,x,y=map(int,re.findall('[0-9]+',line))
        assert x+w<=2560 and y+h<=1600
        tile=Image.open(io.BytesIO(z.read(f'{p}/{i:04d}.png')))
        size+=tile.width*tile.height*4
        a=Image.new('RGB',(2560,1600));a.paste(tile.resize((w,h)),(x,y))
        if p=='part0' and i==0:assert ImageChops.difference(a,Image.open('logo.png')).getbbox() is None
        if not a.getbbox():blanks.append(i)
        b=a.resize((1280,800));out.stdin.write(b.tobytes())
        if p=='part1':frames.append(b)
    print(p,i+1,size//1048576,blanks)
for b in frames[:12]:out.stdin.write(b.tobytes())
out.stdin.close();assert out.wait()==0
a=Image.open('battery_scale.png');assert a.info['Frames']=='22' and a.height==a.width*22 and a.mode=='RGB'
