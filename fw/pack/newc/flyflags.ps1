. "$PSScriptRoot\common.ps1"
"## FLAGS"
Add-Type -ReferencedAssemblies "$pwd\FrostySdk.dll",'System.Core' -TypeDefinition @'
using System;using System.Collections;using System.Collections.Generic;using System.Linq;using FrostySdk.Ebx;using FrostySdk.IO;
public static class FB{static object G(object o,string n){if(o==null)return null;var p=o.GetType().GetProperties().FirstOrDefault(x=>x.Name==n);return p==null?null:p.GetValue(o,null);}
static object I(object r){return r is PointerRef&&((PointerRef)r).Type==PointerRefType.Internal?((PointerRef)r).Internal:null;}
public static List<string> Run(EbxAsset a,string tag){var r=new List<string>();var L=a.Objects.ToList();var ix=new Dictionary<object,int>();int q=0;foreach(object o in L)ix[o]=q++;
 foreach(object o in L){var f=G(o,"Flags");if(f!=null)r.Add(tag+" OBJ "+ix[o]+" "+o.GetType().Name+" "+Convert.ToUInt32(f)+" "+G(o,"Realm"));}
 foreach(var c in G(a.RootObject,"PropertyConnections") as IList){var s=I(G(c,"Source"));var d=I(G(c,"Target"));if(s!=null&&d!=null)r.Add(tag+" P "+ix[s]+" "+ix[d]+" "+G(c,"Flags")+" "+G(c,"TargetFieldId"));}
 foreach(var c in G(a.RootObject,"EventConnections") as IList){var s=I(G(c,"Source"));var d=I(G(c,"Target"));if(s!=null&&d!=null)r.Add(tag+" E "+ix[s]+" "+ix[d]+" "+G(c,"TargetType")+" "+G(G(c,"TargetEvent"),"Id"));}return r;}}
'@
$P=Open-Mod "$StdRoot\NewPack\v$($args[0]).fbmod"
foreach($q in @('/ju87_mousefly$','FLY'),@('/g2_mousefly$','FLYG2'),@('/il2m_mousefly$','FLYM'),@('/il2n_mousefly$','FLYN'),@('custom_stukad5/ju87d5$|/ju87d5$','D5'),@('/ju87g2$','G2'),@('/il2m$','IL2M'),@('/il2n$','IL2N'),@('/custom_kugel$','KUGEL'),@('/custom_zsu37$','ZSU')){
 $k=@($P.Ebx.Keys|?{$_ -match $q[0] -and $P.Ebx[$_].IsAdded});"$($q[1]) FILES $($k.Count) $k"
 foreach($n in $k){$a=Read-ModEbx $P.Rd $P.Ebx[$n];if($a.RootObject.PropertyConnections){[FB]::Run($a,$q[1])}}}
"## DONE"
