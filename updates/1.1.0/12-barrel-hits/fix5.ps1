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
$out="$StdRoot\Tarnopol\fix5";New-Item -ItemType Directory -Force $out|Out-Null
$st=[IO.File]::Open("$StdRoot\Tarnopol\v8178.fbmod",'Open','Read','Read');$rd=[Frosty.Core.IO.FrostyModReader]::new($st);$null=$rd.ReadModDetails()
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
public static class BarrelLink{static object G(object o,string n){var p=o.GetType().GetProperty(n);return p==null?null:p.GetValue(o,null);}
 static object In(object p){return p is PointerRef&&((PointerRef)p).Type==PointerRefType.Internal?((PointerRef)p).Internal:null;}
 static object Part(EbxAsset a,uint ix){var r=new List<object>();foreach(object o in a.Objects){if(o.GetType().Name!="PartComponentData")continue;var l=G(o,"HealthStates") as IList;if(l==null||l.Count==0)continue;var h=In(l[0]);if(h!=null&&Convert.ToUInt32(G(h,"PartIndex"))==ix)r.Add(o);}if(r.Count!=1)throw new Exception("part "+ix+" x"+r.Count);return r[0];}
 public static string Add(EbxAsset a){object like=Part(a,3),gun=Part(a,0);IList L=null;foreach(object o in a.Objects){var l=G(o,"LinkConnections") as IList;if(l!=null&&l.Count>0){if(L!=null)throw new Exception("two lists");L=l;}}
  object q=null;foreach(object c in L){var s=In(G(c,"Source"));var t=In(G(c,"Target"));if(s==null||s.GetType().Name!="AngleDamageEntityData")continue;if(ReferenceEquals(t,gun))throw new Exception("already");if(ReferenceEquals(t,like)){if(q!=null)throw new Exception("two");q=c;}}
  if(q==null)throw new Exception("none");var n=Activator.CreateInstance(q.GetType());foreach(var p in q.GetType().GetProperties())if(p.CanWrite&&p.GetIndexParameters().Length==0)p.SetValue(n,p.GetValue(q,null),null);
  n.GetType().GetProperty("Target").SetValue(n,new PointerRef(gun),null);int k=L.Count;L.Add(n);return k+" -> "+L.Count;}}
'@
foreach($n in 'gameplay/vehicles/ger_a7v_tigere/tiger_e_test','gameplay/vehicles/ger_a7v_is/custom_is2','gameplay/vehicles/ger_a7v_if1/custom_ivf1','gameplay/vehicles/ger_a7v_vj/custom_ivj','gameplay/vehicles/ger_a7v_3457/t3457_test','gameplay/vehicles/ger_a7v_3485/t3485_test'){
 $a=Read-ModEbx $rd $mm[$n];$r=[BarrelLink]::Add($a);$null=Save-Edit $n (To-Bytes $a);"ok $n links $r"}
$st.Position=0;$rd2=[Frosty.Core.IO.FrostyModReader]::new($st);$null=$rd2.ReadModDetails();$hit=0
$pl=@(Get-Content "$PSScriptRoot\shr.txt");$rn='gameplay/vehicles/custom_tiger_e/tiger_e_physics_win32'
foreach($x in $rd2.ReadResources()){if("$($x.Type)" -ne 'Res' -or !$x.IsModified -or $x.Name.ToLower() -ne $rn){continue};$hit++
 $b=([FrostySdk.IO.CasReader]::new([IO.MemoryStream]::new($rd2.GetResourceData($x)))).Read();$n=[byte[]]$b.Clone()
 $h=([BitConverter]::ToString([Security.Cryptography.SHA1]::Create().ComputeHash($b)) -replace '-','').ToLower();if($h -ne $pl[0]){throw 'tiger collision differs'}
 foreach($l in $pl[1..($pl.Count-1)]){$o,$v=$l.Split(',');for($i=0;$i -lt 12;$i++){$n[[int]$o+$i]=[Convert]::ToByte($v.Substring(2*$i,2),16)}}
 Pack $n 'r_1.bin';[IO.File]::WriteAllBytes("$out\r_1.new",$n);$script:rows+="Res`t$rn`tr_1.bin`t$($n.Length)`t0`t-`t-";"ok collision changed bytes $([BY]::Diff($b,$n).Count)"}
if($hit -ne 1){throw "collision $hit"}
[IO.File]::WriteAllText("$out\list.tsv",($script:rows -join "`n"));$st.Close()
