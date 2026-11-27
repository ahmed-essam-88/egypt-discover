from PIL import Image, ImageDraw, ImageFilter
import math,os
S=1024
NAVY=(11,31,58); GOLD=(201,162,39); GOLD2=(236,201,92); SAND=(243,230,207)
img=Image.new('RGB',(S,S),NAVY); d=ImageDraw.Draw(img)
# background radial glow
glow=Image.new('RGB',(S,S),NAVY); g=ImageDraw.Draw(glow)
for r in range(520,0,-8):
    t=r/520; c=tuple(int(NAVY[i]*(t)+ (30,60,105)[i]*(1-t)) for i in range(3)); g.ellipse((S/2-r,S*0.42-r,S/2+r,S*0.42+r),fill=c)
img=glow; d=ImageDraw.Draw(img)
# sun disc
d.ellipse((S/2-190,330-190,S/2+190,330+190),fill=GOLD2)
d.ellipse((S/2-150,330-150,S/2+150,330+150),fill=GOLD)
# pyramids
d.polygon([(130,760),(430,420),(730,760)],fill=SAND)
d.polygon([(430,420),(730,760),(520,760)],fill=(214,196,160))
d.polygon([(480,760),(720,520),(960,760)],fill=(232,214,176))
d.polygon([(720,520),(960,760),(790,760)],fill=(196,176,138))
d.polygon([(560,760),(740,600),(920,760)],fill=(0,0,0,0)) if False else None
# nile waves
for i,y in enumerate((800,860,920)):
    pts=[(x,y+math.sin((x/80)+i)*14) for x in range(60,S-59,8)]
    d.line(pts,fill=GOLD if i%2==0 else GOLD2,width=18,joint='curve')
# gold ring
d.rounded_rectangle((36,36,S-36,S-36),radius=150,outline=GOLD,width=10)
img.save('assets/icon/icon.png')
sizes={'mdpi':48,'hdpi':72,'xhdpi':96,'xxhdpi':144,'xxxhdpi':192}
for k,v in sizes.items():
    p=f'android/app/src/main/res/mipmap-{k}'; os.makedirs(p,exist_ok=True)
    img.resize((v,v),Image.LANCZOS).save(p+'/ic_launcher.png')
img.resize((512,512),Image.LANCZOS).save('/downloads/egypt_discover_icon.png')
