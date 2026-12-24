# (0.8145 test) at most 4 living Tigers on the attacker side over all sectors, counted by the vehicle that really spawned, not by the point it came from.
#   In our heavy deploy prefab SelectionMapping hands the chosen tank class (39093034) to the bundle collection. On OnSpawned it is compared with the Tiger's class:
#   equal -> "heavy out" event and the latch goes on, else the latch goes off. On OnDestroyed the latch decides whether "heavy lost" is sent. A wave change removes
#   vehicles without OnDestroyed: the counter is reset like the others and the latch is set anew by the next spawn. At 4 only the mixed points close; the Pz IV points stay open.
if(-not $scC -or -not $lvG){throw 'heavycap: needs spawncap'}
# (0.8146) the same for the defenders: at most 2 living IS-2
foreach($hk in @(@('tigere','Tiger_E',4,$pkGH,16),@('is2','Custom_IS2',2,$pkSH,8))){
$hcUp=0x5a7e4801L;$hcDn=0x5a7e4802L;$hcCap=$hk[2];$hcIx=[int]$pkGrp[$hk[0]].Variations[0].MappedIndex;if($pkBn[$hk[0]] -notlike "*$($hk[1])"){throw 'heavycap: class'}
$n=$hk[3].RootObject.Name.ToString();$x=$am.GetEbx($n);$r=$x.RootObject
function Hc-One($kind){$o=@($x.Objects|?{$_.GetType().Name -eq $kind});if($o.Count -ne 1){throw "heavycap: $kind $($o.Count)"};$o[0]}
$if=Hc-One 'InterfaceDescriptorData';$in=Hc-One 'SpatialPrefabReferenceObjectData';$sm=Hc-One 'SelectionMappingEntityData'
$ix=@($r.PropertyConnections|?{"$($_.Source.Type)" -eq 'Internal' -and $_.Source.Internal -eq $sm});if($ix.Count -ne 1 -or (SvU $ix[0].SourceFieldId) -ne 0x39093034){throw 'heavycap: class output'}
$scCB=$null;foreach($o in $am.GetEbx('Gameplay/GameModes/Breakthrough/Breakthrough').Objects){if($o.GetType().Name -eq 'CompareBoolEntityData' -and "$($o.Realm)" -eq 'Realm_Server'){$scCB=$o;break}};if(!$scCB){throw 'heavycap: CompareBool'}
$cm=SvClone $scC;$cm.A=0;$cm.B=$hcIx;$cm.TriggerOnPropertyChange=$false;$cm.TriggerOnStart=$false
$la=SvClone $scB;$la.DefaultValue=$false;$cb=SvClone $scCB;foreach($q in 'TriggerOnPropertyChange','TriggerOnStart'){if($cb.GetType().GetProperty($q)){$cb.$q=$false}}
$mx=0;foreach($o in $x.Objects){$g=$o.GetInstanceGuid();if($g.InternalId -gt $mx){$mx=$g.InternalId}}
foreach($z in $cm,$la,$cb){$mx++;$ng=[guid]::NewGuid();$z.SetInstanceGuid([FrostySdk.Ebx.AssetClassGuid]::new($ng,$mx));$z.Flags=[uint32](($z.Flags -band 0xfe000000L) -bor ([BitConverter]::ToUInt32($ng.ToByteArray(),0) -band 0x01ffffff));$x.AddObject($z);$r.Objects.Add([FrostySdk.Ebx.PointerRef]::new($z))}
$p0=$r.PropertyConnections.Count;$e0=$r.EventConnections.Count;$o0=$if.OutputEvents.Count;$tp=$r.PropertyConnections[0];$te=$r.EventConnections[0]
function Hc-P($s,$sf,$t,$tf){$c=[Activator]::CreateInstance($tp.GetType());$c.Source=[FrostySdk.Ebx.PointerRef]::new($s);$c.Target=[FrostySdk.Ebx.PointerRef]::new($t);$c.SourceFieldId=(SvI $sf);$c.TargetFieldId=(SvI $tf);$c.Flags=[uint32]3;$r.PropertyConnections.Add($c)}
function Hc-E($s,$se,$t,$tv){$c=[Activator]::CreateInstance($te.GetType());$c.Source=[FrostySdk.Ebx.PointerRef]::new($s);$c.Target=[FrostySdk.Ebx.PointerRef]::new($t);$a=[Activator]::CreateInstance($te.SourceEvent.GetType());$a.Id=(SvI $se);$b=[Activator]::CreateInstance($te.TargetEvent.GetType());$b.Id=(SvI $tv);$c.SourceEvent=$a;$c.TargetEvent=$b;$c.TargetType=[Enum]::Parse($c.TargetType.GetType(),'EventConnectionTargetType_Server');$r.EventConnections.Add($c)}
foreach($id in $hcUp,$hcDn){$d=[Activator]::CreateInstance(($if.OutputEvents.GetType().GetGenericArguments()[0]));$d.Id=(SvI $id);$if.OutputEvents.Add($d)}
Hc-P $sm 0x39093034 $cm 0x0002b5e4;Hc-P $la 0x0d6ef36e $cb 0x7c80c0cbL
Hc-E $in $lvSp $cm 0x00597302;Hc-E $cm 0x0b87bd3b $la 0xa4253151L;Hc-E $cm 0x7c7f159a $la 0x27d4023a;Hc-E $cm 0x0b87bd3b $if $hcUp
Hc-E $in $lvDe $cb 0x00597302;Hc-E $cb 0xaa8e5552L $if $hcDn;Hc-E $cb 0xaa8e5552L $la 0x27d4023a
$x.Update();$am.ModifyEbx($n,$x);$z=$am.GetEbx($n);if($z.RootObject.PropertyConnections.Count -ne $p0+2 -or $z.RootObject.EventConnections.Count -ne $e0+7 -or @($z.Objects|?{$_.GetType().Name -eq 'InterfaceDescriptorData'})[0].OutputEvents.Count -ne $o0+2){throw 'heavycap: prefab re-read'}
"heavycap: $n counts tank class $hcIx only"
# 2) counter, compare, switch and AND with the team switch, in the attacker HQ layer
$hcA=$null;foreach($o in $am.GetEbx($pkM.RootObject.Name.ToString()).Objects){if($o.GetType().Name -eq 'AndEntityData' -and "$($o.Realm)" -eq 'Realm_Server' -and [int]$o.InputCount -eq 2){$hcA=$o;break}};if(!$hcA){throw 'heavycap: And template'}
$hp=@();foreach($ln in 'layer1_breakthrough0_attackerhq','layer3_breakthrough0_sector1','layer4_breakthrough0_sector2','layer5_breakthrough0_sector3','layer6_breakthrough0_sector4'){$l2=$am.GetEbxEntry("$lvB/$ln")
 foreach($o in $am.GetEbx("$lvB/$ln").Objects){if($o.GetType().Name -eq 'SpatialPrefabReferenceObjectData' -and "$($o.Blueprint.Type)" -eq 'External' -and $o.Blueprint.External.FileGuid -eq $hk[3].FileGuid){$hp+=(SvRef $l2.Guid $o.GetInstanceGuid().ExportedGuid)}}}
if($hp.Count -ne $hk[4]){throw "heavycap: mixed points $($hp.Count)"}
$le=$am.GetEbxEntry($lnF);$ly=$am.GetEbx($lnF);$n0=@($ly.Objects).Count;$mx=0;foreach($o in $ly.Objects){$g=$o.GetInstanceGuid();if($g.InternalId -gt $mx){$mx=$g.InternalId}}
$svX=$am.GetEbx($svN);$svR=$svX.RootObject;$p0=$svR.PropertyConnections.Count;$e0=$svR.EventConnections.Count
$i1=SvClone $scI;$i1.DefaultValue=$hcCap;$i1.IncDecValue=1;$c1=SvClone $scC;$c1.A=[int]$hcCap;$c1.B=0;$c1.TriggerOnPropertyChange=$true;$c1.TriggerOnStart=$false;$b1=SvClone $scB;$b1.DefaultValue=$true;$a1=SvClone $hcA;$rf=@()
foreach($z in $i1,$c1,$b1,$a1){$mx++;$ng=[guid]::NewGuid();$z.SetInstanceGuid([FrostySdk.Ebx.AssetClassGuid]::new($ng,$mx));$z.Flags=[uint32](($z.Flags -band 0xfe000000L) -bor ([BitConverter]::ToUInt32($ng.ToByteArray(),0) -band 0x01ffffff));$ly.AddObject($z);$ly.RootObject.Objects.Add([FrostySdk.Ebx.PointerRef]::new($z));$rf+=(SvRef $le.Guid $ng)}
SvE $lvH 0xe0f4def9L $rf[0] 0x0db4b330;SvE $lvH 0xd5f7df86L $rf[0] 0x0db4b330;SvP $rf[0] 0x0d6ef36e $rf[1] 0x0002b5e4;SvE $rf[1] 0x0b87bdd8 $rf[2] 0xa4253151L;SvE $rf[1] 0x7c7f6a47 $rf[2] 0x27d4023a;SvP $rf[2] 0x0d6ef36e $rf[3] 0x0b87d373
$ms=0;$tb=$null;foreach($pt in $hp){SvE $pt $hcUp $rf[0] 0xe86ad562L;SvE $pt $hcDn $rf[0] 0x67881204
 $w=@($svR.PropertyConnections|?{"$($_.Target.Type)" -eq 'External' -and $_.Target.External.ClassGuid -eq $pt.External.ClassGuid -and $_.Target.External.FileGuid -eq $pt.External.FileGuid -and (SvU $_.TargetFieldId) -eq $scF});if($w.Count -ne 1){throw "heavycap: point switch $($w.Count)"}
 if(!$tb){$tb=$w[0].Source}elseif($tb.External.ClassGuid -ne $w[0].Source.External.ClassGuid){throw 'heavycap: two team switches'};$w[0].Source=$rf[3];$w[0].SourceFieldId=(SvI 0x0b87df4b);$ms++}
SvP $tb 0x0d6ef36e $rf[3] 0x0b87d370
$ly.Update();$am.ModifyEbx($lnF,$ly);if(@($am.GetEbx($lnF).Objects).Count -ne $n0+4){throw 'heavycap: layer re-read'}
$svX.Update();$am.ModifyEbx($svN,$svX);$z=$am.GetEbx($svN).RootObject;if($z.PropertyConnections.Count -ne $p0+3 -or $z.EventConnections.Count -ne $e0+4+2*$hk[4]){throw 'heavycap: connections'}
"heavycap: at most $hcCap living $($hk[0]), $ms mixed points close at the limit, the medium points stay open"
}
