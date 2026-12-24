"""IS-2 turret screen geometry. Run after hitcook_is2.py. Leave original LODs intact."""
from pathlib import Path
import hashlib,json,struct
import numpy as np
from glbinfo import load,acc,walk
from ivf1_skirts import make_box_mesh
import hkscale as h
root=Path(__file__).resolve().parents[1]/'IS2'
out=root/'converted'
D=load(root/'source/Native01.glb')
G=json.loads((out/'geom.json').read_text())
origin=np.array(G['turret'])
panels={}
net_counts={}
def collect(n,t,path):
    name=n['name'].split('#')[-1]
    if 'mesh' not in n or not name.startswith('ex_armor_turret_'):return
    side,num=name.split('_')[-2:]
    slot=13+(side=='r')*2+4*(int(num)-1)
    for pr in D[2]['meshes'][n['mesh']]['primitives']:
        x=acc(*D,pr['attributes']['POSITION'])[np.unique(acc(*D,pr['indices']))]@t[:3,:3].T+t[:3,3]+G['off']
        panels.setdefault(slot,{})[pr['material']]=x
        if pr['material']==8:net_counts[slot]=2*len(acc(*D,pr['indices']))
walk(D[2],collect)
assert sorted(panels)==[13,15,17,19,21,23]
def keys(v):return [tuple(a) for a in np.round(v.astype(float),4)]
metadata={'lods':[],'panels':[]}
for i,spec in enumerate(json.loads((out/'lods.json').read_text())):
    data=(out/f'{i}.bin').read_bytes()
    nv=spec['net_vertices']
    v=np.frombuffer(data,'<u2',spec['total_vertices']*18).reshape(-1,18)
    binds=v[:,4].copy()
    cursor=0
    for slot,count in net_counts.items():
        ix=np.frombuffer(data,'<u%d'%spec['width'],count,spec['vsize']+cursor*spec['width'])
        assert ix.max()<nv and np.all(binds[ix]==29)
        binds[ix]=slot
        cursor+=count
    assert cursor==spec['net_triangles']*3
    for mat,start,end in [(7,nv,len(v))]:
        lookup={}
        for slot,parts in panels.items():
            for key in keys((parts[mat]-origin).astype('<f2')):
                assert lookup.setdefault(key,slot)==slot
        indices=np.where(v[start:end,4]==29)[0]+start
        for k,key in zip(indices,keys(v.view('<f2')[indices,:3])):
            if key in lookup:binds[k]=lookup[key]
    assert set(binds[:nv])==set(panels)
    for off,start,num in [(0,0,spec['net_triangles']),(nv,spec['sec1_start'],spec['triangles'])]:
        tris=np.frombuffer(data,'<u%d'%spec['width'],num*3,spec['vsize']+start*spec['width']).reshape(-1,3)+off
        assert not np.ptp(binds[tris],axis=1).any(),i
    updates=[]
    for j in sorted(panels):
        ids=np.where(binds==j)[0]
        assert len(ids[ids>=nv])>0
        updates.append(dict(slot=j,verts=ids.tolist()))
    print('LOD',i,[(p['slot'],len(p['verts'])) for p in updates])
    metadata['lods'].append(dict(hash=hashlib.sha256(data).hexdigest(),updates=updates))
