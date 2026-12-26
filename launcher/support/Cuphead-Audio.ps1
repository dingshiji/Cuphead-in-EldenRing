param([Parameter(Mandatory=$true)][int]$LauncherPid,[switch]$LoadOnly,[Parameter(Mandatory=$true)][string]$ProjectDirectory)
$ErrorActionPreference='Stop'
$project=[IO.Path]::GetFullPath($ProjectDirectory)
$audioDirectory=Join-Path $PSScriptRoot 'audio'
$wav=Join-Path $audioDirectory 'parry-success.wav'
$log=Join-Path $project 'reports/runtime-v3.log'
$report=Join-Path $project 'reports/parry-audio.log'
$player=[System.Media.SoundPlayer]::new($wav)
$player.Load()
$chargePlayer=[System.Media.SoundPlayer]::new((Join-Path $audioDirectory 'charge-ready.wav'))
$chargePlayer.Load()
$chargeExPlayer=[System.Media.SoundPlayer]::new((Join-Path $audioDirectory 'charge-ex.wav'))
$chargeExPlayer.Load()
$planeTick=[System.Media.SoundPlayer]::new((Join-Path $audioDirectory 'sfx_plane_super_bomb_ticktock_loop.wav'))
$planeTick.Load()
$planeBoom=[System.Media.SoundPlayer]::new((Join-Path $audioDirectory 'sfx_plane_bomb_explosion.wav'))
$planeBoom.Load()
if($LoadOnly){Write-Output 'CAMPAIGN_PARRY_CHARGE_PLANE_WAV_LOADED';$player.Dispose();$chargePlayer.Dispose();$chargeExPlayer.Dispose();$planeTick.Dispose();$planeBoom.Dispose();exit 0}
Add-Type @'
using System;
using System.Runtime.InteropServices;
public static class CupheadDebugKeys {
 [DllImport("user32.dll")] public static extern short GetAsyncKeyState(int key);
 [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
 [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr window, out uint pid);
}
'@
$debugFile=Join-Path $project 'reports/debug-energy.txt'
$debugSequence=0L;$debugHeld=$false
[IO.File]::WriteAllText($debugFile,'0')
$godFile=Join-Path $project 'reports/debug-invincible.txt'
$godEnabled=$false;$godHeld=$false
[IO.File]::WriteAllText($godFile,'0')
$combatKeysFile=Join-Path $project 'reports/combat-keys64.txt'
$combatKeysSequence=@(0L,0L,0L,0L);$combatKeysHeld=@($false,$false,$false,$false)
[IO.File]::WriteAllText($combatKeysFile,'0 0 0 0')
$voice=$null
try {$voice=New-Object -ComObject SAPI.SpVoice} catch {}
$position=if(Test-Path -LiteralPath $log){(Get-Item -LiteralPath $log).Length}else{0}
$pending=''
$started=$false
$deadline=(Get-Date).AddSeconds(90)
Add-Content -LiteralPath $report -Value "$(Get-Date -Format o) audio ready; waiting for confirmed parry receipts"
try {
 while(Get-Process -Id $LauncherPid -ErrorAction SilentlyContinue) {
  $running=@(Get-Process -Name eldenring -ErrorAction SilentlyContinue).Count -gt 0
  if($running){$started=$true}
  if(($started -and -not $running) -or (-not $started -and (Get-Date) -gt $deadline)){break}
  $held=([CupheadDebugKeys]::GetAsyncKeyState(0x77) -band 0x8000) -ne 0
  if($running -and $held -and -not $debugHeld) {
   [uint32]$foregroundPid=0
   [void][CupheadDebugKeys]::GetWindowThreadProcessId([CupheadDebugKeys]::GetForegroundWindow(),[ref]$foregroundPid)
   $foreground=Get-Process -Id $foregroundPid -ErrorAction SilentlyContinue
   if($foreground -and $foreground.ProcessName -eq 'eldenring') {
    $debugSequence++
    [IO.File]::WriteAllText($debugFile,[string]$debugSequence)
   }
  }
  $debugHeld=$held
  [uint32]$combatForegroundPid=0
  [void][CupheadDebugKeys]::GetWindowThreadProcessId([CupheadDebugKeys]::GetForegroundWindow(),[ref]$combatForegroundPid)
  $combatForeground=Get-Process -Id $combatForegroundPid -ErrorAction SilentlyContinue
  $combatKeysChanged=$false
  for($combatKey=0;$combatKey -lt 4;$combatKey++) {
   $combatHeld=([CupheadDebugKeys]::GetAsyncKeyState(0x70+$combatKey) -band 0x8000) -ne 0
   if($running -and $combatForeground -and $combatForeground.ProcessName -eq 'eldenring' -and $combatHeld -and -not $combatKeysHeld[$combatKey]) {
    $combatKeysSequence[$combatKey]++;$combatKeysChanged=$true
   }
   $combatKeysHeld[$combatKey]=$combatHeld
  }
  if($combatKeysChanged){[IO.File]::WriteAllText($combatKeysFile,($combatKeysSequence -join ' '))}

  $heldGod=([CupheadDebugKeys]::GetAsyncKeyState(0x78) -band 0x8000) -ne 0
  if($running -and $heldGod -and -not $godHeld) {
   [uint32]$foregroundPid=0
   [void][CupheadDebugKeys]::GetWindowThreadProcessId([CupheadDebugKeys]::GetForegroundWindow(),[ref]$foregroundPid)
   $foreground=Get-Process -Id $foregroundPid -ErrorAction SilentlyContinue
   if($foreground -and $foreground.ProcessName -eq 'eldenring') {
    $godEnabled=-not $godEnabled
    [IO.File]::WriteAllText($godFile, $(if($godEnabled){'1'}else{'0'}))
   }
  }
  $godHeld=$heldGod
  if($running -and (Test-Path -LiteralPath $log)) {
   $stream=[IO.File]::Open($log,[IO.FileMode]::Open,[IO.FileAccess]::Read,[IO.FileShare]::ReadWrite)
   try {
    if($stream.Length -lt $position){$position=0;$pending=''}
    [void]$stream.Seek($position,[IO.SeekOrigin]::Begin)
    $reader=[IO.StreamReader]::new($stream)
    $chunk=$reader.ReadToEnd();$position=$stream.Position
    $pending += $chunk
    while(($end=$pending.IndexOf("`n")) -ge 0) {
     $line=$pending.Substring(0,$end).TrimEnd("`r");$pending=$pending.Substring($end+1)
     if($line -ceq 'pink parry +15') {
      $player.Play()
      Add-Content -LiteralPath $report -Value "$(Get-Date -Format o) played original sfx_player_parry_power_up_hit_01 (confirmed +15)"
     }
     if($line -ceq 'charge ready') {
      $chargePlayer.Play()
      Add-Content -LiteralPath $report -Value "$(Get-Date -Format o) original charge-ready cue"
     }
     if($line -ceq 'charge ex released') {
      $chargeExPlayer.Play()
      Add-Content -LiteralPath $report -Value "$(Get-Date -Format o) charge EX explosion (release confirmed)"
     }
     if($line -ceq 'plane super countdown') {$planeTick.PlayLooping()}
     if($line -ceq 'plane super explosion') {$planeTick.Stop();$planeBoom.Play()}
     if($line -ceq 'plane super cancelled') {$planeTick.Stop()}
     if($line -ceq 'invincible on' -or $line -ceq 'invincible off') {
      $spoken=if($line -ceq 'invincible on'){'无敌已开启'}else{'无敌已关闭'}
      if($voice){[void]$voice.Speak($spoken,3)}
      Add-Content -LiteralPath $report -Value "$(Get-Date -Format o) $line (game acknowledged)"
     }
    }
   } finally {if($reader){$reader.Dispose()};$stream.Dispose()}
  }
  Start-Sleep -Milliseconds 20
 }
} finally {$planeTick.Stop();$planeTick.Dispose();$planeBoom.Stop();$planeBoom.Dispose();$player.Stop();$player.Dispose();$chargePlayer.Stop();$chargePlayer.Dispose();$chargeExPlayer.Stop();$chargeExPlayer.Dispose();Add-Content -LiteralPath $report -Value "$(Get-Date -Format o) audio helper exited"}
