$ErrorActionPreference='Stop'
$r="$env:STEEL_ROOT";$f="$r\Tools\FrostyEditor\FrostyEditor";$w='C:\Windows\Microsoft.NET\Framework64\v4.0.30319';$o="$r\fw\maps\Tarnopol\packer"
$refs=@('mscorlib','System','System.Core','Microsoft.CSharp','System.Xaml')|%{"$w\$_.dll"};$refs+=@('PresentationCore','PresentationFramework','WindowsBase')|%{"$w\WPF\$_.dll"}
$refs+=@('FrostySdk','FrostyCore','FrostyControls','FrostyHash')|%{"$f\$_.dll"};$refs+="$f\ThirdParty\Newtonsoft.Json.dll"
$n="$w\netstandard.dll";if(Test-Path $n){$refs+=$n}
$a=@('/noconfig','/nostdlib','/target:library','/unsafe','/optimize','/nologo','/warn:0','/langversion:latest',"/out:$o\Offline.dll")+($refs|%{"/r:$_"})+(Get-ChildItem "$o\*.cs"|%{$_.FullName})
& 'C:\Program Files\dotnet\dotnet.exe' 'C:\Program Files\dotnet\sdk\10.0.301\Roslyn\bincore\csc.dll' $a 2>&1|select -First 25|%{"$_"}
"exit $LASTEXITCODE $((Get-Item "$o\Offline.dll" -EA SilentlyContinue).Length)"

