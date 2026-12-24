# Tarnopol 1944 art stage: strings, operation detail screen, big-map labels and direction. Dot-sourced by Build.ps1.

# ---- strings: by id name or by stock hash (several stock ids carry the same Brusilov text) ----
$zhIntro='1944 年春，東線的局勢已徹底逆轉。在經歷了多次代價慘重的撤退之後，德軍在烏克蘭的防線全面崩潰，而蘇軍則準備乘勝向波蘭腹地推進。德軍此時還必須在法國防備西線盟軍的登陸，無力向東線抽調更多援軍。於是，兵力捉襟見肘的北烏克蘭集團軍群被迫動用僅剩的裝甲預備隊，試圖撕開蘇軍在東加利西亞的包圍圈，以解救被困捷爾諾波爾的守軍。'
$enIntro='In the spring of 1944, the tide on the Eastern Front had turned completely. After a series of costly retreats, German lines in Ukraine collapsed entirely, leaving the Soviets poised to push deep into Poland. With the Germans also forced to brace for Western Allied landings in France, they had no reinforcements left to spare for the East. Thus, the overstretched Army Group North Ukraine was forced to commit its last remaining armored reserves, attempting to break through the Soviet encirclement in East Galicia and relieve the trapped garrison at Tarnopol.'
$zhShort='1944 年春，德軍北烏克蘭集團軍群投入最後的裝甲預備隊，試圖突破蘇軍在東加利西亞的包圍圈，解救被困捷爾諾波爾的守軍。'
$enShort='Spring 1944: Army Group North Ukraine commits its last armored reserves to break the Soviet encirclement in East Galicia and relieve the trapped garrison at Tarnopol.'
$tx=[ordered]@{}
$tx[[uint32]3044240471]=@('捷爾諾波爾解圍戰','RELIEF OF TARNOPOL')              # ID_M_XP2_OPERATION_7_NAME
foreach($h in 1189968084,1952631764,2858844261){$tx[[uint32]$h]=@('捷爾諾波爾解圍戰','RELIEF OF TARNOPOL')}   # other stock "BRUSILOV OFFENSIVE" ids
$tx[[uint32]3396373109]=@('捷爾諾波爾解圍戰','THE RELIEF OF TARNOPOL')        # THE BRUSILOV OFFENSIVE
$tx[[uint32]3226135180]=@('1944 年春，德軍裝甲預備隊向捷爾諾波爾發起解圍突擊。','Spring 1944: German armored reserves strike toward Tarnopol to relieve the trapped garrison.')   # ID_M_OPERATION_7_SHORTDESC
$tx[[uint32]1060846725]=@($zhIntro,$enIntro)
$tx[[uint32]443217958]=@(' ',' ')                                         # ID_M_XP2_OPERATION_7_MAP2_NAME
$tx[[uint32]2092958607]=@('1944 年加利西亞','GALICIA 1944')                     # ID_M_OPERATION_BATTLE_VALLEY
$tx[[uint32]736000795]=@('加利西亞','Galicia')
$tx[[uint32]427777821]=@('捷爾諾波爾','Tarnopol')                              # ID_M_LOCATION_CARPATHIANS (big map label)
$tx[[uint32]1316711879]=@('布羅迪','Brody')                                    # ID_M_LOCATION_LEMBERA
$tx[[uint32]3593694485]=@('布恰奇','Buczacz')                                 # ID_M_LOCATION_PRZEMYSL                                  # ID_M_LOCATION_GALICIANPLAIN
$tx['ID_M_MP_LEVEL_VALLEY_DESC']=@('1944 年 4 月，東加利西亞。殘雪未消的丘陵與村莊之間，德軍裝甲預備隊向捷爾諾波爾方向強行突擊，蘇軍第 60 集團軍據守防線。','April 1944, East Galicia. Among snow-patched hills and villages, German armored reserves drive toward Tarnopol against the Soviet 60th Army.')
# loading-movie subtitles (ID_LOADING_MOVIE_VALLEY_ATTACKER/DEFENDER_01_S00..S02); the subtitle timing chunks are rewritten below
$tx[[uint32]4217497108]=@('聽說捷爾諾波爾裡的人撐不了幾天了。我老鄉就在那裡……真不知道他們還能不能撐到我們趕到。','They say the men in Tarnopol can only hold out a few more days. A friend from home is in there... I don''t know if they''ll last until we get there.')
$tx[[uint32]4217497109]=@('剛才長官悄悄跟我們說，上面把個大傢伙裝上火車，馬上就運到前線了。鬼知道那玩意兒是什麼，只希望真有點用……','The officer just told us on the quiet that they''ve loaded some huge thing onto a train for the front. God knows what it is. I just hope it''s any good...')
$tx[[uint32]4217497110]=@('我討厭加利西亞這種光禿禿的破地方，連樹都沒有。算了，前面坦克動了……祝你好運，夥計。','I hate this bare dump of a Galicia, not a single damn tree. Never mind, the tanks up front are moving... Good luck, comrade.')
$tx[[uint32]2009174338]=@('從史達林格勒一路打到加利西亞，等的就是今天！現在終於輪到法西斯被困死在捷爾諾波爾城裡了。德國人還妄想著突圍接應！來吧，正好把舊帳一次算清！','We fought all the way from Stalingrad to Galicia for this day! Now the fascists are the ones trapped in Tarnopol, and the Germans still dream of breaking through. Let them come, we''ll settle every old score today!')
$tx[[uint32]2009174339]=@('剛才我把入黨申請書交給了政委。如果我今天倒在這片雪地裡，請同志們把我當作一名共產黨員！法西斯滅亡在即，勝利就在前面，我絕不會在最後這一步低頭。','I just handed my Party application to the commissar. If I fall in this snow today, comrades, count me as a Communist! The fascists'' end is near, victory is ahead, and I will not bow my head at the last step.')
$tx[[uint32]2009174340]=@('敵人的裝甲集群壓上來了。這是我們流著血解放的土地，絕不能再讓出去一寸。同志們，為了祖國——絕不後退一步！','The enemy armor is coming at us! This land was freed with our blood, we won''t give up another inch. Comrades, for the Motherland! Not one step back!')
$subPlan=@()
# loading-movie subtitles, one per spoken sentence; times = sentence onsets measured on the final audio (1.4 s lead-in, natural speed; silencedetect -40 dB). No scaling to the movie: audio that outlasts the movie is simply cut.
$tx['ID_TARNOPOL_ATK_00']=@('聽說捷爾諾波爾裡的人撐不了幾天了。','They say the men in Tarnopol can only hold out a few more days.')
$tx['ID_TARNOPOL_ATK_01']=@('我老鄉就在那裡……','A friend from home is in there...')
$tx['ID_TARNOPOL_ATK_02']=@('真不知道他們還能不能撐到我們趕到。','I don''t know if they''ll last until we get there.')
$tx['ID_TARNOPOL_ATK_03']=@('剛才長官悄悄跟我們說，上面把個大傢伙裝上火車，馬上就運到前線了。','The officer just told us on the quiet that they''ve loaded some huge thing onto a train for the front.')
$tx['ID_TARNOPOL_ATK_04']=@('鬼知道那玩意兒是什麼，','God knows what it is.')
$tx['ID_TARNOPOL_ATK_05']=@('只希望真有點用……','I just hope it''s any good...')
$tx['ID_TARNOPOL_ATK_06']=@('我討厭加利西亞這種光禿禿的破地方，連樹都沒有。','I hate this bare dump of a Galicia, not a single damn tree.')
$tx['ID_TARNOPOL_ATK_07']=@('算了，前面坦克動了……','Never mind, the tanks up front are moving...')
$tx['ID_TARNOPOL_ATK_08']=@('祝你好運，夥計。','Good luck, comrade.')
$subPlan+=,@('Attacker_01',@('ID_TARNOPOL_ATK_00','ID_TARNOPOL_ATK_01','ID_TARNOPOL_ATK_02','ID_TARNOPOL_ATK_03','ID_TARNOPOL_ATK_04','ID_TARNOPOL_ATK_05','ID_TARNOPOL_ATK_06','ID_TARNOPOL_ATK_07','ID_TARNOPOL_ATK_08'),@(1.40,5.68,5.68,7.88,7.88,11.41,11.41,18.10,18.10,21.01,21.01,24.19,24.19,30.56,30.56,35.21,35.21,38.30))
$tx['ID_TARNOPOL_DEF_00']=@('從史達林格勒一路打到加利西亞，等的就是今天！','We fought all the way from Stalingrad to Galicia for this day!')
$tx['ID_TARNOPOL_DEF_01']=@('現在終於輪到法西斯被困死在捷爾諾波爾城裡了。','Now the fascists are the ones trapped in Tarnopol.')
$tx['ID_TARNOPOL_DEF_02']=@('德國人還妄想著突圍接應！','And the Germans still dream of breaking through!')
$tx['ID_TARNOPOL_DEF_03']=@('來吧，正好把舊帳一次算清！','Let them come, we''ll settle every old score today!')
$tx['ID_TARNOPOL_DEF_04']=@('剛才我把入黨申請書交給了政委。','I just handed my Party application to the commissar.')
$tx['ID_TARNOPOL_DEF_05']=@('如果我今天倒在這片雪地裡，請同志們把我當作一名共產黨員！','If I fall in this snow today, comrades, count me as a Communist!')
$tx['ID_TARNOPOL_DEF_06']=@('法西斯滅亡在即，勝利就在前面，','The fascists'' end is near, victory is ahead,')
$tx['ID_TARNOPOL_DEF_07']=@('我絕不會在最後這一步低頭。','and I will not bow my head at the last step.')
$tx['ID_TARNOPOL_DEF_08']=@('敵人的裝甲集群壓上來了。','The enemy armor is coming at us!')
$tx['ID_TARNOPOL_DEF_09']=@('這是我們流著血解放的土地，絕不能再讓出去一寸。','This land was freed with our blood, we won''t give up another inch.')
$tx['ID_TARNOPOL_DEF_10']=@('同志們，為了祖國——絕不後退一步！','Comrades, for the Motherland! Not one step back!')
$subPlan+=,@('Defender_01',@('ID_TARNOPOL_DEF_00','ID_TARNOPOL_DEF_01','ID_TARNOPOL_DEF_02','ID_TARNOPOL_DEF_03','ID_TARNOPOL_DEF_04','ID_TARNOPOL_DEF_05','ID_TARNOPOL_DEF_06','ID_TARNOPOL_DEF_07','ID_TARNOPOL_DEF_08','ID_TARNOPOL_DEF_09','ID_TARNOPOL_DEF_10'),@(1.40,5.83,5.83,10.00,10.00,13.26,13.26,17.10,17.10,21.06,21.06,26.12,26.12,29.24,29.24,32.51,32.51,35.75,35.75,40.01,40.01,43.58))
# names of the copied factions (stages\clone.ps1); placeholders until the user names them
$tx['ID_H_FACTION_TARNOPOL_GER']=@('德意志國防軍','Wehrmacht');$tx['ID_H_FACTION_SHORT_TARNOPOL_GER']=@('德軍','GER')
$tx['ID_H_FACTION_TARNOPOL_SOV']=@('蘇聯紅軍','Red Army');$tx['ID_H_FACTION_SHORT_TARNOPOL_SOV']=@('蘇軍','SOV')
# the HUD asks for <FactionNameSID>_UPPER (stock: ID_H_FACTION_RUS_UPPER = RUSSIAN EMPIRE)
$tx['ID_H_FACTION_TARNOPOL_GER_UPPER']=@('德意志國防軍','WEHRMACHT');$tx['ID_H_FACTION_TARNOPOL_SOV_UPPER']=@('蘇聯紅軍','RED ARMY')
$tx['ID_H_FACTION_SHORT_TARNOPOL_GER_UPPER']=@('德軍','GER');$tx['ID_H_FACTION_SHORT_TARNOPOL_SOV_UPPER']=@('蘇軍','SOV')
$tx['ID_H_FACTION_TGR_UPPER']=@('德意志國防軍','WEHRMACHT');$tx['ID_H_FACTION_TSV_UPPER']=@('蘇聯紅軍','RED ARMY')   # (0.8046) stock-length SIDs for the operation map
function Set-StringsT($tx){
 if(-not ('LocLog' -as [type])){Add-Type -ReferencedAssemblies "$pwd\FrostySdk.dll" -TypeDefinition 'using System;public class LocLog:FrostySdk.Interfaces.ILogger {public void Log(string s,params object[] p){} public void LogWarning(string s,params object[] p){Console.WriteLine("LOCWARN "+s);} public void LogError(string s,params object[] p){Console.WriteLine("LOCERR "+s);} }'}
 $lg0=[Frosty.Core.App]::Logger;[Frosty.Core.App]::Logger=[LocLog]::new()
 try{[Frosty.Core.Config]::AddGame('bf1',$StdGameDir)}catch{}
 $T=[Frosty.Core.App]::PluginManager.GetLocalizedStringDatabase().GetType();if($T.Name -ne 'FsLocalizationStringDatabase'){throw 'string database'}
 $fld=$T.GetField('loadedDatabase',[Reflection.BindingFlags]'NonPublic,Instance')
 $cfgAdd=[Frosty.Core.Config].GetMethods()|?{$_.Name -eq 'Add'}|select -First 1;$st=$cfgAdd.GetParameters()[2].ParameterType
 $setH=$T.GetMethod('SetString',[type[]]@([uint32],[string]));$getH=$T.GetMethod('GetString',[type[]]@([uint32]))
 $nl=0;$zh=0;$miss=@{}
 foreach($p in $am.GetEbx('Localization/Localization').RootObject.LocalizedTexts){$en=$am.GetEbxEntry($p.External.FileGuid);$L="$($am.GetEbx($en.Name).RootObject.Language)" -replace '^LanguageFormat_',''
  foreach($sc in 0,1){[void]$cfgAdd.Invoke($null,@('Language',$L,[Enum]::ToObject($st,$sc),'bf1'))}
  $db=[Activator]::CreateInstance($T);$db.Initialize();if("$($fld.GetValue($db).RootObject.Name)" -ne $en.Name){throw "loc load $L"}
  $c=[int]($L -eq 'TraditionalChinese');$zh+=$c
  foreach($k in $tx.Keys){$v=$tx[$k][1-$c]
   if($k -is [uint32]){$old=$getH.Invoke($db,@($k));if(!$old -or $old -match '^Invalid StringId'){$miss["$k"]="$($miss["$k"]) $L=[$old]";continue};[void]$setH.Invoke($db,@($k,$v));if($getH.Invoke($db,@($k)) -ne $v){throw "loc $L $k"}}
   else{[void]$db.AddString($k,$v);if($db.GetString($k) -ne $v){throw "loc $L $k"}}}
  $nl++}
 foreach($sc in 0,1){[void]$cfgAdd.Invoke($null,@('Language','English',[Enum]::ToObject($st,$sc),'bf1'))}
 [Frosty.Core.App]::Logger=$lg0
 "strings: $nl languages, $($tx.Count) strings$(if($miss.Count){'; not present: '+(($miss.Keys|%{"$_ :$($miss[$_])"}) -join ' | ')})";if($zh -ne 1 -or $nl -lt 10){throw 'loc languages'}
}
. "$PSScriptRoot\officer-tx.ps1"   # (0.8044) officer VO subtitle strings
if($Maus){$tx['ID_MAUS_VNAME']=@('鼠式','Maus');$tx['ID_MAUS_VNAME_UP']=@('鼠式','MAUS');$tx['ID_MAUS_VDESC']=@('德國超重型戰車鼠式，裝有 128mm KwK 44 主砲。','German super-heavy tank Maus, armed with the 128mm KwK 44.');$tx['ID_MAUS_GUN128']=@('128mm KwK 44','128mm KwK 44');$tx['ID_MAUS_GUN128_DESC']=@('鼠式的 128mm 主砲。','The 128mm main gun of the Maus.');$tx['ID_MAUS_GUN75']=@('75mm KwK 44 副砲','75mm KwK 44');$tx['ID_MAUS_GUN75_DESC']=@('同軸 75mm 副砲，發射高爆彈。','Coaxial 75mm gun firing high-explosive shells.')}   # (0.8114)
Set-StringsT $tx

