# Kugel key 2, copied from the Panzer IV J. The universal trigger and the projectile each get a private identity.
# Disconnect the old cannon sound, recoil, ammo delay and aiming gate.
$ze=$vehicle.RootObject.EventConnections;$zp_e=0;$zp_x=0
for($k=$ze.Count-1;$k -ge 0;$k--){$q=$ze[$k];if([object]::ReferenceEquals($q.Source.Internal,$zp_w) -and $q.SourceEvent.Id -eq -1308977461){$ze.RemoveAt($k);$zp_x++}}
foreach($q in $ze){if([object]::ReferenceEquals($q.Source.Internal,$zp_h) -and $q.SourceEvent.Id -eq -1308977461 -and $q.TargetEvent.Id -eq $ids9['KugelGunFire']){$zp_e++}}
if($zp_e -ne 1 -or $zp_x -lt 1){throw "gunfire/recoil detach $zp_e $zp_x"}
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
$mine=ZG-Clone 'Gameplay/Gadgets/Medic/RifleLauncher/RifleGrenade_HE' 'Gameplay/Vehicles/Custom_Kugel/SMine_Projectile'
$gren=$mine.RootObject.Object.Internal
$blast=$gren.Explosion.Internal
$frag=$am.GetEbx('Gameplay/Gadgets/Grenades/Fragmented/FragGrenade_Projectile').RootObject.Object.Internal.Explosion.Internal
if($gren.Gravity -ne [single](-9.81) -or $blast.BlastDamage -ne 40 -or $frag.MaterialPair.Packed -ne 929529856){throw 'S-mine donor data'}
# Keep the stock HE crossbow bounce/impact logic, mesh, sounds and FX from WeaponsBundleCommon.
$blast.MaterialPair=[TreeIx]::Dup($frag.MaterialPair)
$blast.BlastDamage=[single]115
# Radii in metres from each detonation, independent of hull dimensions.
$blast.InnerBlastRadius=[single]6
$blast.BlastRadius=[single]8
$blast.AllowDamageToOwner=$false
$gren.CollisionDamage=0
$gren.CollisionSpeedMultiplier=[single]0.05
$gren.TimeToLive=[single]2
$gren.ShowHudIndicator=$true
$null=Add-NewAsset $mine @($bid)
$script:kgMine=$mine
function ToWRef($x,$wf){$r=[FrostySdk.IO.EbxImportReference]::new();$r.FileGuid=$x.FileGuid;$r.ClassGuid=$wf.GetInstanceGuid().ExportedGuid;return [FrostySdk.Ebx.PointerRef]::new($r)}
$zu_src='Gameplay/Vehicles/common/EquipmentData/Vehicle_Equipment_1_Universal_Trigger'
$zu=ZG-Clone $zu_src 'Gameplay/Vehicles/Custom_Kugel/SMine_Trigger_Firing'
$zu_f=@($zu.Objects|?{$_.GetType().Name -eq 'FiringFunctionData'});$zu_wf=$zu.RootObject.Data.Internal
if($zu_f.Count -ne 1 -or $zu_wf.GetType().Name -ne 'WeaponFiringData'){throw 'at trigger'}
$zu_ff=$zu_f[0]
if(!$zu_ff.IsPassiveWeapon -or [uint32]$zu_ff.FireLogic.FireInputAction -ne 1942541400L -or $zu_ff.FireLogic.ReloadInfoArray[0].ReloadTime -ne 10 -or $zu_ff.Ammo.MagazineCapacity -ne 1){throw 'trigger stock'}
$zu_ff.FireLogic.FireInputAction=[uint32]871087120
$reload=$zu_ff.FireLogic.ReloadInfoArray
$round=$reload[0];$round.ReloadTime=[single]30;$reload[0]=$round
if([uint32]$zu_ff.FireLogic.FireInputAction -ne 871087120 -or $zu_ff.FireLogic.ReloadInfoArray[0].ReloadTime -ne 30 -or $zu_ff.Ammo.MagazineCapacity -ne 1 -or !$zu_ff.IsPassiveWeapon){throw 'trigger values'}
$null=Add-NewAsset $zu @($bid)
$script:kgMineTrigger=$zu
$zp_w.WeaponFiring=ToWRef $zu $zu_wf
$zp_w.DamageGiverName='Impact';$zp_w.ImpulseStrength=[single]0;$zp_w.SoundsEnabledTunguskaHack=$true
# Chassis holder, without barrel offset or recoil.
$neutral=[Activator]::CreateInstance($zp_w.Transform.GetType())
$neutral.right.x=1;$neutral.up.y=1;$neutral.forward.z=1
$zp_w.Transform=$neutral
$pu=$am.GetEbx('Gameplay/Vehicles/RU_PutilovGarford/RU_PutilovGarford')
$pu_sp=[TreeIx]::Pick($pu,'EventSplitterEntityData',578)
$pu_dl=[TreeIx]::Pick($pu,'DelayEntityData',548)
$pu_fp=[TreeIx]::Pick($pu,'FireProjectileEntityData',160)
$pu_tq=[TreeIx]::Pick($pu,'TransformQueryEntityData',391)
$pu_tm=[TreeIx]::Pick($pu,'TransformMultiplierEntityData',310)
if(!$pu_sp -or !$pu_dl -or !$pu_fp -or !$pu_tq -or !$pu_tm){throw 'putilov chain templates'}
function ZG-Node($src,$k){
 $o=[TreeIx]::Dup($src)
 $o.SetInstanceGuid([FrostySdk.Ebx.AssetClassGuid]::new([guid]::NewGuid(),-1))
 $o.Flags=[uint32]($o.Flags+7919*$k)
 $vehicle.AddObject($o,$false)
 $entity.Components.Add([FrostySdk.Ebx.PointerRef]::new([object]$o))
 return $o
}
$zg_k=0
$zg_sp=ZG-Node $pu_sp (++$zg_k)
$zg_dh=ZG-Node $pu_dl (++$zg_k)
$zg_dh.Delay=[single]0.15
$zg_dh.Realm='Realm_ClientAndServer'
$zg_dh.TimeDeltaType='TimeDeltaType_World'
$zg_dh.RemoveDuplicateEvents=$true
$zg_tq=ZG-Node $pu_tq (++$zg_k)
if(!$zg_tq.AlwaysEnabled -or !$zg_tq.UseCachedWorldTransform -or "$($zg_tq.Realm)" -ne 'Realm_ClientAndServer'){throw 'S-mine hull transform'}
function ZG-Param($fp,$file,$root,$speed){
 $fp.Realm='Realm_ClientAndServer'
 $pd=[TreeIx]::Dup($fp.FireProjectileData)
 $pd.Speed=[single]$speed
 $r=[FrostySdk.IO.EbxImportReference]::new();$r.FileGuid=$file;$r.ClassGuid=$root
 $pd.ProjectileBlueprint=[FrostySdk.Ebx.PointerRef]::new($r)
 $pd.ProjectileData=[Activator]::CreateInstance([FrostySdk.Ebx.PointerRef])
 $pd.UnlockAssetGuid=[guid]::Empty;$pd.HasUnlockAssetGuid=$false;$pd.SpawnVisualAtWeaponBone=$false
 $list=[Activator]::CreateInstance($fp.FireProjectileDataList.GetType())
 $fp.FireProjectileDataList=$list
 $fp.FireProjectileData=$pd
 $fp.Index=-1
 if($fp.FireProjectileDataList.Count -ne 0 -or $fp.Index -ne -1 -or $fp.FireProjectileData.Speed -ne [single]$speed -or "$($fp.FireProjectileData.ProjectileBlueprint.Type)" -ne 'External' -or $fp.FireProjectileData.ProjectileBlueprint.External.FileGuid -ne $file -or $fp.FireProjectileData.ProjectileBlueprint.External.ClassGuid -ne $root -or "$($fp.FireProjectileData.ProjectileData.Type)" -ne 'Null'){throw 'fire projectile param'}
}
$zg_zk=$null
foreach($o in [TreeIx]::Kind([TreeIx]::All($entity),'DiceShooterVehicleEntryComponentData')){$v=[TreeIx]::Get($o,'NumberOfStances');if($v -ne $null -and [int]$v -eq 2){$zg_zk=$o;break}}
if([object]::ReferenceEquals($zg_zk,$null)){throw 'grenade owner entry'}
$pu_lc=$null;$pu_pc=$null;$pu_ec=$null;$pu_glc=$null
foreach($q in $pu.RootObject.LinkConnections){
 if([int]$q.SourceFieldId -eq 452546764 -and [object]::ReferenceEquals($q.Source.Internal,$pu_tq) -and [object]::ReferenceEquals($q.Target.Internal,$pu.RootObject.Object.Internal)){$pu_lc=$q}
 if([int]$q.SourceFieldId -eq -2085142687 -and $q.Source.Internal -is [FrostySdk.Ebx.FireProjectileEntityData]){$pu_glc=$q}
}
foreach($q in $pu.RootObject.PropertyConnections){
 if([int]$q.SourceFieldId -eq 1849681172 -and [object]::ReferenceEquals($q.Source.Internal,$pu_tq) -and [object]::ReferenceEquals($q.Target.Internal,$pu_tm) -and $q.TargetFieldId -eq 193450864 -and $q.Flags -eq 1){$pu_pc=$q;break}
}
if(!$pu_pc -or $pu_pc.Flags -ne 1){throw 'pu_pc ClientAndServer flag'}
foreach($q in $pu.RootObject.EventConnections){
 if([int]$q.SourceEvent.Id -eq -1308977461 -and [int]$q.TargetEvent.Id -eq 1723395486 -and $q.Source.Internal -is [FrostySdk.Ebx.WeaponComponentData]){$pu_ec=$q}
}
if(!$pu_lc -or !$pu_pc -or !$pu_ec -or !$pu_glc){throw 'putilov connection templates'}
# Copy the native vehicle link, not the turret bone link.
$zlc=[TreeIx]::Dup($pu_lc)
$zlc.Source=[FrostySdk.Ebx.PointerRef]::new([object]$zg_tq);$zlc.Target=[FrostySdk.Ebx.PointerRef]::new([object]$entity)
$vehicle.RootObject.LinkConnections.Add($zlc)
function ZG-PC($src,$sf,$target,$tf){
 $q=[TreeIx]::Dup($pu_pc)
 $q.Source=[FrostySdk.Ebx.PointerRef]::new([object]$src);$q.SourceFieldId=[int]$sf;$q.SourceField='0x{0:x8}' -f [int]$sf
 $q.Target=[FrostySdk.Ebx.PointerRef]::new([object]$target);$q.TargetFieldId=[int]$tf;$q.TargetField='0x{0:x8}' -f [int]$tf
 $vehicle.RootObject.PropertyConnections.Add($q)
}
function ZG-EC($src,$se,$tgt,$te){
 $q=[TreeIx]::Dup($pu_ec)
 $q.Source=[FrostySdk.Ebx.PointerRef]::new([object]$src)
 $q.Target=[FrostySdk.Ebx.PointerRef]::new([object]$tgt)
 foreach($z in @(,@('SourceEvent',$se))+@(,@('TargetEvent',$te))){
  $a=[TreeIx]::Dup([TreeIx]::Get($q,$z[0]))
  [TreeIx]::Set($a,'Id',([int]$z[1]))
  if($a.GetType().GetProperty('Name')){$a.Name='0x{0:x8}' -f [int]$z[1]}
  [TreeIx]::Set($q,$z[0],$a)
  if([int][TreeIx]::Get([TreeIx]::Get($q,$z[0]),'Id') -ne [int]$z[1]){throw 'event spec'}
 }
 if("$($q.TargetType)" -ne 'EventConnectionTargetType_ClientAndServer'){throw 'event replay'}
 $vehicle.RootObject.EventConnections.Add($q)
}
ZG-EC $zp_w -1308977461 $zg_sp 1723395486
ZG-EC $zg_sp -137490305 $zg_tq 1019440090
ZG-EC $zg_sp -137490305 $zg_dh 5862146
# The splitter emits one mechanical eject cue for all eight outlets.
$zg_sfTpl=@($ze|?{[object]::ReferenceEquals($_.Source.Internal,$zp_h) -and $_.SourceEvent.Id -eq -1308977461 -and $_.TargetEvent.Id -eq $ids9['KugelGunFire']})
if($zg_sfTpl.Count -ne 1){throw 'grenade sound template'}
$sq=[TreeIx]::Dup($zg_sfTpl[0]);$sq.Source=[FrostySdk.Ebx.PointerRef]::new([object]$zg_sp);$sa=[TreeIx]::Dup($sq.SourceEvent);$sa.Id=[int](-137490305);$sa.Name='0xf7ce107f';$sq.SourceEvent=$sa;$ta=[TreeIx]::Dup($sq.TargetEvent);$ta.Id=[int]$ids9['KugelMineEject'];$ta.Name='0x{0:x8}' -f [int]$ids9['KugelMineEject'];$sq.TargetEvent=$ta;$ze.Add($sq)
$beforePc=$pc.Count;$beforeLc=$vehicle.RootObject.LinkConnections.Count;$beforeEc=$ze.Count
foreach($port in (Get-IvjMinePorts)){
 $tm=ZG-Node $pu_tm (++$zg_k)
 $fp=ZG-Node $pu_fp (++$zg_k)
 $local=[Activator]::CreateInstance($tm.In1.GetType())
 foreach($axis in 'right','up','forward','trans'){
  foreach($coord in 'x','y','z'){$local.$axis.$coord=[single]$port.$axis.$coord}
 }
 $tm.In1=$local
 ZG-Param $fp $mine.FileGuid $mine.RootInstanceGuid $port.speed
 ZG-PC $zg_tq 1849681172 $tm 0x0b87d370
 ZG-PC $tm 0x0b87df4b $fp 0x249d951a
 ZG-PC $tm 0x0b87df4b $fp 0x31b1e36e
 $q=[TreeIx]::Dup($pu_glc)
 $q.Source=[FrostySdk.Ebx.PointerRef]::new([object]$fp)
 $q.Target=[FrostySdk.Ebx.PointerRef]::new([object]$zg_zk)
 $q.SourceFieldId=[int](-2085142687);$q.TargetFieldId=0
 $q.SourceField='0x83b73f61'
 $q.TargetField='0x00000000'
 $vehicle.RootObject.LinkConnections.Add($q)
 ZG-EC $zg_dh 193453899 $fp 2088671869
}
if($zg_k -ne 19 -or $pc.Count-$beforePc -ne 24 -or $ze.Count-$beforeEc -ne 8 -or $vehicle.RootObject.LinkConnections.Count-$beforeLc -ne 8){throw 'S-mine wiring'}
# the old case-shot holder already hangs outside the stance filters (50-crew-kit); it now follows the S-mine unlock
$sm_g=XaUnlock 'Kugel_CA_Firing';foreach($f in [TreeIx]::Kind([TreeIx]::All($entity),'StanceFilterComponentData')){foreach($c in $f.Components){if([object]::ReferenceEquals($c.Internal,$sm_g)){throw 'mine holder in a stance'}}}
$sm_g.UnlockIdentifier=$zp_u.RootObject.Identifier;$sm_g.UnlockAssetGuid=$zp_u.RootInstanceGuid;if($sm_g.UnlockIdentifier -ne $zp_u.RootObject.Identifier -or $sm_g.Components.Count -ne 1){throw 'mine holder'}
$mm=[Activator]::CreateInstance($sm_g.Transform.GetType());$mm.right.x=[single]1;$mm.up.y=[single]1;$mm.forward.z=[single]1;$sm_g.Transform=$mm
$sm_a=[TreeIx]::All($entity);if([TreeIx]::Moved($zp_b,$sm_a,'PartComponentData') -ne 0 -or $sm_a.Count -ne $zp_b.Count+$zg_k){throw 'mine tree'}
"Kugel key 2: 8 S-mines, 30 s, gun events detached $zp_x"
