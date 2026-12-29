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
$out="$StdRoot\Tarnopol\gunfix";New-Item -ItemType Directory -Force $out|Out-Null
$st=[IO.File]::Open("$StdRoot\Tarnopol\v8154.fbmod",'Open','Read','Read');$rd=[Frosty.Core.IO.FrostyModReader]::new($st);$null=$rd.ReadModDetails()
$mm=@{};$add=@{};foreach($x in $rd.ReadResources()){if("$($x.Type)" -eq 'Ebx'){$k=$x.Name.ToLower();if($x.IsModified){$mm[$k]=$x};$add[$k]=@($x.AddedBundles)}}
foreach($q in 'sound/core/weapons/shared/shells/weapons_shared_shells_lmg_interior_wave','sound/core/weapons/sourcepatches/weapon_sourcepatch_enclosed_hmg','sound/core/weapons/shared/towardsmeness/weapons_shared_towardsmeness_vehicle_mg_wave','sound/core/weapons/shared/noise/weapons_shared_noise_closedvehicle_close_wave'){if(@($add[$q]) -notcontains 2136983525){"WARN not in the car bundle: $q"}}

function H32($n){[int][Frosty.Hash.Fnv1]::HashString($n.ToLower())}
if((H32 'Sound/Core/Vehicles/Land/Custom_Tiger_E/Tiger_E_MG34_Loop_Wave') -ne 729163577){throw 'name hash'}
$rows=@();
function Pack([byte[]]$b,$f){$c=[FrostySdk.Utils]::CompressFile($b);$k=([FrostySdk.IO.CasReader]::new([IO.MemoryStream]::new($c))).Read();if([Convert]::ToBase64String($k) -ne [Convert]::ToBase64String($b)){throw "compression $f"};[IO.File]::WriteAllBytes("$out\$f",$c)}
function NR($p){$v=$map["$($p.External.FileGuid)"];if(!$v){return $null};$ir=[FrostySdk.IO.EbxImportReference]::new();$ir.FileGuid=$v[0];$ir.ClassGuid=$v[1];[FrostySdk.Ebx.PointerRef]::new($ir)}
$script:ne=0

function Save-Edit($name,[byte[]]$b){$i=$script:ne++;Pack $b "x_$i.bin";$z=From-Bytes $b;[IO.File]::WriteAllText("$out\x_$i.a.json",[SD]::J($name,(Read-ModEbx $rd $mm[$name])));[IO.File]::WriteAllText("$out\x_$i.b.json",[SD]::J($name,$z));$script:rows+="Edit`t$name`tx_$i.bin`t$($b.Length)`t0`t-`t-";$z}
Add-Type -TypeDefinition 'public static class BY{public static int[] Diff(byte[] a,byte[] b){var r=new System.Collections.Generic.List<int>();for(int i=0;i<a.Length&&i<b.Length;i++)if(a[i]!=b[i])r.Add(i);return r.ToArray();}}'
$byG=@{};foreach($e in $am.EnumerateEbx()){$byG["$($e.Guid)"]=$e.Name.ToLower()}

