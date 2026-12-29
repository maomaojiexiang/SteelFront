"""every bundle that holds a file must also hold the mod's own files it refers to. usage: gaps110.py <mod> <deps.tsv>"""
import sys,os,collections
sys.dont_write_bytecode=True
H=os.path.dirname(os.path.abspath(__file__));sys.path.insert(0,os.path.join(os.path.dirname(H),'fw','pack'))
from fbmod import Mod
M=Mod(sys.argv[1]);T={}
for t in M.items:
    if t.type==1:T.setdefault(t.key()[1],set()).update(t.bundles)
O=collections.defaultdict(int)
for l in open(os.path.join(H,sys.argv[2]),encoding='utf-8-sig'):
    k,ad,d=l.rstrip('\r\n').split('\t');A=T.get(k,set())
    for q in d.split(';'):
        if q:
            m=len(A-T.get(q,set()))
            if m:O[('own' if ad=='1' else 'shared',k,q)]=m
print('GAPS',len(O),'shared',sum(k[0]=='shared' for k in O));open(os.path.join(H,sys.argv[2]+'.gaps'),'w').write('\n'.join(f'{k}\t{v}' for k,v in sorted(O.items())))
