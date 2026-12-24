import numpy as np, sys
T=np.fromfile('T3457/converted/tris_for_rays.bin',np.float32).reshape(-1,3,3).astype(float); e=np.load('T3457/converted/esc.npy'); N=len(T)
a=np.linalg.norm(np.cross(T[:,1]-T[:,0],T[:,2]-T[:,0]),axis=1)/2
_,inv=np.unique(np.round(T.reshape(-1,3)/2e-4).astype(np.int64),axis=0,return_inverse=True); V=inv.reshape(-1,3)
par=np.arange(V.max()+1)
def find(x):
    r=x
    while par[r]!=r: r=par[r]
    while par[x]!=r: par[x],x=r,par[x]
    return r
for t in V:
    r0=find(t[0])
    for k in (1,2):
        r=find(t[k])
        if r!=r0: par[r]=r0
comp=np.array([find(v) for v in V[:,0]])
f,b=e[:,0].astype(float),e[:,1].astype(float)
vote=np.where((f==0)&(b>=1),-1,np.where((f>=1)&(b==0),1,0))*a*np.maximum(f,b)
cs={}
for c in np.unique(comp):
    m=comp==c; s_in=-vote[m][vote[m]<0].sum(); s_out=vote[m][vote[m]>0].sum(); cs[c]=(s_in,s_out,m.sum(),a[m].sum())
flipc=[c for c,(i,o,n,ar) in cs.items() if i>o*1.5 and i>0]
side=np.zeros(N,np.int8); side[np.isin(comp,flipc)]=1
print('components',len(cs),'flipped comps',len(flipc),'faces',side.sum(),'area %.2f'%a[side==1].sum())
# mixed components: report faces voting inward that are left unflipped
left=((vote<0)&(side==0)); print('inward votes left in kept comps',left.sum(),'area %.2f'%a[left].sum())
mix=sorted([(cs[c][0],cs[c][1],cs[c][2],T[comp==c].reshape(-1,3).mean(0).round(2)) for c in cs if cs[c][0]>0 and cs[c][1]>0],key=lambda r:-min(r[0],r[1]))[:12]
for r in mix: print('mixed in %.3f out %.3f n %d at'%r[:3],r[3])
big=sorted([(cs[c][3],cs[c][2],T[comp==c].reshape(-1,3).mean(0).round(2)) for c in flipc],key=lambda r:-r[0])[:15]
for r in big: print('flip area %.3f n %d at'%r[:2],r[2])
np.save('T3457/converted/sides.npy',side)
c0=max(cs,key=lambda c:cs[c][3]); m=np.where(comp==c0)[0]
fn=np.cross(T[:,1]-T[:,0],T[:,2]-T[:,0]); fn/=np.linalg.norm(fn,axis=1,keepdims=True)+1e-20; C=T.mean(1)
print('bbox',T[m].reshape(-1,3).min(0).round(2),T[m].reshape(-1,3).max(0).round(2))
for i in m[np.argsort(-a[m])[:10]]: print(C[i].round(2),fn[i].round(2),'esc',e[i],'area %.3f'%a[i])
print('first index',m.min(),'last',m.max())
