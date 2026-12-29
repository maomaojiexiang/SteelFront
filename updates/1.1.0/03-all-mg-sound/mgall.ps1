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
$out="$StdRoot\Tarnopol\mgall";New-Item -ItemType Directory -Force $out|Out-Null
$st=[IO.File]::Open("$StdRoot\Tarnopol\v8153.fbmod",'Open','Read','Read');$rd=[Frosty.Core.IO.FrostyModReader]::new($st);$null=$rd.ReadModDetails()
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
$cars=@(@('ivf1','custom_ivf1','IVF1_MG34V','mg_1p_spc','mg34_loop_wave'),@('ivj','custom_ivj','IVJ_MG34V','mg_1p_spc','mg34_loop_wave'),@('t3457','custom_t3457','T3457_DTV','mg_1p_spc','dt_loop_wave'),@('t3485','custom_t3485','T3485_DTV','mg_1p_spc','dt_loop_wave'),@('is2','custom_is2','IS2_DShKV','mute_1p_spc','dt_loop_wave'))
foreach($car in $cars){$sh,$cu,$pre,$spn,$lw=$car;$sn="sound/core/vehicles/land/$cu/${sh}_$spn";$map=@{};$src="$env:STEEL_WORK\w_$sh";$tn="sound/core/vehicles/land/$cu/${sh}_$lw";$tc="$((Read-ModEbx $rd $mm[$tn]).RootObject.Chunks[0].ChunkId)";"--- $sh"
 foreach($q in @('HiFi','Sound/Core/Weapons/Shared/HiFi/Weapons_Shared_HiFi_LMG_Wave'),@('BassC','Sound/Core/Weapons/Shared/CoreBass/Weapons_Shared_CoreBass_Close_LMG_Wave'),@('BassD','Sound/Core/Weapons/Shared/CoreBass/Weapons_Shared_CoreBass_Distant_LMG_Wave'),@('Toward','Sound/Core/Weapons/Shared/Towardsmeness/Weapons_Shared_Towardsmeness_Vehicle_MG_Wave'),@('Noise','Sound/Core/Weapons/Shared/Noise/Weapons_Shared_Noise_ClosedVehicle_Close_Wave')){
 $tag,$from=$q;$to="Sound/Core/Vehicles/Land/$cu/${pre}_${tag}_Wave";if($am.GetEbxEntry($to) -or $mm[$to.ToLower()]){throw "taken $to"}
 $stock=$am.GetEbx($am.GetEbxEntry($from));$old="$($stock.FileGuid)";$a=From-Bytes (To-Bytes $stock);$r=$a.RootObject
 $fg=[guid]::NewGuid();$a.SetFileGuid($fg);$cg=[guid]::NewGuid();$r.SetInstanceGuid([FrostySdk.Ebx.AssetClassGuid]::new($cg,-1));$r.Name=$to
 for($i=0;$i -lt $r.Chunks.Count;$i++){$d=[IO.File]::ReadAllBytes("$src\${tag}_$i.chunk");$c=$r.Chunks[$i];if($c.ChunkSize -ne $d.Length){throw "size $tag $i"}
  $b=[guid]::NewGuid().ToByteArray();$b[15]=$b[15] -bor 1;$id=[guid]::new($b);if($am.GetChunkEntry($id)){throw 'chunk id taken'};$c.ChunkId=$id;$r.Chunks[$i]=$c
  Pack $d "c_${sh}_${tag}_$i.bin";$script:rows+="Chunk`t$id`tc_${sh}_${tag}_$i.bin`t$($d.Length)`t$(H32 $to)`t$tn`t$tc"}
 $b=To-Bytes $a;$z=From-Bytes $b;$zg=$z.RootObject.GetInstanceGuid().ExportedGuid;if("$($z.FileGuid)" -ne "$fg" -or "$zg" -ne "$cg" -or $z.RootObject.Name -ne $to -or @($z.Objects).Count -ne 1){throw "readback $tag $zg"}
 Pack $b "e_${sh}_$tag.bin";$script:rows+="Ebx`t$($to.ToLower())`te_${sh}_$tag.bin`t$($b.Length)`t0`t$tn`t$tc";$map[$old]=@($fg,$cg)
 [IO.File]::WriteAllText("$out\e_${sh}_$tag.a.json",[SD]::J($from,$stock));[IO.File]::WriteAllText("$out\e_${sh}_$tag.b.json",[SD]::J($to,$z))}
 $a=From-Bytes (To-Bytes (Read-ModEbx $rd $mm[$sn]));$n=0;$m=0
 foreach($o in $a.Objects){if($o.GetType().Name -eq 'AudioGraphAssetParameterConfigData'){$v=NR $o.Asset;if($v){$o.Asset=$v;$n++}}}
 foreach($o in $a.RootObject.ReferencedData){$v=NR $o.SoundData;if($v){$o.SoundData=$v;$m++}}
 if($n -ne 5 -or $m -ne 5){throw "refs $n $m"}
 if($sh -eq 'is2'){if($a.RootObject.Loudness -ne 105){throw 'loud'};$a.RootObject.Loudness=111;$n=0;foreach($o in $a.Objects){if($o.GetType().Name -eq 'AudioGraphValueParameterConfigData' -and "$([uint32]$o.NameHash)" -eq '193464286'){if($o.Value -ne 599){throw 'rate'};$o.Value=[single]300;$n++}};if($n -ne 1){throw 'rate n'}}
 $z=Save-Edit $sn (To-Bytes $a);$o=@($z.Dependencies|%{"$_"});foreach($k in $map.Keys){if($k -in $o){throw "old ref left $k"};if("$($map[$k][0])" -notin $o){throw 'new ref missing'}};"spc ok loudness $($z.RootObject.Loudness)"}
