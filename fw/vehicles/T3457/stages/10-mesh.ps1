# Tiger mesh: LODs, part tables, wheel/gun/MG pivots, tracks, gunner sight
$re=$am.GetResEntry($name+'_Mesh')
$m=$am.GetType().GetMethod("GetResAs").MakeGenericMethod($mt).Invoke($am,@($re,$null))
$l=$m.Lods[0]
$s=$l.Sections[0]
$mn='gameplay/vehicles/custom_t3457/t3457_mesh'
$ma=Copy-Ebx ($name+'_Mesh') $mn
$mr=$ma.RootObject
$m.FullName=$mn
$m.Name='t3457_mesh'
$m.NameHash=Get-Hash32 $mn
$mr.NameHash=$m.NameHash
$lods=Get-Content "$dir\converted\lods.json" -Raw|ConvertFrom-Json
for($i=0;$i -lt 6;$i++){
 $lod=$m.Lods[$i];$spec=$lods[$i]
 $bytes=[IO.File]::ReadAllBytes("$dir\converted\$i.bin")
 if($bytes.Length -ne ($spec.vsize+$spec.isize)){throw 'size'}
 $lod.ChunkId=$am.AddChunk($bytes,$null,$null,[int[]]@($bid))
 $lod.Name=$mn+'_lod'+$i
 $lod.ShortName='t3457_mesh_lod'+$i
 $lod.FullName='Mesh:'+$lod.Name
 $lod.SetIndexBufferFormatSize($spec.width)
 $lod.VertexBufferSize=$spec.vsize;$lod.IndexBufferSize=$spec.isize
 for($j=0;$j -lt $lod.Sections.Count;$j++){
  $sec=$lod.Sections[$j];$sec.VertexCount=0;$sec.PrimitiveCount=0;$sec.VertexOffset=0;$sec.StartIndex=0
  if($j -in 1,4,5){$sec.VertexCount=$spec.vertices;$sec.PrimitiveCount=$spec.triangles}
  if($j -in 4,5){$sec.VertexOffset=$spec.vertices*36;$sec.StartIndex=$spec.triangles*3}
 }
}
# Keep BF1's composite part tables intact. The generic writer drops these on this profile.
$stream=$am.GetRes($re)
$raw=New-Object byte[] $stream.Length
if($stream.Read($raw,0,$raw.Length) -ne 51072){throw 'different mesh layout'}
function Put32($offset,[uint32]$number){[BitConverter]::GetBytes($number).CopyTo($raw,[int]$offset)}
function PutText($offset,$str){[Text.Encoding]::ASCII.GetBytes($str+[char]0).CopyTo($raw,[int]$offset)}
# part, axle position of the 16 road wheels
$kz=1/0.86
$road=@(@(52,-1.0868,.392,1.917),@(50,-1.0868,.392,1.1052),@(48,-1.0868,.392,.2289),@(46,-1.0868,.392,-.5087),@(54,-1.0868,.392,-1.2553),@(51,1.0863,.392,1.917),@(49,1.0863,.392,1.1052),@(47,1.0863,.392,.2289),@(45,1.0863,.392,-.5087),@(53,1.0863,.392,-1.2553),@(42,-1.0868,.392,-1.2553),@(41,1.0863,.392,-1.2553),@(6,-1.0868,.392,.2289),@(11,1.0863,.392,.2289),@(27,-1.0868,.392,-.5087),@(8,1.0863,.392,-.5087))
function Set-Box($offset){
 $j=0
 foreach($f in @(-1.6,-1.7,-3.0,0,1.6,3.6,5.0,0)){[BitConverter]::GetBytes([single]($f*$kz)).CopyTo($raw,($offset+$j));$j+=4}
}
Set-Box 0
PutText ([BitConverter]::ToInt32($raw,88)) $mn
Put32 96 (([BitConverter]::ToInt32($raw,88))+$mn.LastIndexOf('/')+1)
Put32 104 (Get-Hash32 $mn)
for($i=0;$i -lt 6;$i++){
 $lod=$m.Lods[$i];$spec=$lods[$i]
 $pos=144+192*$i
 if([BitConverter]::ToUInt64($raw,(32+8*$i)) -ne $pos){throw 'lod layout'}
 Put32 ($pos+84) $(if($spec.width -eq 4){46}else{33})
 Put32 ($pos+88) $spec.isize
 Put32 ($pos+92) $spec.vsize
 $lod.ChunkId.ToByteArray().CopyTo($raw,($pos+100))
 $textpos=[BitConverter]::ToInt32($raw,($pos+128))
 PutText $textpos ('Mesh:'+$mn+'_lod'+$i)
 Put32 ($pos+144) ($textpos+5+$mn.LastIndexOf('/')+1)
 Put32 ($pos+152) (Get-Hash32 ($mn+'_lod'+$i))
 $bb=[BitConverter]::ToInt32($raw,($pos+168))
 foreach($part in @(0,1,29,33,34,35,36,37,43,44)+@($road|%{$_[0]})){Set-Box ($bb+32*$part)}
 $start=[BitConverter]::ToInt32($raw,($pos+12))
 for($j=0;$j -lt $lod.Sections.Count;$j++){
  $sec=$lod.Sections[$j];$off=$start+304*$j
  if($raw[$off+48] -ne $sec.VertexStride){throw 'section layout'}
  Put32 ($off+32) $sec.PrimitiveCount
  Put32 ($off+36) $sec.StartIndex
  Put32 ($off+40) $sec.VertexOffset
  Put32 ($off+44) $sec.VertexCount
 }
}

