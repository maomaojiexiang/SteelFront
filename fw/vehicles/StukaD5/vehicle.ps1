# StukaD5: technical test, an untouched copy of the stock Halberstadt as a separate new plane (stock model, sound, weapons)
$StdCfg = @{
  Dir             = 'StukaD5'
  BaseProject     = 'Empty.fbproject'
  Donor           = 'Gameplay/Vehicles/GER_Halberstadt_CLII/GER_Halberstadt_CLII'
  DonorBundle     = 876
  DonorBundleLike = '*vehicle_air_fighter_ger_halberstadt_clii'
  Bundle          = 'Gameplay/BlueprintBundles/Vehicle_Custom_StukaD5'
  Asset           = 'Gameplay/Vehicles/Custom_StukaD5/Ju87D5'
  PackPrefix      = 'TigerTest_'
  ModTitle        = 'Ju 87 D-5 test'
  ModCategory     = 'Vehicles'
  ModDescription  = 'Technical test: Ju 87 D-5 on a separate copy of the stock Halberstadt CL.II.'
  Stages          = @('00-clone.ps1','10-mesh.ps1','15-physics.ps1','20-layout.ps1','22-wreck.ps1','23-blast.ps1','24-bomb.ps1','25-gunner.ps1','30-engine.ps1','35-fly.ps1','70-identity.ps1','80-registration.ps1','85-hud.ps1','95-strings.ps1')
}
