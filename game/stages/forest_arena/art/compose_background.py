from PIL import Image, ImageDraw, ImageFilter, ImageEnhance
import random
W,H=1600,900
import os
# Recompõe as camadas do fundo a partir dos sprites-fonte licenciados em
# art/source/ (GDQuest, Drummyfish, Kenney — CC0; docs/ASSET_LICENSES.md).
# Uso: python3 compose_background.py  (requer Pillow; fora do export)
BASE=os.path.dirname(os.path.abspath(__file__))
SRC=os.path.join(BASE,"source")+"/"
GD=SRC
def load(p): return Image.open(p).convert('RGBA')
def tint(im,color,sat=1.0,alpha=1.0):
    im=im.copy()
    if sat!=1.0:
        rgb=ImageEnhance.Color(im.convert('RGB')).enhance(sat)
        im=Image.merge('RGBA',(*rgb.split(),im.split()[3]))
    r,g,b,a=im.split()
    r=r.point(lambda v:int(v*color[0])); g=g.point(lambda v:int(v*color[1])); b=b.point(lambda v:int(v*color[2]))
    if alpha!=1.0: a=a.point(lambda v:int(v*alpha))
    return Image.merge('RGBA',(r,g,b,a))
def paste(base,im,x,y,w=None,flip=False,blur=0):
    if flip: im=im.transpose(Image.FLIP_LEFT_RIGHT)
    if w: im=im.resize((w,int(im.height*w/im.width)),Image.LANCZOS)
    if blur: im=im.filter(ImageFilter.GaussianBlur(blur))
    base.alpha_composite(im,(int(x-im.width/2),int(y-im.height)))
def hue_shift(im,shift):
    hsv=im.convert('RGB').convert('HSV'); h,s,v=hsv.split()
    h=h.point(lambda p:int((p+shift)%256))
    rgb=Image.merge('HSV',(h,s,v)).convert('RGB')
    return Image.merge('RGBA',(*rgb.split(),im.split()[3]))
rng=random.Random(11)
# FAR: sky + moon + clouds + distant canopy + ruins
far=Image.new('RGBA',(W,H))
stops=[(0,(16,12,48)),(0.32,(36,26,77)),(0.52,(82,45,112)),(0.68,(150,66,104)),(0.80,(216,108,82)),(0.92,(120,62,72)),(1.0,(52,36,58))]
px=far.load()
for y in range(H):
    t=y/H
    for i in range(len(stops)-1):
        if stops[i][0]<=t<=stops[i+1][0]:
            f=(t-stops[i][0])/(stops[i+1][0]-stops[i][0])
            c=tuple(int(stops[i][1][k]+(stops[i+1][1][k]-stops[i][1][k])*f) for k in range(3)); break
    for x in range(W): px[x,y]=(*c,255)
glow=Image.new('RGBA',(W,H),(0,0,0,0)); gd=ImageDraw.Draw(glow)
for r,a in [(170,18),(125,26),(92,36)]:
    gd.ellipse([1180-r,150-r,1180+r,150+r],fill=(255,238,196,a))
far.alpha_composite(glow.filter(ImageFilter.GaussianBlur(30)))
paste(far,tint(load(SRC+"lua.png"),(1.0,0.94,0.80)),1180,212,124)
stars=Image.new('RGBA',(W,H),(0,0,0,0)); sd=ImageDraw.Draw(stars)
for i in range(190):
    x,y=rng.uniform(0,W),rng.uniform(0,H*0.6); r=rng.uniform(0.7,2.2)
    sd.ellipse([x-r,y-r,x+r,y+r],fill=(255,250,235,int(rng.uniform(70,210))))
far.alpha_composite(stars)
for (x,y,w,f) in [(330,168,300,False),(760,120,230,True),(1420,250,280,False)]:
    paste(far,tint(load(SRC+"nuvem.png"),(0.42,0.34,0.62),0.65,0.45),x,y,w,f,2.0)
leaves2=load(GD+"folhas_2.png"); leaves1=load(GD+"folhas_1.png")
for x in range(-80,W+180,190):
    paste(far,tint(leaves2,(0.15,0.20,0.40),0.5),x+rng.uniform(-25,25),748,rng.randint(300,400),rng.random()<.5,3.0)
