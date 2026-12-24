# IS2 slot 5. The universal trigger and the projectile each get a private identity.
# Disconnect the old cannon sound, recoil, ammo delay and aiming gate.
$ze=$vehicle.RootObject.EventConnections;$zp_e=0;$zp_x=0
for($k=$ze.Count-1;$k -ge 0;$k--){$q=$ze[$k];if([object]::ReferenceEquals($q.Source.Internal,$zp_w) -and $q.SourceEvent.Id -eq -1308977461){$ze.RemoveAt($k);$zp_x++}}
foreach($q in $ze){if([object]::ReferenceEquals($q.Source.Internal,$zp_h) -and $q.SourceEvent.Id -eq -1308977461 -and $q.TargetEvent.Id -eq $ids9['IS2GunFire']){$zp_e++}}
if($zp_e -ne 1 -or $zp_x -lt 3){throw "gunfire/recoil detach $zp_e $zp_x"}
$zp_ap=0;for($k=$pc.Count-1;$k -ge 0;$k--){$q=$pc[$k];if([object]::ReferenceEquals($q.Target.Internal,$zp_w) -and [int]$q.TargetFieldId -eq (Hx 0x000817e0L)){$pc.RemoveAt($k);$zp_ap++}}
if($zp_ap -ne 1){throw "trigger aim gate $zp_ap"}
function ZG-Clone($src,$dst){
 $eb=Copy-Ebx $src $dst
 foreach($o in $eb.Objects){
  if([object]::ReferenceEquals($o,$eb.RootObject)){continue}
  $gh=$o.GetInstanceGuid();if($gh.ExportedGuid -ne [guid]::Empty){$o.SetInstanceGuid([FrostySdk.Ebx.AssetClassGuid]::new([guid]::NewGuid(),[int]$gh.InternalId))}
 }
 return $eb
}
function ToWRef($x,$wf){$r=[FrostySdk.IO.EbxImportReference]::new();$r.FileGuid=$x.FileGuid;$r.ClassGuid=$wf.GetInstanceGuid().ExportedGuid;return [FrostySdk.Ebx.PointerRef]::new($r)}
$zu_src='Gameplay/Vehicles/common/EquipmentData/Vehicle_Equipment_1_Universal_Trigger'
$zu=ZG-Clone $zu_src 'Gameplay/Vehicles/Custom_IS2/BurstLoad_Firing'
$zu_f=@($zu.Objects|?{$_.GetType().Name -eq 'FiringFunctionData'});$zu_wf=$zu.RootObject.Data.Internal
if($zu_f.Count -ne 1 -or $zu_wf.GetType().Name -ne 'WeaponFiringData'){throw 'at trigger'}
$zu_ff=$zu_f[0]
if(!$zu_ff.IsPassiveWeapon -or [uint32]$zu_ff.FireLogic.FireInputAction -ne 1942541400L -or $zu_ff.FireLogic.ReloadInfoArray[0].ReloadTime -ne 10 -or $zu_ff.Ammo.MagazineCapacity -ne 1){throw 'trigger stock'}
$zu_ff.FireLogic.FireInputAction=[uint32]871087121
$reload=$zu_ff.FireLogic.ReloadInfoArray
$round=$reload[0];$round.ReloadTime=[single]60;$reload[0]=$round
if([uint32]$zu_ff.FireLogic.FireInputAction -ne 871087121 -or $zu_ff.FireLogic.ReloadInfoArray[0].ReloadTime -ne 60 -or $zu_ff.Ammo.MagazineCapacity -ne 1 -or !$zu_ff.IsPassiveWeapon){throw 'trigger values'}
$zu_ff.Shot.ProjectileData.Internal.StartDamage=0;$zu_ff.Shot.ProjectileData.Internal.EndDamage=0;$null=Add-NewAsset $zu @($bid)
$zg_k=0
$zp_w.WeaponFiring=ToWRef $zu $zu_wf
$zp_w.DamageGiverName='Impact';$zp_w.ImpulseStrength=[single]0;$zp_w.SoundsEnabledTunguskaHack=$true
# Chassis holder, without barrel offset or recoil.
$neutral=[Activator]::CreateInstance($zp_w.Transform.GetType())
$neutral.right.x=1;$neutral.up.y=1;$neutral.forward.z=1
$zp_w.Transform=$neutral
$zg_zk=$null
foreach($o in [TreeIx]::Kind([TreeIx]::All($entity),'DiceShooterVehicleEntryComponentData')){$v=[TreeIx]::Get($o,'NumberOfStances');if($v -ne $null -and [int]$v -eq 2){$zg_zk=$o;break}}
if([object]::ReferenceEquals($zg_zk,$null)){throw 'driver entry'}
$zp_g=XaUnlock 'IS2_CA_Firing';$zp_c=XaUnlock 'D25T_HE_Firing'
$zp_fl=@([TreeIx]::Kind($zp_b,'StanceFilterComponentData'));$zp_mg=$null;$zp_heflt=$null
foreach($f in $zp_fl){foreach($c in $f.Components){
 if([object]::ReferenceEquals($c.Internal,$zp_g)){$zp_mg=$f}
 if([object]::ReferenceEquals($c.Internal,$zp_c)){$zp_heflt=$f}}}
