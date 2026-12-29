# PlaneTest: technical test, an untouched copy of the stock Halberstadt as a separate new plane (stock model, sound, weapons)
$StdCfg = @{
  Dir             = 'PlaneTest'
  BaseProject     = 'Empty.fbproject'
  Donor           = 'Gameplay/Vehicles/GER_Halberstadt_CLII/GER_Halberstadt_CLII'
  DonorBundle     = 876
  DonorBundleLike = '*vehicle_air_fighter_ger_halberstadt_clii'
  Bundle          = 'Gameplay/BlueprintBundles/Vehicle_Custom_PlaneTest'
  Asset           = 'Gameplay/Vehicles/Custom_PlaneTest/Ju87G2'
  PackPrefix      = 'TigerTest_'
  ModTitle        = 'Plane test'
  ModCategory     = 'Vehicles'
  ModDescription  = 'Technical test: Ju 87 G model on a separate copy of the stock Halberstadt CL.II.'
  Stages          = @('00-clone.ps1','10-mesh.ps1','15-physics.ps1','20-layout.ps1','22-wreck.ps1','25-gunner.ps1','30-engine.ps1','35-fly.ps1','70-identity.ps1','80-registration.ps1','85-hud.ps1','95-strings.ps1')
}
