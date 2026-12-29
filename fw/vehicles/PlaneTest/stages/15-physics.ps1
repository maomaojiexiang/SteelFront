# own collision: hit shapes and solid body in the shape of the Ju 87 (made by phys.py from the stock file, same size)
$phO='Gameplay/Vehicles/GER_Halberstadt_CLII/GER_Halberstadt_CLII_Physics_Win32';$phN='Gameplay/Vehicles/Custom_PlaneTest/Ju87_Physics_Win32'
$phA=Copy-Ebx $phO $phN;$phR=$am.GetResEntry($phO);$phB=[IO.File]::ReadAllBytes("$dir\converted\collision.hkres")
if($phB.Length -ne 196508 -or $phB.Length -ne $am.GetRes($phR).Length){throw 'collision size'}
$phZ=$am.AddRes($phN.ToLowerInvariant(),[FrostySdk.Managers.ResourceType]$phR.ResType,$phR.ResMeta,$phB,[int[]]@($bid))
$phA.RootObject.Resource=[FrostySdk.Ebx.ResourceRef]::new($phZ.ResRid);$null=Add-NewAsset $phA @($bid)
"collision $($phB.Length) bytes"
