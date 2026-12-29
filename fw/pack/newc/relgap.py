"""座位面板漏带检查（只读）。用法: python relgap.py <mod.fbmod> [更多文件]"""
import sys,os,glob
here=os.path.dirname(os.path.abspath(__file__));sys.path.insert(0,os.path.dirname(here));from fbmod import Mod
root=os.path.dirname(os.path.dirname(os.path.dirname(here)))
def h(n):
    x=5381
    for c in n.lower().encode(): x=((x*33)&0xffffffff)^c
    return x-(1<<32) if x>>31 else x
R=set()
for l in open(os.path.join(here,'stockbund.tsv'),encoding='utf-8-sig'):
    n,b=l.rstrip('\n').split('\t')
    if n=='ui/hud/vehiclehud/vehiclehudroot':R={h(x) for x in b.split(';')}
F=sys.argv[1:]
for p in F:
    try:M=Mod(p)
    except Exception as e:print(p,'unreadable',e);continue
    T={}
    for t in M.items:
        if t.key()[0]=='Ebx':T.setdefault(t.key()[1],set()).update(t.bundles)
    A=T.get('ui/hud/vehiclehud/vehiclehudroot',set())|R
    v=[k for k in T if k.startswith('ui/hud/vehiclehud/vhud') and len(T[k]&R)>200]
    print(p,'| MB',os.path.getsize(p)>>20,'| root bundles',len(A),'|',{k.split('/')[-1]:len(A-T[k]) for k in v})
