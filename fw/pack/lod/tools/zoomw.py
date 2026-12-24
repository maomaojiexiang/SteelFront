import sys;a=sys.argv;OUTF,D,TX,ND,LV=a[1],a[2],a[3],a[4],[int(x) for x in a[5:]];sys.argv=['x',D,'m.res',TX,'x','x',ND]
import cmpw as c,numpy as np
from PIL import Image
full=c.load(D,0);tg=(full[0].reshape(-1,3).min(0)+full[0].reshape(-1,3).max(0))/2;R=[]
for d in((.62,.28,.73),(-.7,.35,-.62)):
    d=np.array(d)/np.linalg.norm(d);eye=tg+d*8;V=[c.shot(m,eye,tg,c.F0*.7,760,500,1)[0] for m in [full]+[c.load(D+'/'+ND,l) for l in LV]];R.append(np.hstack(V))
Image.fromarray(np.vstack(R).astype('u1')).save(OUTF,quality=88)
