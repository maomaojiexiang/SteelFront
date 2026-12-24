# T-34-85 start: the base project is empty, the tiger comes in as base mod. Own copy of the Renault, own blueprint bundle,
# one more row in the spawn list (row 23, the tiger keeps row 22).
# stock assets the base mod already edits come back as the edited object from GetEbx: a copy must start from the stock version
function Copy-Ebx($from,$to){
 $e=$am.GetEbxEntry($from);if(!$e){throw "no asset $from"}
 $copy=if($e.HasModifiedData){$am.GetEbx($from,$true)}else{$am.GetEbx($from)}
 $copy.SetFileGuid([guid]::NewGuid())
 $copy.RootObject.SetInstanceGuid([FrostySdk.Ebx.AssetClassGuid]::new([guid]::NewGuid(),0))
 $copy.RootObject.Name=$to
 return $copy
}
$tdir="$StdRoot\TigerE"   # tiger inputs the T-34 still uses: sounds, gunner sight
$zb_k='win32/'+$bn.ToLowerInvariant()
if($am.GetBundleId($zb_k) -ge 0){throw 'own bundle exists already'}
$null=$am.AddBundle($zb_k,[FrostySdk.Managers.BundleType]::BlueprintBundle,$src.SuperBundleId)
$bid=$am.GetBundleId($zb_k);if($bid -lt 0){throw 'bundle add'}
$zb_v=Copy-Ebx $name $newName;Add-NewAsset $zb_v @($bid)
$zb_d='Gameplay/BlueprintBundles/Vehicle_LightTank_FRA-FT17'
$zb_b=Copy-Ebx $zb_d $bn;$zb_b.RootObject.Blueprint=New-Ref $zb_v;Add-NewAsset $zb_b @($bid)
$zb_n='Gameplay/BlueprintBundles/Vehicles_Spawnable_All';$zb_a=$am.GetEbx($zb_n);$zb_l=$zb_a.RootObject.Bundles
if($zb_l.Count -ne 23 -or "$($zb_l[22].Name)" -ne 'Gameplay/BlueprintBundles/Vehicle_Custom_Tiger_E'){throw "spawn list $($zb_l.Count): the tiger base mod must come first"}
$zb_r=@($am.GetEbx($zb_n,$true).RootObject.Bundles|?{"$($_.Name)" -eq $zb_d});if($zb_r.Count -ne 1){throw 'donor row'}
$zb_r[0].Name=$bn;$zb_l.Add($zb_r[0]);$am.ModifyEbx($zb_n,$zb_a)
if("$($am.GetEbx($zb_n).RootObject.Bundles[23].Name)" -ne $bn -or "$($am.GetEbx($zb_n).RootObject.Bundles[22].Name)" -ne 'Gameplay/BlueprintBundles/Vehicle_Custom_Tiger_E'){throw 'spawn row'}
"clone: bundle $bid $zb_k, vehicle $($zb_v.FileGuid), spawn rows $($zb_l.Count)"
