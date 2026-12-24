# true size (model converted at 0.86)
# v0.65 true size. The model was converted at 0.86 of the real vehicle; every length on the car grows by the same factor around the ground origin
# the helper type used to come with stage 61 (left out on the T-34)
if(!('TypZ' -as [type])){Add-Type 'public static class TypZ{public static object Prop(object o,string n){return o.GetType().GetProperty(n);}}'}
& {
$tp=@([TreeIx]::Kind([TreeIx]::All($entity),'CameraComponentData')|?{$_.IsFirstPerson})[0].Transform.GetType();$job=New-Object Collections.ArrayList;$cnt=@{}
foreach($o in $vehicle.Objects){$kn=[KnZ]::Of($o)
 foreach($pn in 'Transform','BlueprintTransform'){
  $p=[TypZ]::Prop($o,$pn);if(!$p){continue};$m=[Ry]::Get($o,$pn);if(!$m -or !$m.trans){continue}
  $x,$y,$z=$m.trans.x,$m.trans.y,$m.trans.z;if($x -eq 0 -and $y -eq 0 -and $z -eq 0){continue}
  $kx=$kz
  $null=$job.Add(@($o,$pn,$x,$y,$z,$m,$kx));$cnt.moved++}}
foreach($j in $job){$m=[TreeIx]::Dup($j[5]);$v=[TreeIx]::Dup($j[5].trans);$v.x=[single]($j[2]*$j[6]);$v.y=[single]($j[3]*$kz);$v.z=[single]($j[4]*$kz);$m.trans=$v;[Ry]::Set($j[0],$j[1],$m)}
foreach($j in $job){$r=[Ry]::Get($j[0],$j[1]);if([Math]::Abs($r.trans.x-$j[2]*$j[6]) -gt 1e-4 -or [Math]::Abs($r.trans.y-$j[3]*$kz) -gt 1e-4 -or [Math]::Abs($r.trans.z-$j[4]*$kz) -gt 1e-4 -or $r.up.y -ne $j[5].up.y){throw "scale write $([KnZ]::Of($j[0]))"}}
$zr_a=@($vehicle.Objects|?{try{[KnZ]::Of($_) -eq 'AimRotationBoneComponentData' -and [Math]::Abs($_.Transform.trans.z-2.4437) -lt .002 -and [Math]::Abs($_.Transform.trans.y-1.2415) -lt .002}catch{$false}});"true size aim rest matching hull MG: $($zr_a.Count)"
foreach($o in $vehicle.Objects){switch([KnZ]::Of($o)){
 # 57: the shot origin sits at 0.99 in the 0.86 frame (the T-34's was 1.23), so the guard is 0.5 here
 'ConditionalVec3EntityData'{if($o.ValueIfFalse.z -gt .5){$v=[TreeIx]::Dup($o.ValueIfFalse);$v.x=[single]($v.x*$kz);$v.y=[single]($v.y*$kz);$v.z=[single]($v.z*$kz);$o.ValueIfFalse=$v;if([Math]::Abs($o.ValueIfFalse.z-.9895*$kz) -gt 1e-3){throw 'shot origin'};$cnt.shot++}}
 'VehicleConfigData'{$v=[TreeIx]::Dup($o.CenterOfMass);$v.y=[single](.7*$kz);$v.z=[single](.2*$kz);$o.CenterOfMass=$v;$v=[TreeIx]::Dup($o.InertiaOverride);$v.x=[single](85000*$kz);$v.y=[single](60000*$kz);$v.z=[single](50000*$kz);$o.InertiaOverride=$v;if([Math]::Abs($o.CenterOfMass.y-.7*$kz) -gt 1e-3 -or $o.InertiaOverride.x -lt 98000){throw 'mass centre'};$cnt.cfg++}
 'BFVehicleCollisionSphereComponentData'{$o.Radius=[single]($o.Radius*$kz);$cnt.sphere++}
 'BFTreadMarkMakerEntityData'{$o.Width=[single]($o.Width*$kz);$cnt.tread++}
 'ProximityTrackerData'{$v=[TreeIx]::Dup($o.HalfExtents);$v.x=[single]($v.x*$kz);$v.y=[single]($v.y*$kz);$v.z=[single]($v.z*$kz);$o.HalfExtents=$v;$cnt.prox++}
 'WheelConfigData'{if($o.Radius -gt 0){$o.Radius=[single]($o.Radius*$kz);$cnt.spin++}}
 'AngleDamageEntityData'{if($o.BoundingBoxOffset.x -ne 0){$v=[TreeIx]::Dup($o.BoundingBoxOffset);$v.x=[single]($v.x*$kz);$o.BoundingBoxOffset=$v;$cnt.zone++}}
 'DiceShooterVehicleEntryComponentData'{[Ry]::Set($o,'EntryRadius',[single]([Ry]::Get($o,'EntryRadius')*$kz));$cnt.entry++}
}}
"true size $kz : "+(@($cnt.Keys|sort|%{"$_=$($cnt[$_])"}) -join ' ')
"true size detail shot=$($cnt.shot) cfg=$($cnt.cfg) sphere=$($cnt.sphere) tread=$($cnt.tread) spin=$($cnt.spin) entry=$($cnt.entry) smoke=$($cnt.smoke) moved=$($cnt.moved)"
# 57: the shot-origin vec3 is not among the vehicle's own objects (it lives in the aim prefab), so 0 is expected here.
if([int]$cnt.shot -ne 1 -or $cnt.cfg -ne 1 -or $cnt.sphere -ne 4 -or $cnt.tread -ne 2 -or $cnt.spin -ne 2 -or $cnt.entry -ne 2){throw 'true size counts'}
# v0.65 own seat panel: the stock name lighttank opens a panel with a single seat, so the tiger gets its own copy. Commander in the middle, F2 front right, F3 front left
$lp=Copy-Ebx 'UI/HUD/VehicleHud/VHudLightTank' 'UI/HUD/VehicleHud/VHudT3457';$n=0
$at=@{Driver=@(0,86);DriverSeat=@(0,86);Gunner1=@(40,45);Gunner1Seat=@(40,45)}   # no F3 seat: its spot is moved off the panel like the other unused ones
foreach($o in $lp.Objects){$kn=[KnZ]::Of($o)
 if($kn -eq 'UIElementWidgetReferenceEntityData'){$nm="$($o.InstanceName)";$f=[TreeIx]::Dup($o.Offset)
  if($at[$nm]){$f.X=[single]$at[$nm][0];$f.Y=[single]$at[$nm][1]}else{$f.X=[single]4000;$o.Alpha=[single]0}
  $o.Offset=$f;if($o.Offset.X -ne $f.X -or $o.Offset.Y -ne $f.Y){throw 'seat spot'};$n++}
 if($kn -eq 'InterfaceDescriptorData'){foreach($q in $o.Fields){if([int]$q.Id -eq (Hx 0xf79143d1L)){if("$($q.Value)" -ne 'Boolean False'){throw 'driver gun'};$q.Value='Boolean True';$n+=100}}}}
if($n -ne 110){throw "panel parts $n"}
$fi=@($lp.Objects|?{[KnZ]::Of($_) -eq 'InterfaceDescriptorData'});$g2=@($lp.Objects|?{[KnZ]::Of($_) -eq 'UIElementWidgetReferenceEntityData' -and "$($_.InstanceName)" -eq 'Gunner2'});if($fi.Count -ne 1 -or $g2.Count -ne 1){throw 'f3 panel'}
$sf=@($fi[0].Fields|?{[int]$_.Id -eq (Hx 0xf79143d5L)});if($sf.Count -ne 1){throw 'gun line field'};$nf=[TreeIx]::Dup($sf[0]);$nf.Id=Get-Id32 'T3457NoGunLine';$nf.Name='0x{0:x8}' -f $nf.Id;$nf.Value='Boolean False';$fi[0].Fields.Add($nf)
$k=0;foreach($q in $lp.RootObject.PropertyConnections){if([object]::ReferenceEquals($q.Target.Internal,$g2[0]) -and [int]$q.TargetFieldId -eq (Hx 0x134fba3bL)){$q.SourceFieldId=$nf.Id;$q.SourceField=$nf.Name;$k++}};if($k -ne 1 -or "$($sf[0].Value)" -ne 'Boolean True'){throw "f3 gun line $k"}
$null=Add-NewAsset $lp @($bid)
$hr=Copy-Ebx 'UI/HUD/VehicleHUD/VehicleHudRoot' 'UI/HUD/VehicleHUD/VehicleHudRootT3457';$n=0;$lg=$am.GetEbxEntry('UI/HUD/VehicleHud/VHudLightTank').Guid
foreach($o in $hr.Objects){$kn=[KnZ]::Of($o)
 if($kn -eq 'UIElementWidgetReferenceEntityData' -and $o.Blueprint.External.FileGuid -eq $lg){$o.Blueprint=New-Ref $lp;$n++}
 if($kn -eq 'InterfaceDescriptorData'){foreach($q in $o.Fields){if([int]$q.Id -eq (Hx 0xf79143d7L)){if("$($q.Value)" -ne 'CString "lighttank"'){throw 'panel name'};$q.Value='CString "armored"';$n+=10}elseif([int]$q.Id -eq (Hx 0xf79143d2L)){if("$($q.Value)" -ne 'CString "armored"'){throw 'panel name'};$q.Value='CString "lighttank"';$n+=100}}}}
if($n -ne 111){throw "panel root $n"};$null=Add-NewAsset $hr @($bid)

# v0.76 loadout screen seat picture: the stock VehicleHudRoot picks its picture by comparing the package HudType with 21 names.
# A 22nd name "t3457" is added that shows the tiger seat panel; the 21 stock names, layers and the in-game HUD (which reads "lighttank" from the vehicle) are untouched
& {
function Fi($s){$u=[uint32]5381;foreach($c in [Text.Encoding]::ASCII.GetBytes($s)){$u=[uint32]((([uint64]$u*33) -band 0xffffffffL) -bxor $c)};[BitConverter]::ToInt32([BitConverter]::GetBytes($u),0)}
if((Fi 'Compare13') -ne (Hx 0x72906520L) -or (Fi 'Out20') -ne (Hx 0x0cfcdb89L) -or (Fi 'Visible') -ne (Hx 0x35bc69abL)){throw 'field hash'}
$rn='UI/HUD/VehicleHUD/VehicleHudRoot';$sr=$am.GetEbx($rn);$c0=@($sr.Objects).Count
$cmp=@($sr.Objects|?{[KnZ]::Of($_) -eq 'BFMultiCompareStringEntityData'});$ifd=@($sr.Objects|?{[KnZ]::Of($_) -eq 'InterfaceDescriptorData'});$wr=@($sr.Objects|?{[KnZ]::Of($_) -eq 'UIWidgetEntityData'})
$ly=@($sr.Objects|?{[KnZ]::Of($_) -eq 'UIElementLayerEntityData' -and "$($_.LayerName)" -eq 'LightTank'})
if($cmp.Count -ne 1 -or $ifd.Count -ne 1 -or $wr.Count -ne 1 -or $ly.Count -ne 1 -or $cmp[0].CompareCount -ne 22 -or $wr[0].Layers.Count -ne 22){throw 'stock root shape'}
$cmp=$cmp[0];$ifd=$ifd[0];$wr=$wr[0];$ly=$ly[0];$wg=$ly.Elements[0].Internal;if([KnZ]::Of($wg) -ne 'UIElementWidgetReferenceEntityData' -or "$($wg.InstanceName)" -ne 'LightTank'){throw 'light tank widget'}
$pc=$sr.RootObject.PropertyConnections;$old=@($pc|%{$_})
$tf=@($ifd.Fields|?{[int]$_.Id -eq (Hx 0xf79143d7L)});if($tf.Count -ne 1 -or "$($tf[0].Value)" -ne 'CString "lighttank"'){throw 'type field'}
$nf=[TreeIx]::Dup($tf[0]);$nf.Id=Fi 'T3457HudType';$nf.Name='0x{0:x8}' -f $nf.Id;$nf.Value='CString "t3457"';$ifd.Fields.Add($nf)
$cmp.CompareCount=23
$nw=[TreeIx]::Dup($wg);$nw.Blueprint=New-Ref $lp;$nw.InstanceName='T3457';$nw.InstanceNameHash=[BitConverter]::ToUInt32([BitConverter]::GetBytes((Fi 't3457')),0);if($wg.InstanceNameHash -ne [BitConverter]::ToUInt32([BitConverter]::GetBytes((Fi 'lighttank')),0)){throw 'instance hash rule'};$nw.SetInstanceGuid([FrostySdk.Ebx.AssetClassGuid]::new([guid]::NewGuid(),-1));$nw.Flags=[uint32]($wg.Flags+15887);$sr.AddObject($nw,$false)
$nl=[TreeIx]::Dup($ly);$nl.LayerName='T3457';$el=[Activator]::CreateInstance($ly.Elements.GetType());$el.Add([FrostySdk.Ebx.PointerRef]::new([object]$nw));$nl.Elements=$el;$nl.SetInstanceGuid([FrostySdk.Ebx.AssetClassGuid]::new([guid]::NewGuid(),-1));$nl.Flags=[uint32]($ly.Flags+15887);$sr.AddObject($nl,$false);$wr.Layers.Add([FrostySdk.Ebx.PointerRef]::new([object]$nl))
$a=0;$b=0;$v=0;$k=0
foreach($q in $old){$s=$q.Source.Internal;$t=$q.Target.Internal
 if([object]::ReferenceEquals($t,$wg)){$d=[TreeIx]::Dup($q);$d.Target=[FrostySdk.Ebx.PointerRef]::new([object]$nw);$pc.Add($d);$a++}
 if([object]::ReferenceEquals($s,$wg)){$d=[TreeIx]::Dup($q);$d.Source=[FrostySdk.Ebx.PointerRef]::new([object]$nw);$pc.Add($d);$b++}
 if([object]::ReferenceEquals($t,$ly) -and [object]::ReferenceEquals($s,$cmp)){$d=[TreeIx]::Dup($q);$d.Target=[FrostySdk.Ebx.PointerRef]::new([object]$nl);$d.SourceFieldId=Fi 'Out22';$d.SourceField='0x{0:x8}' -f $d.SourceFieldId;$pc.Add($d);$v++}
 if([object]::ReferenceEquals($s,$ifd) -and [object]::ReferenceEquals($t,$cmp) -and [int]$q.SourceFieldId -eq (Hx 0xf79143d7L)){$d=[TreeIx]::Dup($q);$d.SourceFieldId=$nf.Id;$d.SourceField=$nf.Name;$d.TargetFieldId=Fi 'Compare22';$d.TargetField='0x{0:x8}' -f $d.TargetFieldId;$pc.Add($d);$k++}}
foreach($l in $sr.RootObject.EventConnections,$sr.RootObject.LinkConnections){foreach($q in @($l|%{$_})){if([object]::ReferenceEquals($q.Target.Internal,$wg) -or [object]::ReferenceEquals($q.Source.Internal,$wg) -or [object]::ReferenceEquals($q.Target.Internal,$ly)){throw 'unexpected link on the light tank panel'}}}
"loadout seat picture: widget inputs $a outputs $b visible $v type $k, objects $c0 -> $(@($sr.Objects).Count)";if($a -lt 1 -or $v -ne 1 -or $k -ne 1 -or @($sr.Objects).Count -ne $c0+2){throw 'loadout seat picture'}
$sr.Update();$am.ModifyEbx($rn,$sr)
# the tiger panel must load wherever the stock root loads
$rb=@($am.GetEbxEntry($rn).Bundles);$pe=$am.GetEbxEntry('UI/HUD/VehicleHud/VHudT3457');$lb=@($am.GetEbxEntry('UI/HUD/VehicleHud/VHudLightTank').Bundles);$nb=0;$miss=0
foreach($b9 in $rb){if($lb -notcontains $b9){$miss++};if(@($pe.Bundles) -notcontains $b9 -and @($pe.AddedBundles) -notcontains $b9){[void]$pe.AddToBundle($b9);$nb++}}
"tiger panel bundles: root $($rb.Count) added $nb, root bundles without the stock light tank panel $miss";if($miss){throw 'light tank panel not beside the root'}
# the tiger panel must load wherever the stock root loads
$rb=@($am.GetEbxEntry($rn).Bundles);$pe=$am.GetEbxEntry('UI/HUD/VehicleHud/VHudT3457');$lb=@($am.GetEbxEntry('UI/HUD/VehicleHud/VHudLightTank').Bundles);$nb=0;$miss=0
foreach($b9 in $rb){if($lb -notcontains $b9){$miss++};if(@($pe.Bundles) -notcontains $b9 -and @($pe.AddedBundles) -notcontains $b9){[void]$pe.AddToBundle($b9);$nb++}}
"tiger panel bundles: root $($rb.Count) added $nb, root bundles without the stock light tank panel $miss";if($miss){throw 'light tank panel not beside the root'}
}
$hg=$am.GetEbxEntry('UI/HUD/VehicleHUD/VehicleHudRoot').Guid;$ww=@($vehicle.Objects|?{[KnZ]::Of($_) -eq 'BFUIDynamicVehicleInformationWidgetReferenceEntityData'});if($ww.Count -ne 1 -or $ww[0].Blueprint.External.FileGuid -ne $hg){throw 'panel widget'};$ww[0].Blueprint=New-Ref $hr
# occupancy, key icon and colour of seat two, same links as the A7V
$ppc=$vehicle.RootObject.PropertyConnections;$hd=@($ppc|?{[object]::ReferenceEquals($_.Target.Internal,$ww[0]) -and [int]$_.SourceFieldId -eq (Hx 0x925f7a4dL)});if($hd.Count -ne 1){throw 'panel template'}
foreach($q in @(0x84a7005bL,0x5e9ad415L),@(0x7857b988L,0x7857b988L),@(0x658f612aL,0x658f612aL)){$c=[TreeIx]::Dup($hd[0]);$c.SourceFieldId=Hx $q[0];$c.SourceField='0x{0:x8}' -f (Hx $q[0]);$c.TargetFieldId=Hx $q[1];$c.TargetField='0x{0:x8}' -f (Hx $q[1]);if($c.SourceFieldId -ne (Hx $q[0]) -or $c.TargetFieldId -ne (Hx $q[1])){throw 'panel link'};$ppc.Add($c)}
"seat panel done"
}