# v0.7: move the gun part pivot to the Tiger trunnion in every LOD.
foreach($o7 in 16512,22512,28512,34512,40512,46496){
 if([Math]::Abs([BitConverter]::ToSingle($raw,$o7+4)-1.8156513) -gt 1e-4 -or [Math]::Abs([BitConverter]::ToSingle($raw,$o7+8)-0.5849711) -gt 1e-4){throw 'gun pivot layout'}
 $j=0;foreach($f in 0,1.6084,1.4343){[BitConverter]::GetBytes([single]$f).CopyTo($raw,($o7+$j));$j+=4}
 foreach($w in @(33,1.0872,.6101,2.5756),@(34,-1.0872,.6101,2.5756),@(35,-1.0873,.5159,-1.9236),@(36,1.0868,.5159,-1.9236)){
  $q=$o7+64*$w[0];if([Math]::Abs([Math]::Abs([BitConverter]::ToSingle($raw,$q))-.698) -gt .002){throw "wheel part $($w[0])"}
  for($j=0;$j -lt 3;$j++){[BitConverter]::GetBytes([single]$w[$j+1]).CopyTo($raw,($q+4*$j))}
 }
 foreach($w in (@($road)+,@(1,0,1.6084,1.4343))){
  # bind matrix: identity rotation, axle centre
  $q=$o7-48+64*$w[0];$j=0
  foreach($f in 1,0,0,0,0,1,0,0,0,0,1,0){[BitConverter]::GetBytes([single]$f).CopyTo($raw,($q+$j));$j+=4}
  for($j=0;$j -lt 3;$j++){[BitConverter]::GetBytes([single]$w[$j+1]).CopyTo($raw,($q+48+4*$j))}
 }
 foreach($w in @(57..60)){
  $q=$o7+64*$w;$px=[BitConverter]::ToSingle($raw,$q);if([Math]::Abs([Math]::Abs($px)-.698) -gt .002){throw "side part $w"}
  [BitConverter]::GetBytes([single]($px+[Math]::Sign($px)*.3331)).CopyTo($raw,$q)
 }
}
# T-34: the turret parts 29-32 sit on the T-34 turret ring (the Renault ring is further back and higher)
foreach($o7 in 16512,22512,28512,34512,40512,46496){foreach($w in 29,30,31,32){$q=$o7+64*$w
 if([Math]::Abs([BitConverter]::ToSingle($raw,$q+4)-1.5653) -gt 1e-3 -or [Math]::Abs([BitConverter]::ToSingle($raw,$q+8)-.1929) -gt 1e-3){throw "turret part $w"}
 $j=0;foreach($f in 0,1.32,.8449){[BitConverter]::GetBytes([single]$f).CopyTo($raw,($q+$j));$j+=4}}}
