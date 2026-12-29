# v0.8209: SC 1800 body back to the v0.8206 one; registry = v0.8206 lines + the synced brake value. Base = Tarnopol\v8208.fbmod, only read. Writes work8209\*.bin + changes.json for fuse8209.py
. "$PSScriptRoot\c110.ps1"
$out="$PSScriptRoot\work8209";$null=New-Item -ItemType Directory -Force $out;Get-ChildItem $out -File|Remove-Item
$PM=Open-Mod "$StdRoot\Tarnopol\v8208.fbmod";$sha=[Security.Cryptography.SHA1]::Create();$rows=[Collections.Generic.List[object]]::new()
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

$P6=Open-Mod "$StdRoot\Tarnopol\v8206.fbmod";$n=@($PM.Ebx.Keys|?{$_ -match 'custom_stukad5_networkreg'});if($n.Count -ne 1){throw 'registry'};$n=$n[0]
function K($q){"$($q.External.FileGuid)/$($q.External.ClassGuid)"}
$new=Mod-Ebx $n;$a=Read-ModEbx $P6.Rd $P6.Ebx[$n];$l=$a.RootObject.Objects;$old=@($l|%{K $_});$nk=@($new.RootObject.Objects|%{K $_})
$add=@($new.RootObject.Objects|?{$old -notcontains (K $_)});$gone=@($old|?{$nk -notcontains $_});if($add.Count -ne 1 -or $gone.Count -ne 2 -or $a.FileGuid -ne $new.FileGuid){throw "registry add $($add.Count) gone $($gone.Count)"}
$bm=Read-ModEbx $P6.Rd $P6.Ebx['gameplay/vehicles/custom_stukad5/sc1800_projectile'];$gone|%{if($_ -notmatch "^$($bm.FileGuid)/"){throw 'gone line is not the bomb'}}
$have=@($bm.Objects|%{try{"$($bm.FileGuid)/$($_.GetInstanceGuid().ExportedGuid)"}catch{}});$gone|%{if($have -notcontains $_){throw "bomb line dangling $_"}}
$ju=Mod-Ebx 'gameplay/vehicles/halberstadt_d5/ju87d5';$sf=One $ju 'SyncedFloatEntityData';if((K $add[0]) -ne "$($ju.FileGuid)/$($sf.GetInstanceGuid().ExportedGuid)"){throw 'added line is not the brake value'}
$l.Add($add[0]);$z=Put $n $a $false;if($z.RootObject.Objects.Count -ne 80 -or @($z.RootObject.Objects|%{K $_}|sort -Unique).Count -ne 80){throw "registry $($z.RootObject.Objects.Count)"};"registry $($nk.Count) -> 80, bomb body: $(@($bm.Objects|%{T $_}) -join ' ')"
$P6.St.Close();$PM.St.Close();,$rows.ToArray()|ConvertTo-Json -Depth 4|Set-Content "$out\changes.json" -Encoding UTF8;"READY $($rows.Count)"
