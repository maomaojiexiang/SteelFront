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
$out="$StdRoot\Tarnopol\drive3";New-Item -ItemType Directory -Force $out|Out-Null
$st=[IO.File]::Open("$StdRoot\Tarnopol\v8169.fbmod",'Open','Read','Read');$rd=[Frosty.Core.IO.FrostyModReader]::new($st);$null=$rd.ReadModDetails()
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
using System.Collections;using System.Collections.Generic;
public static class MobPick{public static object[] Get(IEnumerable e){var ok=new HashSet<string>{"VehicleConfigData","CombustionEngineConfigData","GearboxConfigData","TrackedSteeringConfig","WheelConfigTrackedData"};var r=new List<object>();foreach(object o in e)if(ok.Contains(o.GetType().Name))r.Add(o);return r.ToArray();}}
'@
$rows0=@(
@{n='gameplay/vehicles/ger_a7v_tigere/tiger_e_test';mass=20000;M=0.98;oM=1;g=@(5.9,4.853,3.992,3.283);sh=@(10.4,15.1,21.6,500);k=0.26;U=0.5},
@{n='gameplay/vehicles/ger_a7v_is/custom_is2';mass=25000;M=1.27;oM=1.32;g=@(5.9,4.962,4.173,3.51);sh=@(10.4,14.8,20.7,500);k=0.24;U=0.5},
@{n='gameplay/vehicles/ger_a7v_if1/custom_ivf1';mass=15000;M=1.18;oM=1.35;g=@(4.9,4.158,3.528,2.994);sh=@(12.5,17.6,24.4,500);k=0.38;U=0.5},
@{n='gameplay/vehicles/ger_a7v_vj/custom_ivj';mass=15000;M=1.12;oM=1.35;g=@(5.0,4.278,3.66,3.132);sh=@(12.2,17.1,23.5,500);k=0.35;U=0.5},
@{n='gameplay/vehicles/ger_a7v_3457/t3457_test';mass=13000;M=1.3;oM=1.5;g=@(4.5,3.721,3.077,2.545);sh=@(13.6,19.7,28.0,500);k=0.5;U=0.5},
@{n='gameplay/vehicles/ger_a7v_3485/t3485_test';mass=13000;M=1.2;oM=1.5;g=@(4.6,3.841,3.208,2.679);sh=@(13.3,19.1,26.9,500);k=0.45;U=0.5}
)
function Same($a,$b){if([Math]::Abs([double]$a-[double]$b) -gt 1e-4){throw "expected $b got $a"}}
foreach($c in $rows0){
 $a=Read-ModEbx $rd $mm[$c.n];$h=@{cfg=0;eng=0;gear=0;steer=0;wheel=0}
 foreach($o in [MobPick]::Get($a.Objects)){switch($o.GetType().Name){
  'VehicleConfigData'{Same $o.BodyMass $c.mass;Same $o.UphillGravityFactor 1
   $o.UphillGravityFactor=[single]$c.U;$o.SpeedForFullUphillGravityEffect=[single]8;$o.SpeedForNoUphillGravityEffect=[single]25;$h.cfg++}
  'CombustionEngineConfigData'{Same $o.EnginePowerMultiplier $c.oM;$o.EnginePowerMultiplier=[single]$c.M;Same $o.InternalAccelerationFactor 1;$o.InternalAccelerationFactor=[single]$c.k
   if($o.TorqueCurvePoints.Count -ne 6 -or $o.RpmCurvePoints[3] -ne 1000){throw 'curve'};$k=0;foreach($v in 525,650,750,690,560,220){$o.TorqueCurvePoints[$k]=[single]$v;$k++};$h.eng++}
  'GearboxConfigData'{if($o.ForwardGearRatios.Count -ne 2 -or $o.ForwardGearSpeeds.Count -ne 2){throw 'gears'};$o.ForwardGearRatios.Clear();$o.ForwardGearSpeeds.Clear();foreach($v in $c.g){$o.ForwardGearRatios.Add([single]$v)};foreach($v in $c.sh){$o.ForwardGearSpeeds.Add([single]$v)};if($o.ForwardGearRatios.Count -ne 4 -or $o.ForwardGearSpeeds.Count -ne 4){throw 'gears2'};$h.gear++}
  'TrackedSteeringConfig'{$h.steer++}
  'WheelConfigTrackedData'{Same $o.RollingResistanceBaseFactor 68;$o.RollingResistanceBaseFactor=[single]50;$h.wheel++}
 }}
 if($h.cfg -ne 1 -or $h.eng -ne 1 -or $h.gear -ne 1 -or $h.steer -ne 3 -or $h.wheel -ne 3){throw "$($c.n) $($h.Values)"}
 $null=Save-Edit $c.n (To-Bytes $a);"ok $($c.n)"
}
[IO.File]::WriteAllText("$out\list.tsv",($script:rows -join "`n"));$st.Close()
