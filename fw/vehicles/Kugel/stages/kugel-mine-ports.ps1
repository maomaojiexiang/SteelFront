# Final world metres relative to the hull origin. Stage 70 scales Transform but not multiplier In1.
# Eight outlets clear the hull. Flat, stationary estimate only, before bounce/occlusion.
function Get-IvjMinePorts {
 $height=1.45
 $rise=0.85
 $flight=($rise+[Math]::Sqrt($rise*$rise+2*9.81*$height))/9.81
 $centerZ=(3.08-2.31)/2
 foreach($i in 0..7){
  $yaw=$i*[Math]::PI/4
  $dx=[Math]::Sin($yaw);$dz=[Math]::Cos($yaw)
  $diagonal=($i%2 -eq 1)
  # Keep side landings close to the tracks.
  $distance=1.46
  if($diagonal){$distance=1.74}
  elseif($i -eq 2 -or $i -eq 6){$distance=1.38}
  $horizontal=$distance/$flight
  $speed=[Math]::Sqrt($horizontal*$horizontal+$rise*$rise)
  $sin=$rise/$speed;$cos=$horizontal/$speed
  $x=0.0;$z=$centerZ
  if($diagonal){
   $x=[Math]::Sign($dx)*1.50
   $z+=[Math]::Sign($dz)*1.60
  }elseif($i -eq 0){$z=3.12}
  elseif($i -eq 4){$z=-2.35}
  else{$x=[Math]::Sign($dx)*1.50}
  [pscustomobject]@{
   speed=$speed
   trans=@{x=$x;y=$height;z=$z}
   right=@{x=$dz;y=0;z=-$dx}
   up=@{x=-$dx*$sin;y=$cos;z=-$dz*$sin}
   forward=@{x=$dx*$cos;y=$sin;z=$dz*$cos}
  }
 }
}
