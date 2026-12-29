
. "$PSScriptRoot\c110.ps1"
$out="$PSScriptRoot\work8212";$null=New-Item -ItemType Directory -Force $out;Get-ChildItem $out -File|Remove-Item
$PM=Open-Mod "$StdRoot\Tarnopol\v8211.fbmod";$sha=[Security.Cryptography.SHA1]::Create();$rows=[Collections.Generic.List[object]]::new()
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
$own=@{ger='ju87g2 stukad5';sov='il2m il2n'}
foreach($s in 'ger','sov'){$k="gameplay/vehiclespawnerprefabs/tarnopol/spawnerprefab_pilot_base_$s";$a=Mod-Ebx $k;$d0=Dump $a;$m=One $a 'SelectionMappingEntityData';$l=$m.SelectionItemGroups
 if((@($l|%{"$($_.GroupName)"}) -join ' ') -cne "bomber scoutplane heavybomber $($own[$s])"){throw 'list before'}
 for($i=0;$i -lt 3;$i++){$l.RemoveAt(0)}
 $z=Put $k $a $false;$zm=One $z 'SelectionMappingEntityData';$g=@($zm.SelectionItemGroups);if((@($g|%{"$($_.GroupName)"}) -join ' ') -cne $own[$s]){throw 'list after'}
 $d1=Dump $z;$i0=[array]::IndexOf(@($a.Objects|%{T $_}),'SelectionMappingEntityData');$rx="^$i0\.SelectionItemGroups";$x0=@($d0|?{$_ -notmatch $rx});$x1=@($d1|?{$_ -notmatch $rx});if(($x0 -join "`n") -cne ($x1 -join "`n")){throw 'something else changed'}
 $y0=@($d0|?{$_ -match "$rx\[[34]\]"}|%{$_ -replace '\[3\]','[0]' -replace '\[4\]','[1]'});$y1=@($d1|?{$_ -match "$rx\[[01]\]"})
 $n0=@($d0|?{$_ -match "$rx\[[34]\].*(MappedIndex|ItemId|GroupName)="}|%{$_ -replace '^.*(MappedIndex|ItemId|GroupName)=','$1='});$n1=@($d1|?{$_ -match "$rx\[[01]\].*(MappedIndex|ItemId|GroupName)="}|%{$_ -replace '^.*(MappedIndex|ItemId|GroupName)=','$1='});if($n0.Count -ne 54 -or ($n0 -join '|') -cne ($n1 -join '|') -or $y0.Count -ne $y1.Count){throw "our groups changed $($n0.Count) $($n1.Count)"}
 "$s : now $($own[$s]), $($x0.Count) other values unchanged, our groups unchanged"}
$PM.St.Close();,$rows.ToArray()|ConvertTo-Json -Depth 4|Set-Content "$out\changes.json" -Encoding UTF8;"READY $($rows.Count)"
