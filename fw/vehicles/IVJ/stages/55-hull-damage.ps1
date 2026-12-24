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
foreach($z in @('Front','DamageCurve_Vehicle_NoPartDamage',0.8),@('Side','DamageCurve_Vehicle_NoPartDamage',1.28),@('SideBroken','DamageCurve_Vehicle_NoPartDamage',1.92),@('Rear','DamageCurve_Vehicle_NoPartDamage',1.6),@('Turret','DamageCurve_Vehicle_Constant080_NoRicochet',1.0),@('Tail','DamageCurve_Vehicle_Constant080_NoRicochet',2.4),@('NoPart','DamageCurve_Parts_NoDamage',0.0)){
 $eb=Copy-Ebx ($cd+$z[1]) ('Gameplay/Vehicles/Custom_IVJ/Damage/IVJ_'+$z[0]);$mc=$eb.RootObject.Data.Internal;$pts=$mc.Curve.Internal.Points;$say=@()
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
# Clean FT-17 unused hatch links (13, 15, 25) & PartLinks on turret/hull matching IVF1 bare-steel layout
$stripMap=@{}
foreach($o in @($vehicle.Objects)){if([KnZ]::Of($o) -eq 'PartComponentData'){try{$ix=[int]$o.HealthStates[0].Internal.PartIndex;if($ix -in 13,15,25,29,37){$stripMap[$ix]=$o}}catch{}}}
$sIds=@{};foreach($ix in 13,15,25){if($stripMap[$ix]){$sIds[$stripMap[$ix]]=$true}}
foreach($lst in @($ec,$ppc,$lc)){for($k=$lst.Count-1;$k -ge 0;$k--){$s=$lst[$k].Source.Internal;$t=$lst[$k].Target.Internal;if(($s -and $sIds.ContainsKey($s)) -or ($t -and $sIds.ContainsKey($t))){$lst.RemoveAt($k)}}}
foreach($ix in 13,15,25){if($stripMap[$ix]){$stripMap[$ix].PartLinks.Clear();$stripMap[$ix].IsFragile=$false;$stripMap[$ix].IsSupported=$true}}
foreach($ix in 29,37){if($stripMap[$ix]){$stripMap[$ix].PartLinks.Clear()}}
}
