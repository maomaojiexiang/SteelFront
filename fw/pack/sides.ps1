[Console]::OutputEncoding=[Text.Encoding]::UTF8;$ProgressPreference='SilentlyContinue'
$StdRoot="$env:STEEL_ROOT";$StdGameDir="$env:STEEL_BF1";$StdLatin1=$true
. "$StdRoot\fw\lib\Bootstrap.ps1" | Out-Null
. "$StdRoot\fw\lib\BaseMods.ps1"
Add-Type -ReferencedAssemblies "$pwd\FrostySdk.dll",'System.Core' -TypeDefinition @'
using System;using System.Linq;using System.Collections;using System.Collections.Generic;using FrostySdk.IO;using FrostySdk.Ebx;
public static class W{public static Dictionary<string,string> N=new Dictionary<string,string>();
 static object G(object o,string n){var p=o.GetType().GetProperties().FirstOrDefault(x=>x.Name==n);return p==null?null:p.GetValue(o,null);}
 static string Rf(PointerRef r){string s;var g=r.External.FileGuid.ToString();return N.TryGetValue(g,out s)?s.Split('/').Last():g.Substring(0,8);}
 public static EbxAsset Cur;static string Ix(object o){int i=0;foreach(object x in Cur.Objects){if(ReferenceEquals(x,o))return "#"+i;i++;}return "#?";}
 static string T(object v){var p=(PointerRef)v;if(p.Type!=PointerRefType.Internal)return p.Type.ToString();object o=p.Internal;string n=o.GetType().Name;object b=G(o,"Blueprint");if(b is PointerRef&&((PointerRef)b).Type==PointerRefType.External)n="REF:"+Rf((PointerRef)b);
  foreach(var k in new[]{"UnlockAsset","Unlock","Weapon"}){object u=G(o,k);if(u is PointerRef&&((PointerRef)u).Type==PointerRefType.External)n+="("+Rf((PointerRef)u)+")";}return n+Ix(o);}
 public static string[] D(string tag,EbxAsset a){Cur=a;var r=new List<string>();object ro=a.RootObject;
  foreach(object q in (IEnumerable)G(ro,"PropertyConnections"))r.Add("C\t"+tag+"\tP "+T(G(q,"Source"))+" "+((int)G(q,"SourceFieldId")).ToString("x8")+" -> "+T(G(q,"Target"))+" "+((int)G(q,"TargetFieldId")).ToString("x8"));
  foreach(object q in (IEnumerable)G(ro,"EventConnections"))r.Add("C\t"+tag+"\tE "+T(G(q,"Source"))+" "+G(G(q,"SourceEvent"),"Id")+" -> "+T(G(q,"Target"))+" "+G(G(q,"TargetEvent"),"Id"));return r.ToArray();}}
