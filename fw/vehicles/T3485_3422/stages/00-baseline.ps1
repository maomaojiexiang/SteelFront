# Use the shipped vehicle graph: the editable project differs at three property ports.
& {
 $m=[Frosty.Core.Mod.FrostyMod]::new("$StdRoot\T3485\v3422.fbmod")
 $r=@($m.Resources|Where-Object {$_.Name -eq $StdCfg.Asset -and "$($_.Type)" -eq 'Ebx'})
 if($r.Count -ne 1){throw 'baseline T3485'}
 $old=Read-ModEbx $m $r[0]
 $live=$am.GetEbx($StdCfg.Asset)
 if($old.FileGuid -ne $live.FileGuid -or $old.RootInstanceGuid -ne $live.RootInstanceGuid -or @($old.Objects).Count -ne 699){throw 'v3422 identity mismatch'}
 $am.ModifyEbx($StdCfg.Asset,$old)
 if($m -is [IDisposable]){$m.Dispose()}
}
