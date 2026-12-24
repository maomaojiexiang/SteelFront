import sys;import skin;from skin import *
import inspect
src=inspect.getsource(skin.side).replace('(4.58-3.02)/2','(6.45-3.68)/2').replace("'antenna|flag'","'antenna|flag|shadow'");exec(src)
i=sys.argv[1]
if i=='1':
    pass
P2=P*JT/6.58;big=side('Native0'+i,P*2,10.13);im=place(big,P2,(bbox(big)[2]-bbox(big)[0])/(4*P*2));im.save(f'is2new/is2_native0{i}.png');print(i,bbox(im),im.size)
