# (0.8143 test) hard limit on living tanks per team: 10 attackers / 5 defenders over ALL sectors. The type caps on the spawn points do not stop bots after a
#   sector change (measured: 8 Soviet tanks, cap 5). One server counter per team over every point; at 0 the points' SpawnAllowed goes false, above 0 true again.
#   Same wiring as stock: Breakthrough CompareInt -> Bool SetTrue/SetFalse, SpawnerPrefab_SuperHeavyTank Bool.Value -> SpawnAllowed. Living tanks are not touched.
if(-not $lvH -or $lvG[1].Count -ne 4){throw 'spawncap: needs livecount'}
$scF=0x6d6b3ac6L
# 1) our three deploy prefabs take SpawnAllowed and hand it to the inner spawner
$scT=$null;foreach($o in $pkM.Objects){if($o.GetType().Name -eq 'InterfaceDescriptorData'){foreach($f in $o.Fields){if("$($f.Name)" -in 'SpawnAllowed','0x6d6b3ac6'){$scT=$f}}}}
if(!$scT){throw 'spawncap: inner prefab has no SpawnAllowed field'};"spawncap: inner field default '$($scT.Value)' access $($scT.AccessType)"
# (0.8144) SpawnAllowed alone is only stored by the game, spawning never looks at it (0.8143: switch off, bots spawned anyway). Enabled is what a sector change uses:
#   closed points spawn nothing and their living tanks stay. So inside our two inner prefabs Enabled = stock value AND SpawnAllowed (default True, so clients keep the menu)
foreach($p in $pkM,$pkH){
 $n=$p.RootObject.Name.ToString();$x=$am.GetEbx($n);$r=$x.RootObject;$if=@($x.Objects|?{$_.GetType().Name -eq 'InterfaceDescriptorData'})[0];$vs=@($x.Objects|?{$_.GetType().Name -eq 'VehicleSpawnReferenceObjectData'})[0]
 $c0=@($r.PropertyConnections|?{"$($_.Target.Type)" -eq 'Internal' -and $_.Target.Internal -eq $vs -and (SvU $_.TargetFieldId) -eq 0x0028a000});if($c0.Count -ne 1 -or $c0[0].Source.Internal.GetType().Name -ne 'AndEntityData'){throw "spawncap: $n Enabled wire"};$c0=$c0[0];$an=$c0.Source.Internal
 $fd=@($if.Fields|?{"$($_.Name)" -in 'SpawnAllowed','0x6d6b3ac6'});if($fd.Count -ne 1){throw "spawncap: $n field"};$fd[0].Value=[FrostySdk.Ebx.CString]::new('Boolean True')
 $nw=SvClone $an;$mx=0;foreach($o in $x.Objects){$g=$o.GetInstanceGuid();if($g.InternalId -gt $mx){$mx=$g.InternalId}};$ng=[guid]::NewGuid();$nw.SetInstanceGuid([FrostySdk.Ebx.AssetClassGuid]::new($ng,$mx+1));$nw.Flags=[uint32](($an.Flags -band 0xfe000000L) -bor ([BitConverter]::ToUInt32($ng.ToByteArray(),0) -band 0x01ffffff))
 $x.AddObject($nw);$r.Objects.Add([FrostySdk.Ebx.PointerRef]::new($nw));$k0=$r.PropertyConnections.Count
 foreach($q in @(@($an,0x0b87df4b,0x0b87d370),@($if,0x6d6b3ac6,0x0b87d373))){$c=[Activator]::CreateInstance($c0.GetType());$c.Source=[FrostySdk.Ebx.PointerRef]::new($q[0]);$c.Target=[FrostySdk.Ebx.PointerRef]::new($nw);$c.SourceFieldId=(SvI $q[1]);$c.TargetFieldId=(SvI $q[2]);$c.Flags=$c0.Flags;$r.PropertyConnections.Add($c)}
 $c0.Source=[FrostySdk.Ebx.PointerRef]::new($nw);$x.Update();$am.ModifyEbx($n,$x);$z=$am.GetEbx($n)
 $zv=@($z.Objects|?{$_.GetType().Name -eq 'VehicleSpawnReferenceObjectData'})[0];$zc=@($z.RootObject.PropertyConnections|?{$_.Target.Internal -eq $zv -and (SvU $_.TargetFieldId) -eq 0x0028a000});$zi=@($z.RootObject.PropertyConnections|?{$zc.Count -eq 1 -and $_.Target.Internal -eq $zc[0].Source.Internal})
 if($zc.Count -ne 1 -or $zi.Count -ne 2 -or $z.RootObject.PropertyConnections.Count -ne $k0+2){throw "spawncap: $n Enabled re-read $($zc.Count)/$($zi.Count)"};"spawncap: $n Enabled now also needs SpawnAllowed (And realm $($nw.Realm), wire flags $($c0.Flags))"}
