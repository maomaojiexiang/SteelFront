"""MG34 voice inside the stock enclosed HMG patch: stock chunk layout kept byte for byte, only samples exchanged. usage: mkgun.py <mg34|dt|dshk> <rpm> <out folder>"""
import sys,json,glob,os,wave,numpy as np
sys.dont_write_bytecode=True;sys.path.insert(0,'./work/BF1-PlaneTest/snd')
src0=open('./work/BF1-PlaneTest/snd/mk81.py').read();exec(src0[:src0.index('\nimport sys\nRPM=')])   # its helpers: put, like, onset, flt
from scipy.signal import lfilter
GUN=sys.argv[1];RPM=float(sys.argv[2]);OUT=sys.argv[3];os.makedirs(OUT,exist_ok=True);WV='wv/';SH='./work/BF1-T3485-tools/sndkit/wpn/'
def kw(x):
    x=lfilter([1.53512485958697,-2.69169618940638,1.19839281085285],[1,-1.69065929318241,0.73248077421585],x,axis=0);return lfilter([1,-2,1],[1,-1.99004745483398,0.99007225036621],x,axis=0)
K=lambda x:R(kw(x))
P=RPM/500*.97*.965          # mean playback pitch of the patch, taken out of the recordings beforehand
def shots(pat):
    o=[]
    fs=sorted(glob.glob(pat if '/' in pat else SH+pat));fs=[f for f in fs if '__2' not in f]
    for f in fs:
        if f.endswith('.chunk'):b=open(f,'rb').read();x=ref.dec(b,ref.segs(b)[0]);s=SR
        else:x,s=an.rd(f)
        x=x if x.shape[1]==2 else np.repeat(x,2,1);x=x[onset(x):];n=int(len(x)*48000/s*P);x=np.stack([np.interp(np.arange(n)*len(x)/n,np.arange(len(x)),x[:,c]) for c in range(2)],1) if P==1 else resample_poly(x,int(round(1000*48000/s*P)),1000,axis=0)
        long_=len(x)>.3*SR
        if long_:x=x[:int(.9*SR)].copy();e=int(.2*SR);x[-e:]*=np.linspace(1,0,e)[:,None]
        w=int(.02*SR);t=x[-w:].copy();h=np.hanning(w)[:,None];y=np.vstack([x,np.zeros((int(.09*SR),2))]);y[len(x)-w//2:len(x)]*=1 if long_ else np.linspace(1,0,w//2)[:,None]   # the clip stops at 70 ms: let it ring out
        for i in range(0 if long_ else 12):
            a=len(x)-w//2-w//4+i*w//2;g=.72**i;z=(t if i%2 else t[::-1])*h*g;b=min(len(y),a+w);y[a:b]+=z[:max(0,b-a)]
        k=20;y[:k]*=np.linspace(0,1,k)[:,None]
        o.append(y*(.4/ (abs(kw(y)).max()+1e-9)))
    assert o;return o
D='shots/dshk/';T_='shots/dt/'
if GUN=='mg34':body=shots('MG34_auto_body*.wav');mid=shots('MG34_auto_mid*.wav');ins=body;tow=mid;A=(.3,.75,.85,.55,.6)
if GUN=='dt':body=shots(T_+'dt_close-*.wav');mid=shots(T_+'dt_far-*.wav');ins=shots(T_+'dt_interior-*.wav');tow=ins;A=(.3,.6,.85,.45,.5)
if GUN=='dshk':body=shots(D+'Dshk3p_*.chunk');mid=shots(D+'stock_dshk_far-*.wav');ins=shots(D+'Dshk1p_*.chunk');tow=body;A=(.1,.25,.4,.2,.2)
PK=P;PR=(480 if RPM<400 else RPM)/500*.97*.965      # loudness is compared at playback pitch
def at(x,p):n=int(len(x)/p);return np.stack([np.interp(np.arange(n)*p,np.arange(len(x)),x[:,c]) for c in range(x.shape[1])],1)
def fitk(x,k):
    x=x*(k/K(at(x,PK)))
    for _ in range(25):
        y=np.where(abs(x)>.6,np.sign(x)*(.6+.38*np.tanh((abs(x)-.6)/.38)),x);q=K(at(y,PK))
        if abs(q/k-1)<.004:break
        x=x*(k/q)
    return y
J=[('HiFi','Weapons_Shared_HiFi_LMG_Wave',ins if GUN=='dt' else body,A[0]),('BassC','Weapons_Shared_CoreBass_Close_LMG_Wave',body,A[1]),('BassD','Weapons_Shared_CoreBass_Distant_LMG_Wave',mid,A[2]),
   ('Toward','Weapons_Shared_Towardsmeness_Vehicle_MG_Wave',tow,A[3]),('Noise','Weapons_Shared_Noise_ClosedVehicle_Close_Wave',ins,A[4])]
prev={}
for tag,n,S0,amt in J:
    r=json.load(open(WV+n+'.json',encoding='utf-8'))['objs'][0];C=[open(WV+'%s_%d.chunk'%(n,i),'rb').read() for i in range(len(r['Chunks']))];SG=[ref.segs(b) for b in C];N=[None]*len(C)
    assert [len(b) for b in C]==[c['ChunkSize'] for c in r['Chunks']]
    V=sorted(r['RuntimeVariations'],key=lambda v:v['FirstSegmentIndex']);base={};new=list(C);lv=[];pk=[];wr=[]
    for v in V:
        ci=v['ChunkIndex'];b0=base.setdefault(ci,v['FirstSegmentIndex']);a=v['FirstSegmentIndex']-b0;ss=SG[ci][a:a+v['SegmentCount']];assert len(ss)==v['SegmentCount'],(n,ci)
        x=[ref.dec(C[ci],s) for s in ss];fl,ll=v['FirstLoopSegmentIndex'],v['LastLoopSegmentIndex'];assert 0<=fl<=ll<len(x)
        T=[len(q) for q in x];pre=sum(T[:fl]);loop=sum(T[fl:ll+1]);ns=ll-fl+1;tot=pre+2*loop+SR;y=np.zeros((tot,2));last=-1
        st=np.cumsum([0]+T[:ll+1]);times=[int(q) for q in st[:ll+1]]+[int(q)+loop for q in st[fl:ll+1]]
        ph=int(np.median([onset(q) for q in x[fl:ll+1]]))     # the stock attack sits this far into each segment
        ph=min(ph,int(.03*SR)) if tag in('HiFi','BassC','Toward') else 0
        seq=[]
        for t in times[:ll+1]:
            c=[q for q in range(len(S0)) if q!=last];last=int(rng.choice(c));seq.append((last,rng.uniform(.92,1.06)))
        seq+=seq[fl:]
        for t,(q,g) in zip(times,seq):z=S0[q]*g;a1=t+ph;e=min(tot,a1+len(z));y[a1:e]+=z[:e-a1]
        ch=x[0].shape[1];ol=np.vstack(x[fl:ll+1]);o2=np.repeat(ol.mean(1,keepdims=True),2,1)
        body_=like(y[:pre+2*loop],np.vstack([o2,o2]),amt)
        lp=body_[pre+loop:pre+2*loop];at_=body_[:pre]
        if ch==1:lp=lp.mean(1,keepdims=True);at_=at_.mean(1,keepdims=True)
        lp=fitk(lp,K(at(ol,PR)))
        if fl:at_=fitk(at_,K(at(np.vstack(x[:fl]),PR)))
        q=0;out=[]
        for i in range(fl):out.append(at_[q:q+T[i]]);q+=T[i]
        q=0
        for i in range(fl,ll+1):out.append(lp[q:q+T[i]]);q+=T[i]
        out+=x[ll+1:]                                             # release: stock
        b=new[ci]
        for i,(s,z) in enumerate(zip(ss,out)):
            if i<=ll:b=put(b,s,z)
        new[ci]=b;d=np.vstack([ref.dec(b,s) for s in ss[fl:ll+1]]);lv.append(20*np.log10(K(at(d,PK))/K(at(ol,PR))));pk.append(abs(d).max());wr.append(abs(d[0]-d[-1]).max())
        if tag not in prev:prev[tag]=(ol,d)
    for i,b in enumerate(new):
        assert len(b)==len(C[i]) and [q[:4] for q in ref.segs(b)]==[q[:4] for q in SG[i]];open(OUT+'/%s_%d.chunk'%(tag,i),'wb').write(b)
    o,d=prev[tag];print('%-7s vars %d chunks %d loudness vs stock %.2f..%.2f dB peak %.2f wrap step %.2f'%(tag,len(V),len(C),min(lv),max(lv),max(pk),max(wr)),'\n   stock',an.sp(o),'\n   new  ',an.sp(d),'\n   mg34 ',an.sp(np.vstack(S0)))
# listening preview at the real tempo: stock mix, then ours (near, outside: relative layer levels from the patch)
g=dict(BassC=92.8,Toward=91.9,Noise=89.0,HiFi=83.5,BassD=76.5);o=[]
for k in(0,1):
    n=int(3.0*SR);m=np.zeros((n,2))
    for t,pr in prev.items():
        x=pr[k];x=np.repeat(x,2,1) if x.shape[1]==1 else x;x=np.tile(x,(int(n*1.3/len(x))+2,1));m+=x[:n]*10**(g[t]/20)/K(pr[0])
    f=PK if k else PR;q=np.stack([np.interp(np.arange(int(n/f))*f,np.arange(n),m[:,c]) for c in(0,1)],1);o+=[q,np.zeros((SR,2))];print('mix K',round(20*np.log10(K(q)),2),an.sp(q))
q=np.vstack(o);q*=.8/abs(q).max();w=wave.open(OUT+'/preview_stock_then_gun.wav','wb');w.setnchannels(2);w.setsampwidth(2);w.setframerate(SR);w.writeframes((q*32767).astype('<i2').tobytes());w.close()