'@
foreach($e in $am.EnumerateEbx()){[W]::N["$($e.Guid)"]=$e.Name}
$st=[IO.File]::OpenRead("$StdRoot\$($args[0])");$rd=[Frosty.Core.IO.FrostyModReader]::new($st);$null=$rd.ReadModDetails();$mm=@{}
foreach($x in $rd.ReadResources()){if("$($x.Type)" -eq 'Ebx' -and $x.IsModified -and !$x.HasHandler){$mm[$x.Name.ToLower()]=$x}}
foreach($k in @($mm.Keys)){$e=Read-ModEbx $rd $mm[$k];if(![W]::N["$($e.FileGuid)"]){[W]::N["$($e.FileGuid)"]=$k}}
function Get($n){if($mm[$n.ToLower()]){Read-ModEbx $rd $mm[$n.ToLower()]}else{$am.GetEbx($n)}}
Add-Type -ReferencedAssemblies "$pwd\FrostySdk.dll",'System.Core' -TypeDefinition @'
using System;using System.Linq;using System.Collections;using System.Collections.Generic;using FrostySdk.IO;using FrostySdk.Ebx;
public static class PartT{
 static string V(object v){if(v==null)return "null";if(v is PointerRef){var q=(PointerRef)v;return q.Type==PointerRefType.Internal?"->"+q.Internal.GetType().Name:q.Type==PointerRefType.External?"ext:"+q.External.ClassGuid.ToString().Substring(0,8):"nil";}
  var l=v as IList;if(l!=null)return "["+l.Count+"]"+string.Join(",",l.Cast<object>().Take(70).Select(V).ToArray());var t=v.GetType();if(t.Namespace=="FrostySdk.Ebx"&&!t.IsEnum&&t.Name!="CString"){if(t.Name=="LinearTransform")return "T";return "{"+string.Join(";",t.GetProperties().Where(p=>!p.Name.StartsWith("__")).Take(12).Select(p=>p.Name+"="+V(p.GetValue(v,null))).ToArray())+"}";}return v.ToString();}
 public static string[] Dump(string tag,EbxAsset a,string rx){var r=new System.Text.RegularExpressions.Regex(rx);var res=new List<string>();int i=0;foreach(object o in a.Objects){var t=o.GetType();if(r.IsMatch(t.Name))res.Add("P\t"+tag+"\t"+i+"\t"+t.Name+"\t"+string.Join(" ",t.GetProperties().Where(p=>!p.Name.StartsWith("__")&&p.Name!="Components"&&p.Name!="Transform").Select(p=>p.Name+"="+V(p.GetValue(o,null))).ToArray()));i++;}return res.ToArray();}
 public static string[] Unreg(string tag,EbxAsset v,object[] regs){var set=new HashSet<string>();string file=v.FileGuid.ToString();foreach(object r in regs){object ro=((EbxAsset)r).RootObject;foreach(object p in (IEnumerable)ro.GetType().GetProperty("Objects").GetValue(ro,null)){var q=(PointerRef)p;if(q.Type==PointerRefType.External&&q.External.FileGuid.ToString()==file)set.Add(q.External.ClassGuid.ToString());}}
  var res=new List<string>();foreach(object o in v.Objects){if(o.GetType().Name!="SyncedBoolEntityData")continue;object g=o.GetType().GetMethod("GetInstanceGuid").Invoke(o,null);string id=((AssetClassGuid)g).ExportedGuid.ToString();if(!set.Contains(id))res.Add("U\t"+tag+"\t"+id+"\t"+string.Join(" ",o.GetType().GetProperties().Where(p=>!p.Name.StartsWith("__")).Select(p=>p.Name+"="+V(p.GetValue(o,null))).ToArray()));}return res.ToArray();}}
'@

Add-Type -ReferencedAssemblies "$pwd\FrostySdk.dll",'System.Core' -TypeDefinition @'
using System;using System.Linq;using System.Collections.Generic;using FrostySdk.IO;using FrostySdk.Ebx;
public static class Q{public static string[] O(string t,EbxAsset a){int n=0;return a.Objects.Select(o=>"O\t"+t+"\t"+(n++)+"\t"+o.GetType().Name).ToArray();}
 public static string[] Drv(EbxAsset a){var r=new List<string>();foreach(object o in a.Objects){var t=o.GetType();if(t.Name!="DiceShooterVehicleEntryComponentData")continue;if((int)t.GetProperty("EntryOrderNumber").GetValue(o,null)!=0)continue;foreach(var f in new[]{"InputConceptDefinition","InputMapping"})r.Add(f+"\t"+((PointerRef)t.GetProperty(f).GetValue(o,null)).External.FileGuid);}return r.ToArray();}}
'@