# v0.66 hull DT part 43: identity bind on the ball mount pivot
foreach($o7 in 16512,22512,28512,34512,40512,46496){$q=$o7-48+64*43;$j=0;foreach($f in 1,0,0,0,0,1,0,0,0,0,1,0,-.4616,1.0677,2.1016){[BitConverter]::GetBytes([single]$f).CopyTo($raw,($q+$j));$j+=4}}
foreach($o7 in 16512,22512,28512,34512,40512,46496){for($w=0;$w -lt 61;$w++){for($j=0;$j -lt 3;$j++){$q=$o7+64*$w+4*$j;[BitConverter]::GetBytes([single]([BitConverter]::ToSingle($raw,$q)*$kz)).CopyTo($raw,$q)}}}
$nr=$am.AddRes($mn,[FrostySdk.Managers.ResourceType]$re.ResType,$re.ResMeta,$raw,[int[]]@($bid))
$mr.MeshSetResource=[FrostySdk.Ebx.ResourceRef]::new($nr.ResRid)
"mesh saved $($raw.Length)"
$tn='Gameplay/Vehicles/Custom_T3457/T3457_CS'
$to='Gameplay/Vehicles/FRA_Renault-FT17/Textures/T_FRA_Renault-FT17_CS'
$tx=Copy-Ebx $to $tn
$tr=$am.GetResEntry($to)
$t=$am.GetType().GetMethod('GetResAs').MakeGenericMethod([FrostySdk.Resources.Texture]).Invoke($am,@($tr,$null))
$img=[IO.File]::ReadAllBytes("$dir\converted\diffuse.bc7")
$t.AssetNameHash=Get-Hash32 $tn
$t.SetData($img)
$t.ChunkId=$am.AddChunk($img,$null,$t,[int[]]@($bid))
$tr2=$am.AddRes($tn.ToLowerInvariant(),[FrostySdk.Managers.ResourceType]$tr.ResType,$tr.ResMeta,$t.SaveBytes(),[int[]]@($bid))
$tx.RootObject.Resource=[FrostySdk.Ebx.ResourceRef]::new($tr2.ResRid)
Add-NewAsset $tx @($bid)
$nn='Gameplay/Vehicles/Custom_T3457/T3457_NMA'
$no='Gameplay/Vehicles/FRA_Renault-FT17/Textures/T_FRA_Renault-FT17_NMA'
$nx=Copy-Ebx $no $nn
$nre=$am.GetResEntry($no)
$nt=$am.GetType().GetMethod('GetResAs').MakeGenericMethod([FrostySdk.Resources.Texture]).Invoke($am,@($nre,$null))
$nb=[IO.File]::ReadAllBytes("$dir\converted\normal.bc7")
$nt.AssetNameHash=Get-Hash32 $nn
$nt.SetData($nb)
$nt.ChunkId=$am.AddChunk($nb,$null,$nt,[int[]]@($bid))
$nr2=$am.AddRes($nn.ToLowerInvariant(),[FrostySdk.Managers.ResourceType]$nre.ResType,$nre.ResMeta,$nt.SaveBytes(),[int[]]@($bid))
$nx.RootObject.Resource=[FrostySdk.Ebx.ResourceRef]::new($nr2.ResRid)
Add-NewAsset $nx @($bid)
$sh=Copy-Ebx 'Gameplay/Vehicles/FRA_Renault-FT17/Shaders/SSP_FRA_Renault-FT17_main' 'Gameplay/Vehicles/Custom_T3457/SSP_T3457'
foreach($param in $sh.RootObject.ShaderPreset.TextureParameters){if($param.ParameterName.ToString() -eq 'CS_Texture'){$param.Value=New-Ref $tx}}
foreach($param in $sh.RootObject.ShaderPreset.TextureParameters){if($param.ParameterName.ToString() -eq 'NAM_Texture'){$param.Value=New-Ref $nx}}
Add-NewAsset $sh @($bid)
$mr.Materials[1].Internal.Shader.Shader=New-Ref $sh
Add-NewAsset $ma @($bid)
# v0.8 scrolling Tiger tracks
$tkOld='gameplay/vehicles/fra_renault-ft17/fra_renault-ft17_tracks_mesh'
$tkName='gameplay/vehicles/custom_t3457/t3457_tracks_mesh'
$trackChunks=@()
function New-TrackTex($old,$new,$file){
 $x=Copy-Ebx $old $new;$e=$am.GetResEntry($old)
 $q=$am.GetType().GetMethod('GetResAs').MakeGenericMethod([FrostySdk.Resources.Texture]).Invoke($am,@($e,$null))
 $d=[IO.File]::ReadAllBytes($file);if($d.Length -ne $q.ChunkSize){throw 'track texture size'}
 $q.AssetNameHash=Get-Hash32 $new;$q.SetData($d);$q.ChunkId=$am.AddChunk($d,$null,$q,[int[]]@($bid))
 $z=$am.AddRes($new.ToLowerInvariant(),[FrostySdk.Managers.ResourceType]$e.ResType,$e.ResMeta,$q.SaveBytes(),[int[]]@($bid))
 $x.RootObject.Resource=[FrostySdk.Ebx.ResourceRef]::new($z.ResRid)
 $null=Add-NewAsset $x @($bid)
 $script:trackChunks+=,@($q.ChunkId,[uint32]$q.AssetNameHash)
 return $x
}
$tcs=New-TrackTex 'Gameplay/Vehicles/FRA_Renault-FT17/Textures/T_FRA_Renault-FT17_Track_CS' 'Gameplay/Vehicles/Custom_T3457/T3457_Track_CS' "$dir\converted\track_cs.bc7"
$tnm=New-TrackTex 'Gameplay/Vehicles/FRA_Renault-FT17/Textures/T_FRA_Renault-FT17_Track_NMA' 'Gameplay/Vehicles/Custom_T3457/T3457_Track_NMA' "$dir\converted\track_nma.bc7"
$tkm=Copy-Ebx $tkOld $tkName
$tkm.RootObject.NameHash=Get-Hash32 $tkName
$hits=0
foreach($param in $tkm.RootObject.Materials[0].Internal.Shader.TextureParameters){
 if($param.ParameterName.ToString() -eq 'CS_Texture'){$param.Value=New-Ref $tcs;$hits++}
 if($param.ParameterName.ToString() -eq 'NAM_Texture'){$param.Value=New-Ref $tnm;$hits++}
}
if($hits -ne 2){throw 'track material'}
$tre=$am.GetResEntry($tkOld);$ts=$am.GetRes($tre);$hull=$raw;$raw=New-Object byte[] $ts.Length
if($ts.Read($raw,0,$raw.Length) -ne 1288 -or [BitConverter]::ToInt32($raw,232) -ne 4512 -or [BitConverter]::ToInt32($raw,236) -ne 27968){throw 'track layout'}
$tsp=Get-Content "$dir\converted\tracks.json" -Raw|ConvertFrom-Json
$tb=[IO.File]::ReadAllBytes("$dir\converted\tracks.bin");if($tb.Length -ne $tsp.vsize+$tsp.isize){throw 'track bytes'}
$tid=$am.AddChunk($tb,$null,$null,[int[]]@($bid))
$j=0;foreach($f in -.25,-.02,-2.25,0,.25,.95,2.81,0){[BitConverter]::GetBytes([single]($f*$kz)).CopyTo($raw,$j);$j+=4}
PutText 1077 $tkName
Put32 96 (1077+$tkName.LastIndexOf('/')+1)
Put32 104 (Get-Hash32 $tkName)
Put32 232 $tsp.isize;Put32 236 $tsp.vsize
$tid.ToByteArray().CopyTo($raw,244)
PutText 1003 ('Mesh:'+$tkName+'_lod0')
Put32 288 (1003+5+$tkName.LastIndexOf('/')+1)
Put32 296 (Get-Hash32 ($tkName+'_lod0'))
foreach($q in @(336,0,0),@(640,($tsp.triangles*3),($tsp.vertices*40))){Put32 ($q[0]+32) $tsp.triangles;Put32 ($q[0]+36) $q[1];Put32 ($q[0]+40) $q[2];Put32 ($q[0]+44) $tsp.vertices}
$tr3=$am.AddRes($tkName,[FrostySdk.Managers.ResourceType]$tre.ResType,$tre.ResMeta,$raw,[int[]]@($bid))
$raw=$hull
$tkm.RootObject.MeshSetResource=[FrostySdk.Ebx.ResourceRef]::new($tr3.ResRid)
Add-NewAsset $tkm @($bid)
$trackChunks+=,@($tid,[uint32](Get-Hash32 $tkName))
# v0.36 mirrored mesh for the right side: the teeth sit 1 cm off centre
$zr_name='gameplay/vehicles/custom_t3457/t3457_tracks_r_mesh'
$zr_m=Copy-Ebx $tkOld $zr_name;$zr_m.RootObject.NameHash=Get-Hash32 $zr_name;$hits=0
foreach($param in $zr_m.RootObject.Materials[0].Internal.Shader.TextureParameters){
 if($param.ParameterName.ToString() -eq 'CS_Texture'){$param.Value=New-Ref $tcs;$hits++}
 if($param.ParameterName.ToString() -eq 'NAM_Texture'){$param.Value=New-Ref $tnm;$hits++}
}
if($hits -ne 2 -or [object]::ReferenceEquals($zr_m.RootObject,$tkm.RootObject)){throw 'right track material'}
$zr_s=$am.GetRes($am.GetResEntry($tkName));$hull=$raw;$raw=New-Object byte[] $zr_s.Length
if($zr_s.Read($raw,0,$raw.Length) -ne 1288 -or [BitConverter]::ToInt32($raw,232) -ne $tsp.isize){throw 'right track layout'}
$zr_b=[IO.File]::ReadAllBytes("$dir\converted\tracks_r.bin");if($zr_b.Length -ne $tsp.vsize+$tsp.isize){throw 'right track bytes'}
$zr_id=$am.AddChunk($zr_b,$null,$null,[int[]]@($bid));$zr_id.ToByteArray().CopyTo($raw,244)
PutText 1077 $zr_name;Put32 96 (1077+$zr_name.LastIndexOf('/')+1);Put32 104 (Get-Hash32 $zr_name)
PutText 1003 ('Mesh:'+$zr_name+'_lod0');Put32 288 (1003+5+$zr_name.LastIndexOf('/')+1);Put32 296 (Get-Hash32 ($zr_name+'_lod0'))
$zr_r=$am.AddRes($zr_name,[FrostySdk.Managers.ResourceType]$tre.ResType,$tre.ResMeta,$raw,[int[]]@($bid));$raw=$hull
$zr_m.RootObject.MeshSetResource=[FrostySdk.Ebx.ResourceRef]::new($zr_r.ResRid)
Add-NewAsset $zr_m @($bid);$trackChunks+=,@($zr_id,[uint32](Get-Hash32 $zr_name))
# v0.36 gunner sight: reticle and black surround as geometry on the stock tank hunter scope material
$zs_old='gameplay/vehicles/general_ironsights/tankscope/tankscope_mesh';$zs_name='gameplay/vehicles/custom_t3457/t3457_scope_mesh'
$zs_m=Copy-Ebx $zs_old $zs_name;$zs_m.RootObject.NameHash=Get-Hash32 $zs_name;$zs_n=0
# v0.38 layered sight: tube wall on slot 1 (own copy of the stock ring parameters), rifle lens glass on slot 2, stock soft edge on slot 0
$zs_w=$zs_m.RootObject.Materials[1].Internal.Shader.VectorParameters;$zs_w.Clear()
foreach($zs_v in $zs_m.RootObject.Materials[3].Internal.Shader.VectorParameters){
 $zs_c=[Activator]::CreateInstance($zs_v.GetType());$zs_c.ParameterName=$zs_v.ParameterName;$zs_c.ParameterType=$zs_v.ParameterType;$zs_x=[Activator]::CreateInstance($zs_v.Value.GetType())
 foreach($ax in 'x','y','z','w'){$zs_x.$ax=$zs_v.Value.$ax};if("$($zs_v.ParameterName)" -eq 'BaseColor'){$zs_x.x=[single]0.09;$zs_x.y=[single]0.09;$zs_x.z=[single]0.09}
 $zs_c.Value=$zs_x;$zs_w.Add($zs_c)
}
# v0.40 the soft edge uses the stock rifle scope shadow; the airplane scope material refracts and broke the rim
$zs_k=$am.GetEbx('gameplay/weapons/accessories/optics/scope_zoom/scope_shadow_Mesh');$zs_g=$zs_k.RootObject.Materials[0].Internal.Shader
if($am.GetEbxEntry($zs_g.Shader.External.FileGuid).Name -notlike '*/Zoomshadow'){throw 'scope shadow'}
$zs_m.RootObject.Materials[2].Internal.Shader=$zs_g
foreach($zs_v in $zs_m.RootObject.Materials[3].Internal.Shader.VectorParameters){
 $zs_p=$zs_v.ParameterName.ToString();if($zs_p -notin 'SkyVis','Smoothness','Metalness','BaseColor'){throw "scope parameter $zs_p"}
 $zs_v.Value.x=0;$zs_v.Value.y=0;$zs_v.Value.z=0;$zs_n++
}
if($zs_n -ne 4){throw 'scope material'}
$zs_e=$am.GetResEntry($zs_old);$zs_s=$am.GetRes($zs_e);$hull=$raw;$raw=New-Object byte[] $zs_s.Length
if($zs_s.Read($raw,0,$raw.Length) -ne 1856 -or [BitConverter]::ToInt32($raw,232) -ne 18512 -or [BitConverter]::ToInt32($raw,236) -ne 96256 -or [BitConverter]::ToInt32($raw,1264) -ne 640 -or [BitConverter]::ToInt32($raw,176) -ne 2){throw 'scope layout'}
$zs_j=Get-Content "$dir\converted\scope.json" -Raw|ConvertFrom-Json
$zs_b=[IO.File]::ReadAllBytes("$dir\converted\scope.bin");if($zs_b.Length -ne $zs_j.vsize+$zs_j.isize){throw 'scope bytes'}
$j=0;foreach($f in $zs_j.box[0],$zs_j.box[1],$zs_j.box[2],0,$zs_j.box[3],$zs_j.box[4],$zs_j.box[5],0){[BitConverter]::GetBytes([single]$f).CopyTo($raw,$j);$j+=4}
$zs_id=$am.AddChunk($zs_b,$null,$null,[int[]]@($bid));$zs_id.ToByteArray().CopyTo($raw,244)
$p9=[BitConverter]::ToInt32($raw,88);PutText $p9 $zs_name;Put32 96 ($p9+$zs_name.LastIndexOf('/')+1);Put32 104 (Get-Hash32 $zs_name)
$p9=[BitConverter]::ToInt32($raw,272);PutText $p9 ('Mesh:'+$zs_name+'_lod0');Put32 288 ($p9+5+$zs_name.LastIndexOf('/')+1);Put32 296 (Get-Hash32 ($zs_name+'_lod0'))
Put32 232 $zs_j.isize;Put32 236 $zs_j.vsize
if([BitConverter]::ToInt32($raw,176) -ne 2 -or $raw[1778] -ne 0 -or $raw[1779] -ne 2){throw 'sight transparent list'}
$zs_h='1c03000000000000000000000000000000000000000000000000000001070000090506000608080007081000210618000000ff000000ff000000ff000000ff000000ff000000ff000000ff000000ff000000ff000000ff000000ff001c0000000000000000000000000000000501000001070000090506000608080007081000210618000000ff000000ff000000ff000000ff000000ff000000ff000000ff000000ff000000ff000000ff000000ff001c00000000000000000000000000000005020000';for($j=0;$j -lt 196;$j++){$raw[320+608+48+$j]=[Convert]::ToByte($zs_h.Substring(2*$j,2),16)}
for($j=0;$j -lt 4;$j++){$o9=320+304*$j;for($k=0;$k -lt 4;$k++){Put32 ($o9+32+4*$k) $zs_j.sections[$j][$k]}}
$zs_r=$am.AddRes($zs_name,[FrostySdk.Managers.ResourceType]$zs_e.ResType,$zs_e.ResMeta,$raw,[int[]]@($bid));$raw=$hull
$zs_m.RootObject.MeshSetResource=[FrostySdk.Ebx.ResourceRef]::new($zs_r.ResRid)
Add-NewAsset $zs_m @($bid);$trackChunks+=,@($zs_id,[uint32](Get-Hash32 $zs_name))
"right track and sight ready"
$skins=@(
 @{Key='T3457_Green';Dir='Green';Name='4BO 綠';Desc='蘇聯戰車常見的 4BO 橄欖綠塗裝，沒有額外的迷彩與標記。';En='4BO Green';EnDesc='The plain 4BO olive green of Soviet tanks, without camouflage or markings.'},
 @{Key='T3457_Native02';Dir='Native02';Name='冬季白洗';Desc='大面積白色冬季塗料，邊緣磨損處露出綠漆。';En='Winter Whitewash';EnDesc='Heavy winter whitewash, worn at the edges to the green underneath.'},
 @{Key='T3457_Native03';Dir='Native03';Name='林地斑塊';Desc='橄欖綠底色配紅褐與土黃斑點。';En='Woodland Patches';EnDesc='Olive green base with red-brown and earth-yellow spots.'},
 @{Key='T3457_Native04';Dir='Native04';Name='白帶秋林';Desc='白色弧帶切過橙棕與深綠底色。';En='Autumn White Band';EnDesc='White arcs cutting across orange-brown and dark green.'},
 @{Key='T3457_Native05';Dir='Native05';Name='草原黃綠';Desc='淺黃與灰綠形成的寬幅曲線。';En='Steppe Yellow-Green';EnDesc='Broad curves of pale yellow and grey-green.'},
 @{Key='T3457_Native06';Dir='Native06';Name='沙漠赤紋';Desc='沙黃底色配紅褐波紋。';En='Desert Red Stripes';EnDesc='Sand yellow base with red-brown ripple stripes.'},
 @{Key='T3457_Native07';Dir='Native07';Name='深林暗斑';Desc='暗灰、草綠與土黃交錯的斑塊。';En='Deep Forest Mottle';EnDesc='Dark grey, grass green and earth yellow interleaved.'},
 @{Key='T3457_Native08';Dir='Native08';Name='雪林碎斑';Desc='橄欖綠底色上白色不規則環紋。';En='Snow Forest Splinter';EnDesc='Irregular white ring marks over an olive green base.'}
)
