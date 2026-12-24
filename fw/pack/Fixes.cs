// Fixes every car of the pack gets while it is merged. Each one reports what it changed; a car that no longer matches stops the merge.
using System;using System.Collections;using System.Collections.Generic;using System.Linq;using System.Reflection;
using FrostySdk.Ebx;using FrostySdk.IO;
public static class Fixes{
 const BindingFlags F=BindingFlags.Public|BindingFlags.Instance;
 static object G(object o,string n){return o.GetType().GetProperty(n,F).GetValue(o,null);}
 static void S(object o,string n,object v){o.GetType().GetProperty(n,F).SetValue(o,v,null);}
 static float U(object o,string n){return Convert.ToSingle(G(G(o,n),"UnconnectedValue"));}
 static void SetU(object o,string n,float v){var p=G(o,n);S(p,"UnconnectedValue",v);S(o,n,p);}
 // bug 1: the stock smoke projectile stays registered next to the car's own one
 public static int Register(EbxAsset a,string file,string[] classes){
  var l=(IList)G(a.RootObject,"Objects");int n=0;
  foreach(var c in classes){var f=new Guid(file);var k=new Guid(c);bool have=false;foreach(PointerRef p in l)if(p.Type==PointerRefType.External&&p.External.FileGuid==f&&p.External.ClassGuid==k)have=true;
   if(have)continue;var e=new EbxImportReference();e.FileGuid=f;e.ClassGuid=k;l.Add(new PointerRef(e));n++;}
  return n;}
 // T-34-85 only: two on/off states of the vehicle are missing in its network registry
 public static string[] SyncedBools(EbxAsset v){var r=new List<string>();foreach(object o in v.Objects)if(o.GetType().Name=="SyncedBoolEntityData"){var g=(AssetClassGuid)o.GetType().GetMethod("GetInstanceGuid").Invoke(o,null);if(!g.IsExported)throw new Exception("synced state is not exported");r.Add(g.ExportedGuid.ToString());}return r.ToArray();}