if(!$zp_mg -or !$zp_heflt -or $zp_mg.Components.Count -ne 2 -or $zp_heflt.Components.Count -ne 1){throw 'stance filters'}
if($zp_mg.ValidStances.Count -ne 1 -or $zp_mg.ValidStances[0] -ne 1 -or $zp_heflt.ValidStances.Count -ne 1 -or $zp_heflt.ValidStances[0] -ne 0){throw 'stance values'}
$zp_gr=$null;for($k=0;$k -lt $zp_mg.Components.Count;$k++){if([object]::ReferenceEquals($zp_mg.Components[$k].Internal,$zp_g)){$zp_gr=$zp_mg.Components[$k];$zp_mg.Components.RemoveAt($k);break}}
if(!$zp_gr){throw 'skill holder'}
$holder=[TreeIx]::Find($zp_b,$zp_mg);$holder[0].Insert($holder[1]+1,$zp_gr)
$zp_g.UnlockIdentifier=$zp_u.RootObject.Identifier;$zp_g.UnlockAssetGuid=$zp_u.RootInstanceGuid
if($zp_g.UnlockIdentifier -ne $zp_u.RootObject.Identifier -or $zp_g.Components.Count -ne 1 -or $zp_mg.Components.Count -ne 1){throw 'skill holder set'}
$m=[Activator]::CreateInstance($zp_g.Transform.GetType());$m.right.x=[single]1;$m.up.y=[single]1;$m.forward.z=[single]1;$zp_g.Transform=$m
$zp_a=[TreeIx]::All($entity);$zp_m=[TreeIx]::Moved($zp_b,$zp_a,'PartComponentData');"ap tree $($zp_b.Count) -> $($zp_a.Count) parts moved $zp_m";if($zp_m -or $zp_a.Count -ne $zp_b.Count+$zg_k -or @([TreeIx]::Kind($zp_b,'PartComponentData')).Count -ne @([TreeIx]::Kind($zp_a,'PartComponentData')).Count){throw 'ap tree'}
# own key tables (stock tables stay as they are): key 5 -> select item 5 -> action 871087121, the skill's direct fire action
$zi_n='Gameplay/Input/InputConcepts_Tank';$zi=Copy-Ebx $zi_n 'Gameplay/Input/InputConcepts_IS2_Tank5';$zi.RootObject.Identifier=Get-PlainHash 'InputConcepts_IS2_Tank5';$zi_x=$am.GetEbx($zi_n)
if([object]::ReferenceEquals($zi.RootObject,$zi_x.RootObject)){throw 'shared key table'}
$zi_a=@($zi_x.Objects|?{$_.GetType().Name -eq 'InputActionsData' -and "$($_.ConceptIdentifier)" -eq 'ConceptSelectInventoryItem2'});if($zi_a.Count -ne 1){throw 'key template'};$zi_a=$zi_a[0]
$zi_k=$zi_a.InputActions[0].Internal;if($zi_k.GetType().Name -ne 'KeyboardInputActionData' -or "$($zi_k.Key)" -ne 'IDK_2'){throw 'key row'}
if(@($zi.Objects|?{$_.GetType().Name -eq 'KeyboardInputActionData' -and "$($_.Key)" -eq 'IDK_5'}).Count){throw 'key 5 taken'}
$zi_k.Key=[Enum]::Parse($zi_k.Key.GetType(),'IDK_5');$zi_a.ConceptIdentifier=[Enum]::Parse($zi_a.ConceptIdentifier.GetType(),'ConceptSelectInventoryItem5')
while($zi_a.InputActions.Count -gt 1){$zi_a.InputActions.RemoveAt(1)}
$zi_m=@($zi.Objects|?{$_.GetType().Name -eq 'EntryInputActionMapData'}|?{@($_.Actions|?{"$($_.Internal.ConceptIdentifier)" -eq 'ConceptSelectInventoryItem2'}).Count});if($zi_m.Count -ne 25){throw 'key map'}
foreach($o in $zi_k,$zi_a){$o.SetInstanceGuid([FrostySdk.Ebx.AssetClassGuid]::new([guid]::NewGuid(),-1));$zi.AddObject($o,$false)}
foreach($o in $zi_m){$o.Actions.Add([FrostySdk.Ebx.PointerRef]::new([object]$zi_a));if($o.Actions.Count -ne 41){throw 'key rows'}}
# Mirror the original fire binding for each input layout. No new physical keys.
& {
 $cache=@{}
 foreach($layout in $zi_m){
  $fireRows=@($layout.Actions|Where-Object {"$($_.Internal.ConceptIdentifier)" -eq 'ConceptFire'})
  if($fireRows.Count -ne 1 -or @($layout.Actions|Where-Object {"$($_.Internal.ConceptIdentifier)" -match 'Item[678]$'}).Count){throw 'D25 binding collision'}
  $src=$fireRows[0].Internal
  foreach($tier in 1..2){
   $key="$($src.GetInstanceGuid().InternalId)/$tier"
   if(!$cache.ContainsKey($key)){
    $alias=[FrostySdk.Ebx.InputActionsData]::new()
    $alias.ConceptIdentifier='ConceptSelectInventoryItem'+($tier+5)
    $alias.CopyKeyBindingFrom='ConceptFire'
    $alias.HideInKeyBindings=$true
    foreach($button in $src.InputActions){$alias.InputActions.Add($button)}
    $alias.SetInstanceGuid([FrostySdk.Ebx.AssetClassGuid]::new([guid]::NewGuid(),-1))
    $zi.AddObject($alias,$false)
    $cache[$key]=[FrostySdk.Ebx.PointerRef]::new([object]$alias)
   }
   $layout.Actions.Add($cache[$key])
  }
 }
 if($cache.Count -ne 8){throw "D25 layout aliases $($cache.Count)"}
}
Add-NewAsset $zi @($bid)
$zj_n='Gameplay/Input/DefaultVehicleInputMapping';$zj=Copy-Ebx $zj_n 'Gameplay/Input/VehicleInputMapping_IS2_Tank5';$zj_x=$am.GetEbx($zj_n)
$zj_a=@($zj_x.Objects|?{"$($_.ConceptIdentifier)" -eq 'ConceptSelectInventoryItem2'});if($zj_a.Count -ne 1 -or $zj_a[0].ActionIdentifier -ne 871087120){throw 'mapping row'};$zj_a=$zj_a[0]
$zj_a.ConceptIdentifier=[Enum]::Parse($zj_a.ConceptIdentifier.GetType(),'ConceptSelectInventoryItem5');$zj_a.ActionIdentifier=871087121
$zj_l=$zj.RootObject.Data.Internal.Mappings;if($zj_l.Count -ne 47){throw 'mapping list'}
$zj_a.SetInstanceGuid([FrostySdk.Ebx.AssetClassGuid]::new([guid]::NewGuid(),-1));$zj.AddObject($zj_a,$false);$zj_l.Add([FrostySdk.Ebx.PointerRef]::new([object]$zj_a));if($zj_l.Count -ne 48){throw 'mapping added'}
foreach($tier in 1..2){
 $aliasMap=[TreeIx]::Dup($zj_a)
 $aliasMap.ConceptIdentifier='ConceptSelectInventoryItem'+($tier+5)
 $aliasMap.ActionIdentifier=$script:D25Actions[$tier]
 foreach($old in $zj_l){if($old.Internal.ActionIdentifier -eq $aliasMap.ActionIdentifier -or $old.Internal.ConceptIdentifier -eq $aliasMap.ConceptIdentifier){throw 'D25 mapping collision'}}
 $aliasMap.SetInstanceGuid([FrostySdk.Ebx.AssetClassGuid]::new([guid]::NewGuid(),-1))
 $zj.AddObject($aliasMap,$false)
 $zj_l.Add([FrostySdk.Ebx.PointerRef]::new([object]$aliasMap))
}
Add-NewAsset $zj @($bid)
$zk=$zg_zk;if([object]::ReferenceEquals($zk,$null) -or [Ry]::Get($zk,'NumberOfStances') -ne 2){throw 'stances'}
[Ry]::Set($zk,'InputConceptDefinition',(New-Ref $zi));$zj_r=[FrostySdk.IO.EbxImportReference]::new();$zj_r.FileGuid=$zj.FileGuid;$zj_r.ClassGuid=$zj.RootObject.Data.Internal.GetInstanceGuid().ExportedGuid
$zj_w=[Ry]::Get($zk,'InputMapping').External.ClassGuid;if($zj_r.ClassGuid -ne $zj_w -or $zj_r.ClassGuid -eq $zj.RootInstanceGuid){throw 'mapping must point at the inner data'}
[Ry]::Set($zk,'InputMapping',[FrostySdk.Ebx.PointerRef]::new($zj_r))
$zp_z=$am.GetEbx($ft+'Unlocks/U_FRA_FT-17_Primary_37mm');if($zp_c.UnlockAssetGuid -ne $zp_z.RootInstanceGuid -or $zp_c.UnlockIdentifier -ne $zp_z.RootObject.Identifier){throw 'unlock guid convention'}
$zp_c.UnlockAssetGuid=$zh_u.RootInstanceGuid;$zp_c.UnlockIdentifier=$zh_u.RootObject.Identifier;if($zp_c.UnlockIdentifier -ne $zh_u.RootObject.Identifier){throw 'main unlock'}
# explicit key actions -> the two stances, same layout as the stock horse seat; key 5 no longer switches stance, it fires the skill
$zd_h=$null;foreach($e in @($am.EnumerateEbx()|?{$_.Type -eq 'VehicleBlueprint' -and $_.Name -match '/Horse$'})){$q=[Ry]::Direct($am.GetEbx($e.Name).Objects);if($q){$zd_h=$q;"stance template $($e.Name)"}};if(!$zd_h){throw 'stance template'}
$zd=[Ry]::Get($zk,'DirectStanceSwitches');if($zd.Count -ne 0){throw 'stance switches'}
$zd_s=@(@(871087123,0),@(871087120,1))
foreach($k in $zd_s){$x=[TreeIx]::Dup($zd_h[0]);$x.Inputs=[Activator]::CreateInstance($zd_h[0].Inputs.GetType());$x.Inputs.Add([Convert]::ChangeType($k[0],$zd_h[0].Inputs[0].GetType()));$x.Stance=$k[1];$zd.Add($x)}
$zd=[Ry]::Get($zk,'DirectStanceSwitches');if($zd.Count -ne 2){throw 'stance rows'};for($k=0;$k -lt 2;$k++){if($zd[$k].Inputs.Count -ne 1 -or $zd[$k].Inputs[0] -ne $zd_s[$k][0] -or $zd[$k].Stance -ne $zd_s[$k][1]){throw 'stance row'}}
if($zd_h[0].Inputs[0] -ne 871087123 -or $zd_h[1].Stance -ne 1){throw 'horse changed'}
# the old HE and case-shot guns no longer trade a round with each other; the skill has its own firing data and ammo
$ze=$vehicle.RootObject.EventConnections;$ze_n=0
for($k=$ze.Count-1;$k -ge 0;$k--){$s=$ze[$k].Source.Internal;$t=$ze[$k].Target.Internal;if((([object]::ReferenceEquals($s,$zp_h) -and [object]::ReferenceEquals($t,$zp_w)) -or ([object]::ReferenceEquals($s,$zp_w) -and [object]::ReferenceEquals($t,$zp_h))) -and $ze[$k].TargetEvent.Id -eq 1222033723){$ze.RemoveAt($k);$ze_n++}}
if($ze_n -ne 1){throw "shared ammo $ze_n"}
# v0.5708 crosshair: the never fitted 75 mm gate follows the slot 1 stance (stance 0) and the slot 1 main unlock
$zx_f=Hx 0x3c3b59d3L;$zx_u=Hx 0x0fd24d0eL;$zx_o=@();$zx_n=0
foreach($h in [TreeIx]::Kind($zp_a,'BFUnlockComponentData')){if([uint32]$h.UnlockIdentifier -eq 3910360921L){$zx_o+=$h}}
$zx_g=$null;foreach($q in $pc){if($q.SourceFieldId -eq $zx_u){foreach($h in $zx_o){if([object]::ReferenceEquals($q.Source.Internal,$h) -and $q.Target.Internal -is [FrostySdk.Ebx.AndEntityData]){if($zx_g){throw 'two 75 gates'};$zx_g=$q.Target.Internal}}}}
if(!$zx_g){throw '75 gate'}
foreach($q in $pc){if([object]::ReferenceEquals($q.Target.Internal,$zx_g)){
 if($q.SourceFieldId -eq $zx_f -and [object]::ReferenceEquals($q.Source.Internal,$zp_mg)){$q.Source=[FrostySdk.Ebx.PointerRef]::new([object]$zp_heflt);$zx_n++}
 elseif($q.SourceFieldId -eq $zx_u){$q.Source=[FrostySdk.Ebx.PointerRef]::new([object]$zp_c);$zx_n+=10}else{throw 'gate input'}}}
