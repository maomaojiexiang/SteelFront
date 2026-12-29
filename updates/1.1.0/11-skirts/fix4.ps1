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
$out="$StdRoot\Tarnopol\fix4";New-Item -ItemType Directory -Force $out|Out-Null
$st=[IO.File]::Open("$StdRoot\Tarnopol\v8177.fbmod",'Open','Read','Read');$rd=[Frosty.Core.IO.FrostyModReader]::new($st);$null=$rd.ReadModDetails()
$mm=@{};$add=@{};foreach($x in $rd.ReadResources()){if("$($x.Type)" -eq 'Ebx'){$k=$x.Name.ToLower();if($x.IsModified){$mm[$k]=$x};$add[$k]=@($x.AddedBundles)}}
function H32($n){[int][Frosty.Hash.Fnv1]::HashString($n.ToLower())}

$rows=@();
function Pack([byte[]]$b,$f){$c=[FrostySdk.Utils]::CompressFile($b);$k=([FrostySdk.IO.CasReader]::new([IO.MemoryStream]::new($c))).Read();if([Convert]::ToBase64String($k) -ne [Convert]::ToBase64String($b)){throw "compression $f"};[IO.File]::WriteAllBytes("$out\$f",$c)}
function NR($p){$v=$map["$($p.External.FileGuid)"];if(!$v){return $null};$ir=[FrostySdk.IO.EbxImportReference]::new();$ir.FileGuid=$v[0];$ir.ClassGuid=$v[1];[FrostySdk.Ebx.PointerRef]::new($ir)}
$script:ne=0

function Save-Edit($name,[byte[]]$b){$i=$script:ne++;Pack $b "x_$i.bin";$z=From-Bytes $b;[IO.File]::WriteAllText("$out\x_$i.a.json",[SD]::J($name,(Read-ModEbx $rd $mm[$name])));[IO.File]::WriteAllText("$out\x_$i.b.json",[SD]::J($name,$z));$script:rows+="Edit`t$name`tx_$i.bin`t$($b.Length)`t0`t-`t-";$z}
Add-Type -TypeDefinition 'public static class BY{public static int[] Diff(byte[] a,byte[] b){var r=new System.Collections.Generic.List<int>();for(int i=0;i<a.Length&&i<b.Length;i++)if(a[i]!=b[i])r.Add(i);return r.ToArray();}}'

foreach($e in $am.EnumerateEbx()){[SD]::N["$($e.Guid)"]=$e.Name}


Add-Type -TypeDefinition @'
using System;using System.Collections;using System.Collections.Generic;
public static class ZonePick{public static object[] At(IEnumerable e){var r=new List<object>();int i=0;foreach(object o in e){if(o.GetType().Name=="AngleDamageEntityData")r.Add(new object[]{i,o});i++;}return r.ToArray();}}
'@
$cars=@(
@{n='gameplay/vehicles/ger_a7v_if1/custom_ivf1';r='gameplay/vehicles/custom_ivf1/ivf1_physics_win32';old='5437810d-e1b9-4733-a4d0-3bded16c12f6';hull=@(22,84,107,60,83,21);tur=@(35,96);hc='2b454315-850e-4707-8157-2f92c1080875';tc='75529256-5cc7-4b47-bd22-12c83b12b50f';parts=@(5,14,9,16,25,26,13,15)},
@{n='gameplay/vehicles/ger_a7v_is/custom_is2';r='gameplay/vehicles/custom_is2/is2_physics_win32';old='afeae1a5-1881-4820-a4e0-728bbc2a0cfa';hull=@();tur=@(31,5,50,77,37,56);hc='';tc='f2334b00-2160-4b0d-a874-1aa07943f157';parts=@(13,15,17,19,21,23)}
)
foreach($c in $cars){
 $a=Read-ModEbx $rd $mm[$c.n];$zones=@{};foreach($z in [ZonePick]::At($a.Objects)){$zones[[int]$z[0]]=$z[1]};$ptr=@{}
 foreach($o in $zones.Values){$ptr["$($o.DamageModifierCurveVehicle.External.FileGuid)"]=$o.DamageModifierCurveVehicle.External}
 foreach($j in @(@($c.hull|%{,@($_,$c.hc)})+@($c.tur|%{,@($_,$c.tc)}))){$o=$zones[$j[0]]
  if(!$o -or $o.MaxHealth -ne 50 -or "$($o.DamageModifierCurveVehicle.External.FileGuid)" -ne $c.old -or !$ptr[$j[1]]){throw "zone $($j[0])"}
  $o.DamageModifierCurveVehicle=[FrostySdk.Ebx.PointerRef]::new($ptr[$j[1]]);$o.MaxHealth=[single]40}
 $null=Save-Edit $c.n (To-Bytes $a);"ok $($c.n)"
}
$st.Position=0;$rd2=[Frosty.Core.IO.FrostyModReader]::new($st);$null=$rd2.ReadModDetails();$hit=0
foreach($x in $rd2.ReadResources()){if("$($x.Type)" -ne 'Res' -or !$x.IsModified){continue};$c=$cars|?{$_.r -eq $x.Name.ToLower()};if(!$c){continue};$hit++
 $b=([FrostySdk.IO.CasReader]::new([IO.MemoryStream]::new($rd2.GetResourceData($x)))).Read();$n=[byte[]]$b.Clone()
 if($b.Length -ne 139756 -or [BitConverter]::ToUInt32($b,40) -ne 5 -or [BitConverter]::ToUInt32($b,44) -ne 3072 -or [BitConverter]::ToUInt32($b,32) -ne 3008 -or [BitConverter]::ToUInt32($b,28) -ne 61){throw 'collision header'}
 for($i=3092;$i -lt 3104;$i++){if($b[$i]){throw 'no room'}}
 [Array]::Copy($b,3088,$n,3092,4);[BitConverter]::GetBytes([uint32]0x77008020).CopyTo($n,3088);[BitConverter]::GetBytes([uint32]6).CopyTo($n,40)
 foreach($p in $c.parts){if($n[3008+$p] -ne 1){throw "part $p"};$n[3008+$p]=4}
 $f="r_$hit.bin";Pack $n $f;[IO.File]::WriteAllBytes("$out\r_$hit.old",$b);[IO.File]::WriteAllBytes("$out\r_$hit.new",$n);$script:rows+="Res`t$($c.r)`t$f`t$($n.Length)`t0`t-`t-";"ok $($c.r) changed bytes $([BY]::Diff($b,$n).Count)"}
if($hit -ne 2){throw "collision files $hit"}
[IO.File]::WriteAllText("$out\list.tsv",($script:rows -join "`n"));$st.Close()