Add-Type -ReferencedAssemblies "$pwd\FrostySdk.dll",'System.Core' -TypeDefinition @'
using System;using System.Linq;using System.Collections;using System.Collections.Generic;using FrostySdk.IO;using FrostySdk.Ebx;
public static class R{static object G(object o,string n){var p=o.GetType().GetProperty(n);return p==null?null:p.GetValue(o,null);}
 public static string[] Parts(string t,EbxAsset a){var objs=a.Objects.ToList();var res=new List<string>();int n=0;foreach(object o in objs){if(o.GetType().Name=="PartComponentData"){var hs=((IEnumerable)G(o,"HealthStates")).Cast<PointerRef>().Select(p=>objs.IndexOf(p.Internal)+":"+G(p.Internal,"PartIndex")+"@"+G(p.Internal,"Health")).ToArray();res.Add("PC\t"+t+"\tobj"+n+"\t"+string.Join(" ",hs)+"\tnet="+G(o,"IsNetworkable")+" fragile="+G(o,"IsFragile")+" flags="+G(o,"Flags"));}n++;}return res.ToArray();}
 public static string[] Ref(string t,EbxAsset a){var r=new List<string>();foreach(object o in a.Objects){var ty=o.GetType();if(ty.Name!="DiceShooterVehicleEntryComponentData"||(int)G(o,"EntryOrderNumber")!=0)continue;r.Add("INC\t"+t+"\t"+((PointerRef)G(o,"InputConceptDefinition")).External.FileGuid);}return r.ToArray();}
 public static string[] Acts(string t,EbxAsset a){var r=new List<string>();int m=0;foreach(object o in a.Objects){if(o.GetType().Name!="EntryInputActionMapData")continue;foreach(PointerRef p in (IEnumerable)G(o,"Actions"))r.Add("ACT\t"+t+"\t"+G(o,"ActionMapId")+"\t"+string.Join(" ",p.Internal.GetType().GetProperties().Where(x=>!x.Name.StartsWith("__")).Select(x=>{var v=x.GetValue(p.Internal,null);var l=v as IList;return x.Name+"="+(l==null?""+v:"["+string.Join("|",l.Cast<object>().Select(q=>q is PointerRef?string.Join(",",((PointerRef)q).Internal.GetType().GetProperties().Where(z=>!z.Name.StartsWith("__")).Select(z=>z.Name+":"+z.GetValue(((PointerRef)q).Internal,null))):""+q))+"]");})));m++;}return r.ToArray();}}
'@


Add-Type -ReferencedAssemblies "$pwd\FrostySdk.dll",'System.Core' -TypeDefinition @'
using System;using System.Linq;using System.Collections;using System.Collections.Generic;using FrostySdk.IO;using FrostySdk.Ebx;
public static class UnX{public static Dictionary<string,string> NN;static object G(object o,string n){var p=o.GetType().GetProperty(n);return p==null?null:p.GetValue(o,null);}
 static string R(object v){if(!(v is PointerRef))return ""+v;var p=(PointerRef)v;if(p.Type==PointerRefType.External){string s;return NN.TryGetValue(p.External.FileGuid.ToString(),out s)?s:"ext:"+p.External.FileGuid;}return p.Type==PointerRefType.Internal?"@"+p.Internal.GetType().Name:"nil";}
 public static string F(object o){return string.Join(" ",o.GetType().GetProperties().Where(p=>!p.Name.StartsWith("__")&&p.Name!="Transform").Select(p=>{var v=p.GetValue(o,null);var l=v as IList;return p.Name+"="+(l!=null?"["+string.Join(",",l.Cast<object>().Select(R).ToArray())+"]":R(v));}).ToArray());}
 static void Under(object o,int d,List<string> r){var l=G(o,"Components") as IList;if(l==null||d>5)return;foreach(PointerRef p in l)if(p.Internal!=null){r.Add(new string(' ',d*2)+p.Internal.GetType().Name+" "+R(G(p.Internal,"WeaponFiring")??G(p.Internal,"Weapon")??""));Under(p.Internal,d+1,r);}}
 public static string[] D(string t,EbxAsset a){var r=new List<string>();int i=0;foreach(object o in a.Objects){if(o.GetType().Name=="BFUnlockComponentData"){r.Add("U\t"+t+"\t#"+i+"\t"+F(o));Under(o,1,r);}i++;}return r.ToArray();}
 public static string[] All(EbxAsset a){return a.Objects.Select(o=>"   "+o.GetType().Name+" "+F(o)).ToArray();}}
'@
[UnX]::NN=[W]::N
Add-Type -ReferencedAssemblies "$pwd\FrostySdk.dll",'System.Core' -TypeDefinition @'
using System;using System.Linq;using System.Collections;using System.Collections.Generic;using FrostySdk.IO;using FrostySdk.Ebx;
public static class SpX{static string F(object o){return string.Join(" ",o.GetType().GetProperties().Where(p=>!p.Name.StartsWith("__")).Select(p=>{var v=p.GetValue(o,null);var l=v as IList;if(l!=null)return p.Name+"=["+l.Count+"]"+string.Join(",",l.Cast<object>().Take(6).Select(x=>""+x).ToArray());if(v is PointerRef){var q=(PointerRef)v;return p.Name+"="+(q.Type==PointerRefType.External?"ext:"+q.External.FileGuid:q.Type==PointerRefType.Internal?"@"+q.Internal.GetType().Name:"nil");}return p.Name+"="+v;}).ToArray());}public static string[] D(string t,EbxAsset a,string rx){var r=new List<string>();var R=new System.Text.RegularExpressions.Regex(rx,System.Text.RegularExpressions.RegexOptions.IgnoreCase);int i=0;foreach(object o in a.Objects){if(R.IsMatch(o.GetType().Name))r.Add("O\t"+t+"\t#"+i+" "+o.GetType().Name+" "+F(o));i++;}return r.ToArray();}}
'@