$zx_t=@();foreach($q in $pc){if([object]::ReferenceEquals($q.Source.Internal,$zx_g)){$zx_t+=$q.Target.Internal.GetType().Name}}
if($zx_n -ne 11 -or "$zx_t" -ne 'OrEntityData'){throw "ap crosshair $zx_n $zx_t"}

# Use a server-only unload after native projectile creation.
$unloadTemplate=@($ze|Where-Object {$_.TargetEvent.Id -eq 1768725803 -and "$($_.TargetType)" -eq 'EventConnectionTargetType_Server'})[0]
$spawnTemplate=@($ze|Where-Object {[object]::ReferenceEquals($_.Source.Internal,$zp_h) -and $_.SourceEvent.Id -eq -1308977461})[0]
if(!$unloadTemplate -or !$spawnTemplate){throw 'native rack event templates'}
$rackEvent=[TreeIx]::Dup($unloadTemplate)
$rackEvent.Source=$spawnTemplate.Source
$rackEvent.SourceEvent=[TreeIx]::Dup($spawnTemplate.SourceEvent)
$rackEvent.Target=$spawnTemplate.Source
$ze.Add($rackEvent)
'IS2 native rack: OnProjectileSpawned -> ForceUnloadAmmo (server)'
. "$PSScriptRoot\is2-tiers.ps1"


