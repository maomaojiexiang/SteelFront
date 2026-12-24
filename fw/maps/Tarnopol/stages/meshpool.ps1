
# Stock -1 = engine default 250000 KB; our tank types fill it and later ones stay on their lowest detail level (measured on Galicia and on Sinai). DICE sets this field on MP_ShovelTown the same way. It is a cap: only what is loaded is used.
$mpL=@($am.EnumerateEbx()|?{$_.Name -match '(?i)/levels/mp/([^/]+)/\1/description$' -or $_.Name -match '(?i)^levels/mp/([^/]+)/\1/description$'}|%{$_.Name}|sort)
if($mpL.Count -ne 26){throw "meshpool: maps $($mpL.Count)"}
if(@($mpL|?{$_ -eq 'Xpack2/Levels/MP/MP_Valley/MP_Valley/Description'}).Count -ne 1){throw 'meshpool: Galicia missing'}
foreach($mpN in $mpL){$mpX=$am.GetEbx($mpN);$mpC=@($mpX.Objects|?{$_.GetType().Name -eq 'MemoryLevelDescriptionComponent'})
 if($mpC.Count -ne 1){throw "meshpool: components $($mpC.Count) $mpN"}
 $mpP=$mpC[0].GetType().GetProperty('MeshStreamingPoolSize');$mpV=$mpP.GetValue($mpC[0]);$mpWas=$mpV.Default;$mpN0=@($mpX.Objects).Count
 if($mpWas -ne -1){throw "meshpool: unexpected stock value $mpWas $mpN"}
 $mpV.Default=800000;$mpP.SetValue($mpC[0],$mpV);$am.ModifyEbx($mpN,$mpX)
 $mpR=$am.GetEbx($mpN);$mpQ=@($mpR.Objects|?{$_.GetType().Name -eq 'MemoryLevelDescriptionComponent'})[0].MeshStreamingPoolSize.Default
 if($mpQ -ne 800000 -or @($mpR.Objects).Count -ne $mpN0){throw "meshpool: re-read $mpQ $mpN"}}
"meshpool: model pool -1 -> 800000 (KB) on $($mpL.Count) maps"
