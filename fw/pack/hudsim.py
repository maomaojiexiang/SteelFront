# runs the logic of the weapon bar for random weapon states and compares the pack with the game (stock tanks) and with every car's own file
import sys,random
def load(p):
    G={};g=None
    for l in open(p,encoding='utf-8-sig'):
        a=l.rstrip('\r\n').split('\t')
        if a[0]=='G': g=G.setdefault((a[1],a[2]),{'n':{},'l':[]})
        elif a[0]=='N': g['n'][int(a[1])]=(a[2],a[3],a[4])
        elif a[0]=='L': g['l'].append(tuple(int(x) for x in a[1:]))
    return G
def u(x): return x&0xffffffff
EX,AC,RE,PE,AM,HE,OV,IN=0x6b7ccce7,0x7dfe5451,0x736c68ae,0x55e9538f,0x89a8a928,0x8c1af8de,0xef9b7f29,0x3c96a82f
BO=(EX,AC,RE,HE,IN); SW='BFUIVehicleSeatWeaponStatusInfoEntityData'
def h(s):
    r=5381
    for c in s.encode(): r=u(r*33)^c
    return r
def num(s):
    s=s.strip(); t=s.split()[-1] if s else '0'
    if t in('True','False'): return t=='True'
    try: return float(t) if '.' in t or 'Float' in s else int(t)
    except ValueError: return s
class Net:
    def __init__(s,g):
        s.n=g['n'];s.inp={}
        for a,b,c,d in g['l']: s.inp.setdefault((c,u(d)),[]).append((a,u(b)))
        s.const={}
        for i,(t,nm,x) in s.n.items():
            if t=='InterfaceDescriptorData': s.i=i;s.const={u(int(f.split('=',1)[0])):num(f.split('=',1)[1]) for f in x.split(';') if f}
    def get(s,node,f):
        L=s.inp.get((node,f))
        if not L: return None
        real=[q for q in L if q[0]!=s.i or s.const.get(q[1])=='' ]
        init=[q for q in L if q not in real]
        if len(real)>1:                      # several real sources: only compare them as a set
            return tuple(sorted(str(s.out(*q)) for q in real))
        return s.out(*(real or init)[0])
    def out(s,i,f):
        k=(i,f)
        if k in s.memo: return s.memo[k]
        s.memo[k]='loop'
        t,nm,x=s.n[i]
        if i==s.i: r=s.const.get(f); r='if%08x'%f if r in(None,'') else r
        elif t==SW: r=s.st.get(nm,{}).get(f); r=(False if f in BO else 0) if r is None else r
        elif t=='MathEntityData': r=s.math(i,x)
        elif t=='OrEntityData': r=any(v is True for v in s.many(i))
        elif t=='AndEntityData': r=s.and_(i)
        elif t=='NotEntityData': v=s.get(i,0x00597302); r=(not v) if isinstance(v,bool) else 'not '+str(v)
        elif t=='ConditionalFloatEntityData': c=s.get(i,0x6b535a76); v=s.get(i,0x054de877 if c else 0xadcd4b5c); r=v if v is not None else num(x.split('|')[0 if c else 1])
        elif t=='ConditionalStringEntityData': c=s.get(i,0x6b535a76); r='-' if c else str(s.get(i,0xadcd4b5c))
        elif t=='PropertyCastEntityData': r=str([s.get(i,q) for q in sorted(f2 for n2,f2 in s.inp if n2==i)])
        else: r='%s/%s/%08x'%(t,nm,f)
        s.memo[k]=r; return r
    def many(s,i): return [s.out(*q) for (n2,f2),L in s.inp.items() if n2==i for q in L if not(q[0]==s.i and s.const.get(q[1]) is False)]
    def and_(s,i):
        v=s.many(i)
        if len(v)<2 or any(x is False for x in v): return False
        o=sorted(set(str(x) for x in v if x is not True)); return '&'.join(o) if o else True
    def math(s,i,x):
        code,calls=x.split('|'); calls=[[int(v) for v in c.split(',')] for c in calls.split(';') if c]
        B={};I={};F={}
        for q in code.split(';'):
            op,r,a,b=q.split(',');r,a,b=int(r),int(a),int(b)
            if op=='InputB': v=s.get(i,u(a)); B[r]=v if v is not None else False
            elif op=='InputI': I[r]=s.get(i,u(a)) or 0
            elif op=='InputF': F[r]=s.get(i,u(a)) or 0
            elif op=='ConstI': I[r]=a
            elif op=='ConstF': F[r]=a
            elif op=='NotB': B[r]=(not B[a]) if isinstance(B[a],bool) else '!'+B[a]
            elif op=='AndB': B[r]=False if False in(B[a],B[b]) else True if B[a] is True and B[b] is True else B[b] if B[a] is True else B[a] if B[b] is True else '&'.join(sorted((str(B[a]),str(B[b]))))
            elif op=='OrB': B[r]=True if True in(B[a],B[b]) else B[b] if B[a] is False else B[a] if B[b] is False else '|'.join(sorted((str(B[a]),str(B[b]))))
            elif op=='EqI': B[r]=I[a]==I[b]
            elif op=='LessI': B[r]=I[a]<I[b]
            elif op=='Func':
                f=u(a); p=calls[b]
                if f==0x0b875403: I[r]=I[p[1]] if B[p[0]] else I[p[2]]
                elif f==0x0b875408: B[r]=B[p[1]] if B[p[0]] else B[p[2]]
                elif f==0x0b87540c: F[r]=(F[p[1]] if B[p[0]] is True else F[p[2]]) if isinstance(B[p[0]],bool) else 'if(%s,%s,%s)'%(B[p[0]],F[p[1]],F[p[2]])
                else: F[r]='f%08x%s'%(f,[F.get(z) for z in p])
            elif op=='Return': return {1:B,2:I,4:F}[a][r]
            else: raise Exception('op '+op)
    def show(s,st):
        s.st=st;s.memo={};r={}
        logic=('MathEntityData','OrEntityData','AndEntityData','NotEntityData','ConditionalFloatEntityData','ConditionalStringEntityData','PropertyCastEntityData',SW)
        for (n2,f2) in s.inp:
            t,nm,x=s.n[n2]
            if t in logic or t.startswith('CompareBool') or t.startswith('FloatHub'): continue
            r[(t,nm,f2)]=s.get(n2,f2)
        return r