# IS-2 roof DShK: stock sound path on, its patch audible, the old single shot recordings silent
$veh='gameplay/vehicles/ger_a7v_is/custom_is2';$ff=Read-ModEbx $rd $mm['gameplay/vehicles/custom_is2/dshk_firing'];if([SD]::J('f',$ff) -notmatch '"RateOfFire":\s*300\b'){throw 'dshk rate'};$g=@("$($ff.FileGuid)")
$raw=([FrostySdk.IO.CasReader]::new([IO.MemoryStream]::new($rd.GetResourceData($mm[$veh])))).Read();$b0=To-Bytes (From-Bytes $raw);$p1=From-Bytes $raw;$fl=[SD]::Flip($p1,[string[]]$g);$b1=To-Bytes $p1;$d=[BY]::Diff($b0,$b1)
if($fl -ne 1 -or $d.Count -ne 1 -or $raw.Length -ne $b0.Length -or $raw[$d[0]] -ne 0){throw "is2 flag $fl $($d.Count)"};$o2=[byte[]]$raw.Clone();$o2[$d[0]]=1;$null=Save-Edit $veh $o2;"is2 flag byte $($d[0])"
$sp='sound/core/vehicles/land/custom_is2/is2_'
$a=From-Bytes (To-Bytes (Read-ModEbx $rd $mm[$sp+'mute_1p_patch']));$n=0;foreach($o in $a.Objects){if($o.GetType().Name -eq 'FlatOutputNodeData' -and "$($o.OutputName)" -eq '1p'){if($o.Gain -ne -96){throw 'gain'};$o.Gain=6;$n++}};if($n -ne 1){throw '1p'};$null=Save-Edit ($sp+'mute_1p_patch') (To-Bytes $a)
foreach($q in 'dshk_in','dshk_out'){$a=From-Bytes (To-Bytes (Read-ModEbx $rd $mm[$sp+$q]));$n=0;$a.RootObject.Loudness=40;foreach($o in $a.Objects){if($o.GetType().Name -like '*OutputNodeData'){$o.Gain=-96;foreach($p in $o.AttenuationCurve.Points){$p.Y=[single]-96;$p.K=[single]0};$n++}};if($n -ne 2){throw "outputs $n"};$null=Save-Edit ($sp+$q) (To-Bytes $a)}
$vb=@($add[$veh]);foreach($g1 in (Read-ModEbx $rd $mm[$sp+'mute_1p_patch']).Dependencies){$nm=$byG["$g1"];if($nm){$bb=@($am.GetEbxEntry($nm).Bundles|%{$am.GetBundleEntry($_).Name});if(!(@($add[$nm])|?{$_ -in $vb}) -and !($bb -match 'weaponsbundlecommon|warsaw|uistaticbundle')){"NOT LOADED WITH IS2: $nm"}}}
"is2 bundle $vb"
$rows|Set-Content "$out\list.tsv" -Encoding ascii;$st.Close();"rows $($rows.Count) edits $ne"
