# interface: icons, rows, packages, slot 5, deploy preview, HUD root
# ---- interface
$uib=@($am.GetBundleId('win32/ui/static/uistaticbundle'))
$side="$dir\UI-Side\raw"
$paintTex='UI/Textures/Persistence/Fancy/FT_17U_FRA_FT-17_PAINT_01';$lineTex='UI/Textures/Icons/HudIcons/Vehicles/FRARenaultFt-17';$depTex='UI/Textures/Deploy/Vehicles/Tank-Light'
$null=New-Tex $lineTex 'UI/Textures/Icons/HudIcons/Vehicles/TigerE' "$side\TigerE-HUD.bc3" $uib $false
$pkTex='UI/Textures/Icons/HudIcons/VehiclePackages/light-close-support-tank';$null=New-Tex $pkTex 'UI/Textures/Icons/HudIcons/VehiclePackages/Tiger-E' "$dir\converted-v50\TigerE-Package.bc3" $uib $false
$null=New-Tex $depTex 'UI/Textures/Deploy/Vehicles/Tank-TigerE' "$side\TigerE-Deploy.bc3" $uib $false
foreach($sk in $skins){$sk.Thumb='UI/Textures/Persistence/Fancy/'+$sk.Key;$null=New-Tex $paintTex $sk.Thumb "$dir\UI-Skins\$($sk.Key).bc3" $uib $false}
function Add-Item($asset,$sample,$edit){
 $fresh=$am.GetEbx($asset.RootObject.Name.ToString())
 $it=@($fresh.RootObject.Items|%{$_.Internal}|?{"$($_.Name)" -eq $sample});if($it.Count -ne 1){throw "item $sample"}
 if(@($asset.RootObject.Items|?{[object]::ReferenceEquals($_.Internal,$it[0])}).Count){throw 'shared item'}
 & $edit $it[0];$it[0].SetInstanceGuid([FrostySdk.Ebx.AssetClassGuid]::new([guid]::NewGuid(),-1))
 $asset.AddObject($it[0],$false);$asset.RootObject.Items.Add([FrostySdk.Ebx.PointerRef]::new([object]$it[0]))
}
$md='UI/Metadata/UICamoMetaData';$cm=$am.GetEbx($md)
foreach($sk in $skins){Add-Item $cm 'ID_P_SKIN_NAME_FT_01' {param($o) $o.Name='ID_TIGERE_SKIN_'+$sk.Dir;$o.BaseName='ID_TIGERE_VNAME_UP';$o.Description='ID_TIGERE_SKIN_DESC_'+$sk.Dir;$o.TexturePath='UI/Textures/Deploy/Vehicles/Tank-TigerE';$o.IconTexturePath='UI/Textures/Deploy/Vehicles/Tank-TigerE';$o.UnlockTexturePath=$sk.Thumb;$o.__Id='U_'+$sk.Key;$o.ItemIds[0]=[uint32]$sk.Id}}
$cm.Update();$am.ModifyEbx($md,$cm)
$md='UI/Metadata/UIVehicleMetaData';$vm=$am.GetEbx($md)
Add-Item $vm 'ID_P_VNAME_UP_FT17' {param($o) $o.Name='ID_TIGERE_VNAME_UP';$o.Description='ID_TIGERE_VDESC';$o.TexturePath='UI/Textures/Icons/HudIcons/Vehicles/TigerE';$o.__Id='U_TIGERE_VEHICLE';$o.ItemIds[0]=[uint32]$tigerItem}
$vm.Update();$am.ModifyEbx($md,$vm)
$md='UI/Metadata/UIVehicleAccessoryMetaData';$ac=$am.GetEbx($md)
$q=$am.GetType().GetMethod('GetResAs').MakeGenericMethod([FrostySdk.Resources.Texture]).Invoke($am,@($am.GetResEntry('ui/textures/icons/hudicons/vehiclepackages/light-close-support-tank'),$null));"stock package icon $($q.Width)x$($q.Height)"
Add-Item $ac 'ID_P_VNAME_P_LIGHT_SUPPORT' {param($o) $o.Name='ID_TIGERE_PKG_88';$o.Description='ID_TIGERE_PKG_88_DESC';$ic=if($q.Width -eq 128){'UI/Textures/Deploy/Vehicles/Tank-TigerE'}else{'UI/Textures/Icons/HudIcons/VehiclePackages/Tiger-E'};$o.TexturePath=$ic;$o.IconTexturePath=$ic;$o.UnlockTexturePath=$ic;$o.__Id='U_TigerE_Package_88';$o.ItemIds[0]=[uint32]$own.RootObject.Identifier}
Add-Item $ac 'ID_P_VNAME_P_LIGHT_SUPPORT' {param($o) $o.Name='ID_TIGERE_PKG_88B';$o.Description='ID_TIGERE_PKG_88B_DESC';$ic=if($q.Width -eq 128){'UI/Textures/Deploy/Vehicles/Tank-TigerE'}else{'UI/Textures/Icons/HudIcons/VehiclePackages/Tiger-E'};$o.TexturePath=$ic;$o.IconTexturePath=$ic;$o.UnlockTexturePath=$ic;$o.__Id='U_TigerE_Package_88B';$o.ItemIds[0]=[uint32]$own2.RootObject.Identifier}
# v0.75 HE row with its own name; the stock Renault 37 mm row is left alone
$zh_id=[uint32]$am.GetEbx($ft+'Unlocks/U_FRA_FT-17_Primary_37mm').RootObject.Identifier;$zh_row=@($am.GetEbx('UI/Metadata/UIVehicleAccessoryMetaData').RootObject.Items|%{$_.Internal}|?{$_ -and $_.ItemIds -contains $zh_id});if($zh_row.Count -ne 1){throw "he row $($zh_row.Count)"};$zh_nm="$($zh_row[0].Name)";"stock he row $zh_nm"
Add-Item $ac $zh_nm {param($o) $o.Name='ID_TIGERE_ITEM_HE88';$o.Description='ID_TIGERE_IDESC_HE88';$o.__Id='U_TigerE_HE88';$o.ItemIds[0]=[uint32]$zh_u.RootObject.Identifier;if($o.ItemIds.Count -ne 1){throw 'he item'}}
# v0.76 hull MG row: the coax row's copy with its own name
Add-Item $ac 'ID_P_VNAME_ITEM_COAX' {param($o) $o.Name='ID_TIGERE_ITEM_HULLMG';$o.Description='ID_TIGERE_IDESC_HULLMG';$o.__Id='U_TigerE_HullMG';$o.ItemIds[0]=[uint32]$zm_u.RootObject.Identifier;if($o.ItemIds.Count -ne 1){throw 'hull mg item'}}
# v0.72 F3 weapon row: the trench periscope line art and its own name; same category as the coax row it replaces
$zq_t=$am.GetEbxEntry('UI/Textures/Persistence/Gadgets/Lineart/GadgetTrenchPeriscope');if(!$zq_t){throw 'periscope icon'};"periscope icon bundles $(@($zq_t.Bundles).Count)"
Add-Item $ac 'ID_P_VNAME_ITEM_COAX' {param($o) $o.Name='ID_TIGERE_ITEM_PERISCOPE';$o.Description='ID_TIGERE_IDESC_PERISCOPE';foreach($k in 'IconTexturePath','TexturePath','UnlockTexturePath'){$o.$k='UI/Textures/Persistence/Gadgets/Lineart/GadgetTrenchPeriscope'};$o.__Id='U_TigerE_Periscope';$o.ItemIds[0]=[uint32]$zq_u.RootObject.Identifier;if($o.ItemIds.Count -ne 1 -or "$($o.Category)" -ne 'ID_P_CAT_SECONDARY'){throw 'periscope item'}}
# v0.75 package rows describe the tiger: vehicle hash -> tiger text, seat list -> driver kit / hull MG / periscope
$fv_ids=@($own.RootObject.Unlocks|%{[uint32]$am.GetEbx($am.GetEbxEntry($_.External.FileGuid).Name).RootObject.Identifier});if($fv_ids.Count -ne 5 -or $fv_ids -notcontains [uint32]$zh_u.RootObject.Identifier){throw 'kit ids'}
$fv_n=0
foreach($it in $ac.RootObject.Items){$o=$it.Internal;if(!$o -or "$($o.Name)" -notin 'ID_TIGERE_PKG_88','ID_TIGERE_PKG_88B'){continue}
 $fl=$o.FactionVehicleInformation;if($fl.Count -ne 1){throw 'faction info'};$o.HudType='tigere';$fi=$fl[0];$fi.VehicleHash=[uint32]$tigerItem
 $sl=$fi.SeatList;$ss=$sl.Seats;if($ss.Count -ne 1){throw 'seat list'};$s0=$ss[0]
 $ws=$s0.Weapons;$ws.Clear();foreach($id in $fv_ids){$ws.Add([uint32]$id)};$s0.Weapons=$ws;$ss[0]=$s0
 $p=1;foreach($w9 in @([uint32]$zm_u.RootObject.Identifier),@([uint32]$zq_u.RootObject.Identifier)){$sx=[TreeIx]::Dup($s0);$nl=[Activator]::CreateInstance($ws.GetType());foreach($id in $w9){$nl.Add([uint32]$id)};$sx.Weapons=$nl;$sx.PreferredOrder=$p++;$ss.Add($sx)}
 $sl.Seats=$ss;$fi.SeatList=$sl;$fl[0]=$fi
 if($o.FactionVehicleInformation[0].VehicleHash -ne [uint32]$tigerItem -or $o.FactionVehicleInformation[0].SeatList.Seats.Count -ne 3 -or $o.FactionVehicleInformation[0].SeatList.Seats[0].Weapons.Count -ne 5 -or $o.FactionVehicleInformation[0].SeatList.Seats[2].Weapons[0] -ne [uint32]$zq_u.RootObject.Identifier){throw 'faction info set'};$fv_n++}
