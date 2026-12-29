# ZSU-37: single 37 mm 61-K anti-air gun, quick repair, engine smoke on key 4
Add-Type -TypeDefinition @"
using System;using System.Collections;using System.Collections.Generic;using System.Reflection;
public static class TreeIx{
 static object G(object o,string n){var p=o.GetType().GetProperty(n);return p==null?null:p.GetValue(o,null);}
 static void W(object o,List<object> l){var c=G(o,"Components") as IList;if(c==null)return;foreach(var x in c)if(G(x,"Type").ToString()=="Internal"){var k=G(x,"Internal");l.Add(k);W(k,l);}}
 public static List<object> All(object r){var l=new List<object>();W(r,l);return l;}
 public static object Get(object o,string n){return G(o,n);}
 public static void Set(object o,string n,object v){var bf=BindingFlags.Public|BindingFlags.Instance;var p=o.GetType().GetProperty(n,bf);if(p!=null&&p.CanWrite){p.SetValue(o,v,null);return;}var f=o.GetType().GetField(n,bf);if(f!=null)f.SetValue(o,v);}
 public static object Pick(object eb,string t,int id){var l=G(eb,"Objects") as IEnumerable;if(l==null)return null;foreach(var o in l){if(o.GetType().Name!=t)continue;var g=o.GetType().GetMethod("GetInstanceGuid").Invoke(o,null);var ii=(int)G(g,"InternalId");if(id<0||ii==id)return o;}return null;}
 public static object[] Kind(List<object> a,string t){return a.FindAll(x=>x.GetType().Name==t).ToArray();}
 public static object[] Find(List<object> a,object o){foreach(var h in a){var c=G(h,"Components") as IList;if(c!=null)for(int i=0;i<c.Count;i++)if(ReferenceEquals(G(c[i],"Internal"),o))return new object[]{c,i};}return null;}
 public static int Moved(List<object> a,List<object> b,string t){int n=0;for(int i=0;i<a.Count;i++)if(a[i].GetType().Name==t&&!(i<b.Count&&ReferenceEquals(a[i],b[i])))n++;return n;}
 public static object Dup(object s){var d=Activator.CreateInstance(s.GetType());foreach(var p in s.GetType().GetProperties())if(p.CanWrite&&p.GetIndexParameters().Length==0&&!p.Name.StartsWith("__"))p.SetValue(d,p.GetValue(s,null),null);return d;}
}
"@
& {
$xb_before=[TreeIx]::All($entity)
function XaParent($o){$f=[TreeIx]::Find($xb_before,$o);if(!$f){throw 'no parent'};return ,$f}
$xb_w=@{};$xb_cb=$null
foreach($o in [TreeIx]::Kind($xb_before,'WeaponComponentData')){$xb_w[$am.GetEbxEntry($o.WeaponFiring.External.FileGuid).Name.Split('/')[-1]]=$o};$xb_cb=[TreeIx]::Kind($xb_before,'ChildBarrelComponentData')[0]
function XaUnlock($n){$w=$xb_w[$n];if(!$w){throw "weapon $n"};foreach($h in [TreeIx]::Kind($xb_before,'BFUnlockComponentData')){foreach($r in $h.Components){if([object]::ReferenceEquals($r.Internal,$w)){return $h}}};throw "unlock $n"}
# repair: 30 s, 200 internal HP (20 on HUD) through its own interface field (the driver repair keeps 200)
$xr_i=$vehicle.RootObject.Interface.Internal;$xr_f=$null;foreach($f in $xr_i.Fields){if([int]$f.Id -eq (Hx 0xf79143d7L)){$xr_f=$f}}
if($xr_f.Value -ne 'Float32 200'){throw 'repair field'}
$xr_n=[TreeIx]::Dup($xr_f);$xr_n.Id=Get-Id32 'ZSU37TrackRepairHealth';$xr_s='0x{0:x8}' -f $xr_n.Id;$xr_n.Name=$xr_s;if($xr_n.Id -ne (Get-Id32 'ZSU37TrackRepairHealth')){throw 'repair id'};$xr_n.Value='Float32 200';$xr_i.Fields.Add($xr_n);$xr_c=0
foreach($q in $pc){if($q.SourceFieldId -eq (Hx 0xf79143d7L) -and $q.TargetFieldId -eq (Hx 0xb5380fbfL)){$q.SourceFieldId=$xr_n.Id;$q.SourceField=$xr_s;if($q.SourceFieldId -ne $xr_n.Id){throw 'repair source'};$xr_c++}}
if($xr_c -ne 1 -or $xr_n.Value -ne 'Float32 200' -or $xr_f.Value -ne 'Float32 200'){throw 'repair wiring'}
function XaFire($w,$name,$block){
 $x=Copy-Ebx $am.GetEbxEntry($w.WeaponFiring.External.FileGuid).Name ('Gameplay/Vehicles/Custom_ZSU37/'+$name);$n=0
 foreach($o in $x.Objects){if($o.GetType().Name -eq 'FiringFunctionData'){& $block $o;$n++}};if($n -ne 1){throw "fire $name"}
 $in=$x.RootObject.Data.Internal;if($in.GetType().Name -ne 'WeaponFiringData' -or $in.GetInstanceGuid().ExportedGuid -ne $w.WeaponFiring.External.ClassGuid){throw "inner $name"}
 $null=Add-NewAsset $x @($bid);$r=[FrostySdk.IO.EbxImportReference]::new();$r.FileGuid=$x.FileGuid;$r.ClassGuid=$w.WeaponFiring.External.ClassGuid;$w.WeaponFiring=[FrostySdk.Ebx.PointerRef]::new($r)}
XaFire $xb_w['Vehicle_Equipment_1_TrackRepair_Trigger'] 'TrackRepair_Trigger_ZSU37' {param($o) $a=$o.FireLogic.ReloadInfoArray;if($a.Count -ne 1 -or $a[0].ReloadTime -ne 15){throw 'repair time'};$q=$a[0];$q.ReloadTime=30;$a[0]=$q}
# key 3, quick repair: the stock one, 10% of the 750 hp hull = 75, 30 s, repairs no parts
$xq_f=$null;foreach($f in $xr_i.Fields){if([int]$f.Id -eq (Hx 0xe9b9be40L)){$xq_f=$f}};if(!$xq_f){throw 'quick repair field'};"quick repair stock heal $($xq_f.Value)"
$xq_n=[TreeIx]::Dup($xq_f);$xq_n.Id=Get-Id32 'ZSU37QuickRepairHealth';$xq_s='0x{0:x8}' -f $xq_n.Id;$xq_n.Name=$xq_s;$xq_n.Value='Float32 75';$xr_i.Fields.Add($xq_n);$xq_c=0
foreach($q in $pc){if($q.SourceFieldId -eq (Hx 0xe9b9be40L) -and $q.TargetFieldId -eq (Hx 0xb5380fbfL)){$q.SourceFieldId=$xq_n.Id;$q.SourceField=$xq_s;$xq_c++}};if($xq_c -ne 1 -or $xq_n.Value -ne 'Float32 75'){throw "quick repair wiring $xq_c"}
if(!$xb_w['Vehicle_Equipment_1_EmergencyRepair_Trigger']){throw 'quick repair weapon'}
XaFire $xb_w['Vehicle_Equipment_1_EmergencyRepair_Trigger'] 'EmergencyRepair_Trigger_ZSU37' {param($o) $a=$o.FireLogic.ReloadInfoArray;$q=$a[0];$q.ReloadTime=30;$a[0]=$q;if($o.FireLogic.ReloadInfoArray[0].ReloadTime -ne 30){throw 'quick repair time'}}
# key 4, engine smoke: the stock generator with its own effects and events, as on the IS-2
$xs_w=$xb_w['Vehicle_Equipment_2_Smoke_Deploy'];$xs_u=XaUnlock 'Vehicle_Equipment_2_Smoke_Deploy';$xs_k=0;$xs_n=@($vehicle.RootObject.EventConnections|?{[object]::ReferenceEquals($_.Source.Internal,$xs_w)}).Count;if($xs_w.Components.Count -ne 0 -or $xs_n -ne 3){throw "engine smoke $xs_n"}
# one barrel: both child barrels sit on the bore, so the object counts stay as tested
$kb_w=$xb_w['M61K_AA_Firing'];if(!$kb_w -or $kb_w.Components.Count -ne 0 -or !$kb_w.SequentialFiring){throw 'gun barrels'}
foreach($v in 0,0){$b=[TreeIx]::Dup($xb_cb);$m=[Activator]::CreateInstance($xb_cb.Transform.GetType());$m.right.x=[single]1;$m.up.y=[single]1;$m.forward.z=[single]1;$m.trans.x=[single]$v
 $b.Transform=$m;$b.AlignTransform=[TreeIx]::Dup($xb_cb.AlignTransform);$b.Flags=[uint32]($xb_cb.Flags+7919*(++$xs_k))
 $b.SetInstanceGuid([FrostySdk.Ebx.AssetClassGuid]::new([guid]::NewGuid(),-1));$vehicle.AddObject($b,$false);$kb_w.Components.Add([FrostySdk.Ebx.PointerRef]::new([object]$b))}
if($kb_w.Components.Count -ne 2 -or $kb_w.Components[0].Internal.Transform.trans.x -ne 0 -or $kb_w.Components[1].Internal.Transform.trans.x -ne 0){throw 'gun barrel copies'}
# the smoke stays in its place; the four unused gun pairs go behind the pitch bone and the AP gun to the end of the chassis (hull space as before), so that no PartComponent changes its position in the tree
$xt_idle=@('FRA_FT-17_20mm_CA_Firing','FRA_FT-17_20mm_HE_Firing','FRA_FT-17_75mm_HE_Firing','HMG_Firing_FT-17'|%{XaUnlock $_});$xt_r=@()
foreach($u in $xt_idle){if($u.Components.Count -ne 1){throw 'idle pair'};$p=XaParent $u;$xt_r+=$p[0][$p[1]];$p[0].RemoveAt($p[1])}
$kc=XaParent (XaUnlock 'ZSU37_CA_Firing');$kc_r=$kc[0][$kc[1]];$kc[0].RemoveAt($kc[1])
$p=XaParent $zc_pit;if(![object]::ReferenceEquals($p[0],$zc_yaw.Components)){throw 'yaw bone'};foreach($k in 3,2,1,0){$p[0].Insert($p[1]+1,$xt_r[$k])}
$xt_ch=[TreeIx]::Kind($xb_before,'ChassisComponentData')[0];$xt_ch.Components.Add($kc_r)
$xb_after=[TreeIx]::All($entity);$xt_m=[TreeIx]::Moved($xb_before,$xb_after,'PartComponentData')
if($xt_m){Add-Type 'using System;using System.Collections.Generic;public static class Nm{public static string L(List<object> a){var s="";for(int i=0;i<a.Count;i++){var n=a[i].GetType().Name.Replace("ComponentData","");s+=(n=="Part"?"P":n=="BFUnlock"?"u":n=="Weapon"?"w":n=="ChildBarrel"?"b":n.Length>9?n.Substring(0,9):n)+i+" ";}return s;}}';"BEFORE $([Nm]::L($xb_before))";"AFTER $([Nm]::L($xb_after))";for($i=0;$i -lt $xb_before.Count;$i++){if($xb_before[$i].GetType().Name -eq 'WeaponComponentData'){"W$i $($am.GetEbxEntry($xb_before[$i].WeaponFiring.External.FileGuid).Name.Split('/')[-1])"}}}
"tree $($xb_before.Count) -> $($xb_after.Count) parts moved $xt_m";if($xt_m -ne 0 -or $xb_after.Count -ne $xb_before.Count+2){throw 'component tree'}
foreach($n in 'ClientRuntimeComponentCount','ServerRuntimeComponentCount','ClientRuntimeTransformationCount','ServerRuntimeTransformationCount'){$was=$entity.$n;$entity.$n=$was+$(2);if($entity.$n -ne @{ClientRuntimeComponentCount=190;ServerRuntimeComponentCount=171;ClientRuntimeTransformationCount=152;ServerRuntimeTransformationCount=132}[$n]){throw "count $n"};"$n $was -> $($entity.$n)"}
Add-Type -TypeDefinition 'using System;using System.Reflection;public static class Ry{public static object Get(object o,string n){return o.GetType().GetProperty(n,BindingFlags.Public|BindingFlags.Instance).GetValue(o,null);}public static System.Collections.IList Direct(System.Collections.IEnumerable l){foreach(var o in l)if(o.GetType().Name.EndsWith("EntryComponentData")){var p=o.GetType().GetProperty("DirectStanceSwitches");if(p==null)continue;var q=p.GetValue(o,null) as System.Collections.IList;if(q!=null&&q.Count==2)return q;}return null;}public static void Set(object o,string n,object v){var p=o.GetType().GetProperty(n,BindingFlags.Public|BindingFlags.Instance);p.SetValue(o,v,null);}}'
$zp_b=[TreeIx]::All($entity);$zp_h=$xb_w['M61K_AA_Firing'];$zp_w=$xb_w['ZSU37_CA_Firing'];if(!$zp_h -or !$zp_w){throw 'ap weapons'}
$zp_o=$script:xa_he
if(!$zp_o -or $zp_o.FileGuid -ne $zp_h.WeaponFiring.External.FileGuid -or $zp_h.ImpulseStrength -ne 900){throw 'gun slot 1'}
. "$PSScriptRoot\zsu37-kit.ps1"
# turret durability 400 -> 1000
$xd=@();foreach($o in $vehicle.Objects){if($o -is [FrostySdk.Ebx.AngleDamageEntityData] -and $o.MaxHealth -eq 400){$xd+=$o}};if($xd.Count -ne 1){throw 'turret durability'}
$xd_t=@();foreach($q in $vehicle.RootObject.LinkConnections){if([object]::ReferenceEquals($q.Source.Internal,$xd[0])){$o=$q.Target.Internal;if($o.GetType().Name -eq 'PartComponentData'){$xd_t+=[int]$o.HealthStates[0].Internal.PartIndex}}}
"turret damage parts $($xd_t -join ',')";if($xd_t -notcontains 31){throw 'not the turret'};$xd[0].MaxHealth=1000
"v0.45 kit done"
}