$base='Sound/Core/Weapons/Vehicle/75mm/Weapons_Vehicle_75mm_SPC';$old37="$($am.GetEbxEntry('Sound/Core/Weapons/Vehicle/37mm/Weapons_Vehicle_37mm_SPC').Guid)"
$vehs=@{ivf1='gameplay/vehicles/ger_a7v_if1/custom_ivf1';ivj='gameplay/vehicles/ger_a7v_vj/custom_ivj';t3457='gameplay/vehicles/ger_a7v_3457/t3457_test';t3485='gameplay/vehicles/ger_a7v_3485/t3485_test';tiger_e='gameplay/vehicles/ger_a7v_tigere/tiger_e_test';is2='gameplay/vehicles/ger_a7v_is/custom_is2'}
$guns=@{ivf1=@('ivf1_ca_firing','kwk37_he_firing');ivj=@('kwk40_ap_firing');t3457=@('zis4_he_firing');t3485=@('zis53_ap_firing','zis53_he_firing');tiger_e=@('kwk36_he_firing','kwk36_ap_firing');is2=@('d25t_he_firing','d25t_tier1','d25t_tier2')}
$inv=[Globalization.CultureInfo]::InvariantCulture
foreach($l in Get-Content "$env:STEEL_WORK\plan.tsv"){if(!$l.Trim()){continue};$sh,$cu,$shot,$amp,$loud,$pit=$l.Split("`t");"--- $sh amp $amp loudness $loud"
 $own=Read-ModEbx $rd $mm["sound/core/vehicles/land/$cu/${sh}_${shot}_wave"];$tn="sound/core/vehicles/land/$cu/${sh}_${shot}_wave"
 $to="Sound/Core/Vehicles/Land/$cu/$($sh.ToUpper())_Cannon_SPC";if($am.GetEbxEntry($to) -or $mm[$to.ToLower()]){throw "taken $to"}
 $stock=$am.GetEbx($am.GetEbxEntry($base));$a=From-Bytes (To-Bytes $stock);$r=$a.RootObject;$fg=[guid]::NewGuid();$cg=[guid]::NewGuid();$a.SetFileGuid($fg);$r.SetInstanceGuid([FrostySdk.Ebx.AssetClassGuid]::new($cg,-1));$r.Name=$to
 if($r.Loudness -ne 105){throw 'stock loudness'};$r.Loudness=[single]::Parse($loud,$inv)
 $ir=[FrostySdk.IO.EbxImportReference]::new();$ir.FileGuid=$own.FileGuid;$ir.ClassGuid=$own.RootObject.GetInstanceGuid().ExportedGuid;$pr=[FrostySdk.Ebx.PointerRef]::new($ir);$body=$null;$n=0;$m=0
 foreach($o in $a.Objects){$t=$o.GetType().Name;if($t -eq 'AudioGraphAssetParameterConfigData' -and "$([uint32]$o.NameHash)" -eq '2832253454'){$body="$($o.Asset.External.FileGuid)";$o.Asset=$pr;$n++}
  if($t -eq 'AudioGraphValueParameterConfigData'){if("$([uint32]$o.NameHash)" -eq '3270957677'){$o.Value=[single]::Parse($pit,$inv);$n++};if("$([uint32]$o.NameHash)" -eq '2006357470'){$o.Value=[single]::Parse($amp,$inv);$n++}}}
 foreach($o in $r.ReferencedData){if("$($o.SoundData.External.FileGuid)" -eq $body){$o.SoundData=$pr;$m++}}
 if($n -ne 3 -or $m -ne 1){throw "spc fields $n $m"}
 $b=To-Bytes $a;$z=From-Bytes $b;if("$($z.FileGuid)" -ne "$fg" -or "$($z.RootObject.GetInstanceGuid().ExportedGuid)" -ne "$cg" -or @($z.Objects).Count -ne @($stock.Objects).Count){throw 'spc readback'};$dp=@($z.Dependencies|%{"$_"});if($body -in $dp -or "$($own.FileGuid)" -notin $dp){throw 'spc refs'}
 Pack $b "e_$sh.bin";$script:rows+="Ebx`t$($to.ToLower())`te_$sh.bin`t$($b.Length)`t0`t$tn`t-";[IO.File]::WriteAllText("$out\e_$sh.a.json",[SD]::J($base,$stock));[IO.File]::WriteAllText("$out\e_$sh.b.json",[SD]::J($to,$z))
 $vb=@($add[$vehs[$sh]]);$pg="$($stock.RootObject.Sound.External.FileGuid)";foreach($g1 in $dp+@($am.GetEbx($am.GetEbxEntry([guid]$pg)).Dependencies|%{"$_"})|select -Unique){$nm=$byG[$g1];if($nm){$bb=@($am.GetEbxEntry($nm).Bundles|%{$am.GetBundleEntry($_).Name});if(!(@($add[$nm])|?{$_ -in $vb}) -and !($bb -match 'weaponsbundlecommon|warsaw|uistaticbundle')){"NOT LOADED: $nm"}}}
 $gf=@();foreach($f in $guns[$sh]){$fn="gameplay/vehicles/$cu/$f";$a=From-Bytes (To-Bytes (Read-ModEbx $rd $mm[$fn]));$n=0;foreach($o in $a.Objects){if($o.GetType().Name -eq 'FiringFunctionData' -and "$($o.Sound.External.FileGuid)" -eq $old37){$ir=[FrostySdk.IO.EbxImportReference]::new();$ir.FileGuid=$fg;$ir.ClassGuid=$cg;$o.Sound=[FrostySdk.Ebx.PointerRef]::new($ir);$n++}};if($n -ne 1){throw "$f sound $n"};$null=Save-Edit $fn (To-Bytes $a);$gf+="$($a.FileGuid)"}
 $v=$vehs[$sh];$raw=([FrostySdk.IO.CasReader]::new([IO.MemoryStream]::new($rd.GetResourceData($mm[$v])))).Read();$seen=@();$d=@();$fl=0;for($try=0;$try -lt 10 -and $d.Count -ne $gf.Count;$try++){$b0=To-Bytes (From-Bytes $raw);$seen+=,$b0;$p1=From-Bytes $raw;$fl=[SD]::Flip($p1,[string[]]$gf);$b1=To-Bytes $p1;foreach($s0 in $seen){$d=@([BY]::Diff($s0,$b1));if($d.Count -eq $gf.Count){break}}}
 if($fl -ne $gf.Count -or $d.Count -ne $fl -or $raw.Length -ne $b0.Length){throw "flags $fl $($d.Count)"};$o2=[byte[]]$raw.Clone();foreach($x in $d){if($raw[$x] -ne 0){throw 'flag byte'};$o2[$x]=1};$null=Save-Edit $v $o2;"$fl guns: stock sound path on"
 $q="sound/core/vehicles/land/$cu/${sh}_$shot";$a=From-Bytes (To-Bytes (Read-ModEbx $rd $mm[$q]));$n=0;$a.RootObject.Loudness=40;foreach($o in $a.Objects){if($o.GetType().Name -like '*OutputNodeData'){$o.Gain=-96;foreach($p in $o.AttenuationCurve.Points){$p.Y=[single]-96;$p.K=[single]0};$n++}};if($n -ne 2){throw 'shot outputs'};$null=Save-Edit $q (To-Bytes $a)
}
$rows|Set-Content "$out\list.tsv" -Encoding ascii;$st.Close();"rows $($rows.Count) edits $ne"
