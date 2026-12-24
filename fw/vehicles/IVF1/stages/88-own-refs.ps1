# v0.79 independence from the donor: the vehicle names its own package list (the Renault's list stayed in the HUD data from the copy)
$zor=$entity.HudData.Customization
if("$($zor.Type)" -ne 'External' -or $am.GetEbxEntry($zor.External.FileGuid).Name -ne 'Gameplay/Vehicles/FRA_Renault-FT17/Unlocks/FT_Packages'){throw 'customization ref'}
$entity.HudData.Customization=New-Ref $pk
if($am.GetEbxEntry($entity.HudData.Customization.External.FileGuid).Name -ne $pn){throw 'customization write'}
"own refs: customization -> $pn"