Add-Type -ReferencedAssemblies "$pwd\FrostySdk.dll",'System.Core' -TypeDefinition @'
using System;using System.Linq;using System.Collections;using System.Collections.Generic;using FrostySdk.IO;using FrostySdk.Ebx;
public static class LkS{public static Dictionary<string,string> NN;static object G(object o,string n){var p=o.GetType().GetProperty(n);return p==null?null:p.GetValue(o,null);}
 static string N(EbxAsset a,PointerRef p){if(p.Type!=PointerRefType.Internal)return p.Type.ToString();int i=a.Objects.ToList().FindIndex(x=>ReferenceEquals(x,p.Internal));var b=G(p.Internal,"Blueprint");string s="";if(b is PointerRef&&((PointerRef)b).Type==PointerRefType.External){string q;s=NN.TryGetValue(((PointerRef)b).External.FileGuid.ToString(),out q)?"("+q.Split('/').Last()+")":"";}return p.Internal.GetType().Name+s+"#"+i;}
 public static string[] D(string t,EbxAsset a,string rx){var r=new List<string>();var R=new System.Text.RegularExpressions.Regex(rx);object ro=a.RootObject;
  foreach(var q in new[]{"PropertyConnections","EventConnections"}){var c=G(ro,q) as IEnumerable;if(c==null)continue;foreach(object l in c){string s=N(a,(PointerRef)G(l,"Source"))+" -> "+N(a,(PointerRef)G(l,"Target"));if(!R.IsMatch(s))continue;r.Add("L\t"+t+"\t"+s+" "+(q=="PropertyConnections"?((int)G(l,"SourceFieldId")).ToString("x8")+" "+((int)G(l,"TargetFieldId")).ToString("x8")+" F="+G(l,"Flags"):"EV "+G(G(l,"SourceEvent"),"Id")+" "+G(G(l,"TargetEvent"),"Id")+" "+G(l,"TargetType")));}}
  return r.ToArray();}}
'@
[LkS]::NN=[W]::N



Add-Type -ReferencedAssemblies "$pwd\FrostySdk.dll",'System.Core' -TypeDefinition @'
using System;using System.Linq;using System.Collections;using System.Collections.Generic;using FrostySdk.IO;using FrostySdk.Ebx;
public static class PaX{static object G(object o,string n){var p=o.GetType().GetProperty(n);return p==null?null:p.GetValue(o,null);}
 public static string Up(EbxAsset a,int ix){var L=a.Objects.ToList();object c=L[ix];string r="";for(int d=0;d<9;d++){object f=null;foreach(object o in L){var l=G(o,"Components") as IList;if(l!=null)foreach(PointerRef p in l)if(ReferenceEquals(p.Internal,c))f=o;}if(f==null)break;r+=" < "+f.GetType().Name+"#"+L.IndexOf(f);c=f;}return r;}}
'@


Add-Type -ReferencedAssemblies "$pwd\FrostySdk.dll",'System.Core' -TypeDefinition @'
using System;using System.Linq;using System.Collections;using System.Collections.Generic;using FrostySdk.IO;using FrostySdk.Ebx;
public static class PaY{static object G(object o,string n){var p=o.GetType().GetProperty(n);return p==null?null:p.GetValue(o,null);}
 public static string Up(EbxAsset a,int ix){var L=a.Objects.ToList();object c=L[ix];string r="";for(int d=0;d<9;d++){object f=null;foreach(object o in L){var l=G(o,"Components") as IList;if(l!=null)foreach(PointerRef p in l)if(ReferenceEquals(p.Internal,c))f=o;}if(f==null)break;r+=" < "+f.GetType().Name+"#"+L.IndexOf(f);c=f;}return r;}}
