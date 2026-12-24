# T-34-85 (v0.34xx): crew of two, no observer seat (61 left out): built from the tiger stages with T-34 geometry, on top of the tiger mod (merge build)
$StdCfg=@{
 Dir          = 'T3485'
 BaseMods     = @("$StdRoot\TigerE\v85.fbmod")                       # tiger v0.85 (v0.81 + louder MG), loaded first
 # looked at for v0.1: the three shared UI atlases (T-34 file = tiger file + T-34 icons in free spots) and the string tables
 # (merged by the localization plugin) are the only assets both mods change
 BaseOverlapOk= $true
 BaseProject  = 'Empty.fbproject'                                   # empty: stage 00-clone makes the copy of the donor
 Donor        = 'Gameplay/Vehicles/FRA_Renault-FT17/FRA_Renault-FT17'
 DonorBundle  = 892
 DonorBundleLike = '*lighttank_fra-ft17'
 Bundle       = 'Gameplay/BlueprintBundles/Vehicle_Custom_T3485'
 Asset        = 'Gameplay/Vehicles/Custom_T3485/T3485_Test'
 PackPrefix   = 'TigerTest_'
 Stages       = @('00-clone.ps1','10-mesh.ps1','20-art.ps1','25-unlocks.ps1','30-audio.ps1','40-motion.ps1','50-crew-kit.ps1','55-hull-damage.ps1',
                  '60-seat2-hull-mg.ps1','70-true-size.ps1','80-registration.ps1','85-interface.ps1','86-own-assets.ps1','87-stats.ps1','88-own-refs.ps1','90-boarding.ps1','95-strings.ps1','99-unique.ps1')
 ModTitle     = 'T-34-85'
 ModCategory  = 'Vehicles'
 ModDescription = 'Standalone T-34-85 medium tank for BF1 (offline), built on the Tiger E mod. Adds its own vehicle, unlocks, UI rows and texts; stock vehicles are not changed.'
 DonorPattern = '(?i)renault|ft-?17|/FT_|U_FRA_FT'
 BorrowAllow  = @{
  '(?i)Skeleton\|' = 'track and chain skeletons: the animation data binds to the stock skeleton assets'
  '(?i)MeshEmitter_FT17Wreck' = 'wreck debris mesh emitter: kept out of the vehicle bundle as on the tiger'
  '(?i)/Unlocks/U_FRA_FT' = 'Renault unlocks stay borrowed for good, as on the tiger (the Renault FT-17 is the fixed donor)'
 }
 AuditAllow   = @{
  'UI/HUD/VehicleHUD/VehicleHudRoot|BFMultiCompareStringEntityData|CompareCount' = 'compare count 21 -> 23: tiger name (base mod) and the T-34 name'
 }
}
