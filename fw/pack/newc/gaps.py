"""every bundle that holds a file must also hold the pack's own files it refers to. usage: gaps.py <mod>"""
import sys,os
here=os.path.dirname(os.path.abspath(__file__));sys.path.insert(0,os.path.dirname(here));from fbmod import Mod
root=os.path.dirname(os.path.dirname(os.path.dirname(here)))
S={}
for l in open(os.path.join(here,'stockbund.tsv'),encoding='utf-8-sig'):
    n,b=l.rstrip('\n').split('\t');S[n]=b.split(';')
def h(n):
    x=5381
    for c in n.lower().encode(): x=((x*33)&0xffffffff)^c
    return x-(1<<32) if x>>31 else x
M=Mod(os.path.join(root,sys.argv[1]+'.fbmod'));T={}
for t in M.items:
    if t.key()[0]=='Ebx':T.setdefault(t.key()[1],set()).update(t.bundles)
car={}
for k,b in T.items():
    if k.startswith('gameplay/vehicles/') and len(b)==1 and k.split('/')[-1] in('il2m','il2n','ju87g2','ju87d5','custom_kugel','custom_zsu37'):
        for x in b:car[x]=k.split('/')[-1]
bad=0;OUT=[]
for l in open(os.path.join(here,'deps.tsv'),encoding='utf-8-sig'):
    k,ad,d=l.rstrip('\r\n').split('\t');A=set(T.get(k,()))
    for q in d.split(';'):
        if not q:continue
        m=[car.get(x,x) for x in A-T.get(q,set())]
        if m:bad+=1;OUT.append(' '.join(map(str,('GAP',k,'(own)' if ad=='1' else '(shared)','->',q,m))));print(OUT[-1])
print('cars',car);print('gaps',bad);s=[1 for l in OUT if '(shared)' in l];print('SHARED GAPS',len(s));sys.exit(bool(s))
