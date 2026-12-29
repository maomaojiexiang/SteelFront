# shared start of the 1.1.0 merge. Tools of fw\pack\newc are only read, never written.
$ErrorActionPreference='Stop';$script:Here=$PSScriptRoot;$nc="$(Split-Path $PSScriptRoot -Parent)\fw\pack\newc"
$src=[IO.File]::ReadAllText("$nc\common.ps1").Replace('$PSScriptRoot',"'$nc'").Replace("`"'$nc'\","`"$nc\");$src=$src.Replace("$nc\Merge3.cs","$PSScriptRoot\Merge3.cs");if($src -notmatch 'Merge110'){throw 'merge class'};Invoke-Expression $src
$TANK="$StdRoot\Tarnopol\v8181.fbmod";$NEWV="$StdRoot\NewPack\v7517.fbmod"
function From-Bytes([byte[]]$b){$r=[FrostySdk.IO.EbxReader]::CreateReader([IO.MemoryStream]::new($b),$fs,$true);$mi=@($r.GetType().GetMethods()|?{$_.Name -eq 'ReadAsset'})[0];if($mi.IsGenericMethodDefinition){$mi=$mi.MakeGenericMethod([FrostySdk.IO.EbxAsset])};$mi.Invoke($r,$null)}
function To-Bytes($a){for($i=0;$i -lt 8;$i++){$ms=[IO.MemoryStream]::new();$w=[FrostySdk.IO.EbxBaseWriter]::CreateWriter($ms,[FrostySdk.IO.EbxWriteFlags]::None);$w.WriteAsset($a);$b=$ms.ToArray();if(![Layout]::Shuffled($b).Count){return ,$b}};Write-Host 'the writer shuffles fields in this process, a new one is needed';exit 7}
function Sets($b,$v){@([Merge3]::Diff($b,$v)|?{$_ -match '^(SET|SHRINK|LOST)'}).Count}
