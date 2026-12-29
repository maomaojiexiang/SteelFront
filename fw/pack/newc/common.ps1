# shared start of MergePlanes.ps1 and TablesPlanes.ps1. The merging and checking classes are those of the vehicle pack (..\Merge3.cs, Check.cs, Atlas.cs, Layout.cs), unchanged.
$ErrorActionPreference='Stop';[Console]::OutputEncoding=[Text.Encoding]::UTF8;$ProgressPreference='SilentlyContinue'
$PkDir=Split-Path $PSScriptRoot -Parent;$PkFw=Split-Path $PkDir -Parent;$StdRoot=Split-Path $PkFw -Parent;$StdGameDir="$env:STEEL_BF1";$StdLatin1=$true
. "$PkFw\lib\Bootstrap.ps1" | Out-Null
. "$PkFw\lib\Common.ps1";. "$PkFw\lib\BaseMods.ps1"
Add-Type -ReferencedAssemblies "$pwd\FrostySdk.dll",'System.Core' -TypeDefinition ((Get-Content "$PSScriptRoot\Merge3.cs" -Raw)+"`n"+((Get-Content "$PkDir\Check.cs" -Raw) -replace '(?m)^using .*$',''))
Add-Type -TypeDefinition (Get-Content "$PkDir\Atlas.cs" -Raw);Add-Type -TypeDefinition (Get-Content "$PkDir\Layout.cs" -Raw)
$cfg=Get-Content "$PSScriptRoot\planes.json" -Raw -Encoding UTF8|ConvertFrom-Json;$use=@($cfg.Cars)
function Read-Raw($rd,$x){,([FrostySdk.IO.CasReader]::new([IO.MemoryStream]::new($rd.GetResourceData($x)))).Read()}
function Open-Mod($p){$st=[IO.File]::OpenRead($p);$rd=[Frosty.Core.IO.FrostyModReader]::new($st);$null=$rd.ReadModDetails()
 $m=@{Rd=$rd;St=$st;Ebx=@{};Chunk=@{};Res=@{}};foreach($x in $rd.ReadResources()){if($x.IsModified){$k="$($x.Type)";if($k -in 'Ebx','Chunk','Res'){$m[$k][$x.Name.ToLower()]=$x}}};return $m}
function Stock($n){$a=$am.GetEbx($am.GetEbxEntry($n).Name,$true);if(!$a){throw "stock $n"};$a}
function Stock-Chunk($id){$s=$am.GetChunk($am.GetChunkEntry([guid]$id));$ms=[IO.MemoryStream]::new();$s.CopyTo($ms);,$ms.ToArray()}
function Get-Icon($a,$i){$o=$a.RootObject;$l=if($o.Output){$o.Output}else{$o.Icons};$e=$l[$l.Count+$i];if($e.Min){@($e,'Min','Max')}else{@($e.States[0].TextureInfos[0],'MinUv','MaxUv')}}
function Get-Uv($q){,[double[]]@($q[0].($q[1]).x,$q[0].($q[1]).y,$q[0].($q[2]).x,$q[0].($q[2]).y)}
function Get-Shared($m){@($m.Ebx.Keys|?{!$m.Ebx[$_].IsAdded -and !$m.Ebx[$_].HasHandler}|sort)}
# the small deploy sheet has no room for four plane icons: Share = this plane shows the picture of another one, Place = fixed spot (16-byte units) for a plane's icon
Add-Type -TypeDefinition 'using System;public static class Spot{public static double[] Put(byte[] d,byte[] src,int bw,double[] r,int tx,int ty){int bh=d.Length/16/bw,x=(int)Math.Round(r[0]*bw),y=(int)Math.Round(r[1]*bh),w=(int)Math.Round(r[2]*bw)-x,h=(int)Math.Round(r[3]*bh)-y;if(tx+w>bw||ty+h>bh)throw new Exception("spot outside the sheet");
for(int j=0;j<h;j++)for(int i=0;i<w;i++){int t=((ty+j)*bw+tx+i)*16;if(d[t]!=0||d[t+1]!=0)throw new Exception("spot not empty at "+(tx+i)+","+(ty+j));}
for(int j=0;j<h;j++)Array.Copy(src,((y+j)*bw+x)*16,d,((ty+j)*bw+tx)*16,w*16);return new[]{(double)tx/bw,(double)ty/bh,(double)(tx+w)/bw,(double)(ty+h)/bh};}}'
function Src-Of($at,$i){$o=if($at.Share){$at.Share.($use[$i].Id)};if(!$o){return $i};for($k=0;$k -lt $use.Count;$k++){if($use[$k].Id -eq $o){return $k}};throw "share $o"}

# which members change a shared table, in member order; tables of the pilot and the tank class belong to some of them only
function Get-Who($F){$h=[ordered]@{};for($i=0;$i -lt $F.Count;$i++){foreach($n in (Get-Shared $F[$i])){if(!$h.Contains($n)){$h[$n]=[Collections.Generic.List[int]]::new()};$h[$n].Add($i)}};$h}
$once=@{};foreach($o in $cfg.Once){for($k=0;$k -lt $use.Count;$k++){if($use[$k].Id -eq $o.From){$once[$o.Asset]=$k}}}
function No-Var($d){$r=[Collections.Generic.Dictionary[string,int]]::new();foreach($k in $d.Keys){$x=[regex]::Replace($k,'-?\d{5,}|0x[0-9a-f]{8}|[0-9a-f]{8}-[0-9a-f-]{27}','#');$c=0;$null=$r.TryGetValue($x,[ref]$c);$r[$x]=$c+$d[$k]};return $r}

# a member is measured against what it was built on: the stock game, or the Tiger file named in Base. The Tiger itself is not in this pack, so its rows stay out and the place numbers move down by one
$bases=@{};function Base-Of($i){$p=$use[$i].Base;if(!$p){return $null};if(!$bases[$p]){$bases[$p]=Open-Mod "$StdRoot\$p"};$bases[$p]}
function Base-Ebx($i,$n){$b=Base-Of $i;if($b -and $b.Ebx[$n]){Read-ModEbx $b.Rd $b.Ebx[$n]}else{Stock $n}}
function Base-Shift($i,$n){$b=Base-Of $i;if($b -and $b.Ebx[$n]){1}else{0}}
function Base-Chunk($i,$id){$b=Base-Of $i;if($b -and $b.Chunk[$id]){,(Read-Raw $b.Rd $b.Chunk[$id])}else{,(Stock-Chunk $id)}}
