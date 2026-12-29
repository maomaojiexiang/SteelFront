# v0.8210: the id of the Ju 87 G-2 planetest -> ju87g2 (the bot program has room for 7 letters). Base = Tarnopol\v8209.fbmod, only read.
. "$PSScriptRoot\c110.ps1"
$out="$PSScriptRoot\work8210";$null=New-Item -ItemType Directory -Force $out;Get-ChildItem $out -File|Remove-Item
$PM=Open-Mod "$StdRoot\Tarnopol\v8209.fbmod";$sha=[Security.Cryptography.SHA1]::Create();$rows=[Collections.Generic.List[object]]::new()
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

function Flat($o,$path,$d,$l){if($null -eq $o){$l.Add("$path=null");return};$t=$o.GetType();$n=$t.Name
 if($o -is [string] -or $n -eq 'CString' -or $t.IsPrimitive -or $t.IsEnum -or $n -match 'Guid|ResourceRef|FileRef|TypeRef|Sha1'){$l.Add("$path=$o");return}
 if($n -eq 'PointerRef'){$l.Add("$path=ptr $($o.Type) $(if("$($o.Type)" -eq 'Internal'){"$($ix[$o.Internal])"}else{"$($o.External.FileGuid)/$($o.External.ClassGuid)"})");return}
 if($n -match 'Boxed'){$l.Add("$path=boxed $($o.Value)");return}
 if($d -gt 14){throw "too deep $path"}
 if($o -is [Collections.IList]){$l.Add("$path#$($o.Count)");for($i=0;$i -lt $o.Count;$i++){Flat $o[$i] "$path[$i]" ($d+1) $l};return}
 foreach($p in $t.GetProperties()){if($p.GetIndexParameters().Count -or $p.Name -match '^__'){continue};Flat $p.GetValue($o,$null) "$path.$($p.Name)" ($d+1) $l}}
function Dump($a){$script:ix=@{};$i=0;foreach($o in $a.Objects){$ix[$o]=$i;$i++};$l=[Collections.Generic.List[string]]::new();$i=0;foreach($o in $a.Objects){$l.Add("$i $($o.GetType().Name) $($o.GetInstanceGuid())");Flat $o "$i" 0 $l;$i++};,$l}
$script:hits=0
function SwapId($o,$d){if($null -eq $o -or $d -gt 14){return};$n=$o.GetType().Name;if($o -is [string] -or $o.GetType().IsPrimitive -or $o.GetType().IsEnum -or $n -match 'CString|PointerRef|Guid|ResourceRef|FileRef|TypeRef|Boxed|Sha1'){return}
 if($o -is [Collections.IList]){if($o.Count -and $o[0] -ne $null -and ($o[0] -is [string] -or $o[0].GetType().Name -match 'CString')){for($i=0;$i -lt $o.Count;$i++){if("$($o[$i])" -ceq 'planetest'){throw 'id in a list'}};return};foreach($x in $o){SwapId $x ($d+1)};return}
 foreach($p in $o.GetType().GetProperties()){if($p.Name -match '^__' -or $p.GetIndexParameters().Count){continue};$v=$p.GetValue($o,$null);if($null -eq $v){continue}
  if($v.GetType().Name -match '^(CString|String)$'){if("$v" -ceq 'planetest'){$p.SetValue($o,$(if($v -is [string]){'ju87g2'}else{[FrostySdk.Ebx.CString]'ju87g2'}),$null);$script:hits++}}
  else{if($v.GetType().IsValueType -and !$v.GetType().IsPrimitive -and !$v.GetType().IsEnum -and $v.GetType().Name -notmatch 'PointerRef|Guid|Ref$|Sha1'){throw "struct by value $($p.Name)"};SwapId $v ($d+1)}}}
$want=[ordered]@{'ui/ingame/deploy/logic/vehiclepresentationprefab'=15;'gameplay/vehiclespawnerprefabs/spawnerprefab_pilot_base'=14;'gameplay/vehiclespawnerprefabs/spawnerprefab_pilot_noheavybomber'=14;'gameplay/vehiclespawnerprefabs/spawnerprefab_pilot_nobombers'=14;'gameplay/vehiclespawnerprefabs/tarnopol/spawnerprefab_pilot_base_ger'=14;'gameplay/vehicles/custom_planetest/planetest_packages'=1;'ui/metadata/uivehicleaccessorymetadata'=2}
foreach($k in $want.Keys){$a=Mod-Ebx $k;$d0=Dump $a;$script:hits=0;foreach($o in $a.Objects){SwapId $o 0};if($hits -ne $want[$k]){throw "$k renamed $hits, expected $($want[$k])"}
 $z=Put $k $a $false;$d1=Dump $z;if($d0.Count -ne $d1.Count){throw "$k size $($d0.Count) $($d1.Count)"};$df=0;for($i=0;$i -lt $d0.Count;$i++){if($d0[$i] -cne $d1[$i]){if(($d0[$i] -creplace '=planetest$','=ju87g2') -cne $d1[$i]){throw "$k other change: $($d0[$i]) -> $($d1[$i])"};$df++}}
 "$k : $df ids changed, $($d0.Count) values compared, nothing else";if($df -ne $want[$k]){throw 'count'}}
$PM.St.Close();,$rows.ToArray()|ConvertTo-Json -Depth 4|Set-Content "$out\changes.json" -Encoding UTF8;"READY $($rows.Count)"
