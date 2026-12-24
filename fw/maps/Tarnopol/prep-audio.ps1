
# Output Tarnopol\audio\*.pcm (little endian) + durations.txt. Source files are only read.
$ErrorActionPreference='Stop'
$root=Split-Path (Split-Path (Split-Path $PSScriptRoot -Parent) -Parent) -Parent
$src="$root\tts-final";$out="$root\Tarnopol\audio";New-Item -ItemType Directory -Force $out|Out-Null
$ff='ffmpeg'
$norm='loudnorm=I=-16:TP=-1.5:LRA=11'
function Run($a){& $ff -hide_banner -loglevel error -y @a;if($LASTEXITCODE){throw "ffmpeg $a"}}
Run @('-i',"$src\01_tarnopol_1944_spring_intro_en.wav",'-af',$norm,'-ar','48000','-ac','1','-f','s16le',"$out\intro.pcm")
Run @('-i',"$src\02_tarnopol_1944_victory_ending_en.wav",'-af',$norm,'-ar','48000','-ac','1','-f','s16le',"$out\german_victory.pcm")
Run @('-i',"$src\03_tarnopol_1944_soviet_victory_ending_en.wav",'-af',$norm,'-ar','48000','-ac','1','-f','s16le',"$out\soviet_victory.pcm")
# soldier monologues: three lines each, 0.7 s silence between, levelled per line; Soviet set sped up 6% to fit the 38 s loading movie
function Mono($files,$name,$tempo){
 $a=@();foreach($f in $files){$a+='-i';$a+="$src\$f"}
 $fc='';$i=0;foreach($f in $files){$fc+="[$i]$norm,aresample=48000,aformat=channel_layouts=mono,apad=pad_dur=0.7[a$i];";$i++}
 $fc+=(0..($files.Count-1)|%{"[a$_]"}) -join '';$fc+="concat=n=$($files.Count):v=0:a=1"
 if($tempo -ne 1){$fc+=",atempo=$tempo"};$fc+=',adelay=1400:all=1[o]'
 Run ($a+@('-filter_complex',$fc,'-map','[o]','-ar','48000','-ac','1','-f','s16le',"$out\$name.pcm"))
}
Mono @('04_de_soldier_01_discouraged.wav','05_de_soldier_02_skeptical.wav','06_de_tank_commander_veteran.wav') 'loading_german' 1
Mono @('07_ru_soldier_01_veteran_upbeat.wav','08_ru_soldier_02_young_resolute.wav','09_ru_commissar_battle_cry.wav') 'loading_soviet' 1
# line lengths after levelling, for the subtitle timing (seconds, before tempo)
$d=@();foreach($f in '04_de_soldier_01_discouraged','05_de_soldier_02_skeptical','06_de_tank_commander_veteran','07_ru_soldier_01_veteran_upbeat','08_ru_soldier_02_young_resolute','09_ru_commissar_battle_cry'){
 $p=& 'ffprobe' -v error -show_entries format=duration -of csv=p=0 "$src\$f.wav";$d+="$f`t$p"}
foreach($f in Get-ChildItem $out -Filter *.pcm){$d+="$($f.BaseName).pcm`t$([math]::Round($f.Length/96000,3))"}
$d|Set-Content "$out\durations.txt";$d
