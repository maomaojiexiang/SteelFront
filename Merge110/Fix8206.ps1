# v0.8206: fixes from the LAN test. Base = m5.fbmod (v0.8203), only read. Writes work8206\*.bin + changes.json for fuse8206.py
. "$PSScriptRoot\c110.ps1"
$out="$PSScriptRoot\work8206";$null=New-Item -ItemType Directory -Force $out;Get-ChildItem $out -File|Remove-Item
$PM=Open-Mod "$PSScriptRoot\m5.fbmod";$sha=[Security.Cryptography.SHA1]::Create();$rows=[Collections.Generic.List[object]]::new()
function Mod-Ebx($n){$n=$n.ToLower();if(!$PM.Ebx[$n]){throw "not in the mod: $n"};Read-ModEbx $PM.Rd $PM.Ebx[$n]}
function Row($type,$name,[byte[]]$b,$new){$c=[FrostySdk.Utils]::CompressFile($b);$back=([FrostySdk.IO.CasReader]::new([IO.MemoryStream]::new($c))).Read();if(![Atlas]::Same($back,$b)){throw "compression $name"};$f="$($rows.Count).bin";[IO.File]::WriteAllBytes("$out\$f",$c);$rows.Add([ordered]@{type=$type;name=$name;file=$f;size=$(if($type -eq 'Ebx'){$b.Length}else{0});new=$new;sha1=([BitConverter]::ToString($sha.ComputeHash($c)) -replace '-','').ToLower()})}
function Put($name,$a,$new){$c0=@($a.Objects).Count;$b=To-Bytes $a;$z=From-Bytes $b;if(@($z.Objects).Count -ne $c0 -or $z.FileGuid -ne $a.FileGuid){throw "$name lost objects"};Row 'Ebx' $name $b $new;$z}
function Near($a,$b){[Math]::Abs($a-$b) -lt 1e-3}
# ---- icon sheets (built by mk84.py)
$uv=Get-Content "$PSScriptRoot\s84\uv.json" -Raw|ConvertFrom-Json;$big=$am.GetEbxEntry('UI/Textures/UIVehicleIconsWin32')
# the big sheet has to be loaded wherever the small one is
$bs=@($am.GetEbxEntry('UI/Shared/TextureMappings/VehicleDeployTexturesTiny').Bundles|?{$big.Bundles -notcontains $_}|%{$am.GetBundleEntry($_).Name});"bundles with the small sheet but not the big one: $($bs.Count) $($bs -join ' ')"
foreach($at in $cfg.Atlases){$sh=$at.Asset.Split('/')[-1];$m=Mod-Ebx $at.Asset;$l=if($m.RootObject.Output){$m.RootObject.Output}else{$m.RootObject.Icons};$n=0
 foreach($q in $uv.$sh.PSObject.Properties){$ix=@(0..($l.Count-1)|?{"$($l[$_].Id)$($l[$_].Name)" -eq $q.Name});if($ix.Count -ne 1){throw "$sh $($q.Name) x$($ix.Count)"}
  $e=$l[$ix[0]];$v=$q.Value;$t=[Collections.Generic.List[object]]::new();if($e.Min){$t.Add(@($e,'Min','Max'))}else{foreach($s in $e.States){foreach($z in $s.TextureInfos){$t.Add(@($z,'MinUv','MaxUv'))}}}
  foreach($k in $t){$lo=$k[0].($k[1]);$hi=$k[0].($k[2]);$lo.x=[single]$v[0];$lo.y=[single]$v[1];$hi.x=[single]$v[2];$hi.y=[single]$v[3];$k[0].($k[1])=$lo;$k[0].($k[2])=$hi}
  if($v.Count -eq 5 -and $v[4] -eq 1){$w=$e.Texture;$old=@($big.Name,$w);$x=(Mod-Ebx 'ui/textures/uivehicleicons').RootObject.Output[0].Texture;if($x.External.FileGuid -ne $big.Guid){throw 'big sheet reference'};$e.Texture=$x}
  $l[$ix[0]]=$e;$n++}
 $z=Put $at.Asset $m $false;$zl=if($z.RootObject.Output){$z.RootObject.Output}else{$z.RootObject.Icons}
 foreach($q in $uv.$sh.PSObject.Properties){$e=@($zl|?{"$($_.Id)$($_.Name)" -eq $q.Name})[0];$u=if($e.Min){Get-Uv @($e,'Min','Max')}else{Get-Uv @($e.States[0].TextureInfos[0],'MinUv','MaxUv')};for($k=0;$k -lt 4;$k++){if([Math]::Abs($u[$k]-$q.Value[$k]) -gt 1e-6){throw "$sh $($q.Name) not kept"}};if($q.Value.Count -eq 5){$want=if($q.Value[4]){$big.Guid}else{$am.GetEbxEntry('UI/Shared/TextureMappings/VehicleDeployTexturesTinyWin32').Guid};if($e.Texture.External.FileGuid -ne $want){throw "$($q.Name) texture"}}}
 $d=[IO.File]::ReadAllBytes("$PSScriptRoot\s84\$sh.sheet");if($d.Length -ne (Stock-Chunk $at.Chunk).Length){throw "$sh size"};Row 'Chunk' $at.Chunk $d $false;"$sh icons $n"}