C=('ID_P_CAT_PRIMARY','ID_P_CAT_SECONDARY','ID_P_CAT_EQUIPMENT_1','ID_P_CAT_EQUIPMENT_2')
def state(R,five):
    def one(on):
        if not on: return {}
        return {EX:True,AC:R.random()<.5,RE:R.random()<.4,PE:R.random(),AM:R.choice([0,0,1,2,5]),HE:R.random()<.3,OV:R.random(),IN:R.random()<.3}
    st={c:one(R.random()<.85) for c in C}; hand=R.choice([0,1,1,2,3])
    if five=='passive':
        f=one(True); f[AC]=True
        if hand<3: st[C[0]][AC]=hand in(1,) and EX in st[C[0]] or R.random()<.2 and EX in st[C[0]]; st[C[1]][AC]=hand==2 and EX in st[C[1]]
        return st,f
    if five=='select': return st,one(True)
    return st,{}
def main():
    G=load(sys.argv[1]); cars=dict(a.split('=') for a in sys.argv[2:]); bad=0
    F5={h('Slot5IsActive'):h('Slot5PIsActive'),h('Slot5IsReloading'):h('Slot5PIsReloading'),h('Slot5ReloadPercent'):h('Slot5PReloadPercent')}
    for ref,kind in [('stock','none')]+list(cars.items()):
        for w in('vehiclestatusinfowidget','vehicleinventorylayoutwidget'):
            A=Net(G[(ref,w)]);B=Net(G[('pack',w)]);R=random.Random(7);diff={};N=4000;edge=0;known=0;port4=h('0')
            for k in range(N):
                st,f=state(R,kind); a=dict(st);b=dict(st)
                if kind!='none': a['ID_P_CAT_SLOT5']=f; b['ID_P_CAT_SLOT5P' if kind=='passive' else 'ID_P_CAT_SLOT5']=f
                x=A.show(a);y=B.show(b)
                # no gun in hand: the always ready gadget no longer takes the big number; and the slot 4 rule of the T-34-85 also reaches the other select cars
                nogun=not st[C[0]].get(AC) and not st[C[1]].get(AC)
                if nogun and (kind=='passive' and w.startswith('vehiclestatus') or kind=='select' and not f[AC] and ref!='T3485'): edge+=1;continue
                for key in x:
                    q=key
                    if kind=='passive' and key[2] in F5: q=(key[0],key[1],F5[key[2]])
                    # wanted: while the search light cools down the IV F1 row opens like the one of the T-34-57 (its own file misses that later fix)
                    if ref=='IVF1' and key[1:]==('VehicleEquipments',0xc3809264) and f.get(RE) and x[key] is False and y.get(q) is True: known+=1;continue
                    if x[key]!=y.get(q): diff.setdefault(key,[0,None]);diff[key][0]+=1;diff[key][1]=diff[key][1] or (x[key],y.get(q),{c[9:]:{'%08x'%i:v for i,v in s.items() if v not in(False,0)} for c,s in a.items()})
                for key in y:
                    if key not in x and y[key] is True and not(kind=='passive' and key[2] in F5.values()): diff.setdefault(('new',)+key,[0,None]);diff[('new',)+key][0]+=1;diff[('new',)+key][1]=(None,True,{c[9:]:{'%08x'%i:v for i,v in s.items() if v not in(False,0)} for c,s in a.items()})
            print('weapon bar %s as %s (%s): %d states, %d outputs, different %d%s'%(w,ref,kind,N,len(x),len(diff),', skipped %d with no gun in hand'%edge if edge else '')+(', wanted changes %d'%known if known else ''))
            for key,(n,e) in list(diff.items())[:6]: print('   ',[('%08x'%z if isinstance(z,int) else z) for z in key],n,str(e)[:330])
            bad+=len(diff)
    print('HUDSIM','ok' if not bad else 'FAILED %d'%bad); sys.exit(1 if bad else 0)
main()