# ---- UI element helpers (offsets/transforms are structs: read, change, write back) ----
function UiEl($asset,$inst){$h=@($asset.Objects|?{$p=$_.GetType().GetProperty('InstanceName');$p -and "$($p.GetValue($_))" -eq $inst});if($h.Count -ne 1){throw "ui element $inst : $($h.Count)"};$h[0]}
function SetOff($el,$x,$y){$p=$el.GetType().GetProperty('Offset');$o=$p.GetValue($el);$o.X=[single]$x;$o.Y=[single]$y;$p.SetValue($el,$o)}
function GetOff($el){$o=$el.GetType().GetProperty('Offset').GetValue($el);@([double]$o.X,[double]$o.Y)}
function SetRotZ($el,$z){$p=$el.GetType().GetProperty('UIElementTransform');$t=$p.GetValue($el);$q=$t.GetType().GetProperty('Rotation');$r=$q.GetValue($t);$r.z=[single]$z;$q.SetValue($t,$r);$p.SetValue($el,$t)}
function GetRotZ($el){$t=$el.GetType().GetProperty('UIElementTransform').GetValue($el);[double]$t.GetType().GetProperty('Rotation').GetValue($t).z}
$away=-20000

# ---- operation detail screen: only one map now -> second map tile off screen ----
$dn='UI/Frontend/Widgets/OperationDetailProgressOperation7';$dw=$am.GetEbx($dn)
$m2=UiEl $dw 'Map2New';SetOff $m2 $away 0;$m2.Alpha=[single]0;$is=$m2.InclusionSettings;$is.IsSingleplayerLayer=$false;$is.IsMultiplayerLayer=$false;$is.IsSDLayer=$false;$is.IsHDLayer=$false;$m2.InclusionSettings=$is
$at=UiEl $dw 'AttacksText';SetOff $at -260 0     # attacker line was centred on the Galicia label
$fa2=UiEl $dw 'FrontendAnchor2';$fo=GetOff $fa2;SetOff $fa2 $away $fo[1]     # end of the Brusilov Keep locator line
# battalion arrows sit at Anchor1-4 (offsets from the Galicia point): mirror to the west and flip the arrows left-right
foreach($k in 1..4){$an=UiEl $dw "Anchor$k";$o=GetOff $an;SetOff $an (-$o[0]-250) $o[1]}
function SetRotY($el,$y){$p=$el.GetType().GetProperty('UIElementTransform');$t=$p.GetValue($el);$q=$t.GetType().GetProperty('Rotation');$r=$q.GetValue($t);$r.y=[single]$y;$q.SetValue($t,$r);$p.SetValue($el,$t)}
foreach($k in 1..5){SetRotY (UiEl $dw "Attack$k") 180}
$dw.Update();$am.ModifyEbx($dn,$dw);"detail screen: Map2New + its locator off screen, battalion arrows mirrored to the west"

