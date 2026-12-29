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

# flip the two flags inside the original bytes: nothing is re-serialised, so no object can change place
Add-Type -TypeDefinition 'public static class BY{public static int[] Zero(byte[] b){var r=new System.Collections.Generic.List<int>();for(int i=0;i<b.Length;i++)if(b[i]==0)r.Add(i);return r.ToArray();} public static int[] Diff(byte[] a,byte[] b){var r=new System.Collections.Generic.List<int>();for(int i=0;i<a.Length&&i<b.Length;i++)if(a[i]!=b[i])r.Add(i);return r.ToArray();}}'
$veh='gameplay/vehicles/ger_a7v_if1/custom_ivf1';$g=@();foreach($f in 'mg34_firing','mg34_hull_firing'){$g+="$((Read-ModEbx $rd $mm["gameplay/vehicles/custom_ivf1/$f"]).FileGuid)"}
$raw=([FrostySdk.IO.CasReader]::new([IO.MemoryStream]::new($rd.GetResourceData($mm[$veh])))).Read()
$w=$null;$off=$null
# the same content written twice, once with one flag on: where they differ is the flag; the object bytes around it find the place in the original
$p0=From-Bytes $raw;$b0=To-Bytes $p0;$p1=From-Bytes $raw;$null=[SD]::Flip($p1,[string[]]$g);$b1=To-Bytes $p1
$d=[BY]::Diff($b0,$b1);"len raw $($raw.Length) w0 $($b0.Length) w1 $($b1.Length) diff $($d.Count): $($d -join ',')"
if($b0.Length -ne $b1.Length -or $d.Count -ne 2){throw 'flag places not clean'}
$out2=[byte[]]$raw.Clone();$at=@()
foreach($o in $d){if($b0[$o] -ne 0 -or $b1[$o] -ne 1){throw 'not 0->1'}
 if($raw.Length -eq $b0.Length){$hit=@();foreach($delta in 0){ $hit+=$o+$delta }};$at+=$hit}
"raw vs w0 differing bytes: $([BY]::Diff($raw,$b0).Count)"
foreach($o in $at){"raw byte at $o = $($raw[$o])";$out2[$o]=1}
$r=From-Bytes $out2;$j0=[SD]::J($veh,(Read-ModEbx $rd $mm[$veh]));$j1=[SD]::J($veh,$r)
$i=(Get-Content "$out\list.tsv"|?{$_ -like "$veh`t*"}).Split("`t")[1]
$c=[FrostySdk.Utils]::CompressFile($out2);$k=([FrostySdk.IO.CasReader]::new([IO.MemoryStream]::new($c))).Read();if([Convert]::ToBase64String($k) -ne [Convert]::ToBase64String($out2)){throw 'compression'}
[IO.File]::WriteAllBytes("$out\$i.bin",$c);[IO.File]::WriteAllText("$out\$i.b.json",$j1);"shuffled $([Layout]::Shuffled($out2).Count) bytes changed $([BY]::Diff($raw,$out2).Count)"
$st.Close()