public static class WsX{static object G(object o,string n){var p=o.GetType().GetProperty(n);return p==null?null:p.GetValue(o,null);}
 public static string[] D(EbxAsset a){var r=new List<string>();var L=a.Objects.ToList();object ro=a.RootObject;
  foreach(object q in (IEnumerable)G(ro,"LinkConnections")){var s=(PointerRef)G(q,"Source");var t=(PointerRef)G(q,"Target");object x=s.Internal,y=t.Internal;
   if((x!=null&&x.GetType().Name=="WeaponStateEntityData")||(y!=null&&y.GetType().Name=="WeaponStateEntityData")){int i=x==null?-1:L.FindIndex(z=>ReferenceEquals(z,x)),j=y==null?-1:L.FindIndex(z=>ReferenceEquals(z,y));
    r.Add("LINK "+(x==null?"ext":x.GetType().Name)+"#"+i+" "+G(q,"SourceFieldId")+" -> "+(y==null?"ext":y.GetType().Name)+"#"+j+" "+G(q,"TargetFieldId")+(j<0?"":PaY.Up(a,j)));}}
  for(int i=0;i<L.Count;i++)if(L[i].GetType().Name=="WeaponStateEntityData"){r.Add("READER #"+i+" up:"+PaY.Up(a,i));}
  return r.ToArray();}}
'@



Add-Type -ReferencedAssemblies "$pwd\FrostySdk.dll",'System.Core' -TypeDefinition @'
using System;using System.Linq;using System.Collections;using System.Collections.Generic;using FrostySdk.IO;using FrostySdk.Ebx;
public static class FlX{static object G(object o,string n){var p=o.GetType().GetProperty(n);return p==null?null:p.GetValue(o,null);}
 public static string[] D(string tag,EbxAsset a){var need=new Dictionary<object,int>();object ro=a.RootObject;
  Action<object,int> add=(p,b)=>{var q=(PointerRef)p;if(q.Type!=PointerRefType.Internal)return;int v;need.TryGetValue(q.Internal,out v);need[q.Internal]=v|b;};
  var pc=G(ro,"PropertyConnections") as IEnumerable;if(pc!=null)foreach(object q in pc){int r=(int)(Convert.ToUInt32(G(q,"Flags"))&7);add(G(q,"Target"),r==1?12:r==2?4:r==3?8:r==4?4:r==5?4:0);}
  var ec=G(ro,"EventConnections") as IEnumerable;if(ec!=null)foreach(object q in ec){string r=G(q,"TargetType").ToString();add(G(q,"Target"),r.EndsWith("ClientAndServer")?3:r.EndsWith("_Client")?1:r.EndsWith("_Server")?2:0);}
  var res=new List<string>();int ok=0,mi=0,ex=0,i=-1;foreach(object o in a.Objects){i++;object f=G(o,"Flags");if(f==null||!need.ContainsKey(o))continue;int h=(int)((Convert.ToUInt32(f)>>25)&15),n=need[o];string rl=""+G(o,"Realm");if((n&~h)!=0){mi++;res.Add("  MISS "+tag+" "+o.GetType().Name+"#"+i+" "+rl+" has "+h+" needs "+n);}else if(h!=n)ex++;else ok++;}
  res.Insert(0,"== "+tag+" exact "+ok+" more "+ex+" missing "+mi);return res.ToArray();}}
'@


$bad=0;$known='t3485_barrage_flare EventSplitterEntityData','custom_ivj TransformQueryEntityData'
foreach($k in @($mm.Keys|?{$_ -match '^gameplay/vehicles/(ger_a7v_|custom_)' -and $_ -notmatch 'mesh|unlock|firing|physics|skin'}|sort)){try{$x=Read-ModEbx $rd $mm[$k]}catch{"  unreadable $k";$bad++;continue};if($x.RootObject.GetType().Name -match 'Blueprint|Prefab'){$l=[FlX]::D($k.Split('/')[-1],$x);foreach($q in @($l|select -Skip 1)){if(@($known|?{$q -like "*$_*"}).Count){"known$q"}else{$bad++;$q}};$n++}}
$st.Close();"SIDES files $n missing $bad";if($bad -or !$n){exit 1}
