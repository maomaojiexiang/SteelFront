# custom faction icons (美术资源\阵营标识-v1\DE-SU-v1.zip, packed by Tarnopol\icons-v1\gen.py): the stock icon atlases get our two icons in
# empty space only (untouched 4x4 blocks keep their stock bytes), and every faction icon mapping gets NEW entries named after our own
# ResourceName (TarnopolGerman / TarnopolSoviet) - stock entries and other factions are not touched
if(-not ('TexMap' -as [type])){   # (0.8049) +CopyEntry
Add-Type -ReferencedAssemblies ([System.Collections.IList].Assembly.Location) -TypeDefinition @'
using System;using System.Collections;using System.Reflection;
public static class TexMap{
 static void SetP(object o,string n,object v){var p=o.GetType().GetProperty(n);if(p!=null){p.SetValue(o,v);return;}o.GetType().GetField(n).SetValue(o,v);}
 static object GetP(object o,string n){var p=o.GetType().GetProperty(n);return p!=null?p.GetValue(o):o.GetType().GetField(n).GetValue(o);}
 static object V2(Type t,float x,float y){object v=Activator.CreateInstance(t);SetP(v,"x",x);SetP(v,"y",y);return v;}
 public static int Add(object root,string id,object tex,float x0,float y0,float x1,float y1){
  var L=(IList)root.GetType().GetProperty("Output").GetValue(root);var e0=L[0];var et=e0.GetType();
  object e=Activator.CreateInstance(et);var idt=GetP(e0,"Id").GetType();
  SetP(e,"Id",Activator.CreateInstance(idt,new object[]{id}));SetP(e,"Texture",tex);
  var vt=GetP(e0,"Min").GetType();SetP(e,"Min",V2(vt,x0,y0));SetP(e,"Max",V2(vt,x1,y1));SetP(e,"Streaming",false);
  L.Add(e);return L.Count;}
 public static int CopyEntry(object src,object dst,string id){object hit=null;foreach(var e in (IList)src.GetType().GetProperty("Output").GetValue(src)){if(GetP(e,"Id").ToString()==id){hit=e;break;}}
  if(hit==null)return -1;var L=(IList)dst.GetType().GetProperty("Output").GetValue(dst);var et=L[0].GetType();object n=Activator.CreateInstance(et);
  SetP(n,"Id",GetP(hit,"Id"));SetP(n,"Texture",GetP(hit,"Texture"));SetP(n,"Min",GetP(hit,"Min"));SetP(n,"Max",GetP(hit,"Max"));SetP(n,"Streaming",GetP(hit,"Streaming"));L.Add(n);return L.Count;}
 public static string Find(object root,string id){foreach(var e in (IList)root.GetType().GetProperty("Output").GetValue(root)){if(GetP(e,"Id").ToString()==id){var a=GetP(e,"Min");var b=GetP(e,"Max");return GetP(a,"x")+","+GetP(a,"y")+"-"+GetP(b,"x")+","+GetP(b,"y");}}return null;}
}
'@}
$icoDir="$StdRoot\Tarnopol\icons-v2";$icoRes=@{GER='TarnopolGerman';SOV='TarnopolSoviet'}
$meta=Get-Content "$icoDir\icons.json" -Raw | ConvertFrom-Json
# 1) atlas pixels
foreach($tn in @($meta|%{$_.tex}|select -Unique)){
 $nm=if($tn -like 'Deploy*'){"UI/Ingame/Deploy/$tn"}else{"UI/Shared/TextureMappings/$tn"}
 $x=$am.GetEbx($nm);$r=$am.GetResEntry($x.RootObject.Resource)
 $q=$am.GetType().GetMethod('GetResAs').MakeGenericMethod([FrostySdk.Resources.Texture]).Invoke($am,@($r,$null))
 $d=[IO.File]::ReadAllBytes("$icoDir\$tn.raw");if($d.Length -ne $q.ChunkSize){throw "icon atlas $tn size $($d.Length) <> $($q.ChunkSize)"}
 if(-not $am.ModifyChunk($q.ChunkId,$d)){throw "icon atlas chunk $tn"};"icons: atlas $tn $($q.PixelFormat) $($d.Length) bytes"}
# 2) mapping entries (an entry may point at a different atlas than the mapping's own, e.g. the deploy badges live in IconsFactionsWin32)
function Tex-Ref($tn){$nm=if($tn -like 'Deploy*'){"UI/Ingame/Deploy/$tn"}else{"UI/Shared/TextureMappings/$tn"};$te=$am.GetEbxEntry($nm);$tx=$am.GetEbx($nm)
 $im=[FrostySdk.IO.EbxImportReference]::new();$im.FileGuid=$te.Guid;$im.ClassGuid=$tx.RootObject.GetInstanceGuid().ExportedGuid;return [FrostySdk.Ebx.PointerRef]::new($im)}
foreach($m in $meta){
 $mn=$m.map;$mx=$am.GetEbx($mn);$ro=$mx.RootObject;$rn=$icoRes[[string]$m.side];if(-not $rn){throw "side $($m.side)"};$id=([string]$m.id).Replace("{}",$rn)
 $tex=Tex-Ref $m.tex
 if([TexMap]::Find($ro,$id)){throw "id $id already in $mn"}
 $n=[TexMap]::Add($ro,$id,$tex,[float]$m.min[0],[float]$m.min[1],[float]$m.max[0],[float]$m.max[1]);$am.ModifyEbx($mn,$mx)
 $chk=[TexMap]::Find($am.GetEbx($mn).RootObject,$id);if(-not $chk){throw "readback $id"};"icons: $($mn.Split('/')[-1]) + $id -> $($m.tex) ($chk) n=$n"}
# 2b) (0.8049) BaseDeployTexturesTiny also maps bases.<faction> (stock has GermanEmpire/Bolshevik); missing ours crashed the operation map
# when a battle was clicked (detail page uses our names). Same atlas region as our DeployFactionTextures entry.
$dsrc=$am.GetEbx('UI/Ingame/Deploy/DeployFactionTextures').RootObject;$tn='UI/Shared/TextureMappings/BaseDeployTexturesTiny';$tx=$am.GetEbx($tn)
foreach($rn in $icoRes.Values){$id="bases.$rn";if([TexMap]::Find($tx.RootObject,$id)){throw "id $id already in tiny"};$n=[TexMap]::CopyEntry($dsrc,$tx.RootObject,$id);if($n -lt 0){throw "no $id in DeployFactionTextures"}
 "icons: BaseDeployTexturesTiny + $id ($([TexMap]::Find($tx.RootObject,$id))) n=$n"}
$am.ModifyEbx($tn,$tx)
# 3) our factions use our own resource name
foreach($pp in @(@($cG,$icoRes.GER),@($cS,$icoRes.SOV))){$ro=$pp[0].RootObject;$o=$ro.ResourceName;$ro.ResourceName=$pp[1];$am.ModifyEbx($ro.Name,$pp[0]);"icons: resource $($ro.Name) $o -> $($pp[1])"}
