# writes one table of strings into every language of the game:
# $tx[id]=@(Traditional Chinese text, text for every other language). Needs the FsLocalization plugin (Bootstrap loads it).
function Set-GameStrings($tx){
if(-not ('LocLog' -as [type])){Add-Type -ReferencedAssemblies "$pwd\FrostySdk.dll" -TypeDefinition 'using System;public class LocLog:FrostySdk.Interfaces.ILogger {public void Log(string s,params object[] p){} public void LogWarning(string s,params object[] p){Console.WriteLine("LOCWARN "+s);} public void LogError(string s,params object[] p){Console.WriteLine("LOCERR "+s);} }'}
$lg0=[Frosty.Core.App]::Logger;[Frosty.Core.App]::Logger=[LocLog]::new()
try{[Frosty.Core.Config]::AddGame('bf1',$StdGameDir)}catch{}
$T=[Frosty.Core.App]::PluginManager.GetLocalizedStringDatabase().GetType();if($T.Name -ne 'FsLocalizationStringDatabase'){throw 'string database'}
$fld=$T.GetField('loadedDatabase',[Reflection.BindingFlags]'NonPublic,Instance')
$cfgAdd=[Frosty.Core.Config].GetMethods()|?{$_.Name -eq 'Add'}|select -First 1;$st=$cfgAdd.GetParameters()[2].ParameterType
foreach($k in $tx.Keys){if($tx[$k].Count -ne 2 -or !$tx[$k][0] -or !$tx[$k][1]){throw "text $k"}}
$nl=0;$zh=0
foreach($p in $am.GetEbx('Localization/Localization').RootObject.LocalizedTexts){$en=$am.GetEbxEntry($p.External.FileGuid);$L="$($am.GetEbx($en.Name).RootObject.Language)" -replace '^LanguageFormat_',''
 foreach($sc in 0,1){[void]$cfgAdd.Invoke($null,@('Language',$L,[Enum]::ToObject($st,$sc),'bf1'))}
 $db=[Activator]::CreateInstance($T);$db.Initialize();if("$($fld.GetValue($db).RootObject.Name)" -ne $en.Name){throw "loc load $L"}
 $c=[int]($L -eq 'TraditionalChinese');$zh+=$c
 foreach($k in $tx.Keys){$v=$tx[$k][1-$c];[void]$db.AddString($k,$v);if($db.GetString($k) -ne $v){throw "loc $L $k"}}
 if(!$am.GetEbxEntry($en.Name).IsModified){throw "loc not modified $L"};$nl++}
foreach($sc in 0,1){[void]$cfgAdd.Invoke($null,@('Language','English',[Enum]::ToObject($st,$sc),'bf1'))}
[Frosty.Core.App]::Logger=$lg0
"names: $nl languages, $($tx.Count) strings";if($zh -ne 1 -or $nl -lt 10){throw 'loc languages'}
}
