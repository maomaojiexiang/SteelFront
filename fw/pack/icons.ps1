# pictures of the cars (icons/bin, made by icons.py): which texture gets which file, and the item rows with a wrong picture
function Get-IconSet($c){$d="$PkDir\icons\bin";$s=@{Tex=@{};Atlas=@{}};if(!$c.Icons){return $s};$k=$c.Id;$pkg=if($c.PackageTexture){$c.PackageTexture}else{$k}
 foreach($q in @("$k-HUD","ui/textures/icons/hudicons/vehicles/$k"),@("$k-Package","ui/textures/icons/hudicons/vehiclepackages/$pkg"),@("$k-Deploy","ui/textures/deploy/vehicles/tank-$k")){$f="$d\$($q[0]).bc3";if(Test-Path $f){$s.Tex[$q[1].ToLower()]=$f}}
 foreach($f in Get-ChildItem "$d\skin-$($k)_*.bc3"){$s.Tex['ui/textures/persistence/fancy/'+$f.BaseName.Substring(5).ToLower()]=$f.FullName}
 foreach($q in @('uivehicleicons',"$k-Deploy.bc3",512),@('vehicledeploytexturestiny',"$k-tiny16.bc3",64),@('sharedicons',"$k-tiny16.rgba",64)){$f="$d\$($q[1])";if(Test-Path $f){$s.Atlas[$q[0]]=@($f,$q[2])}}
 $s}
# the picture data of a texture is the chunk whose id stands in its resource
function Get-TexChunk($m,$name){$x=$m.Res[$name];if(!$x){throw "no texture $name"};$b=([FrostySdk.IO.CasReader]::new([IO.MemoryStream]::new($m.Rd.GetResourceData($x)))).Read();$hit=@()
 for($i=0;$i+16 -le $b.Length;$i++){$g=([guid][byte[]]$b[$i..($i+15)]).ToString();if($m.Chunk[$g]){$hit+=$g}};$hit=@($hit|select -Unique);if($hit.Count -ne 1){throw "$name has $($hit.Count) chunks"};$hit[0]}
function Set-ShellIcon($a,$item){$o=@($a.Objects|?{"$($_.Name)" -eq $item});if($o.Count -ne 1){throw "item $item"};foreach($k in 'IconTexturePath','TexturePath','UnlockTexturePath'){if("$($o[0].$k)" -notmatch 'medium-HE-shell$'){throw "$item $k is $($o[0].$k)"};$o[0].$k='UI/Textures/Icons/HudIcons/vehiclePackages/medium-AT-shell'}}