raw=bytearray((out/'collision-hit.hkres').read_bytes())
nT,_,oT,_,_,oB=struct.unpack_from('<6I',raw,0)
shapes={}
for j,parts in sorted(panels.items()):
    v=parts[8]
    normal=np.linalg.svd(v-v.mean(0),full_matrices=False)[2][-1]
    if normal[0]<0:normal=-normal
    along=np.cross(normal,[0,1,0]);along/=np.linalg.norm(along)
    basis=np.stack([normal,np.cross(along,normal),along])
    lo,hi=(v@basis.T).min(0),(v@basis.T).max(0)
    lo[0]-=.008;hi[0]+=.008
    V,Q,T=make_box_mesh(*np.stack([lo,hi],axis=1).flatten(),split_tris=j<21)
    V=V@basis
    # The long centre panels bend near z=.86. Fit two spans within 12 vertices.
    if j in (17,19):
        sign=1 if j==17 else -1
        ends=[(v[:,2].min(),1.461),(.86,1.486),(v[:,2].max(),1.486-.29*(v[:,2].max()-.86))]
        V=np.array([[sign*(x-.268*(y-2.2))+dx,y,z] for z,x in ends
                    for dx,y in [(-.017,1.89),(.017,1.89),(.017,2.50),(-.017,2.50)]])
        Q=[[0,3,2,1]]
        for start in (0,4):
            for i in range(4):
                a,b=start+i,start+(i+1)%4
                Q.append([a,b,b+4,a+4])
        T=[[8,9,10,10],[8,10,11,11]]
    shapes[j]=(V,Q,T)
    np.frombuffer(raw,'<f4',4,oT+16*j)[:]=np.frombuffer(raw,'<f4',4,oT+16*29)
    metadata['panels'].append(dict(p=j,fx=((V.mean(0)-origin)*.86).tolist()))
    assert np.ptp(V,axis=0)[1] < .8
def encode():
    fl = h.fl
    for n, Aa in h.read(raw).items():
        b = Aa["b"]
        for j, (V, Q, T_tris) in shapes.items():
            k, ss = Aa["mesh"][j]
            s = ss[0]
            nv, nf = b[s + 60], b[s + 64]
            org = fl(b, s + 32, 3)
            sc = fl(b, s + 44, 3)
            T = np.frombuffer(raw, "<f4", 3, oT + 16 * j).astype(float)

            arr = np.array([V.min(0) - 0.01, V.max(0) + 0.01]) - T
            for p in (k + 32, s):
                fl(b, p, 8).reshape(2, 4)[:, :3][:] = arr
            np.frombuffer(raw, "<f4", 8, oB + 32 * j).reshape(2, 4)[:, :3][:] = arr
            org[:] = arr[0]
            sc[:] = (arr[1] - arr[0]) / [2047.0, 2047.0, 1023.0]

            fp = s + ((80 + (2 * nf - 1) * 4 + 15) // 16 * 16)
            pr = np.frombuffer(b, "u1", 4 * nf, fp).reshape(-1, 4)
            ts = pr[:, 2] == pr[:, 3]
            t = int(ts.sum())
            assert len(V) <= nv, (j, len(V), nv)
            assert t == len(T_tris), (j, t, len(T_tris))
            assert len(Q) <= nf - t, (j, len(Q), nf - t)

            body = list(Q)
            m = len(body)
            while len(body) < nf - t:
                body.append(body[len(body) % m])
            pr[~ts] = body
            if t:
                pr[ts] = T_tris

            d_off = s + (((80 + (2 * nf - 1) * 4 + 15) // 16 * 16 + 4 * nf + 15) // 16) * 16
            u = np.frombuffer(b, "<u4", nv, d_off)
            VV = np.vstack([V, np.repeat(V[:1], nv - len(V), 0)])
            g = np.rint((VV - org - T) / sc).astype("i8")
            assert (g >= 0).all() and (g <= [2047, 2047, 1023]).all(), (j, g.min(0), g.max(0))
            u[:] = g[:, 0] | (g[:, 1] << 11) | (g[:, 2] << 22)

            nodes = np.frombuffer(b, "u1", (2 * nf - 1) * 4, s + 80).reshape(-1, 4)
            assert sorted(int(a) // 2 for a in nodes[:, 3] if a % 2 == 0) == list(range(nf))
            nodes[:, :3] = 0

            W = np.c_[u & 2047, (u >> 11) & 2047, u >> 22] * sc + org + T
            assert abs(W - VV).max() < 5e-3, (j, abs(W - VV).max())
            for f in pr.tolist():
                for tt in ([f[0], f[1], f[2]],) + (([f[0], f[2], f[3]],) if f[2] != f[3] else ()):
                    area = np.linalg.norm(np.cross(W[tt[1]] - W[tt[0]], W[tt[2]] - W[tt[0]])) / 2
                    assert area > 1e-4, (j, f, area)

encode()
metadata['collision']=hashlib.sha256(raw).hexdigest()
(out/'collision-screens.hkres').write_bytes(raw)
(out/'screens.json').write_text(json.dumps(metadata))
