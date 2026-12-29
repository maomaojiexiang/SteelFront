# stock assets the mod only references and official Frosty cannot read (no raw stream); -Out dumps them for embed_stock.py
param([Parameter(Mandatory=$true)][string]$Mod,[Parameter(Mandatory=$true)][string]$Out)
$ErrorActionPreference='Stop';$StdRoot=(Resolve-Path "$PSScriptRoot\..\..\..\..").Path;$StdGameDir="$env:STEEL_BF1";$StdLatin1=$false
$sw=[Diagnostics.Stopwatch]::StartNew()
. "$StdRoot\fw\lib\Bootstrap.ps1" | Out-Null
"boot $($sw.Elapsed.TotalSeconds)"
$null=New-Item -ItemType Directory -Force $out
$s=[IO.File]::OpenRead($Mod);$r=[Frosty.Core.IO.FrostyModReader]::new($s);$null=$r.ReadModDetails()
$res=@($r.ReadResources());$n=0;$bad=0;$miss=0;$rows=@()
foreach($x in $res){ $ty="$($x.Type)"; if($ty -notin 'Ebx','Res','Chunk' -or $x.IsModified){continue}; $n++
 $e=switch($ty){'Ebx'{$am.GetEbxEntry($x.Name)}'Res'{$am.GetResEntry($x.Name)}'Chunk'{$am.GetChunkEntry([guid]$x.Name)}}
 if(!$e){$miss++;"MISSING $ty $($x.Name)";continue}
 $st=$am.GetRawStream($e); if($st){$st.Dispose();continue}
 $bad++; $p=if($ty -eq 'Ebx'){$rm.GetResourceData($e.Sha1)}elseif($ty -eq 'Res'){$am.GetRes($e)}else{$am.GetChunk($e)}
 $ms=[IO.MemoryStream]::new();$p.CopyTo($ms);$pl=$ms.ToArray();$c=[FrostySdk.Utils]::CompressFile($pl);$f='{0:d3}.bin' -f $bad;[IO.File]::WriteAllBytes("$out\$f",$c)
 $meta='';$rid=0;$rt=0;if($ty -eq 'Res'){$meta=[BitConverter]::ToString($e.ResMeta) -replace '-','';$rid=$e.ResRid;$rt=$e.ResType}
 $bn=($e.Bundles|%{$am.GetBundleEntry($_).Name}) -join '|'
 $rows+=("$ty`t$($x.Name)`t$f`t$($pl.Length)`t$($e.OriginalSize)`t$rt`t$rid`t$meta`t$($e.Location)`t$bn")
}
[IO.File]::WriteAllLines("$out\list.tsv",[string[]]$rows)
"no-data $n null $bad missing $miss time $($sw.Elapsed.TotalSeconds)"
$s.Close();if($miss){exit 1}
