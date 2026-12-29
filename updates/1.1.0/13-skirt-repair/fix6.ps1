[Console]::OutputEncoding=[Text.Encoding]::UTF8;$ProgressPreference='SilentlyContinue';$ErrorActionPreference='Stop'
$StdRoot="$env:STEEL_ROOT";$StdGameDir="$env:STEEL_BF1";$StdLatin1=$true
. "$StdRoot\fw\lib\Bootstrap.ps1" | Out-Null;. "$StdRoot\fw\lib\BaseMods.ps1"
Add-Type -TypeDefinition (Get-Content "$StdRoot\fw\pack\Layout.cs" -Raw)
Add-Type -ReferencedAssemblies "$pwd\FrostySdk.dll",'System.Core' -TypeDefinition @'
using System;using System.Linq;using System.Collections;using System.Collections.Generic;using System.Text;using System.Globalization;using FrostySdk.IO;using FrostySdk.Ebx;
public static class SD{public static Dictionary<string,string> N=new Dictionary<string,string>();public static HashSet<string> Ext=new HashSet<string>();static Dictionary<object,int> ix;
 static string Q(string s){return "\""+s.Replace("\\","\\\\").Replace("\"","\\\"").Replace("\n"," ").Replace("\r"," ")+"\"";}
 static void V(object v,StringBuilder b,int d){if(v==null){b.Append("null");return;}var t=v.GetType();
  if(v is PointerRef){var p=(PointerRef)v;if(p.Type==PointerRefType.Internal){int k;b.Append(ix.TryGetValue(p.Internal,out k)?"{\"ref\":"+k+"}":"{\"ref\":-1}");}else if(p.Type==PointerRefType.External){string g=p.External.FileGuid.ToString(),s;Ext.Add(g);b.Append("{\"ext\":"+Q(N.TryGetValue(g,out s)?s:g)+"}");}else b.Append("null");return;}
  if(v is bool){b.Append((bool)v?"true":"false");return;}if(v is float||v is double){double x=Convert.ToDouble(v);b.Append(double.IsNaN(x)||double.IsInfinity(x)?"null":x.ToString("R",CultureInfo.InvariantCulture));return;}
  if(t.IsPrimitive){b.Append(Convert.ToString(v,CultureInfo.InvariantCulture));return;}
  var l=v as IList;if(l!=null){b.Append("[");int c=0;foreach(object x in l){if(c++>0)b.Append(",");V(x,b,d+1);}b.Append("]");return;}
  if(t.IsEnum||t.Name=="CString"||v is string||t.Name=="Guid"||t.Name=="ResourceRef"||t.Name=="AssetClassGuid"||d>6){b.Append(Q(v.ToString()));return;}
  O(v,b,d);}
 static void O(object o,StringBuilder b,int d){b.Append("{\"_t\":"+Q(o.GetType().Name));foreach(var p in o.GetType().GetProperties()){if(p.GetIndexParameters().Length>0)continue;object v;try{v=p.GetValue(o,null);}catch{continue;}b.Append(","+Q(p.Name)+":");V(v,b,d+1);}b.Append("}");}
 public static string J(string name,EbxAsset a){ix=new Dictionary<object,int>();int i=0;var L=a.Objects.ToList();foreach(object o in L)ix[o]=i++;var b=new StringBuilder("{\"name\":"+Q(name)+",\"guid\":"+Q(a.FileGuid.ToString())+",\"objs\":[");i=0;foreach(object o in L){if(i++>0)b.Append(",");O(o,b,0);}b.Append("]}");return b.ToString();}
 public static int Flip(EbxAsset a,string[] g){int n=0;foreach(object o in a.Objects){var p=o.GetType().GetProperty("WeaponFiring");if(p==null||p.PropertyType!=typeof(PointerRef))continue;var w=(PointerRef)p.GetValue(o,null);if(w.Type!=PointerRefType.External||!g.Contains(w.External.FileGuid.ToString()))continue;var h=o.GetType().GetProperty("SoundsEnabledTunguskaHack");if((bool)h.GetValue(o,null))throw new Exception("on already");h.SetValue(o,true,null);n++;}return n;}}
