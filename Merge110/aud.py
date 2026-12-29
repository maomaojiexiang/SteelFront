import sys,os,glob,time,collections
sys.dont_write_bytecode=True
import numpy as np
R=os.environ['STEEL_ROOT'];sys.path.insert(0,R+r'\fw\pack')
from fbmod import *
ver,pack=sys.argv[1],sys.argv[2];Z=Mod(R+r'\Tarnopol\v'+ver+'.fbmod');T=[t for t in Z.items if t.type]
print('items',collections.Counter(t.key()[0] for t in T));print('not lowercase, no bundle list:',[(t.key()[0],t.name.decode()) for t in T if t.name!=t.name.lower() and not t.bundles][:30])
print('not lowercase, with bundle list:',sum(1 for t in T if t.name!=t.name.lower() and t.bundles))
S={bytes(t.sha1):t for t in T if t.key()[0]=='Ebx' and t.slot!=-1};K=np.array(sorted(int.from_bytes(s[:4],'little') for s in S),dtype=np.uint32);seen=set();t0=time.time()
P=os.environ['STEEL_GAME']+'\\ModData\\'+pack+'\\Patch'
F=sorted((f for f in glob.glob(P+r'\**\*',recursive=True) if f.lower().endswith(('.sb','.toc'))),key=lambda f:('frontend' not in f.lower() and 'valley' not in f.lower() and 'desert' not in f.lower(),os.path.getsize(f)));n=0
for f in F:
    if time.time()-t0>70 or len(seen)==len(S):break
    d=open(f,'rb').read();n+=1
    for o in range(4):
        a=np.frombuffer(d,dtype=np.uint32,offset=o,count=(len(d)-o)//4);i=np.minimum(np.searchsorted(K,a),len(K)-1)
        for x in np.nonzero(K[i]==a)[0]:
            s=d[o+int(x)*4:o+int(x)*4+20]
            if s in S:seen.add(s)
print('files read',n,'of',len(F),int(time.time()-t0),'s; ebx in mod',len(S),'found in pack',len(seen))
M=[S[s] for s in S if s not in seen];print('missing',len(M))
for t in M[:40]:print('  ',t.name.decode(),len(t.bundles))
