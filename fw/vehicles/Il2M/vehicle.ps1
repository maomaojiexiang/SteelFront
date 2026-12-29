# Il2M: technical test, an untouched copy of the stock Halberstadt as a separate new plane (stock model, sound, weapons)
$StdCfg = @{
  Dir             = 'Il2M'
  BaseProject     = 'Empty.fbproject'
  Donor           = 'Gameplay/Vehicles/GER_Halberstadt_CLII/GER_Halberstadt_CLII'
  DonorBundle     = 876
  DonorBundleLike = '*vehicle_air_fighter_ger_halberstadt_clii'
  Bundle          = 'Gameplay/BlueprintBundles/Vehicle_Custom_Il2M'
  Asset           = 'Gameplay/Vehicles/Custom_Il2M/Il2M'
  PackPrefix      = 'TigerTest_'
  ModTitle        = 'Il-2 (1943) test'
  ModCategory     = 'Vehicles'
  ModDescription  = 'Technical test: Il-2 on a separate copy of the stock Halberstadt CL.II.'
  Stages          = @('00-clone.ps1','10-mesh.ps1','15-physics.ps1','20-layout.ps1','22-wreck.ps1','24-rocket.ps1','25-gunner.ps1','30-engine.ps1','35-fly.ps1','70-identity.ps1','80-registration.ps1','85-hud.ps1','95-strings.ps1')
}
