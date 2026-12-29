# v0.1044 weapon bar: a second weapon that is always ready (our flares on key 2) must not be lit as "in hand" while the main gun is.

& {
$n='UI/Ingame/Hud/Widgets/VehicleInventoryLayoutWidget';$w=$am.GetEbx($n);$pc=$w.RootObject.PropertyConnections;$n0=$pc.Count;$c0=@($w.Objects).Count
function HxI([uint32]$u){[BitConverter]::ToInt32([BitConverter]::GetBytes($u),0)}
function Rf($o){[FrostySdk.Ebx.PointerRef]::new([object]$o)}
function One($r,$what){$r=@($r);if($r.Count -ne 1){throw "hud $what $($r.Count)"};$r[0]}
function IdOf($s){$h=[long]5381;foreach($ch in $s.ToCharArray()){$h=(($h*33) -bxor [int]$ch) -band 4294967295L};HxI ([uint32]$h)}
function Same($a,$b){[object]::ReferenceEquals($a,$b)}
$ia=IdOf 'JuSecondActive';$ib=IdOf 'JuMainActive';$ac=HxI 0x7dfe5451;$ou=HxI 0x0b87df4b;$fa=HxI ([uint32]4153492432)
$st=@($w.Objects|?{$_.GetType().Name -eq 'BFUIVehicleSeatWeaponStatusInfoEntityData'});$S=One @($st|?{"$($_.WeaponCategory)" -eq 'ID_P_CAT_SECONDARY'}) 'second';$P=One @($st|?{"$($_.WeaponCategory)" -eq 'ID_P_CAT_PRIMARY'}) 'main'
$lit=One @($pc|?{(Same $_.Source.Internal $S) -and [int]$_.SourceFieldId -eq $ac -and [int]$_.TargetFieldId -eq (HxI 0x117c9269)}) 'lit link'
$if=$w.RootObject.Interface.Internal;$ff=One @($if.Fields|?{[int]$_.Id -eq $fa}) 'constant';if("$($ff.Value)" -ne 'Boolean False'){throw "hud constant $($ff.Value)"}
$f2=$am.GetEbx($n,$true);if(Same $f2.RootObject $w.RootObject){throw 'hud no second copy'};$m=@($f2.Objects|?{$_.GetType().Name -eq 'MathEntityData'})[0]
$m.Assembly.FunctionCalls.Clear();$l=$m.Assembly.Instructions;$ty=$l[0].GetType();$et=$l[0].Code.GetType();$l.Clear()
foreach($c in @('InputB',0,$ia,0),@('InputB',1,$ib,0),@('NotB',1,1,0),@('AndB',0,0,1),@('Return',0,1,0)){$x=[Activator]::CreateInstance($ty);$x.Code=[Enum]::Parse($et,'MathOpCode_'+$c[0]);$x.Result=$c[1];$x.Param1=$c[2];$x.Param2=$c[3];$l.Add($x)}
$m.SetInstanceGuid([FrostySdk.Ebx.AssetClassGuid]::new([guid]::NewGuid(),-1));$fl=[uint32]($m.Flags+611953);foreach($o in $w.Objects){if($o.PSObject.Properties['Flags'] -and [uint32]$o.Flags -eq $fl){throw 'hud flags taken'}};$m.Flags=$fl
$w.AddObject($m,$false);$w.RootObject.Object.Internal.Components.Add((Rf $m))
foreach($k in @($S,$ac,$ia),@($P,$ac,$ib),@($if,$fa,$ia),@($if,$fa,$ib)){
 $q=[Activator]::CreateInstance($lit.GetType());$q.Source=Rf $k[0];$q.SourceFieldId=[int]$k[1];$q.SourceField='0x{0:x8}' -f [int]$k[1];$q.Target=Rf $m;$q.TargetFieldId=[int]$k[2];$q.TargetField='0x{0:x8}' -f [int]$k[2];$q.Flags=2;$pc.Add($q)}
$lit.Source=Rf $m;$lit.SourceFieldId=$ou;$lit.SourceField='0x{0:x8}' -f $ou
if($pc.Count -ne $n0+4 -or @($w.Objects).Count -ne $c0+1 -or @($pc|?{(Same $_.Source.Internal $S) -and [int]$_.TargetFieldId -eq (HxI 0x117c9269)}).Count){throw 'hud result'}
$w.Update();$am.ModifyEbx($n,$w);"HUD: second weapon slot is lit only while the main gun is not in hand"
}
