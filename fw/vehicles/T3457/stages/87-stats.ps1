# v0.78 service stars: the stat categories find a vehicle by the instance guid of its entity. The Tiger kept the Renault's
# guid from the copy, so its kills went to the light tank. Own fixed guid, listed in taLaMark.
$zst_g=[guid]'9f57c2d4-1b8e-4a63-8c07-5d2e91b0f4c8'
$zst_i=$entity.GetInstanceGuid()
if("$($zst_i.ExportedGuid)" -ne 'a8ba3171-f4a2-c1dc-8ed2-79a6e90a850b'){throw "entity guid $($zst_i.ExportedGuid)"}
$entity.SetInstanceGuid([FrostySdk.Ebx.AssetClassGuid]::new($zst_g,$zst_i.InternalId))
if("$($entity.GetInstanceGuid().ExportedGuid)" -ne "$zst_g"){throw 'entity guid write'}
# everything that points at the entity from outside (the bundle's network registry) must follow the new guid,
# otherwise the game finds nothing there on deploy and crashes (v0.80 crash; the guid change came in v0.78)
$zst_f=$am.GetEbxEntry($StdCfg.Asset).Guid;$zst_o=[guid]'a8ba3171-f4a2-c1dc-8ed2-79a6e90a850b'
$zst_sv=@{};foreach($k in [OwnRt]::Map.Keys){$zst_sv[$k]=[OwnRt]::Map[$k]};[OwnRt]::Map.Clear();[OwnRt]::Map[$zst_f]=[guid[]]@($zst_f,$zst_o,$zst_g)
$zst_n2=0;foreach($zst_e in @($am.EnumerateEbx('',$true)|?{($_.IsAdded -or $_.HasModifiedData) -and $_.Name -ne $StdCfg.Asset})){$zst_x=$am.GetEbx($zst_e.Name);$zst_c=Set-OwnRefs $zst_x
 if($zst_c){$am.ModifyEbx($zst_e.Name,$zst_x)};$zst_n2+=$zst_c}
[OwnRt]::Map.Clear();foreach($k in $zst_sv.Keys){[OwnRt]::Map[$k]=$zst_sv[$k]}
if(!$zst_n2){throw 'no outside refs to the vehicle found'}
"stats: outside refs into the vehicle file visited $zst_n2 (entity guid followed)"
$zst_n='Persistence/StatCategories/VehicleCategories'
$zst_a=$am.GetEbx($zst_n)
$zst_l=@{};foreach($o in $zst_a.Objects){try{if($o.GetType().Name -eq 'StatsCategoryVehicleData'){$zst_l["$($o.Code)"]=$o}}catch{}}
if($zst_l['taHtA7V'].ObjectInstanceGuids.Count -ne 2){throw 'tiger not in the heavy tank leaf'};$zst_h=$zst_l['taLaMark'];$zst_r=$zst_l['taLtFT17']
if(!$zst_h -or !$zst_r -or $zst_h.ObjectInstanceGuids.Count -ne 1 -or "$($zst_r.ObjectInstanceGuids[0])" -ne 'a8ba3171-f4a2-c1dc-8ed2-79a6e90a850b'){throw 'stat leaves'}
foreach($o in $zst_l.Values){if($o.ObjectInstanceGuids.Contains($zst_g)){throw 'guid taken'}}
$zst_h.ObjectInstanceGuids.Add($zst_g)
$am.ModifyEbx($zst_n,$zst_a)
"stats: T-34-57 entity $zst_g in taLaMark landship ($($zst_h.ObjectInstanceGuids.Count) vehicles); taLtFT17 keeps the renault only ($($zst_r.ObjectInstanceGuids.Count))"
if($zst_r.ObjectInstanceGuids.Count -ne 1){throw 'renault leaf'}
