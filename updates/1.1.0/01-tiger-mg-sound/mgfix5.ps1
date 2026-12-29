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
$out="$StdRoot\Tarnopol\mgfix5";New-Item -ItemType Directory -Force $out|Out-Null
$st=[IO.File]::Open("$StdRoot\release\SteelFront-1.0.1\SteelFront-1.0.1.fbmod",'Open','Read','Read');$rd=[Frosty.Core.IO.FrostyModReader]::new($st);$null=$rd.ReadModDetails()
$mm=@{};$add=@{};foreach($x in $rd.ReadResources()){if("$($x.Type)" -eq 'Ebx'){$k=$x.Name.ToLower();if($x.IsModified){$mm[$k]=$x};$add[$k]=@($x.AddedBundles)}}
foreach($q in 'sound/core/weapons/shared/shells/weapons_shared_shells_lmg_interior_wave','sound/core/weapons/sourcepatches/weapon_sourcepatch_enclosed_hmg','sound/core/weapons/shared/towardsmeness/weapons_shared_towardsmeness_vehicle_mg_wave','sound/core/weapons/shared/noise/weapons_shared_noise_closedvehicle_close_wave'){if(@($add[$q]) -notcontains 2136983525){"WARN not in the car bundle: $q"}}
$rows=@();$sha=[Security.Cryptography.SHA1]::Create()
function Edit($name,[scriptblock]$do){
 $a=From-Bytes (To-Bytes (Read-ModEbx $rd $mm[$name]));$j0=[SD]::J($name,(Read-ModEbx $rd $mm[$name]));$n=& $do $a;$b=To-Bytes $a;$r=From-Bytes $b;$j1=[SD]::J($name,$r)
 $c=[FrostySdk.Utils]::CompressFile($b);$k=([FrostySdk.IO.CasReader]::new([IO.MemoryStream]::new($c))).Read();if([Convert]::ToBase64String($k) -ne [Convert]::ToBase64String($b)){throw 'compression'}
 $i=$script:rows.Count;[IO.File]::WriteAllBytes("$out\$i.bin",$c);[IO.File]::WriteAllText("$out\$i.a.json",$j0);[IO.File]::WriteAllText("$out\$i.b.json",$j1)
 $script:rows+="$name`t$i`t$($b.Length)";"$($name.Split('/')[-1]): $n"}

$cars=@(
 @('gameplay/vehicles/ger_a7v_tigere/tiger_e_test','custom_tiger_e','tiger_e','mg34',599),
 @('gameplay/vehicles/ger_a7v_if1/custom_ivf1','custom_ivf1','ivf1','mg34',480),
 @('gameplay/vehicles/ger_a7v_vj/custom_ivj','custom_ivj','ivj','mg34',599),
 @('gameplay/vehicles/ger_a7v_3457/t3457_test','custom_t3457','t3457','dt',599),
 @('gameplay/vehicles/ger_a7v_3485/t3485_test','custom_t3485','t3485','dt',480))
foreach($c in $cars){
 $veh,$cu,$sh,$gun,$rpm=$c;$sn="sound/core/vehicles/land/$cu/${sh}_";"--- $sh"
 $script:fire=@();$script:rpm=[single]$rpm
 $spg="$((Read-ModEbx $rd $mm[$sn+'mg_1p_spc']).FileGuid)"
 foreach($f in "${gun}_firing","${gun}_hull_firing"){$fa=Read-ModEbx $rd $mm["gameplay/vehicles/$cu/$f"];$script:fire+="$($fa.FileGuid)"
  if(@($fa.Dependencies|?{"$_" -eq $spg}).Count -ne 1){throw "$f does not use the car's own sound"}
  if([SD]::J($f,$fa) -notmatch ('"RateOfFire":\s*'+$rpm+'\b')){throw "$f rate"}}
 Edit $veh {param($a)$n=[SD]::Flip($a,[string[]]$script:fire);if($n -ne 2){throw "weapons $n"};"$n machine guns: stock sound path on"}
 Edit ($sn+'mg_1p_patch') {param($a)$n=0;foreach($o in $a.Objects){if($o.GetType().Name -eq 'FlatOutputNodeData' -and "$($o.OutputName)" -eq '1p'){if($o.Gain -ne 12){throw 'gain'};$o.Gain=6;$n++}};if($n -ne 1){throw '1p'};'1p gain back to the stock 6'}
 Edit ($sn+'mg_1p_spc') {param($a)if($a.RootObject.Loudness -ne 105){throw 'loudness'};$a.RootObject.Loudness=109;$n=0;foreach($o in $a.Objects){if($o.GetType().Name -eq 'AudioGraphValueParameterConfigData' -and "$([uint32]$o.NameHash)" -eq '193464286'){if($o.Value -ne 599){throw 'rate param'};$o.Value=$script:rpm;$n++}};if($n -ne 1){throw "rate n $n"};"loudness 105 -> 109, rate $script:rpm"}
 foreach($q in "${gun}_loop","${gun}_tail"){Edit ($sn+$q) {param($a)$n=0;$a.RootObject.Loudness=40;foreach($o in $a.Objects){if($o.GetType().Name -like '*OutputNodeData'){$o.Gain=-96;foreach($p in $o.AttenuationCurve.Points){$p.Y=[single]-96;$p.K=[single]0};$n++}};if(!$n){throw 'outputs'};"$n outputs silent"}}
}
$rows|Set-Content "$out\list.tsv" -Encoding ascii;$st.Close()