# ---- model memory limit on the six maps of the French DLC
foreach($n in 'Xpack1/Levels/MP_Fields/MP_Fields','Xpack1/Levels/MP_Graveyard/MP_Graveyard','Xpack1/Levels/MP_Underworld/MP_Underworld','Xpack1/Levels/MP_Verdun/MP_Verdun','Xpack1-3/Levels/MP_ShovelTown/MP_ShovelTown','Xpack1-3/Levels/MP_Trench/MP_Trench'){$n="$n/Description";if($PM.Ebx[$n.ToLower()]){throw "$n is in the mod"}
 $a=Stock $n;$c=@($a.Objects|?{$_.GetType().Name -eq 'MemoryLevelDescriptionComponent'});if($c.Count -ne 1){throw $n};$v=$c[0].MeshStreamingPoolSize;$was=$v.Default;if($was -notin -1,250000){throw "$n $was"};$v.Default=800000;$c[0].MeshStreamingPoolSize=$v
 $z=Put $n $a $true;if(@($z.Objects|?{$_.GetType().Name -eq 'MemoryLevelDescriptionComponent'})[0].MeshStreamingPoolSize.Default -ne 800000){throw "$n re-read"};"$n $was -> 800000"}
# ---- rear gunners: body .45 m down, .12 m towards the nose (the seat faces backwards)
# PowerShell cannot touch the seat type (two members differ only in case), so this part is C#
Add-Type -TypeDefinition @'
using System;using System.Collections;using System.Reflection;
public static class Seat{static object G(object o,string n){var p=o.GetType().GetProperty(n);return p==null?null:p.GetValue(o,null);}
 static float F(object v,string n){return Convert.ToSingle(G(v,n));}
 static object Rear(IEnumerable all){object hit=null;foreach(object o in all){var s=G(o,"SoldierOffset");if(s==null)continue;if(Math.Abs(F(s,"y"))>.9&&Math.Abs(F(s,"z"))>.4){if(hit!=null)throw new Exception("two rear seats");hit=o;}}if(hit==null)throw new Exception("no rear seat");return hit;}
 public static string Show(IEnumerable all){string r="";foreach(object o in all){var s=G(o,"SoldierOffset");if(s!=null)r+="["+F(s,"x")+","+F(s,"y")+","+F(s,"z")+" 1p "+G(o,"Show1pSoldierInEntry")+"] ";}return r;}
 public static void Move(IEnumerable all,float dy,float dz){var o=Rear(all);var p=o.GetType().GetProperty("SoldierOffset");var s=p.GetValue(o,null);var y=s.GetType().GetProperty("y");var z=s.GetType().GetProperty("z");y.SetValue(s,(float)Math.Round(F(s,"y")+dy,3),null);z.SetValue(s,(float)Math.Round(F(s,"z")+dz,3),null);p.SetValue(o,s,null);}}
'@
foreach($p in 'halberstadt_ju87/ju87g2','halberstadt_d5/ju87d5','halberstadt/il2m','bristol_f2b/il2n'){$n="gameplay/vehicles/$p";$a=Mod-Ebx $n;$w=[Seat]::Show($a.Objects);[Seat]::Move($a.Objects,-.45,-.12);$want=[Seat]::Show($a.Objects);$z=Put $n $a $false;$g=[Seat]::Show($z.Objects);if($g -ne $want -or $g -eq $w){throw "$p re-read $g"};"$p gunner $w -> $g"}
# ---- ZSU-37: third-person camera 1.2 m higher
$n='gameplay/vehicles/ger_a7v_zs37/custom_zsu37';$a=Mod-Ebx $n;$c=@($a.Objects|?{$q=$false;try{$q=$_.GetType().Name -eq 'CameraComponentData' -and !$_.IsFirstPerson}catch{};$q});if($c.Count -ne 1 -or !(Near $c[0].Transform.trans.y 1.3705)){throw 'zsu camera'}
$t=$c[0].Transform;$v=$t.trans;$v.y=[single]2.57;$t.trans=$v;$c[0].Transform=$t;$z=Put $n $a $false;$b=@($z.Objects|?{$q=$false;try{$q=$_.GetType().Name -eq 'CameraComponentData' -and !$_.IsFirstPerson}catch{};$q})[0];if(!(Near $b.Transform.trans.y 2.57)){throw 'zsu re-read'};'zsu camera 1.37 -> 2.57'
# ---- Galicia, sector change: damage kind 8d (1 on tanks and light tanks, 0 on the Maus); the strips stay as they are
$GAL='xpack2/levels/mp/mp_valley/breakthrough0';
foreach($q in 'layer4_breakthrough0_sector2','layer5_breakthrough0_sector3','layer6_breakthrough0_sector4'){$n="$GAL/$q";$a=Mod-Ebx $n;$d=@($a.Objects|?{$q9=$false;try{$q9=$_.GetType().Name -eq 'DamageAreaTriggerEntityData' -and $_.DamagePerSecond -eq 1000000}catch{};$q9});if($d.Count -ne 1){throw "$q area"}
 if([uint32]$d[0].DamageMaterial.Packed -ne 0x8000){throw 'area material'};$mp=$d[0].DamageMaterial;$mp.Packed=[Convert]::ChangeType([Convert]::ToUInt32('8d008000',16),$mp.Packed.GetType());$d[0].DamageMaterial=$mp;$mv=0
 $z=Put $n $a $false;$b=@($z.Objects|?{$q9=$false;try{$q9=$_.GetType().Name -eq 'DamageAreaTriggerEntityData' -and $_.DamagePerSecond -eq 1000000}catch{};$q9})[0];if([Convert]::ToUInt32("$([uint32]$b.DamageMaterial.Packed)") -ne [Convert]::ToUInt32('8d008000',16)){throw 'area re-read'};"$q material 8d, shape untouched"}
$PM.St.Close();,$rows.ToArray()|ConvertTo-Json -Depth 4|Set-Content "$out\changes.json" -Encoding UTF8;"READY $($rows.Count)"