# ---- big map labels: only 'Galicia' (the Galician Plains label) stays ----
$ln='UI/Ingame/Eor/Widget/OperationFrontPresentation/Operation7LocationsWidget';$lw=$am.GetEbx($ln)
foreach($nm in 'Carpathian Mountains','Lembera','Przemysl'){SetOff (UiEl $lw $nm) $away 0}
$lw.Update();$am.ModifyEbx($ln,$lw);"big map: 3 location labels moved off screen, Galicia kept"

# ---- big map direction: attackers (Germans) come from the west ----
# faction icons change places; the three attack arrows turn round and move to the west side of the front
$fn='UI/Ingame/Eor/Widget/FrontPresentations/FrontPresentationOperation7';$fw=$am.GetEbx($fn)
$f1=UiEl $fw 'Faction1';$f2=UiEl $fw 'Faction2';$o1=GetOff $f1;$o2=GetOff $f2
SetOff $f1 $o2[0] $o2[1];SetOff $f2 $o1[0] $o1[1]
$mid=($o1[0]+$o2[0])/2
foreach($an in 'Arrow1','Arrow2','Arrow3'){$a=UiEl $fw $an;$o=GetOff $a;SetOff $a (2*$mid-$o[0]) $o[1];SetRotZ $a ((GetRotZ $a)+180)}
$fw.Update();$am.ModifyEbx($fn,$fw)
"big map: faction icons swapped ($([int]$o1[0]) <-> $([int]$o2[0])), arrows mirrored around x=$([int]$mid) and turned 180"


