# audit of the shared stock assets a build touches. Three runs (separate processes, the stock view must not see the project):
#   -Mode mod    load <Dir>\v<tag>.fbproject, list every touched stock asset, dump the modified ebx
#   -Mode stock  dump the same ebx without the project
#   -Mode check  compare: a stock asset may only gain things (new objects, new list entries); anything else fails
#                unless it is listed in vehicle.ps1 AuditAllow. Writes <Dir>\audit\v<tag>-shared-assets.md
param([string]$Car='TigerE',[Parameter(Mandatory=$true)][string]$Ver,[string]$WorkRoot,[Parameter(Mandatory=$true)][ValidateSet('mod','stock','check')][string]$Mode)
$ErrorActionPreference='Stop'
$StdBuild=Split-Path $PSScriptRoot -Parent
$StdCarDir="$StdBuild\vehicles\$Car"
$StdRoot=$(if($WorkRoot){$WorkRoot}else{Split-Path $StdBuild -Parent})
$StdGameDir="$env:STEEL_GAME"
$StdTag=$Ver -replace '^0\.',''
. "$StdCarDir\vehicle.ps1"
$au="$StdRoot\$($StdCfg.Dir)\audit";$null=New-Item -ItemType Directory -Path $au -Force
$pre="$au\v$StdTag"
if($Mode -eq 'check'){
 @{edits=$StdCfg.AuditAllow;donor=$StdCfg.DonorPattern;borrow=$StdCfg.BorrowAllow}|ConvertTo-Json -Depth 4|Set-Content "$pre-allow.json" -Encoding UTF8
 & "$env:STEEL_PYTHON" "$PSScriptRoot\audit_additive.py" "$pre-stock.txt" "$pre-mod.txt" "$pre-allow.json" "$pre-entries.tsv" "$pre-shared-assets.md" $StdCfg.Donor $Ver "$pre-borrow.tsv"
 exit $LASTEXITCODE}
$StdLatin1=$false
. "$PSScriptRoot\Bootstrap.ps1"
Add-Type -ReferencedAssemblies "$pwd\FrostySdk.dll" -TypeDefinition @'
using System;using System.Text;using System.Collections;using System.Reflection;using System.IO;
public static class AuD{
 public static Func<Guid,string> NameOf;
 static BindingFlags F=BindingFlags.Public|BindingFlags.Instance;
 static object G(object o,string n){var p=o.GetType().GetProperty(n,F);return p==null?null:p.GetValue(o,null);}
 public static string Val(object x,int d){
  if(x==null)return "null";var t=x.GetType();
  if(t.IsPrimitive||t.IsEnum||x is string||x is Guid)return x.ToString();
  if(t.Name=="CString")return "\""+x+"\"";
  if(t.Name=="PointerRef"){var ty=G(x,"Type").ToString();
   if(ty=="Internal")return "->"+G(x,"Internal").GetType().Name;
   if(ty=="External"){var e=G(x,"External");var fg=(Guid)(e.GetType().GetField("FileGuid")!=null?e.GetType().GetField("FileGuid").GetValue(e):G(e,"FileGuid"));return "@"+NameOf(fg);}
   return "0";}
  var li=x as IList;
  if(li!=null){var sb=new StringBuilder("["+li.Count+"]{");foreach(var y in li)sb.Append(Val(y,d+1)+"; ");return sb+"}";}
  if(d>6)return t.Name;
  var s=new StringBuilder("{");foreach(var p in t.GetProperties(F)){if(p.GetIndexParameters().Length>0)continue;try{s.Append(p.Name+"="+Val(p.GetValue(x,null),d+1)+" ");}catch{}}return s+"}";}
 public static void Full(object o,TextWriter w){var t=o.GetType();w.WriteLine("## "+t.Name);
  foreach(var p in t.GetProperties(F)){if(p.GetIndexParameters().Length>0)continue;string v;try{v=Val(p.GetValue(o,null),0);}catch(Exception e){v="ERR "+e.GetType().Name;}w.WriteLine("   "+p.Name+" = "+v.Replace("\n"," ").Replace("\r"," "));}}
 static object GF(object o,string n){var f=o.GetType().GetField(n,F);return f!=null?f.GetValue(o):G(o,n);}
 public static string IG(object o){return GF(o.GetType().GetMethod("GetInstanceGuid").Invoke(o,null),"ExportedGuid").ToString();}
 public static void Pairs(object x,System.Collections.Generic.HashSet<string> g,System.Collections.Generic.HashSet<object> seen,int d){
  if(x==null||d>18)return;var t=x.GetType();
  if(t.IsPrimitive||t.IsEnum||x is string||x is Guid||t.Name=="CString")return;
  if(t.Name=="PointerRef"){if(G(x,"Type").ToString()=="External"){var e=G(x,"External");g.Add(GF(e,"FileGuid")+" "+GF(e,"ClassGuid"));}return;}
  if(!t.IsValueType){if(seen.Contains(x))return;seen.Add(x);}
  var li=x as IList;if(li!=null){foreach(var y in li)Pairs(y,g,seen,d+1);return;}
  foreach(var p in t.GetProperties(F)){if(p.GetIndexParameters().Length>0||!p.CanRead)continue;object v=null;try{v=p.GetValue(x,null);}catch{continue;}Pairs(v,g,seen,d+1);}}
 public static void Refs(object x,System.Collections.Generic.HashSet<Guid> g,System.Collections.Generic.HashSet<object> seen,int d){
  if(x==null||d>14)return;var t=x.GetType();
  if(t.IsPrimitive||t.IsEnum||x is string||x is Guid||t.Name=="CString")return;
  if(t.Name=="PointerRef"){if(G(x,"Type").ToString()=="External"){var e=G(x,"External");g.Add((Guid)(e.GetType().GetField("FileGuid")!=null?e.GetType().GetField("FileGuid").GetValue(e):G(e,"FileGuid")));}return;}
  if(!t.IsValueType){if(seen.Contains(x))return;seen.Add(x);}
  var li=x as IList;if(li!=null){foreach(var y in li)Refs(y,g,seen,d+1);return;}
  foreach(var p in t.GetProperties(F)){if(p.GetIndexParameters().Length>0)continue;object v=null;try{v=p.GetValue(x,null);}catch{continue;}Refs(v,g,seen,d+1);}}}
