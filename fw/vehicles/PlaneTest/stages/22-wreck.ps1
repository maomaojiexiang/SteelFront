# v0.1042 own wreck: five-part Ju 87 model (wreck.py) and collision (wreckphys.py) in copies of the stock Halberstadt wreck; wood chips become metal ones
$wOb='Gameplay/Vehicles/GER_Halberstadt_CLII/GER_Halberstadt_CLII_testWreck_parts';$wOm='gameplay/vehicles/ger_halberstadt_clii/ger_halberstadt_clii_testwreck_parts_mesh';$wNm=$ju+'ju87_wreck_mesh'
$wm=Copy-Ebx $wOm $wNm;$mr=$wm.RootObject;$mr.NameHash=Get-Hash32 $wNm;$re=$am.GetResEntry($wOm);$script:raw=[IO.File]::ReadAllBytes("$cv\wreck.res");if($raw.Length -ne 9308 -or $raw.Length -ne $am.GetRes($re).Length){throw 'wreck header size'}
$spec=(Get-Content "$cv\wreck.json" -Raw|ConvertFrom-Json);$piv=$spec.piv;$spec=$spec.lods
$p=[BitConverter]::ToInt32($raw,88);if([Text.Encoding]::ASCII.GetString($raw,$p,$wOm.Length) -ne $wOm -and [Text.Encoding]::ASCII.GetString($raw,$p,$wOm.Length).ToLower() -ne $wOm){throw 'wreck name'};PT $p $wNm;P32 96 ($p+$wNm.LastIndexOf('/')+1);P32 104 (Get-Hash32 $wNm)
for($i=0;$i -lt 5;$i++){$pos=144+192*$i;$b=[IO.File]::ReadAllBytes("$cv\wreck$i.bin");if($b.Length -ne $spec[$i].vsize+$spec[$i].isize -or [BitConverter]::ToInt32($raw,$pos+88) -ne $spec[$i].isize -or [BitConverter]::ToInt32($raw,$pos+92) -ne $spec[$i].vsize){throw "wreck bytes $i"}
 $id=$am.AddChunk($b,$null,$null,[int[]]@($bid));$juChunks+=,@($id,[uint32](Get-Hash32 $wNm));$id.ToByteArray().CopyTo($raw,$pos+100)
 $t=[BitConverter]::ToInt32($raw,$pos+128);if([Text.Encoding]::ASCII.GetString($raw,$t,5) -ne 'Mesh:'){throw 'wreck lod name'};PT $t ('Mesh:'+$wNm+'_lod'+$i);P32 ($pos+144) ($t+5+$wNm.LastIndexOf('/')+1);P32 ($pos+152) (Get-Hash32 ($wNm+'_lod'+$i))}
