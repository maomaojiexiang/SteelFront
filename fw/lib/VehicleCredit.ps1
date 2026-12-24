function Assert-VehicleCredit($vehicleAsset,$categories,[string]$name){
 $expected=switch($name){
  'Tiger_E_Test' {'taHtA7V'}
  'Custom_IS2' {'taHtA7V'}
  'Custom_IVF1' {'taLaMark'}
  'Custom_IVJ' {'taLaMark'}
  'T3457_Test' {'taLaMark'}
  'T3485_Test' {'taLaMark'}
  default {return}
 }
 if(!$vehicleAsset -or !$categories){throw "$name missing vehicle or VehicleCategories in mod"}
 $id=$vehicleAsset.RootObject.Object.Internal.GetInstanceGuid().ExportedGuid
 if(!$id -or $id -eq [guid]::Empty){throw "$name missing vehicle instance GUID"}
 $rows=@($categories.Objects | Where-Object {$_ -is [FrostySdk.Ebx.StatsCategoryVehicleData]})
 $required=@{
  'a8ba3171-f4a2-c1dc-8ed2-79a6e90a850b'='taLtFT17'
  '8380afa2-cb04-6ff3-53df-2334f708d114'='taLaMark'
  'a4f1f038-4b30-4b81-3cf9-75f7f03bef39'='taHtA7V'
  '6b1f2c9e-3d47-4a8b-9e15-7c2d4f8a1b63'='taHtA7V'
 }
 if($required.ContainsKey("$id") -and $name -ne 'Tiger_E_Test'){throw "$name reused stock or Tiger GUID"}
 $required["$id"]=$expected
 foreach($key in $required.Keys){
  $found=@(foreach($row in $rows){foreach($member in $row.ObjectInstanceGuids){if($member -eq [guid]$key){"$($row.Code)"}}})
  if($found.Count -ne 1 -or $found[0] -ne $required[$key]){throw "$name GUID $key expected $($required[$key]), found [$found]"}
 }
 "verified $name $id -> $expected"
}
