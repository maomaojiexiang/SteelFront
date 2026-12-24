# (0.8140/0.8141 test) deploy screen tank number: the menu only counts vehicles of its own points, so after a sector change it started at 10/5 again although
#   tanks of the earlier sectors were still alive. One counter per team and later sector: 10/5 minus living tanks from all earlier sectors' points
#   (OnSpawned -1, OnDestroyed +1), synced to the clients and fed to the menu cap of that sector's points. The sector's own tanks are taken off by the menu itself.
if(-not $pkGM -or -not $svPt){throw 'livecount: needs packspawn and sweep'}
$lvSp=0xc2311cdeL;$lvDe=0xa96f26e7L
# 1) our three deploy prefabs pass both signals outward
foreach($p in $pkGH,$pkGM,$pkSH,$pkSM){
 $n=$p.RootObject.Name.ToString();$x=$am.GetEbx($n);$r=$x.RootObject;$if=@($x.Objects|?{$_.GetType().Name -eq 'InterfaceDescriptorData'})
 $c0=@($r.EventConnections|?{(SvU $_.SourceEvent.Id) -eq $lvSp});if($if.Count -ne 1 -or $c0.Count -ne 2 -or $if[0].OutputEvents.Count){throw "livecount: $n template $($if.Count)/$($c0.Count)"};$c0=$c0[0];$e0=$r.EventConnections.Count
 foreach($id in $lvSp,$lvDe){
  $d=[Activator]::CreateInstance(($if[0].OutputEvents.GetType().GetGenericArguments()[0]));$d.Id=(SvI $id);$if[0].OutputEvents.Add($d)
  $c=[Activator]::CreateInstance($c0.GetType());$c.Source=$c0.Source;$c.Target=[FrostySdk.Ebx.PointerRef]::new($if[0])
  $a=[Activator]::CreateInstance($c0.SourceEvent.GetType());$a.Id=(SvI $id);$b=[Activator]::CreateInstance($c0.TargetEvent.GetType());$b.Id=(SvI $id);$c.SourceEvent=$a;$c.TargetEvent=$b
  $c.TargetType=[Enum]::Parse($c.TargetType.GetType(),'EventConnectionTargetType_Server');$r.EventConnections.Add($c)}
 $x.Update();$am.ModifyEbx($n,$x);$z=$am.GetEbx($n);$zi=@($z.Objects|?{$_.GetType().Name -eq 'InterfaceDescriptorData'})[0]
 if($zi.OutputEvents.Count -ne 2 -or $z.RootObject.EventConnections.Count -ne $e0+2){throw "livecount: $n re-read"}}
# 2) the points of each sector, in the order the sectors are played
$lvG=@{1=@();2=@()};$lvB='xpack2/levels/mp/mp_valley/breakthrough0'
foreach($ln in 'layer1_breakthrough0_attackerhq','layer3_breakthrough0_sector1','layer4_breakthrough0_sector2','layer5_breakthrough0_sector3','layer6_breakthrough0_sector4'){
 $le=$am.GetEbxEntry("$lvB/$ln");$t=@{1=@();2=@()};foreach($o in $am.GetEbx("$lvB/$ln").Objects){if($o.GetType().Name -ne 'SpatialPrefabReferenceObjectData' -or "$($o.Blueprint.Type)" -ne 'External'){continue}
  $f=$o.Blueprint.External.FileGuid;$k=if($f -eq $pkGH.FileGuid -or $f -eq $pkGM.FileGuid){1}elseif($f -eq $pkSM.FileGuid -or $f -eq $pkSH.FileGuid){2}else{0};if($k){$t[$k]+=(SvRef $le.Guid $o.GetInstanceGuid().ExportedGuid)}}
 foreach($k in 1,2){if($t[$k].Count){$lvG[$k]+=,@($ln,$t[$k])}}}
