from PIL import Image, ImageDraw, ImageFilter, ImageChops
import math, random
rnd=random.Random(3)
im=Image.open('/tmp/d23/rohbild.png').convert('RGB')
W,H=im.size; cx=W/24; cy=H/13
def at(x,y): return ((x+4)*cx,(y+2)*cy)
base=im.copy()
snow=im.crop((640,120,700,160)).resize((1,1),Image.BOX).getpixel((0,0))
fill=Image.new('RGB',(W,H),snow)
n=Image.effect_noise((W//8,H//8),30).resize((W,H),Image.BICUBIC)
fill=Image.composite(fill.point(lambda v:min(255,v+6)),fill.point(lambda v:max(0,v-6)),n)
m=Image.new('L',(W,H),0); ImageDraw.Draw(m).rounded_rectangle((452,178,640,310),radius=30,fill=255)
keep=Image.new('L',(W,H),0); kd=ImageDraw.Draw(keep)
kd.rectangle((636,0,W,H),fill=255)
ix0,iy0=at(5,1); ix1,iy1=at(9,2)
kd.rectangle((ix0-6,0,ix1+8,iy1+14),fill=255)   # Insel mauerkrone samt Vorderkante bleibt
m=ImageChops.subtract(m,keep).filter(ImageFilter.GaussianBlur(7))
base=Image.composite(fill,base,m)
yc=at(0,3.5)[1]; half=cy*0.62
strip=im.crop((362,int(yc-half),452,int(yc+half)))
for px in range(440,640,80):
    sm=Image.new('L',strip.size,0); ImageDraw.Draw(sm).rectangle((8,0,strip.width-8,strip.height),fill=255)
    base.paste(strip,(px,int(yc-half)),sm.filter(ImageFilter.GaussianBlur(5)))
rechts=Image.new('L',(W,H),0); ImageDraw.Draw(rechts).rectangle((636,0,W,H),fill=255)
base=Image.composite(im,base,rechts.filter(ImageFilter.GaussianBlur(4)))
x0,y0=at(7,3); x1,y1=at(10,4)
mask=Image.new('L',(W,H),0); dm=ImageDraw.Draw(mask)
k=9
for i in range(k):
    t=i/(k-1); x=x0+(x1-x0)*t; ry=cy*(0.62+0.18*math.sin(t*math.pi)+rnd.uniform(-0.06,0.06)); rx=cx*0.62
    yy=yc+rnd.uniform(-0.08,0.08)*cy
    dm.ellipse((x-rx,yy-ry,x+rx,yy+ry),fill=255)
mask=mask.filter(ImageFilter.GaussianBlur(cy*0.12))
lit=ImageChops.subtract(mask,ImageChops.offset(mask,-4,-5))
top=ImageChops.subtract(mask,ImageChops.offset(mask,4,5))
out=Image.composite(Image.new('RGB',(W,H),(236,241,250)),base,mask.point(lambda v:int(v*0.93)))
out=Image.composite(Image.new('RGB',(W,H),(186,198,224)),out,lit.filter(ImageFilter.GaussianBlur(3)).point(lambda v:min(255,v*3)))
out=Image.composite(Image.new('RGB',(W,H),(252,253,255)),out,top.filter(ImageFilter.GaussianBlur(2)).point(lambda v:min(255,v*2)))
cs=ImageChops.subtract(ImageChops.offset(mask,5,9).filter(ImageFilter.GaussianBlur(6)),mask).point(lambda v:int(v*0.5))
out=Image.composite(Image.new('RGB',(W,H),(150,166,198)),out,cs)
out.save('/tmp/d23/rohbild-retusche.png')
out.crop((380,120,700,330)).resize((640,420)).save('/tmp/d23/ausschnitt.png')
