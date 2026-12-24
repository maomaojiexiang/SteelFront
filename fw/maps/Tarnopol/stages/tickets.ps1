# (0.8059) attacker reinforcements per battalion (wave): Galicia overrides Breakthrough_Layout's 200 with 100 through BREAKTHROUGH0 interface field 0xe9b9be43
# (that field feeds layer0 Breakthrough_Layout field 0xff2a2b33); (0.8127) final = 150 per wave x 2 waves; -TestWave = 50 so the behemoth comes quickly
$tkN='Xpack2/Levels/MP/MP_Valley/BREAKTHROUGH0';$tkWant=$(if($TestWave){50}else{150})
$tk=$am.GetEbx($tkN);$tkI=$tk.RootObject.Interface.Internal;$tkF=$null
foreach($f in $tkI.Fields){if("$($f.Name)" -eq '0xe9b9be43'){$tkF=$f}}
if(-not $tkF){throw 'tickets: field 0xe9b9be43 not found'}
if("$($tkF.Value)" -ne 'Int32 100' -and "$($tkF.Value)" -ne "Int32 $tkWant"){throw "tickets: unexpected value $($tkF.Value)"}
$tkF.Value=[FrostySdk.Ebx.CString]::new("Int32 $tkWant");$tk.Update();$am.ModifyEbx($tkN,$tk)
$tkC=$null;foreach($f in $am.GetEbx($tkN).RootObject.Interface.Internal.Fields){if("$($f.Name)" -eq '0xe9b9be43'){$tkC="$($f.Value)"}}
if($tkC -ne "Int32 $tkWant"){throw "tickets: re-read $tkC"}
"tickets: attacker reinforcements per wave 100 -> $tkWant (re-read $tkC)"