for (x,y,w,f) in [(170,735,135,False),(1435,738,150,True),(455,728,85,False),(1150,726,82,True)]:
    paste(far,tint(load(SRC+"torre.png"),(0.34,0.30,0.56),0.5,0.96),x,y,w,f,1.2)
paste(far,tint(load(SRC+"castelo.png"),(0.36,0.32,0.58),0.5,0.96),800,730,210,False,1.4)
# MID: ground + trees + bushes
mid=Image.new('RGBA',(W,H),(0,0,0,0))
ground=Image.new('RGBA',(W,205),(14,38,27,255))
grass_tex=tint(load(SRC+"grama.png"),(0.30,0.50,0.34),0.75)
for x in range(0,W,128):
    for yy in range(0,205,128): ground.alpha_composite(grass_tex,(x,yy))
ground=ground.filter(ImageFilter.GaussianBlur(1.4))
ov=Image.new('RGBA',(W,205),(0,0,0,0)); od=ImageDraw.Draw(ov)
for y in range(205): od.line([(0,y),(W,y)],fill=(6,16,13,int(170*y/205)))
od.line([(0,0),(W,0)],fill=(140,220,150,120),width=3)
ground.alpha_composite(ov)
mid.alpha_composite(ground,(0,H-205))
paste(mid,tint(load(GD+"clareira.png"),(0.58,0.52,0.52),0.7,0.92),800,912,1020,False,0.8)
trunk=load(GD+"tronco.png")
for (x,s,f) in [(105,1.0,False),(315,0.74,True),(1495,1.05,True),(1290,0.76,False)]:
    paste(mid,tint(trunk,(0.50,0.38,0.44),0.75),x,800,int(175*s),f)
    paste(mid,tint(leaves2,(0.24,0.52,0.44),0.85),x,452,int(500*s),f)
    paste(mid,tint(leaves1,(0.28,0.58,0.47),0.9),x+(55 if not f else -55),522,int(340*s),not f)
for (x,y,w,f) in [(225,838,400,False),(1380,842,420,True),(540,850,280,True),(1075,850,280,False)]:
    paste(mid,tint(leaves1,(0.25,0.56,0.43),0.9),x,y,w,f)
# NEAR: mushrooms + grass + corner frame
near=Image.new('RGBA',(W,H),(0,0,0,0))
mush=load(SRC+"cogumelo_vermelho.png")
paste(near,tint(mush,(0.96,0.88,0.88),0.92),200,888,265)
paste(near,tint(hue_shift(mush,148),(0.92,0.88,1.0),0.9),1405,892,285,True)
paste(near,tint(load(SRC+"cogumelo_marrom.png"),(0.95,0.9,0.9),0.9),455,890,135)
paste(near,tint(hue_shift(mush,148),(0.92,0.88,1.0),0.9),1155,892,125,True)
for i,x in enumerate(range(-30,W+70,88)):
    g=load(SRC+f"grama_silhueta_{i%14:02d}.png")
    paste(near,tint(g,(0.09,0.27,0.20),0.8,0.96),x+rng.uniform(-14,14),908,rng.randint(110,175),rng.random()<.5)
paste(near,tint(leaves2,(0.12,0.30,0.30),0.8,0.97),40,175,470)
paste(near,tint(leaves2,(0.12,0.30,0.30),0.8,0.97),1565,170,490,True)
# mist overlay (separate, blurred)
mist=Image.new('RGBA',(W,H),(0,0,0,0)); md=ImageDraw.Draw(mist)
for i in range(7):
    x=110+i*235; y=775+(i%3)*30
    md.ellipse([x-200,y-24,x+200,y+24],fill=(185,235,215,26))
mist=mist.filter(ImageFilter.GaussianBlur(18))
img=far.copy(); img.alpha_composite(mid); img.alpha_composite(mist); img.alpha_composite(near)
vig=Image.new('L',(W,H),0); vd=ImageDraw.Draw(vig)
vd.ellipse([-W*0.28,-H*0.38,W*1.28,H*1.28],fill=255)
vig=vig.filter(ImageFilter.GaussianBlur(170))
black=Image.new('RGBA',(W,H),(8,5,24,255))
img=Image.composite(img,Image.blend(img,black,0.42),vig)
for layer,name in [(far,'fundo_longe.png'),(mid,'fundo_meio.png'),(near,'fundo_perto.png')]:
    layer.resize((1440,810),Image.LANCZOS).save(os.path.join(BASE,name),optimize=True)
    print(name)
