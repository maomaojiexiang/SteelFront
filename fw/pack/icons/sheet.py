from dec import *; from PIL import ImageFont
F=lambda s:ImageFont.truetype('/System/Library/Fonts/STHeiti Medium.ttc',s)
C=['TigerE','T3485','T3457','IVF1','IVJ'];Z=['虎E','T-34-85','T-34-57','四号 F1','四号 J（标准）']
def get(n,k,new):
    import os
    p='new/%s-%s.png'%(n,k)
    if new and os.path.exists(p): return Image.open(p)
    return tex({'Deploy':'ui/textures/deploy/vehicles/tank-%s'%n.lower(),'HUD':'ui/textures/icons/hudicons/vehicles/'+n.lower(),'Package':'ui/textures/icons/hudicons/vehiclepackages/'+('tiger-e' if n=='TigerE' else n.lower())}[k])[0]
S=Image.new('RGBA',(1560,1210),(48,54,62,255));d=ImageDraw.Draw(S)
for i,z in enumerate(Z): d.text((130+i*284,10),z,font=F(20),fill='white')
y=44
for t,new in (('现在',0),('改后',1)):
    for k,l in (('Deploy','部署栏'),('HUD','HUD 大图'),('Package','套件图')):
        h=128 if k=='Deploy' else 68
        d.text((10,y+h//2-20),t+'\n'+l,font=F(18),fill='white')
        for i,n in enumerate(C):
            im=get(n,k,new); im=im.resize((256,128),Image.LANCZOS) if k=='Deploy' else im
            x=130+i*284; d.rectangle((x,y,x+im.width,y+im.height),fill=(80,88,98,255)); S.alpha_composite(im,(x,y))
            if k=='Deploy': d.line((x,y+116,x+256,y+116),fill=(255,200,0,255))
        y+=h+10
    y+=16
d.text((10,y),'涂装图（现在，还没改）：大小不一；T-34-57 的 4BO 绿是斜的',font=F(20),fill='white'); y+=34
for i,n in enumerate(('tigere_sand','t3485_native02','t3457_native02','ivf1_native01','ivj_native01','t3485_green','t3457_green')):
    im=tex('ui/textures/persistence/fancy/'+n)[0]; j={5:1,6:2}.get(i,i); x=130+j*284; yy=y+(74 if i>4 else 0)
    d.rectangle((x,yy,x+256,yy+64),fill=(80,88,98,255)); S.alpha_composite(im,(x,yy))
S.crop((0,0,1560,y+150)).convert('RGB').save('icon-compare.png')
