function Assert-CupheadNoLinks([string]$Path) {
    $node=Get-Item -LiteralPath $Path -Force
    while($null -ne $node) {
        if($node.Attributes -band [IO.FileAttributes]::ReparsePoint){throw "Linked path refused: $Path"}
        $node=if($node -is [IO.DirectoryInfo]){$node.Parent}else{$node.Directory}
    }
}
function Get-CupheadBytesHash([byte[]]$Bytes) {
    [Convert]::ToHexString([Security.Cryptography.SHA256]::HashData($Bytes)).ToLowerInvariant()
}
function Read-CupheadStream([IO.FileStream]$Stream) {
    $Stream.Position=0;$bytes=[byte[]]::new($Stream.Length);$Stream.ReadExactly($bytes);return ,$bytes
}
function Write-CupheadStream([IO.FileStream]$Stream,[byte[]]$Bytes) {
    $Stream.Position=0;$Stream.Write($Bytes,0,$Bytes.Length);$Stream.SetLength($Bytes.Length);$Stream.Flush($true)
}
function Assert-Container([byte[]]$Data,[string]$Id){
 $u=0x19003a0
 if($Data.Length -ne 28967888 -or [Text.Encoding]::ASCII.GetString($Data,0,4) -cne 'BND4'){throw '存档大小或文件头不匹配 / Unexpected save size or header.'}
 $version=[BitConverter]::ToUInt32($Data,$u+16)
 if($version -notin 261,262){throw "不支持的存档版本 / Unsupported save version $version (expected 261 or 262)."}
 if([string][BitConverter]::ToUInt64($Data,$u+20) -cne $Id){throw '存档与当前 Steam 账号不匹配 / Save belongs to a different Steam account.'}
 $md=[Security.Cryptography.MD5]::Create()
 try {
  $sum=$md.ComputeHash($Data,($u+16),0x60000)
  if([Convert]::ToHexString($sum) -ne [Convert]::ToHexString($Data,$u,16)){throw 'Invalid profile checksum.'}
  for($i=0;$i -lt 10;$i++){
   $flag=$Data[$u+0x1964+$i]
   if($flag -gt 1){throw 'Unexpected profile format.'}
   if($flag){
    $p=0x300+$i*0x280010
    if([Convert]::ToHexString($md.ComputeHash($Data,($p+16),0x280000)) -ne [Convert]::ToHexString($Data,$p,16)){throw 'Invalid character checksum.'}
   }
  }
 } finally {$md.Dispose()}
}
function New-EmptyContainer([byte[]]$Source,[string]$Id){
 Assert-Container $Source $Id
 $data=$Source.Clone()
 $u=0x19003a0
 [Array]::Clear($data,0x300,($u-0x300))
 [Array]::Clear($data,($u+0x1964),0x1702)
 $md=[Security.Cryptography.MD5]::Create()
 try {$md.ComputeHash($data,($u+16),0x60000).CopyTo($data,$u)} finally {$md.Dispose()}
 Assert-Container $data $Id
 return ,$data
}

function Initialize-CupheadCampaignSave([string]$Account,[byte[]]$seed,[string]$Id,[switch]$CheckOnly) {
    Assert-CupheadNoLinks $Account
    Assert-Container $seed $Id
    $accountFull=[IO.Path]::GetFullPath($Account).TrimEnd('\')
    $names=@('ER_Cuphead_Portable.sl2','ER_Cuphead_Portable.sl2.bak')
    $paths=@{};$streams=@{};$locks=@{};$created=[Collections.Generic.List[string]]::new();$complete=$false
    try {
        foreach($name in @('ER_Cuphead_Balance75.sl2','ER_Cuphead_Balance75.sl2.bak','ER_Cuphead_Campaign.sl2','ER_Cuphead_Campaign.sl2.bak','ER0000.sl2','ER0000.sl2.bak','ER_Cuphead.sl2','ER_Cuphead.sl2.bak','ER_Cuphead_Flight.sl2','ER_Cuphead_Flight.sl2.bak')) {
            $path=Join-Path $accountFull $name
            if(Test-Path -LiteralPath $path){Assert-CupheadNoLinks $path;$locks[$name]=[IO.File]::Open($path,[IO.FileMode]::Open,[IO.FileAccess]::Read,[IO.FileShare]::Read)}
            elseif($name.StartsWith('ER0000')){throw 'Original save missing; inspect its verified backup before launching.'}
        }
        foreach($name in $names){
            $path=[IO.Path]::GetFullPath((Join-Path $accountFull $name))
            if([IO.Path]::GetDirectoryName($path) -ne $accountFull){throw 'Campaign path escaped account directory.'}
            $paths[$name]=$path
            if(Test-Path -LiteralPath $path){Assert-CupheadNoLinks $path}
        }
        $hasSave=Test-Path -LiteralPath $paths[$names[0]]
        $hasBackup=Test-Path -LiteralPath $paths[$names[1]]
        if(-not $hasSave -and $hasBackup){throw 'Campaign main save is missing but its backup exists. Refusing to replace progress with an empty seed.'}
        # Opening existing targets with no truncation detects protected hard links
        # and a running game. These handles receive no writes.
        foreach($name in $names){
            if(Test-Path -LiteralPath $paths[$name]){
                $streams[$name]=[IO.File]::Open($paths[$name],[IO.FileMode]::Open,[IO.FileAccess]::ReadWrite,[IO.FileShare]::None)
            }
        }
        foreach($stream in $streams.Values){Assert-Container (Read-CupheadStream $stream) $Id}
        if($CheckOnly){$complete=$true;return [pscustomobject]@{created=$false;check_only=$true;existing=$hasSave}}
        [byte[]]$initial=if($hasSave){Read-CupheadStream $streams[$names[0]]}else{$seed}
        $initialHash=Get-CupheadBytesHash $initial
        foreach($name in $names){
            if($streams.ContainsKey($name)){continue}
            $streams[$name]=[IO.File]::Open($paths[$name],[IO.FileMode]::CreateNew,[IO.FileAccess]::ReadWrite,[IO.FileShare]::None)
            $created.Add($name)
        }
        foreach($name in $created){
            Write-CupheadStream $streams[$name] $initial
            if((Get-CupheadBytesHash (Read-CupheadStream $streams[$name])) -ne $initialHash){throw 'Campaign initialization readback failed.'}
        }
        $complete=$true
        return [pscustomobject]@{created=(-not $hasSave);check_only=$false;existing=$hasSave;backup_created=($names[1] -in $created)}
    } finally {
        foreach($stream in $streams.Values){$stream.Dispose()}
        if(-not $complete){
            # These are only files created by this transaction; existing saves
            # were never modified. All literal targets were bounded above.
            foreach($name in $created){if(Test-Path -LiteralPath $paths[$name]){Remove-Item -LiteralPath $paths[$name] -Force}}
        }
        foreach($stream in $locks.Values){$stream.Dispose()}
    }
}
