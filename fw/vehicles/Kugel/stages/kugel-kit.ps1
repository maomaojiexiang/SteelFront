# main gun and smoke unlocks, one weapon stance, crosshair gate
$ze=$vehicle.RootObject.EventConnections;$zp_e=0
foreach($q in $ze){if([object]::ReferenceEquals($q.Source.Internal,$zp_h) -and $q.SourceEvent.Id -eq -1308977461 -and $q.TargetEvent.Id -eq $ids9['KugelGunFire']){$zp_e++}};if($zp_e -ne 1){throw "gunfire $zp_e"}
$zp_a=[TreeIx]::All($entity)
$zp_g=XaUnlock 'MG34_Firing';$zp_c=XaUnlock 'MK103_AA_Firing'
$zp_fl=@([TreeIx]::Kind($zp_b,'StanceFilterComponentData'));$zp_mg=$null;$zp_heflt=$null
foreach($f in $zp_fl){foreach($c in $f.Components){
 if([object]::ReferenceEquals($c.Internal,$zp_g)){$zp_mg=$f}
 if([object]::ReferenceEquals($c.Internal,$zp_c)){$zp_heflt=$f}}}
if(!$zp_mg -or !$zp_heflt -or $zp_mg.Components.Count -ne 1 -or $zp_heflt.Components.Count -ne 1){throw 'stance filters'}
if($zp_mg.ValidStances.Count -ne 1 -or $zp_mg.ValidStances[0] -ne 1 -or $zp_heflt.ValidStances.Count -ne 1 -or $zp_heflt.ValidStances[0] -ne 0){throw 'stance values'}
$zp_z=$am.GetEbx($ft+'Unlocks/U_FRA_FT-17_Primary_37mm');if($zp_c.UnlockAssetGuid -ne $zp_z.RootInstanceGuid -or $zp_c.UnlockIdentifier -ne $zp_z.RootObject.Identifier){throw 'unlock guid convention'}
$zp_c.UnlockAssetGuid=$zh_u.RootInstanceGuid;$zp_c.UnlockIdentifier=$zh_u.RootObject.Identifier;if($zp_c.UnlockIdentifier -ne $zh_u.RootObject.Identifier){throw 'main unlock'}
$ks_z=$am.GetEbx($ft+'Unlocks/U_FRA_FT-17_Equipment_Smoke');if($xs_u.UnlockAssetGuid -ne $ks_z.RootInstanceGuid -or $xs_u.UnlockIdentifier -ne $ks_z.RootObject.Identifier){throw 'smoke unlock donor'}
$xs_u.UnlockAssetGuid=$ks_u.RootInstanceGuid;$xs_u.UnlockIdentifier=$ks_u.RootObject.Identifier;if($xs_u.UnlockIdentifier -ne $ks_u.RootObject.Identifier){throw 'smoke unlock'}
# the driver keeps one stance (the gun): no other key puts the gun away
Add-Type -TypeDefinition 'using System;using System.Collections;public static class PilotStance{
static object G(object o,string n){return o.GetType().GetProperty(n).GetValue(o,null);}static void S(object o,string n,object v){var p=o.GetType().GetProperty(n);p.SetValue(o,Convert.ChangeType(v,p.PropertyType),null);}
public static string One(IEnumerable objs,int key){object e=null;int c=0;foreach(var o in objs)if(o.GetType().Name=="DiceShooterVehicleEntryComponentData"&&Convert.ToInt32(G(o,"NumberOfStances"))==2){e=o;c++;}
if(c!=1)throw new Exception("driver seats "+c);var l=(IList)G(e,"DirectStanceSwitches");if(l.Count!=0)throw new Exception("driver switches "+l.Count);
var t=l.GetType().GetGenericArguments()[0];var s=Activator.CreateInstance(t);var i=(IList)G(s,"Inputs");if(i==null){i=(IList)Activator.CreateInstance(t.GetProperty("Inputs").PropertyType);}
i.Add(Convert.ChangeType(key,i.GetType().GetGenericArguments()[0]));t.GetProperty("Inputs").SetValue(s,i,null);S(s,"Stance",0);l.Add(s);S(e,"NumberOfStances",1);
var b=((IList)G(e,"DirectStanceSwitches"))[0];return G(e,"NumberOfStances")+"/"+((IList)G(b,"Inputs"))[0]+"->"+G(b,"Stance");}}'
$ps=[PilotStance]::One($vehicle.Objects,871087123);if($ps -ne '1/871087123->0'){throw "driver stance $ps"}
# the old HE and case-shot guns no longer trade a round with each other; the skill has its own firing data and ammo
$ze=$vehicle.RootObject.EventConnections;$ze_n=0
for($k=$ze.Count-1;$k -ge 0;$k--){$s=$ze[$k].Source.Internal;$t=$ze[$k].Target.Internal;if((([object]::ReferenceEquals($s,$zp_h) -and [object]::ReferenceEquals($t,$zp_w)) -or ([object]::ReferenceEquals($s,$zp_w) -and [object]::ReferenceEquals($t,$zp_h))) -and $ze[$k].TargetEvent.Id -eq 1222033723){$ze.RemoveAt($k);$ze_n++}}
if($ze_n -ne 1){throw "shared ammo $ze_n"}
# v0.5708 crosshair: the never fitted 75 mm gate follows the slot 1 AP stance (stance 0) and the slot 1 main unlock
$zx_f=Hx 0x3c3b59d3L;$zx_u=Hx 0x0fd24d0eL;$zx_o=@();$zx_n=0
foreach($h in [TreeIx]::Kind($zp_a,'BFUnlockComponentData')){if([uint32]$h.UnlockIdentifier -eq 3910360921L){$zx_o+=$h}}
$zx_g=$null;foreach($q in $pc){if($q.SourceFieldId -eq $zx_u){foreach($h in $zx_o){if([object]::ReferenceEquals($q.Source.Internal,$h) -and $q.Target.Internal -is [FrostySdk.Ebx.AndEntityData]){if($zx_g){throw 'two 75 gates'};$zx_g=$q.Target.Internal}}}}
if(!$zx_g){throw '75 gate'}
foreach($q in $pc){if([object]::ReferenceEquals($q.Target.Internal,$zx_g)){
 if($q.SourceFieldId -eq $zx_f -and [object]::ReferenceEquals($q.Source.Internal,$zp_mg)){$q.Source=[FrostySdk.Ebx.PointerRef]::new([object]$zp_heflt);$zx_n++}
 elseif($q.SourceFieldId -eq $zx_u){$q.Source=[FrostySdk.Ebx.PointerRef]::new([object]$zp_c);$zx_n+=10}else{throw 'gate input'}}}
$zx_t=@();foreach($q in $pc){if([object]::ReferenceEquals($q.Source.Internal,$zx_g)){$zx_t+=$q.Target.Internal.GetType().Name}}
if($zx_n -ne 11 -or "$zx_t" -ne 'OrEntityData'){throw "ap crosshair $zx_n $zx_t"}
"Kugelblitz: gun on the left button, smoke on key 4, one stance"
