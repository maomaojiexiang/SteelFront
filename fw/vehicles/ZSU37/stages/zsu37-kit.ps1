# main gun and smoke unlocks, one weapon stance, crosshair gate
$ze=$vehicle.RootObject.EventConnections;$zp_e=0
foreach($q in $ze){if([object]::ReferenceEquals($q.Source.Internal,$zp_h) -and $q.SourceEvent.Id -eq -1308977461 -and $q.TargetEvent.Id -eq $ids9['ZSU37GunFire']){$zp_e++}};if($zp_e -ne 1){throw "gunfire $zp_e"}
$zp_a=[TreeIx]::All($entity)
$zp_g=XaUnlock 'MG34_Firing';$zp_c=XaUnlock 'M61K_AA_Firing'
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
# the old HE and case-shot guns no longer trade a round with each other; the skill has its own firing data and ammo
$ze=$vehicle.RootObject.EventConnections;$ze_n=0
for($k=$ze.Count-1;$k -ge 0;$k--){$s=$ze[$k].Source.Internal;$t=$ze[$k].Target.Internal;if((([object]::ReferenceEquals($s,$zp_h) -and [object]::ReferenceEquals($t,$zp_w)) -or ([object]::ReferenceEquals($s,$zp_w) -and [object]::ReferenceEquals($t,$zp_h))) -and $ze[$k].TargetEvent.Id -eq 1222033723){$ze.RemoveAt($k);$ze_n++}}
if($ze_n -ne 2){throw "shared ammo $ze_n"}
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
"ZSU-37: gun on the left button, smoke on key 4, AP on key 2"

# v0.7004 key 2: five armour piercing rounds. The idle coaxial machine gun (stock weapon stance 1, key 2) becomes a second firing mode of the same tube
$ap_w=$xb_w['MG34_Firing'];$ap_x=Copy-Ebx 'Gameplay/Vehicles/common/WeaponData/FT-17/FRA_FT-17_20mm_HE_Firing' 'Gameplay/Vehicles/Custom_ZSU37/M61K_AP_Firing';$ap_n=0
$ap_s=@($script:xa_he.Objects|?{$_.GetType().Name -eq 'FiringFunctionData'})[0];if(!$ap_s -or $ap_s.FireLogic.RateOfFire -ne 80){throw 'ap gun model'}
foreach($o in $ap_x.Objects){$k9=$o.GetType().Name
 if($k9 -eq 'FiringFunctionData'){$l=$o.FireLogic;$a=$l.ReloadInfoArray;if("$($l.FireLogicType)" -ne 'fltAutomaticFire' -or $a.Count -ne 1 -or "$($a[0].ReloadType)" -ne 'rtMagazine' -or $o.Ammo.MagazineCapacity -ne 15 -or $o.Ammo.NumberOfMagazines -ne -1 -or $o.OverHeat.HeatPerBullet -ne 0){throw 'ap donor'}
  $l.RateOfFire=80;$q=$a[0];$q.ReloadTime=30;$a[0]=$q;$o.Ammo.MagazineCapacity=5;$o.Shot.InitialSpeed.z=350;if($o.Ammo.AutoReplenishDelay -ne 5){throw 'ap idle reload'};$o.Ammo.AutoReplenishDelay=30;$o.Shot.SpawnVisualAtWeaponBone=$true;$o.Sound=$ap_s.Sound
  foreach($r in 'MaxRecoilAngleX','MinRecoilAngleX','MaxRecoilAngleY','MinRecoilAngleY','MaxRecoilAngleZ','MinRecoilAngleZ','RecoilFollowsDispersion'){$l.Recoil.$r=$ap_s.FireLogic.Recoil.$r}
  foreach($p in @($o.FireEffects1p,$ap_s.FireEffects1p),@($o.FireEffects3p,$ap_s.FireEffects3p)){if($p[1].Count -ne 1){throw 'ap flash'};while($p[0].Count -gt 1){$p[0].RemoveAt(1)};$e=$p[0][0];$e.Effect=$p[1][0].Effect;$e.Offset.x=0;$e.Offset.y=0;$e.Offset.z=[single]0.05;$e.UpdateTransform=$false;$p[0][0]=$e}
  if($l.RateOfFire -ne 80 -or $o.FireLogic.ReloadInfoArray[0].ReloadTime -ne 30 -or $o.Ammo.MagazineCapacity -ne 5 -or $o.Shot.InitialSpeed.z -ne 350 -or $o.Ammo.AutoReplenishDelay -ne 30 -or $o.Sound.External.FileGuid -ne $ap_s.Sound.External.FileGuid -or $o.FireEffects1p.Count -ne 1){throw 'ap fire'};$ap_n++}
 if($k9 -eq 'BulletEntityData'){$b=@($am.GetEbx('Gameplay/Vehicles/common/WeaponData/Aircraft/Airplane_37mmCannon_Firing').Objects|?{$_.GetType().Name -eq 'BulletEntityData'})[0];$o.MaterialPair=$b.MaterialPair;$o.StartDamage=120;$o.EndDamage=120
  $x=$o.Explosion.Internal;$x.BlastDamage=0;$x.ShockwaveDamage=0;if([uint32]$o.MaterialPair.Packed -ne 2047967232 -or $o.StartDamage -ne 120 -or $o.EndDamage -ne 120 -or $o.Explosion.Internal.BlastDamage -ne 0){throw 'ap shell'};$ap_n+=10}}
