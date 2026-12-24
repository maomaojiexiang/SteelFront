# interface: icons, rows, packages, slot 5, deploy preview, HUD root
# ---- interface
$uib=@($am.GetBundleId('win32/ui/static/uistaticbundle'))
$side="$dir\ui"
$paintTex='UI/Textures/Persistence/Fancy/FT_17U_FRA_FT-17_PAINT_01';$lineTex='UI/Textures/Icons/HudIcons/Vehicles/FRARenaultFt-17';$depTex='UI/Textures/Deploy/Vehicles/Tank-Light'
$null=New-Tex $lineTex 'UI/Textures/Icons/HudIcons/Vehicles/T3457' "$side\T3457-HUD.bc3" $uib $false
$pkTex='UI/Textures/Icons/HudIcons/VehiclePackages/light-close-support-tank';$null=New-Tex $pkTex 'UI/Textures/Icons/HudIcons/VehiclePackages/T3457' "$dir\ui\T3457-Package.bc3" $uib $false
$null=New-Tex $depTex 'UI/Textures/Deploy/Vehicles/Tank-T3457' "$side\T3457-Deploy.bc3" $uib $false
foreach($sk in $skins){$sk.Thumb='UI/Textures/Persistence/Fancy/'+$sk.Key;$null=New-Tex $paintTex $sk.Thumb "$dir\ui\$($sk.Key).bc3" $uib $false}
function Add-Item($asset,$sample,$edit){
 $fresh=$am.GetEbx($asset.RootObject.Name.ToString(),$true)
 $it=@($fresh.RootObject.Items|%{$_.Internal}|?{"$($_.Name)" -eq $sample});if($it.Count -ne 1){throw "item $sample"}
 if(@($asset.RootObject.Items|?{[object]::ReferenceEquals($_.Internal,$it[0])}).Count){throw 'shared item'}
 & $edit $it[0];$it[0].SetInstanceGuid([FrostySdk.Ebx.AssetClassGuid]::new([guid]::NewGuid(),-1))
 $asset.AddObject($it[0],$false);$asset.RootObject.Items.Add([FrostySdk.Ebx.PointerRef]::new([object]$it[0]))
}
$md='UI/Metadata/UICamoMetaData';$cm=$am.GetEbx($md)
foreach($sk in $skins){Add-Item $cm 'ID_P_SKIN_NAME_FT_01' {param($o) $o.Name='ID_T3457_SKIN_'+$sk.Dir;$o.BaseName='ID_T3457_VNAME_UP';$o.Description='ID_T3457_SKIN_DESC_'+$sk.Dir;$o.TexturePath='UI/Textures/Deploy/Vehicles/Tank-T3457';$o.IconTexturePath='UI/Textures/Deploy/Vehicles/Tank-T3457';$o.UnlockTexturePath=$sk.Thumb;$o.__Id='U_'+$sk.Key;$o.ItemIds[0]=[uint32]$sk.Id}}
$cm.Update();$am.ModifyEbx($md,$cm)
$md='UI/Metadata/UIVehicleMetaData';$vm=$am.GetEbx($md)
Add-Item $vm 'ID_P_VNAME_UP_FT17' {param($o) $o.Name='ID_T3457_VNAME_UP';$o.Description='ID_T3457_VDESC';$o.TexturePath='UI/Textures/Icons/HudIcons/Vehicles/T3457';$o.__Id='U_T3457_VEHICLE';$o.ItemIds[0]=[uint32]$tigerItem}
$vm.Update();$am.ModifyEbx($md,$vm)
$md='UI/Metadata/UIVehicleAccessoryMetaData';$ac=$am.GetEbx($md)
$q=$am.GetType().GetMethod('GetResAs').MakeGenericMethod([FrostySdk.Resources.Texture]).Invoke($am,@($am.GetResEntry('ui/textures/icons/hudicons/vehiclepackages/light-close-support-tank'),$null));"stock package icon $($q.Width)x$($q.Height)"
Add-Item $ac 'ID_P_VNAME_P_LIGHT_SUPPORT' {param($o) $o.Name='ID_T3457_PKG_57';$o.Description='ID_T3457_PKG_57_DESC';$ic=if($q.Width -eq 128){'UI/Textures/Deploy/Vehicles/Tank-T3457'}else{'UI/Textures/Icons/HudIcons/VehiclePackages/T3457'};$o.TexturePath=$ic;$o.IconTexturePath=$ic;$o.UnlockTexturePath=$ic;$o.__Id='U_T3457_Package_57';$o.ItemIds[0]=[uint32]$own.RootObject.Identifier}
Add-Item $ac 'ID_P_VNAME_P_LIGHT_SUPPORT' {param($o) $o.Name='ID_T3457_PKG_57B';$o.Description='ID_T3457_PKG_57B_DESC';$ic=if($q.Width -eq 128){'UI/Textures/Deploy/Vehicles/Tank-T3457'}else{'UI/Textures/Icons/HudIcons/VehiclePackages/T3457'};$o.TexturePath=$ic;$o.IconTexturePath=$ic;$o.UnlockTexturePath=$ic;$o.__Id='U_T3457_Package_57B';$o.ItemIds[0]=[uint32]$own2.RootObject.Identifier}
# v0.75 HE row with its own name; the stock Renault 37 mm row is left alone
$zh_id=[uint32]$am.GetEbx($ft+'Unlocks/U_FRA_FT-17_Primary_37mm').RootObject.Identifier;$zh_row=@($am.GetEbx('UI/Metadata/UIVehicleAccessoryMetaData').RootObject.Items|%{$_.Internal}|?{$_ -and $_.ItemIds -contains $zh_id});if($zh_row.Count -ne 1){throw "he row $($zh_row.Count)"};$zh_nm="$($zh_row[0].Name)";"stock he row $zh_nm"
Add-Item $ac $zh_nm {param($o) $o.Name='ID_T3457_ITEM_HE57';$o.Description='ID_T3457_IDESC_HE57';foreach($k in 'IconTexturePath','TexturePath','UnlockTexturePath'){$o.$k='UI/Textures/Icons/HudIcons/vehiclePackages/medium-HE-shell'};$o.__Id='U_T3457_HE57';$o.ItemIds[0]=[uint32]$zh_u.RootObject.Identifier;if($o.ItemIds.Count -ne 1){throw 'he item'}}
# v0.76 hull MG row: the coax row's copy with its own name
Add-Item $ac 'ID_P_VNAME_ITEM_COAX' {param($o) $o.Name='ID_T3457_ITEM_HULLMG';$o.Description='ID_T3457_IDESC_HULLMG';$o.__Id='U_T3457_HullMG';$o.ItemIds[0]=[uint32]$zm_u.RootObject.Identifier;if($o.ItemIds.Count -ne 1){throw 'hull mg item'}}
# v0.72 F3 weapon row: the trench periscope line art and its own name; same category as the coax row it replaces
$zq_t=$am.GetEbxEntry('UI/Textures/Persistence/Gadgets/Lineart/GadgetTrenchPeriscope');if(!$zq_t){throw 'periscope icon'};"periscope icon bundles $(@($zq_t.Bundles).Count)"
Add-Item $ac 'ID_P_VNAME_ITEM_COAX' {param($o) $o.Name='ID_T3457_ITEM_PERISCOPE';$o.Description='ID_T3457_IDESC_PERISCOPE';foreach($k in 'IconTexturePath','TexturePath','UnlockTexturePath'){$o.$k='UI/Textures/Persistence/Gadgets/Lineart/GadgetTrenchPeriscope'};$o.__Id='U_T3457_Periscope';$o.ItemIds[0]=[uint32]$zq_u.RootObject.Identifier;if($o.ItemIds.Count -ne 1 -or "$($o.Category)" -ne 'ID_P_CAT_SECONDARY'){throw 'periscope item'}}
# v0.75 package rows describe the tiger: vehicle hash -> tiger text, seat list -> driver kit / hull MG / periscope
$fv_ids=@($own.RootObject.Unlocks|%{[uint32]$am.GetEbx($am.GetEbxEntry($_.External.FileGuid).Name).RootObject.Identifier});if($fv_ids.Count -ne 5 -or $fv_ids -notcontains [uint32]$zh_u.RootObject.Identifier){throw 'kit ids'}
$fv_n=0
foreach($it in $ac.RootObject.Items){$o=$it.Internal;if(!$o -or "$($o.Name)" -notin 'ID_T3457_PKG_57','ID_T3457_PKG_57B'){continue}
 $fl=$o.FactionVehicleInformation;if($fl.Count -ne 1){throw 'faction info'};$o.HudType='t3457';$fi=$fl[0];$fi.VehicleHash=[uint32]$tigerItem
 $sl=$fi.SeatList;$ss=$sl.Seats;if($ss.Count -ne 1){throw 'seat list'};$s0=$ss[0]
 $ws=$s0.Weapons;$ws.Clear();foreach($id in $fv_ids){$ws.Add([uint32]$id)};$s0.Weapons=$ws;$ss[0]=$s0
 $p=1;foreach($w9 in ,@([uint32]$zm_u.RootObject.Identifier)){$sx=[TreeIx]::Dup($s0);$nl=[Activator]::CreateInstance($ws.GetType());foreach($id in $w9){$nl.Add([uint32]$id)};$sx.Weapons=$nl;$sx.PreferredOrder=$p++;$ss.Add($sx)}
 $sl.Seats=$ss;$fi.SeatList=$sl;$fl[0]=$fi
 if($o.FactionVehicleInformation[0].VehicleHash -ne [uint32]$tigerItem -or $o.FactionVehicleInformation[0].SeatList.Seats.Count -ne 2 -or $o.FactionVehicleInformation[0].SeatList.Seats[0].Weapons.Count -ne 5 -or $o.FactionVehicleInformation[0].SeatList.Seats[1].Weapons[0] -ne [uint32]$zm_u.RootObject.Identifier){throw 'faction info set'};$fv_n++}