'@

function To-Bytes($a){for($i=0;$i -lt 12;$i++){$ms=[IO.MemoryStream]::new();$w=[FrostySdk.IO.EbxBaseWriter]::CreateWriter($ms,[FrostySdk.IO.EbxWriteFlags]::None);$w.WriteAsset($a);$b=$ms.ToArray();if(![Layout]::Shuffled($b).Count){return ,$b}};throw 'the writer keeps shuffling fields, run again'}
function From-Bytes([byte[]]$b){$r=[FrostySdk.IO.EbxReader]::CreateReader([IO.MemoryStream]::new($b),$fs,$true);$mi=@($r.GetType().GetMethods()|?{$_.Name -eq 'ReadAsset'})[0];if($mi.IsGenericMethodDefinition){$mi=$mi.MakeGenericMethod([FrostySdk.IO.EbxAsset])};$mi.Invoke($r,$null)}
$out="$StdRoot\Tarnopol\fix6";New-Item -ItemType Directory -Force $out|Out-Null
$st=[IO.File]::Open("$StdRoot\Tarnopol\v8179.fbmod",'Open','Read','Read');$rd=[Frosty.Core.IO.FrostyModReader]::new($st);$null=$rd.ReadModDetails()
$mm=@{};$add=@{};foreach($x in $rd.ReadResources()){if("$($x.Type)" -eq 'Ebx'){$k=$x.Name.ToLower();if($x.IsModified){$mm[$k]=$x};$add[$k]=@($x.AddedBundles)}}
function H32($n){[int][Frosty.Hash.Fnv1]::HashString($n.ToLower())}

$rows=@();
function Pack([byte[]]$b,$f){$c=[FrostySdk.Utils]::CompressFile($b);$k=([FrostySdk.IO.CasReader]::new([IO.MemoryStream]::new($c))).Read();if([Convert]::ToBase64String($k) -ne [Convert]::ToBase64String($b)){throw "compression $f"};[IO.File]::WriteAllBytes("$out\$f",$c)}
function NR($p){$v=$map["$($p.External.FileGuid)"];if(!$v){return $null};$ir=[FrostySdk.IO.EbxImportReference]::new();$ir.FileGuid=$v[0];$ir.ClassGuid=$v[1];[FrostySdk.Ebx.PointerRef]::new($ir)}
$script:ne=0

function Save-Edit($name,[byte[]]$b){$i=$script:ne++;Pack $b "x_$i.bin";$z=From-Bytes $b;[IO.File]::WriteAllText("$out\x_$i.a.json",[SD]::J($name,(Read-ModEbx $rd $mm[$name])));[IO.File]::WriteAllText("$out\x_$i.b.json",[SD]::J($name,$z));$script:rows+="Edit`t$name`tx_$i.bin`t$($b.Length)`t0`t-`t-";$z}
Add-Type -TypeDefinition 'public static class BY{public static int[] Diff(byte[] a,byte[] b){var r=new System.Collections.Generic.List<int>();for(int i=0;i<a.Length&&i<b.Length;i++)if(a[i]!=b[i])r.Add(i);return r.ToArray();}}'

foreach($e in $am.EnumerateEbx()){[SD]::N["$($e.Guid)"]=$e.Name}



