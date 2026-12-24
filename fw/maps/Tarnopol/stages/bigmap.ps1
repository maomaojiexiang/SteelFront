# big map 1944 situation (0.8037+): the approved preview (Tarnopol\icons-v2\draw_map2.py / overlay.py, stock look) as one transparent
# overlay in FrontPresentationOperation7; the stock front line, location labels, arrows, fires and faction icons move off screen.

# the overlay covers screen (0,140)-(1440,1100).
$bmRaw="$StdRoot\Tarnopol\icons-v2\bigmap_overlay.raw"
$srcT='UI/Shared/TextureMappings/IconsFactionsExtraLargeWin32';$newT='UI/Tarnopol/Tarnopol_BigMap_Overlay'
$fn='UI/Ingame/Eor/Widget/FrontPresentations/FrontPresentationOperation7';$mapN='UI/Ingame/Eor/Widget/OperationFrontPresentation/Operation3Textures'
$bms=@($am.GetEbxEntry($mapN).Bundles)+@($am.GetEbxEntry($fn).Bundles)|select -Unique;if(!$bms.Count){throw 'bigmap bundles'}
# 1) new texture (copy of a stock 2048x1024 BC3 1-mip UI texture, our pixels)
$x=Copy-Ebx $srcT $newT;$e=$am.GetResEntry($am.GetEbx($srcT).RootObject.Resource)
$q=$am.GetType().GetMethod('GetResAs').MakeGenericMethod([FrostySdk.Resources.Texture]).Invoke($am,@($e,$null))
$d=[IO.File]::ReadAllBytes($bmRaw);if($d.Length -ne $q.ChunkSize -or $q.Width -ne 2048 -or $q.Height -ne 1024){throw "bigmap tex $($d.Length) $($q.ChunkSize) $($q.Width)x$($q.Height)"}
$q.AssetNameHash=Get-Hash32 $newT;$q.SetData($d);$q.ChunkId=$am.AddChunk($d,$null,$q,[int[]]$bms)
$z=$am.AddRes($newT.ToLowerInvariant(),[FrostySdk.Managers.ResourceType]$e.ResType,$e.ResMeta,$q.SaveBytes(),[int[]]$bms)
$x.RootObject.Resource=[FrostySdk.Ebx.ResourceRef]::new($z.ResRid);$null=Add-NewAsset $x ([int[]]$bms)
"bigmap: texture $newT ($($q.PixelFormat) $($q.Width)x$($q.Height)) in $($bms.Count) bundles"
# 2) mapping entry in the widget's own mapping (Operation3Textures): id TarnopolBigMap -> whole texture
$mx=$am.GetEbx($mapN);$te=$am.GetEbxEntry($newT);$im=[FrostySdk.IO.EbxImportReference]::new();$im.FileGuid=$te.Guid;$im.ClassGuid=$am.GetEbx($newT).RootObject.GetInstanceGuid().ExportedGuid
if([TexMap]::Find($mx.RootObject,'TarnopolBigMap')){throw 'TarnopolBigMap exists'}
$null=[TexMap]::Add($mx.RootObject,'TarnopolBigMap',[FrostySdk.Ebx.PointerRef]::new($im),0,0,1,1);$am.ModifyEbx($mapN,$mx)
if(-not [TexMap]::Find($am.GetEbx($mapN).RootObject,'TarnopolBigMap')){throw 'bigmap mapping readback'};"bigmap: mapping $mapN + TarnopolBigMap"
# 3) widget: stock map elements off screen, overlay bitmap added (copy of Fire1) on top of the Frontend layer
$fw=$am.GetEbx($fn);$n0=@($fw.Objects).Count
foreach($nm in 'Frontline','Locations','Faction1','Faction2','Arrow1','Arrow2','Arrow3','Fire1','Fire2','Fire3','Fire4','Fire5','Fire6'){SetOff (UiEl $fw $nm) $away 0}
$f1=UiEl $fw 'Fire1';$mc=[object].GetMethod('MemberwiseClone',[Reflection.BindingFlags]'NonPublic,Instance');$ov=$mc.Invoke($f1,$null)
$ov.SetInstanceGuid([FrostySdk.Ebx.AssetClassGuid]::new([guid]::NewGuid(),-1))
$ov.TextureId='TarnopolBigMap';$ov.BlendMode=[Enum]::Parse($ov.BlendMode.GetType(),'UIBlendMode_AlphaBlend');$ov.OverrideBlendMode=$true
$ov.InstanceName='TarnopolOverlay';[long]$h=5381;foreach($ch in 'tarnopoloverlay'.ToCharArray()){$h=(($h*33) -bxor [int]$ch) -band 4294967295L};$ov.InstanceNameHash=[uint32]$h
$sz=$ov.Size;$sz.x=[single]1684.2;$sz.y=[single]1033.4;$ov.Size=$sz;SetOff $ov 159.1 -447.8
$p=$ov.Position;$p.X=[single]0;$p.Y=[single]0;$ov.Position=$p;$ex=$ov.Expansion;$ex.X=[single]0;$ex.Y=[single]0;$ov.Expansion=$ex;$ov.Alpha=[single]1
$fw.AddObject($ov,$false)
$lay=@($fw.RootObject.Object.Internal.Layers|%{$_.Internal}|?{@($_.Elements|?{$_.Internal -eq $f1}).Count});if($lay.Count -ne 1){throw "bigmap layer $($lay.Count)"}
$lay[0].Elements.Add([FrostySdk.Ebx.PointerRef]::new([object]$ov))
$fw.Update();$am.ModifyEbx($fn,$fw);$n1=@($am.GetEbx($fn).Objects).Count;if($n1 -ne $n0+1){throw "bigmap widget objects $n0 -> $n1"}
"bigmap: 13 stock elements off screen, overlay added (objects $n0 -> $n1)"
