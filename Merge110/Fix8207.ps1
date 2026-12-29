# v0.8207: D-5 brake and bomb as seen by others, AA slot icon on Galicia. Base = Tarnopol\v8206.fbmod, only read. Writes work8207\*.bin + changes.json for fuse8207.py
. "$PSScriptRoot\c110.ps1"
$out="$PSScriptRoot\work8207";$null=New-Item -ItemType Directory -Force $out;Get-ChildItem $out -File|Remove-Item
$PM=Open-Mod "$StdRoot\Tarnopol\v8206.fbmod";$sha=[Security.Cryptography.SHA1]::Create();$rows=[Collections.Generic.List[object]]::new()
function Mod-Ebx($n){$n=$n.ToLower();if(!$PM.Ebx[$n]){throw "not in the mod: $n"};Read-ModEbx $PM.Rd $PM.Ebx[$n]}
function Row($type,$name,[byte[]]$b,$new){$c=[FrostySdk.Utils]::CompressFile($b);$back=([FrostySdk.IO.CasReader]::new([IO.MemoryStream]::new($c))).Read();if(![Atlas]::Same($back,$b)){throw "compression $name"};$f="$($rows.Count).bin";[IO.File]::WriteAllBytes("$out\$f",$c);$rows.Add([ordered]@{type=$type;name=$name;file=$f;size=$(if($type -eq 'Ebx'){$b.Length}else{0});new=$new;sha1=([BitConverter]::ToString($sha.ComputeHash($c)) -replace '-','').ToLower()})}
function Put($name,$a,$new){$c0=@($a.Objects).Count;$b=To-Bytes $a;$z=From-Bytes $b;if(@($z.Objects).Count -ne $c0 -or $z.FileGuid -ne $a.FileGuid){$q0=@($a.Objects|%{try{$_.GetType().Name}catch{"?"}});$q1=@($z.Objects|%{try{$_.GetType().Name}catch{"?"}});"before $c0 after $(@($z.Objects).Count) guid $($a.FileGuid) $($z.FileGuid)"|Out-Host;compare $q0 $q1|%{"$($_.SideIndicator) $($_.InputObject)"}|Out-Host;throw "$name lost objects"};Row 'Ebx' $name $b $new;$z}
function Near($a,$b){[Math]::Abs($a-$b) -lt 1e-3}

