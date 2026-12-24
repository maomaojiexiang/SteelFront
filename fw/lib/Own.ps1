# independence helpers: copy a stock asset into the vehicle's own folder and point the vehicle's assets at the copy
#   Add-OwnMap <stock name> <copy ebx>   remember: references to the stock asset go to the copy
#   Set-OwnRefs <ebx>                    rewrite every external reference of that asset found in the map (in place)
#   Copy-OwnEbx / Copy-OwnWave / Copy-OwnTexture   make the copies (chunks copied byte for byte into the vehicle bundle)
Add-Type -ReferencedAssemblies "$pwd\FrostySdk.dll" -TypeDefinition @'
using System;using System.Collections;using System.Collections.Generic;using System.Reflection;
public static class OwnRt{
 public static Dictionary<Guid,Guid[]> Map=new Dictionary<Guid,Guid[]>();   // stock file -> {copy file, stock root instance, copy root instance}
 public static int Count;
 static HashSet<object> seen;
 static BindingFlags F=BindingFlags.Public|BindingFlags.Instance;
 static object Get(object o,string n){var f=o.GetType().GetField(n,F);if(f!=null)return f.GetValue(o);var p=o.GetType().GetProperty(n,F);return p==null?null:p.GetValue(o,null);}
 static void Set(object o,string n,object v){var f=o.GetType().GetField(n,F);if(f!=null){f.SetValue(o,v);return;}o.GetType().GetProperty(n,F).SetValue(o,v,null);}
 public static HashSet<Guid> Refs(IEnumerable objs){var g=new HashSet<Guid>();var sn=new HashSet<object>();foreach(var o in objs)Col(o,g,sn,0);return g;}
 static void Col(object x,HashSet<Guid> g,HashSet<object> sn,int d){
  if(x==null||d>16)return;var t=x.GetType();
  if(t.IsPrimitive||t.IsEnum||x is string||x is Guid||t.Name=="CString")return;
  if(t.Name=="PointerRef"){if(Get(x,"Type").ToString()=="External")g.Add((Guid)Get(Get(x,"External"),"FileGuid"));return;}
  if(!t.IsValueType){if(sn.Contains(x))return;sn.Add(x);}
  var li=x as IList;if(li!=null){foreach(var y in li)Col(y,g,sn,d+1);return;}
  foreach(var p in t.GetProperties(F)){if(p.GetIndexParameters().Length>0||!p.CanRead)continue;object v;try{v=p.GetValue(x,null);}catch{continue;}Col(v,g,sn,d+1);}}
 public static int Run(IEnumerable objs){Count=0;seen=new HashSet<object>();foreach(var o in objs)Fix(o,0);return Count;}
 static object Fix(object x,int d){
  if(x==null||d>16)return x;var t=x.GetType();
  if(t.IsPrimitive||t.IsEnum||x is string||x is Guid||t.Name=="CString")return x;
  if(t.Name=="PointerRef"){
   if(Get(x,"Type").ToString()!="External")return x;
   var e=Get(x,"External");Guid fg=(Guid)Get(e,"FileGuid"),cg=(Guid)Get(e,"ClassGuid");Guid[] m;
   if(!Map.TryGetValue(fg,out m))return x;
   object ne=Activator.CreateInstance(e.GetType());Set(ne,"FileGuid",m[0]);Set(ne,"ClassGuid",cg==m[1]?m[2]:cg);
   Count++;return Activator.CreateInstance(t,new object[]{ne});}
  if(!t.IsValueType){if(seen.Contains(x))return x;seen.Add(x);}
  var li=x as IList;
  if(li!=null){for(int i=0;i<li.Count;i++){var o=li[i];var n=Fix(o,d+1);if(o!=null&&o.GetType().IsValueType&&!o.GetType().IsPrimitive)li[i]=n;}return x;}
  foreach(var p in t.GetProperties(F)){
   if(p.GetIndexParameters().Length>0||!p.CanRead)continue;object v;try{v=p.GetValue(x,null);}catch{continue;}
   if(v==null)continue;var vt=v.GetType();if(vt.IsPrimitive||vt.IsEnum||v is string||v is Guid||vt.Name=="CString")continue;
   var n=Fix(v,d+1);
   if(vt.IsValueType&&p.CanWrite){try{p.SetValue(x,n,null);}catch{}}}
  return x;}}
