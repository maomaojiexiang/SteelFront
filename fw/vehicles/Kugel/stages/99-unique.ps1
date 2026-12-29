# the T-34-57 mod is loaded after the tiger mod: no asset it adds may carry a name the tiger mod already adds
& {
$bm=@{};foreach($p in @($StdCfg.BaseMods)){$st=[IO.File]::OpenRead($p)
 try{$rd=[Frosty.Core.IO.FrostyModReader]::new($st);$null=$rd.ReadModDetails();foreach($x in $rd.ReadResources()){if($x.IsAdded -and "$($x.Type)" -in 'Ebx','Res'){$bm["$($x.Type)|$($x.Name)".ToLowerInvariant()]=1}}}finally{$st.Close()}}
$hit=@();$ne=0;$nr=0
foreach($e in @($am.EnumerateEbx('',$true))){if($e.IsAdded){$ne++;if($bm["ebx|$($e.Name)".ToLowerInvariant()]){$hit+=$e.Name}}}
foreach($e in @($am.EnumerateRes())){if($e.IsAdded){$nr++;if($bm["res|$($e.Name)".ToLowerInvariant()]){$hit+=$e.Name}}}
"unique names: base mod added $($bm.Count), T-34 added ebx $ne res $nr, same names $($hit.Count)";if($hit.Count){$hit|select -First 20;throw 'names shared with the tiger mod'}
if($bm.Count -lt 100){throw 'base mod list looks empty'}
$engChk=$am.GetEbx('Sound/Core/Vehicles/Land/Custom_Kugel/Kugel_Engine')
$engObjs=@($engChk.Objects)
if($engObjs.Count -ne 417){throw "Kugel_Engine objs=$($engObjs.Count) expected 417"}
foreach($eo in $engObjs){
 $tn=$eo.GetType().Name
 if($tn -eq 'SoundGraphData'){for($ni=0;$ni -lt $eo.Nodes.Count;$ni++){if($eo.Nodes[$ni].Type -eq 'Null'){throw "Kugel_Engine SoundGraphData.Nodes[$ni] is Null"}}}
 elseif($tn -eq 'ReceiveNodeData'){for($ni=0;$ni -lt $eo.Entries.Count;$ni++){if($eo.Entries[$ni].Type -eq 'Null'){throw "Kugel_Engine ReceiveNodeData.Entries[$ni] is Null"}}}
}
$vehChk=$am.GetEbx($StdCfg.Asset)
$smokeCue=Get-Id32 'KugelSmokeFire';$smokeEvents=@($vehChk.RootObject.EventConnections|?{$_.TargetEvent.Id -eq $smokeCue});if($smokeEvents.Count -ne 1 -or $smokeEvents[0].Source.Internal -isnot [FrostySdk.Ebx.WeaponComponentData]){throw 'smoke audio routing'}
$aaChk=$am.GetEbx('Gameplay/Vehicles/Custom_Kugel/MK103_AA_Firing');$aaF=@($aaChk.Objects|?{$_ -is [FrostySdk.Ebx.FiringFunctionData]})[0];$aaB=@($aaChk.Objects|?{$_ -is [FrostySdk.Ebx.BulletEntityData]})[0];$aaD=$aaB.Explosion.Internal
$aaW=@($vehChk.Objects|?{$_ -is [FrostySdk.Ebx.WeaponComponentData] -and $_.WeaponFiring.External.FileGuid -eq $aaChk.FileGuid});if($aaW.Count -ne 1 -or $aaW[0].Components.Count -ne 2 -or !$aaW[0].SequentialFiring){throw 'aa weapon readback'}
"verify Kugelblitz: $($aaF.FireLogic.RateOfFire) rpm, speed $($aaF.Shot.InitialSpeed.z), life $($aaB.TimeToLive), direct $($aaB.StartDamage), burst $($aaD.BlastDamage) at $($aaD.InnerBlastRadius)/$($aaD.BlastRadius) m, heat $($aaF.OverHeat.HeatPerBullet), barrels at $($aaW[0].Components[0].Internal.Transform.trans.x) and $($aaW[0].Components[1].Internal.Transform.trans.x)"
if($aaF.FireLogic.RateOfFire -ne 450 -or $aaF.Shot.InitialSpeed.z -ne 300 -or $aaB.StartDamage -ne 40 -or $aaD.BlastDamage -ne 65 -or $aaD.InnerBlastRadius -ne 3 -or $aaD.BlastRadius -ne 6){throw 'aa readback'}
$partById=@{};foreach($vo in $vehChk.Objects){if($vo -is [FrostySdk.Ebx.PartComponentData] -and $vo.HealthStates.Count -gt 0 -and $vo.HealthStates[0].Internal){$partById[[int]$vo.HealthStates[0].Internal.PartIndex]=$vo}}
foreach($px in 13,15,25,29,37){
 $pt=$partById[$px];if(!$pt){throw "missing Part $px in $($StdCfg.Asset)"}
 if($pt.PartLinks.Count -ne 0 -or $pt.IsFragile -or !$pt.IsSupported){throw "Part $px unsafe: PL=$($pt.PartLinks.Count) Frag=$($pt.IsFragile) Supp=$($pt.IsSupported)"}
}
"verify Kugel: Engine objs=$($engObjs.Count) Parts 13/15/25/29/37 clean"
}
