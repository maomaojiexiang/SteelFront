# hull damage zones: front / side / tail
# v0.58 hull damage: front and side are separate zones, a broken side hands over to a second zone with +50%, the tail zone breaks the engine
& {
$ec=$vehicle.RootObject.EventConnections;$lc=$vehicle.RootObject.LinkConnections;$ppc=$vehicle.RootObject.PropertyConnections
$idParts=[int](Get-Id32 'Parts');$idDes=[int](Get-Id32 'OnDestroyed');$idBrk=[int](Get-Id32 'Break');$idRep=Hx 0xfb22e612L;$idRst=Hx 0x0b87b712L;$idOn0=[int](Get-Id32 'OnHealthState0');$idTrf=[int](Get-Id32 'Transform')
Add-Type 'public static class KnZ{public static string Of(object o){return o==null?"":o.GetType().Name;}}'
function SmZ($a,$b){[object]::ReferenceEquals($a,$b)}
function RpZ($o){[FrostySdk.Ebx.PointerRef]::new([object]$o)}
$zone=@{};$comp=@{}
foreach($q in $lc){$a=$q.Source.Internal;if([int]$q.SourceFieldId -eq $idParts -and [KnZ]::Of($a) -eq 'AngleDamageEntityData'){$o=$q.Target.Internal;$ix=[int]$o.HealthStates[0].Internal.PartIndex;$zone[$ix]=$a;$comp[$ix]=$o}}
$hull=$zone[37];$tur=$zone[31];$eng=$zone[39];$trR=$zone[57];$trL=$zone[58];$tail=$zone[55];$pA=$comp[9];$pB=$comp[4];$pH=$comp[37]
foreach($o in $hull,$tur,$eng,$trR,$trL,$tail,$pA,$pB,$pH){if(!$o){throw 'damage zones'}};if(!(SmZ $zone[9] $hull) -or !(SmZ $zone[4] $hull)){throw 'spare parts'}
# curves: same shape as stock (glancing hits do less), the full value is reached from 75 degrees on. 1.0 = 200 damage from the assault anti tank grenade on heavy armour
$cd='Gameplay/Vehicles/common/angleDamage/';$cv=@{}
foreach($z in @('Front','DamageCurve_Vehicle_NoPartDamage',0.8),@('Side','DamageCurve_Vehicle_NoPartDamage',1.28),@('SideBroken','DamageCurve_Vehicle_NoPartDamage',1.92),@('Rear','DamageCurve_Vehicle_NoPartDamage',1.6),@('Turret','DamageCurve_Vehicle_Constant080_NoRicochet',1.0),@('Tail','DamageCurve_Vehicle_Constant080_NoRicochet',2.4),@('NoPart','DamageCurve_Parts_NoDamage',0.0),@('NoVeh','DamageCurve_Vehicle_Constant080_NoRicochet',0.0)){
 $eb=Copy-Ebx ($cd+$z[1]) ('Gameplay/Vehicles/Custom_IVF1/Damage/IVF1_'+$z[0]);$mc=$eb.RootObject.Data.Internal;$pts=$mc.Curve.Internal.Points;$say=@()
 for($k=0;$k -lt $pts.Count;$k++){$w=[TreeIx]::Dup($pts[$k]);$y=if($pts.Count -eq 6){[Math]::Min(1.0,[double]$w.Y/1.1)*$z[2]}else{[double]$z[2]};[Ry]::Set($w,'Y',[single]$y);$pts[$k]=$w;if([Math]::Abs($pts[$k].Y-$y) -gt 0.0001){throw 'curve point'};$say+="$($pts[$k].X):$([Math]::Round($pts[$k].Y,3))"}
 Add-NewAsset $eb @($bid);$rf=[FrostySdk.IO.EbxImportReference]::new();$rf.FileGuid=$eb.FileGuid;$rf.ClassGuid=$mc.GetInstanceGuid().ExportedGuid;$cv[$z[0]]=@($rf,$mc.GetInstanceGuid().ExportedGuid,$eb.RootInstanceGuid);"curve $($z[0]) $($say -join ' ')"}
# which object of the asset do the stock references name
$stk=$hull.DamageModifierCurveVehicle.External;$sa=$am.GetEbx($am.GetEbxEntry($stk.FileGuid).Name);$useRoot=$stk.ClassGuid -eq $sa.RootInstanceGuid;if(!$useRoot -and $stk.ClassGuid -ne $sa.RootObject.Data.Internal.GetInstanceGuid().ExportedGuid){throw 'curve reference kind'};"curve reference root $useRoot"
function CvZ($n){$r=$cv[$n][0];if($useRoot){$r.ClassGuid=$cv[$n][2]};[FrostySdk.Ebx.PointerRef]::new($r)}
# heavy tank armour instead of the light tank one
$hm=$null;foreach($o in $am.GetEbx('Gameplay/Vehicles/GER_A7V/GER_A7V').Objects){if([KnZ]::Of($o) -eq 'AngleDamageEntityData'){$hm=$o.MaterialPair;break}};if(('{0:x8}' -f [uint32]$hm.Packed) -ne 'c5188000'){throw 'heavy armour'}
foreach($o in $hull,$tur,$eng,$trR,$trL,$tail){$o.MaterialPair=[TreeIx]::Dup($hm)}
# the armour class that really counts is the one of the whole vehicle
$hv=$am.GetEbx('Gameplay/Vehicles/GER_A7V/GER_A7V').RootObject.Object.Internal.MaterialPair;if(('{0:x8}' -f [uint32]$hv.Packed) -ne '18188020' -or ('{0:x8}' -f [uint32]$entity.MaterialPair.Packed) -ne '19198020'){throw 'vehicle armour'};$entity.MaterialPair=[TreeIx]::Dup($hv);"vehicle armour $('{0:x8}' -f [uint32]$entity.MaterialPair.Packed)";if($entity.MaterialPair.Packed -ne $hv.Packed){throw 'vehicle armour write'}
$hull.DamageModifierCurveVehicle=CvZ 'Front';$eng.DamageModifierCurveVehicle=CvZ 'Rear';$trR.DamageModifierCurveVehicle=CvZ 'Side';$trL.DamageModifierCurveVehicle=CvZ 'Side';$tur.DamageModifierCurveVehicle=CvZ 'Turret';$tail.DamageModifierCurveVehicle=CvZ 'Tail'
$tp_a=$am.GetEbxEntry($tail.DamageModifierCurve.External.FileGuid).Name;$tp_b=$am.GetEbxEntry($tur.DamageModifierCurve.External.FileGuid).Name;if($tp_a -notlike '*/DamageCurve_Parts_AlwaysDamage' -or $tp_b -notlike '*/DamageCurve_Parts_75degrees'){throw "turret part curve $tp_a $tp_b"}
$tur.DamageModifierCurve=[FrostySdk.Ebx.PointerRef]::new($tail.DamageModifierCurve.External);if($am.GetEbxEntry($tur.DamageModifierCurve.External.FileGuid).Name -ne $tp_a){throw 'turret part curve set'};"turret part curve $($tp_b.Split('/')[-1]) -> $($tp_a.Split('/')[-1])"
$was=$entity.Components.Count;$new=@();$k=0
foreach($z in 'Side','SideBroken'){$k++;$o=[TreeIx]::Dup($hull);$o.MaterialPair=[TreeIx]::Dup($hm);$o.MaxHealth=[single]$(if($k -eq 1){550}else{1000});$o.DamageModifierCurveVehicle=CvZ $z;if($k -eq 2){$o.DamageModifierCurve=CvZ 'NoPart'}
 $o.SetInstanceGuid([FrostySdk.Ebx.AssetClassGuid]::new([guid]::NewGuid(),-1));$o.Flags=[uint32]($hull.Flags-104729*$k);$vehicle.AddObject($o,$false);$entity.Components.Add((RpZ $o));$new+=$o}
$s1=$new[0];$s2=$new[1]
# the two spare hull parts (no geometry on the tiger) carry the side shapes
$res=[IO.File]::ReadAllBytes("$dir\converted\collision86.hkres")
foreach($z in @($pA,38,10,38),@($pB,4,30,30)){$o=$z[0]
 for($j=0;$j -lt 2;$j++){$h=$o.HealthStates[$j].Internal;$h.PartIndex=[uint32]$z[1+$j];$h.Health=[single]$(if($j){0}else{1e18})}
 $o.PartLinks.Clear();$o.IsSupported=$true;$o.IsFragile=$false
 $m=[TreeIx]::Dup($pH.Transform);$v=[TreeIx]::Dup($pH.Transform.trans);$v.x=[BitConverter]::ToSingle($res,80+16*$z[3]);$v.y=[BitConverter]::ToSingle($res,84+16*$z[3]);$v.z=[BitConverter]::ToSingle($res,88+16*$z[3]);$m.trans=$v;$o.Transform=$m;"side part $($z[1])/$($z[2]) at $($o.Transform.trans.x) $($o.Transform.trans.y) $($o.Transform.trans.z)"}
if(!(SmZ $pH.Transform $pA.Transform) -and [Math]::Abs($pA.Transform.trans.y-$pH.Transform.trans.y) -gt 0.001){throw 'side pivot'}
while($pH.PartLinks.Count -gt 1){$pH.PartLinks.RemoveAt(0)}
# parts follow their own zone
$mv=0;foreach($q in $lc){if((SmZ $q.Source.Internal $hull) -and [int]$q.SourceFieldId -eq $idParts){if(SmZ $q.Target.Internal $pA){$q.Source=RpZ $s1;$mv++}elseif(SmZ $q.Target.Internal $pB){$q.Source=RpZ $s2;$mv++}}};if($mv -ne 2){throw "part links $mv"}
# links of the hull zone, repeated for both side zones
$cnt=@{P=0;L=0;In=0;Dmg=0;Sw=0;Del=0}
foreach($q in @($ppc|%{$_})){if(SmZ $q.Target.Internal $hull){foreach($o in $s1,$s2){$n=[TreeIx]::Dup($q);$n.Target=RpZ $o;$ppc.Add($n);$cnt.P++}};if(SmZ $q.Source.Internal $hull){throw 'hull output'}}
foreach($q in @($lc|%{$_})){if(SmZ $q.Target.Internal $hull){foreach($o in $s1,$s2){$n=[TreeIx]::Dup($q);$n.Target=RpZ $o;$lc.Add($n);$cnt.L++}}}
foreach($q in @($ec|%{$_})){$sid=[int][Ry]::Get($q.SourceEvent,'Id')
 if(SmZ $q.Target.Internal $hull){foreach($o in $s1,$s2){$n=[TreeIx]::Dup($q);$n.Target=RpZ $o;$ec.Add($n);$cnt.In++}}
 if(SmZ $q.Source.Internal $hull){
  if(SmZ $q.Target.Internal $pH){if($sid -ne $idDes -and $sid -ne $idRep){throw 'part switch'};foreach($o in $pA,$pB){$n=[TreeIx]::Dup($q);$n.Source=RpZ $s1;$n.Target=RpZ $o;$ec.Add($n);$cnt.Sw++}}
  else{foreach($o in $s1,$s2){$n=[TreeIx]::Dup($q);$n.Source=RpZ $o;$ec.Add($n);$cnt.Dmg++}}}
 # whatever repairs the turret for good repairs the sides too
 if((SmZ $q.Target.Internal $tur) -and [KnZ]::Of($q.Source.Internal) -eq 'LogicPrefabReferenceObjectData'){foreach($o in $s1,$s2){$n=[TreeIx]::Dup($q);$n.Target=RpZ $o;$ec.Add($n);$cnt.In++}}}
for($k=$ec.Count-1;$k -ge 0;$k--){$q=$ec[$k];if((SmZ $q.Source.Internal $pH) -and ((SmZ $q.Target.Internal $pA) -or (SmZ $q.Target.Internal $pB))){if([int][Ry]::Get($q.SourceEvent,'Id') -ne $idOn0){throw 'old hatch event'};$ec.RemoveAt($k);$cnt.Del++}}
for($k=$ppc.Count-1;$k -ge 0;$k--){$q=$ppc[$k];if(((SmZ $q.Target.Internal $pA) -or (SmZ $q.Target.Internal $pB)) -and [int]$q.TargetFieldId -eq $idTrf){$ppc.RemoveAt($k);$cnt.Del++}}
"side wiring P$($cnt.P) L$($cnt.L) In$($cnt.In) Dmg$($cnt.Dmg) Sw$($cnt.Sw) Del$($cnt.Del)";if("$($cnt.P),$($cnt.L),$($cnt.In),$($cnt.Dmg),$($cnt.Sw),$($cnt.Del)" -ne '2,2,4,4,4,4'){throw 'side wiring'}
# tail broken -> engine broken; engine repaired in whatever way -> tail whole again
$tb=@($ec|?{(SmZ $_.Target.Internal $eng) -and [int][Ry]::Get($_.TargetEvent,'Id') -eq $idBrk -and [KnZ]::Of($_.Source.Internal) -eq 'VehicleEntityData'});$tr=@($ec|?{(SmZ $_.Target.Internal $eng) -and [int][Ry]::Get($_.TargetEvent,'Id') -eq $idRst -and [KnZ]::Of($_.Source.Internal) -eq 'VehicleEntityData'});$td=@($ec|?{(SmZ $_.Source.Internal $tail) -and [int][Ry]::Get($_.SourceEvent,'Id') -eq $idDes});$te=@($ec|?{(SmZ $_.Source.Internal $eng) -and [int][Ry]::Get($_.SourceEvent,'Id') -eq $idRep})
if($tb.Count -ne 1 -or $tr.Count -ne 1 -or $td.Count -lt 1 -or $te.Count -lt 1){throw "tail templates $($tb.Count) $($tr.Count) $($td.Count) $($te.Count)"}
$n=[TreeIx]::Dup($tb[0]);$n.Source=RpZ $tail;$n.SourceEvent=$td[0].SourceEvent;$ec.Add($n);$n=[TreeIx]::Dup($tr[0]);$n.Source=RpZ $eng;$n.SourceEvent=$te[0].SourceEvent;$n.Target=RpZ $tail;$ec.Add($n)
if([int][Ry]::Get($ec[$ec.Count-2].SourceEvent,'Id') -ne $idDes -or [int][Ry]::Get($ec[$ec.Count-1].SourceEvent,'Id') -ne $idRep -or "$($ec[$ec.Count-1].TargetType)" -ne 'EventConnectionTargetType_Server'){throw 'tail events'}
if($entity.Components.Count -ne $was+2){throw 'zone count'};"damage zones done +2"
}

