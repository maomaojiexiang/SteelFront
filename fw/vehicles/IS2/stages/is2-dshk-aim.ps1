# higher elevation while the roof gun is selected: a second limit above the stock one, below the 50 degree arc
& {
 function Hx([uint32]$u){[BitConverter]::ToInt32([BitConverter]::GetBytes($u),0)}
 $ro=$aim.RootObject;$i9=$ro.Interface.Internal;$pq=$ro.PropertyConnections;$lq=$ro.LinkConnections
 $src=$am.GetEbx($an);if([object]::ReferenceEquals($src.RootObject,$ro)){throw 'shared aim prefab'}
 $c=@($aim.Objects|?{$_ -is [FrostySdk.Ebx.AimingConstraintEntityData] -and $_.AimingConstraints.MinYaw -eq -180});if($c.Count -ne 1){throw 'aim limit'};$c=$c[0]
 $t=@($src.Objects|?{$_ -is [FrostySdk.Ebx.AimingConstraintEntityData] -and $_.AimingConstraints.MinYaw -eq -180})[0]
 $ta=@($src.Objects|?{$_ -is [FrostySdk.Ebx.AndEntityData] -and $_.InputCount -eq 2})[0];if(!$t -or !$ta){throw 'aim limit donor'}
 $t.ConstraintPriority=15;$t.AimingConstraints.MinPitch=-20;$t.AimingConstraints.MaxPitch=60;$t.Flags=[uint32]($t.Flags+7919)
 $ta.Realm='Realm_Client';$ta.Flags=[uint32](($ta.Flags -band 0x1ffffff)-7919+4*0x2000000)
 foreach($o in $t,$ta){$o.SetInstanceGuid([FrostySdk.Ebx.AssetClassGuid]::new([guid]::NewGuid(),-1));$aim.AddObject($o,$false);$ro.Objects.Add([FrostySdk.Ebx.PointerRef]::new([object]$o))}
 $id=Get-Id32 'IS2RoofGun'
 $f=@($src.RootObject.Interface.Internal.Fields|?{[int]$_.Id -eq (Hx 0x4b0a9656L)});if($f.Count -ne 1){throw 'aim field'};$f=$f[0];$f.Id=$id;$i9.Fields.Add($f)
 $en=@($pq|?{[object]::ReferenceEquals($_.Target.Internal,$c) -and $_.TargetFieldId -eq 2662400});if($en.Count -ne 1 -or $en[0].Flags -ne 2){throw 'aim enable'};$en=$en[0]
 $sp=@($src.RootObject.PropertyConnections|?{$_.Flags -eq 2});$k=0
 foreach($w in @($en.Source.Internal,$en.SourceFieldId,$ta,(Hx 0x0b87d373L)),@($i9,$id,$ta,(Hx 0x0b87d370L)),@($ta,(Hx 0x0b87df4bL),$t,2662400)){
  $q=$sp[$k++];$q.Source=[FrostySdk.Ebx.PointerRef]::new([object]$w[0]);$q.Target=[FrostySdk.Ebx.PointerRef]::new([object]$w[2]);$q.SourceFieldId=$w[1];$q.TargetFieldId=$w[3];$q.SourceField='0x{0:x8}' -f $w[1];$q.TargetField='0x{0:x8}' -f $w[3];$pq.Add($q)}
 $l=@($lq|?{[object]::ReferenceEquals($_.Source.Internal,$c)});if($l.Count -ne 1){throw 'aim limit link'}
 $z=@($src.RootObject.LinkConnections)[0];$z.Source=[FrostySdk.Ebx.PointerRef]::new([object]$t);$z.Target=$l[0].Target;foreach($n in 'SourceFieldId','TargetFieldId','SourceField','TargetField'){$z.$n=$l[0].$n};$lq.Add($z)
 'aim: roof gun elevation -20..60'
}
