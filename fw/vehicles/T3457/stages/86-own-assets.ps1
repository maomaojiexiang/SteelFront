# v0.80 independence: stock Renault assets the Tiger still borrowed get their own copies in the Tiger bundle, and every
# Tiger asset is pointed at the copies. A mod that later changes the Renault no longer reaches the Tiger.
# Kept on purpose (listed in vehicle.ps1 BorrowAllow): the four track/chain skeletons (the animation data binds to them)
# and the Renault unlocks (own unlocks need new ids everywhere, next version).
$ownChunks=@()
$zo_t='Gameplay/Vehicles/Custom_T3457/'
# effects
foreach($zo_p in @('FX/Vehicles/Exhaust/FX_Renault_FT17_Exhaust_Explosion','FX/Vehicles/Custom_T3457/FX_T3457_Exhaust_Explosion'),
                 @('FX/Vehicles/Exhaust/FX_Renault_FT17_Exhaust_Parameter','FX/Vehicles/Custom_T3457/FX_T3457_Exhaust_Parameter'),
                 @('FX/Vehicles/Exhaust/FX_Renault_FT17_Exhaust_SmokeBang','FX/Vehicles/Custom_T3457/FX_T3457_Exhaust_SmokeBang'),
                 @('FX/Vehicles/PartDestruction/MarkV/FX_PartDest_FT17_Body_Fire','FX/Vehicles/Custom_T3457/FX_PartDest_T3457_Body_Fire'),
                 @('FX/Vehicles/Wreck/FX_Wreck_FT17_FireSmoke','FX/Vehicles/Custom_T3457/FX_Wreck_T3457_FireSmoke'),
# firing data of the idle Renault guns that stay in the tree as stance holders
                 @('Gameplay/Vehicles/common/WeaponData/FT-17/FRA_FT-17_20mm_CA_Firing',($zo_t+'WeaponData/Idle_20mm_CA_Firing')),
                 @('Gameplay/Vehicles/common/WeaponData/FT-17/FRA_FT-17_20mm_HE_Firing',($zo_t+'WeaponData/Idle_20mm_HE_Firing')),
                 @('Gameplay/Vehicles/common/WeaponData/FT-17/FRA_FT-17_75mm_HE_Firing',($zo_t+'WeaponData/Idle_75mm_HE_Firing')),
                 @('Gameplay/Vehicles/common/WeaponData/HMG_Firing_FT-17',($zo_t+'WeaponData/Idle_HMG_Firing')),
# collision sounds
                 @('Sound/Core/Vehicles/Shared/Collision/VehicleCollisionPrefab_FT-17','Sound/Core/Vehicles/Land/Custom_T3457/T3457_CollisionPrefab'),
                 @('Xpack2/Sound/Core/Vehicles/Land/RU_PutilovGarford/RU_PutilovGarford_Hatch_OpenClose_Eject',($td+'GrenadeEject'))){
 $null=Copy-OwnEbx $zo_p[0] $zo_p[1]}
foreach($zo_pw in @('Sound/Core/Weapons/Shared/Shells/Weapons_Shared_Shells_40mm_Exterior_Wave',($td+'Grenade_Shell40_Wave')),
                   @('Sound/Core/Vehicles/Shared/Destruction/Vehicles_Shared_Destruction_Tank_Impact_01',($td+'Grenade_Impact_Wave')),
                   @('Sound/Levels/Shared/Props/Interactive/Hatch/Shared_Props_Interactive_Door_TrainRoofHatch_Opened_Wave',($td+'Grenade_Hatch_Wave'))){$null=Copy-OwnWave $zo_pw[0] $zo_pw[1]}
foreach($zo_w in 'Chassi_Impact_Wave','Grind_Wave','Load_Wave'){$null=Copy-OwnWave ($sd+$zo_w) ($td+'Own_'+$zo_w)}
$null=Copy-OwnTexture 'Gameplay/Vehicles/FRA_Renault-FT17/Textures/FRA_Renault-FT17_Masks' ($zo_t+'Textures/T3457_Masks')
$null=Copy-OwnTexture 'Gameplay/Vehicles/FRA_Renault-FT17/Textures/T_FRA_Renault-FT17_Track_NMA' ($zo_t+'Textures/T3457_Track_NMA')
# everything those copies still take from the Renault (emitters, collision sub prefab, ...) is copied as well
$zo_c=Copy-OwnClosure $StdCfg.DonorPattern '(?i)Skeleton\||/Unlocks/U_FRA_FT|MeshEmitter_FT17Wreck' 'Gameplay/Vehicles/Custom_T3457/Own';"own closure copies $zo_c"
# already have a Tiger version: the track colour texture and the surface shader preset
Add-OwnMap 'Gameplay/Vehicles/FRA_Renault-FT17/Textures/T_FRA_Renault-FT17_Track_CS' $tcs
Add-OwnMap 'Gameplay/Vehicles/FRA_Renault-FT17/Shaders/SSP_FRA_Renault-FT17_main' $sh
# point every Tiger asset at the copies (the vehicle itself is saved by the boarding stage)
$zo_n=Set-OwnRefs $vehicle;$zo_a=0;$zo_all=$zo_n
foreach($e in @($am.EnumerateEbx('',$true)|?{$_.IsAdded -and $_.Name -ne $newName})){$x=$am.GetEbx($e.Name);$k=Set-OwnRefs $x;if($k){$am.ModifyEbx($e.Name,$x);$zo_a++;$zo_all+=$k}}
"own assets: $([OwnRt]::Map.Count) copies, vehicle refs $zo_n, other assets $zo_a, refs $zo_all"
if($zo_n -lt 10 -or $zo_all -lt 18){throw "own refs $zo_n $zo_all"}
# the Renault driver port row of the copied variation table has no Tiger mesh behind it
$zo_vn=$bn+'/MeshVariationDb_Win32';$zo_v=$am.GetEbx($zo_vn);$zo_g=$am.GetEbxEntry('gameplay/vehicles/fra_renault-ft17/ports/fra_renault-ft17_driverport_01_Mesh').Guid;$zo_r=0
for($i=$zo_v.RootObject.Entries.Count-1;$i -ge 0;$i--){if($zo_v.RootObject.Entries[$i].Mesh.External.FileGuid -eq $zo_g){$zo_v.RootObject.Entries.RemoveAt($i);$zo_r++}}
if($zo_r -lt 1){throw 'driver port row'};$am.ModifyEbx($zo_vn,$zo_v);"driver port rows removed $zo_r"
foreach($q in $ownChunks){$c=$am.GetChunkEntry($q[0]);$c.H32=[BitConverter]::ToInt32([BitConverter]::GetBytes([uint32]$q[1]),0);$c.ModifiedEntry.H32=$c.H32}
"own chunks $($ownChunks.Count)"