'@
[AuD]::NameOf={param($g)$q=$am.GetEbxEntry($g);if($q){$q.Name}else{"?$g"}}
function DumpList($names,$file){$w=[IO.StreamWriter]::new($file,$false,[Text.UTF8Encoding]::new($false))
 foreach($n in $names){$w.WriteLine("#### $n");$x=$am.GetEbx($n);foreach($o in $x.Objects){[AuD]::Full($o,$w)}};$w.Close()}
# merge build: the base mods are the baseline (stock mode applies them; mod mode needs their added assets for the reference check)
. "$PSScriptRoot\BaseMods.ps1"
if($Mode -eq 'mod'){
 if(!$proj.Load("$StdRoot\$($StdCfg.Dir)\v$StdTag.fbproject")){throw 'load failed'}
 $bmA=(Import-BaseMods).Added
 $rows=[Collections.Generic.List[string]]::new();$names=@()
 foreach($e in $am.EnumerateEbx('',$true)){$k=if($e.IsAdded){'added'}elseif($e.HasModifiedData){'DATA'}else{'bundle-only'};$rows.Add("Ebx`t$k`t$($e.Name)`t$($e.Type)`t$(@($e.AddedBundles).Count)");if($k -eq 'DATA'){$names+=$e.Name}}
 foreach($e in $am.EnumerateRes(0,$true)){$k=if($e.IsAdded){'added'}elseif($e.HasModifiedData){'DATA'}else{'bundle-only'};$rows.Add("Res`t$k`t$($e.Name)`t$($e.Type)`t$(@($e.AddedBundles).Count)")}
 foreach($e in $am.EnumerateChunks($true)){$k=if($e.IsAdded){'added'}elseif($e.HasModifiedData){'DATA'}else{'bundle-only'};$rows.Add("Chunk`t$k`t$($e.Id)`t`t$(@($e.AddedBundles).Count)")}
 [IO.File]::WriteAllLines("$pre-entries.tsv",$rows)
 $names|Set-Content "$pre-list.txt" -Encoding UTF8
 $bw=[IO.StreamWriter]::new("$pre-borrow.tsv",$false,[Text.UTF8Encoding]::new($false))
 foreach($e in $am.EnumerateEbx('',$true)){if(!$e.IsAdded){continue};$x=$am.GetEbx($e.Name);$g=[Collections.Generic.HashSet[guid]]::new();$seen=[Collections.Generic.HashSet[object]]::new()
  foreach($o in $x.Objects){[AuD]::Refs($o,$g,$seen,0)}
  foreach($f in $g){$q=$am.GetEbxEntry($f);if($q -and !$q.IsAdded){$bw.WriteLine("$($e.Name)`t$($q.Name)`t$($q.Type)")}}};$bw.Close()
 # every reference written by the mod must land on an object that exists (v0.80 lesson: the entity guid changed, the registry kept the old one -> deploy crash)
 $inst=@{};$dang=@();$nref=0
 foreach($e in $am.EnumerateEbx('',$true)){if(!($e.IsAdded -or $e.HasModifiedData)){continue};$x=$am.GetEbx($e.Name);$pg=[Collections.Generic.HashSet[string]]::new();$seen=[Collections.Generic.HashSet[object]]::new()
  foreach($o in $x.Objects){[AuD]::Pairs($o,$pg,$seen,0)}
  foreach($ln in $pg){$fg,$cg=$ln.Split(' ');$q=$am.GetEbxEntry([guid]$fg);if(!$q){if($bmA.ContainsKey($fg)){$nref++;if(!$bmA[$fg].Contains($cg)){$dang+="$($e.Name) -> base mod asset $fg object $cg"};continue};$dang+="$($e.Name) -> missing file $fg";continue}
   if(!$inst.ContainsKey($fg)){$h=[Collections.Generic.HashSet[string]]::new();foreach($o in $am.GetEbx($q.Name).Objects){$null=$h.Add([AuD]::IG($o))};$inst[$fg]=$h}
   $nref++;if(!$inst[$fg].Contains($cg)){$dang+="$($e.Name) -> $($q.Name) object $cg"}}}
 $dang|Set-Content "$pre-dangling.txt" -Encoding UTF8
 if($dang.Count){$dang|%{"DANGLING $_"};throw "audit: $($dang.Count) references point at objects that do not exist"}
 "references checked $nref into $($inst.Count) assets, dangling 0"
 DumpList $names "$pre-mod.txt";"audit mod: $($names.Count) stock ebx with changed data, $($rows.Count) entries"}
else{
 $null=Import-BaseMods -Apply
 $names=@(Get-Content "$pre-list.txt" -Encoding UTF8|?{$_})
 DumpList $names "$pre-stock.txt";"audit stock: $($names.Count) ebx"}
