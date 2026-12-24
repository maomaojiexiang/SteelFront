# raw export of every car / wreck mesh (still packed) with a list
import sys,os,json,uuid,zipfile
sys.dont_write_bytecode=True;sys.path.insert(0,sys.argv[1]);import fbmod,struct
sys.setrecursionlimit(9999)
m=fbmod.Mod(sys.argv[2]);C={};R=[]
for t in m.items:
    if t.slot==-1:continue
    k=t.key()
    if k[0]=='Chunk':C[k[1].lower()]=t
    if k[0]=='Res' and k[1].endswith('_mesh'):R.append(t)
z=zipfile.ZipFile(sys.argv[3],'w');L=[]
for i,t in enumerate(R):
    n=t.key()[1];z.writestr('%d.res'%i,m.payload(t));L.append(dict(i=i,name=n,tail=t.tail.hex()));print(i,n,len(m.payload(t)))
for g,c in C.items():
    p=m.payload(c)
    if len(p)>1000:L.append(dict(guid=g,size=len(p),tail=c.tail.hex()))
json.dump(L,open(sys.argv[3]+'.json','w'))
import re
# chunks used by those meshes: find guid bytes in the unpacked start is not possible while packed -> the Mac side asks by guid
if len(sys.argv)>4:
    for g in open(sys.argv[4]).read().split():z.writestr(g+'.chunk',m.payload(C[g]))
z.close()