"package rows $fv_n";if($fv_n -ne 2 -or @($ac.RootObject.Items|%{$_.Internal}|?{$_ -and "$($_.HudType)" -eq 'tigere'}).Count -ne 2){throw 'package rows'}
# v0.55 optional fifth weapon slot. Only a weapon whose metadata category is ID_P_CAT_SLOT5 shows up there; vehicles without one keep the stock path
& {
$cat5='ID_P_CAT_SLOT5'
Add-Item $ac 'ID_P_VNAME_ITEM_37MM_AIR' {param($o) $o.Name='ID_TIGERE_ITEM_AP88';$o.Description='ID_TIGERE_IDESC_AP88';$o.Category=$cat5;$o.__Id='U_TigerE_AP88';foreach($k in 'IconTexturePath','TexturePath','UnlockTexturePath'){$o.$k='UI/Textures/Icons/HudIcons/Putilov_Antitank'};$b1=@($am.GetEbxEntry('UI/Textures/Icons/HudIcons/vehiclePackages/medium-AT-shell').Bundles|sort);$b2=@($am.GetEbxEntry('UI/Textures/Icons/HudIcons/Putilov_Antitank').Bundles|sort);$miss=@($b1|?{$b2 -notcontains $_}).Count;"slot5 icon bundles $($b1.Count) $($b2.Count) missing $miss";if($miss -and $b2.Count -eq 0){throw 'icon bundle'};$o.ItemIds[0]=[uint32]$zp_u.RootObject.Identifier;if($o.ItemIds.Count -ne 1){throw 'ap item'}}
$n='UI/Ingame/Customization/Logic/VehicleInventoryLoadoutConfiguration';$lc=$am.GetEbx($n);$l2=$am.GetEbx($n,$true);if([object]::ReferenceEquals($lc.RootObject,$l2.RootObject) -or $lc.RootObject.Slots.Count -ne 4){throw 'slot list'}
$s5=$l2.RootObject.Slots[3];$s5.Sid=$cat5;$lc.RootObject.Slots.Add($s5);if("$($lc.RootObject.Slots[3].Sid)" -ne 'ID_P_CAT_EQUIPMENT_2' -or "$($lc.RootObject.Slots[4].Sid)" -ne $cat5){throw 'slot row'};$lc.Update();$am.ModifyEbx($n,$lc)
function Nm($i){'0x{0:x8}' -f [int]$i}
function Rf($o){[FrostySdk.Ebx.PointerRef]::new([object]$o)}
function Same($a,$b){[object]::ReferenceEquals($a,$b)}
# a fresh copy to clone from; an asset already edited (by a base mod) comes back as the same object, so take the unmodified one
function Fresh($n,$eb){$f=$am.GetEbx($n);if(Same $f.RootObject $eb.RootObject){$f=$am.GetEbx($n,$true)};if(Same $f.RootObject $eb.RootObject){throw "no fresh copy $n"};$f}
function Src($q,$o,$id){$q.Source=Rf $o;$q.SourceFieldId=[int]$id;$q.SourceField=Nm $id}
function Tgt($q,$o,$id){$q.Target=Rf $o;$q.TargetFieldId=[int]$id;$q.TargetField=Nm $id}
$script:put5=0
function Put($eb,$o){$script:put5++;$o.SetInstanceGuid([FrostySdk.Ebx.AssetClassGuid]::new([guid]::NewGuid(),-1));try{$o.Flags=[uint32]($o.Flags+7919*$script:put5)}catch{};$eb.AddObject($o,$false);if($o.GetType().Name -ne 'UIElementWidgetReferenceEntityData'){$eb.RootObject.Object.Internal.Components.Add((Rf $o))}}
function Sealed($eb,$add,$was){$n=@($eb.Objects).Count;if($n -ne $was+$add){throw "objects lost $was + $add -> $n"};foreach($l in $eb.RootObject.PropertyConnections,$eb.RootObject.EventConnections,$eb.RootObject.LinkConnections){foreach($q in $l){foreach($e in $q.Source,$q.Target){if("$($e.Type)" -eq 'Internal'){$hit=$false;foreach($o in $eb.Objects){if(Same $o $e.Internal){$hit=$true;break}};if(!$hit){throw 'loose end'}}elseif("$($e.Type)" -eq 'Null'){throw 'null end'}}}};"sealed +$add = $n"}
function Pc($eb){,$eb.RootObject.PropertyConnections}
function Find5($eb,$type,$prop,$val){$r=@($eb.Objects|?{$_.GetType().Name -eq $type -and "$($_.$prop)" -eq $val});if($r.Count -ne 1){throw "find $type $val $($r.Count)"};$r[0]}
function Link($eb,$like,$s,$si,$t,$ti){$q=[TreeIx]::Dup($like);Src $q $s $si;Tgt $q $t $ti;$eb.RootObject.PropertyConnections.Add($q)}
function Field5($eb,$from,$name,$value){$i=$eb.RootObject.Interface.Internal;$id=Get-Id32 $name;foreach($f in $i.Fields){if([int]$f.Id -eq $id){throw "field $name"}};$f=[TreeIx]::Dup($from);$f.Id=$id;$f.Name=Nm $id;$f.Value=$value;$i.Fields.Add($f);$id}
function Math5($eb,$tpl,$code){$m=$tpl;$m.Assembly.FunctionCalls.Clear();$l=$m.Assembly.Instructions;$ty=$l[0].GetType();$et=$l[0].Code.GetType();$l.Clear()
 foreach($c in $code){$x=[Activator]::CreateInstance($ty);$x.Code=[Enum]::Parse($et,'MathOpCode_'+$c[0]);$x.Result=$c[1];$x.Param1=$c[2];$x.Param2=$c[3];$l.Add($x)}
 for($j=0;$j -lt $code.Count;$j++){if("$($m.Assembly.Instructions[$j].Code)" -ne 'MathOpCode_'+$code[$j][0] -or $m.Assembly.Instructions[$j].Param1 -ne $code[$j][2]){throw 'math code'}};Put $eb $m;$m}
$k5Ex=Hx 0x6b7ccce7L;$k5Ac=Hx 0x7dfe5451L;$k5Re=Hx 0x736c68aeL;$k5Pe=Hx 0x55e9538fL;$k5Am=Hx 0x89a8a928L;$k5He=Hx 0x8c1af8deL;$k5Ov=Hx 0xef9b7f29L;$k5In=Hx 0x3c96a82fL;$k5Out=Hx 0x0b87df4bL
$ia=Get-Id32 'Slot5A';$ibb=Get-Id32 'Slot5B';$ic=Get-Id32 'Slot5C';$idd=Get-Id32 'Slot5D'
$st='BFUIVehicleSeatWeaponStatusInfoEntityData'
# big number: the stock primary values pass through a selector that only switches while a slot 5 weapon is in hand
$n='UI/InGame/Hud/Widgets/VehicleStatusInfoWidget';$w=$am.GetEbx($n);$f=Fresh $n $w;$c0n=@($w.Objects).Count;$p0=$script:put5;$pl=$w.RootObject.PropertyConnections;$old=@($pl|%{$_})
$P=Find5 $w $st 'WeaponCategory' 'ID_P_CAT_PRIMARY';$S=Find5 $w $st 'WeaponCategory' 'ID_P_CAT_SECONDARY';$T=Find5 $f $st 'WeaponCategory' 'ID_P_CAT_PRIMARY';$T.WeaponCategory=$cat5;Put $w $T
$like=@($old|?{(Same $_.Source.Internal $P) -and $_.SourceFieldId -eq $k5Ex})[0];$pin=@($old|?{Same $_.Target.Internal $P});if($pin.Count -ne 2 -or !$like){throw 'status inputs'}
foreach($q in $pin){Link $w $q $q.Source.Internal $q.SourceFieldId $T $q.TargetFieldId}
$mt=@($f.Objects|?{$_.GetType().Name -eq 'MathEntityData'});if($mt.Count -ne 5){throw 'math pool'}
$ft5=@($f.Objects|?{$_.GetType().Name -eq 'ConditionalFloatEntityData'});if($ft5.Count -ne 1){throw 'float pool'}
$tm=@($old|?{(Same $_.Source.Internal $P) -and $_.SourceFieldId -eq $k5Am})[0].Target.Internal;$ci=$null;foreach($m in $mt){if(@($m.Assembly.Instructions|?{"$($_.Code)" -eq 'MathOpCode_InputI'}).Count -eq 2){$ci=$m}};if(!$ci){throw 'int selector'}
$mt=@($mt|?{!(Same $_ $ci)})
$sel=Math5 $w $mt[0] @(@('InputB',0,$ia,0),@('InputB',1,$ibb,0),@('AndB',0,0,1),@('Return',0,1,0))
Link $w $like $T $k5Ex $sel $ia;Link $w $like $T $k5Ac $sel $ibb
$pool=@{};$extra5=@($am.GetEbx($n).Objects|?{$_.GetType().Name -eq 'MathEntityData'})+$mt[1..3]
$ei=0;$done=@{}
foreach($q in $old){if(!(Same $q.Source.Internal $P)){continue}
 $k=[int]$q.SourceFieldId
 if(!$done.ContainsKey($k)){
  if($k -eq $k5Am){$ins=@($ci.Assembly.Instructions|?{"$($_.Code)" -like 'MathOpCode_Input*'}|%{[int]$_.Param1});Put $w $ci;Link $w $like $sel $k5Out $ci $ins[0];Link $w $q $T $k $ci $ins[1];Link $w $q $P $k $ci $ins[2];$done[$k]=@($ci,$k5Out)}
  elseif($k -eq $k5Ov){$cf=$ft5[0];Put $w $cf;Link $w $like $sel $k5Out $cf (Hx 0x6b535a76L);Link $w $q $T $k $cf (Hx 0x054de877L);Link $w $q $P $k $cf (Hx 0xadcd4b5cL);$done[$k]=@($cf,(Hx 0xac996e7aL))}
  elseif($k -eq $k5Ac){$m=Math5 $w $extra5[$ei++] @(@('InputB',0,$ia,0),@('InputB',1,$ibb,0),@('InputB',2,$ic,0),@('InputB',3,$idd,0),@('AndB',2,2,3),@('NotB',2,2,0),@('AndB',1,1,2),@('OrB',0,0,1),@('Return',0,1,0))
   Link $w $like $sel $k5Out $m $ia;Link $w $like $P $k5Ac $m $ibb;Link $w $like $T $k5Ex $m $ic;Link $w $like $S $k5Ac $m $idd;$done[$k]=@($m,$k5Out)}
  elseif($k -in $k5Ex,$k5He,$k5In){$m=Math5 $w $extra5[$ei++] @(@('InputB',0,$ia,0),@('InputB',1,$ibb,0),@('InputB',2,$ic,0),@('AndB',1,0,1),@('NotB',0,0,0),@('AndB',2,0,2),@('OrB',0,1,2),@('Return',0,1,0))
   Link $w $like $sel $k5Out $m $ia;Link $w $like $T $k $m $ibb;Link $w $like $P $k $m $ic;$done[$k]=@($m,$k5Out)}
  else{throw "status output $(Nm $k)"}}
 Src $q $done[$k][0] $done[$k][1]}
if($done.Count -ne 6){throw "status outputs $($done.Count)"};$w.Update();Sealed $w ($script:put5-$p0) $c0n;$am.ModifyEbx($n,$w);"slot5 number: $($old.Count) -> $($pl.Count)"
# fifth row: a copy of the stock secondary row, placed behind the two equipment rows
$ne='UI/InGame/HUD/Widgets/VehicleEquipmentInventoryLayoutWidget';$e5=$am.GetEbx($ne);$c0n=@($e5.Objects).Count;$p0=$script:put5;$nq='UI/InGame/HUD/Widgets/VehiclePrimarySecondaryInventoryLayoutWidget';$ps=$am.GetEbx($nq);$pi=$ps.RootObject.Interface.Internal;$ei5=$e5.RootObject.Interface.Internal
$F2=Find5 $ps 'FindVehicleWeaponInLoadoutSlotDataEntityData' 'CategoryToFind' 'ID_P_CAT_SECONDARY';$grp=New-Object Collections.ArrayList;$null=$grp.Add($F2)
function InG($o){foreach($z in $grp){if(Same $z $o){return $true}};$false}
$all=@($ps.RootObject.PropertyConnections|%{$_})+@($ps.RootObject.EventConnections|%{$_})
do{$g0=$grp.Count;foreach($q in $all){$a=$q.Source.Internal;$b=$q.Target.Internal;if((Same $a $pi) -or (Same $b $pi)){continue};$x=InG $a;$y=InG $b;if($x -and !$y){$null=$grp.Add($b)};if($y -and !$x){$null=$grp.Add($a)}}}while($grp.Count -ne $g0)
"slot5 row objects $($grp.Count) $(@($grp|%{$_.GetType().Name}|sort) -join ' ')";if($grp.Count -ne 11){throw 'row objects'}
$wr=@($grp|?{$_.GetType().Name -eq 'UIElementWidgetReferenceEntityData'});if($wr.Count -ne 1 -or "$($wr[0].InstanceName)" -ne 'VehicleSecondary'){throw 'row widget'};$wr=$wr[0]
$F2.CategoryToFind=$cat5;$wr.InstanceName='VehicleSlot5';$wr.InstanceNameHash=Get-PlainHash 'vehicleslot5'
$pf5=@{};foreach($x in $pi.Fields){$pf5[[int]$x.Id]=$x}
$map=@{};$fr=Field5 $e5 $pf5[(Hx 0x7b787bd4L)] 'Slot5IsReloading' 'Boolean False';$fp=Field5 $e5 $pf5[(Hx 0xa8fc1b35L)] 'Slot5ReloadPercent' '';$fa=Field5 $e5 $pf5[(Hx 0x117c9269L)] 'Slot5IsActive' 'Boolean False'
$fk=Field5 $e5 $pf5[(Hx 0xf79143d0L)] 'Slot5Key' 'InputConceptIdentifiers ConceptSelectInventoryItem5';$fq=Field5 $e5 $pf5[(Hx 0xf79143d6L)] 'Slot5PadKey' 'InputConceptIdentifiers ConceptSwitchInventoryItem'
$map[(Hx 0x7b787bd4L)]=$fr;$map[(Hx 0xa8fc1b35L)]=$fp;$map[(Hx 0x117c9269L)]=$fa;$map[(Hx 0xf79143d0L)]=$fk;$map[(Hx 0xf79143d6L)]=$fq
$have=@{};foreach($x in $ei5.Fields){$have[[int]$x.Id]=1};foreach($o in $grp){Put $e5 $o};$cn=0
foreach($q in @($ps.RootObject.PropertyConnections|%{$_})){$a=$q.Source.Internal;$b=$q.Target.Internal;if(InG $b){if(Same $a $pi){$id=[int]$q.SourceFieldId;if($map.ContainsKey($id)){$id=$map[$id]};if(!$have[$id]){throw "row input $(Nm $id)"};Src $q $ei5 $id}elseif(!(InG $a)){throw 'row link'};$e5.RootObject.PropertyConnections.Add($q);$cn++}}
foreach($q in @($ps.RootObject.EventConnections|%{$_})){if((InG $q.Source.Internal) -and (InG $q.Target.Internal)){$e5.RootObject.EventConnections.Add($q);$cn+=100}}
$ly=$e5.RootObject.Object.Internal.Layers[0].Internal;if($ly.Elements.Count -ne 2){throw 'row layer'};$last=$ly.Elements[1].Internal;$ly.Elements.Add((Rf $wr))
$lk=@($e5.RootObject.LinkConnections|?{Same $_.Target.Internal $last});if($lk.Count -ne 1){throw 'row layout link'};$x=[TreeIx]::Dup($lk[0]);$x.Target=Rf $wr;$e5.RootObject.LinkConnections.Add($x);$e5.Update();Sealed $e5 ($script:put5-$p0) $c0n;$am.ModifyEbx($ne,$e5);"slot5 row links $cn"
# the parent feeds the new row; with a slot 5 weapon on board the MG takes the highlight from the still loading gun
$np='UI/Ingame/Hud/Widgets/VehicleInventoryLayoutWidget';$w=$am.GetEbx($np);$f=Fresh $np $w;$c0n=@($w.Objects).Count;$p0=$script:put5;$pl=$w.RootObject.PropertyConnections;$old=@($pl|%{$_});$evs=@($w.RootObject.EventConnections|%{$_})
$P=Find5 $w $st 'WeaponCategory' 'ID_P_CAT_PRIMARY';$S=Find5 $w $st 'WeaponCategory' 'ID_P_CAT_SECONDARY';$T=Find5 $f $st 'WeaponCategory' 'ID_P_CAT_SECONDARY';$T.WeaponCategory=$cat5;Put $w $T
$eq=@($w.Objects|?{$_.GetType().Name -eq 'UIElementWidgetReferenceEntityData' -and "$($_.InstanceName)" -eq 'VehicleEquipments'});if($eq.Count -ne 1 -or $eq[0].Blueprint.External.FileGuid -ne $am.GetEbxEntry($ne).Guid){throw 'equipment widget'};$eq=$eq[0]
$sin=@($old|?{Same $_.Target.Internal $S});if($sin.Count -ne 2){throw 'row status inputs'};foreach($q in $sin){Link $w $q $q.Source.Internal $q.SourceFieldId $T $q.TargetFieldId}
$m1=@($old|?{(Same $_.Source.Internal $S) -and $_.TargetFieldId -eq (Hx 0x117c9269L)});$m2=@($old|?{(Same $_.Source.Internal $S) -and $_.TargetFieldId -eq (Hx 0xa8fc1b35L)});$m3=@($old|?{(Same $_.Source.Internal $S) -and $_.TargetFieldId -eq (Hx 0x7b787bd4L)});if($m1.Count -ne 1 -or $m2.Count -ne 1 -or $m3.Count -ne 1){throw 'row feeds'}
Link $w $m1[0] $T $k5Ac $eq $fa;Link $w $m2[0] $T $k5Pe $eq $fp
$cb=@($old|?{(Same $_.Source.Internal $S) -and $_.SourceFieldId -eq $k5Ac -and $_.Target.Internal.GetType().Name -eq 'CompareBoolEntityData'});if($cb.Count -ne 1){throw 'row wake up'};$c0=$cb[0].Target.Internal;$c5=[TreeIx]::Dup($c0);Put $w $c5;Link $w $cb[0] $T $k5Ac $c5 $cb[0].TargetFieldId
$ev=@($evs|?{Same $_.Source.Internal $c0});if($ev.Count -ne 1){throw 'row wake event'};$x=[TreeIx]::Dup($ev[0]);$x.Source=Rf $c5;$w.RootObject.EventConnections.Add($x)
$pa=@($old|?{(Same $_.Source.Internal $P) -and $_.TargetFieldId -eq (Hx 0x7f51ee1fL)});if($pa.Count -ne 1){throw 'primary highlight'};$like=$pa[0];$mt=@($f.Objects|?{$_.GetType().Name -eq 'MathEntityData'})
$m=Math5 $w $mt[0] @(@('InputB',0,$ia,0),@('InputB',1,$ibb,0),@('InputB',2,$ic,0),@('AndB',1,1,2),@('NotB',1,1,0),@('AndB',0,0,1),@('Return',0,1,0))
$lm=@($old|?{(Same $_.Source.Internal $S) -and $_.Target.Internal.GetType().Name -eq 'AndEntityData'})[0];if(!$lm){throw 'logic link'}
Link $w $lm $P $k5Ac $m $ia;Link $w $lm $T $k5Ex $m $ibb;Link $w $lm $S $k5Ac $m $ic;Src $like $m $k5Out
# a loading bar is only shown for the gun in hand when a slot 5 weapon is involved; other vehicles keep the stock bar
$b5=Math5 $w $mt[1] @(@('InputB',0,$ia,0),@('InputB',1,$ibb,0),@('AndB',0,0,1),@('Return',0,1,0));Link $w $lm $T $k5Re $b5 $ia;Link $w $lm $T $k5Ac $b5 $ibb;Link $w $m3[0] $b5 $k5Out $eq $fr
$b1=Math5 $w $mt[2] @(@('InputB',0,$ia,0),@('InputB',1,$ibb,0),@('InputB',2,$ic,0),@('AndB',1,1,2),@('NotB',1,1,0),@('AndB',0,0,1),@('Return',0,1,0))
$pb=@($old|?{(Same $_.Source.Internal $P) -and $_.SourceFieldId -eq $k5Re -and $_.Target.Internal.GetType().Name -eq 'UIElementWidgetReferenceEntityData'});if($pb.Count -ne 1){throw "primary bar $($pb.Count)"}
Link $w $lm $P $k5Re $b1 $ia;Link $w $lm $T $k5Ex $b1 $ibb;Link $w $lm $T $k5Ac $b1 $ic;Src $pb[0] $b1 $k5Out
$w.Update();Sealed $w ($script:put5-$p0) $c0n;$am.ModifyEbx($np,$w);"slot5 bar: $($old.Count) -> $($pl.Count)"
}
$ac.Update();$am.ModifyEbx($md,$ac)
# three shared atlases: only empty pixels are used, every stock icon keeps its bytes
function Set-Atlas($res,$file){
 $q=$am.GetType().GetMethod('GetResAs').MakeGenericMethod([FrostySdk.Resources.Texture]).Invoke($am,@($am.GetResEntry($res),$null))
 $d=[IO.File]::ReadAllBytes($file);if($d.Length -ne $q.ChunkSize){throw "atlas $res"};if(!$am.ModifyChunk($q.ChunkId,$d,$null)){"atlas note $res"}
}
function Set-Uv($o,$u0,$v0,$u1,$v1,$a,$b){$o.$a.x=[single]$u0;$o.$a.y=[single]$v0;$o.$b.x=[single]$u1;$o.$b.y=[single]$v1}
Set-Atlas 'ui/textures/uivehicleiconswin32' "$dir\converted-v29\uiveh.bc3"
Set-Atlas 'ui/shared/texturemappings/vehicledeploytexturestinywin32' "$dir\converted-v29\tiny.bc3"
Set-Atlas 'ui/static/sharediconswin32' "$dir\converted-v29\shared.rgba"
foreach($mp9 in @('UI/Textures/UIVehicleIcons','LightTank','TigerE',.5234375,.2734375,.7734375,.3984375),@('UI/Shared/TextureMappings/VehicleDeployTexturesTiny','vehicles.Renault','vehicles.TigerE',.90625,.78125,.96875,.90625)){
 $x9=$am.GetEbx($mp9[0]);$y9=@($am.GetEbx($mp9[0]).RootObject.Output|?{"$($_.Id)" -eq $mp9[1]});if($y9.Count -ne 1){throw 'map row'}
 $y9[0].Id=$mp9[2];Set-Uv $y9[0] $mp9[3] $mp9[4] $mp9[5] $mp9[6] 'Min' 'Max';$x9.RootObject.Output.Add($y9[0]);$x9.Update();$am.ModifyEbx($mp9[0],$x9)
}
$x9=$am.GetEbx('UI/Static/SharedIcons');$y9=@($am.GetEbx('UI/Static/SharedIcons').RootObject.Icons|?{"$($_.Name)" -eq 'vehicles.Renault'});if($y9.Count -ne 1){throw 'hud icon'}
$y9[0].Name='vehicles.TigerE';Set-Uv $y9[0].States[0].TextureInfos[0] .9375 .0078125 .953125 .0234375 'MinUv' 'MaxUv'
$x9.RootObject.Icons.Add($y9[0]);$x9.Update();$am.ModifyEbx('UI/Static/SharedIcons',$x9)
# deploy screen preview: the tiger is entry 22 of the shared vehicle list
if("$($all.RootObject.Bundles.Count)" -ne '23'){throw "vehicle list $($all.RootObject.Bundles.Count)"}
$vp='UI/Ingame/Deploy/Logic/VehiclePresentationPrefab';$x9=$am.GetEbx($vp)
$h9=@($x9.Objects|?{$_.SelectionItemGroups});if($h9.Count -ne 1){throw 'preview map'};$m9=$h9[0].SelectionItemGroups;$g9=@(@($am.GetEbx($vp).Objects|?{$_.SelectionItemGroups}).SelectionItemGroups|?{"$($_.GroupName)" -eq 'lighttank'});if($g9.Count -ne 1){throw 'preview group'}
$g9[0].GroupName='tigere';foreach($z9 in $g9[0].Variations){$z9.ItemId='tigere';$z9.MappedIndex=22}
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
   if($si -ge 6){$ents.RemoveAt($r9);continue}
   $row.VariationAssetNameHash=$skins[$si].Hash
   for($k9=0;$k9 -lt 5;$k9++){$im=[FrostySdk.IO.EbxImportReference]::new();$im.FileGuid=$skins[$si].Var.FileGuid;$im.ClassGuid=$tplVar[$k9];$row.Materials[$k9].MaterialVariation=[FrostySdk.Ebx.PointerRef]::new($im)}
   $si++
  }
  "skin rows $si wreck rows $wr9 entries $($ents.Count)";if($si -ne 6 -or $wr9 -ne 1){throw 'variation rows'}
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
  for($k=0;$k -lt $arr.Count;$k++){
   $imp=$arr[$k].External
   if($imp.FileGuid -eq $wbGuid){$imp.FileGuid=$wbp.FileGuid;if($imp.ClassGuid -eq $wbRoot){$imp.ClassGuid=$wbp.RootInstanceGuid};$arr[$k]=[FrostySdk.Ebx.PointerRef]::new($imp);"registry wreck $((++$n9))"}
   if($imp.FileGuid -eq $am.GetEbxEntry($sd+'Prefab').Guid){
    $isRoot=$imp.ClassGuid -eq $am.GetEbx($sd+'Prefab').RootInstanceGuid;$imp.FileGuid=$sfab.FileGuid
    if($isRoot){$imp.ClassGuid=$sfab.RootInstanceGuid};$arr[$k]=[FrostySdk.Ebx.PointerRef]::new($imp);"registry sound entry $isRoot"
   }
   if($imp.FileGuid -eq $xs_g){$imp.FileGuid=$xs.FileGuid;if($imp.ClassGuid -eq $xs_rt){$imp.ClassGuid=$xs.RootInstanceGuid}elseif($imp.ClassGuid -eq $xs_og){$imp.ClassGuid=$xs_ig}else{throw 'registry smoke'};$arr[$k]=[FrostySdk.Ebx.PointerRef]::new($imp);"registry smoke"}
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
 $c.H32=if($id -eq $t.ChunkId){[int]$t.AssetNameHash}else{[int]$m.NameHash}
 $c.ModifiedEntry.H32=$c.H32
}
"track rows $tkRows"
if($tkRows -lt 1){throw 'no track variation row'}
foreach($q in $trackChunks){$c=$am.GetChunkEntry($q[0]);$c.H32=[BitConverter]::ToInt32([BitConverter]::GetBytes([uint32]$q[1]),0);$c.ModifiedEntry.H32=$c.H32}
$proj.ModSettings.Title='Tiger E - independent vehicle test'
$nc=$am.GetChunkEntry($nt.ChunkId)
$nc.H32=[BitConverter]::ToInt32([BitConverter]::GetBytes([uint32]$nt.AssetNameHash),0)
$nc.ModifiedEntry.H32=$nc.H32
$proj.ModSettings.Version='0.76'
$proj.ModSettings.Description='Offline prototype. Experimental seventh tank slot.'
