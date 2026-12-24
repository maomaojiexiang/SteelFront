
# Only Galicia: MP_Music_SoundPatch_Set_08a is Galicia's own (prefab 08a is used by mp_valley alone), but the music asset Set_08 and its
# EOR wave are shared with Lupkow (08b) - so the wave and the music asset are copied, and only patch 08a is pointed at the copy.
$mSrc='Xpack2/Sound/Music/MP/Set_08/MP_Music_Asset_Set_08';$wSrc='Xpack2/Sound/Music/MP/Set_08/MP_Music_Set_08_EOR_Wave';$pSrc='Xpack2/Sound/Music/MP/Set_08/MP_Music_SoundPatch_Set_08a'
$wNew='Xpack2/Sound/Music/MP/Set_08/Tarnopol_Music_EOR_Wave';$mNew='Xpack2/Sound/Music/MP/Set_08/Tarnopol_Music_Asset_Set_08'
$we=$am.GetEbxEntry($wSrc);$wx=Copy-Ebx $wSrc $wNew;$wr=$wx.RootObject
$n=0;$data=[SpsW]::Pcm16BE([IO.File]::ReadAllBytes("$aud\eor_theme.pcm"),48000,[ref]$n);$len=[single]($n/48000.0)
$cid=$am.AddChunk($data,$null,$null,[int[]]@($we.Bundles));$ce=$am.GetChunkEntry($cid);$ce.H32=[BitConverter]::ToInt32([BitConverter]::GetBytes([uint32](Get-Hash32 $wNew)),0);if($ce.ModifiedEntry){$ce.ModifiedEntry.H32=$ce.H32}
for($i=0;$i -lt $wr.Chunks.Count;$i++){$c=$wr.Chunks[$i];$c.ChunkId=$cid;$c.ChunkSize=[uint32]$data.Length;$wr.Chunks[$i]=$c}
for($i=0;$i -lt $wr.Segments.Count;$i++){$g=$wr.Segments[$i];$g.SegmentLength=$len;$g.SamplesOffset=0;$wr.Segments[$i]=$g}
foreach($pn in 'NameHash'){$p=$wr.GetType().GetProperty($pn);if($p){$p.SetValue($wr,[uint32](Get-Hash32 $wNew))}}
Add-NewAsset $wx @($we.Bundles);Write-Host "music: $wNew ($([math]::Round($len,1)) s, $($wr.Chunks.Count) chunk(s), $(@($we.Bundles).Count) bundles)"
$me=$am.GetEbxEntry($mSrc);$mx=Copy-Ebx $mSrc $mNew;$p=$mx.RootObject.GetType().GetProperty('NameHash');if($p){$p.SetValue($mx.RootObject,[uint32](Get-Hash32 $mNew))}
$k=0;foreach($o in $mx.Objects){if($o.GetType().Name -eq 'MusicSegmentData' -and "$($o.Name)" -eq 'EOR'){$o.Wave=New-Ref $wx;$k++}};if($k -ne 1){throw "music: EOR segments $k"}
Add-NewAsset $mx @($me.Bundles);Write-Host "music: $mNew (EOR -> our wave)"
$px=$am.GetEbx($pSrc);$k=0
foreach($o in $px.Objects){foreach($pp in $o.GetType().GetProperties()){if($pp.PropertyType -ne [FrostySdk.Ebx.PointerRef] -or -not $pp.CanWrite -or $pp.GetIndexParameters().Count){continue};$v=$pp.GetValue($o);if("$($v.Type)" -eq 'External' -and $v.External.FileGuid -eq $me.Guid){$pp.SetValue($o,(New-Ref $mx));$k++}}}
if($k -lt 1){throw "music: patch 08a refs to Set_08 = $k"};$am.ModifyEbx($pSrc,$px);Write-Host "music: $pSrc -> $mNew ($k refs)"