foreach($k in 1,2){$w=@{1=10;2=5}[$k];if($lvG[$k].Count -ne 4 -or @($lvG[$k]|?{$_[1].Count -ne $w}).Count){throw "livecount: team$k groups $(@($lvG[$k]|%{"$($_[0]):$($_[1].Count)"}) -join ' ')"}}
# 3) counters in the attacker HQ layer, wires on BREAKTHROUGH0
$tI=$null;$tS=$null;foreach($o in $am.GetEbx('Gameplay/GameModes/Core').Objects){if($o.GetType().Name -eq 'SyncedIntEntityData'){$tS=$o;break}}
foreach($o in $am.GetEbx('Gameplay/VehicleSpawnerPrefabs/TransportVehicleDistribution/TransportVehicleDistributionSystem').Objects){if($o.GetType().Name -eq 'IntEntityData' -and "$($o.Realm)" -eq 'Realm_Server'){$tI=$o;break}};
# (0.8141) a new attacker wave removes every vehicle without OnDestroyed (measured in 0.8140: 13 tanks stayed counted), so the counters start again on the mode hub's DefendersWin (wave lost) and RoundStarted (next attack; 0.8141 used 87ebf1b0 by mistake, which only fires at the first start), as the stock narrative logic does
$tH=$null;$lvHub=[guid]'d261139b-487d-11e4-b6a1-f6c7d65f52d6';foreach($o in $am.GetEbx('Gameplay/VehicleSpawnerPrefabs/SpawnerPrefab').Objects){if($o.GetType().Name -eq 'SchematicChannelEntityData' -and "$($o.Channel.Type)" -eq 'External' -and $o.Channel.External.FileGuid -eq $lvHub){$tH=$o;break}}
if(!$tI -or !$tS -or !$tH){throw 'livecount: templates'};if($tH.InputProperties.Count+$tH.OutputProperties.Count+$tH.InputRefProperties.Count+$tH.OutputRefProperties.Count){throw 'livecount: hub template'}
$lnF="$lvB/layer1_breakthrough0_attackerhq";$le=$am.GetEbxEntry($lnF);$ly=$am.GetEbx($lnF);$n0=@($ly.Objects).Count;$mx=0;foreach($o in $ly.Objects){$g=$o.GetInstanceGuid();if($g.InternalId -gt $mx){$mx=$g.InternalId}}
$svX=$am.GetEbx($svN);$svR=$svX.RootObject;$p0=$svR.PropertyConnections.Count;$e0=$svR.EventConnections.Count;$lvSync=@();$np=0;$ne=0
$hb=SvClone $tH;$mx++;$ng=[guid]::NewGuid();$hb.SetInstanceGuid([FrostySdk.Ebx.AssetClassGuid]::new($ng,$mx));$hb.Flags=[uint32]([BitConverter]::ToUInt32($ng.ToByteArray(),0) -band 0x01ffffff);$ly.AddObject($hb);$ly.RootObject.Objects.Add([FrostySdk.Ebx.PointerRef]::new($hb));$lvH=SvRef $le.Guid $ng
foreach($k in 1,2){$cap=@{1=10;2=5}[$k];$fld=@{1=0x2f6cbdb5;2=0x2f6cbdb6}[$k]
 for($g=1;$g -lt 4;$g++){
  $in=SvClone $tI;$in.DefaultValue=$cap;$in.IncDecValue=1;$sy=SvClone $tS;$sy.Min=0;$sy.Max=[int]$cap;$rf=@()
  foreach($z in @(@($in,0x04000000),@($sy,0x10000000))){$mx++;$ng=[guid]::NewGuid();$z[0].SetInstanceGuid([FrostySdk.Ebx.AssetClassGuid]::new($ng,$mx));$z[0].Flags=[uint32]($z[1] -bor ([BitConverter]::ToUInt32($ng.ToByteArray(),0) -band 0x01ffffff));$ly.AddObject($z[0]);$ly.RootObject.Objects.Add([FrostySdk.Ebx.PointerRef]::new($z[0]));$rf+=(SvRef $le.Guid $ng)}
  SvE $lvH 0xe0f4def9L $rf[0] 0x0db4b330;SvE $lvH 0xd5f7df86L $rf[0] 0x0db4b330;$ne+=2;$lvSync+=$rf[1];SvP $rf[0] 0x0d6ef36e $rf[1] 0x00597302;$np++
  for($q=0;$q -lt $g;$q++){foreach($pt in $lvG[$k][$q][1]){SvE $pt $lvSp $rf[0] 0xe86ad562L;SvE $pt $lvDe $rf[0] 0x67881204;$ne+=2}}
  foreach($pt in $lvG[$k][$g][1]){SvP $rf[1] 0x0b87df4b $pt $fld;$svR.PropertyConnections[$svR.PropertyConnections.Count-1].Flags=[uint32]17;$np++}
  "livecount: team$k $($lvG[$k][$g][0]) cap $cap minus living tanks of $g earlier sector(s)"}}
$ly.Update();$am.ModifyEbx($lnF,$ly);if(@($am.GetEbx($lnF).Objects).Count -ne $n0+13){throw 'livecount: layer re-read'}
$svX.Update();$am.ModifyEbx($svN,$svX);$z=$am.GetEbx($svN).RootObject;if($np -ne 51 -or $ne -ne 192 -or $z.PropertyConnections.Count -ne $p0+$np -or $z.EventConnections.Count -ne $e0+$ne){throw "livecount: connections $np/$ne"}
# 4) synced values must be in the level's network registry
$rn="${lvB}_networkregistry_Win32";$rg=$am.GetEbx($rn);$r0=$rg.RootObject.Objects.Count;foreach($s in $lvSync){$rg.RootObject.Objects.Add($s)};$rg.Update();$am.ModifyEbx($rn,$rg);if($am.GetEbx($rn).RootObject.Objects.Count -ne $r0+6){throw 'livecount: registry'}
"livecount: BREAKTHROUGH0 +$np property, +$ne event connections, registry +6"
