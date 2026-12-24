# writes the logic of the two weapon bar widgets of some fbmods as text for hudsim.py
param([Parameter(Mandatory=$true)][string]$Out,[Parameter(Mandatory=$true)][string]$Files)
$ErrorActionPreference='Stop';$PkDir=$PSScriptRoot;$StdRoot=Split-Path (Split-Path $PkDir -Parent) -Parent;$StdGameDir="$env:STEEL_BF1";$StdLatin1=$true
. "$StdRoot\fw\lib\Bootstrap.ps1"|Out-Null;. "$StdRoot\fw\lib\BaseMods.ps1"
$rows=[Collections.Generic.List[string]]::new();$W='ui/ingame/hud/widgets/vehiclestatusinfowidget','ui/ingame/hud/widgets/vehicleinventorylayoutwidget'
function Dump($tag,$n,$a){$rows.Add("G`t$tag`t$($n.Split('/')[-1])");$ids=@{};$i=0;foreach($o in $a.Objects){$ids[[Runtime.CompilerServices.RuntimeHelpers]::GetHashCode($o)]=$i
  $t=$o.GetType().Name;$x='';if($t -eq 'MathEntityData'){$x=(@($o.Assembly.Instructions|%{"$("$($_.Code)".Replace('MathOpCode_','')),$($_.Result),$([int]$_.Param1),$([int]$_.Param2)"}) -join ';')+'|'+(@($o.Assembly.FunctionCalls|%{@($_.Parameters|%{"$_"}) -join ','}) -join ';')}
  elseif($t -eq 'InterfaceDescriptorData'){$x=@($o.Fields|%{"$([int]$_.Id)=$($_.Value)"}) -join ';'}elseif($t -match 'Conditional'){$x="$($o.ValueIfTrue)|$($o.ValueIfFalse)"}
  $nm=if($o.PSObject.Properties['WeaponCategory']){"$($o.WeaponCategory)"}elseif($o.PSObject.Properties['InstanceName']){"$($o.InstanceName)"}else{''};$rows.Add("N`t$i`t$t`t$nm`t$x");$i++}
 foreach($q in $a.RootObject.PropertyConnections){$s=if($q.Source.Internal){$ids[[Runtime.CompilerServices.RuntimeHelpers]::GetHashCode($q.Source.Internal)]}else{-1};$d=if($q.Target.Internal){$ids[[Runtime.CompilerServices.RuntimeHelpers]::GetHashCode($q.Target.Internal)]}else{-1};$rows.Add("L`t$s`t$([int]$q.SourceFieldId)`t$d`t$([int]$q.TargetFieldId)")}}
foreach($n in $W){Dump 'stock' $n $am.GetEbx($n)}
foreach($p in $Files -split ','){$tag,$f=$p.Split('=');$st=[IO.File]::OpenRead($f);$rd=[Frosty.Core.IO.FrostyModReader]::new($st);$null=$rd.ReadModDetails();foreach($x in $rd.ReadResources()){if($x.IsModified -and "$($x.Type)" -eq 'Ebx' -and $W -contains $x.Name){Dump $tag $x.Name (Read-ModEbx $rd $x)}};$st.Close()}
[IO.File]::WriteAllLines($Out,$rows)
