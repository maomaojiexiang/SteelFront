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
$out="$StdRoot\Tarnopol\fix1";New-Item -ItemType Directory -Force $out|Out-Null
$st=[IO.File]::Open("$StdRoot\Tarnopol\v8172.fbmod",'Open','Read','Read');$rd=[Frosty.Core.IO.FrostyModReader]::new($st);$null=$rd.ReadModDetails()
$mm=@{};$add=@{};foreach($x in $rd.ReadResources()){if("$($x.Type)" -eq 'Ebx'){$k=$x.Name.ToLower();if($x.IsModified){$mm[$k]=$x};$add[$k]=@($x.AddedBundles)}}
function H32($n){[int][Frosty.Hash.Fnv1]::HashString($n.ToLower())}

$rows=@();
function Pack([byte[]]$b,$f){$c=[FrostySdk.Utils]::CompressFile($b);$k=([FrostySdk.IO.CasReader]::new([IO.MemoryStream]::new($c))).Read();if([Convert]::ToBase64String($k) -ne [Convert]::ToBase64String($b)){throw "compression $f"};[IO.File]::WriteAllBytes("$out\$f",$c)}
function NR($p){$v=$map["$($p.External.FileGuid)"];if(!$v){return $null};$ir=[FrostySdk.IO.EbxImportReference]::new();$ir.FileGuid=$v[0];$ir.ClassGuid=$v[1];[FrostySdk.Ebx.PointerRef]::new($ir)}
$script:ne=0

function Save-Edit($name,[byte[]]$b){$i=$script:ne++;Pack $b "x_$i.bin";$z=From-Bytes $b;[IO.File]::WriteAllText("$out\x_$i.a.json",[SD]::J($name,(Read-ModEbx $rd $mm[$name])));[IO.File]::WriteAllText("$out\x_$i.b.json",[SD]::J($name,$z));$script:rows+="Edit`t$name`tx_$i.bin`t$($b.Length)`t0`t-`t-";$z}
Add-Type -TypeDefinition 'public static class BY{public static int[] Diff(byte[] a,byte[] b){var r=new System.Collections.Generic.List<int>();for(int i=0;i<a.Length&&i<b.Length;i++)if(a[i]!=b[i])r.Add(i);return r.ToArray();}}'

foreach($e in $am.EnumerateEbx()){[SD]::N["$($e.Guid)"]=$e.Name}


function HashId($n){$x=[uint32]5381;foreach($c in [Text.Encoding]::ASCII.GetBytes($n)){$x=[uint32]((([uint64]$x*33) -band 0xffffffffL) -bxor $c)};[BitConverter]::ToInt32([BitConverter]::GetBytes($x),0)}
function PRef($a,$o){[FrostySdk.Ebx.PointerRef]::new([object]$o)}
function PC($a,$s,[int]$sf,$t,[int]$tf,[uint32]$flags){$l=$a.RootObject.PropertyConnections;$c=[Activator]::CreateInstance($l[0].GetType());$c.Source=$s;$c.Target=$t;$c.SourceFieldId=$sf;$c.TargetFieldId=$tf;$c.Flags=$flags;$l.Add($c)}
function Typ($a,$t){,@($a.Objects|?{$_.GetType().Name -eq $t})}
function FB([double]$v){[BitConverter]::ToInt32([BitConverter]::GetBytes([single]$v),0)}

