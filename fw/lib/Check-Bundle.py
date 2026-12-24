# usage: Check-Bundle.py <pack folder> <vehicle check.json> <chunkmap.tsv to write>
import pathlib,struct
import sys,json
root=pathlib.Path(sys.argv[1])/'Patch/Win32'
cfg=json.load(open(sys.argv[2]))
b=(root/'mpvehicles.sb').read_bytes()
t=(root/'mpvehicles.toc').read_bytes()
import uuid
def parse(i):
 def size():
  nonlocal i
  x=0;s=0
  while True:
   a=b[i];i+=1;x|=(a&127)<<s;s+=7
   if a<128:return x
 k=b[i];i+=1;name=''
 if k<128:
  j=b.index(0,i);name=b[i:j].decode();i=j+1
 k&=127
 if k in [1,2]:
  l=size();end=i+l;v=[] if k==1 else {}
  while i<end-1:
   key,val,i=parse(i)
   if k==1:v.append(val)
   else:v[key]=val
  i=end
 elif k in [7,19]:
  l=size();v=b[i:i+l];i+=l
  if k==7:v=v[:-1].decode()
 else:
  l={6:1,8:4,9:8,15:16,16:20}[k];v=b[i:i+l];i+=l
  if k<10:v=int.from_bytes(v,'little')
  elif k==15:v=str(uuid.UUID(bytes_le=v))
  else:v=v.hex()
 return name,v,i
def bundle(n):
 i=t.lower().index(n.encode()+b'\0');off=struct.unpack_from('<Q',t,t.index(b'offset\0',i)+7)[0]
 return parse(off)[1]
old=bundle(cfg['donor_bundle']);new=bundle(cfg['new_bundle'])
def info(row):
 return {x['id']:(x,y) for x,y in zip(row['chunks'],row['chunkMeta'],strict=True)}
a,c=info(old),info(new)
with open(sys.argv[3],'w') as f:
 for k,(x,y) in a.items():
  print(k,struct.unpack('<i',struct.pack('<I',y['h32']))[0],y['meta'].get('firstMip',-1),x.get('rangeStart',0),x.get('rangeEnd',0),sep='\t',file=f)
diff=[k for k,(x,y) in a.items() if k not in c or c[k][1]!=y or any(x.get(q,0)!=c[k][0].get(q,0) for q in ['logicalOffset','logicalSize','rangeStart','rangeEnd','sha1','size'])]
print('inherited',len(a),'mismatches',len(diff),'extra',len(c.keys()-a.keys()))
for k in c.keys()-a.keys():print(c[k][0]['logicalSize'],c[k][1])
assert not diff and len(c)==len(a)+cfg['extra_chunks'] and all(y['h32'] for x,y in c.values())
for key,source in cfg.get('native_chunks',{}).items():
 assert c[key]==info(bundle(source))[key], (key,source)
 print('verified native chunk', key, source)
assert sum(c[k][1]['meta'].get('firstMip')==2 for k in c.keys()-a.keys())==cfg['extra_firstmip2']
for h in cfg['must_h32_firstmip2']:assert any(y['h32']==h and y['meta'].get('firstMip')==2 for x,y in c.values())


