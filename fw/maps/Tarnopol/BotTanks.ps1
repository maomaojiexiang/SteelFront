# Lets the bots of BF1BOT v0.5.1 deploy our tanks: rewrites the bot's table of six deployable vehicles in the memory of the running server.
# No file is changed; closing the server undoes it. Refuses when the table is not exactly the expected one (other bot version).
# Row = {item id, kind bit, folder in the loadout asset, crew loadout 1, crew loadout 2}. Kinds 16/32 only: 1, 8 and 64 have built-in fallbacks to stock vehicles.
param([ValidateSet('Test','All','Check')][string]$Set='Check')
$ErrorActionPreference='Stop'
Add-Type @'
using System;using System.Text;using System.Runtime.InteropServices;
public static class BtMem{
 [DllImport("kernel32",SetLastError=true)]public static extern IntPtr OpenProcess(uint a,bool b,int p);
 [DllImport("kernel32")]public static extern bool CloseHandle(IntPtr h);
 [DllImport("kernel32",SetLastError=true)]static extern bool ReadProcessMemory(IntPtr h,IntPtr a,byte[] b,IntPtr n,out IntPtr r);
 [DllImport("kernel32",SetLastError=true)]static extern bool WriteProcessMemory(IntPtr h,IntPtr a,byte[] b,IntPtr n,out IntPtr r);
 [DllImport("kernel32",SetLastError=true)]static extern IntPtr VirtualAllocEx(IntPtr h,IntPtr a,IntPtr n,uint t,uint p);
 public static byte[] Read(IntPtr h,long a,int n){var b=new byte[n];IntPtr r;if(!ReadProcessMemory(h,(IntPtr)a,b,(IntPtr)n,out r)||(int)r!=n)throw new Exception("read "+a.ToString("x"));return b;}
 public static void Write(IntPtr h,long a,byte[] b){IntPtr r;if(!WriteProcessMemory(h,(IntPtr)a,b,(IntPtr)b.Length,out r)||(int)r!=b.Length)throw new Exception("write "+a.ToString("x"));}
 public static long Alloc(IntPtr h,int n){var p=VirtualAllocEx(h,IntPtr.Zero,(IntPtr)n,0x3000,4);if(p==IntPtr.Zero)throw new Exception("alloc");return (long)p;}
 public static string Str(IntPtr h,long a){if(a==0)return "";var b=Read(h,a,64);int n=Array.IndexOf(b,(byte)0);return Encoding.ASCII.GetString(b,0,n<0?64:n);}
}
'@
$rva=0x7d94bf0
$stock='assaulttank|8|/FRA_Saint-Chamond/|U_FRA_StChamond_Package_Standoff|','heavytank|16|/GER_A7V/|U_GER_A7V_Package_Breakthrough|U_GER_A7V_Package_Assault','landship|32|/GBR_MarkV/|U_GBR_MarkV_Package_SquadSupport|U_GBR_MarkV_Package_AntiTank','lighttank|1|/FRA_Renault-FT17/|U_FRA_FT_Package_37mm|','assaulttruck|64|/RU_PutilovGarford/|U_RU_PutilovGarford_Package_AssaultGun|','armoredtruck|2|/GBR_PierceArrow_ArmoredCar/|U_GBR_PierceArrow_Package_Mortar|'
$ours=@{IVJ='ivj|16|/Custom_IVJ/|U_IVJ_Package_J|U_IVJ_Package_JB';IVF1='ivf1|32|/Custom_IVF1/|U_IVF1_Package_F1|U_IVF1_Package_F1B';Tiger='tigere|16|/Custom_Tiger_E/|U_TigerE_Package_88|U_TigerE_Package_88B';T3485='t3485|16|/Custom_T3485/|U_T3485_Package_88|U_T3485_Package_88B';T3457='t3457|32|/Custom_T3457/|U_T3457_Package_57|U_T3457_Package_57B'}
$want=switch($Set){'Test'{@{1=$ours.IVJ}}'All'{@{0=$ours.IVF1;1=$ours.Tiger;2=$ours.T3485;3=$ours.IVJ;4=$ours.T3457}}default{@{}}}
# the server runs the bots; without a server the game itself does, unless it only joined somebody
$p=@(Get-CimInstance Win32_Process -Filter "Name='bf1_no_drm.exe'");$t=@($p|?{$_.CommandLine -match '\s-server(\s|$)'});if(!$t.Count){$t=@($p|?{$_.CommandLine -notmatch '-Client\.ServerIp'})}
if($t.Count -ne 1){throw 'no running server (or game) found'}
if($t[0].CommandLine -notmatch 'TigerTest_\d+_\d+'){throw 'it does not run one of our packs'}
$m=@((Get-Process -Id $t[0].ProcessId).Modules|?{$_.FileName -like "$env:STEEL_GAME\dinput8.dll"});if($m.Count -ne 1){throw 'bot program not found in the process'}
$access=if($Set -eq 'Check'){0x410}else{0x438};$h=[BtMem]::OpenProcess($access,$false,$t[0].ProcessId);if($h -eq [IntPtr]::Zero){throw 'cannot open the process'}
function Row($i){$b=[BtMem]::Read($h,$at+40*$i,40);$q=0..4|%{[BitConverter]::ToInt64($b,8*$_)};@([BtMem]::Str($h,$q[0]),$q[1],[BtMem]::Str($h,$q[2]),[BtMem]::Str($h,$q[3]),[BtMem]::Str($h,$q[4])) -join '|'}
try{
 $at=[long]$m[0].BaseAddress+$rva;$known=@($stock)+@($ours.Values)
 $now=0..5|%{Row $_};foreach($i in 0..5){if($known -notcontains $now[$i]){throw "row ${i}: unexpected table, nothing written"}}
 if($Set -ne 'Check'){
  $goal=0..5|%{if($want.ContainsKey($_)){$want[$_]}else{$stock[$_]}}
  if(@(0..5|?{$now[$_] -ne $goal[$_] -and $now[$_] -ne $stock[$_]}).Count){throw 'already changed with another set: restart the server first'}
  foreach($i in $want.Keys){if($now[$i] -eq $goal[$i]){continue}
   $f=$goal[$i].Split('|');$mem=New-Object byte[] 512;$base=[BtMem]::Alloc($h,512);$ptr=@(0L,[long]$f[1],0L,0L,0L);$o=0
   foreach($k in 0,2,3,4){if($f[$k]){$s=[Text.Encoding]::ASCII.GetBytes($f[$k]);[Array]::Copy($s,0,$mem,$o,$s.Length);$ptr[$k]=$base+$o;$o+=$s.Length+8}}
   [BtMem]::Write($h,$base,$mem);$b=[byte[]]@($ptr|%{[BitConverter]::GetBytes([long]$_)});[BtMem]::Write($h,$at+40*$i,$b)
   if((Row $i) -ne $goal[$i]){throw "row $i was not written correctly"}}}
 "process $($t[0].ProcessId) ($(if($t[0].CommandLine -match '\s-server(\s|$)'){'server'}else{'game'})), $([regex]::Match($t[0].CommandLine,'TigerTest_\d+_\d+').Value)"
 0..5|%{"  $(Row $_)"};if($Set -ne 'Check'){'OK'}
}finally{[void][BtMem]::CloseHandle($h)}
