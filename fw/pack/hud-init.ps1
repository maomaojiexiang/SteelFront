# start values for the weapon bar. The stock widgets feed every input of a math node with a constant from the interface as well;
# the nodes our cars insert had none, so a stock tank could show the infinity sign and the hidden "0" at the same time (v0.9004).
# Only adds connections. Runs after the scripts of the cars.
& {
 foreach($n in 'UI/InGame/Hud/Widgets/VehicleStatusInfoWidget','UI/Ingame/Hud/Widgets/VehicleInventoryLayoutWidget'){
  $w=$am.GetEbx($n);$pc=$w.RootObject.PropertyConnections;$if=$w.RootObject.Interface.Internal;$old=@($pc|%{$_})
  $src=@{};foreach($k in @('B','Boolean False'),@('I','Int32 0'),@('F','Float32 0')){$f=@($if.Fields|?{"$($_.Value)" -eq $k[1]});if($f.Count){$src[$k[0]]=$f[0]}}
  $add=0;$nodes=0
  foreach($m in @($w.Objects|?{$_.GetType().Name -eq 'MathEntityData'})){
   $in=@($old|?{[object]::ReferenceEquals($_.Target.Internal,$m)});$hit=0
   foreach($i in $m.Assembly.Instructions){
    if("$($i.Code)" -notmatch '^MathOpCode_Input([BIF])$'){continue};$t=$Matches[1];$id=[int]$i.Param1
    $mine=@($in|?{[int]$_.TargetFieldId -eq $id});if(!$mine.Count){throw "hud input without source $n"}
    if(@($mine|?{[object]::ReferenceEquals($_.Source.Internal,$if)}).Count){continue}
    if($t -eq 'F'){continue} # the stock float blend nodes have inputs without a constant too
    if(!$src[$t]){throw "no start value of type $t in $n"}
    $q=[Activator]::CreateInstance($mine[0].GetType());$q.Source=[FrostySdk.Ebx.PointerRef]::new([object]$if);$q.SourceFieldId=[int]$src[$t].Id;$q.SourceField='0x{0:x8}' -f [int]$src[$t].Id
    $q.Target=[FrostySdk.Ebx.PointerRef]::new([object]$m);$q.TargetFieldId=$id;$q.TargetField='0x{0:x8}' -f $id;$q.Flags=2;$pc.Add($q);$add++;$hit=1
   };$nodes+=$hit}
  if($pc.Count -ne $old.Count+$add){throw 'hud start values'}
  $w.Update();$am.ModifyEbx($n,$w);"HUD start values $($n.Split('/')[-1]): $add added on $nodes nodes"
 }
}