"package rows $fv_n";if($fv_n -ne 2 -or @($ac.RootObject.Items|%{$_.Internal}|?{$_ -and "$($_.HudType)" -eq 't3457'}).Count -ne 2){throw 'package rows'}
# slot 5: the shared machinery (fifth loadout slot, status rows, loading bar) comes with the tiger base mod; the T-34 adds its AT grenade skill row
& {
$cat5='ID_P_CAT_SLOT5'
if(!$am.GetEbxEntry('UI/Textures/Persistence/Gadgets/Lineart/GadgetATGrenade')){throw 'grenade icon'}
Add-Item $ac 'ID_P_VNAME_ITEM_37MM_AIR' {param($o) $o.Name='ID_T3457_ITEM_AP57';$o.Description='ID_T3457_IDESC_AP57';$o.Category=$cat5;$o.__Id='U_T3457_AP57';foreach($k in 'IconTexturePath','TexturePath','UnlockTexturePath'){$o.$k='UI/Textures/Persistence/Gadgets/Lineart/GadgetATGrenade'};$o.ItemIds[0]=[uint32]$zp_u.RootObject.Identifier;if($o.ItemIds.Count -ne 1){throw 'ap item'}}
$n='UI/Ingame/Customization/Logic/VehicleInventoryLoadoutConfiguration';if($am.GetEbx($n).RootObject.Slots.Count -ne 5){throw 'slot 5 from the base mod'}
}
$ac.Update();$am.ModifyEbx($md,$ac)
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
 if([object]::ReferenceEquals($q.Source.Internal,$T) -and [int]$q.SourceFieldId -eq [int]$uiEx -and [int]$q.TargetFieldId -eq [int]$uiA -and $q.Target.Internal.GetType().Name -eq 'MathEntityData'){$like=$q;$sel=$q.Target.Internal;$nsel++}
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
# three shared atlases: only empty pixels are used, every stock icon keeps its bytes
function Set-Atlas($res,$file){
 $q=$am.GetType().GetMethod('GetResAs').MakeGenericMethod([FrostySdk.Resources.Texture]).Invoke($am,@($am.GetResEntry($res),$null))
 $d=[IO.File]::ReadAllBytes($file);if($d.Length -ne $q.ChunkSize){throw "atlas $res"};if(!$am.ModifyChunk($q.ChunkId,$d,$null)){"atlas note $res"}
}
function Set-Uv($o,$u0,$v0,$u1,$v1,$a,$b){$o.$a.x=[single]$u0;$o.$a.y=[single]$v0;$o.$b.x=[single]$u1;$o.$b.y=[single]$v1}
Set-Atlas 'ui/textures/uivehicleiconswin32' "$dir\ui\uiveh.bc3"
Set-Atlas 'ui/shared/texturemappings/vehicledeploytexturestinywin32' "$dir\ui\tiny.bc3"
Set-Atlas 'ui/static/sharediconswin32' "$dir\ui\shared.rgba"
foreach($mp9 in @('UI/Textures/UIVehicleIcons','LightTank','T3457',0.5234375,0.4609375,0.7734375,0.5859375),@('UI/Shared/TextureMappings/VehicleDeployTexturesTiny','vehicles.Renault','vehicles.T3457',0.828125,0.875,0.890625,1.0)){
 $x9=$am.GetEbx($mp9[0]);$y9=@($am.GetEbx($mp9[0],$true).RootObject.Output|?{"$($_.Id)" -eq $mp9[1]});if($y9.Count -ne 1){throw 'map row'}
 $y9[0].Id=$mp9[2];Set-Uv $y9[0] $mp9[3] $mp9[4] $mp9[5] $mp9[6] 'Min' 'Max';$x9.RootObject.Output.Add($y9[0]);$x9.Update();$am.ModifyEbx($mp9[0],$x9)
}
$x9=$am.GetEbx('UI/Static/SharedIcons');$y9=@($am.GetEbx('UI/Static/SharedIcons',$true).RootObject.Icons|?{"$($_.Name)" -eq 'vehicles.Renault'});if($y9.Count -ne 1){throw 'hud icon'}
$y9[0].Name='vehicles.T3457';Set-Uv $y9[0].States[0].TextureInfos[0] 0.0 0.0 0.015625 0.015625 'MinUv' 'MaxUv'
$x9.RootObject.Icons.Add($y9[0]);$x9.Update();$am.ModifyEbx('UI/Static/SharedIcons',$x9)
# deploy screen preview: the tiger is entry 22 of the shared vehicle list
if("$($all.RootObject.Bundles.Count)" -ne '24'){throw "vehicle list $($all.RootObject.Bundles.Count)"}
$vp='UI/Ingame/Deploy/Logic/VehiclePresentationPrefab';$x9=$am.GetEbx($vp)
$h9=@($x9.Objects|?{$_.SelectionItemGroups});if($h9.Count -ne 1){throw 'preview map'};$m9=$h9[0].SelectionItemGroups;$g9=@(@($am.GetEbx($vp,$true).Objects|?{$_.SelectionItemGroups}).SelectionItemGroups|?{"$($_.GroupName)" -eq 'lighttank'});if($g9.Count -ne 1){throw 'preview group'}
$g9[0].GroupName='t3457';foreach($z9 in $g9[0].Variations){$z9.ItemId='t3457';$z9.MappedIndex=23}
$m9.Add($g9[0]);$x9.Update();$am.ModifyEbx($vp,$x9)
"interface ready ui textures $($uiChunks.Count)"
$oldbn='Gameplay/BlueprintBundles/Vehicle_LightTank_FRA-FT17'
$oldmid=$am.GetEbxEntry($name+'_Mesh').Guid
$oldvid=$am.GetEbxEntry($name).Guid;$tkRows=0
foreach($suf in '/MeshVariationDb_Win32','_networkregistry_Win32'){
 $db=Copy-Ebx ($oldbn+$suf) ($bn+$suf)
 if($suf -like '*Mesh*'){
  # v0.29 stock paints of the Renault become the six tiger skins, the rest is dropped
  $ents=$db.RootObject.Entries;$si=0;$bl=0
  foreach($row in $ents){$nb=$blank[$row.Mesh.External.FileGuid];if($nb){$was=$row.Mesh.External.FileGuid;$row.Mesh=New-Ref $nb;foreach($mat in $row.Materials){$old=$mat.Material.External;if($old.FileGuid -ne $was){throw 'blank row'};$old.FileGuid=$nb.FileGuid;$mat.Material=[FrostySdk.Ebx.PointerRef]::new($old)};$bl++}}
  if($bl -ne 3){throw "blank rows $bl"};$oldw=$am.GetEbxEntry($wo).Guid;$wr9=0
  $stockVar=$am.GetEbxEntry($ft+'FRA_Renault-FT17_variation_01').Guid
  $tpl=@($ents|?{$_.Mesh.External.FileGuid -eq $oldmid -and $_.VariationAssetNameHash -eq $am.GetEbx($ft+'FRA_Renault-FT17_variation_01').RootObject.NameHash})[0]
  $tplVar=@($tpl.Materials|%{$_.MaterialVariation.External.ClassGuid});if($tplVar.Count -ne 5 -or $tpl.Materials[1].MaterialVariation.External.FileGuid -ne $stockVar){throw 'variation template'}
  for($r9=$ents.Count-1;$r9 -ge 0;$r9--){$row=$ents[$r9]
   if($row.Mesh.External.FileGuid -eq $oldw){$row.Mesh=New-Ref $wm;foreach($mat in $row.Materials){$old=$mat.Material.External;if($old.FileGuid -ne $oldw){throw 'wreck row'};$old.FileGuid=$wm.FileGuid;$mat.Material=[FrostySdk.Ebx.PointerRef]::new($old)};$wr9++;continue}
   if($row.Mesh.External.FileGuid -ne $oldmid -or $row.VariationAssetNameHash -eq 0){continue}
   if($si -ge $skins.Count){$ents.RemoveAt($r9);continue}
   $row.VariationAssetNameHash=$skins[$si].Hash
   for($k9=0;$k9 -lt 5;$k9++){$im=[FrostySdk.IO.EbxImportReference]::new();$im.FileGuid=$skins[$si].Var.FileGuid;$im.ClassGuid=$tplVar[$k9];$row.Materials[$k9].MaterialVariation=[FrostySdk.Ebx.PointerRef]::new($im)}
   $si++
  }
  "skin rows $si wreck rows $wr9 entries $($ents.Count)";if($si -ne $skins.Count -or $wr9 -ne 1){throw 'variation rows'}
  # v0.36 rows for the right track and the gunner sight
  $zv_n=0
  foreach($zv_s in @(($oldbn+$suf),$tkOld,$zr_m),@('Gameplay/BlueprintBundles/Vehicle_Air_Fighter_GBR_Bristol_F2B/MeshVariationDb_Win32','gameplay/vehicles/general_ironsights/tankscope/tankscope_mesh',$zs_m)){
   $zv_g=$am.GetEbxEntry($zv_s[1]).Guid;$zv_d=$am.GetEbx($zv_s[0]);if([object]::ReferenceEquals($zv_d.RootObject,$db.RootObject)){throw 'shared variation db'}
   $zv_r=@($zv_d.RootObject.Entries|?{$_.Mesh.External.FileGuid -eq $zv_g});if($zv_r.Count -ne 1 -or $zv_r[0].VariationAssetNameHash -ne 0){throw "variation source rows $($zv_r.Count)"}
   $zv_r[0].Mesh=New-Ref $zv_s[2]
   foreach($mat in $zv_r[0].Materials){$old=$mat.Material.External;if($old.FileGuid -ne $zv_g){throw 'variation source material'};$old.FileGuid=$zv_s[2].FileGuid;$mat.Material=[FrostySdk.Ebx.PointerRef]::new($old)}
   $db.RootObject.Entries.Add($zv_r[0]);$zv_n++
  }
  "right track and sight rows $zv_n"
  # Register Putilov AT grenade mesh variation row so spawned Heavy grenade mesh renders cleanly
  $pu_mv=$am.GetEbx('Gameplay/BlueprintBundles/Vehicle_ArmoredTruck_RU_PutilovGarford/MeshVariationDb_Win32')
  $pu_mg=$am.GetEbxEntry('gameplay/gadgets/assault/atgrenade/atgrenade_projectile_putilov_Mesh').Guid
  $pu_mr=@($pu_mv.RootObject.Entries|?{$_.Mesh.External.FileGuid -eq $pu_mg -and $_.VariationAssetNameHash -eq 0})
  if($pu_mr.Count -ne 1){throw "putilov grenade mvdb $($pu_mr.Count)"}
  $db.RootObject.Entries.Add($pu_mr[0])
  foreach($row in $db.RootObject.Entries){
   if($row.Mesh.External.FileGuid -eq $am.GetEbxEntry($tkOld).Guid){
    $oldtk=$row.Mesh.External.FileGuid;$row.Mesh=New-Ref $tkm;$tkRows++
    foreach($mat in $row.Materials){$old=$mat.Material.External;if($old.FileGuid -eq $oldtk){$old.FileGuid=$tkm.FileGuid;$mat.Material=[FrostySdk.Ebx.PointerRef]::new($old)}}
   }
   if($row.Mesh.External.FileGuid -eq $oldmid){
    $row.Mesh=New-Ref $ma
    foreach($mat in $row.Materials){
     $old=$mat.Material.External
     if($old.FileGuid -eq $oldmid){$old.FileGuid=$ma.FileGuid;$mat.Material=[FrostySdk.Ebx.PointerRef]::new($old)}
    }
   }
  }
 }else{
  $arr=$db.RootObject.Objects
  foreach($un in $extra){$arr.Add((New-Ref $un))};$n9=0
  # Register stock AT grenade ProjectileBlueprints (+ GrenadeEntityData) & trigger WeaponFiringData in vehicle NetworkRegistry
  foreach($pr in $script:zg_h,$script:zg_l){
   if(!$pr){throw 'missing grenade bp for NR'}
   $arr.Add((New-Ref $pr))
   $im=[FrostySdk.IO.EbxImportReference]::new();$im.FileGuid=$pr.FileGuid;$im.ClassGuid=$pr.RootObject.Object.Internal.GetInstanceGuid().ExportedGuid
   $arr.Add([FrostySdk.Ebx.PointerRef]::new($im))
  }
  if(!$script:zu){throw 'missing trigger firing for NR'}
  $arr.Add((New-Ref $script:zu))
  $im=[FrostySdk.IO.EbxImportReference]::new();$im.FileGuid=$script:zu.FileGuid;$im.ClassGuid=$script:zu.RootObject.Data.Internal.GetInstanceGuid().ExportedGuid
  $arr.Add([FrostySdk.Ebx.PointerRef]::new($im))
  for($k=0;$k -lt $arr.Count;$k++){
   $imp=$arr[$k].External
   if($imp.FileGuid -eq $wbGuid){$imp.FileGuid=$wbp.FileGuid;if($imp.ClassGuid -eq $wbRoot){$imp.ClassGuid=$wbp.RootInstanceGuid};$arr[$k]=[FrostySdk.Ebx.PointerRef]::new($imp);"registry wreck $((++$n9))"}
   if($imp.FileGuid -eq $am.GetEbxEntry($sd+'Prefab').Guid){
    $isRoot=$imp.ClassGuid -eq $am.GetEbx($sd+'Prefab').RootInstanceGuid;$imp.FileGuid=$sfab.FileGuid
    if($isRoot){$imp.ClassGuid=$sfab.RootInstanceGuid};$arr[$k]=[FrostySdk.Ebx.PointerRef]::new($imp);"registry sound entry $isRoot"
   }
   if($imp.FileGuid -eq $zh_g){$imp.FileGuid=$zh.FileGuid;if($imp.ClassGuid -eq $zh_rt){$imp.ClassGuid=$zh.RootInstanceGuid};$arr[$k]=[FrostySdk.Ebx.PointerRef]::new($imp);"registry crosshair"}
   if($imp.FileGuid -eq $pe.Guid){$arr[$k]=New-Ref $pk}
   if($imp.FileGuid -eq $oldvid){
    $imp.FileGuid=$vehicle.FileGuid
    if($imp.ClassGuid -eq $am.GetEbx($name).RootInstanceGuid){$imp.ClassGuid=$vehicle.RootInstanceGuid}
    $arr[$k]=[FrostySdk.Ebx.PointerRef]::new($imp)
   }
  }
 }
 Add-NewAsset $db @($bid)
}
foreach($item in @($am.EnumerateEbx($src))+@($am.EnumerateRes($src))+@($am.EnumerateChunks($src))){
 if($item.Name -like "$oldbn*" -or $item.Name -eq $name -or $item.Name -eq ($name+'_Mesh')){continue}
 if($item.Name -eq 'fx/mesh/meshemitters/meshemitter_ft17wreck_asset'){continue}
 [void]$item.AddToBundle($bid)
}