function T($o){try{$o.GetType().Name}catch{'?'}}
function Dup($o){$n=[Activator]::CreateInstance($o.GetType());foreach($p in $o.GetType().GetProperties()){if($p.Name -match '^__' -or !$p.CanWrite){continue};$v=$p.GetValue($o,$null);if($v -is [Collections.IList]){if($v.Count){throw "list $($p.Name)"};continue};$p.SetValue($n,$v,$null)};$n}
function Int([object]$o){[FrostySdk.Ebx.PointerRef]::new([object]$o)}
function One($a,$t){$x=@($a.Objects|?{(T $_) -eq $t});if($x.Count -ne 1){throw "$t x$($x.Count)"};$x[0]}
function Link($l,$s,[uint32]$sf,$t,[uint32]$tf,[uint32]$fl){$c=[Activator]::CreateInstance($l[0].GetType());$c.Source=Int $s;$c.Target=Int $t;$c.SourceFieldId=[BitConverter]::ToInt32([BitConverter]::GetBytes($sf),0);$c.TargetFieldId=[BitConverter]::ToInt32([BitConverter]::GetBytes($tf),0);$c.Flags=$fl;$l.Add($c)}
function Hx($v){'{0:x8}' -f $v}
function Links($a){@($a.RootObject.PropertyConnections|%{"$(T $_.Source.Internal).$(Hx $_.SourceFieldId)>$(T $_.Target.Internal).$(Hx $_.TargetFieldId)/$($_.Flags)"}|sort)}
# ---- 1. dive brake: the server's value is sent to everybody (SyncedFloat, as on the stock A7V)
$n='gameplay/vehicles/halberstadt_d5/ju87d5';$a=Mod-Ebx $n;$vc=$a.RootObject.Object.Internal.Components;$vp=$a.RootObject.PropertyConnections;$l0=Links $a;$c0=$vc.Count;$o0=@($a.Objects).Count
$bm=@($a.Objects|?{(T $_) -eq 'MathEntityData' -and "$($_.GetInstanceGuid().ExportedGuid)" -eq 'b79eb900-bd8c-423c-b0e9-8f61dc61b4c6'});if($bm.Count -ne 1){throw 'brake value'};$bm=$bm[0]
$sf=Dup (One (Stock 'Gameplay/Vehicles/GER_A7V/GER_A7V') 'SyncedFloatEntityData');if($sf.Max -ne 0 -or "$($sf.Precision)" -ne 'SyncedFloatPrecision_Full'){throw 'sync template'}
$used=@{};foreach($o in $a.Objects){$z=$null;try{$z=$o.Flags}catch{};if($z){$used[[uint32]$z -band 0x1ffffff]=1}};$lo=[uint32]0x0D21005;while($used[$lo]){$lo++}
$sg=[guid]::NewGuid();$sf.Flags=[uint32](0x10000000 -bor $lo);$sf.SetInstanceGuid([FrostySdk.Ebx.AssetClassGuid]::new($sg,-1))
$at=-1;for($i=0;$i -lt $vc.Count;$i++){if((T $vc[$i].Internal) -eq 'PropertyDebugEntityData' -and $vc[$i].Internal.ValuePrefix -like 'Rudder cfg*'){if($at -ge 0){throw 'two places'};$at=$i}};if($at -lt 0){throw 'no place'};$old=$vc[$at].Internal
$k=0;for($j=$vp.Count-1;$j -ge 0;$j--){if([object]::ReferenceEquals($vp[$j].Target.Internal,$old)){$vp.RemoveAt($j);$k++}elseif([object]::ReferenceEquals($vp[$j].Source.Internal,$old)){throw 'debug output used'}};if($k -ne 1){throw "debug links $k"}
$ev=$a.RootObject.EventConnections;$k=0;for($j=$ev.Count-1;$j -ge 0;$j--){if([object]::ReferenceEquals($ev[$j].Source.Internal,$old)){throw 'debug part sends events'};if([object]::ReferenceEquals($ev[$j].Target.Internal,$old)){"debug event out: $(T $ev[$j].Source.Internal) $($ev[$j].SourceEvent.Id) -> $($ev[$j].TargetEvent.Id)"|Out-Host;$ev.RemoveAt($j);$k++}};if($k -ne 5){throw "debug events $k"}
$a.AddObject($sf,$false);$vc[$at]=Int $sf;$a.RemoveObject($old)
$k=0;foreach($c in $vp){if([object]::ReferenceEquals($c.Source.Internal,$bm) -and $c.SourceFieldId -eq 193453899 -and $c.Flags -eq 18){if((T $c.Target.Internal) -ne 'LogicPrefabReferenceObjectData'){throw 'brake target'};$c.Source=Int $sf;$k++}};if($k -ne 2){throw "brake outputs $k"}
Link $vp $bm 193453899 $sf 5862146 3
$z=Put $n $a $false;$l1=Links $z;if($z.RootObject.Object.Internal.Components.Count -ne $c0 -or @($z.Objects).Count -ne $o0){throw 'component count'}
"D-5 links:";compare $l0 $l1|%{"  $($_.SideIndicator) $($_.InputObject)"};$zs=One $z 'SyncedFloatEntityData';if($zs.GetInstanceGuid().ExportedGuid -ne $sg){throw 'sync guid'};$vfg=$a.FileGuid
# ---- 2. SC 1800: a bullet body (as the stock 50/115/250 kg bombs), which stays after the impact as the stock MHGL round does. Same file and object ids as before
$n='gameplay/vehicles/custom_stukad5/sc1800_projectile';$cur=Mod-Ebx $n;$g=One $cur 'GrenadeEntityData';$cx=One $cur 'VeniceExplosionEntityData';$cw=One $cur 'ExplosionWindForceData'
$b=Stock 'Gameplay/Vehicles/common/Projectiles/HE_Bomb_50kg_01/HE_Bomb_50kg_01_Projectile';$u=One $b 'BulletEntityData';$x=One $b 'VeniceExplosionEntityData';$w=One $b 'ExplosionWindForceData'
$b.SetFileGuid($cur.FileGuid);$b.RootObject.Name=$cur.RootObject.Name;$gb=$cur.RootObject.GetInstanceGuid().ExportedGuid;$gg=$g.GetInstanceGuid().ExportedGuid
$b.RootObject.SetInstanceGuid([FrostySdk.Ebx.AssetClassGuid]::new($gb,$b.RootObject.GetInstanceGuid().InternalId));$u.SetInstanceGuid([FrostySdk.Ebx.AssetClassGuid]::new($gg,$u.GetInstanceGuid().InternalId))
foreach($p in $x.GetType().GetProperties()){if($p.Name -match '^__|^Flags$|ShockwaveWindForce'){continue};$v=$p.GetValue($cx,$null);if($v -ne $null -and (T $v) -eq 'PointerRef' -and "$($v.Type)" -eq 'Internal'){throw "internal $($p.Name)"};$p.SetValue($x,$v,$null)}
foreach($p in $w.GetType().GetProperties()){if($p.Name -match '^__|^Flags$'){continue};$p.SetValue($w,$p.GetValue($cw,$null),$null)}
$x.SpawnDelay=[single]5;$u.UnspawnAfterDetonationDelay=[single]5.2;$u.HideOnDetonation=$false
$u.Mesh=$g.Mesh;$u.TrailEffect=$g.TrailEffect;$u.TrailEffect1p=$g.TrailEffect1p;$u.TimeToLive=$g.TimeToLive;$u.Gravity=$g.Gravity;$u.InitialSpeed=$g.InitialSpeed;$u.StartDamage=[single]0;$u.EndDamage=[single]0
$ph=$u.PhysicsData.Internal;$rb=@($b.Objects|?{(T $_) -in 'PhysicsEntityData','RigidBodyData'});$u.PhysicsData=[Activator]::CreateInstance([FrostySdk.Ebx.PointerRef]);foreach($o in $rb){$b.RemoveObject($o)}
foreach($o in $b.Objects){if([object]::ReferenceEquals($o,$b.RootObject) -or [object]::ReferenceEquals($o,$u)){continue};if($o.GetInstanceGuid().ExportedGuid -ne [guid]::Empty){throw "exported $(T $o)"}}
$z=Put $n $b $false;$zu=One $z 'BulletEntityData';$zx=One $z 'VeniceExplosionEntityData'
if($zu.GetInstanceGuid().ExportedGuid -ne $gg -or $z.RootObject.GetInstanceGuid().ExportedGuid -ne $gb -or !(Near $zu.UnspawnAfterDetonationDelay 5.2) -or $zx.SpawnDelay -ne 5 -or $zx.BlastDamage -ne 400 -or $zx.InnerBlastRadius -ne 10 -or $zx.BlastRadius -ne 20 -or (Hx $zx.MaterialPair.Packed) -ne '38288000' -or !(Near $zu.Gravity -9.81) -or $zu.TimeToLive -ne 40 -or $zu.Mesh.External.FileGuid -ne $g.Mesh.External.FileGuid -or $zx.DetonationEffect.External.FileGuid -ne $cx.DetonationEffect.External.FileGuid){throw 'bomb re-read'}
"bomb: $(@($z.Objects|%{T $_}) -join ' ')"
# ---- registry of the D-5: the two grenade lines out, the synced value in
$n=@($PM.Ebx.Keys|?{$_ -match 'custom_stukad5_networkreg'});if($n.Count -ne 1){throw 'registry'};$n=$n[0];$a=Mod-Ebx $n;$l=$a.RootObject.Objects;$c0=$l.Count;$tp=@($l|?{$_.External.FileGuid -eq $vfg})[0]
for($i=$l.Count-1;$i -ge 0;$i--){if($l[$i].External.FileGuid -eq $cur.FileGuid){$l.RemoveAt($i)}};$r=[FrostySdk.IO.EbxImportReference]::new();$r.FileGuid=$vfg;$r.ClassGuid=$sg;$l.Add([FrostySdk.Ebx.PointerRef]::new($r))
$z=Put $n $a $false;if($z.RootObject.Objects.Count -ne $c0-1 -or @($z.RootObject.Objects|?{$_.External.ClassGuid -eq $sg}).Count -ne 1 -or @($z.RootObject.Objects|?{$_.External.FileGuid -eq $cur.FileGuid}).Count){throw 'registry re-read'};"registry $c0 -> $($z.RootObject.Objects.Count)"
# ---- 3. slot below the base: on Galicia the stock AA truck, everywhere else the boat as before
$n='UI/Ingame/Deploy/Widgets/UIDeploy3DBaseSpawnSelectorWidget';if($PM.Ebx[$n.ToLower()]){throw 'widget in mod'};$a=Stock $n;$ob=$a.RootObject.Object.Internal;$vp=$a.RootObject.PropertyConnections;$l0=Links $a;$script:lo=[uint32]0x0C15003
$used=@{};foreach($o in $a.Objects){$q=$null;try{$q=$o.Flags}catch{};if($q){$used[[uint32]$q -band 0x1ffffff]=1}}
function Add($o){while($used[$script:lo]){$script:lo++};$o.Flags=[uint32](([uint32]$o.Flags -band 0xfe000000L) -bor $script:lo);$used[$script:lo]=1;$script:lo+=7919;$o.SetInstanceGuid([FrostySdk.Ebx.AssetClassGuid]::new([guid]::Empty,@($a.Objects).Count));$a.AddObject($o);$ob.Components.Add((Int $o));$o}
$sid='ID_M_MP_LEVEL_VALLEY'
$li=Add (Dup (One (Stock 'UI/Ingame/Shared/Widgets/RoundInfoWidget') 'UILevelInfoEntityData'))
$ls=Dup (@($a.Objects|?{(T $_) -eq 'LocalizedStringEntityData'})[0]);$ls.Sid=[FrostySdk.Ebx.CString]::new($sid);$ls=Add $ls
$se=$null;$so=0;foreach($e in $am.EnumerateEbx()){if($e.Name -notmatch '(?i)^ui/ingame'){continue};if($e.Type -notmatch 'Widget'){continue};$q=$am.GetEbx($e);foreach($c in $q.RootObject.PropertyConnections){if((T $c.Source.Internal) -eq 'StringEntityData' -and $c.Flags -eq 2){$se=$c.Source.Internal;$so=$c.SourceFieldId;break}};if($se){break}};if(!$se){throw 'string template'}
$se=Dup $se;$sn=@($se.GetType().GetProperties()|?{(T ($_.GetValue($se,$null))) -eq 'CString' -and $_.Name -notmatch '^__'});if($sn.Count -ne 1){throw "string value $($sn.Name)"};$sn[0].SetValue($se,[FrostySdk.Ebx.CString]::new($sid),$null);"string part: $($sn[0].Name) out $(Hx $so) realm $($se.Realm)";$se=Add $se
$mc=Dup (One (Stock 'UI/Ingame/Hud/Widgets/LMGCrosshairWidget') 'BFMultiCompareStringEntityData');$mc.CompareCount=2;$mc.CompareType=[Enum]::Parse($mc.CompareType.GetType(),'StringCompareType_Equals');$mc=Add $mc
$or=Dup (@((Stock 'ui/Shared/Widgets/TunguskaButton').Objects|?{(T $_) -eq 'OrEntityData' -and $_.InputCount -eq 2})[0]);$or=Add $or
$cs=Dup (@((Stock 'UI/Ingame/Customization/Widgets/CustomizationAssignmentCriteriaWidget').Objects|?{(T $_) -eq 'ConditionalStringEntityData'})[0]);$cs.Condition=$false;$cs.ValueIfTrue=[FrostySdk.Ebx.CString]::new('vehicles.PierceArrow');$cs.ValueIfFalse=[FrostySdk.Ebx.CString]::new('BoatSpawn');$cs=Add $cs
$hit=@($vp|?{(Hx $_.SourceFieldId) -eq 'e9b9be46' -and (Hx $_.TargetFieldId) -eq '7c8264ee' -and $_.Target.Internal.InstanceName -eq 'BoatGroup'});if($hit.Count -ne 1 -or $hit[0].Flags -ne 18){throw 'boat icon link'}
$hit[0].Source=Int $cs;$hit[0].SourceFieldId=[BitConverter]::ToInt32([BitConverter]::GetBytes([uint32]2895736442),0)
$O2=[uint32]193453899
Link $vp $li ([uint32]614154795) $mc ([uint32]214522259) 2
Link $vp $ls ([uint32]3320113488) $mc ([uint32]448695986) 2
Link $vp $se ([BitConverter]::ToUInt32([BitConverter]::GetBytes([int]$so),0)) $mc ([uint32]448695987) 2
Link $vp $mc ([uint32]2089011355) $or ([uint32]193450864) 2
Link $vp $mc ([uint32]2089011354) $or ([uint32]193450867) 2
Link $vp $or $O2 $cs ([uint32]1800624758) 2
$ob.TextureMappings.Add((New-Ref (Stock 'UI/Shared/TextureMappings/VehicleDeployTexturesTiny')))
$z=Put $n $a $true;"slot links:";compare $l0 (Links $z)|%{"  $($_.SideIndicator) $($_.InputObject)"};$zc=One $z 'ConditionalStringEntityData';"icon true=$($zc.ValueIfTrue) false=$($zc.ValueIfFalse) maps $($z.RootObject.Object.Internal.TextureMappings.Count) sid $(@($z.Objects|?{(T $_) -eq 'LocalizedStringEntityData'}|%{"[$($_.Sid)]"}) -join '')"
$PM.St.Close();,$rows.ToArray()|ConvertTo-Json -Depth 4|Set-Content "$out\changes.json" -Encoding UTF8;"READY $($rows.Count)"