$S="$env:STEEL_WORK"
foreach($sh in 'tiger_e','is2','ivf1','ivj','t3457','t3485'){$p="sound/core/vehicles/land/custom_$sh/${sh}_"
 foreach($q in 'idle','low_rpm','high_rpm','start'){if($q -eq 'start' -and $sh -notin 'tiger_e','ivf1','ivj'){continue}
  $f=if($q -eq 'start'){"$S\ew2\${sh}_start.chunk"}else{"$S\ew\${sh}_$q.chunk"};$w=Read-ModEbx $rd $mm["$p${q}_wave"];$c=$w.RootObject.Chunks;$d=[IO.File]::ReadAllBytes($f);if($c.Count -ne 1 -or $c[0].ChunkSize -ne $d.Length){throw "loop $sh $q"};Pack $d "l_${sh}_$q.bin";$script:rows+="Loop`t$("$($c[0].ChunkId)")`tl_${sh}_$q.bin`t$($d.Length)`t0`t-`t-"}
 $a=From-Bytes (To-Bytes (Read-ModEbx $rd $mm["${p}engine"]));if($a.RootObject.Loudness -ne 108){throw 'loud'};$a.RootObject.Loudness=[single]110;$null=Save-Edit "${p}engine" (To-Bytes $a)}
$cr=@($mm.Keys|?{$_ -match '/tank_crosshairs_(tiger_e|is2|ivf1|ivj|t3457|t3485|maus)$'}|sort);if($cr.Count -ne 7){throw "crosshairs $($cr.Count)"}
foreach($k in $cr){$a=From-Bytes (To-Bytes (Read-ModEbx $rd $mm[$k]));$own=$k.Split('_')[-1];$g=@(Typ $a 'AndEntityData'|%{$_}|?{$_.Flags -eq 138686490});if($g.Count -ne 1 -or $g[0].InputCount -ne 2){throw "stock gate $k"}
 $wd=@($a.Objects|?{$_.GetType().Name -eq 'BFUIDynamicHudWidgetReferenceEntityData' -and !$am.GetEbxEntry([guid]"$($_.Blueprint.External.FileGuid)")});if($wd.Count -ne 1){throw "circle $k $($wd.Count)"}
 $e=@($a.RootObject.PropertyConnections|?{[object]::ReferenceEquals($_.Target.Internal,$wd[0]) -and $_.TargetFieldId -eq 0x0028a000});if($e.Count -ne 1 -or $e[0].Source.Internal.GetType().Name -ne 'AndEntityData' -or $e[0].Source.Internal.InputCount -ne 2){throw "circle gate $k"}
 $cg=$e[0].Source.Internal;$cg.InputCount=3;PC $a (PRef $a $g[0]) (HashId 'Out') (PRef $a $cg) 0x0b87d371 2;$null=Save-Edit $k (To-Bytes $a);"circle ok $k"}
$o=20.0;$n=14.0;$k='gameplay/vehicles/custom_maus/vehiclesyncedaim_slow_maus';$a=From-Bytes (To-Bytes (Read-ModEbx $rd $mm[$k]));$h=0
$w0=FB ($o*[Math]::PI/180);$w1=FB ($n*[Math]::PI/180);$v0=FB (-$o*[Math]::PI/180);$v1=FB (-$n*[Math]::PI/180)
foreach($m in (Typ $a 'MathEntityData')){$L=$m.Assembly.Instructions;for($i=0;$i -lt $L.Count;$i++){$x=$L[$i];if("$($x.Code)" -eq 'MathOpCode_ConstF' -and $x.Param1 -in $w0,$v0){$x.Param1=if($x.Param1 -eq $w0){$w1}else{$v1};$L[$i]=$x;$h++}}}
if($h -ne 2){throw "maus consts $h"};$null=Save-Edit $k (To-Bytes $a)
$k='gameplay/vehicles/tarnopol/maus/aimprefab_maus_driver';$a=From-Bytes (To-Bytes (Read-ModEbx $rd $mm[$k]));$sp=@($a.Objects|?{$_.GetType().Name -eq 'AimingAngularSpeedConstraintDataProviderEntityData' -and $_.AimingAngularSpeedConstraints.YawSpeed -eq 20});if($sp.Count -ne 1){throw 'maus speed'};$x=$sp[0].AimingAngularSpeedConstraints;$x.YawSpeed=[single]$n;$sp[0].AimingAngularSpeedConstraints=$x;$null=Save-Edit $k (To-Bytes $a)
[IO.File]::WriteAllText("$out\list.tsv",($script:rows -join "`n"));$st.Close();"rows $($rows.Count)"
