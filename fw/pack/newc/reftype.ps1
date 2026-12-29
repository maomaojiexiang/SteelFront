param([string]$Mod,[string]$Match='custom_')
. "$PSScriptRoot\common.ps1"
"## REFTYPE $Mod"
Add-Type -ReferencedAssemblies "$pwd\FrostySdk.dll",'System.Core' -TypeDefinition @'
using System;using System.Collections;using System.Collections.Generic;using System.Linq;using FrostySdk.Ebx;using FrostySdk.IO;
public static class RT{public static Dictionary<string,Type> T=new Dictionary<string,Type>();public static List<object[]> W=new List<object[]>();
public static void Index(EbxAsset a){foreach(object o in a.Objects){var g=((AssetClassGuid)o.GetType().GetMethod("GetInstanceGuid").Invoke(o,null)).ExportedGuid;if(g!=Guid.Empty)T[a.FileGuid+"/"+g]=o.GetType();}}
static Type B(System.Reflection.PropertyInfo p){foreach(var x in p.GetCustomAttributes(true)){var q=x.GetType().GetProperty("BaseType");if(q!=null){var t=q.GetValue(x,null) as Type;if(t!=null)return t;}}return null;}
public static void Scan(EbxAsset a,string n){var seen=new HashSet<object>();foreach(object o in a.Objects)S(o,n,o.GetType().Name,0,seen);}
static void S(object o,string n,string path,int d,HashSet<object> seen){if(o==null||d>7)return;foreach(var p in o.GetType().GetProperties()){if(p.Name.StartsWith("__")||p.GetIndexParameters().Length>0)continue;object v;try{v=p.GetValue(o,null);}catch{continue;}if(v==null)continue;var b=B(p);if(v is PointerRef)A((PointerRef)v,b,n,path+"."+p.Name);else if(v is IList){int i=0;foreach(var z in (IList)v){if(z is PointerRef)A((PointerRef)z,b,n,path+"."+p.Name+"["+i+"]");else if(z!=null&&!z.GetType().IsPrimitive&&!z.GetType().IsEnum&&!(z is string))S(z,n,path+"."+p.Name+"["+i+"]",d+1,seen);i++;}}else if(!v.GetType().IsPrimitive&&!v.GetType().IsEnum&&!(v is string)&&v.GetType().Namespace==o.GetType().Namespace)S(v,n,path+"."+p.Name,d+1,seen);}}
static void A(PointerRef r,Type b,string n,string path){if(r.Type!=PointerRefType.External)return;W.Add(new object[]{r.External.FileGuid,r.External.ClassGuid,b,n+" "+path});}}
'@
$P=Open-Mod $Mod;$own=@{};$sw=[Diagnostics.Stopwatch]::StartNew();$bad=0
foreach($k in @($P.Ebx.Keys)){try{$a=Read-ModEbx $P.Rd $P.Ebx[$k]}catch{"UNREADABLE $k";$bad++;continue};$own["$($a.FileGuid)"]=1;[RT]::Index($a);if($k -match $Match){[RT]::Scan($a,$k)}}
"own files $($own.Count), references $([RT]::W.Count), $([int]$sw.Elapsed.TotalSeconds) s"
foreach($g in @([RT]::W|%{"$($_[0])"}|sort -Unique)){if($own[$g]){continue};$e=$am.GetEbxEntry([guid]$g);if(!$e){"NOFILE $g";$bad++;continue};try{[RT]::Index($am.GetEbx($e))}catch{"UNREADABLE stock $($e.Name)"}}
$nb=0;foreach($w in [RT]::W){$t=$null;if(![RT]::T.TryGetValue("$($w[0])/$($w[1])",[ref]$t)){$bad++;"NOINSTANCE $($w[3]) -> $($w[0])/$($w[1])"}elseif(!$w[2]){$nb++}elseif(!$w[2].IsAssignableFrom($t)){$bad++;"WRONGTYPE $($w[3]) needs $($w[2].Name) has $($t.Name)"}}
"checked $([RT]::W.Count) without declared type $nb BAD $bad in $([int]$sw.Elapsed.TotalSeconds) s"
"## END"
