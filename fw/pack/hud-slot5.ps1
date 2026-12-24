# weapon bar gate for passive slot 5 weapons, once for the whole pack. Copy of vehicles\IVJ\stages\ivj-mine-hud.ps1 (same as T3457);
# the only difference is marked 'pack:'.
# v0.5709 slot 5 is a direct-fire gadget like the equipment rows: it must not take the selected highlight or
# the big number while one of the stance guns is in hand. The shared tiger slot 5 is a selectable stance weapon,
# so only let it win when neither the primary nor the secondary status is active.
& {
function ZuiP($o){[FrostySdk.Ebx.PointerRef]::new([object]$o)}
function ZuiN($i){'0x{0:x8}' -f [int]$i}
function ZuiLink($eb,$like,$s,$si,$t,$ti){
 $q=[TreeIx]::Dup($like);$q.Source=ZuiP $s;$q.SourceFieldId=[int]$si;$q.SourceField=ZuiN $si
 $q.Target=ZuiP $t;$q.TargetFieldId=[int]$ti;$q.TargetField=ZuiN $ti;$eb.RootObject.PropertyConnections.Add($q)
}
function ZuiOps($m,$code){
 $m.Assembly.FunctionCalls.Clear();$l=$m.Assembly.Instructions;$ty=$l[0].GetType();$et=$l[0].Code.GetType();$l.Clear()
 foreach($c in $code){$x=[Activator]::CreateInstance($ty);$x.Code=[Enum]::Parse($et,'MathOpCode_'+$c[0]);$x.Result=$c[1];$x.Param1=$c[2];$x.Param2=$c[3];$l.Add($x)}
}
function ZuiMathNew($eb,$tpl,$code){
 $m=$tpl;$m.SetInstanceGuid([FrostySdk.Ebx.AssetClassGuid]::new([guid]::NewGuid(),-1))
 try{$m.Flags=[uint32]($m.Flags+7919)}catch{}
 ZuiOps $m $code
 $eb.AddObject($m,$false);$eb.RootObject.Object.Internal.Components.Add((ZuiP $m));return $m
}
function ZuiSt($eb,$cat){
 $r=@($eb.Objects|?{$_.GetType().Name -eq 'BFUIVehicleSeatWeaponStatusInfoEntityData' -and "$($_.WeaponCategory)" -eq $cat})
 if($r.Count -ne 1){throw "ui status $cat $($r.Count)"};return $r[0]
}
$uiA=Get-Id32 'Slot5A';$uiB=Get-Id32 'Slot5B';$uiC=Get-Id32 'Slot5C';$uiD=Get-Id32 'Slot5D'
$uiO=Hx 0x0b87df4bL;$uiEx=Hx 0x6b7ccce7L;$uiAc=Hx 0x7dfe5451L
$n='UI/InGame/Hud/Widgets/VehicleStatusInfoWidget';$w=$am.GetEbx($n)
$P=ZuiSt $w 'ID_P_CAT_PRIMARY';$S=ZuiSt $w 'ID_P_CAT_SECONDARY';$T=ZuiSt $w 'ID_P_CAT_SLOT5'
$like=$null;$sel=$null;$nsel=0
foreach($q in $w.RootObject.PropertyConnections){
 if([object]::ReferenceEquals($q.Source.Internal,$T) -and [int]$q.SourceFieldId -eq [int]$uiEx -and [int]$q.TargetFieldId -eq [int]$uiA -and $q.Target.Internal.GetType().Name -eq 'MathEntityData'){
  # pack: the T-34-85 slot 4 test reads the same input but already has the third port; the counter's selector does not
  $zt=$q.Target.Internal;if(@($w.RootObject.PropertyConnections|?{[object]::ReferenceEquals($_.Target.Internal,$zt) -and [int]$_.TargetFieldId -eq [int]$uiC}).Count){continue}
  $like=$q;$sel=$zt;$nsel++}
}
if($nsel -ne 1){throw "slot5 selector $nsel"}
foreach($q in $w.RootObject.PropertyConnections){
 if([object]::ReferenceEquals($q.Target.Internal,$sel) -and ([int]$q.TargetFieldId -eq [int]$uiC -or [int]$q.TargetFieldId -eq [int]$uiD)){throw 'slot5 selector port'}
}
ZuiLink $w $like $P $uiAc $sel $uiC
ZuiLink $w $like $S $uiAc $sel $uiD
$selCode=@(@('InputB',0,$uiA,0),@('InputB',1,$uiB,0),@('InputB',2,$uiC,0),@('InputB',3,$uiD,0),@('AndB',0,0,1),@('NotB',2,2,0),@('NotB',3,3,0),@('AndB',0,0,2),@('AndB',0,0,3),@('Return',0,1,0))
ZuiOps $sel $selCode
$w.Update();$am.ModifyEbx($n,$w)
$n='UI/Ingame/Hud/Widgets/VehicleInventoryLayoutWidget';$w=$am.GetEbx($n)
$P=ZuiSt $w 'ID_P_CAT_PRIMARY';$S=ZuiSt $w 'ID_P_CAT_SECONDARY';$T=ZuiSt $w 'ID_P_CAT_SLOT5'
$slotField=Get-Id32 'Slot5IsActive';$like=$null;$nrow=0
foreach($q in $w.RootObject.PropertyConnections){
 if([object]::ReferenceEquals($q.Source.Internal,$T) -and [int]$q.SourceFieldId -eq [int]$uiAc -and [int]$q.TargetFieldId -eq [int]$slotField -and $q.Target.Internal.GetType().Name -eq 'UIElementWidgetReferenceEntityData'){$like=$q;$nrow++}
}
if($nrow -ne 1){throw "slot5 row active link $nrow"}
$f=$am.GetEbx($n);if([object]::ReferenceEquals($f.RootObject,$w.RootObject)){$f=$am.GetEbx($n,$true)}
if([object]::ReferenceEquals($f.RootObject,$w.RootObject)){throw 'fresh inventory widget'}
$mt=@($f.Objects|?{$_.GetType().Name -eq 'MathEntityData'});if($mt.Count -lt 1){throw 'math template'}
$rowCode=@(@('InputB',0,$uiA,0),@('InputB',1,$uiB,0),@('InputB',2,$uiC,0),@('NotB',1,1,0),@('NotB',2,2,0),@('AndB',0,0,1),@('AndB',0,0,2),@('Return',0,1,0))
$mrow=ZuiMathNew $w $mt[0] $rowCode
ZuiLink $w $like $T $uiAc $mrow $uiA
ZuiLink $w $like $P $uiAc $mrow $uiB
ZuiLink $w $like $S $uiAc $mrow $uiC
$like.Source=ZuiP $mrow;$like.SourceFieldId=[int]$uiO;$like.SourceField=ZuiN $uiO
# v0.5710 the passive slot 5 weapon is always active, so the primary loading bar gate follows the visible slot 5 row instead of the raw active flag
$zb1=$null;$zbn=0
foreach($q in $w.RootObject.PropertyConnections){
 if($q.Source.Internal.GetType().Name -eq 'MathEntityData' -and $q.Target.Internal.GetType().Name -eq 'UIElementWidgetReferenceEntityData' -and [int]$q.SourceFieldId -eq [int]$uiO -and [int]$q.TargetFieldId -eq [int](Hx 0x62ad32e2L)){$zb1=$q.Source.Internal;$zbn++}
}
if($zbn -ne 1){throw "primary reload bar math $zbn"}
$zbr=0
foreach($q in $w.RootObject.PropertyConnections){
 if([object]::ReferenceEquals($q.Target.Internal,$zb1) -and [object]::ReferenceEquals($q.Source.Internal,$T) -and [int]$q.SourceFieldId -eq [int]$uiAc){
  if([int]$q.TargetFieldId -ne [int]$uiC){throw 'primary reload bar input'}
  $q.Source=ZuiP $mrow;$q.SourceFieldId=[int]$uiO;$q.SourceField=ZuiN $uiO;$zbr++
 }
}
if($zbr -ne 1){throw "primary reload bar source $zbr"}
# interpose native OrEntityData gates (Out = OldOr || Slot5IsReloading) so VehicleInventoryLayoutWidget PropertyConnections stays strictly additive
function ZuiOrNew($eb,$tpl,$k){
 $o=[TreeIx]::Dup($tpl);$o.SetInstanceGuid([FrostySdk.Ebx.AssetClassGuid]::new([guid]::NewGuid(),-1))
 try{$o.Flags=[uint32]($o.Flags+7919*$k)}catch{}
 $eb.AddObject($o,$false);$eb.RootObject.Object.Internal.Components.Add((ZuiP $o));return $o
}
$uiIn1=Hx 0x0b87d373L;$uiIn2=Hx 0x0b87d370L
$veq=$like.Target.Internal
$ms5Rel=@($w.RootObject.PropertyConnections|?{[object]::ReferenceEquals($_.Target.Internal,$veq) -and [int]$_.TargetFieldId -eq [int](Get-Id32 'Slot5IsReloading') -and $_.Source.Internal.GetType().Name -eq 'MathEntityData'})
if($ms5Rel.Count -ne 1){throw "slot5 reload math $($ms5Rel.Count)"}
$ms5=$ms5Rel[0].Source.Internal
$orRowRel=@($w.RootObject.PropertyConnections|?{[object]::ReferenceEquals($_.Target.Internal,$veq) -and [int]$_.TargetFieldId -eq [int](Hx 0xc3809264L) -and $_.Source.Internal.GetType().Name -eq 'OrEntityData'})
if($orRowRel.Count -ne 1){throw "eq show or $($orRowRel.Count)"}
$orRowSrc=$orRowRel[0].Source.Internal
$eqInputs=@($w.RootObject.PropertyConnections|?{[object]::ReferenceEquals($_.Target.Internal,$orRowSrc) -and $_.Source.Internal.GetType().Name -ne 'InterfaceDescriptorData'}|%{$_.Source.Internal})
if($eqInputs.Count -ne 2){throw "eq inputs $($eqInputs.Count)"}
$orStepCands=@($w.Objects|?{$_.GetType().Name -eq 'OrEntityData' -and ![object]::ReferenceEquals($_,$orRowSrc)}|?{
 $cand=$_
 $ins=@($w.RootObject.PropertyConnections|?{[object]::ReferenceEquals($_.Target.Internal,$cand) -and $_.Source.Internal.GetType().Name -ne 'InterfaceDescriptorData'}|%{$_.Source.Internal})
 $ins.Count -eq 2 -and (([object]::ReferenceEquals($ins[0],$eqInputs[0]) -and [object]::ReferenceEquals($ins[1],$eqInputs[1])) -or ([object]::ReferenceEquals($ins[0],$eqInputs[1]) -and [object]::ReferenceEquals($ins[1],$eqInputs[0])))
})
$list=@($w.Objects|?{$_.GetType().Name -eq 'BFUILayoutGenericListEntityData'});if($list.Count -ne 1){throw "ui list $($list.Count)"}
$bfsQ=New-Object Collections.Queue;$reach=New-Object Collections.Generic.HashSet[object]
foreach($c in $w.RootObject.PropertyConnections){if([object]::ReferenceEquals($c.Target.Internal,$list[0]) -and [int]$c.TargetFieldId -eq [int](Hx 0x5d69f0c4L) -and $c.Source.Internal){if($reach.Add($c.Source.Internal)){$bfsQ.Enqueue($c.Source.Internal)}}}
while($bfsQ.Count -gt 0){$cur=$bfsQ.Dequeue();foreach($c in $w.RootObject.PropertyConnections){if([object]::ReferenceEquals($c.Target.Internal,$cur) -and $c.Source.Internal){if($reach.Add($c.Source.Internal)){$bfsQ.Enqueue($c.Source.Internal)}}}}
$orStepCands=@($orStepCands|?{$reach.Contains($_)})
if($orStepCands.Count -ne 1){throw "eq step or $($orStepCands.Count)"}
$orStepSrc=$orStepCands[0]
$likeLogic=@($w.RootObject.PropertyConnections|?{[object]::ReferenceEquals($_.Source.Internal,$orStepSrc) -and [int]$_.Flags -eq 2})
if($likeLogic.Count -ne 1){throw "eq step out $($likeLogic.Count)"}
$orStep=ZuiOrNew $w $orStepSrc 1
ZuiLink $w $likeLogic[0] $orStepSrc $uiO $orStep $uiIn1
ZuiLink $w $likeLogic[0] $ms5 $uiO $orStep $uiIn2
$likeLogic[0].Source=ZuiP $orStep
$orRowOuts=@($w.RootObject.PropertyConnections|?{[object]::ReferenceEquals($_.Source.Internal,$orRowSrc)})
if($orRowOuts.Count -ne 2){throw "eq row out $($orRowOuts.Count)"}
$orRow=ZuiOrNew $w $orRowSrc 2
ZuiLink $w $likeLogic[0] $orRowSrc $uiO $orRow $uiIn1
ZuiLink $w $likeLogic[0] $ms5 $uiO $orRow $uiIn2
foreach($q in $orRowOuts){$q.Source=ZuiP $orRow}
$w.Update();$am.ModifyEbx($n,$w)
"slot5 hud gate: primary/secondary take priority over the passive slot 5 weapon; primary loading bar and list step expand cleanly when slot 5 reloads"
}