 static object End(object c,string e){var p=(PointerRef)G(c,e);return p.Type==PointerRefType.Internal?p.Internal:null;}
 public static int MainGunGate(EbxAsset a,byte[] raw,uint gun){
  const uint R75=3910360921;const int Un=0x0fd24d0e,St=0x3c3b59d3;object old=null,own=null,st0=null,gate=null;var pc=(IList)G(a.RootObject,"PropertyConnections");
  foreach(object o in a.Objects){if(o.GetType().Name!="BFUnlockComponentData")continue;uint id=Convert.ToUInt32(G(o,"UnlockIdentifier"));
   if(id==R75){if(old!=null)throw new Exception("two 75 mm unlocks");old=o;}
   if(id==gun&&!(bool)G(o,"DeactivateCheckOnEnteringEntry")){if(own!=null)throw new Exception("two main gun unlocks");own=o;}}
  if(old==null||own==null)throw new Exception("main gun unlocks");
  foreach(object c in pc)if(ReferenceEquals(End(c,"Source"),old)&&(int)G(c,"SourceFieldId")==Un&&End(c,"Target").GetType().Name=="AndEntityData"){if(gate!=null)throw new Exception("two 75 mm gates");gate=End(c,"Target");}
  if(gate==null)throw new Exception("no 75 mm gate");
  // stance 0 = the filter that already feeds the stock slot 1 crosshair logic
  foreach(object c in pc){var x=End(c,"Source");var t=End(c,"Target");if(x==null||t==null||x.GetType().Name!="StanceFilterComponentData"||(int)G(c,"SourceFieldId")!=St||t.GetType().Name!="MathEntityData")continue;
   var l=(IList)G(x,"ValidStances");if(l.Count==1&&Convert.ToInt32(l[0])==0){if(st0!=null&&!ReferenceEquals(st0,x))throw new Exception("two stance 0 filters");st0=x;}}
  if(st0==null)throw new Exception("no stance 0 filter");
  // the links lie in the file one after the other: find them by all their field ids, then learn how an object is numbered
  int m=pc.Count,at=-1,len=0;var ids=new int[m][];for(int q=0;q<m;q++)ids[q]=new[]{(int)G(pc[q],"SourceFieldId"),(int)G(pc[q],"TargetFieldId")};
  foreach(int size in new[]{20,24,28,32,40})for(int p=0;p+(long)size*m<=raw.Length&&p<raw.Length;p+=4){if(BitConverter.ToInt32(raw,p)!=ids[0][0]||BitConverter.ToInt32(raw,p+size)!=ids[1][0])continue;
   bool ok=true;for(int q=0;q<m&&ok;q++)ok=BitConverter.ToInt32(raw,p+q*size)==ids[q][0];if(!ok)continue;if(at>=0)throw new Exception("links found twice");at=p;len=size;}
  if(at<0)throw new Exception("links not found in the file");
  var no=new Dictionary<object,int>();int z=0;foreach(object o in a.Objects)no[o]=z++;
  int src=0,add=0,hits=0;for(int off=-24;off<=24;off+=4){int d=0;bool have=false,ok=true;for(int q=0;q<m&&ok;q++){var x=End(pc[q],"Source");if(x==null)continue;int v=BitConverter.ToInt32(raw,at+q*len+off)-no[x];if(!have){d=v;have=true;}else ok=v==d;}if(ok&&have){src=off;add=d;hits++;}}
  if(hits!=1)throw new Exception("object numbers "+hits);
  int n=0;for(int q=0;q<m;q++){if(!ReferenceEquals(End(pc[q],"Target"),gate))continue;object to;if(ids[q][0]==St){to=st0;n++;}else if(ids[q][0]==Un){to=own;n+=10;}else throw new Exception("75 mm gate input");
   Buffer.BlockCopy(BitConverter.GetBytes(no[to]+add),0,raw,at+q*len+src,4);}
  if(n!=11)throw new Exception("75 mm gate inputs "+n);return 2;}
 // bots repair their own tank only when the driver seat reacts to this action (X, as on the A7V and Mark V)
 public const int KeyOld=899534898,KeyNew=1346941084;
 public static string Seats(EbxAsset a){return string.Join(" ",a.Objects.Where(o=>o.GetType().Name=="DiceShooterVehicleEntryComponentData").Select(o=>G(o,"EntryOrderNumber")+":"+G(o,"TriggerEventOnKey")).OrderBy(x=>x,StringComparer.Ordinal).ToArray());}
 // the lock of the hull gun: id, kind of spawn lock and the kinds of children, one line per lock in file order
 public static string Locks(EbxAsset a){return string.Join(" ",a.Objects.Where(o=>o.GetType().Name=="BFUnlockComponentData").Select(o=>G(o,"UnlockIdentifier")+":"+G(o,"UnlockOnSpawn")+":"+G(o,"UnlockableFromAllEntries")+":"+G(o,"InvertUnlockTest")).ToArray());}
 public static int SpawnLock(EbxAsset a,string name){foreach(object o in a.Objects)if(o.GetType().Name=="BFUnlockComponentData")return Convert.ToInt32(Enum.Parse(G(o,"UnlockOnSpawn").GetType(),name));throw new Exception("no lock");}
 // Tiger only: the periscope of a stock soldier switches passive spotting and the squad kind (red outline) of both passive and pressed spotting on together; the observer seat had the first one only
 public static int ObserverSpot(EbxAsset a){int n=0;foreach(object o in a.Objects)if(o.GetType().Name=="SpottingComponentData"&&(bool)G(o,"PassiveSpottingEnabled")&&(bool)G(o,"AutoSpottingEnabled")&&!(bool)G(o,"UsePassiveSquadSpotting")&&!(bool)G(o,"UseActiveSquadSpotting")){S(o,"UsePassiveSquadSpotting",true);S(o,"UseActiveSquadSpotting",true);n++;}return n;}
 // health states per part number, for the part components only (the hull itself is no part component)
 public static string PartUse(EbxAsset a,int ix){int n=0;foreach(object o in a.Objects)if(o.GetType().Name=="PartComponentData")foreach(PointerRef p in (IList)G(o,"HealthStates"))if(Convert.ToInt64(G(p.Internal,"PartIndex"))==ix)n++;int m=a.Objects.Count(o=>o.GetType().Name=="HealthStateData"&&Convert.ToInt64(G(o,"PartIndex"))==ix);return n+"/"+m;}
 public static int[] Places(byte[] b,int v){var r=new List<int>();var w=BitConverter.GetBytes(v);for(int i=0;i+4<=b.Length;i+=4)if(b[i]==w[0]&&b[i+1]==w[1]&&b[i+2]==w[2]&&b[i+3]==w[3])r.Add(i);return r.ToArray();}
 // T-34 only: a knocked out turret (the zone with 425 health) is announced like stock parts are. Attacker: the stock Turret_Disabled score. Crew: the gun on the seat map turns red,
 // wired as on the A7V (zone -> synced state -> number -> hud); every link is an addition, the constant start value of the hud input stays
 static object Dup(object s){var d=Activator.CreateInstance(s.GetType());foreach(var p in s.GetType().GetProperties(F))if(p.CanWrite&&p.GetIndexParameters().Length==0&&!p.Name.StartsWith("__"))p.SetValue(d,p.GetValue(s,null),null);return d;}
 static object Link(object s,object from,object to){var d=Dup(s);S(d,"Source",new PointerRef(from));S(d,"Target",new PointerRef(to));return d;}
 static int I(object o,string n){return Convert.ToInt32(G(o,n));}
 static object One(IEnumerable l,Func<object,bool> f,string what){object r=null;foreach(object o in l)if(f(o)){if(r!=null)throw new Exception("two of "+what);r=o;}if(r==null)throw new Exception("no "+what);return r;}
 public static string TurretNotice(EbxAsset a,EbxAsset a7v,string id){
  const int Broken=unchecked((int)0xa07d3cba),SyncIn=0x00597302,MathIn=0x5a3c38da,HudA7V=0x34d3efcb,HudOwn=0x2f385767,EngineHit=1484343012,TurretHit=1014302106,Destroyed=-1452333337;
  var pt=(IList)G(a7v.RootObject,"PropertyConnections");var pc=(IList)G(a.RootObject,"PropertyConnections");var ec=(IList)G(a.RootObject,"EventConnections");
  object t3=One(pt,o=>I(o,"TargetFieldId")==HudA7V&&End(o,"Source")!=null&&End(o,"Source").GetType().Name=="MathEntityData"&&I(o,"SourceFieldId")==0x0b87df4b,"A7V gun mark");object mt=End(t3,"Source");
  object t2=One(pt,o=>ReferenceEquals(End(o,"Target"),mt)&&I(o,"TargetFieldId")==MathIn,"A7V number input");object sb=End(t2,"Source");if(sb.GetType().Name!="SyncedBoolEntityData")throw new Exception("A7V state");
  object t1=One(pt,o=>ReferenceEquals(End(o,"Target"),sb)&&I(o,"SourceFieldId")==Broken&&I(o,"TargetFieldId")==SyncIn,"A7V broken state");
  object zone=One(a.Objects,o=>o.GetType().Name=="AngleDamageEntityData"&&Convert.ToSingle(G(o,"MaxHealth"))==425f,"turret zone");
  object hud=End(One(pc,o=>I(o,"TargetFieldId")==HudOwn&&End(o,"Target")!=null&&End(o,"Source")!=null&&End(o,"Source").GetType().Name=="InterfaceDescriptorData","own gun mark"),"Target");
  object ev=One(ec,o=>I(G(o,"TargetEvent"),"Id")==EngineHit&&I(G(o,"SourceEvent"),"Id")==Destroyed,"engine score");if(End(ev,"Source").GetType().Name!="AngleDamageEntityData")throw new Exception("engine score source");
  foreach(object o in ec)if(ReferenceEquals(End(o,"Source"),zone)&&ReferenceEquals(End(o,"Target"),End(ev,"Target")))throw new Exception("turret score is there already");
  foreach(object o in pc)if(ReferenceEquals(End(o,"Source"),zone))throw new Exception("turret state is in use already");
  var used=new HashSet<uint>(a.Objects.Where(o=>o.GetType().GetProperty("Flags",F)!=null).Select(o=>Convert.ToUInt32(G(o,"Flags"))));var comps=(IList)G(((PointerRef)G(a.RootObject,"Object")).Internal,"Components");
  var md=System.Security.Cryptography.MD5.Create();var made=new List<object>();
  foreach(object s in new[]{sb,mt}){object o=Dup(s);var g=new Guid(md.ComputeHash(System.Text.Encoding.ASCII.GetBytes("vehicle pack turret notice "+id+" "+s.GetType().Name)));o.GetType().GetMethod("SetInstanceGuid").Invoke(o,new object[]{new AssetClassGuid(g,-1)});
   uint fl=Convert.ToUInt32(G(s,"Flags"))+7919;while(!used.Add(fl))fl+=7919;S(o,"Flags",fl);a.AddObject(o,false);comps.Add(new PointerRef(o));made.Add(o);}
  pc.Add(Link(t1,zone,made[0]));pc.Add(Link(t2,made[0],made[1]));var h=Link(t3,made[1],hud);S(h,"TargetFieldId",HudOwn);pc.Add(h);
  var n=Link(ev,zone,End(ev,"Target"));var te=Dup(G(ev,"TargetEvent"));S(te,"Id",TurretHit);S(n,"TargetEvent",te);ec.Add(n);
  if(I(G(ev,"TargetEvent"),"Id")!=EngineHit||I(t3,"TargetFieldId")!=HudA7V)throw new Exception("template changed");return "+2 objects, +3 property links, +1 event";}
 // T-34-85 only: the radio leak. Peacock (soldier) and the heavy bomber feed the three "how long am I marked" factors of the marking target; here they go up while the
 // artillery is in hand (before the shot, so the mark of the shot itself counts) and while the leak lasts. active 30 (mark of a shot 12 s * 0.1 * 30 = 36 s), passive and squad 3
 static object Wire(object tpl,object from,int sf,object to,int tf,uint flags){var d=Link(tpl,from,to);S(d,"SourceFieldId",sf);S(d,"TargetFieldId",tf);var p=d.GetType().GetProperty("Flags",F);p.SetValue(d,Convert.ChangeType(flags,p.PropertyType),null);return d;}
 public static string LeakMark(EbxAsset a,string id){
  const int Out=0x0b87df4b,CondIn=0x6b535a76,FloatOut=unchecked((int)0xac996e7a),StanceOn=0x3c3b59d3,InA=0x0b87d373,InB=0x0b87d370;
  var pc=(IList)G(a.RootObject,"PropertyConnections");var comps=(IList)G(((PointerRef)G(a.RootObject,"Object")).Internal,"Components");
  object st=One(a.Objects,o=>{if(o.GetType().Name!="StanceFilterComponentData")return false;var v=(IList)G(o,"ValidStances");return v.Count==1&&Convert.ToInt32(v[0])==3;},"artillery stance");
  object tpl=One(pc,o=>ReferenceEquals(End(o,"Source"),st)&&I(o,"SourceFieldId")==StanceOn,"artillery stance link");if(Convert.ToInt32(G(tpl,"Flags"))!=1)throw new Exception("stance link flags");
  object frame=One(a.Objects,o=>o.GetType().Name=="BFUIDynamicHudWidgetReferenceEntityData","leak frame");
  object and=End(One(pc,o=>ReferenceEquals(End(o,"Target"),frame)&&I(o,"TargetFieldId")==0x0028a000,"leak frame switch"),"Source");
  object leak=End(One(pc,o=>ReferenceEquals(End(o,"Target"),and)&&End(o,"Source")!=null&&End(o,"Source").GetType().Name=="SyncedBoolEntityData","leak state"),"Source");
  object tg=One(a.Objects,o=>o.GetType().Name=="SpottingTargetComponentData","marking target");if(!(bool)G(tg,"WeaponFireSpottingEnabled"))throw new Exception("shots do not mark");
  var facs=new[]{0x5a8949da,0x15ad9164,0x3b64a39d};foreach(object o in pc)if(ReferenceEquals(End(o,"Target"),tg)&&facs.Contains(I(o,"TargetFieldId")))throw new Exception("mark factors are in use already");
  object or=a.Objects.First(o=>o.GetType().Name=="OrEntityData"&&I(o,"InputCount")==2),cf=a.Objects.First(o=>o.GetType().Name=="ConditionalFloatEntityData");
  var used=new HashSet<uint>(a.Objects.Where(o=>o.GetType().GetProperty("Flags",F)!=null).Select(o=>Convert.ToUInt32(G(o,"Flags"))));var md=System.Security.Cryptography.MD5.Create();var made=new List<object>();
  foreach(var s in new[]{or,cf,cf}){object o=Dup(s);var rp=o.GetType().GetProperty("Realm",F);rp.SetValue(o,Enum.Parse(rp.PropertyType,"Realm_ClientAndServer"),null);
   if(s==cf){S(o,"ValueIfTrue",made.Count==1?30f:3f);S(o,"ValueIfFalse",1f);S(o,"Condition",false);}
   var g=new Guid(md.ComputeHash(System.Text.Encoding.ASCII.GetBytes("vehicle pack leak mark "+id+" "+made.Count)));o.GetType().GetMethod("SetInstanceGuid").Invoke(o,new object[]{new AssetClassGuid(g,-1)});
   uint fl=((Convert.ToUInt32(G(s,"Flags"))+7919)&0x1ffffffu)|(12u<<25);while(!used.Add(fl))fl+=7919;S(o,"Flags",fl);a.AddObject(o,false);comps.Add(new PointerRef(o));made.Add(o);}
  // bits 25-28 of Flags tell which side an object listens on (client event, server event, client value, server value); without the server bit only the client got the longer marking
  S(tg,"Flags",Convert.ToUInt32(G(tg,"Flags"))|(12u<<25));
  pc.Add(Wire(tpl,st,StanceOn,made[0],InA,1));pc.Add(Wire(tpl,leak,Out,made[0],InB,1));pc.Add(Wire(tpl,made[0],Out,made[1],CondIn,1));pc.Add(Wire(tpl,made[0],Out,made[2],CondIn,1));
  pc.Add(Wire(tpl,made[1],FloatOut,tg,facs[0],1));pc.Add(Wire(tpl,made[2],FloatOut,tg,facs[1],1));pc.Add(Wire(tpl,made[2],FloatOut,tg,facs[2],1));return "+3 objects, +7 property links";}
 // T-34-85 only: takes out the two home made frames of the leak (world, map) and the switch only they use. The radio sound has its own state and switch and stays
 public static string DropFrames(EbxAsset a){
  var pc=(IList)G(a.RootObject,"PropertyConnections");var comps=(IList)G(((PointerRef)G(a.RootObject,"Object")).Internal,"Components");
  object world=One(a.Objects,o=>o.GetType().Name=="BFUIDynamicHudWidgetReferenceEntityData","leak frame");
  object and=End(One(pc,o=>ReferenceEquals(End(o,"Target"),world)&&I(o,"TargetFieldId")==0x0028a000,"leak frame switch"),"Source");
  object map=One(a.Objects,o=>o.GetType().Name=="BFUIDynamicWidgetReferenceEntityData"&&pc.Cast<object>().Any(l=>ReferenceEquals(End(l,"Source"),and)&&ReferenceEquals(End(l,"Target"),o)),"leak map frame");
  if(and.GetType().Name!="AndEntityData")throw new Exception("leak switch is "+and.GetType().Name);var gone=new[]{world,map,and};
  Func<object,bool> hit=o=>gone.Any(g=>ReferenceEquals(End(o,"Source"),g)||ReferenceEquals(End(o,"Target"),g));
  foreach(var n in new[]{"EventConnections","LinkConnections"})foreach(object o in (IList)G(a.RootObject,n))if(hit(o))throw new Exception("leak frame is used in "+n);
  foreach(object o in pc)if(ReferenceEquals(End(o,"Source"),and)&&!ReferenceEquals(End(o,"Target"),world)&&!ReferenceEquals(End(o,"Target"),map))throw new Exception("leak switch has another user");
  int k=0,c=0;for(int i=pc.Count-1;i>=0;i--)if(hit(pc[i])){pc.RemoveAt(i);k++;}
  for(int i=comps.Count-1;i>=0;i--)if(gone.Any(g=>ReferenceEquals(((PointerRef)comps[i]).Internal,g))){comps.RemoveAt(i);c++;}
  if(k!=8||c!=3)throw new Exception("leak frames: "+k+" links, "+c+" parts");foreach(var g in gone)a.RemoveObject(g);return "-3 objects, -8 property links";}
 // bug 2: distance curves of the stock enclosed cannon / enclosed HMG. The flat layer has no direction, so it only serves the crew.
 static readonly float[][] Cannon={new[]{0f,-15f,0f},new[]{26.1f,-15f,-.3f},new[]{94.6f,-30.2f,-.188f},new[]{177.6f,-57f,-.389f}};
 static readonly float[][] Gun={new[]{0f,-13f,0f},new[]{19.4f,-13f,-.4f},new[]{57.3f,-23.6f,-.093f},new[]{150.2f,-47.4f,-.895f},new[]{184.8f,-88f,-1.31f}};
 static readonly float[][] GunStock={new[]{0f,0f,-.712f},new[]{19.4f,-12.8f,-.545f},new[]{57.3f,-23.6f,-.093f},new[]{150.2f,-47.4f,-.895f},new[]{184.8f,-88f,-1.31f}};
 static readonly float[][] Crew={new[]{0f,0f,0f},new[]{10f,-4f,-1f},new[]{18f,-14f,-2f},new[]{28f,-60f,-4f},new[]{40f,-96f,-3f}};

