# big map 1944 situation with the STOCK elements and animations (0.8038+; the 0.8037 overlay bitmap did not show):
#  front line = Operation7FrontWidget FrontendLocators anchors moved onto the 1944 line (after-battle deltas mirrored east),
#  3 location labels = Tarnopol / Brody / Buczacz + the region label Galicia, 3 front arrows on the relief axis pointing east,
#  fires at the pocket, our two faction icons on two spare fire bitmaps (the stock faction widget is global -> hidden).
# (0.8041) whole map shifted (+120,-100) on screen so the Galicia battle point (25.48E 49.60N, just east of the front) meets the detail screen's Galicia locator
# Calibration (1920x1200 screen space), refined on the 0.8038 screenshots: front widget 1.05 scale, +(-301,+497);
#  Frontend layer (labels) x 0.959/-131 y 0.945/+541. Positions: Tarnopol\icons-v2\draw_map2.py geography.
function LayEl($asset,$layer,$inst){$wd=$asset.RootObject.Object.Internal;$ly=@($wd.Layers|%{$_.Internal}|?{"$($_.LayerName)" -eq $layer});if($ly.Count -ne 1){throw "layer $layer : $($ly.Count)"}
 $h=@($ly[0].Elements|%{$_.Internal}|?{"$($_.InstanceName)" -eq $inst});if($h.Count -ne 1){throw "element $layer/$inst : $($h.Count)"};$h[0]}
# 1) front line
$frontAnch=@(@(1024.1,-711.4),@(1036.0,-631.3),@(1049.0,-551.4),@(1068.7,-473.0),@(1106.2,-401.4),@(1124.8,-323.2),@(1140.0,-244.2),@(1181.2,-174.7),@(1196.8,-96.0),@(1160.4,-24.7),@(1200.1,41.6),@(1241.9,110.1),@(1267.6,186.8),@(1290.4,264.4),@(1307.1,343.6),@(1321.6,423.2),@(1335.7,502.9))
$fwn='UI/Ingame/Eor/Widget/OperationFrontPresentation/Operation7FrontWidget';$fr=$am.GetEbx($fwn)
for($k=1;$k -le 17;$k++){SetOff (LayEl $fr 'FrontendLocators' "Anchor$k") $frontAnch[$k-1][0] $frontAnch[$k-1][1]}
foreach($k in 9..14){$a=LayEl $fr 'Battle1Locators' "Anchor$k";$o=GetOff $a;SetOff $a (-$o[0]) $o[1]}
$fr.Update();$am.ModifyEbx($fwn,$fr);"map: front line 17 anchors on the 1944 line, after-battle shift mirrored east"
# 2) labels: position follows the string each label element shows (element names do not match their strings)
$lwn='UI/Ingame/Eor/Widget/OperationFrontPresentation/Operation7LocationsWidget';$lw=$am.GetEbx($lwn)
$cityOf=@{'ID_M_LOCATION_GALICIANPLAIN'=@(1078.3,-133.7);'ID_M_LOCATION_CARPATHIANS'=@(1247.7,-86.3);'ID_M_LOCATION_LEMBERA'=@(946.1,-387.7);'ID_M_LOCATION_PRZEMYSL'=@(1042.4,152.0)}
$nl=0;foreach($pc in $lw.RootObject.PropertyConnections){$s=$pc.Source.Internal;if(!$s -or $s.GetType().Name -ne 'StringEntityData'){continue};$p=$cityOf["$($s.DefaultString)"];if(!$p){throw "label string $($s.DefaultString)"}
 $t=$pc.Target.Internal;SetOff $t $p[0] $p[1];$nl++;"map: label $($t.InstanceName) shows $($s.DefaultString) -> $([int]$p[0]),$([int]$p[1])"}
if($nl -ne 4){throw "labels $nl"};$lw.Update();$am.ModifyEbx($lwn,$lw)
# 3) presentation widget: arrows, fires, icons
$fw=$am.GetEbx($fn)
$arrPos=@{Arrow1=@(1039.2,-175.6,225);Arrow2=@(1071.3,-80.4,250);Arrow3=@(1095.4,4.3,180)}   # z: 0.8038 showed Arrow1 ~45 and Arrow2 ~70 degrees short of east at z=180
foreach($an in $arrPos.Keys){$a=UiEl $fw $an;SetOff $a $arrPos[$an][0] $arrPos[$an][1];SetRotZ $a $arrPos[$an][2]}
foreach($nm in 'Faction1','Faction2','Fire4'){SetOff (UiEl $fw $nm) $away 0}
$firePos=@{Fire1=@(1247.7,-86.3);Fire2=@(1054.5,-54.4);Fire3=@(1086.6,130.8)};foreach($nm in $firePos.Keys){SetOff (UiEl $fw $nm) $firePos[$nm][0] $firePos[$nm][1]}
$icoPos=@{Fire5=@(557.0,-10.1,'FactionsColorTarnopolGermanMedium');Fire6=@(1380.0,-354.0,'FactionsColorTarnopolSovietMedium')}
foreach($nm in $icoPos.Keys){$b=UiEl $fw $nm;$b.TextureId=$icoPos[$nm][2];$b.BlendMode=[Enum]::Parse($b.BlendMode.GetType(),'UIBlendMode_AlphaBlend');$b.OverrideBlendMode=$true
 $sz=$b.Size;$sz.x=[single]176;$sz.y=[single]176;$b.Size=$sz;$p=$b.Position;$p.X=[single]0;$p.Y=[single]0;$b.Position=$p;$ex=$b.Expansion;$ex.X=[single]0;$ex.Y=[single]0;$b.Expansion=$ex
 SetOff $b $icoPos[$nm][0] $icoPos[$nm][1];SetRotZ $b 0
 $t=$b.Transform;$v=$t.right;$v.x=[single]1;$v.y=[single]0;$v.z=[single]0;$t.right=$v;$v=$t.up;$v.x=[single]0;$v.y=[single]1;$v.z=[single]0;$t.up=$v;$v=$t.forward;$v.x=[single]0;$v.y=[single]0;$v.z=[single]1;$t.forward=$v;$b.Transform=$t}   # stock fire transforms are rotated (Fire6 -20 deg)
$fw.Update();$am.ModifyEbx($fn,$fw);"map: arrows east on the relief axis, fires at the pocket, our faction icons on Fire5/Fire6, stock faction widgets hidden"
