#requires -Version 7.4
param([switch]$CheckOnly,[string]$GamePath)
Set-StrictMode -Version Latest
$ErrorActionPreference='Stop'
$root=$PSScriptRoot
$save='ER_Cuphead_Portable.sl2'
$guard=[Threading.Mutex]::new($false,'Local\CupheadPreMargitSaveReset')
$owned=$false
$locks=@{}
$hashes=@{}
$loader=$null
$sessionFile=$null
$audio=$null
function Start-HiddenHelper([string]$File,[string[]]$Arguments){
 $p=[Diagnostics.ProcessStartInfo]::new($File)
 $p.UseShellExecute=$false
 $p.CreateNoWindow=$true
 $p.WorkingDirectory=$root
 foreach($a in $Arguments){$p.ArgumentList.Add($a)}
 [Diagnostics.Process]::Start($p)
}
function Get-AccountNumber {
 $user=Get-ItemPropertyValue -LiteralPath 'HKCU:\Software\Valve\Steam\ActiveProcess' -Name ActiveUser
 $num=[int64]$user -band 4294967295L
 if(!$num){throw 'Sign in to Steam first.'}
 return [string](76561197960265728L+$num)
}
try {
 try {$owned=$guard.WaitOne(0)} catch [Threading.AbandonedMutexException] {$owned=$true}
 if(!$owned -or (Get-Process eldenring,start_protected_game -ErrorAction SilentlyContinue)){throw 'Close Elden Ring and other launchers first.'}
 if($root -notmatch "^[A-Za-z]:\\[A-Za-z0-9 _().\\-]+$" -or $root.Length -gt 110){throw 'Extract to a short English path, e.g. D:\Mods\Cuphead77'}
 if(!$GamePath){$GamePath=([IO.File]::ReadAllText("$root\GamePath.txt")).Trim().Trim('"')}
 if(!$GamePath -or ![IO.Path]::IsPathFullyQualified($GamePath)){throw 'Edit GamePath.txt with the full Game directory containing eldenring.exe.'}
 $game=[IO.Path]::GetFullPath($GamePath).TrimEnd('\')
 if($root.StartsWith($game+'\',[StringComparison]::OrdinalIgnoreCase) -or $game -eq $root){throw 'Extract outside the Game folder.'}
 $exe="$game\eldenring.exe"
 $m=Get-Content -LiteralPath "$root\package.json" -Raw | ConvertFrom-Json
 if((Get-Item -LiteralPath $exe).VersionInfo.FileVersion -ne '2.7.2.0' -or (Get-FileHash -LiteralPath $exe).Hash -ne $m.game -or (Get-FileHash -LiteralPath "$game\regulation.bin").Hash -ne $m.regulation){throw 'Unsupported game version or modified files. No game launched.'}
 foreach($n in 'dinput8.dll','dxgi.dll','winmm.dll','version.dll'){if(Test-Path -LiteralPath "$game\$n"){throw "Unexpected local loader: $n"}}
 $allowed=@{}
 foreach($f in $m.files){
  $path=[IO.Path]::GetFullPath("$root\$($f.path)")
  if(!$path.StartsWith($root+'\') -or $allowed.ContainsKey($path) -or (Get-FileHash -LiteralPath $path).Hash -ne $f.sha256){throw "Invalid file: $path"}
  $allowed[$path]=1
 }
 . "$root\SaveIO.ps1"
 Assert-CupheadNoLinks $root
 foreach($p in $allowed.Keys){Assert-CupheadNoLinks $p}
 $script="$root\mod\action\script\c0000.hks"
 foreach($file in Get-ChildItem -LiteralPath "$root\mod" -File -Force -Recurse){
  if(!$allowed.ContainsKey($file.FullName) -and $file.FullName -ne $script){throw "Unexpected mod file: $file"}
 }
 $id=Get-AccountNumber
 $account=Join-Path $env:APPDATA "EldenRing\$id"
 Assert-CupheadNoLinks $account
 foreach($n in 'ER0000.sl2','ER0000.sl2.bak'){
  if(!(Test-Path -LiteralPath "$account\$n")){throw 'Start vanilla once, create a character and quit normally to establish both saves.'}
 }
 foreach($file in Get-ChildItem -LiteralPath $account -Filter '*.sl2*' -File -Force){
  Assert-CupheadNoLinks $file.FullName
  if($file.Name -in $save,"$save.bak"){continue}
  $locks[$file.Name]=[IO.File]::Open($file.FullName,'Open','Read','Read')
  $hashes[$file.Name]=(Get-FileHash -LiteralPath $file.FullName).Hash
 }
 if(!$locks.ContainsKey('ER0000.sl2') -or !$locks.ContainsKey('ER0000.sl2.bak')){throw 'Missing save protection.'}
 $seed=New-EmptyContainer (Read-CupheadStream $locks['ER0000.sl2']) $id
 $hks=[IO.File]::ReadAllText("$root\support\controller.txt").Replace('@ROOT@',$root.Replace('\','/'))
 if($CheckOnly){
  if((Test-Path -LiteralPath "$account\$save.bak") -and !(Test-Path -LiteralPath "$account\$save")){throw 'Orphaned backup.'}
  foreach($n in $save,"$save.bak"){if(Test-Path -LiteralPath "$account\$n"){Assert-Container ([IO.File]::ReadAllBytes("$account\$n")) $id}}
  Write-Host "OK v$($m.version) | $($allowed.Count) files | Steam account verified | offline | no save writes"
  return
 }
 if(!(Get-Process steam -ErrorAction SilentlyContinue)){throw 'Sign in to Steam.'}
 $backup=Join-Path $env:LOCALAPPDATA "CupheadER\Backups\$id"
 [void][IO.Directory]::CreateDirectory($backup)
 Assert-CupheadNoLinks $backup
 foreach($n in 'ER0000.sl2','ER0000.sl2.bak',$save,"$save.bak"){
  $src="$account\$n"
  if(!(Test-Path -LiteralPath $src)){continue}
  $hash=(Get-FileHash -LiteralPath $src).Hash
  $dst="$backup\$hash-$n"
  if(![IO.File]::Exists($dst)){[IO.File]::Copy($src,$dst,$false)}
  Assert-CupheadNoLinks $dst
  if((Get-FileHash -LiteralPath $dst).Hash -ne $hash){throw 'Backup verification failed.'}
 }
 $init=Initialize-CupheadCampaignSave $account $seed $id
 Write-Host "CupheadER v$($m.version) | Offline | $save | New: $($init.created) | Keep this window open."
 Write-Host "Backup: $backup"
 [void][IO.Directory]::CreateDirectory("$root\reports")
 Assert-CupheadNoLinks "$root\reports"
 [void][IO.Directory]::CreateDirectory((Split-Path $script))
 foreach($loc in @($script,"$root\native\hit-energy38.txt")){
  Assert-CupheadNoLinks (Split-Path $loc)
  $tmp=$loc+'.'+[guid]::NewGuid().ToString('N')
  [IO.File]::WriteAllText($tmp,$(if($loc -eq $script){$hks}else{"pending"+[Environment]::NewLine}))
  [IO.File]::Move($tmp,$loc,$true)
 }
 if((Get-AccountNumber) -ne $id){throw 'Steam account changed.'}
 $audio=Start-HiddenHelper "$PSHOME\pwsh.exe" @('-NoProfile','-ExecutionPolicy','Bypass','-File',"$root\support\Cuphead-Audio.ps1",'-LauncherPid',"$PID",'-ProjectDirectory',$root)
 $sessionFile="$root\session-$([guid]::NewGuid().ToString('N')).me3"
 [IO.File]::Copy("$root\support\profile.txt",$sessionFile,$false)
 $loader=Start-HiddenHelper "$root\me3\bin\me3.exe" @('launch','--profile',$sessionFile,'--exe',$exe,'--savefile',$save,'--online=false','--no-mem-patch=true')
 $until=(Get-Date).AddSeconds(75)
 while(!(Get-Process eldenring -ErrorAction SilentlyContinue)){
  if(($loader.HasExited -and $loader.ExitCode -ne 0) -or (Get-Date) -gt $until){throw 'Game launch not confirmed. No fallback.'}
  Start-Sleep -Milliseconds 400
 }
} finally {
 try {
  if($loader){while(!$loader.HasExited -or (Get-Process eldenring -ErrorAction SilentlyContinue)){Start-Sleep -Seconds 1}}
  if($audio -and !$audio.HasExited){$audio.Kill()}
  if($sessionFile -and [IO.File]::Exists($sessionFile)){[IO.File]::Delete($sessionFile)}
  foreach($n in $hashes.Keys){if((Get-FileHash -LiteralPath "$account\$n").Hash -ne $hashes[$n]){throw "Protected file changed: $n"}}
 } finally {
  foreach($stream in $locks.Values){$stream.Dispose()}
  if($owned){$guard.ReleaseMutex()}
  $guard.Dispose()
 }
}