foreach($p in $pkGH,$pkGM,$pkSH,$pkSM){
 $n=$p.RootObject.Name.ToString();$x=$am.GetEbx($n);$r=$x.RootObject;$if=@($x.Objects|?{$_.GetType().Name -eq 'InterfaceDescriptorData'});$in=@($x.Objects|?{$_.GetType().Name -eq 'SpatialPrefabReferenceObjectData'})
 if($if.Count -ne 1 -or $in.Count -ne 1 -or @($if[0].Fields|?{"$($_.Name)" -in 'SpawnAllowed','0x6d6b3ac6'}).Count){throw "spawncap: $n template"}
 $c0=@($r.PropertyConnections|?{"$($_.Source.Type)" -eq 'Internal' -and "$($_.Target.Type)" -eq 'Internal' -and $_.Source.Internal -eq $if[0] -and $_.Target.Internal -eq $in[0] -and $_.SourceFieldId -eq $_.TargetFieldId})
 if(!$c0.Count){throw "spawncap: $n has no plain interface wire"};$c0=$c0[0];$k0=$r.PropertyConnections.Count;$f0=$if[0].Fields.Count
 $sf=SvClone $scT;$sf.Value=[FrostySdk.Ebx.CString]::new('Boolean True');$if[0].Fields.Add($sf);$c=[Activator]::CreateInstance($c0.GetType());$c.Source=$c0.Source;$c.Target=$c0.Target;$c.SourceFieldId=(SvI $scF);$c.TargetFieldId=(SvI $scF);$c.Flags=$c0.Flags;$r.PropertyConnections.Add($c)
 $x.Update();$am.ModifyEbx($n,$x);$z=$am.GetEbx($n);$zi=@($z.Objects|?{$_.GetType().Name -eq 'InterfaceDescriptorData'})[0]
 if($zi.Fields.Count -ne $f0+1 -or $z.RootObject.PropertyConnections.Count -ne $k0+1){throw "spawncap: $n re-read"};"spawncap: $n takes SpawnAllowed (wire flags $($c0.Flags))"}
# 2) counter, compare and switch per team in the attacker HQ layer
$scI=$tI;$scC=$null;$scB=$null;foreach($o in $am.GetEbx('Gameplay/GameModes/Breakthrough/Breakthrough').Objects){$t=$o.GetType().Name
 if(!$scC -and $t -eq 'CompareIntEntityData' -and "$($o.Realm)" -eq 'Realm_Server' -and $o.TriggerOnPropertyChange){$scC=$o};if(!$scB -and $t -eq 'BoolEntityData' -and "$($o.Realm)" -eq 'Realm_Server'){$scB=$o}}
if(!$scC -or !$scB){throw 'spawncap: templates'}
$le=$am.GetEbxEntry($lnF);$ly=$am.GetEbx($lnF);$n0=@($ly.Objects).Count;$mx=0;foreach($o in $ly.Objects){$g=$o.GetInstanceGuid();if($g.InternalId -gt $mx){$mx=$g.InternalId}}
$svX=$am.GetEbx($svN);$svR=$svX.RootObject;$p0=$svR.PropertyConnections.Count;$e0=$svR.EventConnections.Count;$np=0;$ne=0
foreach($k in 1,2){$cap=@{1=10;2=5}[$k]
 $in=SvClone $scI;$in.DefaultValue=$cap;$in.IncDecValue=1;$cm=SvClone $scC;$cm.A=[int]$cap;$cm.B=0;$cm.TriggerOnPropertyChange=$true;$cm.TriggerOnStart=$false;$bo=SvClone $scB;$bo.DefaultValue=$true;$rf=@()
 foreach($z in $in,$cm,$bo){$mx++;$ng=[guid]::NewGuid();$hi=$z.Flags -band 0xfe000000L;$z.SetInstanceGuid([FrostySdk.Ebx.AssetClassGuid]::new($ng,$mx));$z.Flags=[uint32]($hi -bor ([BitConverter]::ToUInt32($ng.ToByteArray(),0) -band 0x01ffffff));$ly.AddObject($z);$ly.RootObject.Objects.Add([FrostySdk.Ebx.PointerRef]::new($z));$rf+=(SvRef $le.Guid $ng)}
 SvE $lvH 0xe0f4def9L $rf[0] 0x0db4b330;SvE $lvH 0xd5f7df86L $rf[0] 0x0db4b330;SvP $rf[0] 0x0d6ef36e $rf[1] 0x0002b5e4
 SvE $rf[1] 0x0b87bdd8 $rf[2] 0xa4253151L;SvE $rf[1] 0x7c7f6a47 $rf[2] 0x27d4023a;$ne+=4;$np++;$cn=0
 foreach($g in $lvG[$k]){foreach($pt in $g[1]){SvE $pt $lvSp $rf[0] 0xe86ad562L;SvE $pt $lvDe $rf[0] 0x67881204;$ne+=2;SvP $rf[2] 0x0d6ef36e $pt $scF;$svR.PropertyConnections[$svR.PropertyConnections.Count-1].Flags=[uint32]19;$np++;$cn++}}
 "spawncap: team$k at most $cap living tanks over $cn points"}
$ly.Update();$am.ModifyEbx($lnF,$ly);if(@($am.GetEbx($lnF).Objects).Count -ne $n0+6){throw 'spawncap: layer re-read'}
$svX.Update();$am.ModifyEbx($svN,$svX);$z=$am.GetEbx($svN).RootObject;if($np -ne 62 -or $ne -ne 128 -or $z.PropertyConnections.Count -ne $p0+$np -or $z.EventConnections.Count -ne $e0+$ne){throw "spawncap: connections $np/$ne"}
"spawncap: BREAKTHROUGH0 +$np property, +$ne event connections"
