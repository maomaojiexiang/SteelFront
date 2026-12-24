# which items differ between two pack versions; the two small icon atlases of the second are saved for a look
import sys,os,tempfile,collections
sys.dont_write_bytecode=True
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__))); from fbmod import Mod
def load(p):
    m=Mod(p); return {t.key():(m.payload(t),tuple(sorted(t.bundles))) for t in m.items if t.type!=0}
a,b=load(sys.argv[1]),load(sys.argv[2])
print('CMP',len(a),len(b),'only one side',sorted(set(a)^set(b))[:5])
for k in sorted(a):
    if k in b and a[k]!=b[k]: print('CMP differs',k,len(a[k][0]),len(b[k][0]),'BUNDLES' if a[k][1]!=b[k][1] else '')
o=os.path.join(tempfile.gettempdir(),'steel-ty')
for k in b:
    for g in('a896eabe-917b-c940-6c3b-52a736ef1631','61e026ba-7c56-120c-326a-c3b9f5014d9b'):
        if g in k[1]:
            for n,q in(('old',a),('new',b)): open(os.path.join(o,g+'.'+n),'wb').write(q[k][0])
