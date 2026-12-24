# weapon bar row for slot 5 gadgets that are always ready (T-34-57, IV F1, IV J). They get their own category ID_P_CAT_SLOT5P, their own status
# and their own row, so the selectable slot 5 shell of the Tiger and the T-34-85 keeps its logic. Only our own nodes are rerouted, no stock link.
& {
$cs='ID_P_CAT_SLOT5';$cp='ID_P_CAT_SLOT5P';$stt='BFUIVehicleSeatWeaponStatusInfoEntityData'
$Ex=Hx 0x6b7ccce7L;$Ac=Hx 0x7dfe5451L;$Re=Hx 0x736c68aeL;$Pe=Hx 0x55e9538fL;$Ou=Hx 0x0b87df4bL
$ia=Get-Id32 'Slot5A';$ib=Get-Id32 'Slot5B';$ic=Get-Id32 'Slot5C';$id=Get-Id32 'Slot5D'
$nS='UI/InGame/Hud/Widgets/VehicleStatusInfoWidget';$nE='UI/InGame/HUD/Widgets/VehicleEquipmentInventoryLayoutWidget';$nL='UI/Ingame/Hud/Widgets/VehicleInventoryLayoutWidget';$nP='UI/InGame/HUD/Widgets/VehiclePrimarySecondaryInventoryLayoutWidget'
function Nm($i){'0x{0:x8}' -f [int]$i}
function Rf($o){[FrostySdk.Ebx.PointerRef]::new([object]$o)}
function Same($a,$b){[object]::ReferenceEquals($a,$b)}
function Stock($n,$eb){$f=$am.GetEbx($n,$true);if(Same $f.RootObject $eb.RootObject){throw "no stock copy $n"};$f}
function Src($q,$o,$i){$q.Source=Rf $o;$q.SourceFieldId=[int]$i;$q.SourceField=Nm $i}
function Tgt($q,$o,$i){$q.Target=Rf $o;$q.TargetFieldId=[int]$i;$q.TargetField=Nm $i}
$script:pz=0
function Put5($eb,$o){$script:pz++;$o.SetInstanceGuid([FrostySdk.Ebx.AssetClassGuid]::new([guid]::NewGuid(),-1));$f=[uint32]($o.Flags+104729*$script:pz);foreach($x in $eb.Objects){if($x.PSObject.Properties['Flags'] -and [uint32]$x.Flags -eq $f){throw 'flags taken'}};$o.Flags=$f
 $eb.AddObject($o,$false);if($o.GetType().Name -ne 'UIElementWidgetReferenceEntityData'){$eb.RootObject.Object.Internal.Components.Add((Rf $o))}}
function One($r,$what){$r=@($r);if($r.Count -ne 1){throw "hud-passive $what $($r.Count)"};$r[0]}
function St($eb,$cat){One @($eb.Objects|?{$_.GetType().Name -eq $stt -and "$($_.WeaponCategory)" -eq $cat}) "status $cat"}
function Lk($eb,$like,$s,$si,$t,$ti){$q=[TreeIx]::Dup($like);Src $q $s $si;Tgt $q $t $ti;$eb.RootObject.PropertyConnections.Add($q)}
function Ma($eb,$n,$code){$m=@((Stock $n $eb).Objects|?{$_.GetType().Name -eq 'MathEntityData'})[0];$m.Assembly.FunctionCalls.Clear();$l=$m.Assembly.Instructions;$ty=$l[0].GetType();$et=$l[0].Code.GetType();$l.Clear()
 foreach($c in $code){$x=[Activator]::CreateInstance($ty);$x.Code=[Enum]::Parse($et,'MathOpCode_'+$c[0]);$x.Result=$c[1];$x.Param1=$c[2];$x.Param2=$c[3];$l.Add($x)};Put5 $eb $m;$m}
$or=@(@('InputB',0,$ia,0),@('InputB',1,$ib,0),@('OrB',0,0,1),@('Return',0,1,0));$and=@(@('InputB',0,$ia,0),@('InputB',1,$ib,0),@('AndB',0,0,1),@('Return',0,1,0))
function NewStatus($eb,$n,$T){$t2=One @((Stock $n $eb).Objects|?{$_.GetType().Name -eq $stt -and "$($_.WeaponCategory)" -eq 'ID_P_CAT_SECONDARY'}) 'stock status';$t2.WeaponCategory=$cp;Put5 $eb $t2
 $in=@($eb.RootObject.PropertyConnections|?{Same $_.Target.Internal $T});if($in.Count -ne 2){throw 'status inputs'};foreach($q in $in){Lk $eb $q $q.Source.Internal $q.SourceFieldId $t2 $q.TargetFieldId};$t2}
# links from a status field into one input of our math nodes
function Into($eb,$s,$f,$t){@($eb.RootObject.PropertyConnections|?{(Same $_.Source.Internal $s) -and [int]$_.SourceFieldId -eq $f -and [int]$_.TargetFieldId -eq $t -and $_.Target.Internal.GetType().Name -eq 'MathEntityData'})}
# ---- big number: only the rule "the gun in hand counts, not the one still loading" has to know about the new kind
$w=$am.GetEbx($nS);$T=St $w $cs;$S=St $w 'ID_P_CAT_SECONDARY';$c0=@($w.Objects).Count;$z0=$script:pz;$t2=NewStatus $w $nS $T
$q=One @(Into $w $T $Ex $ic|?{$m=$_.Target.Internal;@(Into $w $S $Ac $id|?{Same $_.Target.Internal $m}).Count}) 'number highlight'
$o1=Ma $w $nS $or;Lk $w $q $T $Ex $o1 $ia;Lk $w $q $t2 $Ex $o1 $ib;Src $q $o1 $Ou
if(@($w.Objects).Count -ne $c0+$script:pz-$z0){throw 'status objects'};$w.Update();$am.ModifyEbx($nS,$w)
# ---- the row: a copy of the stock secondary row behind the others
$e=$am.GetEbx($nE);$c0=@($e.Objects).Count;$z0=$script:pz;$ps=Stock $nP $e;$pi=$ps.RootObject.Interface.Internal;$ei=$e.RootObject.Interface.Internal
$F=One @($ps.Objects|?{$_.GetType().Name -eq 'FindVehicleWeaponInLoadoutSlotDataEntityData' -and "$($_.CategoryToFind)" -eq 'ID_P_CAT_SECONDARY'}) 'row source';$g=New-Object Collections.ArrayList;$null=$g.Add($F)
function InG($o){foreach($z in $g){if(Same $z $o){return $true}};$false}
$all=@($ps.RootObject.PropertyConnections|%{$_})+@($ps.RootObject.EventConnections|%{$_})
do{$n0=$g.Count;foreach($q in $all){$a=$q.Source.Internal;$b=$q.Target.Internal;if((Same $a $pi) -or (Same $b $pi)){continue};$x=InG $a;$y=InG $b;if($x -and !$y){$null=$g.Add($b)};if($y -and !$x){$null=$g.Add($a)}}}while($g.Count -ne $n0)
if($g.Count -ne 11){throw 'row objects'};$wr=One @($g|?{$_.GetType().Name -eq 'UIElementWidgetReferenceEntityData'}) 'row widget'
$F.CategoryToFind=$cp;$wr.InstanceName='VehicleSlot5P';$h=[long]5381;foreach($ch in 'vehicleslot5p'.ToCharArray()){$h=(($h*33) -bxor [int]$ch) -band 4294967295L};$wr.InstanceNameHash=[uint32]$h
$map=@{};foreach($r in @(0x7b787bd4L,'Slot5PIsReloading','Boolean False'),@(0xa8fc1b35L,'Slot5PReloadPercent',''),@(0x117c9269L,'Slot5PIsActive','Boolean False'),@(0xf79143d0L,'Slot5PKey','InputConceptIdentifiers ConceptSelectInventoryItem5'),@(0xf79143d6L,'Slot5PPadKey','InputConceptIdentifiers ConceptSwitchInventoryItem')){
 $from=One @($pi.Fields|?{[int]$_.Id -eq (Hx $r[0])}) 'row field';$nid=Get-Id32 $r[1];if(@($ei.Fields|?{[int]$_.Id -eq $nid}).Count){throw 'row field taken'};$f=[TreeIx]::Dup($from);$f.Id=$nid;$f.Name=Nm $nid;$f.Value=$r[2];$ei.Fields.Add($f);$map[(Hx $r[0])]=$nid}
$have=@{};foreach($x in $ei.Fields){$have[[int]$x.Id]=1};foreach($o in $g){Put5 $e $o}
foreach($q in @($ps.RootObject.PropertyConnections|%{$_})){$a=$q.Source.Internal;$b=$q.Target.Internal;if(InG $b){if(Same $a $pi){$i=[int]$q.SourceFieldId;if($map.ContainsKey($i)){$i=$map[$i]};if(!$have[$i]){throw "row input $(Nm $i)"};Src $q $ei $i}elseif(!(InG $a)){throw 'row link'};$e.RootObject.PropertyConnections.Add($q)}}
foreach($q in @($ps.RootObject.EventConnections|%{$_})){if((InG $q.Source.Internal) -and (InG $q.Target.Internal)){$e.RootObject.EventConnections.Add($q)}}
$ly=$e.RootObject.Object.Internal.Layers[0].Internal;if($ly.Elements.Count -ne 3){throw 'row layer'};$last=$ly.Elements[2].Internal;if("$($last.InstanceName)" -ne 'VehicleSlot5'){throw 'row order'};$ly.Elements.Add((Rf $wr))
$k=One @($e.RootObject.LinkConnections|?{Same $_.Target.Internal $last}) 'row layout';$x=[TreeIx]::Dup($k);$x.Target=Rf $wr;$e.RootObject.LinkConnections.Add($x)
if(@($e.Objects).Count -ne $c0+$script:pz-$z0){throw 'row object count'};$e.Update();$am.ModifyEbx($nE,$e)
# ---- the parent feeds the row
$w=$am.GetEbx($nL);$pc=$w.RootObject.PropertyConnections;$T=St $w $cs;$S=St $w 'ID_P_CAT_SECONDARY';$P=St $w 'ID_P_CAT_PRIMARY';$c0=@($w.Objects).Count;$z0=$script:pz;$t2=NewStatus $w $nL $T
$sa=Get-Id32 'Slot5IsActive';$sr=Get-Id32 'Slot5IsReloading';$sp=Get-Id32 'Slot5ReloadPercent'
$la=One @($pc|?{(Same $_.Source.Internal $T) -and [int]$_.TargetFieldId -eq $sa}) 'row active';$eq=$la.Target.Internal;$lp=One @($pc|?{(Same $_.Source.Internal $T) -and [int]$_.TargetFieldId -eq $sp}) 'row percent';$lr=One @($pc|?{(Same $_.Target.Internal $eq) -and [int]$_.TargetFieldId -eq $sr}) 'row reload'
$lg=One @(Into $w $T $Re $ia) 'logic link'
# always ready: only lit while neither gun is in hand
$ra=Ma $w $nL @(@('InputB',0,$ia,0),@('InputB',1,$ib,0),@('InputB',2,$ic,0),@('NotB',1,1,0),@('NotB',2,2,0),@('AndB',0,0,1),@('AndB',0,0,2),@('Return',0,1,0))
Lk $w $lg $t2 $Ac $ra $ia;Lk $w $lg $P $Ac $ra $ib;Lk $w $lg $S $Ac $ra $ic;Lk $w $la $ra $Ou $eq $map[(Hx 0x117c9269L)]
Lk $w $lp $t2 $Pe $eq $map[(Hx 0xa8fc1b35L)]
$rl=Ma $w $nL $and;Lk $w $lg $t2 $Re $rl $ia;Lk $w $lg $t2 $Ac $rl $ib;Lk $w $lr $rl $Ou $eq $map[(Hx 0x7b787bd4L)]
$cb=One @($pc|?{(Same $_.Source.Internal $T) -and $_.Target.Internal.GetType().Name -eq 'CompareBoolEntityData'}) 'wake up';$c5=[TreeIx]::Dup($cb.Target.Internal);Put5 $w $c5;Lk $w $cb $t2 $Ac $c5 $cb.TargetFieldId
$ev=One @($w.RootObject.EventConnections|?{Same $_.Source.Internal $cb.Target.Internal}) 'wake event';$x=[TreeIx]::Dup($ev);$x.Source=Rf $c5;$w.RootObject.EventConnections.Add($x)
# "a slot 5 is on board" and "slot 5 is in hand" for the highlight and the loading bar of the main gun
$oe=Ma $w $nL $or;$to=@(Into $w $T $Ex $ib);if($to.Count -ne 2){throw "main gun gates $($to.Count)"};Lk $w $lg $T $Ex $oe $ia;Lk $w $lg $t2 $Ex $oe $ib;foreach($q in $to){Src $q $oe $Ou}
$oa=Ma $w $nL $or;$q=One @(Into $w $T $Ac $ic) 'main gun bar';Lk $w $lg $T $Ac $oa $ia;Lk $w $lg $ra $Ou $oa $ib;Src $q $oa $Ou
# the list opens while the gadget reloads: an Or node behind each of the two stock Or nodes of the equipment rows
$show=One @($pc|?{(Same $_.Target.Internal $eq) -and [int]$_.TargetFieldId -eq (Hx 0xc3809264L) -and $_.Source.Internal.GetType().Name -eq 'OrEntityData'}) 'row show'
$orRow=$show.Source.Internal;function InsOf($n){@($pc|?{(Same $_.Target.Internal $n) -and $_.Source.Internal.GetType().Name -ne 'InterfaceDescriptorData'}|%{$_.Source.Internal})}
$ri=InsOf $orRow;if($ri.Count -ne 2){throw 'row show inputs'}
$reach=New-Object Collections.Generic.HashSet[object];$todo=New-Object Collections.Queue;$list=One @($w.Objects|?{$_.GetType().Name -eq 'BFUILayoutGenericListEntityData'}) 'list'
foreach($q in $pc){if((Same $q.Target.Internal $list) -and [int]$q.TargetFieldId -eq (Hx 0x5d69f0c4L) -and $reach.Add($q.Source.Internal)){$todo.Enqueue($q.Source.Internal)}}
while($todo.Count){$n=$todo.Dequeue();foreach($q in $pc){if((Same $q.Target.Internal $n) -and $q.Source.Internal -and $reach.Add($q.Source.Internal)){$todo.Enqueue($q.Source.Internal)}}}
$orStep=One @($w.Objects|?{$_.GetType().Name -eq 'OrEntityData' -and !(Same $_ $orRow) -and $reach.Contains($_)}|?{$i=InsOf $_;$i.Count -eq 2 -and (((Same $i[0] $ri[0]) -and (Same $i[1] $ri[1])) -or ((Same $i[0] $ri[1]) -and (Same $i[1] $ri[0])))}) 'list step'
foreach($n in $orStep,$orRow){$outs=@($pc|?{Same $_.Source.Internal $n});if(!$outs.Count){throw 'or outputs'};$o=[TreeIx]::Dup($n);Put5 $w $o;Lk $w $lg $n $Ou $o (Hx 0x0b87d373L);Lk $w $lg $rl $Ou $o (Hx 0x0b87d370L);foreach($q in $outs){Src $q $o $Ou}}
if(@($w.Objects).Count -ne $c0+$script:pz-$z0){throw 'list objects'};$w.Update();$am.ModifyEbx($nL,$w)
"HUD: own row for always ready slot 5 gadgets, $script:pz nodes"
}
