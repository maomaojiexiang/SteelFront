# own art: textures, skins, wreck
# ---- v0.29 own art: textures, skins, wreck
function New-Tex($old,$new,$file,$ids,$track=$true,$own=@()){
 $x=Copy-Ebx $old $new;$e=$am.GetResEntry($old)
 $q=$am.GetType().GetMethod('GetResAs').MakeGenericMethod([FrostySdk.Resources.Texture]).Invoke($am,@($e,$null))
 $d=[IO.File]::ReadAllBytes($file);if($d.Length -ne $q.ChunkSize){throw "texture size $new $($d.Length) $($q.ChunkSize)"}
 $q.AssetNameHash=Get-Hash32 $new;$q.SetData($d);$q.ChunkId=$am.AddChunk($d,$null,$q,[int[]]@($own))
 $z=$am.AddRes($new.ToLowerInvariant(),[FrostySdk.Managers.ResourceType]$e.ResType,$e.ResMeta,$q.SaveBytes(),[int[]]@($ids))
 $x.RootObject.Resource=[FrostySdk.Ebx.ResourceRef]::new($z.ResRid)
 $null=Add-NewAsset $x @($ids)
 if($track){$script:trackChunks+=,@($q.ChunkId,[uint32]$q.AssetNameHash)}else{$am.GetChunkEntry($q.ChunkId).IsTocChunk=$true;$script:uiChunks+=$q.ChunkId}
 return $x
}
$uiChunks=@()
$ft='Gameplay/Vehicles/FRA_Renault-FT17/';$tg='Gameplay/Vehicles/Custom_Tiger_E/'
$paint1=$ft+'Unlocks/U_FRA_FT-17_Paint_01'
$paintEntry=$am.GetEbxEntry($paint1);$paintBundles=@($paintEntry.Bundles)
$paintGuid=$paintEntry.Guid;$paintRoot=$am.GetEbx($paint1).RootInstanceGuid
function Get-PlainHash([string]$str){[long]$h=5381;foreach($ch in $str.ToCharArray()){$h=(($h*33) -bxor [int]$ch) -band 4294967295L};return [uint32]$h}
foreach($sk in $skins){
 $tx9=New-Tex $to ($tg+'Skins/'+$sk.Key+'_CS') $(if($sk.Dir -eq 'Sand'){"$dir\converted-v38\Sand.bc7"}elseif($sk.Dir -in "312","509"){"$dir\converted-v32\$($sk.Key).bc7"}else{"$dir\CamoCheck\$($sk.Dir)\diffuse.bc7"}) @($bid) $true @($bid)
 # same class guids as the stock variation, so the variation table can be retargeted one to one
 $vn=$tg+'Skins/'+$sk.Key+'_variation'
 $va=Copy-Ebx ($ft+'FRA_Renault-FT17_variation_01') $vn;$va.RootObject.NameHash=Get-Hash32 $vn;$n9=0
 foreach($obj in $va.Objects){if($obj.GetType().Name -eq 'MeshMaterialVariation' -and $obj.Shader.Shader.Type.ToString() -eq 'External'){$obj.Shader.Shader=New-Ref $sh;$vp9=$obj.Shader.VectorParameters;$tp9=$obj.Shader.TextureParameters
  for($i9=$vp9.Count-1;$i9 -ge 0;$i9--){if("$($vp9[$i9].ParameterName)" -ne 'Color'){$vp9.RemoveAt($i9)}}
  $base=@($sh.RootObject.ShaderPreset.VectorParameters|?{"$($_.ParameterName)" -eq 'Color'})[0].Value
  if($vp9.Count -ne 1 -or $tp9.Count -ne 1 -or !$base){throw 'variation params'}
  foreach($ax in 'x','y','z','w'){$vp9[0].Value.$ax=$base.$ax}
  $tp9[0].ParameterName='CS_Texture';$tp9[0].Value=New-Ref $tx9;$obj.Shader.BoolParameters.Clear();$n9++}}
 if($n9 -ne 1){throw "variation shader $n9"}
 Add-NewAsset $va @($bid)
 $u=Copy-Ebx $paint1 ($tg+'Unlocks/U_'+$sk.Key)
 $u.RootObject.DebugUnlockId='U_'+$sk.Key;$u.RootObject.Identifier=Get-PlainHash ('U_'+$sk.Key);$u.RootObject.AutoAvailable=$false
 Add-NewAsset $u ($paintBundles+@($bid))
 $sk.Var=$va;$sk.Unlock=$u;$sk.Id=$u.RootObject.Identifier;$sk.Hash=$va.RootObject.NameHash
}
"skins $(($skins|%{"$($_.Key)=$($_.Id)/$($_.Hash)"}) -join ' ')"
if(@($skins|%{$_.Id}|select -Unique).Count -ne 6 -or @($skins|%{$_.Hash}|select -Unique).Count -ne 6){throw 'skin ids'}
# unlock -> variation table; the desert auto-paint of the Renault is left out on purpose
$ovd=Copy-Ebx ($ft+'FT_ObjectVariationData') ($tg+'Tiger_E_ObjectVariationData')
$ovl=$ovd.RootObject.Data.Internal.ObjectVariations
if($ovl.Count -ne 14){throw 'variation list'}
while($ovl.Count -gt 6){$ovl.RemoveAt(6)}
for($i9=0;$i9 -lt 6;$i9++){$ovl[$i9].UnlockAsset=New-Ref $skins[$i9].Unlock;$ovl[$i9].ObjectVariation=New-Ref $skins[$i9].Var}
Add-NewAsset $ovd @($bid)
# wreck
$wo=$ft.ToLowerInvariant()+'fra_renault-ft17_wreck_Mesh';$wn='gameplay/vehicles/custom_tiger_e/tiger_e_wreck_mesh'
$wcs=New-Tex 'Gameplay/Vehicles/GBR_MarkV/Textures/T_GBR_MarkV_CS' ($tg+'Tiger_E_Wreck_CS') "$dir\Wreck\rigid\Scorched.bc7" @($bid) $true @($bid)
$wnm=New-Tex 'Gameplay/Vehicles/GER_FK96/Textures/T_GER_FK_96_NMA' ($tg+'Tiger_E_Wreck_NMA') "$dir\Wreck\rigid\Neutral_NMA.bc7" @($bid) $true @($bid)
$wm=Copy-Ebx $wo $wn;$wm.RootObject.NameHash=Get-Hash32 $wn;$n9=0
foreach($param in $wm.RootObject.Materials[0].Internal.Shader.TextureParameters){
 if($param.ParameterName.ToString() -eq 'CS_Texture'){$param.Value=New-Ref $wcs;$n9++}
 if($param.ParameterName.ToString() -eq 'NAM_Texture'){$param.Value=New-Ref $wnm;$n9++}}