'@
function Add-OwnMap($stock,$copy){$e=$am.GetEbxEntry($stock);if(!$e){throw "own map $stock"};[OwnRt]::Map[$e.Guid]=[guid[]]@($copy.FileGuid,$am.GetEbx($stock).RootInstanceGuid,$copy.RootInstanceGuid)}
function Set-OwnRefs($eb){[OwnRt]::Run($eb.Objects)}
function Copy-OwnEbx($stock,$new){$x=Copy-Ebx $stock $new;Add-NewAsset $x @($bid);Add-OwnMap $stock $x;return $x}
function Read-Chunk($id){$s=$am.GetChunk($am.GetChunkEntry($id));$ms=New-Object IO.MemoryStream;$s.CopyTo($ms);$s.Close();return ,$ms.ToArray()}
# sound wave: every chunk copied into the vehicle bundle
function Copy-OwnWave($stock,$new){
 $x=Copy-Ebx $stock $new;$r=$x.RootObject
 for($i=0;$i -lt $r.Chunks.Count;$i++){$c=$r.Chunks[$i];$d=Read-Chunk $c.ChunkId;if($d.Length -ne $c.ChunkSize){throw "wave chunk size $stock"}
  $id=$am.AddChunk($d,$null,$null,[int[]]@($bid));$script:ownChunks+=,@($id,[uint32](Get-Hash32 $new));$c.ChunkId=$id;$r.Chunks[$i]=$c}
 Add-NewAsset $x @($bid);Add-OwnMap $stock $x;return $x}
# texture: same pixels, own resource and chunk (New-Tex of the art stage does the resource work)
function Copy-OwnTexture($stock,$new){
 $e=$am.GetResEntry($stock.ToLowerInvariant());if(!$e){throw "texture res $stock"}
 $q=$am.GetType().GetMethod('GetResAs').MakeGenericMethod([FrostySdk.Resources.Texture]).Invoke($am,@($e,$null))
 $tmp=[IO.Path]::GetTempFileName();[IO.File]::WriteAllBytes($tmp,(Read-Chunk $q.ChunkId))
 $n0=$script:trackChunks.Count
 $x=New-Tex $stock $new $tmp @($bid) $true @($bid);Remove-Item $tmp
 for($i=$n0;$i -lt $script:trackChunks.Count;$i++){$script:ownChunks+=,$script:trackChunks[$i]}
 Add-OwnMap $stock $x;return $x}
# copy the whole chain: whatever the copies still reference from the donor (pattern) is copied too, until nothing is left.
# $skip: pattern on "name|type" that stays borrowed on purpose. Returns the number of extra copies.
function Copy-OwnClosure($pattern,$skip,$folder){$made=0
 for($round=0;$round -lt 8;$round++){$new=0
  $copies=@([OwnRt]::Map.Values|%{$_[0]}|select -Unique)
  foreach($cg in $copies){$ce=$am.GetEbxEntry($cg);if(!$ce){continue};$cx=$am.GetEbx($ce.Name)
   foreach($rg in [OwnRt]::Refs($cx.Objects)){if([OwnRt]::Map.ContainsKey($rg)){continue};$re=$am.GetEbxEntry($rg);if(!$re -or $re.IsAdded){continue}
    if($re.Name -notmatch $pattern -or "$($re.Name)|$($re.Type)" -match $skip){continue}
    $leaf=($re.Name.Split('/')[-1]) -replace '(?i)renault[_-]?ft-?17','Tiger_E' -replace '(?i)ft-?17','Tiger_E' -replace '(?i)renault','Tiger_E'
    $nn="$folder/$($re.Type)/$leaf";$k=2;while($am.GetEbxEntry($nn)){$nn="$folder/$($re.Type)/${leaf}_$k";$k++}
    switch($re.Type){'TextureAsset'{$null=Copy-OwnTexture $re.Name $nn}'SoundWaveAsset'{$null=Copy-OwnWave $re.Name $nn}
     {$_ -match 'Mesh'}{throw "own closure: mesh $($re.Name) needs its own copy routine"}
     default{$null=Copy-OwnEbx $re.Name $nn}}
    $new++;$made++}}
  if(!$new){return $made}}
 throw 'own closure did not settle'}