$r=$am.AddRes($wNm,[FrostySdk.Managers.ResourceType]$re.ResType,$re.ResMeta,$raw,[int[]]@($bid));$mr.MeshSetResource=[FrostySdk.Ebx.ResourceRef]::new($r.ResRid);$h=0
# v0.1044 burnt paint: own colour sheet and shader preset, the flying plane keeps its clean one
$wcs=New-JuTex 'Gameplay/Vehicles/Custom_PlaneTest/Ju87_wreck_CS' "$cv\wreck_cs.bc7";$wsh=Copy-Ebx 'Gameplay/Vehicles/GER_Halberstadt_CLII/Shaders/SSP_GER_Halberstadt_CLII_main' 'Gameplay/Vehicles/Custom_PlaneTest/SSP_Ju87_wreck';$wt=0
$wsp=$sp[$am.GetEbxEntry('Gameplay/Vehicles/GER_Halberstadt_CLII/Shaders/SSP_GER_Halberstadt_CLII_main').Guid]
foreach($p in $wsh.RootObject.ShaderPreset.TextureParameters){$pn="$($p.ParameterName)";if($pn -in 'CS_Texture','BaseColor'){$p.Value=New-Ref $wcs;$wt++}elseif($pn -in 'NAM_Texture','NAM'){$p.Value=($wsp.RootObject.ShaderPreset.TextureParameters|?{"$($_.ParameterName)" -eq $pn}).Value;$wt++}}
foreach($p in $wsh.RootObject.ShaderPreset.BoolParameters){if("$($p.ParameterName)" -eq 'UsePaintMask'){$p.Value=$false}}
if($wt -ne 4){throw "wreck textures $wt"};$null=Add-NewAsset $wsh @($bid)
foreach($q in $mr.Materials){$s=$q.Internal.Shader;if($sp[$s.Shader.External.FileGuid]){$s.Shader=New-Ref $wsh;$h++}};if($h -ne 1){throw "wreck presets $h"}
$null=Add-NewAsset $wm @($bid);$newMesh[$am.GetEbxEntry($wOm).Guid]=$wm
$wOp=$wOb+'_Physics_Win32';$wNp='Gameplay/Vehicles/Custom_PlaneTest/Ju87_Wreck_Physics_Win32';$wpA=Copy-Ebx $wOp $wNp;$pr=$am.GetResEntry($wOp);$pb=[IO.File]::ReadAllBytes("$cv\wreck.hkres");if($pb.Length -ne $am.GetRes($pr).Length){throw 'wreck collision size'}
$pz=$am.AddRes($wNp.ToLowerInvariant(),[FrostySdk.Managers.ResourceType]$pr.ResType,$pr.ResMeta,$pb,[int[]]@($bid));$wpA.RootObject.Resource=[FrostySdk.Ebx.ResourceRef]::new($pz.ResRid);$null=Add-NewAsset $wpA @($bid)
$wOldGuid=$am.GetEbxEntry($wOb).Guid;$wOldRoot=$am.GetEbx($wOb).RootInstanceGuid;$wbp=Copy-Ebx $wOb 'Gameplay/Vehicles/Custom_PlaneTest/Ju87_Wreck';$gm=$am.GetEbxEntry($wOm).Guid;$gp=$am.GetEbxEntry($wOp).Guid;$nm=0;$np=0;$nh=0
foreach($o in $wbp.Objects){$k=$o.GetType().Name
 if($k -eq 'BangerEntityData' -and $o.Mesh.External.FileGuid -eq $gm){$o.Mesh=New-Ref $wm;$nm++}
 if($k -in 'PhysicsEntityData','RigidBodyData' -and $o.Asset.External.FileGuid -eq $gp){$o.Asset=New-Ref $wpA;$np++}
 if($k -eq 'FakeHingeData'){$outer=$o.Pivot.y -lt 0;$ix=$(if($o.Pivot.x -gt 0){if($outer){1}else{3}}else{if($outer){2}else{4}});$z=$o.Pivot;$z.x=[single]$piv[$ix][0];$z.y=[single]$piv[$ix][1];$z.z=[single]$piv[$ix][2];$o.Pivot=$z
  if(!$outer){$o.MinAngle=[single]0;$o.MaxAngle=[single]0}else{$o.MinAngle=[single]-9;$o.MaxAngle=[single]3};if([Math]::Abs($o.Pivot.x-$piv[$ix][0]) -gt .001){throw 'wreck hinge write'};$nh++}}
if($nm -ne 1 -or $np -lt 2 -or $nh -ne 4){throw "wreck links $nm $np $nh"};$null=Add-NewAsset $wbp @($bid)
$ns=0;$nw=0;$gMs=$am.GetEbxEntry('FX/Vehicles/PartDestruction/Generic/FX_PartDest_Generic_MetalStrut');$rMs=$am.GetEbx($gMs.Name).RootInstanceGuid
$gW=@{};foreach($k in 'Wood_M','Wood_S','Wood_Wing_S','Wood_Fuselage'){$gW[$am.GetEbxEntry("FX/Vehicles/PartDestruction/Generic/FX_PartDest_Generic_$k").Guid]=1}
foreach($o in $vehicle.Objects){try{$k=$o.GetType().Name}catch{continue}
 if($k -eq 'HealthStateData' -and "$($o.SpawnedBangerBlueprint.Type)" -eq 'External' -and $o.SpawnedBangerBlueprint.External.FileGuid -eq $wOldGuid){$o.SpawnedBangerBlueprint=New-Ref $wbp;$ns++}
 if($k -eq 'EffectReferenceObjectData' -and "$($o.Blueprint.Type)" -eq 'External' -and $gW[$o.Blueprint.External.FileGuid]){$x=[FrostySdk.IO.EbxImportReference]::new();$x.FileGuid=$gMs.Guid;$x.ClassGuid=$rMs;$o.Blueprint=[FrostySdk.Ebx.PointerRef]::new($x);$nw++}}
if($ns -ne 1 -or $nw -lt 20){throw "wreck spawner $ns wood $nw"}
"wreck: mesh presets $h, physics refs $np, hinges $nh, spawner $ns; wood effects replaced $nw"
