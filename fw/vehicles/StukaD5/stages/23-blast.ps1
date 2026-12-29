
# Own copy of the stock heavy artillery explosion (XPack4) on top, cloud particles larger; its meshes, shaders and other textures are in the common weapon bundle
$xbDir='Gameplay/Vehicles/Custom_StukaD5/Blast/'
function XB-Clone($from,$to){$eb=Copy-Ebx $from $to;foreach($o in $eb.Objects){if([object]::ReferenceEquals($o,$eb.RootObject)){continue};$gh=$o.GetInstanceGuid();if($gh.ExportedGuid -ne [guid]::Empty){$o.SetInstanceGuid([FrostySdk.Ebx.AssetClassGuid]::new([guid]::NewGuid(),[int]$gh.InternalId))}};return $eb}
# the one texture that is not loaded everywhere: own copy
$xbTn='FX/Textures/Fire/FireTurbulent_01_4x2';$xbTe=$am.GetEbxEntry($xbTn);$xbTr=$am.GetResEntry($xbTn);$xbMs=New-Object IO.MemoryStream;$am.GetRes($xbTr).CopyTo($xbMs);$xbTb=$xbMs.ToArray();if($xbTb.Length -ne 32){throw 'fire atlas header'}
$xbCg=New-Object byte[] 16;[Array]::Copy($xbTb,16,$xbCg,0,16);$xbMs=New-Object IO.MemoryStream;$am.GetChunk($am.GetChunkEntry([guid]$xbCg)).CopyTo($xbMs);$xbCd=$xbMs.ToArray();if($xbCd.Length -ne 349520){throw 'fire atlas data'}
$xbTo=$xbDir+'FireTurbulent_01_4x2';$xbId=$am.AddChunk($xbCd,$null,$null,[int[]]@($bid));$juChunks+=,@($xbId,[uint32](Get-Hash32 $xbTo));$xbId.ToByteArray().CopyTo($xbTb,16)
$xbR=$am.AddRes($xbTo.ToLowerInvariant(),[FrostySdk.Managers.ResourceType]$xbTr.ResType,$xbTr.ResMeta,$xbTb,[int[]]@($bid));$xbTx=Copy-Ebx $xbTn $xbTo;$xbTx.RootObject.Resource=[FrostySdk.Ebx.ResourceRef]::new($xbR.ResRid);$null=Add-NewAsset $xbTx @($bid)
# particle sets
$xbFrom='xpack4/fx/ambient/warfare/emitters/em_heavyartillery_';$xbMap=@{};$xbDocs=@{}
$xbCloud='main','main_linger','main_far','smoke_l','smoke_child','smoke_parent','shockwavesmoke_full','smokearms_sides_mud','condensationblast','mud_spritesplash'
$xbNames=$xbCloud+@('sparks','whitepebbles_va1','flash','camprox_close_meshp','largechunks_meshp')
foreach($k in $xbNames){$x=XB-Clone ($xbFrom+$k) ($xbDir+'em_sc1800_'+$k);$xbDocs[$k]=$x;$xbMap[[guid]$am.GetEbxEntry($xbFrom+$k).Guid]=$x}
$xbMap[[guid]$xbTe.Guid]=$xbTx
Add-Type -TypeDefinition 'using System;using System.Collections;using System.Collections.Generic;using System.Reflection;public static class XbRe{static Dictionary<Guid,object> M;static HashSet<object> S;public static int N;static object V(object v,out bool ch){ch=false;if(v==null)return v;var t=v.GetType();if(t.Name=="PointerRef"){var ty=t.GetProperty("Type").GetValue(v,null).ToString();if(ty=="External"){var e=t.GetProperty("External").GetValue(v,null);var g=(Guid)Get(e,"FileGuid");object r;if(M.TryGetValue(g,out r)){ch=true;N++;return r;}}return v;}if(t.IsPrimitive||t.IsEnum||v is string||t.Namespace==null||(!t.Namespace.StartsWith("FrostySdk")&&!(v is IList)))return v;var l=v as IList;if(l!=null){for(int i=0;i<l.Count;i++){bool c;var q=V(l[i],out c);if(c)l[i]=q;}return v;}if(t.IsValueType||t.Name=="CString"||t.Name=="AssetClassGuid")return v;W(v);return v;}static object Get(object o,string n){var p=o.GetType().GetProperty(n);if(p!=null)return p.GetValue(o,null);return o.GetType().GetField(n).GetValue(o);}static void W(object o){if(!S.Add(o))return;foreach(var p in o.GetType().GetProperties()){if(p.Name.StartsWith("__")||p.GetIndexParameters().Length>0||!p.CanRead)continue;object v;try{v=p.GetValue(o,null);}catch{continue;}bool c;var q=V(v,out c);if(c)p.SetValue(o,q,null);}}public static int Run(IEnumerable objs,Dictionary<Guid,object> m){M=m;S=new HashSet<object>();N=0;foreach(var o in objs)W(o);return N;}}'
$xbD=New-Object 'System.Collections.Generic.Dictionary[Guid,object]';foreach($g in $xbMap.Keys){$xbD[$g]=(New-Ref $xbMap[$g]).PSObject.BaseObject}
$xbSz=0;$xbSp=0;$xbRn=0
foreach($k in $xbNames){$x=$xbDocs[$k];$xbRn+=[XbRe]::Run($x.Objects,$xbD);if($k -in $xbCloud){foreach($o in $x.Objects){$t=$o.GetType().Name;if($t -eq 'SpawnSizeData' -and $o.Size -gt 0){$o.Size=[single]($o.Size*1.6);$xbSz++};if($t -eq 'SpawnSpeedData' -and $o.Speed -gt 0){$o.Speed=[single]($o.Speed*1.4);$xbSp++}}};$null=Add-NewAsset $x @($bid)}
if($xbRn -lt 2 -or $xbSz -lt 9 -or $xbSp -lt 9){throw "blast particles $xbRn $xbSz $xbSp"}
# sound: copy of the stock extra large explosion, as loud and far reaching as the final explosion of the Char 2C (125, 30 m, radius 3; stock 117, 10 m, 1)
$xbS=Copy-Ebx 'Sound/Core/Explosions/Explosion_ExtraLarge' ($xbDir+'SC1800_Explosion_Patch');if($xbS.RootObject.Loudness -ne 117){throw 'stock explosion loudness'};$xbS.RootObject.Loudness=[single]125;$xbS.RootObject.Radius=[single]3;$n=0
foreach($o in $xbS.Objects){if($o.GetType().Name -in 'FlatOutputNodeData','ObjectOutputNodeData' -and $o.MinDistance -eq 10){$o.MinDistance=[single]30;$n++}};if($n -ne 3){throw "explosion outputs $n"};$null=Add-NewAsset $xbS @($bid)
# the effect; without its screen effect (it is not tied to the distance as far as I can see)
$xbE=XB-Clone 'XPack4/FX/Ambient/Warfare/FX_HeavyArtillery_Expl' ($xbDir+'FX_SC1800_Explosion');$xbEn=$xbE.RootObject.Object.Internal;$xbRn=[XbRe]::Run($xbE.Objects,$xbD);if($xbRn -ne 14){throw "blast emitters $xbRn"}
$q=@();for($i=$xbEn.Components.Count-1;$i -ge 0;$i--){$o=$xbEn.Components[$i].Internal;$t=$o.GetType().Name;if($t -eq 'VisualEnvironmentEffectEntityData'){$xbEn.Components.RemoveAt($i);$q+=$t;$xbVe=$o};if($t -eq 'SoundEffectEntityData'){$o.Sound=New-Ref $xbS;$o.StartDelay=[single]0;$o.UseDefaultStopEvent=$true;$q+=$t}};if($q.Count -ne 2){throw "blast parts $q"}
$xbVe.VisualEnvironment=[Activator]::CreateInstance([FrostySdk.Ebx.PointerRef])
$xbEn.KillWhenDistanceCulled=$false;$null=Add-NewAsset $xbE @($bid)
"SC 1800 blast: $($xbNames.Count) particle sets, $xbSz sizes x1.6, $xbSp speeds x1.4, sound 125"
