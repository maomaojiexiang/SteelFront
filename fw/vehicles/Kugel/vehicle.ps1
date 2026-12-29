# Kugel build configuration
$StdCfg = @{
  Dir             = 'Kugel'
  BaseMods        = @("$StdRoot\ref\TigerE_v87.fbmod")
  BaseOverlapOk   = $true
  BaseProject     = 'Empty.fbproject'
  Donor           = 'Gameplay/Vehicles/FRA_Renault-FT17/FRA_Renault-FT17'
  DonorBundle     = 883
  DonorBundleLike = '*lighttank_fra-ft17'
  Bundle          = 'Gameplay/BlueprintBundles/Vehicle_Custom_Kugel'
  Asset           = 'Gameplay/Vehicles/Custom_Kugel/Custom_Kugel'
  PackPrefix      = 'TigerTest_'
  Stages          = @(
    '00-clone.ps1', '10-mesh.ps1', '20-art.ps1', '25-unlocks.ps1', '30-audio.ps1',
    '40-motion.ps1', '50-crew-kit.ps1', '55-hull-damage.ps1', '60-seat2-hull-mg.ps1',
    '70-true-size.ps1', '80-registration.ps1', '85-interface.ps1', '85y-hud-slot2.ps1', '85z-hud-init.ps1', '86-own-assets.ps1',
    '87-stats.ps1', '88-own-refs.ps1', '90-boarding.ps1', '95-strings.ps1', '99-unique.ps1'
  )
  DonorPattern    = '(?i)renault|ft-?17|/FT_|FRA_FT_'
  BorrowAllow     = @{
    '(?i)Skeleton\|'           = 'bone layout of the cloned tracks; the mesh itself is replaced'
    '(?i)/Unlocks/U_FRA_FT'     = 'unlocks (Equipment Smoke)'
    '(?i)MeshEmitter_FT17Wreck' = 'wreck particle emitter'
  }
  AuditAllow      = @{
    'UI/HUD/VehicleHUD/VehicleHudRoot|BFMultiCompareStringEntityData|CompareCount' = 'added Compare22 slot for vehicle seat diagram'
  }
}