Add-Type -ReferencedAssemblies "$pwd\FrostySdk.dll",'System.Core' -TypeDefinition @'
using System;using System.Linq;using System.Collections;using System.Collections.Generic;using FrostySdk.IO;using FrostySdk.Ebx;
public static class SkirtFix{
 public static object G(object o,string n){var p=o.GetType().GetProperty(n);return p==null?null:p.GetValue(o,null);}
 static void S(object o,string n,object v){var p=o.GetType().GetProperty(n);if(p!=null&&p.CanWrite)p.SetValue(o,v,null);}
 static object In(object p){return p is PointerRef&&((PointerRef)p).Type==PointerRefType.Internal?((PointerRef)p).Internal:null;}
 public static object Dup(object q){var n=Activator.CreateInstance(q.GetType());foreach(var p in q.GetType().GetProperties())if(p.CanWrite&&p.GetIndexParameters().Length==0)p.SetValue(n,p.GetValue(q,null),null);return n;}
 public static string T(object o){return o==null?"":o.GetType().Name;}
 public static IList PC(EbxAsset a){IList L=null;foreach(object o in a.Objects){var l=G(o,"PropertyConnections") as IList;if(l!=null&&l.Count>0){if(L!=null)throw new Exception("two lists");L=l;}}return L;}
 public static object V(EbxAsset a){return a.Objects.Cast<object>().Single(o=>T(o)=="VehicleEntityData");}
 public static object[] Skirts(EbxAsset a){return a.Objects.Cast<object>().Where(o=>T(o)=="AngleDamageEntityData"&&(float)G(o,"MaxHealth")==40f).ToArray();}
 public static int F(object c,string n){return Convert.ToInt32(G(c,n));}
 public static object Find(IList L,Func<object,bool> f){var r=new List<object>();foreach(object c in L)if(f(c))r.Add(c);if(r.Count!=1)throw new Exception("find "+r.Count);return r[0];}
 public static object ToPrefab(EbxAsset a){return Find(PC(a),c=>F(c,"TargetFieldId")==0x206d767c&&T(In(G(c,"Source")))=="SyncedBoolEntityData"&&T(In(G(c,"Target")))=="LogicPrefabReferenceObjectData");}
 public static object Sync(EbxAsset a){return In(G(ToPrefab(a),"Source"));}
 public static object ToSync(EbxAsset a){var s=Sync(a);return Find(PC(a),c=>ReferenceEquals(In(G(c,"Target")),s));}
 public static object Or(EbxAsset a){var o=In(G(ToSync(a),"Source"));if(T(o)!="OrEntityData")throw new Exception("or");return o;}
 public static object ToOr(EbxAsset a){var o=Or(a);foreach(object c in PC(a))if(ReferenceEquals(In(G(c,"Target")),o)&&T(In(G(c,"Source")))=="AngleDamageEntityData")return c;throw new Exception("in");}
 public static bool Used(EbxAsset a){var t=In(G(ToPrefab(a),"Target"));foreach(object c in PC(a))if(ReferenceEquals(In(G(c,"Target")),t)&&F(c,"TargetFieldId")==unchecked((int)0xfde176c2))return true;return false;}
 public static void Wire(EbxAsset a,object like,object s,object t,int tf){var n=Dup(like);S(n,"Source",new PointerRef(s));S(n,"Target",new PointerRef(t));S(n,"TargetFieldId",tf);S(n,"TargetField",(CString)("0x"+tf.ToString("x8")));PC(a).Add(n);}
 public static object Prefab(EbxAsset a){return In(G(ToPrefab(a),"Target"));}
 public static bool Free(EbxAsset a,uint f){foreach(object o in a.Objects){var v=G(o,"Flags");if(v is uint&&((uint)v&0x1ffffff)==f)return false;}return true;}
 public static void Flag(object o,uint f){S(o,"Flags",((uint)G(o,"Flags")&0xfe000000)|f);}
 public static void Count(object o,int n){S(o,"InputCount",Convert.ChangeType(n,o.GetType().GetProperty("InputCount").PropertyType));}
 public static int Exp(EbxAsset a,Guid g){int n=0;foreach(object o in a.Objects){var m=o.GetType().GetMethod("GetInstanceGuid");var k=(AssetClassGuid)m.Invoke(o,null);if(k.IsExported&&k.ExportedGuid==g)n++;}return n;}
 public static void Attach(EbxAsset a,object o){((IList)G(V(a),"Components")).Add(new PointerRef(o));}
}
'@
$in=0x0b87d373,0x0b87d370,0x0b87d371,0x0b87d376,0x0b87d377,0x0b87d374,0x0b87d375,0x0b87d37a
foreach($q in @('gameplay/vehicles/ger_a7v_if1/custom_ivf1','gameplay/blueprintbundles/vehicle_custom_ivf1_networkregistry_win32',8,'8fea3d11-4da9-4964-ba5e-ece4e2ba12de'),@('gameplay/vehicles/ger_a7v_is/custom_is2','gameplay/blueprintbundles/vehicle_custom_is2_networkregistry_win32',6,'23e95d09-2a3c-48e1-88f6-5f61bbd7faa9')){
 $a=Read-ModEbx $rd $mm[$q[0]];$z=[SkirtFix]::Skirts($a);if($z.Length -ne $q[2]){throw "skirts $($z.Length)"};if([SkirtFix]::Used($a)){throw 'input taken'}
 $lkP=[SkirtFix]::ToPrefab($a);$lkS=[SkirtFix]::ToSync($a);$lkO=[SkirtFix]::ToOr($a);$pf=[SkirtFix]::Prefab($a);$oldSync=[SkirtFix]::Sync($a)
 $or=[SkirtFix]::Dup([SkirtFix]::Or($a));$sy=[SkirtFix]::Dup($oldSync);$f=[uint32]31950
 foreach($o in $or,$sy){if(![SkirtFix]::Free($a,$f)){throw 'flag'};[SkirtFix]::Flag($o,$f);$f++}
 [SkirtFix]::Count($or,$z.Length);$n=@($a.Objects).Count
 $or.SetInstanceGuid([FrostySdk.Ebx.AssetClassGuid]::new([guid]::Empty,$n));$a.AddObject($or)
 $sy.SetInstanceGuid([FrostySdk.Ebx.AssetClassGuid]::new([guid]$q[3],-1));$a.AddObject($sy)
 if(@($a.Objects).Count -ne $n+2){throw 'add'}
 [SkirtFix]::Attach($a,$or);[SkirtFix]::Attach($a,$sy)
 for($i=0;$i -lt $z.Length;$i++){[SkirtFix]::Wire($a,$lkO,$z[$i],$or,$in[$i])}
 [SkirtFix]::Wire($a,$lkS,$or,$sy,0x00597302);[SkirtFix]::Wire($a,$lkP,$sy,$pf,[BitConverter]::ToInt32([BitConverter]::GetBytes([uint32]4259411650),0))
 $chk=Save-Edit $q[0] (To-Bytes $a)
 $r=Read-ModEbx $rd $mm[$q[1]];$arr=$r.RootObject.Objects;$had=$arr.Count
 $old=@($arr|?{$_.External.FileGuid -eq $a.FileGuid -and $_.External.ClassGuid -eq $oldSync.GetInstanceGuid().ExportedGuid}).Count
 $im=[FrostySdk.IO.EbxImportReference]::new();$im.FileGuid=$a.FileGuid;$im.ClassGuid=[guid]$q[3];$arr.Add([FrostySdk.Ebx.PointerRef]::new($im))
 $rr=Save-Edit $q[1] (To-Bytes $r);$got=@($rr.RootObject.Objects|?{$_.External.FileGuid -eq $chk.FileGuid -and $_.External.ClassGuid -eq [guid]$q[3]}).Count
 $exp=[SkirtFix]::Exp($chk,[guid]$q[3])
 "ok $($q[0]) objects $n -> $(@($chk.Objects).Count) registry $had -> $($rr.RootObject.Objects.Count) stock switch registered $old new registered $got exported $exp"
 if($old -ne 1 -or $got -ne 1 -or $exp -ne 1){throw 'registry'}}
[IO.File]::WriteAllText("$out\list.tsv",($script:rows -join "`n"));$st.Close()
