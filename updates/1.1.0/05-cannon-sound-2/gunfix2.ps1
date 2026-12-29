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
$out="$StdRoot\Tarnopol\gunfix2";New-Item -ItemType Directory -Force $out|Out-Null
$st=[IO.File]::Open("$StdRoot\Tarnopol\v8155.fbmod",'Open','Read','Read');$rd=[Frosty.Core.IO.FrostyModReader]::new($st);$null=$rd.ReadModDetails()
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

$inv=[Globalization.CultureInfo]::InvariantCulture;function F($x){[single]::Parse($x,$inv)}
foreach($l in Get-Content "$env:STEEL_WORK\plan2.tsv"){if(!$l.Trim()){continue};$sh,$cu,$shot,$amp,$ia,$noi,$pit,$loud,$ins=$l.Split("`t");"--- $sh amp $amp stock noise $noi inside $ia"
 $src="$env:STEEL_WORK\gv\w_$sh";$tn="sound/core/vehicles/land/$cu/${sh}_${shot}_wave";$tmpl=Read-ModEbx $rd $mm[$tn];$tc="$($tmpl.RootObject.Chunks[0].ChunkId)";$map=@{}
 $tags=@('Muzzle','Far');if($ins -eq '1'){$tags+='Inside'}
 foreach($tag in $tags){$to="Sound/Core/Vehicles/Land/$cu/$($sh.ToUpper())_Cannon_${tag}_Wave";if($am.GetEbxEntry($to) -or $mm[$to.ToLower()]){throw "taken $to"}
  $a=From-Bytes (To-Bytes $tmpl);$r=$a.RootObject;$fg=[guid]::NewGuid();$cg=[guid]::NewGuid();$a.SetFileGuid($fg);$r.SetInstanceGuid([FrostySdk.Ebx.AssetClassGuid]::new($cg,-1));$r.Name=$to;if($r.Chunks.Count -ne 4){throw 'chunks'}
  for($i=0;$i -lt 4;$i++){$d=[IO.File]::ReadAllBytes("$src\${tag}_$i.chunk");$c=$r.Chunks[$i];if($c.ChunkSize -ne $d.Length){throw "size $tag $i"};$b=[guid]::NewGuid().ToByteArray();$b[15]=$b[15] -bor 1;$id=[guid]::new($b);if($am.GetChunkEntry($id)){throw 'chunk id taken'};$c.ChunkId=$id;$r.Chunks[$i]=$c
   Pack $d "c_${sh}_${tag}_$i.bin";$script:rows+="Chunk`t$id`tc_${sh}_${tag}_$i.bin`t$($d.Length)`t$(H32 $to)`t$tn`t$tc"}
  $b=To-Bytes $a;$z=From-Bytes $b;if("$($z.FileGuid)" -ne "$fg" -or "$($z.RootObject.GetInstanceGuid().ExportedGuid)" -ne "$cg" -or $z.RootObject.Name -ne $to){throw "readback $tag"}
  Pack $b "e_${sh}_$tag.bin";$script:rows+="Ebx`t$($to.ToLower())`te_${sh}_$tag.bin`t$($b.Length)`t0`t$tn`t$tc";[IO.File]::WriteAllText("$out\e_${sh}_$tag.a.json",[SD]::J($tn,$tmpl));[IO.File]::WriteAllText("$out\e_${sh}_$tag.b.json",[SD]::J($to,$z))
  $ir=[FrostySdk.IO.EbxImportReference]::new();$ir.FileGuid=$fg;$ir.ClassGuid=$cg;$map[$tag]=@("$fg",[FrostySdk.Ebx.PointerRef]::new($ir))}
 $sn="sound/core/vehicles/land/$cu/$($sh)_cannon_spc";$a=From-Bytes (To-Bytes (Read-ModEbx $rd $mm[$sn]));if($a.RootObject.Loudness -ne (F $loud)){throw "loud $($a.RootObject.Loudness)"}
 $A1=@{'2832253454'='Muzzle';'3515898921'='Far'};$X=@{'2006357470'=$amp;'59074154'=$pit;'2299667658'=$noi};if($ins -eq '1'){$A1['3353200366']='Inside';$X['1923703991']=$ia;$X['3282327949']=$pit}
 $n=0;$m=0;$oldg=@{};foreach($o in $a.Objects){$t=$o.GetType().Name;if($t -notlike 'AudioGraph*ParameterConfigData'){continue};$h="$([uint32]$o.NameHash)"
  if($t -eq 'AudioGraphAssetParameterConfigData' -and $A1[$h]){$oldg["$($o.Asset.External.FileGuid)"]=$map[$A1[$h]][1];$o.Asset=$map[$A1[$h]][1];$n++}elseif($t -eq 'AudioGraphValueParameterConfigData' -and $X[$h]){$o.Value=F $X[$h];$n++}}
 foreach($o in $a.RootObject.ReferencedData){$v=$oldg["$($o.SoundData.External.FileGuid)"];if($v){$o.SoundData=$v;$m++}}
 if($n -ne $A1.Count+$X.Count -or $m -ne $A1.Count){throw "spc $n $m"};$z=Save-Edit $sn (To-Bytes $a);$dp=@($z.Dependencies|%{"$_"});foreach($k in $oldg.Keys){if($k -in $dp){throw 'old ref left'}};foreach($k in $map.Values){if($k[0] -notin $dp){throw 'new ref missing'}};"spc ok $n fields"}
$rows|Set-Content "$out\list.tsv" -Encoding ascii;$st.Close();"rows $($rows.Count) edits $ne"
