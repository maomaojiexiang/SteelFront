# (0.8126) bots lose their goal at the hand-over and park their tanks on the rear line. 10 s after a sector opens, vehicles still in the
#   strip the attackers just left are destroyed for 30 s. Galicia layers only; every connection uses the settings of its stock counterpart
#   (mp_shoveltown layer1, MP_Hell PF_TrenchSupportline_01, SpawnerPrefab)
$svSh=$am.GetEbx('xpack1-3/levels/mp_shoveltown/mp_shoveltown/layer1_default_schematic')
function SvOne($x,$g){$o=@($x.Objects|?{$_.GetInstanceGuid().IsExported -and "$($_.GetInstanceGuid().ExportedGuid)".StartsWith($g)});if($o.Count -ne 1){throw "sweep: template $g $($o.Count)"};$o[0]}
$svB='xpack2/levels/mp/mp_valley/breakthrough0';$svT=@{D=(SvOne $svSh '1e2ef4b6');C=(SvOne $svSh '9d9a76bd');A=(SvOne $svSh '40bae66d');B=(SvOne $am.GetEbx("$svB/layer8_breakthrough0_cinematic") 'e8ae0c67')}
$svWant=@{D='DelayEntityData';C='CompareBoolEntityData';A='DamageAreaTriggerEntityData';B='BoolEntityData'};foreach($k in $svWant.Keys){if($svT[$k].GetType().Name -ne $svWant[$k]){throw "sweep: template $k is $($svT[$k].GetType().Name)"}}
function SvClone($o){$n=[Activator]::CreateInstance($o.GetType());foreach($p in $o.GetType().GetProperties()){if($p.CanWrite){$p.SetValue($n,$p.GetValue($o))}};$n}
function SvU($v){[BitConverter]::ToUInt32([BitConverter]::GetBytes([int32]$v),0)}
function SvI($v){[BitConverter]::ToInt32([BitConverter]::GetBytes([uint32]$v),0)}
function SvRef($f,$c){$i=[FrostySdk.IO.EbxImportReference]::new();$i.FileGuid=$f;$i.ClassGuid=$c;[FrostySdk.Ebx.PointerRef]::new($i)}
$svN='Xpack2/Levels/MP/MP_Valley/BREAKTHROUGH0';$svX=$am.GetEbx($svN);$svR=$svX.RootObject
$svP0=$svR.PropertyConnections.Count;$svE0=$svR.EventConnections.Count;$svL0=$svR.LinkConnections.Count
$svPt=$svR.PropertyConnections[0].GetType();$svEt=$svR.EventConnections[0].GetType();$svLt=$svR.LinkConnections[0].GetType()
function SvP($s,$sf,$t,$tf){$c=[Activator]::CreateInstance($svPt);$c.Source=$s;$c.Target=$t;$c.SourceFieldId=(SvI $sf);$c.TargetFieldId=(SvI $tf);$c.Flags=[uint32]3;$svR.PropertyConnections.Add($c)}
function SvE($s,$se,$t,$te){$o=@($svR.EventConnections)[0];$c=[Activator]::CreateInstance($svEt);$c.Source=$s;$c.Target=$t;$a=[Activator]::CreateInstance($o.SourceEvent.GetType());$a.Id=(SvI $se);$b=[Activator]::CreateInstance($o.TargetEvent.GetType());$b.Id=(SvI $te);$c.SourceEvent=$a;$c.TargetEvent=$b;$c.TargetType=[Enum]::Parse($c.TargetType.GetType(),'EventConnectionTargetType_Server');$svR.EventConnections.Add($c)}
# new sector layer, its attacker tank spawner (gives the sector channel), layer/guid of the strip left behind, x below which that strip's front edge lies, edge shift
$svS=@(@('layer4_breakthrough0_sector2','76e6b81b','layer3_breakthrough0_sector1','06c5f438',171.0,3.0),@('layer5_breakthrough0_sector3','f1118812','layer4_breakthrough0_sector2','d5c3d305',60.0,-8.0),@('layer6_breakthrough0_sector4','75965ab6','layer5_breakthrough0_sector3','84d7d288',-125.0,-8.0))
$svNew=@();$svCh=@{}
foreach($q in $svS){
 $en=@($svR.PropertyConnections|?{"$($_.Target.Type)" -eq 'External' -and "$($_.Target.External.ClassGuid)".StartsWith($q[1]) -and (SvU $_.TargetFieldId) -eq 0x0028a000 -and (SvU $_.SourceFieldId) -eq 0x107979ee -and "$($_.Source.Type)" -eq 'External'});if($en.Count -ne 1){throw "sweep: channel $($q[1]) $($en.Count)"}
 $ch=$en[0].Source;$cg="$($ch.External.ClassGuid)";if($svCh[$cg]){throw 'sweep: shared channel'};$svCh[$cg]=1
 $old=SvOne $am.GetEbx("$svB/$($q[2])") $q[3];if($old.GetType().Name -ne 'VolumeVectorShapeData'){throw 'sweep: strip type'}
 $ln="$svB/$($q[0])";$le=$am.GetEbxEntry($ln);$ly=$am.GetEbx($ln);$n0=@($ly.Objects).Count;$mx=0;foreach($o in $ly.Objects){$g=$o.GetInstanceGuid();if($g.InternalId -gt $mx){$mx=$g.InternalId}}
 $sh=SvClone $old;$pl=[Activator]::CreateInstance($old.Points.GetType());$mv=0;foreach($p in $old.Points){$v=[Activator]::CreateInstance($p.GetType());$v.x=$p.x;$v.y=[single]0;$v.z=$p.z;if($p.x -lt $q[4]){$v.x=[single]($p.x+$q[5]);$mv++};$pl.Add($v)};$sh.Points=$pl;$sh.Height=[single]35
 if($mv -lt 4 -or $mv -gt 7){throw "sweep: moved $mv points"}
 $cb=SvClone $svT.C;$cb.Bool=$false;$cb.TriggerOnPropertyChange=$true;$cb.TriggerOnStart=$false;$cb.AlwaysSend=$false
 $d1=SvClone $svT.D;$d1.Delay=[single]10;$d1.AutoStart=$false;$d1.RunOnce=$false;$d2=SvClone $svT.D;$d2.Delay=[single]40;$d2.AutoStart=$false;$d2.RunOnce=$false
 foreach($d in $d1,$d2,$cb){if("$($d.Realm)" -ne 'Realm_Server'){$d.Realm=[Enum]::Parse($d.Realm.GetType(),'Realm_Server')}}
 $bo=SvClone $svT.B;$bo.DefaultValue=$false;$bo.Realm=[Enum]::Parse($bo.Realm.GetType(),'Realm_Server')
 $da=SvClone $svT.A;$da.Enabled=$false;$da.DamageVehicles=$true;$da.DamageCharacters=$false;$da.DamageBangers=$false;$da.DamagePerSecond=[single]1000000;$da.DamageTime=[single]-1;$da.RunOnce=$false
 $r=@{};foreach($z in @(@('sh',$sh,0x06000000,$false),@('cb',$cb,0x10000000,$true),@('d1',$d1,0x04000000,$true),@('d2',$d2,0x04000000,$true),@('bo',$bo,0x04000000,$true),@('da',$da,0x70000000,$true))){
  $mx++;$ng=[guid]::NewGuid();$z[1].SetInstanceGuid([FrostySdk.Ebx.AssetClassGuid]::new($ng,$mx));$lo=if($z[3]){[BitConverter]::ToUInt32($ng.ToByteArray(),0) -band 0x01ffffff}else{0};$z[1].Flags=[uint32]($z[2] -bor $lo)
  $ly.AddObject($z[1]);$ly.RootObject.Objects.Add([FrostySdk.Ebx.PointerRef]::new($z[1]));$r[$z[0]]=SvRef $le.Guid $ng;$svNew+="$ng"}
 $ly.Update();$am.ModifyEbx($ln,$ly);$re=$am.GetEbx($ln);if(@($re.Objects).Count -ne $n0+6){throw "sweep: $($q[0]) re-read $(@($re.Objects).Count)"}
 $ra=SvOne $re "$($r.da.External.ClassGuid)";$rs=SvOne $re "$($r.sh.External.ClassGuid)";$rd=SvOne $re "$($r.d1.External.ClassGuid)";$rf=SvOne $re "$($r.d2.External.ClassGuid)"
 if($ra.Enabled -or -not $ra.DamageVehicles -or $ra.DamageCharacters -or $rd.Delay -ne 10 -or $rf.Delay -ne 40 -or $rs.Points.Count -ne $old.Points.Count){throw 'sweep: values re-read'}
 SvP $ch 0x107979ee $r.cb 0x7c80c0cb
 SvE $r.cb 0xaa8e5552L $r.d1 0x00597302;SvE $r.cb 0xaa8e5552L $r.d2 0x00597302
 SvE $r.d1 0x0b87df4b $r.bo 0xa4253151L;SvE $r.d2 0x0b87df4b $r.bo 0x27d4023a
 SvP $r.bo 0x0d6ef36e $r.da 0x0028a000
 $l=[Activator]::CreateInstance($svLt);$l.Source=$r.da;$l.Target=$r.sh;$l.SourceFieldId=(SvI 0x31fb3b9f);$l.TargetFieldId=0;$svR.LinkConnections.Add($l)
 # every attacker tank / Maus point of the new sector must lie outside the swept shape
 $poly=@($rs.Points|%{,@([double]$_.x,[double]$_.z)});$md=1e9;$k=0;foreach($o in $re.Objects){if($o.GetType().Name -ne 'SpatialPrefabReferenceObjectData' -or "$($o.Blueprint.Type)" -ne 'External'){continue};$bn=$am.GetEbxEntry($o.Blueprint.External.FileGuid).Name;if($bn -notmatch 'SpawnerPrefab'){continue};$t=$o.BlueprintTransform.trans;if(PIn ([double]$t.x) ([double]$t.z) $poly){throw "sweep: spawner $bn at $($t.x),$($t.z) inside the swept strip"};$k++;$e=PDist ([double]$t.x) ([double]$t.z) $poly;if($e -lt $md){$md=$e}}
 "sweep: $($q[0]): 10 s after it opens, vehicles left in $($q[2]) strip (edge moved $($q[5]) m, $mv points) die, off at 40 s; $k spawners, nearest $([math]::Round($md,1)) m; channel $($cg.Substring(0,8))"}
$svX.Update();$am.ModifyEbx($svN,$svX);$z=$am.GetEbx($svN).RootObject
if($z.PropertyConnections.Count -ne $svP0+6 -or $z.EventConnections.Count -ne $svE0+12 -or $z.LinkConnections.Count -ne $svL0+3){throw 'sweep: connection counts'}
$hit=0;foreach($kind in 'PropertyConnections','EventConnections','LinkConnections'){foreach($c in $z.$kind){if("$($c.Target.Type)" -eq 'External' -and $svNew -contains "$($c.Target.External.ClassGuid)"){$hit++}}};if($hit -ne 21){throw "sweep: targets re-read $hit"}
"sweep: BREAKTHROUGH0 +6 property, +12 event, +3 link connections, all $hit targets found"