if($ap_n -ne 11){throw "ap data $ap_n"};$null=Add-NewAsset $ap_x @($bid)
$r=[FrostySdk.IO.EbxImportReference]::new();$r.FileGuid=$ap_x.FileGuid;$r.ClassGuid=$ap_x.RootObject.Data.Internal.GetInstanceGuid().ExportedGuid;$ap_w.WeaponFiring=[FrostySdk.Ebx.PointerRef]::new($r)
$ap_w.Transform=[TreeIx]::Dup($zp_h.Transform);$ap_w.Transform.trans=[TreeIx]::Dup($zp_h.Transform.trans);$ap_w.ImpulseStrength=$zp_h.ImpulseStrength;$ap_w.DamageGiverName=$zp_h.DamageGiverName;$ap_w.WeaponItemHash=$zp_h.WeaponItemHash
if([Math]::Abs($ap_w.Transform.trans.z-$zp_h.Transform.trans.z) -gt .001 -or $ap_w.Transform.trans.x -ne 0 -or $ap_w.ImpulseStrength -ne 900 -or !$ap_w.SoundsEnabledTunguskaHack){throw 'ap muzzle'}
$ap_e=0;foreach($q in $ze){if([object]::ReferenceEquals($q.Source.Internal,$ap_w) -and $q.TargetEvent.Id -eq $ids9['ZSU37MgFire']){$q.TargetEvent.Id=$ids9['ZSU37GunFire'];$ap_e++}};if($ap_e -ne 1){throw "ap kick $ap_e"}
$ap_z=$am.GetEbx($ft+'Unlocks/U_FRA_FT-17_Secondary_LMG');if($zp_g.UnlockAssetGuid -ne $ap_z.RootInstanceGuid -or $zp_g.UnlockIdentifier -ne $ap_z.RootObject.Identifier){throw 'ap unlock donor'}
$zp_g.UnlockAssetGuid=$ap_u.RootInstanceGuid;$zp_g.UnlockIdentifier=$ap_u.RootObject.Identifier;if($zp_g.UnlockIdentifier -ne $ap_u.RootObject.Identifier){throw 'ap unlock'}
$ap_d=@([TreeIx]::Kind($zp_a,'DiceShooterVehicleEntryComponentData'));if($ap_d.Count -ne 1 -or [Ry]::Get($ap_d[0],'NumberOfStances') -ne 2 -or [Ry]::Get($ap_d[0],'DirectStanceSwitches').Count -ne 0){throw 'driver stances'}
"AP on key 2: 120 direct, 5 rounds, 30 s, 80 rpm, 350 m/s, idle reload after 30 s"
# same crosshair as the main gun: the AP gate drives the main gun's style; it takes the input of the stock 37 mm shells this gun does not have
$ax_o=$null;foreach($q in $pc){if([object]::ReferenceEquals($q.Source.Internal,$zx_g)){$ax_o=$q.Target.Internal}}
$ax_a=@();foreach($q in $pc){if($q.SourceFieldId -eq $zx_u -and [object]::ReferenceEquals($q.Source.Internal,$zp_g) -and $q.Target.Internal -is [FrostySdk.Ebx.AndEntityData]){$ax_a+=$q.Target.Internal}};if(!$ax_o -or $ax_a.Count -ne 1){throw 'ap crosshair gate'}
$ax_n=0;for($k=$pc.Count-1;$k -ge 0;$k--){$q=$pc[$k];if([object]::ReferenceEquals($q.Target.Internal,$ax_o) -and $q.Source.Internal.GetType().Name -eq 'MathEntityData'){if($q.TargetFieldId -ne (Hx 0x0b87d370L)){throw 'main style input'};$pc.RemoveAt($k);$ax_n++}}
foreach($q in $pc){if([object]::ReferenceEquals($q.Source.Internal,$ax_a[0])){if($q.TargetFieldId -ne (Hx 0x0b87d370L)){throw 'ap style input'};$q.Target=[FrostySdk.Ebx.PointerRef]::new([object]$ax_o);$ax_n+=10}}
if($ax_n -ne 11){throw "ap crosshair style $ax_n"};"AP uses the main gun crosshair"