# EA SPS stream, codec 2 = PCM16 big endian (stock files are EALayer3, which has no encoder here). Test whether the game plays it.
if(-not ('SpsW' -as [type])){Add-Type -TypeDefinition @'
using System;using System.IO;
public static class SpsW{
 public static byte[] Pcm16BE(byte[] le,int rate,out int samples){
  samples=le.Length/2;var ms=new MemoryStream();var w=new BinaryWriter(ms);
  Action<uint> be=v=>{w.Write((byte)(v>>24));w.Write((byte)(v>>16));w.Write((byte)(v>>8));w.Write((byte)v);};
  be(0x4800000Cu);be((1u<<28)|(2u<<24)|(0u<<18)|(uint)rate);be((1u<<30)|(uint)samples);
  int per=2048;
  for(int s=0;s<samples;s+=per){int n=Math.Min(per,samples-s);be(0x44000000u|(uint)(8+n*2));be((uint)n);
   for(int i=0;i<n;i++){int o=(s+i)*2;w.Write(le[o+1]);w.Write(le[o]);}}
  be(0x45000005u);w.Write((byte)0);w.Flush();return ms.ToArray();}
}
'@}
$aud="$StdRoot\Tarnopol\audio"
function Replace-Wave($wn,$pcm){$wa=$am.GetEbx($wn);if(!$wa){throw "wave $wn"};$ro=$wa.RootObject
 $n=0;$data=[SpsW]::Pcm16BE([IO.File]::ReadAllBytes("$aud\$pcm"),48000,[ref]$n);$len=[single]($n/48000.0)
 $ch=$ro.GetType().GetProperty('Chunks').GetValue($ro);$gi=$ch.GetType().GetMethod('get_Item');$si=$ch.GetType().GetMethod('set_Item')
 for($i=0;$i -lt $ch.Count;$i++){$c=$gi.Invoke($ch,@($i));$ce=$am.GetChunkEntry($c.ChunkId);if(!$ce){throw "chunk $wn $i"};$null=$am.ModifyChunk($c.ChunkId,$data);$c.ChunkSize=[uint32]$data.Length;$si.Invoke($ch,@($i,$c))}
 $sg=$ro.GetType().GetProperty('Segments').GetValue($ro);$gs=$sg.GetType().GetMethod('get_Item');$ss=$sg.GetType().GetMethod('set_Item')
 for($i=0;$i -lt $sg.Count;$i++){$g=$gs.Invoke($sg,@($i));$g.SegmentLength=$len;$g.SamplesOffset=0;$ss.Invoke($sg,@($i,$g))}
 $am.ModifyEbx($wn,$wa);"voice: $($wn.Split('/')[-1]) <- $pcm ($([math]::Round($len,1)) s, $($ch.Count) variations)"}
$vo='Sound/VO/MP/UK/Mother/Operations/vo_mp_mother_op_brusilov_'
Replace-Wave ($vo+'presentation_01') 'intro.pcm'                 # big-map opening
Replace-Wave ($vo+'transistion_02') 'german_victory.pcm'         # attackers take Galicia
Replace-Wave ($vo+'ending_accurate') 'german_victory.pcm'        # operation won by the attackers (stock: after Brusilov Keep)
Replace-Wave ($vo+'ending_speculative') 'soviet_victory.pcm'

$lvo='Sound/VO/MP/UK/Operations/Brusilov/MP_Valley/vo_mp_valley_loading_'
Replace-Wave ($lvo+'attacker_rus') 'loading_german.pcm'
Replace-Wave ($lvo+'defender_aus') 'loading_soviet.pcm'

# ---- loading-movie subtitle timing (30 frames/s): three lines per side ----
function Sub-Chunk($movie,$ids,$secs){$mv=$am.GetEbx($movie);$ro=$mv.RootObject
 $ms=[IO.MemoryStream]::new();$w=[IO.BinaryWriter]::new($ms)
 function Rec($a,$b,$id){$s=[Text.Encoding]::Unicode.GetBytes($id);$w.Write([byte[]][char[]]'ST00');$w.Write([uint32](40+$s.Length));$w.Write([uint32]$a);$w.Write([uint32]$b);foreach($v in 320,600,640,120){$w.Write([uint32]$v)};$w.Write([byte[]](0xff,0xff,0x00,0xff,0x43,0x43,0,0));$w.Write($s)}
 $f=@($secs|%{[uint32][math]::Round($_*30)})
 Rec 0 $f[0] ''
 for($i=0;$i -lt $ids.Count;$i++){Rec $f[2*$i] $f[2*$i+1] $ids[$i]}
 $endF=$f[-1];Rec $endF $endF ($ids[0] -replace '_01_S00$','_SKIPPED_LINE_01');Rec $endF ([uint32]::MaxValue) ''
 $w.Flush();$b=$ms.ToArray();$ok=$am.ModifyChunk($ro.SubtitleChunkGuid,$b);if(!$ok){throw "subtitle chunk $movie"}
 # the stock entry has null bundle lists (AddToBundle refuses it), so fill them by hand; logical size = data size like the voice chunks
 $sc=$am.GetChunkEntry($ro.SubtitleChunkGuid);$me=$am.GetEbxEntry($movie)
 if($null -eq $sc.Bundles){$sc.Bundles=[Collections.Generic.List[int]]::new()};if($null -eq $sc.AddedBundles){$sc.AddedBundles=[Collections.Generic.List[int]]::new()}
 foreach($bid in $me.Bundles){if(-not $sc.AddedBundles.Contains($bid)){$sc.AddedBundles.Add($bid)}}
 $sc.LogicalOffset=0;$sc.LogicalSize=[uint32]$b.Length;if($sc.ModifiedEntry){try{$sc.ModifiedEntry.LogicalSize=[uint32]$b.Length}catch{}}
 if($sc.AddedBundles.Count -eq 0){throw "subtitle chunk not in any bundle"};$ro.SubtitleChunkSize=[uint32]$b.Length;$am.ModifyEbx($movie,$mv)
 "subtitles: $($movie.Split('/')[-1]) $($ids.Count) lines, ends at $([math]::Round($endF/30,1)) s"}
$mvd='Xpack2/Levels/MP/MP_Valley/Videos/Loading_Movie_Valley_'
# subtitles hang on the VOICE (SoundWaveAsset.Subtitles, like the campaign VO), not on the movie clock; the movie timelines are emptied
function Empty-Sub($movie){$mv=$am.GetEbx($movie);$ro=$mv.RootObject;$ms=[IO.MemoryStream]::new();$w=[IO.BinaryWriter]::new($ms)
 foreach($r in @(@(0,0),@(0,[uint32]::MaxValue))){$w.Write([byte[]][char[]]'ST00');$w.Write([uint32]40);$w.Write([uint32]$r[0]);$w.Write([uint32]$r[1]);foreach($v in 320,600,640,120){$w.Write([uint32]$v)};$w.Write([byte[]](0xff,0xff,0x00,0xff,0x43,0x43,0,0))}
 $w.Flush();$b=$ms.ToArray();if(-not $am.ModifyChunk($ro.SubtitleChunkGuid,$b)){throw "subtitle chunk $movie"}
 $sc=$am.GetChunkEntry($ro.SubtitleChunkGuid);if($null -eq $sc.Bundles){$sc.Bundles=[Collections.Generic.List[int]]::new()};if($null -eq $sc.AddedBundles){$sc.AddedBundles=[Collections.Generic.List[int]]::new()}
 foreach($bid in $am.GetEbxEntry($movie).Bundles){if(-not $sc.AddedBundles.Contains($bid)){$sc.AddedBundles.Add($bid)}};$sc.LogicalOffset=0;$sc.LogicalSize=[uint32]$b.Length
 $ro.SubtitleChunkSize=[uint32]$b.Length;$am.ModifyEbx($movie,$mv);"subtitles: $($movie.Split('/')[-1]) movie timeline emptied"}
if(-not ('WaveSubs' -as [type])){Add-Type -ReferencedAssemblies ([System.Collections.IList].Assembly.Location) -TypeDefinition @'
using System;using System.Collections;using System.Reflection;
public static class WaveSubs{
 static object Conv(object v,Type t){return t.IsEnum?Enum.ToObject(t,v):Convert.ChangeType(v,t);}
 static void SetP(object o,string n,object v){var p=o.GetType().GetProperty(n);if(p!=null){p.SetValue(o,Conv(v,p.PropertyType));return;}var f=o.GetType().GetField(n);f.SetValue(o,Conv(v,f.FieldType));}
 public static int Set(object root,string[] ids,double[] times){
  var T=root.GetType();var L=(IList)T.GetProperty("SubtitleStringIds").GetValue(root);var S=(IList)T.GetProperty("Subtitles").GetValue(root);var V=(IList)T.GetProperty("RuntimeVariations").GetValue(root);
  var et=L.GetType().GetGenericArguments()[0];L.Clear();
  foreach(var id in ids){object c=et==typeof(string)?(object)id:Activator.CreateInstance(et,new object[]{id});L.Add(c);}
  var st=S.GetType().GetGenericArguments()[0];S.Clear();
  for(int i=0;i<ids.Length;i++){object x=Activator.CreateInstance(st);SetP(x,"Time",times[i]);SetP(x,"StringIndex",i);S.Add(x);}
  for(int i=0;i<V.Count;i++){object v=V[i];SetP(v,"FirstSubtitleIndex",0);SetP(v,"SubtitleCount",ids.Length);V[i]=v;}
  return S.Count==L.Count?S.Count:-1;}
}
'@}
function Wave-Subs($wn,$ids,$secs){$wa=$am.GetEbx($wn);$ro=$wa.RootObject
 $n=[WaveSubs]::Set($ro,[string[]]$ids,[double[]]@(for($i=0;$i -lt $ids.Count;$i++){$secs[2*$i]}));if($n -ne $ids.Count){throw "wave subs $wn"}
 $am.ModifyEbx($wn,$wa);"subtitles: $($wn.Split('/')[-1]) $($ids.Count) lines on the voice, first $($secs[0]) s, last $($secs[2*$ids.Count-2]) s"}
$wmap=@{'Attacker_01'=$lvo+'attacker_rus';'Defender_01'=$lvo+'defender_aus'}
# subtitles on the voice (0.8054 tried the movie subtitle chunk again: out of sync in game, reverted)
foreach($sp in $subPlan){Empty-Sub ($mvd+$sp[0]);Wave-Subs $wmap[$sp[0]] $sp[1] $sp[2]}
. "$PSScriptRoot\officer-vo.ps1"   # (0.8044) 20 officer lines (briefings + round-end) with subtitles
. "$PSScriptRoot\movie.ps1"   # (0.8045) new loading movies (EA VP6)

# ---- operation poster (美术资源\行动海报-v10-雪花渐隐, converted by poster-mkraw.py: RGBA8 raw / BC1 for the mask, same sizes as stock) ----
# the stock chunks sit in no bundle (like the subtitle chunks), so each modified chunk is put in the frontend bundle by hand
foreach($n in 'mood','filler','mask','poster'){$nm="Xpack2/UI/Textures/Thumbnails/FrontendPoster/Operation7$n"
 $x=$am.GetEbx($nm);$r=$am.GetResEntry($x.RootObject.Resource)
 $q=$am.GetType().GetMethod('GetResAs').MakeGenericMethod([FrostySdk.Resources.Texture]).Invoke($am,@($r,$null))
 $d=[IO.File]::ReadAllBytes("$StdRoot\Tarnopol\poster-v10\Operation7$n.raw");if($d.Length -ne $q.ChunkSize){throw "poster $n size $($d.Length) <> $($q.ChunkSize)"}
 if(-not $am.ModifyChunk($q.ChunkId,$d)){throw "poster chunk $n"}
 $ce=$am.GetChunkEntry($q.ChunkId);if($null -eq $ce.Bundles){$ce.Bundles=[Collections.Generic.List[int]]::new()};if($null -eq $ce.AddedBundles){$ce.AddedBundles=[Collections.Generic.List[int]]::new()}
 foreach($bid in $am.GetEbxEntry($nm).Bundles){if(-not $ce.AddedBundles.Contains($bid)){$ce.AddedBundles.Add($bid)}}
 $ce.FirstMip=$q.FirstMip;$ce.H32=[BitConverter]::ToInt32([BitConverter]::GetBytes([uint32](Get-Hash32 $nm)),0);$ce.LogicalOffset=0;$ce.LogicalSize=[uint32]$d.Length
 "poster: Operation7$n $($q.PixelFormat) $($d.Length) bytes"}
