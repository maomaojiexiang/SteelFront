import sys,re,pickle;from ren import model,draw;from dec import *;import numpy as np
from PIL import Image,ImageDraw,ImageChops
def ringed(m,w,h,ppm,gap,right,ring,hub):
    T,W,tr,g0=m;road={k:v for k,v in W.items() if not re.search('drive|back|front|idler',k)};im=draw((T,{},tr,g0),w,h,ppm,gap,right);S=8;a=Image.new('L',(w*S,h*S),255);d=ImageDraw.Draw(a)
    z=T[...,2];mid=(z.min()+z.max())/2;s=1 if right else -1
    for zz,y,r,x in road.values():
        u,v=(w/2+s*(zz-mid)*ppm)*S,(h-gap-(y-g0)*ppm)*S;k=r*ppm*S*.97
        d.ellipse([u-k,v-k,u+k,v+k],fill=255,outline=0,width=round(ring*S));k=hub*S;d.ellipse([u-k,v-k,u+k,v+k],fill=0)
    im.putalpha(ImageChops.multiply(im.getchannel('A'),a.resize((w,h),Image.LANCZOS)));return im
JT=5.52;m=model('is2');k=JT/(m[2][1]-m[2][0]);print('track',m[2],'k',k,len(m[1]))
for n,a in {'Deploy':(128,64,15.07*k*.95,6,True,.8,.6),'HUD':(256,64,18.9*k,0,False,.9,.8),'Package':(256,64,18.9*k,0,True,.9,.8)}.items():
    im=ringed(m,*a);im.save(f'is2new/IS2-{n}.png');print(n,im.size,bbox(im),'gap',im.height-bbox(im)[3])
R="""      +##+      
       ##       
       ##       
 ##    ##    ## 
 ## +# ## #+ ## 
    ## ## ##    
 ## #  ##  # ## 
 ## # #### # ## 
    # #### #    
 ## # #### # ## 
 ## # #### # ## 
    #  ##  #    
 ## ##    ## ## 
 ## ######## ## 
    ########    
 ## +######+ ## """.split('\n')
A={' ':0,'+':160,'#':255};im=Image.new('RGBA',(16,16),(128,128,128,0))
for y,r in enumerate(R):
    assert len(r)==16,(y,len(r))
    for x,c in enumerate(r):im.putpixel((x,y),(128,128,128,A[c]))
im.save('is2new/IS2-tiny16.png')
