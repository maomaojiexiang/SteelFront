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
$out="$StdRoot\Tarnopol\turret13";New-Item -ItemType Directory -Force $out|Out-Null
$st=[IO.File]::Open("$StdRoot\Tarnopol\v8167.fbmod",'Open','Read','Read');$rd=[Frosty.Core.IO.FrostyModReader]::new($st);$null=$rd.ReadModDetails()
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
if((HashId 'Yaw') -ne 193468618 -or (HashId 'Enabled') -ne 2662400){throw 'hash'}
$script:fl=[uint32]31001
function Put($a,$o,[int]$bits=0){$n=@($a.Objects).Count;$o.Flags=[uint32](($o.Flags -band 0xfe000000L) -bor ([uint64]$bits*0x2000000L) -bor $script:fl);$script:fl++;$o.SetInstanceGuid([FrostySdk.Ebx.AssetClassGuid]::new([guid]::Empty,$n));$a.AddObject($o);if(@($a.Objects).Count -ne $n+1){throw 'add'};$p=[FrostySdk.Ebx.PointerRef]::new([object]$o);$a.RootObject.Objects.Add($p);$p}
function PRef($a,$o){[FrostySdk.Ebx.PointerRef]::new([object]$o)}
function PC($a,$s,[int]$sf,$t,[int]$tf,[uint32]$flags){$l=$a.RootObject.PropertyConnections;$c=[Activator]::CreateInstance($l[0].GetType());$c.Source=$s;$c.Target=$t;$c.SourceFieldId=$sf;$c.TargetFieldId=$tf;$c.Flags=$flags;$l.Add($c)}
function Typ($a,$t){,@($a.Objects|?{$_.GetType().Name -eq $t})}
function Prog($m,$ins,$calls){$as=$m.Assembly;$it=$as.Instructions[0].GetType();$ct=$as.FunctionCalls[0].GetType();$as.Instructions.Clear();$as.FunctionCalls.Clear()
 foreach($q in $ins){$i=[Activator]::CreateInstance($it);$i.Code=[Enum]::Parse($i.Code.GetType(),"MathOpCode_$($q[0])");$i.Result=$q[1];$i.Param1=$q[2];$i.Param2=$q[3];$as.Instructions.Add($i)}
 foreach($q in $calls){$c=[Activator]::CreateInstance($ct);foreach($v in $q){$c.Parameters.Add($v)};$as.FunctionCalls.Add($c)};$m.Assembly=$as}
function FB([double]$v){[BitConverter]::ToInt32([BitConverter]::GetBytes([single]$v),0)}
Add-Type -ReferencedAssemblies "$pwd\FrostySdk.dll",'System.Core' -TypeDefinition 'using System;using System.Linq;using FrostySdk.IO;public static class GB{public static object T(EbxAsset a,uint f){object o=a.Objects.Single(x=>x.GetType().Name=="AimRotationBoneComponentData"&&(uint)x.GetType().GetProperty("Flags").GetValue(x,null)==f);return o.GetType().GetProperty("Transform").GetValue(o,null);}
 public static string Counts(EbxAsset a,uint add){object v=a.Objects.Single(x=>x.GetType().Name=="VehicleEntityData");string r="";foreach(string n in new[]{"ClientRuntimeComponentCount","ServerRuntimeComponentCount","ClientRuntimeTransformationCount","ServerRuntimeTransformationCount"}){var p=v.GetType().GetProperty(n);uint o=Convert.ToUInt32(p.GetValue(v,null));p.SetValue(v,Convert.ChangeType(o+add,p.PropertyType),null);r+=n+" "+o+" -> "+p.GetValue(v,null)+"; ";}return r;}}'
Add-Type -ReferencedAssemblies "$pwd\FrostySdk.dll",'System.Core','Microsoft.CSharp' -TypeDefinition @'
using System;using System.Collections;using System.Collections.Generic;using System.Linq;using FrostySdk.IO;using FrostySdk.Ebx;
public static class CB{static object G(object o,string n){var p=o.GetType().GetProperty(n);return p==null?null:p.GetValue(o,null);}static void S(object o,string n,object v){o.GetType().GetProperty(n).SetValue(o,v,null);}
 static object I(object p0){var p=(PointerRef)p0;return p.Type==PointerRefType.Internal?p.Internal:null;}
 public static string Order(EbxAsset a,uint lo,uint hi){return string.Join(",",a.Objects.Where(o=>!(G(o,"Flags") is uint)||((uint)G(o,"Flags")&0x1ffffff)<lo||((uint)G(o,"Flags")&0x1ffffff)>hi).Select(o=>o.GetType().Name+(G(o,"Flags")??"")).ToArray());}
 public static uint FY,FP,FC;public static object Yaw(EbxAsset a){return a.Objects.Single(o=>o.GetType().Name=="AimRotationBoneComponentData"&&(uint)G(o,"Flags")==FY);}
 public static string Move(EbxAsset a,object bone){object y=Yaw(a);object ch=a.Objects.Single(o=>o.GetType().Name=="ChassisComponentData");var C=(IList)G(ch,"Components");int at=-1;for(int i=0;i<C.Count;i++)if(ReferenceEquals(I(C[i]),y))at=i;if(at<0)throw new Exception("chassis");
  ((IList)G(bone,"Components")).Clear();S(bone,"Transform",G(y,"Transform"));
  var Y=(IList)G(y,"Components");var B=(IList)G(bone,"Components");int m=0;for(int i=0;i<Y.Count;){var c=I(Y[i]);if((uint)G(c,"Flags")==FC){i++;continue;}B.Add(Y[i]);Y.RemoveAt(i);m++;}
  C.Insert(at,new PointerRef(bone));return "moved "+m+" kept "+Y.Count+" chassis slot "+at;}
 public static string Gun(EbxAsset a,object turret,object bone,uint query){object g=a.Objects.Single(o=>o.GetType().Name=="AimRotationBoneComponentData"&&(uint)G(o,"Flags")==FP);var T=(IList)G(turret,"Components");int at=-1;for(int i=0;i<T.Count;i++)if(ReferenceEquals(I(T[i]),g))at=i;if(at<0)throw new Exception("gun slot");
  var B=(IList)G(bone,"Components");B.Clear();S(bone,"Transform",G(g,"Transform"));var Y=(IList)G(g,"Components");int m=0;while(Y.Count>0){B.Add(Y[0]);Y.RemoveAt(0);m++;}
  T.Insert(at,new PointerRef(bone));var L=(IList)G(a.RootObject,"LinkConnections");int k=0;for(int i=0;i<L.Count;i++){object c=L[i];var s=I(G(c,"Source"));if(ReferenceEquals(I(G(c,"Target")),g)&&s!=null&&(uint)G(s,"Flags")==query){S(c,"Target",new PointerRef(bone));L[i]=c;k++;}}if(k!=(query==0?0:1))throw new Exception("query "+k);
  return "gun children moved "+m+" slot "+at+" query relinked "+k;}
 public static object Aim(EbxAsset a,string g){return a.Objects.Single(o=>o.GetType().Name=="LogicPrefabReferenceObjectData"&&((PointerRef)G(o,"Blueprint")).Type==PointerRefType.External&&((PointerRef)G(o,"Blueprint")).External.FileGuid.ToString()==g);}
 public static bool Uniq(EbxAsset a){var L=a.Objects.Where(o=>G(o,"Flags") is uint&&(uint)G(o,"Flags")!=0).Select(o=>(uint)G(o,"Flags")&0x1ffffff).ToList();return L.Count==L.Distinct().Count();}
 public static object ByFlag(EbxAsset a,uint f){return a.Objects.Single(o=>G(o,"Flags") is uint&&(uint)G(o,"Flags")==f);}
 public static string Ring(EbxAsset a,uint outer,uint inner,object bone){object f=ByFlag(a,outer),r=ByFlag(a,inner);object ch=a.Objects.Single(o=>o.GetType().Name=="ChassisComponentData");var C=(IList)G(ch,"Components");int at=-1;for(int i=0;i<C.Count;i++)if(ReferenceEquals(I(C[i]),f))at=i;if(at<0)throw new Exception("ring slot");var F=(IList)G(r,"Components");var B=(IList)G(bone,"Components");B.Clear();S(bone,"Transform",G(r,"Transform"));int n=0;while(F.Count>0){B.Add(F[0]);F.RemoveAt(0);n++;}C.Insert(at,new PointerRef(bone));return "roof gun children moved "+n+" chassis slot "+at+" of "+C.Count;}
 public static string Parts(EbxAsset a){var L=new List<string>();Action<object> w=null;w=o=>{if(o.GetType().Name=="PartComponentData")L.Add(((uint)G(o,"Flags")).ToString());var c=G(o,"Components") as IList;if(c!=null)foreach(object p in c){var q=I(p);if(q!=null)w(q);}};w(a.Objects.Single(o=>o.GetType().Name=="VehicleEntityData"));return string.Join(",",L.ToArray());}
 public static object Pick(EbxAsset a,string t){return a.Objects.First(o=>o.GetType().Name==t);}}
