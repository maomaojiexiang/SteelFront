# Tiger E: everything that names this vehicle. A new vehicle copies this folder and changes these values and its stages.
$StdCfg=@{
 Dir          = 'TigerE'                                            # art, sounds, outputs, logs (under the work folder)
 # merge build: full paths of other .fbmod files to combine with (load order). Empty = the vehicle alone.
 BaseMods     = @()
 BaseOverlapOk= $false                                                # true only after looking at v<tag>-basemods.txt
 BaseProject  = 'RegistrationTest.fbproject'                        # starting project inside Dir
 Donor        = 'Gameplay/Vehicles/FRA_Renault-FT17/FRA_Renault-FT17'  # stock vehicle the copy starts from
 DonorBundle  = 892                                                 # its bundle index ...
 DonorBundleLike = '*lighttank_fra-ft17'                            # ... and name, checked on every build
 Bundle       = 'Gameplay/BlueprintBundles/Vehicle_Custom_Tiger_E'  # own blueprint bundle
 Asset        = 'Gameplay/Vehicles/Custom_Tiger_E/Tiger_E_Test'     # own vehicle asset
 PackPrefix   = 'TigerTest_'                                        # ModData folder name prefix
 Stages       = @('10-mesh.ps1','20-art.ps1','25-unlocks.ps1','30-audio.ps1','40-motion.ps1','50-crew-kit.ps1','55-hull-damage.ps1',
                  '60-seat2-hull-mg.ps1','61-seat3-observer.ps1','70-true-size.ps1','80-registration.ps1','85-interface.ps1','86-own-assets.ps1','87-stats.ps1','88-own-refs.ps1','90-boarding.ps1','95-strings.ps1')

 # mod details written into the .fbmod (author is kept from the base project)
 ModTitle     = 'Tiger E'
 ModCategory  = 'Vehicles'
 ModDescription = 'Standalone Tiger E heavy tank for BF1 (offline). Adds its own vehicle, unlocks, UI rows and texts; stock vehicles are not changed.'
 # audit: stock assets may only receive additions; any other change must be listed here with a reason
 # stock assets of the donor the vehicle may still reference: pattern on "asset name|type" -> reason
 DonorPattern = '(?i)renault|ft-?17|/FT_|U_FRA_FT'
 BorrowAllow  = @{
  '(?i)Skeleton\|' = 'track and chain skeletons: the animation data binds to the stock skeleton assets'
  '(?i)MeshEmitter_FT17Wreck' = 'wreck debris mesh emitter: kept out of the tiger bundle since the early versions, so the copied wreck fire does not spawn it; not copied until tested'
  '(?i)/Unlocks/U_FRA_FT' = 'Renault unlocks stay borrowed for good: own copies broke the turret gate (v0.82) and the HUD icons (v0.83); the Renault FT-17 is the fixed donor'
 }
 AuditAllow   = @{
  'UI/HUD/VehicleHUD/VehicleHudRoot|BFMultiCompareStringEntityData|CompareCount' = 'compare count 21 -> 22 counts the added tiger hud name (v0.76)'
 }
}