foreach($line in Get-Content "$dir\chunkmap.tsv"){
 $row=$line.Split([char]9)
 $c=$am.GetChunkEntry([guid]$row[0])
 $c.H32=[int]$row[1];$c.FirstMip=[int]$row[2]
 if($c.FirstMip -ge 0){$c.RangeStart=[uint32]$row[3];$c.RangeEnd=[uint32]$row[4]}
}
foreach($id in @($m.Lods.ChunkId)+@($t.ChunkId)){
 $c=$am.GetChunkEntry($id)
 $c.H32=[BitConverter]::ToInt32([BitConverter]::GetBytes([uint32]$(if($id -eq $t.ChunkId){$t.AssetNameHash}else{$m.NameHash})),0)
 $c.ModifiedEntry.H32=$c.H32
}
"track rows $tkRows"
if($tkRows -lt 1){throw 'no track variation row'}
foreach($q in $trackChunks){$c=$am.GetChunkEntry($q[0]);$c.H32=[BitConverter]::ToInt32([BitConverter]::GetBytes([uint32]$q[1]),0);$c.ModifiedEntry.H32=$c.H32}
$proj.ModSettings.Title='T3457 - T-34-57'
$nc=$am.GetChunkEntry($nt.ChunkId)
$nc.H32=[BitConverter]::ToInt32([BitConverter]::GetBytes([uint32]$nt.AssetNameHash),0)
$nc.ModifiedEntry.H32=$nc.H32
$proj.ModSettings.Version='0.5720'
$proj.ModSettings.Description='Soviet T-34-57 anti-tank medium tank (57mm ZiS-4 AP gun, coaxial DT, hull DT, AT grenades, on Tiger v0.87).'
