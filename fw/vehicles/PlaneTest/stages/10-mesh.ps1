# Ju 87: outside model (G-1), first person model (G-2 cockpit), own textures and shader presets
$ju='gameplay/vehicles/custom_planetest/';$cv="$dir\converted";$juChunks=@()
function New-JuTex($new,$file){
 $old='Gameplay/Vehicles/GER_Halberstadt_CLII/textures/T_GER_halberstadtCLII_'+$(if($new -like '*_CS'){'CS'}else{'NMA'})
 $x=Copy-Ebx $old $new;$e=$am.GetResEntry($old);$q=$am.GetType().GetMethod('GetResAs').MakeGenericMethod([FrostySdk.Resources.Texture]).Invoke($am,@($e,$null))
 $d=[IO.File]::ReadAllBytes($file);if($d.Length -ne $q.ChunkSize){throw "texture size $new $($d.Length) $($q.ChunkSize)"}
 $q.AssetNameHash=Get-Hash32 $new;$q.SetData($d);$q.ChunkId=$am.AddChunk($d,$null,$q,[int[]]@($bid))
 $z=$am.AddRes($new.ToLowerInvariant(),[FrostySdk.Managers.ResourceType]$e.ResType,$e.ResMeta,$q.SaveBytes(),[int[]]@($bid))
 $x.RootObject.Resource=[FrostySdk.Ebx.ResourceRef]::new($z.ResRid);$null=Add-NewAsset $x @($bid);$script:juChunks+=,@($q.ChunkId,[uint32]$q.AssetNameHash);return $x}
$sp=@{}
foreach($k in @('main','ext'),@('cockpit','cock')){
 $cs=New-JuTex ('Gameplay/Vehicles/Custom_PlaneTest/Ju87_'+$k[1]+'_CS') "$cv\$($k[1])_cs.bc7";$nm=New-JuTex ('Gameplay/Vehicles/Custom_PlaneTest/Ju87_'+$k[1]+'_NMA') "$cv\$($k[1])_nma.bc7"
 $so='Gameplay/Vehicles/GER_Halberstadt_CLII/Shaders/SSP_GER_Halberstadt_CLII_'+$k[0];$sh=Copy-Ebx $so ('Gameplay/Vehicles/Custom_PlaneTest/SSP_Ju87_'+$k[1]);$h=0
 foreach($p in $sh.RootObject.ShaderPreset.TextureParameters){switch("$($p.ParameterName)"){{$_ -in 'CS_Texture','BaseColor'}{$p.Value=New-Ref $cs;$h++}{$_ -in 'NAM_Texture','NAM'}{$p.Value=New-Ref $nm;$h++}}}
 foreach($p in $sh.RootObject.ShaderPreset.BoolParameters){if("$($p.ParameterName)" -eq 'UsePaintMask'){$p.Value=$false}}
 if($h -lt 2){throw "preset $so $h"};Add-NewAsset $sh @($bid);$sp[$am.GetEbxEntry($so).Guid]=$sh;"preset $($k[1]) $h textures"}
