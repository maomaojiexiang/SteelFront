# Work from the last tested collision and crew setup. Never overwrite the source.
& {
 if($StdTag -eq '3422' -or $proj.ModSettings.Version -ne '0.3422'){throw 'Expected v3422 as input only'}
 if((Get-FileHash "$StdRoot\ref\v86.fbmod").Hash -ne 'ADA4DCE56BB4BFFA9831448AF8E0EE64AD29AC043DA0B6D96C2F0D2323FF57DB'){throw 'Wrong Tiger base'}
 $path='Gameplay/Vehicles/Custom_T3485/'
 $gun=$am.GetEbx($path+'ZiS53_HE_Firing')
 $alt=$am.GetEbx($path+'ZiS53_AP_Firing')
 $shell=$am.GetEbx($path+'T3485_Shrapnel_Shell')
 function Get-SingleShellObject($asset,[type]$kind){
  $items=@($asset.Objects | Where-Object {$_ -is $kind})
  if($items.Count -ne 1){throw "Expected one $kind in $($asset.FileGuid)"}
  return $items[0]
 }
 $one=Get-SingleShellObject $gun ([FrostySdk.Ebx.FiringFunctionData])
 $five=Get-SingleShellObject $alt ([FrostySdk.Ebx.FiringFunctionData])
 if($five.Shot.ProjectileData.External.FileGuid -ne $shell.FileGuid){throw 'Wrong slot 5 projectile'}
 foreach($f in $one,$five){
  if($f.Ammo.MagazineCapacity -ne 6 -or $f.Ammo.AutoReplenishDelay -ne 3 -or $f.FireLogic.ReloadInfoArray[0].ReloadTime -ne 5){throw 'Shared rack settings'}
 }
 $forward=0
 $reverse=0
 foreach($c in $am.GetEbx($StdCfg.Asset).RootObject.EventConnections){
  if($c.TargetEvent.Id -ne 1222033723){continue}
  $a=$c.Source.Internal.WeaponFiring.External.FileGuid
  $b=$c.Target.Internal.WeaponFiring.External.FileGuid
  if($a -eq $gun.FileGuid -and $b -eq $alt.FileGuid){$forward++}
  if($b -eq $gun.FileGuid -and $a -eq $alt.FileGuid){$reverse++}
 }
 if($forward -ne 1 -or $reverse -ne 1){throw 'Shared rack wiring'}
 $bullet=Get-SingleShellObject $gun ([FrostySdk.Ebx.BulletEntityData])
 $donor=$am.GetEbx('Gameplay/Vehicles/common/WeaponData/MarkV/GBR_MarkV_Sponson_Firing_AT')
 $at=Get-SingleShellObject $donor ([FrostySdk.Ebx.BulletEntityData])
 $burst=Get-SingleShellObject $shell ([FrostySdk.Ebx.VeniceExplosionEntityData])
 $he=$bullet.Explosion.Internal
 if($he.BlastDamage -ne 125 -or $he.InnerBlastRadius -ne 2 -or $he.BlastRadius -ne 5.5 -or $he.MaterialPair.Packed -ne 2216787968){throw 'Primary HE splash'}
 if($burst.BlastRadius -ne 6 -or $at.MaterialPair.Packed -ne 1007714304){throw 'Shell baseline'}
 $one.Shot.InitialSpeed.z=330
 $bullet.MaterialPair=$at.MaterialPair
 $bullet.StartDamage=290
 $bullet.EndDamage=290
 $burst.BlastDamage=80
 $burst.InnerBlastRadius=3
 $am.ModifyEbx($path+'ZiS53_HE_Firing',$gun)
 $am.ModifyEbx($path+'T3485_Shrapnel_Shell',$shell)
 "T3485: shared rack 6, reload 5, delay 3. Primary speed $($one.Shot.InitialSpeed.z), damage $($bullet.StartDamage), splash $($he.BlastDamage). Shrapnel $($burst.BlastDamage) at $($burst.InnerBlastRadius)m."
}
