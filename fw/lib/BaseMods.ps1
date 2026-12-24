# merge build: other mods listed in vehicle.ps1 BaseMods (full paths of .fbmod files, in load order) become the base.
#   their edits of stock ebx are read into the project first, so every additive stage of the vehicle appends to them and the
#   vehicle mod carries both (Frosty replaces whole assets: without this the later mod would wipe the other's entries).
#   everything else of a base mod (its added assets, res, chunks, string tables) stays in that mod; Pack loads the base mods
#   first and the vehicle mod last.
# Import-BaseMods [-Apply]  -> @{Edited=<n>; Added=<file guid -> instance guid set>; Left=<rows>; Files=<rows>}
if(!('AuD' -as [type])){Add-Type -TypeDefinition @'
using System;using System.Reflection;
public static class AuD{static BindingFlags F=BindingFlags.Public|BindingFlags.Instance;
 static object GF(object o,string n){var f=o.GetType().GetField(n,F);if(f!=null)return f.GetValue(o);var p=o.GetType().GetProperty(n,F);return p==null?null:p.GetValue(o,null);}
 public static string IG(object o){return GF(o.GetType().GetMethod("GetInstanceGuid").Invoke(o,null),"ExportedGuid").ToString();}}
'@}
function Read-ModEbx($rd,$x){
 $raw=([FrostySdk.IO.CasReader]::new([IO.MemoryStream]::new($rd.GetResourceData($x)))).Read()
 $r=[FrostySdk.IO.EbxReader]::CreateReader([IO.MemoryStream]::new($raw),$fs,$true)
 $mi=@($r.GetType().GetMethods()|?{$_.Name -eq 'ReadAsset'})[0];if($mi.IsGenericMethodDefinition){$mi=$mi.MakeGenericMethod([FrostySdk.IO.EbxAsset])}
 return $mi.Invoke($r,$null)}
function Import-BaseMods([switch]$Apply){
 $out=@{Edited=0;Added=@{};Left=[Collections.Generic.List[string]]::new();Files=[Collections.Generic.List[string]]::new()}
 $seen=@{}
 foreach($p in @($StdCfg.BaseMods)){if(!$p){continue}
  if(!(Test-Path $p)){throw "base mod missing: $p"}
  $h=(Get-FileHash $p -Algorithm SHA256).Hash.Substring(0,16);$out.Files.Add("$p`t$h")
  $st=[IO.File]::OpenRead($p)
  try{$rd=[Frosty.Core.IO.FrostyModReader]::new($st);if(!$rd.IsValid){throw "not a frosty mod: $p"}
   $md=$rd.ReadModDetails();Write-Host "base mod: $($md.Title) $($md.Version) ($h)"
   $ne=0;$na=0;$nl=0
   foreach($x in $rd.ReadResources()){$k="$($x.Type)"
    if($k -eq 'Ebx' -and $x.IsModified -and !$x.HasHandler){
     $as=Read-ModEbx $rd $x
     if($x.IsAdded -or !$am.GetEbxEntry($x.Name)){$g=[Collections.Generic.HashSet[string]]::new();foreach($o in $as.Objects){$null=$g.Add([AuD]::IG($o))};$out.Added["$($as.FileGuid)"]=$g;$na++;continue}
     $e=$am.GetEbxEntry($x.Name)
     if($e.Guid -ne $as.FileGuid){throw "base mod $($x.Name): file guid differs from the game"}
     if($Apply){
      if($seen[$x.Name]){throw "base mods $($seen[$x.Name]) and $p both edit $($x.Name): merge them first"}
      if($e.HasModifiedData){throw "base mod edits $($x.Name), which the base project already edits"}
      $am.ModifyEbx($x.Name,$as)}
     $seen[$x.Name]=$p;$ne++}
    elseif($x.IsModified -and $k -in 'Ebx','Res','Chunk'){$out.Left.Add("$k`t$($x.Name)`t$p");$nl++}}
   Write-Host "  stock ebx edits $ne (taken as base), added ebx $na, left to the base mod at launch $nl"
   $out.Edited+=$ne}
  finally{$st.Close()}}
 return $out}