$newMesh=@{}
foreach($k in @('_mesh','ju87_mesh','ext',5),@('_cockpit_mesh','ju87_cockpit_mesh','cock',2)){
 $on='gameplay/vehicles/ger_halberstadt_clii/ger_halberstadt_clii'+$k[0];$mn=$ju+$k[1];$ma=Copy-Ebx $on $mn;$mr=$ma.RootObject;$mr.NameHash=Get-Hash32 $mn;$re=$am.GetResEntry($on)
 $script:raw=[IO.File]::ReadAllBytes("$cv\$($k[2]).res");if($raw.Length -ne $am.GetRes($re).Length){throw 'mesh header size'};$spec=(Get-Content "$cv\$($k[2]).json" -Raw|ConvertFrom-Json).lods
 function P32($o,[uint32]$v){[BitConverter]::GetBytes($v).CopyTo($script:raw,[int]$o)};function PT($o,$t){[Text.Encoding]::ASCII.GetBytes($t+[char]0).CopyTo($script:raw,[int]$o)}
 if($mn.Length -gt $on.Length){throw 'name length'}
 $p=[BitConverter]::ToInt32($raw,88);PT $p $mn;P32 96 ($p+$mn.LastIndexOf('/')+1);P32 104 (Get-Hash32 $mn)
 for($i=0;$i -lt $k[3];$i++){$pos=144+192*$i;$b=[IO.File]::ReadAllBytes("$cv\$($k[2])$i.bin");if($b.Length -ne $spec[$i].vsize+$spec[$i].isize -or [BitConverter]::ToInt32($raw,$pos+88) -ne $spec[$i].isize -or [BitConverter]::ToInt32($raw,$pos+92) -ne $spec[$i].vsize){throw "mesh bytes $mn $i"}
  $id=$am.AddChunk($b,$null,$null,[int[]]@($bid));$juChunks+=,@($id,[uint32](Get-Hash32 $mn));$id.ToByteArray().CopyTo($raw,$pos+100)
  $t=[BitConverter]::ToInt32($raw,$pos+128);PT $t ('Mesh:'+$mn+'_lod'+$i);P32 ($pos+144) ($t+5+$mn.LastIndexOf('/')+1);P32 ($pos+152) (Get-Hash32 ($mn+'_lod'+$i))}
 $r=$am.AddRes($mn,[FrostySdk.Managers.ResourceType]$re.ResType,$re.ResMeta,$raw,[int[]]@($bid));$mr.MeshSetResource=[FrostySdk.Ebx.ResourceRef]::new($r.ResRid);$h=0
 foreach($q in $mr.Materials){$s=$q.Internal.Shader;$n=$sp[$s.Shader.External.FileGuid];if($n){$s.Shader=New-Ref $n;$h++}};if($h -lt 1){throw 'mesh presets'}
 Add-NewAsset $ma @($bid);$newMesh[$am.GetEbxEntry($on).Guid]=$ma;"mesh $mn presets $h"}
# v0.1026: own copy of the stock Parabellum MG14 mesh whose index buffer is all zero (nothing is drawn). The gunner animation poses the
# proxy (#90) by its bones and ignores every transform we set on it, so an empty mesh is the only thing that hides it; the skeleton stays.
$gOn='gameplay/weapons/vehicleweapons/parabellummg14/parabellummg14_Mesh';$gNn=$ju+'mg14_none_mesh';$gA=Copy-Ebx $gOn $gNn;$gA.RootObject.NameHash=Get-Hash32 $gNn;$re=$am.GetResEntry($gOn)
$script:raw=[IO.File]::ReadAllBytes("$cv\para.res");$gb=[IO.File]::ReadAllBytes("$cv\para0.bin")
if($raw.Length -ne $am.GetRes($re).Length -or [Math]::Abs($gb.Length-[BitConverter]::ToInt32($raw,232)-[BitConverter]::ToInt32($raw,236)) -gt 15 -or $gNn.Length -gt $gOn.Length){throw 'empty gun mesh size'}
$p=[BitConverter]::ToInt32($raw,88);if([Text.Encoding]::ASCII.GetString($raw,$p,$gOn.Length) -ne $gOn){throw 'empty gun mesh name'};PT $p $gNn;P32 96 ($p+$gNn.LastIndexOf('/')+1);P32 104 (Get-Hash32 $gNn)
$id=$am.AddChunk($gb,$null,$null,[int[]]@($bid));$juChunks+=,@($id,[uint32](Get-Hash32 $gNn));$id.ToByteArray().CopyTo($raw,244)
$t=[BitConverter]::ToInt32($raw,272);if([Text.Encoding]::ASCII.GetString($raw,$t,5) -ne 'Mesh:'){throw 'empty gun mesh lod name'};PT $t ('Mesh:'+$gNn+'_lod0');P32 288 ($t+5+$gNn.LastIndexOf('/')+1);P32 296 (Get-Hash32 ($gNn+'_lod0'))
$r=$am.AddRes($gNn,[FrostySdk.Managers.ResourceType]$re.ResType,$re.ResMeta,$raw,[int[]]@($bid));$gA.RootObject.MeshSetResource=[FrostySdk.Ebx.ResourceRef]::new($r.ResRid)
Add-NewAsset $gA @($bid);$newMesh[$am.GetEbxEntry($gOn).Guid]=$gA;"empty stand-in for the stock Parabellum mesh: $($gb.Length) bytes"