 // nothing at the gun, all of it from 57 m on. Stock = Object + Flat layer (+6 dB) at the loudness of its config: 107 Mark V HMG, 109 its front HMG (DShK).
 static float[][] MgFar(object o,EbxAsset a,float[][] stock,float loud){
  float gain=Convert.ToSingle(G(o,"Gain")),own=Convert.ToSingle(G(a.RootObject,"Loudness")),d=gain+own-loud-6f;if(d<1||d>14)throw new Exception("mg surplus "+d);
  return stock.Select(p=>{float t=Math.Max(0f,Math.Min(1f,(p[0]-3f)/54.3f));return new[]{p[0],Math.Max(-96f,p[1]-d*t),p[2]};}).ToArray();}
 public static string Levels(EbxAsset a){return string.Join(" | ",a.Objects.Where(o=>o.GetType().Name.EndsWith("OutputNodeData")).Select(o=>o.GetType().Name.Replace("OutputNodeData","")+" gain "+G(o,"Gain")+string.Concat(((IList)G(G(o,"AttenuationCurve"),"Points")).Cast<object>().Select(p=>" "+Convert.ToDouble(G(p,"X")).ToString("0")+"m:"+Convert.ToDouble(G(p,"Y")).ToString("0.0")).ToArray())).ToArray());}
 static void Curve(object o,float[][] pts){var c=G(o,"AttenuationCurve");var l=(IList)G(c,"Points");var t=l[0].GetType();l.Clear();foreach(var p in pts){var x=Activator.CreateInstance(t);S(x,"X",p[0]);S(x,"Y",p[1]);S(x,"K",p[2]);l.Add(x);}S(o,"AttenuationCurve",c);}
 static bool Has(object o,int i,double x,double y){var l=(IList)G(G(o,"AttenuationCurve"),"Points");return l.Count>i&&Math.Abs(Convert.ToDouble(G(l[i],"X"))-x)<.1&&Math.Abs(Convert.ToDouble(G(l[i],"Y"))-y)<.1;}
 public static string Sound(string name,EbxAsset a){
  object flat=null,obj=null;foreach(var o in a.Objects){var k=o.GetType().Name;if(k=="FlatOutputNodeData"&&Has(o,1,125.86,-5.47))flat=o;if(k=="ObjectOutputNodeData"&&(Has(o,1,246.75,-24.68)||Has(o,1,82.8,-8.45)))obj=o;}
  if(obj==null){if(flat!=null)throw new Exception("sound "+name+": flat layer without its positional twin");return null;}
  if(flat==null){Curve(obj,MgFar(obj,a,GunStock,107f));return "loop";}
  bool dshk=name.IndexOf("_dshk_",StringComparison.OrdinalIgnoreCase)>=0,mg=dshk||name.EndsWith("_tail",StringComparison.OrdinalIgnoreCase);
  Curve(flat,Crew);S(flat,"MinDistance",Convert.ChangeType(8f,flat.GetType().GetProperty("MinDistance").PropertyType));
  Curve(obj,mg?MgFar(obj,a,Gun,dshk?109f:107f):Cannon);S(obj,"MinDistance",Convert.ChangeType(mg?3f:8f,obj.GetType().GetProperty("MinDistance").PropertyType));
  SetU(obj,"HFDampingObstruction",mg?.94f:.9f);S(obj,"HFDampingOcclusion",Convert.ChangeType(1f,obj.GetType().GetProperty("HFDampingOcclusion").PropertyType));
  return dshk?"dshk":mg?"tail":"shot";}
 public static string Spawner(EbxAsset a){return string.Join(",",a.Objects.Where(o=>o.GetType().Name=="VehicleEntityData").Select(o=>G(o,"SpawnerType").ToString()).ToArray());}
 public static int SetSpawner(EbxAsset a,string v){int n=0;foreach(var o in a.Objects)if(o.GetType().Name=="VehicleEntityData"){S(o,"SpawnerType",Enum.Parse(G(o,"SpawnerType").GetType(),v));n++;}return n;}
 public static string Count(EbxAsset a,string rx){var r=new System.Text.RegularExpressions.Regex(rx);return string.Join(" ",a.Objects.Select(o=>o.GetType().Name).Where(n=>r.IsMatch(n)).GroupBy(n=>n).OrderBy(g=>g.Key).Select(g=>g.Key+"="+g.Count()).ToArray());}
 public static string Values(EbxAsset a,string type,string prop){return string.Join(" ",a.Objects.Where(o=>o.GetType().Name==type).Select(o=>G(o,prop).ToString()).GroupBy(n=>n).Select(g=>g.Key+"x"+g.Count()).ToArray());}
}
