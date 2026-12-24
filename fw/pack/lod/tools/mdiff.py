import sys,struct,uuid,json,hashlib
R=__import__('os').environ['STEEL_ROOT'];sys.dont_write_bytecode=True;sys.path.insert(0,R+r'\fw\pack')
from fbmod import *
M=[Mod(R+rf'\IS2\v{v}.fbmod') for v in(4428,4429)]
A=[{t.key():t for t in m.items if t.slot!=-1} for m in M]
P=lambda i,k:A[i][k].src.payload(A[i][k])
import os
o=os.environ['TEMP']+r'\steel-md';os.makedirs(o,exist_ok=True)
for res in('is2_mesh','is2_wreck_mesh'):
    for i in(0,1):open(o+f'\\{res}{i}.p','wb').write(P(i,('Res','gameplay/vehicles/custom_is2/'+res)))
S=[{k[1]:hashlib.sha1(P(i,k)).hexdigest() for k in A[i] if k[0]=='Chunk'} for i in(0,1)];json.dump(S,open(o+r'\sha.json','w'));print([len(x) for x in S])
