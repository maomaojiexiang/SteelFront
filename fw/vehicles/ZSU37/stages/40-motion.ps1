# wheels, exhaust, camera, crosshair, handling, recoil, turret, mantlet, wiring
if(!('VecZ' -as [type])){Add-Type -TypeDefinition 'using System;using System.Reflection;
public static class VecZ{
 static object G(object o,string n){var t=o.GetType();foreach(var f in t.GetFields())if(string.Equals(f.Name,n,StringComparison.OrdinalIgnoreCase))return f.GetValue(o);foreach(var p in t.GetProperties())if(string.Equals(p.Name,n,StringComparison.OrdinalIgnoreCase))return p.GetValue(o,null);throw new Exception(n);}
 static void S(object o,string n,float val){var t=o.GetType();foreach(var f in t.GetFields())if(string.Equals(f.Name,n,StringComparison.OrdinalIgnoreCase)){f.SetValue(o,val);return;}foreach(var p in t.GetProperties())if(string.Equals(p.Name,n,StringComparison.OrdinalIgnoreCase)&&p.CanWrite){p.SetValue(o,val,null);return;}throw new Exception(n);}
 public static int Set(object o,string prop,float x,float y,float z){int ok=0;foreach(var p in o.GetType().GetProperties()){if(!string.Equals(p.Name,prop,StringComparison.OrdinalIgnoreCase)||!p.CanWrite)continue;var src=p.GetValue(o,null);try{S(src,"x",x);S(src,"y",y);S(src,"z",z);p.SetValue(o,src,null);}catch{}var back=p.GetValue(o,null);if(Math.Abs((float)G(back,"x")-x)<1e-5&&Math.Abs((float)G(back,"y")-y)<1e-5&&Math.Abs((float)G(back,"z")-z)<1e-5)ok++;}return ok;}}'}

# v0.24 road wheels turn by logic only: track speed -> angle -> axle transform; no wheel, tree or collision edits
$wtsN='Gameplay/Vehicles/Prefabs/WheelTransformScaler';$wFlag=[uint32]30001;$wheelOut=@{}
function One($eb,$t){$x=@($eb.Objects|?{try{$_.GetType().Name -eq $t -and $_.Realm.ToString() -eq 'Realm_Client'}catch{$false}});if(!$x.Count){throw "template $t"};return $x[0]}
function New-Flag($o){$o.Flags=[uint32](($o.Flags -band 0xfe000000L) -bor $script:wFlag);$script:wFlag++;return $o}
foreach($sd9 in @('L',-1173920298,1),@('R',1755597997,-1)){
 if(@($ifc.Fields|?{$_.Id -eq $sd9[1]}).Count -ne 1){throw 'track speed input'}
 $rc=New-Flag (One ($am.GetEbx($name)) 'FloatRangeConverterEntityData')
 $rc.InStart=-20;$rc.InEnd=20;$rc.OutStart=-85;$rc.OutEnd=85;$rc.Clamp=$true;$rc.Invert=$false;$rc.InputValue=0
 $in9=New-Flag (One ($am.GetEbx('FX/Prefabs/ContrailsPrefab')) 'IntegratorOrDifferentiatorEntityData')
 $in9.StartValue=0;$in9.Input=0;$in9.MaxValue=[single]6283.18530718;$in9.MinValue=[single]-6283.18530718;$in9.Bounded=$true
 $rp=Add-Ent $rc;$np=Add-Ent $in9
 # v0.28 the integrator idles until it receives Start: engine start, plus the stock rpm comparison as a second trigger
 Add-Ev $ip 'Start' $np 'Start'
 $cf=@($sfab.Objects|?{try{$_.GetType().Name -eq 'CompareFloatEntityData' -and $_.TriggerOnStart}catch{$false}});if($cf.Count -ne 1){throw 'rpm compare'}
 foreach($cmp in 'A>B','A<B'){Add-Ev ([FrostySdk.Ebx.PointerRef]::new([object]$cf[0])) $cmp $np 'Start'}
 Add-Prop $ip 'Speed' $rp 'InputValue'
 $q=$sfab.RootObject.PropertyConnections[$sfab.RootObject.PropertyConnections.Count-1];$q.SourceFieldId=$sd9[1];$sfab.RootObject.PropertyConnections[$sfab.RootObject.PropertyConnections.Count-1]=$q
 Add-Prop $rp 'OutputValue' $np 'Input'
 # v0.31 the angle sticks once it reaches its limit, so limit = 1000 whole turns and hitting it resets to 0 (same angle on screen)
 foreach($lim in @('A>B',6283.1),@('A<B',-6283.1)){
  $cq=@((Get-Fab).Objects|?{try{$_.GetType().Name -eq 'CompareFloatEntityData' -and $_.TriggerOnStart}catch{$false}});if($cq.Count -lt 1){throw 'limit compare'}
  if([object]::ReferenceEquals($cq[0],$cf[0])){throw 'shared compare'}
  $cq=New-Flag $cq[0];$cq.A=0;$cq.B=[single]$lim[1];$cq.TriggerOnStart=$false;$cq.TriggerOnPropertyChange=$true
  $qp=Add-Ent $cq;Add-Prop $np 'IntegratedValue' $qp 'A';Add-Ev $qp $lim[0] $np 'Reset';$lims++
 }
 foreach($w in @($road|?{[Math]::Sign($_[1]) -eq $sd9[2]})){
  $t9=$am.GetEbx($wtsN);$eu=New-Flag (One $t9 'EulerTransformEntityData');$eu.Euler='Pitch';$eu.Rotation=0
  $ep=Add-Ent $eu;$fn="ZSU37Wheel$($w[0])"
  $f9=@($t9.RootObject.Interface.Internal.Fields|?{$_.Id -eq -2019947875});if($f9.Count -ne 1){throw 'output field'}
  $f9=$f9[0];$f9.Id=(Get-Id32 $fn);$ifc.Fields.Add($f9)
  Add-Prop $np 'IntegratedValue' $ep 'Rotation'
  Add-Prop $ep 'Out' $ip $fn
  $n9=$sfab.RootObject.PropertyConnections.Count-1;$q=$sfab.RootObject.PropertyConnections[$n9];$q.Flags=18;$sfab.RootObject.PropertyConnections[$n9]=$q
  $wheelOut[[int]$w[0]]=@($eu,$fn,$w)
 }
}
if($wheelOut.Count -ne 16 -or $lims -ne 4){throw 'wheel logic'}
$vehicle=$am.GetEbx($newName)
$entity=$vehicle.RootObject.Object.Internal
$entity.Mesh=New-Ref $ma
$entity.NameSid='ID_ZSU37_VNAME'
$an='Gameplay/Vehicles/Prefabs/Aiming/AimPrefab_FT'
$aim=Copy-Ebx $an 'Gameplay/Vehicles/Custom_ZSU37/AimPrefab_ZSU37'
$limits=0
foreach($obj in $aim.Objects){
 if($obj.GetType().Name -eq 'AimingConstraintEntityData'){
  $obj.AimingConstraints.MinPitch=-3;$obj.AimingConstraints.MaxPitch=85
  if($obj.AimingConstraints.MaxPitch -ne 85){throw "elevation"}
  $limits++
 }
}
Add-NewAsset $aim @($bid)
$pn='Gameplay/Vehicles/Custom_ZSU37/ZSU37_Physics_Win32'
$ph=Copy-Ebx ($name+'_Physics_Win32') $pn
$pr=$am.GetResEntry($name+'_Physics_Win32')
$bytes=[IO.File]::ReadAllBytes("$dir\converted\collision.hkres")
if([BitConverter]::ToString([Security.Cryptography.SHA256]::Create().ComputeHash($bytes)).Replace('-','') -ne 'F76743FFB9DB1F42BA4B19FA186A7075B2C4A9A9635BC814E90218F7226C2633'){throw 'collision resource hash'}
$pres=$am.AddRes($pn.ToLowerInvariant(),[FrostySdk.Managers.ResourceType]$pr.ResType,$pr.ResMeta,$bytes,[int[]]@($bid))
$ph.RootObject.Resource=[FrostySdk.Ebx.ResourceRef]::new($pres.ResRid)
Add-NewAsset $ph @($bid)
$physCount=0;$camCount=0;$aimCount=0;$pivotBone=0;$pivotPart=0;$offs=0;$wheels=0;$parts4=0;$links=0;$scroll=0;$fires=0;$fabRef=$null;$shooters=@();$sfx=0;$guns=0;$mg=0
$tracks=0;$zr_cnt=0
foreach($obj in $vehicle.Objects){
 try{$kind=$obj.GetType().Name}catch{continue}
 if($kind -in 'PhysicsEntityData','RigidBodyData' -and $obj.Asset.External.FileGuid -eq $am.GetEbxEntry($name+'_Physics_Win32').Guid){
  $obj.Asset=New-Ref $ph;$physCount++
 }
 if($kind -eq 'LogicPrefabReferenceObjectData' -and $obj.Blueprint.External.FileGuid -eq $am.GetEbxEntry($an).Guid){
  $obj.Blueprint=New-Ref $aim;$aimCount++
 }
 if($kind -eq 'LogicPrefabReferenceObjectData' -and $obj.Blueprint.External.FileGuid -eq $am.GetEbxEntry($sd+'Prefab').Guid){$obj.Blueprint=New-Ref $sfab;$fabRef=$obj;$sfx++}
 if($kind -eq 'WeaponComponentData'){
  $wn=$am.GetEbxEntry($obj.WeaponFiring.External.FileGuid).Name
  $fk=$obj.WeaponFiring.External.FileGuid
  if($fire.ContainsKey($fk)){
   if($obj.WeaponFiring.External.ClassGuid -ne $fire[$fk][1]){throw 'weapon reference is not the inner data'}
   $obj.WeaponFiring=[FrostySdk.Ebx.PointerRef]::new($fire[$fk][0]);$fires++
  }
  if($wn -like '*FRA_FT-17_37mm_*'){$obj.Transform.trans.x=0;$obj.Transform.trans.y=0.0283;$obj.Transform.trans.z=2.5714;$obj.SoundsEnabledTunguskaHack=$true;$shooters+=,@($obj,'ZSU37GunFire');$guns++}
  if($wn -like '*LMG_Firing_FT-17'){$obj.Transform.trans.x=-.2868;$obj.Transform.trans.y=.0306;$obj.Transform.trans.z=.4884;$obj.SoundsEnabledTunguskaHack=$true;$shooters+=,@($obj,'ZSU37MgFire');$mg++}
 }
 if($kind -eq 'CameraComponentData' -and $obj.IsFirstPerson){
  # TZF9 gunner sight, left of the gun
  $obj.Transform.trans.x=.30
  $obj.Transform.trans.y=.385
  $obj.Transform.trans.z=1.367
  $obj.Camera.Internal.NearPlane=.14
  $obj.EnableCameraMesh=$false
  $camCount++
 }
 if($kind -eq 'AimRotationBoneComponentData' -and $obj.ApplyYaw -and !$obj.ApplyPitch){
  $obj.Transform.trans.x=0;$obj.Transform.trans.y=0.7233;$obj.Transform.trans.z=-0.9339
 }
 if($kind -eq 'PartComponentData' -and $obj.HealthStates.Count -eq 1 -and $obj.HealthStates[0].Internal.PartIndex -in 29,30,31,32){
  $obj.Transform.trans.x=0;$obj.Transform.trans.y=0.7233;$obj.Transform.trans.z=-0.9339
 }
 if($kind -eq 'AimRotationBoneComponentData' -and $obj.ApplyPitch -and !$obj.ApplyYaw){
  $obj.Transform.trans.x=0;$obj.Transform.trans.y=0.6011;$obj.Transform.trans.z=-0.092;$pivotBone++
 }
 if($kind -eq 'PartComponentData' -and $obj.HealthStates.Count -eq 1 -and $obj.HealthStates[0].Internal.PartIndex -eq 0){
  $obj.Transform.trans.x=0;$obj.Transform.trans.y=0.6011;$obj.Transform.trans.z=-0.092;$pivotPart++
 }
 if($kind -eq 'InterfaceDescriptorData'){
  $zero=$obj.Fields|Where-Object {$_.Id -eq -373703001}
  $gunOff=$obj.Fields|Where-Object {$_.Id -eq -373703092}
  if($zero -and $gunOff){
   if($gunOff.Value.ToString() -notlike '*-0.5662436*'){throw 'unexpected 1p offset'}
   $gunOff.Value=$zero.Value;$offs++
  }
 }
 if($kind -eq 'TrackComponentData'){
  $obj.IsVisible=$true;$obj.Mesh=$(if($obj.Transform.trans.x -lt 0){$zr_cnt++;New-Ref $zr_m}else{New-Ref $tkm});$obj.ScrollFactor=[single](-2.3171)
  $obj.Transform.trans.x=[Math]::Sign($obj.Transform.trans.x)*1.0098;$tracks++
 }
 if($kind -eq 'CharacterMeshComponentData' -and $am.GetEbxEntry($obj.Mesh.External.FileGuid).Name -like '*tracks36*'){$obj.Excluded=$true;$links++}
 if($kind -eq 'TrackWheelComponentData'){
  $p=$obj.Transform.trans
  if($obj.PhysicsType.ToString() -eq 'wptNormal'){if($p.z -gt .5){$p.z=1.5}elseif($p.z -lt -.5){$p.z=-1.0}else{$p.z=.2};$wheels++}
  if($obj.PhysicsType.ToString() -eq 'wptStatic'){$p.x=0;if($p.z -gt 0){$p.y=0.5232;$p.z=2.1762}else{$p.y=0.4001;$p.z=-1.4259};$wheels++}
 }
 if($kind -eq 'PartComponentData' -and $obj.HealthStates[0].Internal.PartIndex -in 33,34,35,36){$obj.Transform.trans.x=0;$parts4++}
 if($kind -eq 'VehicleConfigData'){$obj.CenterOfMass.z=.2}
 if($kind -eq 'InterfaceDescriptorData'){foreach($fd in $obj.Fields){if($fd.Id -in -373703098,-373703097){if($fd.Value.ToString() -notlike 'Float32*'){throw 'scroll field'};$fd.Value=('Float32 '+(-2.3171).ToString('0.#####',[Globalization.CultureInfo]::InvariantCulture));$scroll++}}}
 if($kind -eq 'MeshComponentData' -and $am.GetEbxEntry($obj.Mesh.External.FileGuid).Name -like '*ft17_chains_Mesh'){$obj.Excluded=$true}
 # the two round head lamps of the Renault hang in the air on this hull, which has its own lamp. The customise screen ignores Excluded, so they are shrunk as well
 if($kind -eq 'MeshComponentData' -and $am.GetEbxEntry($obj.Mesh.External.FileGuid).Name -like '*/headlights_round_01*'){$obj.Excluded=$true;$kt=$obj.Transform;foreach($r in @('right',.001,0,0),@('up',0,.001,0),@('forward',0,0,.001)){$v=$kt.($r[0]);$v.x=[single]$r[1];$v.y=[single]$r[2];$v.z=[single]$r[3];$kt.($r[0])=$v};$obj.Transform=$kt;if([Math]::Abs($obj.Transform.up.y-.001) -gt 1e-6 -or !$obj.Excluded){throw 'lamp'};$lamps9++}
}
"sfx=$sfx guns=$guns mg=$mg lamps hidden $lamps9";if($lamps9 -ne 4){throw "lamps $lamps9"}
if($sfx -ne 1 -or $guns -ne 2 -or $mg -ne 1){throw 'audio or muzzle'}
$pc=$vehicle.RootObject.PropertyConnections;$cut=0;$mute=0
for($k=$pc.Count-1;$k -ge 0;$k--){if($pc[$k].TargetFieldId -eq -1448123627){foreach($s in $shooters){if([object]::ReferenceEquals($pc[$k].Target.Internal,$s[0])){$pc.RemoveAt($k);$mute++;break}}}}
$wired=0
foreach($s in $shooters){
 $fresh=$am.GetEbx($name)
 if([object]::ReferenceEquals($fresh.RootObject,$vehicle.RootObject)){throw 'shared vehicle instance'}
 $cx=$null;foreach($q in $fresh.RootObject.EventConnections){if($q.SourceEvent.Id -eq -60255164 -and $q.TargetEvent.Id -eq $startId){$cx=$q;break}}
 if(!$cx -or $cx.TargetType.ToString() -notlike '*_Client'){throw 'event template'}
 $cx.Source=[FrostySdk.Ebx.PointerRef]::new([object]$s[0]);$cx.Target=[FrostySdk.Ebx.PointerRef]::new([object]$fabRef)
 $cx.SourceEvent.Id=-1308977461;$cx.TargetEvent.Id=$ids9[$s[1]]
 $vehicle.RootObject.EventConnections.Add($cx);$wired++
}
$loc=$null;$lxc=0
foreach($obj in $vehicle.Objects){try{if($obj.GetType().Name -eq 'LocatorComponentData' -and [Math]::Abs($obj.Transform.trans.x-.088) -lt .002 -and [Math]::Abs($obj.Transform.trans.z+.59) -lt .002){$loc=$obj;$lxc++}}catch{continue}}
if($lxc -ne 1){throw "turret locator $lxc"}
$fresh=$am.GetEbx($name);$px=$null
foreach($q in $fresh.RootObject.PropertyConnections){if($q.TargetFieldId -eq 478254040 -and $q.SourceFieldId -eq -1756643285){$px=$q;break}}
if(!$px){throw 'locator template'}
$px.Source=[FrostySdk.Ebx.PointerRef]::new([object]$loc);$px.Target=[FrostySdk.Ebx.PointerRef]::new([object]$fabRef);$px.TargetFieldId=(Get-Id32 'ZSU37GunTransform')
$pc.Add($px)
# exhaust: measured mouths of the two tail pipes on the right side (-1.385,.987,-.406 and -1.368,1.172,-.404), blowing out to the right rear; parent part at 0,.433,-.345, vehicle scale 1.162
$ex=@{}
foreach($obj in $vehicle.Objects){
 try{if($obj.GetType().Name -ne 'EffectComponentData' -or $obj.Effect.Type.ToString() -ne 'External'){continue}}catch{continue}
 $en=$am.GetEbxEntry($obj.Effect.External.FileGuid).Name
 if($en -notlike '*FX_Renault_FT17_Exhaust_*'){continue}
 $ek=($en -split '_')[-1];if($ex.ContainsKey($ek)){throw "duplicate exhaust $ek"};$ex[$ek]=$obj
 $ex_p=if($ek -in 'Parameter','SmokeBang'){@(-1.1615,0.4244,0.0258)}else{@(-1.1469,0.5835,0.0276)}
 $xt=$obj.Transform
 # on the pipe axis, 5 cm inside the mouth
 $m9=@(-0.7122,0.0000,0.7020,-0.1406,0.9798,-0.1426,-0.6878,-0.2002,-0.6978)
 $i9=0;foreach($ax in 'right','up','forward'){foreach($cc in 'x','y','z'){$xt.$ax.$cc=[single]($m9[$i9]);$i9++}}
 $xt.trans.x=$ex_p[0];$xt.trans.y=$ex_p[1];$xt.trans.z=$ex_p[2]
 $obj.Transform=$xt
}
if($ex.Count -ne 4){throw "exhaust $($ex.Count)"}
$main=$ex['Parameter'];$twin=$ex['SmokeBangEmbers']
$twin.Effect=$main.Effect;foreach($p in $main.EffectParameters){$twin.EffectParameters.Add($p)}
$twin.Flags=$twin.Flags -bor 0x08000000
function Copy-Link($q){$n=[Activator]::CreateInstance($q.GetType());foreach($p in $q.GetType().GetProperties()){if($p.CanWrite -and $p.GetIndexParameters().Length -eq 0){$p.SetValue($n,$p.GetValue($q,$null),$null)}};$n.Target=[FrostySdk.Ebx.PointerRef]::new([object]$twin);return $n}
$exo=0;$exn=0
$evs=$vehicle.RootObject.EventConnections
for($k=$evs.Count-1;$k -ge 0;$k--){if([object]::ReferenceEquals($evs[$k].Target.Internal,$twin)){$evs.RemoveAt($k);$exo++}}
foreach($q in @($evs|?{[object]::ReferenceEquals($_.Target.Internal,$main)})){$evs.Add((Copy-Link $q));$exn++}
foreach($q in @($pc|?{[object]::ReferenceEquals($_.Target.Internal,$main)})){$pc.Add((Copy-Link $q));$exn++}
"exhaust removed=$exo added=$exn"
if($exo -ne 1 -or $exn -ne 4){throw 'exhaust links'}
"mute=$mute wired=$wired fires=$fires"
if($fires -ne 3){throw 'fires'}
if($mute -ne 2 -or $wired -ne 3){throw 'weapon audio wiring'}
for($k=$pc.Count-1;$k -ge 0;$k--){if([uint32]('0x{0:x8}' -f $pc[$k].TargetFieldId) -eq 4174428017){$tg=$null;try{$tg=$pc[$k].Target.Internal.GetType().Name}catch{};if($tg -eq 'TrackComponentData'){$pc.RemoveAt($k);$cut++}}}
"tracks=$tracks wheels=$wheels parts=$parts4 links=$links scroll=$scroll cut=$cut"
if($tracks -ne 2 -or $wheels -ne 10 -or $parts4 -ne 4 -or $links -ne 2 -or $scroll -ne 2 -or $cut -ne 2){throw 'unexpected tracks'}
"pivotBone=$pivotBone pivotPart=$pivotPart offs=$offs physics=$physCount camera=$camCount aim=$aimCount limits=$limits"
if($physCount -ne 3 -or $camCount -ne 1 -or $aimCount -ne 1 -or $limits -ne 2 -or $pivotBone -ne 1 -or $pivotPart -ne 1 -or $offs -ne 1){throw 'unexpected component count'}
# v0.36 the first person camera rides on the pitch bone like the stock FK96, so the sight line stays level with the gun
if($zr_cnt -ne 1 -or !$zm_done){throw 'right track or mg'}
$zc_yaw=$null;$zc_pit=$null;$zc_1=$null;$zc_3=$null
foreach($obj in $vehicle.Objects){try{$kind=$obj.GetType().Name}catch{continue}
 if($kind -eq 'AimRotationBoneComponentData'){if($obj.ApplyYaw -and !$obj.ApplyPitch){if($zc_yaw){throw 'yaw bones'};$zc_yaw=$obj};if($obj.ApplyPitch -and !$obj.ApplyYaw){if($zc_pit){throw 'pitch bones'};$zc_pit=$obj}}
 if($kind -eq 'CameraComponentData'){if($obj.IsFirstPerson){$zc_1=$obj}else{$zc_3=$obj}}}
function ZcAt($list,$o){for($q9=0;$q9 -lt $list.Count;$q9++){if([object]::ReferenceEquals($list[$q9].Internal,$o)){return $q9}};return -1}
$zc_l=$zc_yaw.Components;$zc_a=ZcAt $zc_l $zc_1;$zc_b=ZcAt $zc_l $zc_3;$zc_c=ZcAt $zc_l $zc_pit
"camera order 1p=$zc_a 3p=$zc_b pitch=$zc_c of $($zc_l.Count)"
if($zc_a -lt 0 -or $zc_b -ne $zc_a+1 -or $zc_c -ne $zc_b+1){throw 'camera order'}
$zc_r1=$zc_l[$zc_a];$zc_r3=$zc_l[$zc_b]
$zc_l.RemoveAt($zc_b);$zc_l.RemoveAt($zc_a)
$zc_l.Insert($zc_a+1,$zc_r3);$zc_pit.Components.Insert(0,$zc_r1)
$zc_1.Transform.trans.x=0;$zc_1.Transform.trans.y=0.2838;$zc_1.Transform.trans.z=1.075
$zc_1.MeshParentComponentNumber=0;$zc_1.EnableCameraMesh=$true
$zc_1.RegularView.Mesh=[Activator]::CreateInstance([FrostySdk.Ebx.PointerRef])
$zc_v=$zc_1.AlternateView.Internal;$zc_v.Mesh=New-Ref $zs_m
$zc_v.FieldOfView=30;$zc_v.FovTransitionTime=0;$zc_v.MeshOffset.x=0;$zc_v.MeshOffset.y=0;$zc_v.MeshOffset.z=0
$zc_v.LockMeshToRenderView=$true;$zc_v.FadeToBlack=$false;$zc_v.FadeInDuration=.06;$zc_v.FadeOutDuration=.03;$zc_v.BlackDuration=0;$zc_v.ScreenExposureAreaScale=.88
if("$($zc_1.RegularView.Mesh.Type)" -ne 'Null' -or $zc_v.MeshOffset.x -ne 0){throw 'sight view'}
$zc_q=$null;foreach($q in $vehicle.RootObject.LinkConnections){if([object]::ReferenceEquals($q.Target.Internal,$zc_1)){if($zc_q){throw 'camera query'};$zc_q=$q.Source.Internal}}
if(!$zc_q -or $zc_q.GetType().Name -ne 'TransformQueryEntityData'){throw 'camera query type'}
$zc_n=0;$zc_o=0
for($k=$pc.Count-1;$k -ge 0;$k--){$q=$pc[$k];$zc_f='{0:x8}' -f [int]$q.TargetFieldId
 if([object]::ReferenceEquals($q.Target.Internal,$zc_1)){if($zc_f -notin 'fbedb75d','377ff7be','c55b926e'){throw "camera input $zc_f"};$pc.RemoveAt($k);$zc_n++;continue}
 if([object]::ReferenceEquals($q.Source.Internal,$zc_q) -and $q.Target.Internal.GetType().Name -eq 'ConditionalVec3EntityData'){
  # shots still start at the old spot of the sight line, as a constant now that the camera moved
  $zc_t=$q.Target.Internal;$zc_ok=[VecZ]::Set($zc_t,'ValueIfFalse',[single](0),[single](0.8849),[single](0.983));$pc.RemoveAt($k);$zc_o++}}
"camera inputs cut=$zc_n aim offset constant=$zc_o"
if($zc_n -ne 3 -or $zc_o -ne 1 -or !$zc_ok){throw 'camera wiring'}
# v0.37 own copy of the tank crosshair prefab: hidden while the gunner sight is up, through the input the Mark V already uses
$zh_old='Gameplay/Vehicles/common/HUD/Tank_Crosshairs';$zh_g=$am.GetEbxEntry($zh_old).Guid;$zh_rt=$am.GetEbx($zh_old).RootInstanceGuid
$zh=Copy-Ebx $zh_old 'Gameplay/Vehicles/Custom_ZSU37/Tank_Crosshairs_ZSU37';$zh_pc=$zh.RootObject.PropertyConnections
$zh_zoom=[BitConverter]::ToInt32([BitConverter]::GetBytes([uint32]0xdacd13e8L),0);$zh_vis=Get-Id32 'Visible';$zh_en=Get-Id32 'Enabled';$zh_not=$null;$zh_and=$null;$zh_w=$null
foreach($q in $zh_pc){if($q.SourceFieldId -eq $zh_zoom){if($zh_not){throw 'zoom input'};$zh_not=$q.Target.Internal}}
foreach($q in $zh_pc){if($q.TargetFieldId -eq $zh_en){if($zh_and -and ![object]::ReferenceEquals($zh_and,$q.Source.Internal)){throw 'widget gates'};$zh_and=$q.Source.Internal}}
if($zh_not.GetType().Name -ne 'NotEntityData' -or $zh_and.GetType().Name -ne 'AndEntityData' -or $zh_and.InputCount -ne 2){throw 'crosshair gate'}
$zh_out=$null;foreach($q in $zh_pc){if([object]::ReferenceEquals($q.Source.Internal,$zh_not)){$zh_out=$q}}
if(!$zh_out){throw 'crosshair not'}
$zh_n=0;foreach($q in $zh_pc){if($q.TargetFieldId -eq $zh_vis -and $q.Source.Internal.GetType().Name -eq 'InterfaceDescriptorData'){$zh_n++} # v0.62 the widget that carries the repair wrench keeps its stock Visible input, Enabled alone follows the zoom
}
$zh_c=[Activator]::CreateInstance($zh_out.GetType());foreach($p in $zh_out.GetType().GetProperties()){if($p.CanWrite -and $p.Name -notin 'SourceField','TargetField' -and $p.GetIndexParameters().Length -eq 0){$p.SetValue($zh_c,$p.GetValue($zh_out,$null),$null)}}
$zh_c.Target=[FrostySdk.Ebx.PointerRef]::new([object]$zh_and);$zh_c.TargetFieldId=Get-Id32 'In3';$zh_pc.Add($zh_c);$zh_and.InputCount=3
Add-NewAsset $zh @($bid)
$zh_r=$null;foreach($obj in $vehicle.Objects){try{if($obj.GetType().Name -eq 'LogicPrefabReferenceObjectData' -and $obj.Blueprint.External.FileGuid -eq $zh_g){if($zh_r){throw 'two crosshairs'};$zh_r=$obj}}catch{if("$_" -match 'two cross'){throw}}}
if(!$zh_r){throw 'crosshair reference'}
$zh_r.Blueprint=New-Ref $zh;$zh_t=$null
foreach($q in $pc){if([object]::ReferenceEquals($q.Source.Internal,$zc_1) -and ('{0:x8}' -f [int]$q.TargetFieldId) -eq '736c3b55'){$zh_t=$q}}
if(!$zh_t){throw 'zoom template'}
$zh_c=[Activator]::CreateInstance($zh_t.GetType());foreach($p in $zh_t.GetType().GetProperties()){if($p.CanWrite -and $p.Name -notin 'SourceField','TargetField' -and $p.GetIndexParameters().Length -eq 0){$p.SetValue($zh_c,$p.GetValue($zh_t,$null),$null)}}
$zh_c.Target=[FrostySdk.Ebx.PointerRef]::new([object]$zh_r);$zh_c.TargetFieldId=$zh_zoom;$pc.Add($zh_c)
foreach($q in $pc){if([object]::ReferenceEquals($q.Target.Internal,$zh_r)){"crosshair input $('{0:x8}' -f [int]$q.TargetFieldId)"}}
"crosshair hidden on zoom visible=$zh_n"
if($zh_n -ne 1){throw 'crosshair visible'}
# v0.17 road wheels: same layout as the stock A7V, one static track wheel with one part child per axle
# v0.21 handling, taken from the stock A7V / Mark V and scaled to 20 t of game mass
$hv=@{}
foreach($obj in $vehicle.Objects){
 try{$kind=$obj.GetType().Name}catch{continue}
 if($kind -eq 'VehicleConfigData'){
  if($obj.BodyMass -ne 2500){throw 'body mass'}
  $obj.BodyMass=15000;$obj.InertiaOverride.x=60000;$obj.InertiaOverride.y=44000;$obj.InertiaOverride.z=36000;$obj.CenterOfMass.y=.7
  $in=$obj.Input;$in.YawInertiaInDuration=.25;$in.YawInertiaOutDuration=.35;$in.ThrottleInertiaInDuration=.6;$in.ThrottleInertiaOutDuration=.3;$in.ThrottleInertiaMinRatio=.3;$in.BrakeInertiaInDuration=.8;$in.BrakeInertiaOutDuration=.3;$in.BrakeInertiaMinRatio=.3;$obj.Input=$in
  $hv.cfg++
 }
 if($kind -eq 'RigidBodyData' -and $obj.Mass -eq 2500){$obj.Mass=15000;$hv.body++}
 if($kind -eq 'CombustionEngineConfigData'){$obj.EnginePowerMultiplier=1.35;$obj.InternalAccelerationFactor=1.0;$obj.InternalDeaccelerationFactor=1.5;$hv.engine++}
 if($kind -eq 'TrackedSteeringConfig'){$obj.YawAsThrottleScale=1.05;$obj.ScaleDownBrakeByThrottle=.5;$hv.steer++}
 if($kind -match 'GearboxConfig'){$gr=$obj.ForwardGearRatios;if($gr.Count -ne 2 -or [Math]::Abs($gr[0]-5.53) -gt .01){throw 'gears'};for($k=0;$k -lt 2;$k++){$gr[$k]=[single]($gr[$k]/1.25)};"gears $(($gr|%{[Math]::Round($_,2)}) -join ',')";$hv.gear++}
 if($kind -eq 'WheelConfigTrackedData'){
  $obj.Mass=50;$obj.Inertia.x=5;$obj.Inertia.y=5;$obj.Inertia.z=5
  $obj.RollingResistanceBaseFactor=68;$obj.BrakeForce=8000
  if($obj.EngineBrakeFactor -ne 12){throw 'engine brake'};$obj.EngineBrakeFactor=120
  $tab=@(0,1),@(4,.85),@(8,.372),@(12,.21),@(15,.1),@(18,.075),@(20,.062),@(25,.06),@(40,.06)
  if($obj.SteeringSensitivity.Count -ne 9){throw 'steering table'}
  for($k=0;$k -lt 9;$k++){$e=$obj.SteeringSensitivity[$k];$e.Velocity=[single]$tab[$k][0];$e.SteeringSensitivity=[single]$tab[$k][1];$obj.SteeringSensitivity[$k]=$e}
  $hv.wheel++
 }
}
"heavy "+(($hv.Keys|sort|%{"$_=$($hv[$_])"}) -join ' ')
if($hv.gear -lt 1){throw 'gearbox'};if($hv.cfg -ne 1 -or $hv.body -ne 2 -or $hv.engine -ne 1 -or $hv.steer -ne 3 -or $hv.wheel -ne 3){throw 'heavy handling'}
# v0.21 recoil: straight back along the bore, no muzzle hop
$rec=0
foreach($obj in $vehicle.Objects){
 try{if($obj.GetType().Name -ne 'KeyedTransformLayerData'){continue}}catch{continue}
 $z=$obj.TranslationZ.Internal.CurveData.Internal;$rx=$obj.RotationX.Internal.CurveData.Internal
 if($z.Value.Count -ne 5 -or [Math]::Abs($z.Value[1]+.1854923) -gt 1e-5 -or [Math]::Abs($z.Time[4]-1.055272) -gt 1e-5){continue}
 if($rx.Value.Count -ne 8){throw 'recoil pitch'}
 $zv=0,-.11,-.085,-.02,0;$zt=0,.022,.05,.095,.125;for($k=0;$k -lt 5;$k++){$z.Value[$k]=[single]($zv[$k]*$kz);$z.Time[$k]=[single]$zt[$k];$z.InTanX[$k]=[single]1;$z.InTanY[$k]=[single]0;$z.OutTanX[$k]=[single]1;$z.OutTanY[$k]=[single]0}
 # a small damped shudder on top: pitch .45 deg, yaw .18 deg
 $ry=$obj.RotationY.Internal.CurveData.Internal;if($ry.Value.Count -ne 0){throw 'recoil yaw'}
 $pv=0,0.03,-0.08,0.04,-0.02,0.01,0,0;$yv=0,-0.02,0.03,-0.02,0.01,0,0,0
 $ry.CurveType=$rx.CurveType
 for($k=0;$k -lt 8;$k++){$ry.Time.Add([single]$rx.Time[$k]);$ry.Value.Add([single]$yv[$k]);$ry.InTanX.Add([single]1);$ry.InTanY.Add([single]0);$ry.OutTanX.Add([single]1);$ry.OutTanY.Add([single]0)}
 for($k=0;$k -lt 8;$k++){$rx.Value[$k]=[single]$pv[$k];$rx.InTanX[$k]=[single]1;$rx.InTanY[$k]=[single]0;$rx.OutTanX[$k]=[single]1;$rx.OutTanY[$k]=[single]0}
 $rec++
}
if($rec -ne 1){throw "recoil curves $rec"}
# one long barrel: a shot every .75 s, the kick is over in .55 s and is restarted by its own shots (stop + start, as the stock 20 mm gun does)
$kkA=$null;$kkB=$null
foreach($obj in $vehicle.Objects){try{if($obj.GetType().Name -ne 'KeyedTransformLayerData'){continue}}catch{continue};$z=$obj.TranslationZ.Internal.CurveData.Internal
 if($z.Value.Count -eq 5 -and [Math]::Abs($z.Time[4]-.125) -lt 1e-5){if($kkA){throw 'two kicks'};$kkA=$obj};if($z.Value.Count -eq 3 -and [Math]::Abs($z.Value[1]+.03367598) -lt 1e-5){if($kkB){throw 'two light kicks'};$kkB=$obj}}
if(!$kkA -or !$kkB){throw 'kick curves'}
$zt=0,.04,.12,.34,.55;$zv=0,-.22,-.19,-.05,0
foreach($obj in $kkA,$kkB){
 foreach($cn in 'TranslationX','TranslationY','RotationX','RotationY','RotationZ'){$c=$obj.$cn.Internal;if($c){$c=$c.CurveData.Internal;if($c){for($k=0;$k -lt $c.Value.Count;$k++){$c.Value[$k]=[single]0;$c.InTanY[$k]=[single]0;$c.OutTanY[$k]=[single]0}}}}
 $z=$obj.TranslationZ.Internal.CurveData.Internal;$ct=$kkA.TranslationZ.Internal.CurveData.Internal.CurveType;foreach($l in 'Time','Value','InTanX','InTanY','OutTanX','OutTanY'){$z.$l.Clear()};$z.CurveType=$ct
 for($k=0;$k -lt 5;$k++){$z.Time.Add([single]$zt[$k]);$z.Value.Add([single]($zv[$k]*$kz));$z.InTanX.Add([single]1);$z.InTanY.Add([single]0);$z.OutTanX.Add([single]1);$z.OutTanY.Add([single]0)}}
if([object]::ReferenceEquals($kkA.TranslationZ.Internal.CurveData.Internal,$kkB.TranslationZ.Internal.CurveData.Internal) -or $kkB.TranslationZ.Internal.CurveData.Internal.Value.Count -ne 5){throw 'kick curves shared'}
# let the hull rock on an HE shot: stock impulse scaled with the mass
$push=0
foreach($obj in $vehicle.Objects){try{if($obj.GetType().Name -eq 'WeaponComponentData' -and $obj.ImpulseStrength -eq 500 -and $am.GetEbxEntry($obj.WeaponFiring.External.FileGuid).Name -like '*M61K_AA_Firing'){$obj.ImpulseStrength=[single]900;$push++}}catch{}}
if($push -ne 1){throw "gun impulse $push"}
# v0.23 powered turret: own loops, own sound patch, own two configurations; the Renault keeps its cranks
$tuB='Sound/Core/Vehicles/Land/FRA_Renault_FT-17/FRA_Renault_FT-17_Turret_';$tuP='Sound/Core/Weapons/SourcePatches/Weapon_Sourcepatch_Turret_Spin'
function New-TurretLoop($part){
 $w=Copy-Ebx ($tuB+$part+'_Wave') ($td+'Turret_'+$part+'_Wave');$r=$w.RootObject;$d=[IO.File]::ReadAllBytes("$dir\sound\Tur$part.chunk")
 if($r.Chunks.Count -ne 1 -or $r.Chunks[0].ChunkSize -ne $d.Length){throw "turret loop $part"}
 $id=$am.AddChunk($d,$null,$null,[int[]]@($bid));$script:trackChunks+=,@($id,[uint32](Get-Hash32 ($td+'Turret_'+$part+'_Wave')))
 $c=$r.Chunks[0];$c.ChunkId=$id;$r.Chunks[0]=$c;$null=Add-NewAsset $w @($bid);return $w
}
$tuStart=New-WeaponWave $hiFi 'Turret_Start_Wave' 'TurStart' $false
$tuSpin=Copy-Ebx $tuP ($td+'Turret_Spin');$tuSpin.RootObject.Loudness=92;$tuSpin.RootObject.Radius=5;$tuN=0
foreach($o in $tuSpin.Objects){if($o.GetType().Name -eq 'ObjectOutputNodeData'){$o.Gain=-16;$o.EnableHdr=$false;foreach($p in $o.AttenuationCurve.Points){$p.X=[single]($p.X*6);$p.K=[single]($p.K/6)};Clear-Damping $o;$tuN++}}
if($tuN -ne 1){throw 'turret patch'}
$null=Add-NewAsset $tuSpin @($bid)
$tuSpc=@{}
foreach($part in 'Traverse','Elevation'){
 $lw2=New-TurretLoop $part;$c=Copy-Ebx ($tuB+'Elevation_SPC') ($td+'Turret_'+$part+'_SPC');$r=$c.RootObject;$r.Sound=New-Ref $tuSpin;$n=0
 if($r.ReferencedData.Count -ne 2){throw 'spc data'}
 for($i=0;$i -lt 2;$i++){$q=$r.ReferencedData[$i];$q.DataOwner=New-Ref $tuSpin;$q.SoundData=New-Ref $(if($i){$tuStart}else{$lw2});$r.ReferencedData[$i]=$q}
 $top=$(if($part -eq 'Traverse'){4}else{2})
 foreach($o in $c.Objects){
  switch([uint32]$o.NameHash){
   982880303{$o.Asset=New-Ref $lw2;$n++}
   2016338279{$o.Asset=New-Ref $tuStart;$n++}
   608519372{$o.Value=[single]0.8;$n++}
   3973874529{$o.Value=[single]$top;$n++}
   1860765720{$o.Value=[single]1;$n++}
   1232440926{$o.Value=[single]0.5;$n++}
   946540296{$o.Value=[single]0.2;$n++}
   3342201193{$o.Value=[single]0.1;$n++}
  }
 }
 if($n -ne 8){throw "spc params $n"}
 $null=Add-NewAsset $c @($bid);$tuSpc[$part]=$c
}
$tuN=0
foreach($obj in $vehicle.Objects){$tk='';try{$tk=$obj.GetType().Name}catch{};if($tk -ne 'TurretRotationSoundComponentData'){continue}
 foreach($f in 'RotationDirection1Sound','RotationDirection2Sound'){
  $g=$obj.$f;if($g.Type.ToString() -ne 'External'){continue}
  $q=$am.GetEbxEntry($g.External.FileGuid).Name
  if($q -like '*FT-17_Turret_Traverse_SPC'){$obj.$f=New-Ref $tuSpc.Traverse;$tuN++}
  elseif($q -like '*FT-17_Turret_Elevation_SPC'){$obj.$f=New-Ref $tuSpc.Elevation;$tuN++}
  elseif($q -like '*Turrets_Sponson_*'){$obj.$f=(New-Object FrostySdk.Ebx.PointerRef);$tuN++}
  else{throw "turret sound $q"}
 }}
"turret motor links=$tuN"
if($tuN -ne 6){throw "turret links $tuN"}
# v0.21 the mantlet uses the idle 75 mm gun part: same unlock, pivot and pitch as the barrel, no recoil
$gp=$null;$mp=$null
foreach($obj in $vehicle.Objects){try{if($obj.GetType().Name -eq 'BFUnlockComponentData' -and $obj.Components.Count -eq 1 -and $obj.Components[0].Internal.GetType().Name -eq 'PartComponentData'){
 $c1=$obj.Components[0].Internal;if($c1.HealthStates.Count -ne 1){continue}
 if($c1.HealthStates[0].Internal.PartIndex -eq 0){$gu=$obj;$gp=$c1};if($c1.HealthStates[0].Internal.PartIndex -eq 1){$mu=$obj;$mp=$c1}}}catch{}}
if(!$gp -or !$mp){throw 'gun parts'}
$mu.UnlockAssetGuid=$gu.UnlockAssetGuid;$mu.UnlockIdentifier=$gu.UnlockIdentifier
foreach($cc in 'x','y','z'){$mp.Transform.trans.$cc=$gp.Transform.trans.$cc}
$fX=-2024647575
function Same($a,$b){[object]::ReferenceEquals($a,$b)}
function Hx([uint32]$u){[BitConverter]::ToInt32([BitConverter]::GetBytes($u),0)}
$gf=$null;$mf=$null
foreach($q in $pc){if($q.TargetFieldId -eq $fX){$tg=$q.Target.Internal;if(Same $tg $gp){if($gf){throw 'gun driver'};$gf=$q.Source.Internal};if(Same $tg $mp){if($mf){throw 'mantlet driver'};$mf=$q.Source.Internal}}}
if(!$gf -or !$mf){throw 'part drivers'}
$hRot=Hx 0x5f4eb0edL;$hOn=Hx 0x8f8b1eb0L;$hOff=Hx 0xa9f0fd42L;$hRec=Hx 0x56d7d93eL;$hExt=Hx 0x80ac9c84L;$hId=Hx 0xe9b9bea7L
$gRot=$null;$gOn=$null;$mw_ifc=$null
foreach($q in $pc){if(Same $q.Target.Internal $gf){if($q.TargetFieldId -eq $hRot){$gRot=$q};if($q.TargetFieldId -eq $hOn){$gOn=$q};if($q.TargetFieldId -eq $hOff){$mw_ifc=$q}}}
if(!$gRot -or !$gOn -or !$mw_ifc){throw 'gun gate'}
$wired=0;$cutm=0
for($k=$pc.Count-1;$k -ge 0;$k--){
 $q=$pc[$k];if(!(Same $q.Target.Internal $mf)){continue}
 $mw_src=$null
 if($q.TargetFieldId -eq $hRot){$mw_src=$gRot.Source;$mw_sf=$gRot.SourceFieldId}
 elseif($q.TargetFieldId -eq $hOn){$mw_src=$gOn.Source;$mw_sf=$gOn.SourceFieldId}
 elseif($q.TargetFieldId -eq $hRec){$mw_src=$mw_ifc.Source;$mw_sf=$hId}
 elseif($q.TargetFieldId -eq $hOff -and (Same $q.Source.Internal $mw_ifc.Source.Internal)){$mw_src=$mw_ifc.Source;$mw_sf=$hId}
 elseif($q.TargetFieldId -eq $hOff -or $q.TargetFieldId -eq $hExt){$pc.RemoveAt($k);$cutm++;continue}
 else{throw "mantlet input $($q.TargetFieldId)"}
 $q.Source=$mw_src;$q.SourceFieldId=$mw_sf;$pc[$k]=$q;$wired++
}
foreach($q in $pc){foreach($w9 in @('gun',$gf),@('mantlet',$mf)){if(Same $q.Target.Internal $w9[1]){"IN $($w9[0]) $($q.Source.Internal.GetType().Name) {0:x8} -> {1:x8} same=$(Same $q.Source.Internal $gRot.Source.Internal)" -f $q.SourceFieldId,$q.TargetFieldId}}}
"recoil=$rec mantlet wired=$wired cut=$cutm"
if($wired -ne 4 -or $cutm -ne 2){throw 'mantlet wiring'}
# right tube = part 2 of the never fitted 75 mm gun: gun unlock, gun pivot, no offset; its own timeline
function Kn($o){try{$o.GetType().Name}catch{''}}
$ru=$null;$rp=$null
foreach($obj in $vehicle.Objects){try{if($obj.GetType().Name -eq 'BFUnlockComponentData' -and $obj.Components.Count -eq 2){foreach($c1 in $obj.Components){$c1=$c1.Internal;if($c1.GetType().Name -eq 'PartComponentData' -and $c1.HealthStates.Count -eq 1 -and $c1.HealthStates[0].Internal.PartIndex -eq 2){if($rp){throw 'two part 2'};$ru=$obj;$rp=$c1}}}}catch{}}
if(!$rp){throw 'right tube part'}
$ru.UnlockAssetGuid=$gu.UnlockAssetGuid;$ru.UnlockIdentifier=$gu.UnlockIdentifier
foreach($cc in 'x','y','z'){$rp.Transform.trans.$cc=$gp.Transform.trans.$cc}
$rf=$null;foreach($q in $pc){if($q.TargetFieldId -eq $fX -and (Same $q.Target.Internal $rp)){if($rf){throw 'tube driver'};$rf=$q.Source.Internal}};if(!$rf){throw 'no tube driver'}
$rn=0;for($k=0;$k -lt $pc.Count;$k++){$q=$pc[$k];if((Same $q.Target.Internal $rf) -and $q.TargetFieldId -eq $hOff){if($q.SourceFieldId -ne -373703004){throw 'tube offset'};$q.SourceFieldId=-373703001;$q.SourceField='0x{0:x8}' -f [int]-373703001;$pc[$k]=$q;$rn++}};if($rn -ne 1){throw "tube offset $rn"}
function Tl-Of($drv){$t=@();foreach($q in $pc){if((Same $q.Target.Internal $drv) -and $q.TargetFieldId -eq $hRec){$g=$q.Source.Internal;$f=$q.SourceFieldId;foreach($w in $pc){if((Same $w.Target.Internal $g) -and $w.TargetFieldId -eq $f -and (Kn $w.Source.Internal) -eq 'TimelineEntityData'){$t+=$w.Source.Internal}}}};if($t.Count -ne 1){throw "tube timelines $($t.Count)"};return $t[0]}
$tlL=Tl-Of $gf;$tlR=Tl-Of $rf;if(Same $tlL $tlR){throw 'one timeline'}
foreach($q in @($tlL,$kkA),@($tlR,$kkB)){if(!(Same $q[0].TimelineData.Internal.Children[0].Internal.LayerTracks[0].Internal $q[1])){throw 'timeline curve'};$q[0].EndTime=[single]0.56;if([Math]::Abs($q[0].EndTime-0.56) -gt 1e-6){throw 'kick length'}}
$kc=$vehicle.RootObject.EventConnections;$own1=@();$old1=@()
for($k=0;$k -lt $kc.Count;$k++){$q=$kc[$k];if((Kn $q.Source.Internal) -ne 'WeaponComponentData'){continue};if(Same $q.Target.Internal $tlR){$own1+=$k};if(Same $q.Target.Internal $tlL){$old1+=$k}}
if($own1.Count -ne 4 -or $old1.Count -ne 2){throw "kick events $($own1.Count) $($old1.Count)"}
$fr=[FrostySdk.Ebx.PointerRef]::new([object]$fabRef);$n=0
foreach($k in $own1){$q=$kc[$k];if($q.TargetEvent.Id -ne @(1754534518,2089460481)[$n%2]){throw 'kick event order'};$left=$n -ge 2;$q.Source=$fr;$q.SourceEvent.Id=(Get-Id32 $(if($left){'ZSU37KickL'}else{'ZSU37KickR'}));if($left){$q.Target=[FrostySdk.Ebx.PointerRef]::new([object]$tlL)};$kc[$k]=$q;$n++}
for($k=$old1.Count-1;$k -ge 0;$k--){$kc.RemoveAt($old1[$k])}
$n=0;foreach($q in $kc){if((Same $q.Source.Internal $fabRef) -and ((Same $q.Target.Internal $tlL) -or (Same $q.Target.Internal $tlR))){"kick $($q.SourceEvent.Id) -> $(if(Same $q.Target.Internal $tlL){'left'}else{'right'}) $($q.TargetEvent.Id) $($q.TargetType)";$n++}};if($n -ne 4){throw "kick wiring $n"}
# v0.24 hang the twelve wheel parts on the axles and feed them the spin transform
$par=@{};$rh=[Runtime.CompilerServices.RuntimeHelpers]
foreach($obj in $vehicle.Objects){try{$list=$obj.Components}catch{continue};if(!$list){continue};foreach($c9 in $list){if($c9.Type.ToString() -eq 'Internal'){$par[$rh::GetHashCode($c9.Internal)]=$obj}}}
# both track speeds must reach the prefab on the expected side
$seen=0
foreach($q in $pc){if((Same $q.Target.Internal $fabRef) -and $q.TargetFieldId -in -1173920298,1755597997){
 $x9=$q.Source.Internal.Transform.trans.x;if($q.Source.Internal.GetType().Name -ne 'TrackComponentData' -or $q.SourceFieldId -ne (Get-Id32 'Speed') -or [Math]::Sign($x9) -ne $(if($q.TargetFieldId -eq -1173920298){1}else{-1})){throw 'track speed source'};$seen++}}
if($seen -ne 2){throw "track speeds $seen"}
$spin=0;$bones=@{}
foreach($obj in $vehicle.Objects){
 try{if($obj.GetType().Name -ne 'PartComponentData'){continue};$ix=[int]$obj.HealthStates[0].Internal.PartIndex}catch{continue}
 if(!$wheelOut.ContainsKey($ix)){continue}
 $eu,$fn,$w=$wheelOut[$ix];$sum=0.0,0.0,0.0;$a9=$par[$rh::GetHashCode($obj)]
 while($a9){
  $tf=$a9.Transform;if($tf){
   if([Math]::Abs($tf.right.x-1) -gt 1e-4 -or [Math]::Abs($tf.up.y-1) -gt 1e-4 -or [Math]::Abs($tf.forward.z-1) -gt 1e-4){throw "rotated parent of $ix"}
   $sum[0]+=$tf.trans.x;$sum[1]+=$tf.trans.y;$sum[2]+=$tf.trans.z}
  if($a9.GetType().Name -eq 'BoneComponentData'){$bones[$rh::GetHashCode($a9)]=$a9}
  $a9=$par[$rh::GetHashCode($a9)]
 }
 $k=0;foreach($cc in 'x','y','z'){$v9=[single]($w[$k+1]-$sum[$k]);$eu.Trans.$cc=[single]($v9*$kz);$obj.Transform.trans.$cc=$v9;$k++}
 $tq=@($am.GetEbx($name).RootObject.PropertyConnections|?{$_.TargetFieldId -eq $fX -and $_.Source.Internal.GetType().Name -eq 'LogicPrefabReferenceObjectData' -and $_.Target.Internal.GetType().Name -eq 'PartComponentData'})[0]
 if($tq.Flags -ne 2){throw 'spin template'}
 $tq.Source=[FrostySdk.Ebx.PointerRef]::new([object]$fabRef);$tq.Target=[FrostySdk.Ebx.PointerRef]::new([object]$obj);$tq.SourceFieldId=(Get-Id32 $fn);$pc.Add($tq);$spin++
 "wheel part $ix local {0:n3} {1:n3} {2:n3}" -f $eu.Trans.x,$eu.Trans.y,$eu.Trans.z
}
$still=0
for($k=$pc.Count-1;$k -ge 0;$k--){$q=$pc[$k];if($q.TargetFieldId -eq $fX -and $q.Target.Type.ToString() -eq 'Internal' -and $bones.ContainsKey($rh::GetHashCode($q.Target.Internal))){$pc.RemoveAt($k);$still++}}
$old9=0
for($k=$pc.Count-1;$k -ge 0;$k--){$q=$pc[$k];if($q.TargetFieldId -ne $fX -or $q.Target.Internal.GetType().Name -ne 'PartComponentData' -or (Same $q.Source.Internal $fabRef)){continue}
 $z=[int]$q.Target.Internal.HealthStates[0].Internal.PartIndex
 if($wheelOut.ContainsKey($z)){"old driver on $z $($q.Source.Internal.GetType().Name)";if($z -notin 53,54){throw "second driver on $z"};$pc.RemoveAt($k);$old9++}}
if($old9 -ne 2){throw "old drivers $old9"}
"spinning wheels=$spin bones=$($bones.Count) stilled=$still"
if($spin -ne 16 -or $still -ne 8){throw 'wheel wiring'}
# v0.27 an object only listens to property connections when bit 27 (client) or 28 (server) of Flags is set; holds for every stock vehicle
$lit=0;foreach($q in $pc){if((Same $q.Source.Internal $fabRef) -and $q.TargetFieldId -eq $fX){$o=$q.Target.Internal;if($o.GetType().Name -ne 'PartComponentData'){throw 'spin target'};$o.Flags=[uint32]($o.Flags -bor 0x08000000);$lit++}}
$deaf=0;foreach($set in @($pc,$sfab.RootObject.PropertyConnections)){foreach($q in $set){if($q.Target.Type.ToString() -ne 'Internal'){continue};$o=$q.Target.Internal;$g9=$null;try{$g9=$o.Flags}catch{};if($g9 -isnot [uint32]){continue};if(($g9 -band 0x18000000) -eq 0){"DEAF $($o.GetType().Name) $('{0:x8}' -f $q.TargetFieldId)";$deaf++}}}
"listening wheels=$lit deaf=$deaf"
if($lit -ne 16 -or $deaf){throw 'deaf targets'}
Add-NewAsset $sfab @($bid)
$entity.ControllableType=$newName
$balance=Get-Content "$dir\balance.json" -Raw|ConvertFrom-Json
foreach($zone in 'Front','Rear','Left','Right'){$entity."$($zone)HealthZone".MaxHealth=$balance.health}
$entity.LowHealthThreshold=$balance.low
$entity.DisabledDamageThreshold=$balance.disabled
$entity.ClearDisabledDamageThreshold=$balance.recovery
$entity.PreDestructionDamageThreshold=$balance.health