'@
function Field($o,$id,$acc){foreach($f in $o.Fields){if($f.Id -eq $id){throw 'field taken'}};$f=[Activator]::CreateInstance($o.Fields[0].GetType());$f.Id=$id;$f.AccessType=[Enum]::Parse($f.AccessType.GetType(),$acc);$f.Value=[Activator]::CreateInstance($o.Fields[0].GetType()).Value;$o.Fields.Add($f)}
$cars=@(@('Maus','xpack1/gameplay/vehicles/fra_char_2c/fra_char-2c_tarnopol_maus',20.0,10.0,2120706277,1865136799,0,243520132,'gameplay/vehicles/tarnopol/maus/aimprefab_maus_driver','gameplay/vehicles/tarnopol/maus/tank_crosshairs_maus'),@('IS2','gameplay/vehicles/ger_a7v_is/custom_is2',30.0,15.0,2124556304,2048150472,1620309475,247386120,'gameplay/vehicles/custom_is2/aimprefab_is2','gameplay/vehicles/custom_is2/tank_crosshairs_is2'))
foreach($car in $cars){$S,$veh,$DEG,$DP,$fY,$fP,$fQ,$fC,$an0,$xn0=$car;$is=$S -eq 'IS2'
$script:fl=[uint32]31001;$W=$DEG*[Math]::PI/180;$TP=2*[Math]::PI
$vr=([FrostySdk.IO.CasReader]::new([IO.MemoryStream]::new($rd.GetResourceData($mm[$veh])))).Read();"== $S  $DEG / $DP deg/s";$g=[GB]::T((From-Bytes $vr),$fY);$PV=@([double]$g.trans.x,[double]$g.trans.y,[double]$g.trans.z);"turret pivot $($PV -join ' ')";if([Math]::Abs($g.right.x-1)+[Math]::Abs($g.up.y-1)+[Math]::Abs($g.forward.z-1) -gt 1e-5){throw 'turret bone is rotated'}
$rg=$null;if($is){$rg=[GB]::T((From-Bytes $vr),2048255201).trans;$r0=[GB]::T((From-Bytes $vr),2124661033).trans;if([Math]::Abs($r0.x-$PV[0])+[Math]::Abs($r0.y-$PV[1])+[Math]::Abs($r0.z-$PV[2]) -gt 1e-5){throw 'ring frame'};"roof ring $($rg.x) $($rg.y) $($rg.z)"}
$g=[GB]::T((From-Bytes $vr),$fP);$QV=@([double]$g.trans.x,[double]$g.trans.y,[double]$g.trans.z);"gun pivot $($QV -join ' ')";if([Math]::Abs($g.right.x-1)+[Math]::Abs($g.up.y-1)+[Math]::Abs($g.forward.z-1) -gt 1e-5){throw 'gun bone is rotated'}
$sn='Gameplay/Vehicles/Prefabs/Aiming/VehicleSyncedAimPrefab';$to="Gameplay/Vehicles/Custom_$S/VehicleSyncedAim_Slow_$S";if($am.GetEbxEntry($to) -or $mm[$to.ToLower()]){throw 'taken'}
$stock=$am.GetEbx($am.GetEbxEntry($sn));$raw=To-Bytes $stock;$a=From-Bytes $raw;$c1=From-Bytes $raw;$c2=From-Bytes $raw
$fg=[guid]::NewGuid();$cg=[guid]::NewGuid();$a.SetFileGuid($fg);$a.RootObject.SetInstanceGuid([FrostySdk.Ebx.AssetClassGuid]::new($cg,-1));$a.RootObject.Name=$to
$aim=(Typ $a 'AimEntityData')[0];$au=(Typ $a 'AuthoritativeAimInputEntityData')[0];$if=(Typ $a 'InterfaceDescriptorData')[0]
$m1=(Typ $c1 'MathEntityData')[2];$m2=(Typ $c2 'MathEntityData')[2];$in=(Typ $c1 'IntegratorOrDifferentiatorEntityData')[0]
# rate = clamp(20*shortest(target-angle), +-W)
$IFF=193418252
Prog $m1 @(@('InputF',0,(HashId 'AimYaw'),0),@('InputF',1,(HashId 'Yaw'),0),@('SubF',0,0,1),@('ConstF',2,(FB $TP),0),@('DivF',1,0,2),@('ConstF',3,(FB 0.5),0),@('AddF',1,1,3),@('Func',1,(HashId 'floor'),0),@('MulF',1,1,2),@('SubF',0,0,1),@('ConstF',1,(FB 20),0),@('MulF',0,0,1),@('ConstF',2,(FB 0),0),@('ConstF',1,(FB 1000),0),@('GreaterF',0,0,1),@('Func',0,$IFF,1),@('ConstF',1,(FB (-1000)),0),@('GreaterF',0,1,0),@('Func',0,$IFF,2),@('ConstF',1,(FB (-$W)),0),@('ConstF',2,(FB $W),0),@('Func',0,(HashId 'clampf'),3),@('Return',0,4,0)) @(@(1),@(0,2,0),@(0,2,0),@(0,1,2))
# angle back into 0..2pi
Prog $m2 @(@('InputF',0,(HashId 'Yaw'),0),@('ConstF',2,(FB $TP),0),@('DivF',1,0,2),@('Func',1,(HashId 'floor'),0),@('MulF',1,1,2),@('SubF',0,0,1),@('Return',0,4,0)) @(,@(1))
$in.StartValue=0;$in.Input=0;$in.MaxValue=[single]6283.18530718;$in.MinValue=[single]-6283.18530718;$in.Bounded=$true
if($is){
Prog $m1 @(@('InputF',0,(HashId 'AimYaw'),0),@('InputF',1,(HashId 'Yaw'),0),@('SubF',0,0,1),@('ConstF',2,(FB $TP),0),@('DivF',1,0,2),@('ConstF',3,(FB 0.5),0),@('AddF',1,1,3),@('Func',1,(HashId 'floor'),0),@('MulF',1,1,2),@('SubF',0,0,1),@('ConstF',1,(FB 20),0),@('MulF',0,0,1),@('ConstF',2,(FB 0),0),@('ConstF',1,(FB 1000),0),@('GreaterF',0,0,1),@('Func',0,$IFF,1),@('ConstF',1,(FB (-1000)),0),@('GreaterF',0,1,0),@('Func',0,$IFF,2),@('ConstF',1,(FB (-$W)),0),@('ConstF',2,(FB $W),0),@('Func',0,(HashId 'clampf'),3),@('ConstF',2,(FB 0),0),@('InputB',0,(HashId 'FreePitch'),0),@('Func',0,$IFF,1),@('Return',0,4,0)) @(@(1),@(0,2,0),@(0,2,0),@(0,1,2))
Prog $m2 @(@('InputF',0,(HashId 'Yaw'),0),@('InputF',1,(HashId 'RoofYaw'),0),@('InputB',0,(HashId 'FreePitch'),0),@('Func',0,$IFF,1),@('ConstF',2,(FB $TP),0),@('DivF',1,0,2),@('Func',1,(HashId 'floor'),0),@('MulF',1,1,2),@('SubF',0,0,1),@('Return',0,4,0)) @(@(1),@(0,1,0))}
$p1=Put $a $m1;$pi=Put $a $in;$p2=Put $a $m2;$pa=PRef $a $aim;$pu=PRef $a $au;$pf=PRef $a $if
$l=$a.RootObject.PropertyConnections;$cut=0;for($i=0;$i -lt $l.Count;$i++){$c=$l[$i];if([object]::ReferenceEquals($c.Source.Internal,$aim) -and [object]::ReferenceEquals($c.Target.Internal,$au) -and $c.SourceFieldId -eq (HashId 'Yaw')){$c.Source=$p2;$c.SourceFieldId=(HashId 'Out');$l[$i]=$c;$cut++}};if($cut -ne 1){throw "cut $cut"}
PC $a $pa (HashId 'Yaw') $p1 (HashId 'AimYaw') 2;PC $a $pi (HashId 'IntegratedValue') $p1 (HashId 'Yaw') 2;PC $a $p1 (HashId 'Out') $pi (HashId 'Input') 2;PC $a $pi (HashId 'IntegratedValue') $p2 (HashId 'Yaw') 2
$el=$a.RootObject.EventConnections;$src=$null;foreach($c in $el){if($c.Target.Internal -and $c.Target.Internal.GetType().Name -eq 'IntegratorOrDifferentiatorEntityData' -and $c.TargetEvent.Id -eq (HashId 'Start')){$src=$c}};if(!$src){throw 'start'}
$c=[Activator]::CreateInstance($src.GetType());$c.Source=$src.Source;$c.Target=$pi;$c.SourceEvent=$src.SourceEvent;$c.TargetEvent=$src.TargetEvent;$c.TargetType=$src.TargetType;$el.Add($c)
# at the limit (1000 whole turns = straight ahead) restart the counter from 0: same angle, no jump
$c3=From-Bytes $raw;$m3=(Typ $c3 'MathEntityData')[2];Prog $m3 @(@('InputF',0,(HashId 'Yaw'),0),@('MulF',0,0,0),@('ConstF',1,(FB (6282.0*6282.0)),0),@('GreaterF',0,0,1),@('Return',0,1,0)) @()
$cb=[Activator]::CreateInstance($aim.GetType().Assembly.GetType('FrostySdk.Ebx.CompareBoolEntityData'));$cb.Realm=[Enum]::Parse($cb.Realm.GetType(),'Realm_Client');$cb.Bool=$false;$cb.TriggerOnPropertyChange=$true;$cb.TriggerOnStart=$true;$cb.AlwaysSend=$false
$p3=Put $a $m3;$pc=Put $a $cb 4;PC $a $pi (HashId 'IntegratedValue') $p3 (HashId 'Yaw') 2;PC $a $p3 (HashId 'Out') $pc (HashId 'Bool') 2
$e0=$el[$el.Count-1];$c=[Activator]::CreateInstance($e0.GetType());$c.Source=$pc;$c.Target=$pi;$q=[Activator]::CreateInstance($e0.SourceEvent.GetType());$q.Id=(HashId 'OnTrue');$c.SourceEvent=$q;$q=[Activator]::CreateInstance($e0.TargetEvent.GetType());$q.Id=(HashId 'Reset');$c.TargetEvent=$q;$c.TargetType=$e0.TargetType;$el.Add($c)
# elevation follows the same way
$WP=$DP*[Math]::PI/180
$c4=From-Bytes $raw;$m4=(Typ $c4 'MathEntityData')[2];$i2=(Typ $c4 'IntegratorOrDifferentiatorEntityData')[0];$c5=From-Bytes $raw;$m5=(Typ $c5 'MathEntityData')[2];$c6=From-Bytes $raw;$m6=(Typ $c6 'MathEntityData')[2]
Prog $m4 @(@('InputF',0,(HashId 'AimPitch'),0),@('InputF',1,(HashId 'Pitch'),0),@('SubF',0,0,1),@('ConstF',1,(FB 20),0),@('MulF',0,0,1),@('ConstF',2,(FB 0),0),@('ConstF',1,(FB 1000),0),@('GreaterF',0,0,1),@('Func',0,$IFF,0),@('ConstF',1,(FB (-1000)),0),@('GreaterF',0,1,0),@('Func',0,$IFF,1),@('ConstF',1,(FB (-$WP)),0),@('ConstF',2,(FB $WP),0),@('Func',0,(HashId 'clampf'),2),@('Return',0,4,0)) @(@(0,2,0),@(0,2,0),@(0,1,2))
Prog $m5 @(@('InputF',0,(HashId 'Pitch'),0),@('MulF',1,0,0),@('ConstF',2,(FB 2500),0),@('GreaterF',0,1,2),@('ConstF',1,(FB 0),0),@('Func',0,$IFF,0),@('Return',0,4,0)) @(,@(0,1,0))
Prog $m6 @(@('InputF',0,(HashId 'Pitch'),0),@('MulF',0,0,0),@('ConstF',1,(FB 2500),0),@('GreaterF',0,0,1),@('Return',0,1,0)) @()
$i2.StartValue=0;$i2.Input=0;$i2.MaxValue=[single]100;$i2.MinValue=[single]-100;$i2.Bounded=$true
$cb2=[Activator]::CreateInstance($cb.GetType());$cb2.Realm=$cb.Realm;$cb2.Bool=$false;$cb2.TriggerOnPropertyChange=$true;$cb2.TriggerOnStart=$true;$cb2.AlwaysSend=$false
if($is){
Prog $m4 @(@('InputF',0,(HashId 'AimPitch'),0),@('InputF',1,(HashId 'Pitch'),0),@('SubF',0,0,1),@('ConstF',1,(FB 20),0),@('MulF',0,0,1),@('ConstF',2,(FB 0),0),@('ConstF',1,(FB 1000),0),@('GreaterF',0,0,1),@('Func',0,$IFF,0),@('ConstF',1,(FB (-1000)),0),@('GreaterF',0,1,0),@('Func',0,$IFF,1),@('ConstF',1,(FB (-$WP)),0),@('ConstF',2,(FB $WP),0),@('Func',0,(HashId 'clampf'),2),@('ConstF',2,(FB 0),0),@('InputB',0,(HashId 'FreePitch'),0),@('Func',0,$IFF,3),@('Return',0,4,0)) @(@(0,2,0),@(0,2,0),@(0,1,2),@(0,2,0))
Prog $m5 @(@('InputF',0,(HashId 'Pitch'),0),@('MulF',1,0,0),@('ConstF',2,(FB 2500),0),@('GreaterF',0,1,2),@('ConstF',1,(FB 0),0),@('Func',1,$IFF,0),@('InputF',2,(HashId 'AimPitch'),0),@('InputB',0,(HashId 'FreePitch'),0),@('Func',0,$IFF,1),@('Return',0,4,0)) @(@(0,1,0),@(0,2,1))}
$q4=Put $a $m4;$qi=Put $a $i2;$q5=Put $a $m5;$q6=Put $a $m6;$qc=Put $a $cb2 4
$cut=0;for($i=0;$i -lt $l.Count;$i++){$c=$l[$i];if([object]::ReferenceEquals($c.Source.Internal,$aim) -and [object]::ReferenceEquals($c.Target.Internal,$au) -and $c.SourceFieldId -eq (HashId 'Pitch')){$c.Source=$q5;$c.SourceFieldId=(HashId 'Out');$l[$i]=$c;$cut++}};if($cut -ne 1){throw "pitch cut $cut"}
$IV=HashId 'IntegratedValue';PC $a $pa (HashId 'Pitch') $q4 (HashId 'AimPitch') 2;PC $a $qi $IV $q4 (HashId 'Pitch') 2;PC $a $q4 (HashId 'Out') $qi (HashId 'Input') 2;PC $a $qi $IV $q5 (HashId 'Pitch') 2;PC $a $qi $IV $q6 (HashId 'Pitch') 2;PC $a $q6 (HashId 'Out') $qc (HashId 'Bool') 2
if($is){Field $if (HashId 'FreePitch') 'FieldAccessType_Target';PC $a $pf (HashId 'FreePitch') $q4 (HashId 'FreePitch') 2;PC $a $pf (HashId 'FreePitch') $q5 (HashId 'FreePitch') 2;PC $a $pa (HashId 'Pitch') $q5 (HashId 'AimPitch') 2
 foreach($q in $p1,$p2){PC $a $pf (HashId 'FreePitch') $q (HashId 'FreePitch') 2}}
foreach($k in ($el.Count-2),($el.Count-1)){$e0=$el[$k];$c=[Activator]::CreateInstance($e0.GetType());$c.Source=$(if([object]::ReferenceEquals($e0.Source.Internal,$cb)){$qc}else{$e0.Source});$c.Target=$qi;$c.SourceEvent=$e0.SourceEvent;$c.TargetEvent=$e0.TargetEvent;$c.TargetType=$e0.TargetType;$el.Add($c)}
if($is){$WR=60.0*[Math]::PI/180;$c7=From-Bytes $raw;$m7=(Typ $c7 'MathEntityData')[2];$i7=(Typ $c7 'IntegratorOrDifferentiatorEntityData')[0];$c8=From-Bytes $raw;$m8=(Typ $c8 'MathEntityData')[2]
# roof gun counter: chases the mouse at 60 deg/s while it is in use, otherwise stays with the turret
Prog $m7 @(@('InputB',0,(HashId 'FreePitch'),0),@('InputF',0,(HashId 'AimYaw'),0),@('InputF',1,(HashId 'TurretYaw'),0),@('Func',0,$IFF,1),@('InputF',1,(HashId 'Yaw'),0),@('SubF',0,0,1),@('ConstF',2,(FB $TP),0),@('DivF',1,0,2),@('ConstF',3,(FB 0.5),0),@('AddF',1,1,3),@('Func',1,(HashId 'floor'),0),@('MulF',1,1,2),@('SubF',0,0,1),@('ConstF',1,(FB 20),0),@('MulF',0,0,1),@('ConstF',2,(FB 0),0),@('ConstF',1,(FB 1000),0),@('GreaterF',0,0,1),@('Func',0,$IFF,2),@('ConstF',1,(FB (-1000)),0),@('GreaterF',0,1,0),@('Func',0,$IFF,3),@('InputB',0,(HashId 'FreePitch'),0),@('ConstF',1,(FB $WR),0),@('ConstF',2,(FB 20),0),@('Func',2,$IFF,4),@('NegF',1,2,0),@('Func',0,(HashId 'clampf'),5),@('Return',0,4,0)) @(@(1),@(0,0,1),@(0,2,0),@(0,2,0),@(0,1,2),@(0,1,2))
Prog $m8 @(@('InputF',0,(HashId 'Yaw'),0),@('MulF',0,0,0),@('ConstF',1,(FB (6282.0*6282.0)),0),@('GreaterF',0,0,1),@('Return',0,1,0)) @()
$i7.StartValue=0;$i7.Input=0;$i7.MaxValue=[single]6283.18530718;$i7.MinValue=[single]-6283.18530718;$i7.Bounded=$true
$cb7=[Activator]::CreateInstance($cb.GetType());$cb7.Realm=$cb.Realm;$cb7.Bool=$false;$cb7.TriggerOnPropertyChange=$true;$cb7.TriggerOnStart=$true;$cb7.AlwaysSend=$false
$r7=Put $a $m7;$ri=Put $a $i7;$r8=Put $a $m8;$rc=Put $a $cb7 4
PC $a $pa (HashId 'Yaw') $r7 (HashId 'AimYaw') 2;PC $a $pi $IV $r7 (HashId 'TurretYaw') 2;PC $a $ri $IV $r7 (HashId 'Yaw') 2;PC $a $pf (HashId 'FreePitch') $r7 (HashId 'FreePitch') 2;PC $a $r7 (HashId 'Out') $ri (HashId 'Input') 2;PC $a $ri $IV $p2 (HashId 'RoofYaw') 2;PC $a $ri $IV $r8 (HashId 'Yaw') 2;PC $a $r8 (HashId 'Out') $rc (HashId 'Bool') 2
foreach($k in ($el.Count-2),($el.Count-1)){$e0=$el[$k];$c=[Activator]::CreateInstance($e0.GetType());$c.Source=$(if([object]::ReferenceEquals($e0.Source.Internal,$cb2)){$rc}else{$e0.Source});$c.Target=$ri;$c.SourceEvent=$e0.SourceEvent;$c.TargetEvent=$e0.TargetEvent;$c.TargetType=$e0.TargetType;$el.Add($c)}}
$b=To-Bytes $a;$z=From-Bytes $b;if("$($z.FileGuid)" -ne "$fg" -or @($z.Objects).Count -ne $(if($is){45}else{41})){throw "readback $(@($z.Objects).Count)"}
Pack $b "e_sync_$S.bin";$an=$an0;if(!$mm[$an]){throw "no $an"};$rows+="Ebx`t$($to.ToLower())`te_sync_$S.bin`t$($b.Length)`t0`t$an`t-";[SD]::N["$fg"]=$to
[IO.File]::WriteAllText("$out\e_sync_$S.a.json",[SD]::J($sn,$stock));[IO.File]::WriteAllText("$out\e_sync_$S.b.json",[SD]::J($to,$z))
# gunner sight: the stock speed limit, first person only
$raw=To-Bytes (Read-ModEbx $rd $mm[$an]);$a=From-Bytes $raw;$nA=@($a.Objects).Count+$(if($is){8}else{5});$c1=From-Bytes $raw;$old="$($stock.FileGuid)";$n=0;$ref=$null
foreach($o in $a.Objects){if($o.GetType().Name -eq 'LogicPrefabReferenceObjectData' -and "$($o.Blueprint.External.FileGuid)" -eq $old){$ir=[FrostySdk.IO.EbxImportReference]::new();$ir.FileGuid=$fg;$ir.ClassGuid=$cg;$o.Blueprint=[FrostySdk.Ebx.PointerRef]::new($ir);$ref=$o;$n++}};if($n -ne 1){throw "ref $n"}
$cast=$null;foreach($c in $a.RootObject.PropertyConnections){if($c.SourceFieldId -eq -1107728318 -and $c.Target.Internal.GetType().Name -eq 'PropertyCastEntityData'){$cast=$c.Target.Internal}};if(!$cast){throw 'cast'};$no=@((Typ $c1 'NotEntityData')|?{"$($_.Realm)" -eq 'Realm_Client'})[0];$sp=(Typ $c1 'AimingAngularSpeedConstraintDataProviderEntityData')[0]
$isCam=0;foreach($c in $a.RootObject.PropertyConnections){if([object]::ReferenceEquals($c.Target.Internal,$cast) -and $c.SourceFieldId -eq -1107728318){$isCam++}};if($isCam -ne 1){throw 'camera index cast'}
$sp.ConstraintPriority=20;$x=$sp.AimingAngularSpeedConstraints;$x.YawSpeed=[single]$DEG;$x.PitchSpeed=[single]$DP;$sp.AimingAngularSpeedConstraints=$x;$sp.Enabled=$false
$pn=Put $a $no 4;$ps=Put $a $sp 4;if($is){$ii=(Typ $a 'InterfaceDescriptorData')[0];foreach($nf in 'GunSight','RoofSight'){Field $ii (HashId $nf) 'FieldAccessType_Target'}
 $s2=(Typ (From-Bytes $raw) 'AimingAngularSpeedConstraintDataProviderEntityData')[0];$s2.ConstraintPriority=20;$x=$s2.AimingAngularSpeedConstraints;$x.YawSpeed=[single]60;$s2.AimingAngularSpeedConstraints=$x;$s2.Enabled=$false;$pr=Put $a $s2 4
 PC $a (PRef $a $ii) (HashId 'RoofSight') $pr (HashId 'Enabled') 2;PC $a (PRef $a $ii) (HashId 'GunSight') $ps (HashId 'Enabled') 2;PC $a (PRef $a $ii) (HashId 'GunSight') $pn (HashId 'In') 2
 PC $a (PRef $a $ii) (-164288923) (PRef $a $ref) (HashId 'FreePitch') 18
}else{PC $a (PRef $a $cast) -492348331 $pn (HashId 'In') 2;PC $a $pn (HashId 'Out') $ps (HashId 'Enabled') 2}
$NF=HashId 'TurretYawTransform';$ifo=(Typ $a 'InterfaceDescriptorData')[0];foreach($f in $ifo.Fields){if($f.Id -eq $NF){throw 'field taken'}}
$sm=From-Bytes (To-Bytes $stock);$mt=(Typ $sm 'MathEntityData')[0];$mt.Realm=[Enum]::Parse($mt.Realm.GetType(),'Realm_ClientAndServer')
Prog $mt @(@('InputF',0,(HashId 'Yaw'),0),@('NegF',0,0,0),@('Func',0,855322216,0),@('ConstF',1,(FB $PV[0]),0),@('ConstF',2,(FB $PV[1]),0),@('ConstF',3,(FB $PV[2]),0),@('Func',0,2088167974,1),@('Func',0,-17799887,2),@('Return',0,64,0)) @(@(0),@(1,2,3),@(0,0))
$pm=Put $a $mt 12;$fi=[Activator]::CreateInstance($ifo.Fields[0].GetType());$fi.Id=$NF;$fi.AccessType=[Enum]::Parse($fi.AccessType.GetType(),'FieldAccessType_Source');$fi.Value=$ifo.Fields[0].Value;$ifo.Fields.Add($fi)
if(!$is){PC $a (PRef $a $ref) 0x20591daa $pm (HashId 'Yaw') 1};PC $a $pm (HashId 'Out') (PRef $a $ifo) $NF 17
# barrel: rotationx(-Pitch) + pivot, as the stock LocalPartYawOrPitchTransform does
$PF=HashId 'TurretPitchTransform';$CF=HashId 'HudCirclePoint';$sm=From-Bytes (To-Bytes $stock);$mp=(Typ $sm 'MathEntityData')[0];$mk=(Typ $sm 'MathEntityData')[1];$mp.Realm=[Enum]::Parse($mp.Realm.GetType(),'Realm_ClientAndServer');$mk.Realm=[Enum]::Parse($mk.Realm.GetType(),'Realm_Client')
Prog $mp @(@('InputF',0,(HashId 'Pitch'),0),@('NegF',0,0,0),@('Func',0,855322217,0),@('ConstF',1,(FB $QV[0]),0),@('ConstF',2,(FB $QV[1]),0),@('ConstF',3,(FB $QV[2]),0),@('Func',0,2088167974,1),@('Func',0,-17799887,2),@('Return',0,64,0)) @(@(0),@(1,2,3),@(0,0))
if($S -eq 'Maus'){Prog $mp @(@('InputF',0,(HashId 'Pitch'),0),@('NegF',0,0,0),@('Func',0,855322217,0),@('FieldT',1,0,2),@('InputB',0,(HashId 'GunBack'),0),@('ConstF',3,(FB -1),0),@('ConstF',4,(FB 0),0),@('Func',2,$IFF,1),@('MulV3F',1,1,2),@('ConstF',2,(FB $QV[0]),0),@('ConstF',3,(FB $QV[1]),0),@('ConstF',4,(FB $QV[2]),0),@('Func',2,2088167974,2),@('AddV3',1,1,2),@('Func',0,-17799887,3),@('Return',0,64,0)) @(@(0),@(0,3,4),@(2,3,4),@(0,1))}
# circle: 300 m ahead of the gun
Prog $mk @(@('InputT',0,(HashId 'Transform'),0),@('FieldT',0,0,2),@('ConstF',0,(FB 300),0),@('MulV3F',0,0,0),@('FieldT',1,0,3),@('AddV3',0,0,1),@('Func',0,820016430,0),@('Return',0,64,0)) @(,@(0))
$pp=Put $a $mp 12;$pk=Put $a $mk 4;Field $ifo $PF 'FieldAccessType_Source';Field $ifo $CF 'FieldAccessType_Source'
if($is){$mk5=From-Bytes (To-Bytes ($am.GetEbx($am.GetEbxEntry('Gameplay/Vehicles/Prefabs/Aiming/AimPrefab_MarkV_Driver_MP'))));$gt=(Typ $mk5 'MultiPropertyGateEntityData')[0];$rp=$gt.RuntimeProperties;for($i=$rp.Count-1;$i -ge 0;$i--){if($rp[$i].PropertyHash -notin 232604323,193468618){$rp.RemoveAt($i)}};if($rp.Count -ne 2){throw 'gate'};$gt.WritePropertiesOnOpenGate=$true;$gt.Open=$true
 $pg=Put $a $gt 12;Field $ifo (HashId 'GunStance') 'FieldAccessType_Target';PC $a (PRef $a $ifo) (HashId 'GunStance') $pg (HashId 'Open') 1;PC $a (PRef $a $ref) (-1703229821) $pg (HashId 'Pitch') 1;PC $a $pg (HashId 'Pitch') $pp (HashId 'Pitch') 1
 PC $a (PRef $a $ref) 0x20591daa $pg (HashId 'Yaw') 1;PC $a $pg (HashId 'Yaw') $pm (HashId 'Yaw') 1
 # roof gun ring: place comes from the (waiting) turret, direction from the live aim while the roof gun is in use
 $sm=From-Bytes (To-Bytes $stock);$mr=(Typ $sm 'MathEntityData')[0];$mr.Realm=[Enum]::Parse($mr.Realm.GetType(),'Realm_ClientAndServer');$RV=@([double]$rg.x,[double]$rg.y,[double]$rg.z)
 Prog $mr @(@('InputF',0,(HashId 'TurretYaw'),0),@('InputF',1,(HashId 'Yaw'),0),@('InputB',0,(HashId 'RoofStance'),0),@('Func',1,$IFF,0),@('NegF',0,0,0),@('NegF',1,1,0),@('Func',0,855322216,1),@('Func',1,855322216,2),@('FieldT',0,0,0),@('ConstF',2,(FB $RV[0]),0),@('MulV3F',0,0,2),@('FieldT',1,0,1),@('ConstF',2,(FB $RV[1]),0),@('MulV3F',1,1,2),@('AddV3',0,0,1),@('FieldT',1,0,2),@('ConstF',2,(FB $RV[2]),0),@('MulV3F',1,1,2),@('AddV3',0,0,1),@('ConstF',2,(FB $PV[0]),0),@('ConstF',3,(FB $PV[1]),0),@('ConstF',4,(FB $PV[2]),0),@('Func',1,2088167974,3),@('AddV3',0,0,1),@('Func',0,-17799887,4),@('Return',0,64,0)) @(@(0,1,0),@(0),@(1),@(2,3,4),@(1,0))
 $pr2=Put $a $mr 12;foreach($q in @('RoofStance','FieldAccessType_Target'),@('RoofGunTransform','FieldAccessType_Source')){Field $ifo (HashId $q[0]) $q[1]}
 PC $a $pg (HashId 'Yaw') $pr2 (HashId 'TurretYaw') 1;PC $a (PRef $a $ref) 0x20591daa $pr2 (HashId 'Yaw') 1;PC $a (PRef $a $ifo) (HashId 'RoofStance') $pr2 (HashId 'RoofStance') 1;PC $a $pr2 (HashId 'Out') (PRef $a $ifo) (HashId 'RoofGunTransform') 17
}else{PC $a (PRef $a $ref) (-1703229821) $pp (HashId 'Pitch') 1;Field $ifo (HashId 'GunBack') 'FieldAccessType_Target';PC $a (PRef $a $ifo) (HashId 'GunBack') $pp (HashId 'GunBack') 2}
PC $a $pp (HashId 'Out') (PRef $a $ifo) $PF 17
PC $a (PRef $a $ref) 0x71290c6c $pk (HashId 'Transform') 2;PC $a $pk (HashId 'Out') (PRef $a $ifo) $CF 18
$ll=$a.RootObject.LinkConnections;$src=$null;foreach($c in $ll){if($c.Source.Internal -and $c.Source.Internal.GetType().Name -eq 'AimingAngularSpeedConstraintDataProviderEntityData'){$src=$c}};if(!$src){throw 'link'};$c=[Activator]::CreateInstance($src.GetType());$c.Source=$ps;$c.Target=$src.Target;$c.SourceFieldId=$src.SourceFieldId;$c.TargetFieldId=$src.TargetFieldId;$ll.Add($c);if($is){$c=[Activator]::CreateInstance($src.GetType());$c.Source=$pr;$c.Target=$src.Target;$c.SourceFieldId=$src.SourceFieldId;$c.TargetFieldId=$src.TargetFieldId;$ll.Add($c)}
$z=Save-Edit $an (To-Bytes $a);$dp=@($z.Dependencies|%{"$_"});if($old -in $dp -or "$fg" -notin $dp -or @($z.Objects).Count -ne $nA){throw "aim readback $(@($z.Objects).Count)"}

# the circle: stock world-space crosshair shell + stock thin ring, no art of our own
$wn='UI/Ingame/Hud/Widgets/WorldSpaceCrosshairWidget';$wt="Gameplay/Vehicles/Custom_$S/GunCircle_$S";if($am.GetEbxEntry($wt) -or $mm[$wt.ToLower()]){throw 'circle taken'}
$w0=$am.GetEbx($am.GetEbxEntry($wn));$w=From-Bytes (To-Bytes $w0);$wg=[guid]::NewGuid();$wc=[guid]::NewGuid();$w.SetFileGuid($wg);$w.RootObject.SetInstanceGuid([FrostySdk.Ebx.AssetClassGuid]::new($wc,-1));$w.RootObject.Name=$wt
$old=(Typ $w 'UIElementWidgetReferenceEntityData')[0];$ly=(Typ $w 'UIElementLayerEntityData')[0];$ly.Elements.Clear();$pl=$w.RootObject.PropertyConnections;for($i=$pl.Count-1;$i -ge 0;$i--){if([object]::ReferenceEquals($pl[$i].Target.Internal,$old)){$pl.RemoveAt($i)}};$w.RemoveObject($old)
$tr=$am.GetEbx($am.GetEbxEntry('UI/Shared/Widgets/TunguskaThinRadialProgressbar'))
foreach($sz in 28,26){$tc=From-Bytes (To-Bytes $tr);$e=(Typ $tc 'BFUIElementShapeEntityData')[0];$v=$e.Size;$v.x=[single]$sz;$v.y=[single]$sz;$e.Size=$v;$v=$e.Offset;$v.X=[single](-$sz/2);$v.Y=[single](-$sz/2);$e.Offset=$v;$v=$e.Anchor;$v.X=[single]0;$v.Y=[single]0;$e.Anchor=$v
 $e.BlendMode=[Enum]::Parse($e.BlendMode.GetType(),'UIBlendMode_AlphaBlend');$e.InstanceName="GunCircle$sz";$e.InstanceNameHash=[uint32]([BitConverter]::ToUInt32([BitConverter]::GetBytes((HashId "GunCircle$sz")),0));$e.Flags=[uint32]0x08000000;$e.SetInstanceGuid([FrostySdk.Ebx.AssetClassGuid]::new([guid]::Empty,(100+$sz)));$w.AddObject($e);$ly.Elements.Add([FrostySdk.Ebx.PointerRef]::new([object]$e))}
# ring follows the player's own crosshair colour and visibility options, same parts as the stock crosshair
$lc=From-Bytes (To-Bytes ($am.GetEbx($am.GetEbxEntry('UI/Ingame/Hud/Widgets/Vehicle_Launcher_CrosshairWidget'))));$co=(Typ $lc 'BFUIProfileOptionColorStringToVec4EntityData')[0];$vo=$null
foreach($c in $lc.RootObject.PropertyConnections){if($c.TargetFieldId -eq (HashId 'Alpha') -and $c.Source.Internal.GetType().Name -eq 'BFUIProfileOptionFloatEntityData'){$vo=$c.Source.Internal}};if(!$co -or !$vo){throw 'options'}
$wd=(Typ $w 'UIWorldToScreenspaceWidgetData')[0];$gi=200;foreach($q in $co,$vo){$q.SetInstanceGuid([FrostySdk.Ebx.AssetClassGuid]::new([guid]::Empty,$gi));$gi++;$w.AddObject($q);$wd.Components.Add([FrostySdk.Ebx.PointerRef]::new([object]$q))}
foreach($e in (Typ $w 'BFUIElementShapeEntityData')){PC $w ([FrostySdk.Ebx.PointerRef]::new([object]$co)) 0x499e0fad ([FrostySdk.Ebx.PointerRef]::new([object]$e)) (HashId 'Color') 2;PC $w ([FrostySdk.Ebx.PointerRef]::new([object]$vo)) 0x3b3c5760 ([FrostySdk.Ebx.PointerRef]::new([object]$e)) (HashId 'Alpha') 2}
$b=To-Bytes $w;$z=From-Bytes $b;"circle objects $((@($z.Objects)|%{$_.GetType().Name}) -join ' ')";if(@($z.Objects).Count -ne 8){throw 'circle readback'}
Pack $b "e_circ_$S.bin";$rows+="Ebx`t$($wt.ToLower())`te_circ_$S.bin`t$($b.Length)`t0`t$an`t-";[SD]::N["$wg"]=$wt;[IO.File]::WriteAllText("$out\e_circ_$S.a.json",[SD]::J($wn,$w0));[IO.File]::WriteAllText("$out\e_circ_$S.b.json",[SD]::J($wt,$z))
$xn=$xn0;$a=Read-ModEbx $rd $mm[$xn];$xg="$($a.FileGuid)";$raw=To-Bytes $a;$a=From-Bytes $raw;$cc=From-Bytes $raw
$pg="$($am.GetEbxEntry('UI/Ingame/Hud/Widgets/ProjectedCrosshairBaseWidget').Guid)";$hr=@($cc.Objects|?{$_.GetType().Name -eq 'BFUIDynamicHudWidgetReferenceEntityData' -and "$($_.Blueprint.External.FileGuid)" -eq $pg});if($hr.Count -ne 1){throw 'hud ref'};$hr=$hr[0]
$ir=[FrostySdk.IO.EbxImportReference]::new();$ir.FileGuid=$wg;$ir.ClassGuid=$wc;$hr.Blueprint=[FrostySdk.Ebx.PointerRef]::new($ir)
$ga=@($a.Objects|?{$_.GetType().Name -eq 'AndEntityData'});$g1=@($ga|?{$_.Flags -eq 145197009});if(!$g1.Count){$g1=@($ga|?{$_.Flags -eq 145189090});"no separate gate, using the stock one that is already off while zoomed"}
$gn=@($cc.Objects|?{$_.GetType().Name -eq 'AndEntityData' -and $_.Flags -eq 158856895});if($g1.Count -ne 1 -or $gn.Count -ne 1 -or $gn[0].InputCount -ne 2){throw 'gate'}
$n0x=@($a.Objects).Count;$xi=(Typ $a 'InterfaceDescriptorData')[0];$ph=Put $a $hr 4;$pn=Put $a $gn[0] 4;Field $xi $CF 'FieldAccessType_Target';$xp=PRef $a $xi
PC $a (PRef $a $g1[0]) (HashId 'Out') $pn 0x0b87d370 2;$V3=0x0138b6e9;if(!$is){$V3=HashId 'HudCircleShow';Field $xi $V3 'FieldAccessType_Target'};PC $a $xp $V3 $pn 0x0b87d373 2;PC $a $pn (HashId 'Out') $ph 0x0028a000 2;PC $a $xp $CF $ph (-1756643285) 18
$z=Save-Edit $xn (To-Bytes $a);if(@($z.Objects).Count -ne $n0x+2 -or "$wg" -notin @($z.Dependencies|%{"$_"})){throw 'crosshair readback'}
$ag="$((Read-ModEbx $rd $mm[$an]).FileGuid)"
$o0=From-Bytes $vr;$want=[CB]::Order($o0,31900,31999);$n0=@($o0.Objects).Count;"unique ids before $([CB]::Uniq($o0))"
$x=From-Bytes $vr;[CB]::FY=$fY;$cp=From-Bytes $vr;$bo=[CB]::Pick($cp,'BoneComponentData');$yt=[CB]::Yaw($x).Transform.trans
if([Math]::Abs($yt.x-$PV[0])+[Math]::Abs($yt.y-$PV[1])+[Math]::Abs($yt.z-$PV[2]) -gt 1e-5){throw "pivot $($yt.x) $($yt.y) $($yt.z)"}
$n=@($x.Objects).Count;$bo.Flags=[uint32](($bo.Flags -band 0xfe000000L) -bor 0x18000000L -bor 31901);$bo.SetInstanceGuid([FrostySdk.Ebx.AssetClassGuid]::new([guid]::Empty,$n));$x.AddObject($bo)
[CB]::FY=$fY;[CB]::FP=$fP;[CB]::FC=$fC;[CB]::Move($x,$bo);PC $x ([FrostySdk.Ebx.PointerRef]::new([object][CB]::Aim($x,$ag))) $NF ([FrostySdk.Ebx.PointerRef]::new([object]$bo)) (HashId 'Transform') 1
$c2p=From-Bytes $vr;$b2=[CB]::Pick($c2p,'BoneComponentData');$n=@($x.Objects).Count;$b2.Flags=[uint32](($b2.Flags -band 0xfe000000L) -bor 0x1a000000L -bor 31902);$b2.SetInstanceGuid([FrostySdk.Ebx.AssetClassGuid]::new([guid]::Empty,$n));$x.AddObject($b2)
[CB]::Gun($x,$bo,$b2,$fQ);$ap=[FrostySdk.Ebx.PointerRef]::new([object][CB]::Aim($x,$ag));PC $x $ap $PF ([FrostySdk.Ebx.PointerRef]::new([object]$b2)) (HashId 'Transform') 1
PC $x $ap $CF ([FrostySdk.Ebx.PointerRef]::new([object][CB]::Aim($x,$xg))) $CF 18
function BF($f){[FrostySdk.Ebx.PointerRef]::new([object][CB]::ByFlag($x,$f))}
if($is){PC $x (BF 261640502) (-709588) $ap (HashId 'GunSight') 18;PC $x (BF 261745231) (-709588) $ap (HashId 'RoofSight') 18
 PC $x (BF 14687158) (HashId 'IsActive') $ap (HashId 'GunStance') 17
}else{$xp=[FrostySdk.Ebx.PointerRef]::new([object][CB]::Aim($x,$xg));PC $x (BF 243520132) (-709588) $xp (HashId 'HudCircleShow') 18
 $gb0=$null;foreach($c in $x.RootObject.PropertyConnections){if($c.TargetFieldId -eq -1886708048 -and $c.Source.Internal.GetType().Name -eq 'AndEntityData'){$gb0=$c.Source}};if(!$gb0){throw 'gun back'};PC $x $gb0 (HashId 'Out') $ap (HashId 'GunBack') 18}
if($is){$c3p=From-Bytes $vr;$b3=[CB]::Pick($c3p,'BoneComponentData');$n=@($x.Objects).Count;$b3.Flags=[uint32](($b3.Flags -band 0xfe000000L) -bor 0x18000000L -bor 31903);$b3.SetInstanceGuid([FrostySdk.Ebx.AssetClassGuid]::new([guid]::Empty,$n));$x.AddObject($b3)
 [CB]::Ring($x,2124661033,2048255201,$b3);PC $x $ap (HashId 'RoofGunTransform') ([FrostySdk.Ebx.PointerRef]::new([object]$b3)) (HashId 'Transform') 1;PC $x (BF 2397347) (HashId 'IsActive') $ap (HashId 'RoofStance') 17}
$po=[CB]::Parts((From-Bytes $vr));if($po -ne [CB]::Parts($x)){throw 'part order changed'};"part order kept: $($po.Split(',').Count) parts"
[GB]::Counts($x,$(if($is){3}else{2}))
$bb=To-Bytes $x;$z=From-Bytes $bb;"car objects $n0 -> $(@($z.Objects).Count)";if(@($z.Objects).Count -ne $n0+$(if($is){3}else{2})){throw "count"}
$null=Save-Edit $veh $bb

}
$rows|Set-Content "$out\list.tsv" -Encoding ascii;$st.Close();"rows $($rows.Count) edits $ne"
