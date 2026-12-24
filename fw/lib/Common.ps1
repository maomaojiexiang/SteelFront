# generic helpers for any vehicle: references, asset copies, new assets, Frosty name hash
function New-Ref($eb){
 $r=[FrostySdk.IO.EbxImportReference]::new()
 $r.FileGuid=$eb.FileGuid;$r.ClassGuid=$eb.RootInstanceGuid
 return [FrostySdk.Ebx.PointerRef]::new($r)
}
function Copy-Ebx($from,$to){
 $copy=$am.GetEbx($from)
 $copy.SetFileGuid([guid]::NewGuid())
 $copy.RootObject.SetInstanceGuid([FrostySdk.Ebx.AssetClassGuid]::new([guid]::NewGuid(),0))
 $copy.RootObject.Name=$to
 return $copy
}
function Add-NewAsset($eb,$ids){
 $eb.Update()
 $n=$eb.RootObject.Name.ToString()
 $exp=@($eb.Objects).Count
 $null=$am.AddEbx($n,$eb,[int[]]$ids)
 $chk=@($am.GetEbx($n).Objects).Count
 if($chk -ne $exp){throw "Add-NewAsset $n dropped objects: expected $exp got $chk"}
}
function Get-Hash32([string]$str){
 [long]$hash=5381
 foreach($ch in $str.ToLowerInvariant().ToCharArray()){$hash=(($hash*33) -bxor [int]$ch) -band 4294967295L}
 return [uint32]$hash
}
