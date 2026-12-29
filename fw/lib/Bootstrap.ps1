# shared start of every build / pack: Frosty SDK, BF1 profile, asset manager, empty project, localization plugin, mesh plugin
# needs $StdRoot (work folder) and $StdGameDir; $StdLatin1=$true for builds (ebx strings written one byte per character)
if($StdLatin1){
# the ebx writer measures strings in characters, so write one byte per character and feed it UTF-8 bytes
[Text.Encoding].GetField('defaultEncoding',[Reflection.BindingFlags]'NonPublic,Static').SetValue($null,[Text.Encoding]::GetEncoding(28591))
}
function U8([string]$s){[Text.Encoding]::GetEncoding(28591).GetString([Text.Encoding]::UTF8.GetBytes($s))}
Set-Location "$StdRoot\Tools\FrostyEditor\FrostyEditor"
[Environment]::CurrentDirectory=$pwd.Path
$ErrorActionPreference='Stop'
$a=[Reflection.Assembly]::LoadFrom("$pwd\FrostySdk.dll")
[FrostySdk.ProfilesLibrary]::Initialize([FrostySdk.Profile[]]@())
if(![FrostySdk.ProfilesLibrary]::Initialize('bf1')){throw "profile"}
Add-Type -TypeDefinition 'using System; using System.Reflection; public class BFProfile { public static void Register(){AppDomain.CurrentDomain.AssemblyResolve+=(s,e)=>new AssemblyName(e.Name).Name=="EbxClasses"?Assembly.LoadFrom("Profiles/BF1SDK.dll"):new AssemblyName(e.Name).Name=="Newtonsoft.Json"?Assembly.LoadFrom("ThirdParty/Newtonsoft.Json.dll"):null;} }'
[BFProfile]::Register()
[FrostySdk.TypeLibrary]::Initialize($true)
# v0.1025 keep the property order of every ebx type fixed for the whole run: the ebx writer stores fields in reflection order, and that order can change
# (a property looked up by name moves to the front) when .NET drops and rebuilds its cache. PlaneTest v0.1020-1024: HealthStateData.PartIndex moved in
# front of Objects, the game read part number -1 as a list index and crashed (bf1 +0x391f1b). Holding the PropertyInfo arrays keeps the cache alive.
Add-Type -TypeDefinition 'using System;using System.Linq;using System.Reflection;public static class PropHold{public static PropertyInfo[][] Keep;public static int Run(Assembly a){Keep=a.GetTypes().Select(t=>t.GetProperties()).ToArray();return Keep.Length;}}'
"ebx types held: $([PropHold]::Run([FrostySdk.TypeLibrary]::GetType('HealthStateData').Assembly))"
$fs=[FrostySdk.FileSystem]::new($StdGameDir)
foreach($src in [FrostySdk.ProfilesLibrary]::Sources){$fs.AddSource($src.Path,$src.SubDirs)}
$fs.Initialize($null)
$rm=[FrostySdk.Managers.ResourceManager]::new($fs)
$rm.Initialize()
$am=[FrostySdk.Managers.AssetManager]::new($fs,$rm)
$fs.Head
$am.Initialize($true,$null)
$am.GetEbxCount()
$core=[Reflection.Assembly]::LoadFrom("$pwd\FrostyCore.dll")
[Frosty.Core.App]::AssetManager=$am
[Frosty.Core.App]::ResourceManager=$rm
[Frosty.Core.App]::FileSystem=$fs
[Frosty.Core.Config]::Load("$StdRoot\test-config.json")
try{$proj=[Frosty.Core.FrostyProject]::new()}catch{$_.Exception.InnerException.ToString();throw}
[Frosty.Core.App]::PluginManager=[Frosty.Core.PluginManager]::new($null,0)
# v0.72 the string tables of every language are edited through the FsLocalization plugin; build and pack both need its handler
[Frosty.Core.App]::PluginManager.LoadPlugin("$pwd\Plugins\FsLocalizationPlugin.dll",$null);if(![Frosty.Core.App]::PluginManager.GetCustomHandler('FsUITextDatabase')){throw 'localization plugin'}
Add-Type -TypeDefinition 'using System; using System.Reflection; public class DXLib {public static void Register(){AppDomain.CurrentDomain.AssemblyResolve+=(s,e)=>{string n=new AssemblyName(e.Name).Name;return n=="FrostyHash"?Assembly.LoadFrom("FrostyHash.dll"):n.StartsWith("SharpDX")?Assembly.LoadFrom("ThirdParty/"+n+".dll"):null;};}}'
[DXLib]::Register()
$pl=[Reflection.Assembly]::LoadFrom("$pwd\Plugins\MeshSetPlugin.dll")
$mt=$pl.GetType('MeshSetPlugin.Resources.MeshSet')
