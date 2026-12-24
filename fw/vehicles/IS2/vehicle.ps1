# IS2 (IS-2 Model 1944 heavy tank) build configuration
$StdCfg = @{
  Dir             = 'IS2'
  BaseMods        = @("$StdRoot\ref\TigerE_v87.fbmod")
  BaseOverlapOk   = $true
  BaseProject     = 'Empty.fbproject'
  Donor           = 'Gameplay/Vehicles/FRA_Renault-FT17/FRA_Renault-FT17'
  DonorBundle     = 883
  DonorBundleLike = '*lighttank_fra-ft17'
  Bundle          = 'Gameplay/BlueprintBundles/Vehicle_Custom_IS2'
  Asset           = 'Gameplay/Vehicles/Custom_IS2/Custom_IS2'
  PackPrefix      = 'TigerTest_'
  ModTitle        = 'IS-2 1944'
  ModCategory     = 'Vehicles'
  ModDescription  = 'Soviet IS-2 Model 1944 heavy tank (122mm D-25T cannon, coaxial DT, 5 skins, bedspring screens, on Tiger v0.87).'
  Stages          = @(
    '00-clone.ps1', '10-mesh.ps1', '20-art.ps1', '25-unlocks.ps1', '30-audio.ps1',
    '40-motion.ps1', '50-crew-kit.ps1', '55-hull-damage.ps1', '56-screens.ps1',
    '70-true-size.ps1', '80-registration.ps1', '85-interface.ps1', '86-own-assets.ps1',
    '87-stats.ps1', '88-own-refs.ps1', '90-boarding.ps1', '95-strings.ps1', '99-unique.ps1'
  )
  DonorPattern    = '(?i)renault|ft-?17|/FT_|FRA_FT_'
  BorrowAllow     = @{
    '(?i)Skeleton\|'           = 'bone layout of the cloned tracks; the mesh itself is replaced'
    '(?i)/Unlocks/U_FRA_FT'     = 'unlocks (Equipment Smoke / TrackRepair)'
    '(?i)MeshEmitter_FT17Wreck' = 'wreck particle emitter'
  }
  AuditAllow      = @{
    'UI/HUD/VehicleHUD/VehicleHudRoot|BFMultiCompareStringEntityData|CompareCount' = 'added Compare22 slot for vehicle seat diagram'
  }
}

