# The tested project already includes the stock edits from Tiger v86.
$StdCfg=@{
 Dir='T3485'
 DriverLeakProbe=$true
 DriverStatusChannel=$false
 BaseMods=@("$StdRoot\ref\v86.fbmod")
 BaseProject='v3422.fbproject'
 BaseAlreadyMerged=$true
 BaseOverlapOk=$true
 Donor='Gameplay/Vehicles/FRA_Renault-FT17/FRA_Renault-FT17'
 DonorBundle=883
 DonorBundleLike='*lighttank_fra-ft17'
 Bundle='Gameplay/BlueprintBundles/Vehicle_Custom_T3485'
 Asset='Gameplay/Vehicles/Custom_T3485/T3485_Test'
 ModTitle='T-34-85'
 ModCategory='Vehicles'
 ModDescription='T-34-85 with a shared six-round rack for the 85 mm gun.'
 Stages=@('00-baseline.ps1','50-shells.ps1','60-heavy-mg.ps1','70-artillery.ps1','75-red-flare.ps1','80-register-kit.ps1','85-flare-counter.ps1')
 PackPrefix='TigerTest_'
}
if($StdTag -in '3445','3446','3447','3448','3449','3450','3451','3452'){
 $StdCfg.RadioLeak=($StdTag -eq '3452')
 $StdCfg.MortarIsolation=$true
 $StdCfg.LowArcOnly=($StdTag -in '3447','3448','3449','3450','3451','3452')
 $StdCfg.ArcInPrefab=($StdTag -in '3448','3449','3450','3451','3452')
 $StdCfg.GroupArcHits=($StdTag -in '3449','3450','3451','3452')
 $StdCfg.InternalArcNodes=($StdTag -in '3450','3451','3452')
 $StdCfg.StaticArcOnly=($StdTag -in '3451','3452')
 $StdCfg.DriverLeakProbe=$false
 $StdCfg.BundleCheck=if($StdCfg.RadioLeak){'check.json'}else{'check-3445.json'}
}