# Breakable Schuerzen & Turret Cages (8 independent parts: 5,14,9,16,25,26 hull; 13,15 turret)
# Case 2: tank cannon shots deal full Side/Turret damage to vehicle; skirts break at 120 HP with VFX & debris and disappear (4294967295)
& {
function Copy-EbxObj($src){
  $n=[Activator]::CreateInstance($src.GetType())
  foreach($p in $src.GetType().GetProperties()){
    if($p.CanWrite -and $p.GetIndexParameters().Length -eq 0){
      $v=$p.GetValue($src,$null)
      if($v -is [System.Collections.IList] -and -not ($v -is [array])){
        $nl=[Activator]::CreateInstance($v.GetType());foreach($item in $v){$nl.Add($item)};$v=$nl
      }
      $p.SetValue($n,$v,$null)
    }
  }
  $n.SetInstanceGuid([FrostySdk.Ebx.AssetClassGuid]::new([guid]::NewGuid(),-1))
  $vehicle.AddObject($n,$false)
  return $n
}
function Copy-LT($src){
  $lt=[Activator]::CreateInstance($src.GetType())
  foreach($ax in 'right','up','forward','trans'){
    $v=[Activator]::CreateInstance($src.$ax.GetType())
    foreach($c in 'x','y','z'){$v.$c=[single]$src.$ax.$c}
    $lt.$ax=$v
  }
  return $lt
}
function U32([int]$x){[BitConverter]::ToUInt32([BitConverter]::GetBytes($x),0)}

$bp=$vehicle.RootObject
$usedFlags=[Collections.Generic.HashSet[uint32]]::new()
foreach($o in @($vehicle.Objects)){
  try{$fl=[uint32]$o.Flags;$null=$usedFlags.Add($fl)}catch{}
}
function Next-UniqueFlag([uint32]$baseFlag){
  $hi=$baseFlag -band [uint32]0xff000000L
  $lo=$baseFlag -band [uint32]0x00ffffffL
  for($i=0;$i -lt 512;$i++){
    $lo=($lo + 0x01000000L - 104729L) -band [uint32]0x00ffffffL
    $cand=[uint32]($hi -bor $lo)
    if(!$usedFlags.Contains($cand)){$null=$usedFlags.Add($cand);return $cand}
  }
  throw 'no unique flag'
}

$partMap=@{};$part44=$null;$part38=$null;$part37=$null;$part29=$null;$chassis=$null
$fxTpl=$null;$debTpl=$null
foreach($o in @($vehicle.Objects)){
  try{
    if([KnZ]::Of($o) -eq 'ChassisComponentData'){$chassis=$o}
    if($o -is [FrostySdk.Ebx.PartComponentData]){
      $p0=[int]$o.HealthStates[0].Internal.PartIndex
      if($p0 -in 13,15,25){$partMap[$p0]=$o}
      if($p0 -eq 44){$part44=$o}
      if($p0 -eq 38){$part38=$o}
      if($p0 -eq 37){$part37=$o}
      if($p0 -eq 29){$part29=$o}
      if($p0 -eq 39 -and $o.HealthStates.Count -gt 1){
        foreach($x in $o.HealthStates[1].Internal.Objects){
          $xi=$x.Internal
          if($xi -is [FrostySdk.Ebx.EffectReferenceObjectData] -and $am.GetEbxEntry($xi.Blueprint.External.FileGuid).Name -like '*FX_PartDest_MarkV_BodySide*'){$fxTpl=$xi}
          if($xi -is [FrostySdk.Ebx.ObjectReferenceObjectData] -and $am.GetEbxEntry($xi.Blueprint.External.FileGuid).Name -like '*VehicleDebris_01*'){$debTpl=$xi}
        }
      }
    }
  }catch{}
}
if(!$chassis -or !$part44 -or !$part38 -or !$part37 -or !$part29 -or !$fxTpl -or !$debTpl){throw 'missing skirt templates'}
foreach($k in 13,15,25){if(!$partMap[$k]){throw "missing part $k"}}

# Locate Side AD (linked to Part 38) and Turret AD (linked to Part 29), plus Link/Event templates
$adSide=$null;$adTurret=$null;$lcTpl=$null;$ecDestTpl=$null;$ecRepTpl=$null
foreach($lc in $bp.LinkConnections){
  if($lc.Source.Internal -is [FrostySdk.Ebx.AngleDamageEntityData]){
    if([object]::ReferenceEquals($lc.Target.Internal,$part38)){$adSide=$lc.Source.Internal;$lcTpl=$lc}
    if([object]::ReferenceEquals($lc.Target.Internal,$part29)){$adTurret=$lc.Source.Internal}
  }
}
foreach($ec in $bp.EventConnections){
  if([object]::ReferenceEquals($ec.Source.Internal,$adTurret) -and [object]::ReferenceEquals($ec.Target.Internal,$part29)){
    $se=U32 $ec.SourceEvent.Id
    if($se -eq 0xa96f26e7L){$ecDestTpl=$ec}
    if($se -eq 0xfb22e612L){$ecRepTpl=$ec}
  }
}
if(!$adSide -or !$adTurret -or !$lcTpl -or !$ecDestTpl -or !$ecRepTpl){throw 'missing AD link/event templates'}
$caAsset=$am.GetEbx('Gameplay/Vehicles/common/angleDamage/DamageCurve_Parts_AlwaysDamage')
if(!$caAsset){throw 'missing AlwaysDamage curve'}
$caImp=[FrostySdk.IO.EbxImportReference]::new()
$caImp.FileGuid=$caAsset.FileGuid
$caImp.ClassGuid=$caAsset.RootObject.Data.Internal.GetInstanceGuid().ExportedGuid
$nvAsset=$am.GetEbx('Gameplay/Vehicles/Custom_IVF1/Damage/IVF1_NoVeh')
if(!$nvAsset){throw 'missing IVF1_NoVeh curve'}
$nvImp=[FrostySdk.IO.EbxImportReference]::new()
$nvImp.FileGuid=$nvAsset.FileGuid
$nvImp.ClassGuid=$nvAsset.RootObject.Data.Internal.GetInstanceGuid().ExportedGuid

# Snapshot AD incoming/outgoing vehicle wiring for Side & Turret AD BEFORE adding skirt ADs
$adWiring=@{}
foreach($srcAd in $adSide,$adTurret){
  $adWiring[$srcAd]=@{
    PC=@($bp.PropertyConnections|?{[object]::ReferenceEquals($_.Target.Internal,$srcAd)})
    LC=@($bp.LinkConnections|?{[object]::ReferenceEquals($_.Target.Internal,$srcAd)})
    InEC=@($bp.EventConnections|?{[object]::ReferenceEquals($_.Target.Internal,$srcAd)})
    OutDmgEC=@($bp.EventConnections|?{[object]::ReferenceEquals($_.Source.Internal,$srcAd) -and (U32 $_.SourceEvent.Id) -eq 0x635170efL})
  }
}

# Strip old FT-17 hatch/door connections touching Part 13,15,25 and detach PartLinks on 29/37
$stripSet=@{};foreach($v in $partMap.Values){$stripSet[$v]=$true}
foreach($list in @($bp.EventConnections,$bp.PropertyConnections,$bp.LinkConnections)){
  for($k=$list.Count-1;$k -ge 0;$k--){
    $s=$list[$k].Source.Internal;$t=$list[$k].Target.Internal
    if(($s -and $stripSet.ContainsKey($s)) -or ($t -and $stripSet.ContainsKey($t))){$list.RemoveAt($k)}
  }
}
$part29.PartLinks.Clear()
$part37.PartLinks.Clear()

# Create 5 cloned hull skirt parts (5,14,9,16,26) at END of $chassis.Components so existing PartIndices never shift!
$beforeSkirt=[TreeIx]::All($entity)
foreach($np in 5,14,9,16,26){
  $cp=Copy-EbxObj $partMap[25]
  $cp.Flags=Next-UniqueFlag ([uint32]$partMap[25].Flags)
  $partMap[$np]=$cp
  $chassis.Components.Add([FrostySdk.Ebx.PointerRef]::new([object]$cp))
}
$afterSkirt=[TreeIx]::All($entity)
$mvSkirt=[TreeIx]::Moved($beforeSkirt,$afterSkirt,'PartComponentData')
if($mvSkirt -ne 0){throw "skirt tree moved $mvSkirt existing parts"}

# Scaled (0.86x) local FX offsets relative to Part 44 (hull) and Part 29 (turret)
$skirts=@(
  @{p=5;  hull=$true;  fx=@(1.31, 0.23, 1.62)},
  @{p=14; hull=$true;  fx=@(1.31, 0.22, 0.07)},
  @{p=9;  hull=$true;  fx=@(1.31, 0.22,-1.35)},
  @{p=16; hull=$true;  fx=@(-1.31,0.23, 1.62)},
  @{p=25; hull=$true;  fx=@(-1.31,0.22, 0.07)},
  @{p=26; hull=$true;  fx=@(-1.31,0.22,-1.35)},
  @{p=13; hull=$false; fx=@(0.95, 0.34,-0.25)},
  @{p=15; hull=$false; fx=@(-0.86,0.34,-0.25)}
)

$hs0Tpl=$partMap[25].HealthStates[0].Internal
$hs1Tpl=$part29.HealthStates[1].Internal
$rem=0
foreach($sk in $skirts){
  $pix=[int]$sk.p
  $pt=$partMap[$pix]
  $pt.PartLinks.Clear()
  $pt.IsSupported=$true
  $pt.IsFragile=$false
  $pt.IsNetworkable=$true
  $pt.AffectsBoundingBox=$false
  $pt.AnimatePhysics=$false

  $lt=Copy-LT $part44.Transform
  if(-not $sk.hull){$lt.trans.x=0;$lt.trans.y=0;$lt.trans.z=0}
  $pt.Transform=$lt

  $h0=Copy-EbxObj $hs0Tpl
  $h0.PartIndex=[uint32]$pix
  $h0.Health=[single]100
  $h0.PhysicsEnabled=$true
  $h0.CanSupportOtherParts=$false
  $h0.Objects.Clear()

  $h1=Copy-EbxObj $hs1Tpl
  $h1.PartIndex=[uint32]4294967295
  $h1.Health=[single]0
  $h1.PhysicsEnabled=$false
  $h1.CanSupportOtherParts=$false
  $h1.SpawnedBangerBlueprint=(New-Object FrostySdk.Ebx.PointerRef)
  $h1.Objects.Clear()

  $fx=Copy-EbxObj $fxTpl
  $ftf=Copy-LT $fxTpl.BlueprintTransform
  $ftf.trans.x=[single]$sk.fx[0];$ftf.trans.y=[single]$sk.fx[1];$ftf.trans.z=[single]$sk.fx[2]
  $fx.BlueprintTransform=$ftf
  $h1.Objects.Add([FrostySdk.Ebx.PointerRef]::new([object]$fx))

  $db=Copy-EbxObj $debTpl
  $dtf=Copy-LT $debTpl.BlueprintTransform
  $dtf.trans.x=[single]$sk.fx[0];$dtf.trans.y=[single]$sk.fx[1];$dtf.trans.z=[single]$sk.fx[2]
  $db.BlueprintTransform=$dtf
  $h1.Objects.Add([FrostySdk.Ebx.PointerRef]::new([object]$db))

  $pt.HealthStates.Clear()
  $pt.HealthStates.Add([FrostySdk.Ebx.PointerRef]::new([object]$h0))
  $pt.HealthStates.Add([FrostySdk.Ebx.PointerRef]::new([object]$h1))

  # Dedicated AngleDamageEntityData per skirt (Spaced armor: 50 HP independent pool, 0 direct vehicle damage)
  $adSrc=$(if($sk.hull){$adSide}else{$adTurret})
  $ad=Copy-EbxObj $adSrc
  $ad.Flags=Next-UniqueFlag ([uint32]$adSrc.Flags)
  $ad.MaxHealth=[single]50
  $ad.Invulnerable=$false
  $ad.RepairRateModifier=[single]1
  $ad.DamageModifierCurve=[FrostySdk.Ebx.PointerRef]::new($caImp)
  $ad.DamageModifierCurveVehicle=[FrostySdk.Ebx.PointerRef]::new($nvImp)
  $entity.Components.Add([FrostySdk.Ebx.PointerRef]::new([object]$ad))

  $lc=[TreeIx]::Dup($lcTpl)
  $lc.Source=[FrostySdk.Ebx.PointerRef]::new([object]$ad)
  $lc.Target=[FrostySdk.Ebx.PointerRef]::new([object]$pt)
  $bp.LinkConnections.Add($lc)

  foreach($et in $ecDestTpl,$ecRepTpl){
    $ec=[TreeIx]::Dup($et)
    $ec.Source=[FrostySdk.Ebx.PointerRef]::new([object]$ad)
    $ec.Target=[FrostySdk.Ebx.PointerRef]::new([object]$pt)
    $bp.EventConnections.Add($ec)
  }

  $w=$adWiring[$adSrc]
  foreach($q in $w.PC){$n=[TreeIx]::Dup($q);$n.Target=[FrostySdk.Ebx.PointerRef]::new([object]$ad);$bp.PropertyConnections.Add($n)}
  foreach($q in $w.LC){$n=[TreeIx]::Dup($q);$n.Target=[FrostySdk.Ebx.PointerRef]::new([object]$ad);$bp.LinkConnections.Add($n)}
  foreach($q in $w.InEC){$n=[TreeIx]::Dup($q);$n.Target=[FrostySdk.Ebx.PointerRef]::new([object]$ad);$bp.EventConnections.Add($n)}
  foreach($q in $w.OutDmgEC){$n=[TreeIx]::Dup($q);$n.Source=[FrostySdk.Ebx.PointerRef]::new([object]$ad);$bp.EventConnections.Add($n)}

  $rem++
}
"breakable skirts & turret cages wired: $rem parts (moved=$mvSkirt)"
}