if($n9 -ne 2){throw 'wreck material'}
$wre=$am.GetResEntry($wo);$ws=$am.GetRes($wre);$hull=$raw;$raw=New-Object byte[] $ws.Length
if($ws.Read($raw,0,$raw.Length) -ne 10936 -or [BitConverter]::ToInt32($raw,148+84-4) -ne 33){throw 'wreck layout'}
$j=0;foreach($f in -2.35,-.02,-2.67,0,2.35,1.99,2.86,0){[BitConverter]::GetBytes([single]($f*$kz)).CopyTo($raw,$j);$j+=4}
$p9=[BitConverter]::ToInt32($raw,88);PutText $p9 $wn;Put32 96 ($p9+$wn.LastIndexOf('/')+1);Put32 104 (Get-Hash32 $wn)
$wsp=Get-Content "$dir\Wreck\rigid\Wreck.json" -Raw|ConvertFrom-Json
for($i9=0;$i9 -lt 6;$i9++){
 $sp9=$wsp[$i9];$pos=144+176*$i9
 if([BitConverter]::ToUInt64($raw,(32+8*$i9)) -ne $pos){throw 'wreck lod'}
 $wb=[IO.File]::ReadAllBytes("$dir\converted-v66\Wreck$i9.bin");if($wb.Length -ne $sp9.vsize+$sp9.isize -or $sp9.width -ne 2 -or $sp9.vertices -gt 65535){throw 'wreck bytes'}
 $wid=$am.AddChunk($wb,$null,$null,[int[]]@($bid));$trackChunks+=,@($wid,[uint32](Get-Hash32 $wn))
 Put32 ($pos+88) $sp9.isize;Put32 ($pos+92) $sp9.vsize;$wid.ToByteArray().CopyTo($raw,$pos+100)
 $p9=[BitConverter]::ToInt32($raw,$pos+128);PutText $p9 ('Mesh:'+$wn+'_lod'+$i9);Put32 ($pos+144) ($p9+5+$wn.LastIndexOf('/')+1);Put32 ($pos+152) (Get-Hash32 ($wn+'_lod'+$i9))
 $st9=[BitConverter]::ToInt32($raw,$pos+12);$cn=[BitConverter]::ToInt32($raw,$pos+8)
 for($j=0;$j -lt $cn;$j++){$o9=$st9+304*$j;$v9=0,0,0,0
  if($raw[$o9+48] -ne $(if($j -lt 3){32}else{8})){throw 'wreck section'}
  if($j -eq 0){$v9=$sp9.triangles,0,0,$sp9.vertices}
  if($j -eq 3){$v9=$sp9.triangles,$sp9.depthStartIndex,$sp9.depthVertexOffset,$sp9.depthVertices}
  for($k=0;$k -lt 4;$k++){Put32 ($o9+32+4*$k) $v9[$k]}}
}
$wr3=$am.AddRes($wn,[FrostySdk.Managers.ResourceType]$wre.ResType,$wre.ResMeta,$raw,[int[]]@($bid));$raw=$hull
$wm.RootObject.MeshSetResource=[FrostySdk.Ebx.ResourceRef]::new($wr3.ResRid)
Add-NewAsset $wm @($bid)
$wbOld=$ft+'FRA_Renault-FT17_wreck';$wbGuid=$am.GetEbxEntry($wbOld).Guid;$wbRoot=$am.GetEbx($wbOld).RootInstanceGuid
$wpO=$ft+'FRA_Renault-FT17_wreck_Physics_Win32';$wpN=$tg+'Tiger_E_wreck_Physics_Win32';$wph=Copy-Ebx $wpO $wpN;$wpr=$am.GetResEntry($wpO);$wpb=[IO.File]::ReadAllBytes("$dir\converted-v66\wreck.hkres");if($wpb.Length -ne $wpr.OriginalSize){throw 'wreck collision size'}
$wps=$am.AddRes($wpN.ToLowerInvariant(),[FrostySdk.Managers.ResourceType]$wpr.ResType,$wpr.ResMeta,$wpb,[int[]]@($bid));$wph.RootObject.Resource=[FrostySdk.Ebx.ResourceRef]::new($wps.ResRid);Add-NewAsset $wph @($bid)
$wbp=Copy-Ebx $wbOld ($tg+'Tiger_E_wreck');$wpg=$am.GetEbxEntry($wpO).Guid;$wpc=0;foreach($o in $wbp.Objects){if($o.GetType().Name -in 'PhysicsEntityData','RigidBodyData' -and $o.Asset.External.FileGuid -eq $wpg){$o.Asset=New-Ref $wph;$wpc++}};if($wpc -ne 3){throw "wreck physics $wpc"};$wbp.RootObject.Object.Internal.Mesh=New-Ref $wm
Add-NewAsset $wbp @($bid)
"wreck ready"
$blank=@{}
foreach($zz_part in 'tracks36_left','tracks36_right','chains'){
 $zz_bo=$ft.ToLowerInvariant()+'fra_renault-ft17_'+$zz_part+'_Mesh';$zz_bn='gameplay/vehicles/custom_tiger_e/tiger_e_no_'+$zz_part+'_mesh'
 $zz_bm=Copy-Ebx $zz_bo $zz_bn;$zz_bm.RootObject.NameHash=Get-Hash32 $zz_bn
 $zz_bre=$am.GetResEntry($zz_bo);$zz_bs=$am.GetRes($zz_bre);$hull=$raw;$raw=New-Object byte[] $zz_bs.Length;$null=$zz_bs.Read($raw,0,$raw.Length)
 $p9=[BitConverter]::ToInt32($raw,88);PutText $p9 $zz_bn;Put32 96 ($p9+$zz_bn.LastIndexOf('/')+1);Put32 104 (Get-Hash32 $zz_bn);$n9=0
 for($i9=0;$i9 -lt 6;$i9++){
  $pos=[int][BitConverter]::ToUInt64($raw,(32+8*$i9));if(!$pos){continue}
  $len=[BitConverter]::ToInt32($raw,$pos+88)+[BitConverter]::ToInt32($raw,$pos+92);if($len -lt 10000 -or $len -gt 300000){throw 'blank size'}
  $wid=$am.AddChunk((New-Object byte[] $len),$null,$null,[int[]]@($bid));$trackChunks+=,@($wid,[uint32](Get-Hash32 $zz_bn));$wid.ToByteArray().CopyTo($raw,$pos+100)
  $p9=[BitConverter]::ToInt32($raw,$pos+128);PutText $p9 ('Mesh:'+$zz_bn+'_lod'+$i9);Put32 ($pos+144) ($p9+5+$zz_bn.LastIndexOf('/')+1);Put32 ($pos+152) (Get-Hash32 ($zz_bn+'_lod'+$i9));$n9++}
 $zz_br=$am.AddRes($zz_bn,[FrostySdk.Managers.ResourceType]$zz_bre.ResType,$zz_bre.ResMeta,$raw,[int[]]@($bid));$raw=$hull
 $zz_bm.RootObject.MeshSetResource=[FrostySdk.Ebx.ResourceRef]::new($zz_br.ResRid);Add-NewAsset $zz_bm @($bid)
 $blank[$am.GetEbxEntry($zz_bo).Guid]=$zz_bm;"blank $zz_part lods $n9"
}
$pack0=$ft+'Unlocks/U_FRA_FT_Package_37mm'
$own=Copy-Ebx $pack0 ($tg+'Unlocks/U_TigerE_Package_88')
$own.RootObject.DebugUnlockId='U_TigerE_Package_88';$own.RootObject.Identifier=Get-PlainHash 'U_TigerE_Package_88';$own.RootObject.AutoAvailable=$true
if($own.RootObject.Unlocks.Count -ne 4){throw 'package content'}
