import json,struct,sys
import numpy as np
def load(fn):
  b=open(fn,'rb').read();L=struct.unpack_from('<I',b,12)[0];g=json.loads(b[20:20+L]);return b,L,g
def acc(b,L,g,i):
 a=g['accessors'][i];v=g['bufferViews'][a['bufferView']]
 dim={'SCALAR':1,'VEC3':3,'VEC4':4,'VEC2':2}[a['type']]
 return np.frombuffer(b,{5123:'<u2',5125:'<u4',5126:'<f4'}[a['componentType']],a['count']*dim,L+28+v.get('byteOffset',0)+a.get('byteOffset',0)).reshape(-1,dim)
def local(n):
  if 'matrix' in n: return np.array(n['matrix']).reshape(4,4).T
  M=np.eye(4)
  if 'scale' in n: M=np.diag(list(n['scale'])+[1])@M
  if 'rotation' in n:
    x,y,z,w=n['rotation'];R=np.array([[1-2*(y*y+z*z),2*(x*y-z*w),2*(x*z+y*w)],[2*(x*y+z*w),1-2*(x*x+z*z),2*(y*z-x*w)],[2*(x*z-y*w),2*(y*z+x*w),1-2*(x*x+y*y)]]);T=np.eye(4);T[:3,:3]=R;M=T@M
  if 'translation' in n: T=np.eye(4);T[:3,3]=n['translation'];M=T@M
  return M
def walk(g,cb,i=None,t=np.eye(4),path=()):
  if i is None:
    for r in g['scenes'][0]['nodes']: walk(g,cb,r,t,path)
    return
  n=g['nodes'][i];t=t@local(n);cb(n,t,path+(n.get('name'),))
  for c in n.get('children',[]): walk(g,cb,c,t,path+(n.get('name'),))
if __name__=='__main__':
  b,L,g=load(sys.argv[1]);allx=[]
  def cb(n,t,p):
    nm=n.get('name','')
    if nm.startswith('pivot_') or nm in('root',):
      print('%-34s'%nm,t[:3,3].round(4),'' if np.allclose(t[:3,:3],np.eye(3),atol=1e-3) else 'ROT')
    if 'mesh' in n:
      for pr in g['meshes'][n['mesh']]['primitives']:
        x=acc(b,L,g,pr['attributes']['POSITION']).astype(float)@t[:3,:3].T+t[:3,3];allx.append(x)
        if nm in sys.argv[2:]: print('  bbox',nm,x.min(0).round(3),x.max(0).round(3))
  walk(g,cb);x=np.vstack(allx);print('ALL bbox',x.min(0).round(3),x.max(0).round(3))
