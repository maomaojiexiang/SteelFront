# v0.8208: SC 1800 gets the trail of the stock 250 kg bomb, which carries the whistle. Base = Tarnopol\v8207.fbmod, only read. Writes work8208\*.bin + changes.json for fuse8208.py
. "$PSScriptRoot\c110.ps1"
$out="$PSScriptRoot\work8208";$null=New-Item -ItemType Directory -Force $out;Get-ChildItem $out -File|Remove-Item
$PM=Open-Mod "$StdRoot\Tarnopol\v8207.fbmod";$sha=[Security.Cryptography.SHA1]::Create();$rows=[Collections.Generic.List[object]]::new()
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

$n='gameplay/vehicles/custom_stukad5/sc1800_projectile';$a=Mod-Ebx $n;$u=One $a 'BulletEntityData';$t=$am.GetEbxEntry('FX/Weapons/Trail/FX_SmokeTrail_250kg_Bomb');$was=$am.GetEbxEntry($u.TrailEffect.External.FileGuid).Name
$st=@((Stock 'Gameplay/Vehicles/common/Projectiles/PUW_Bomb_250kg_01/PUW_Bomb_250kg_Projectile').Objects|?{(T $_) -eq 'BulletEntityData'})[0];if($st.TrailEffect.External.FileGuid -ne $t.Guid){throw 'stock trail'};$u.TrailEffect=$st.TrailEffect
$z=Put $n $a $false;$q=One $z 'BulletEntityData';if($q.TrailEffect.External.FileGuid -ne $t.Guid -or $q.TrailEffect.External.ClassGuid -ne $st.TrailEffect.External.ClassGuid -or !(Near $q.UnspawnAfterDetonationDelay 5.2)){throw 're-read'};"trail $was -> $($t.Name)"
$PM.St.Close();,$rows.ToArray()|ConvertTo-Json -Depth 4|Set-Content "$out\changes.json" -Encoding UTF8;"READY $($rows.Count)"
