# Builds the Unowhy Y13 Mojave install key on Windows 10 or 11.
# In PowerShell **as administrator**, from this folder:
#     powershell -ExecutionPolicy Bypass -File .\make_key_windows.ps1 <folder with InstallESD.dmg, BaseSystem.dmg, BaseSystem.chunklist>
# Those three files come from "Install macOS Mojave.app\Contents\SharedSupport" (10.14.0, build 18A391).
# Needs Python 3 (python.org or Microsoft Store).
param([Parameter(Mandatory=$true)][string]$Src)
$ErrorActionPreference = 'Stop'
Set-Location $PSScriptRoot
$Vol = 'Y13MOJAVE'
function Fail($m) { Write-Host $m -ForegroundColor Red; exit 1 }

if (-not ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole('Administrators')) { Fail 'Run PowerShell as administrator.' }
foreach ($f in 'InstallESD.dmg','BaseSystem.dmg','BaseSystem.chunklist') { if (-not (Test-Path (Join-Path $Src $f))) { Fail "Missing: $Src\$f" } }
if (-not (Test-Path 'EFI\OC')) { Fail 'EFI\OC missing in this folder' }
if (-not (Test-Path 'tools\macserial.exe')) { Fail 'tools\macserial.exe missing (see README)' }
$Py = (Get-Command python, py -ErrorAction SilentlyContinue | Select-Object -First 1).Source
if (-not $Py) { Fail 'Python 3 not found (install it from python.org, tick "Add to PATH").' }

Write-Host 'Checking the installer files (10.14.0, build 18A391 only)...'
foreach ($line in Get-Content 'tools\mojave-18A391.sha256') {
    $want, $name = $line -split '\s+', 2
    $got = (Get-FileHash (Join-Path $Src $name) -Algorithm SHA256).Hash.ToLower()
    if ($got -ne $want) { Fail "$name is not the 10.14.0 (18A391) file." }
}

Write-Host ''
Write-Host 'Single boot: macOS only, the whole internal disk is erased, the Y13 starts straight into macOS.'
Write-Host 'Dual boot: macOS next to Windows, on a partition named MOJAVE you create first (see README), with a boot menu.'
$Mode = Read-Host 'single or dual?'
if ($Mode -ne 'single' -and $Mode -ne 'dual') { Fail 'Type single or dual.' }

Write-Host ''; Write-Host 'USB disks:'
$usb = Get-Disk | Where-Object BusType -eq 'USB'
if (-not $usb) { Fail 'No USB disk found.' }
$usb | Format-Table Number, FriendlyName, @{n='Size (GB)';e={[math]::Round($_.Size/1GB,1)}} -AutoSize
$n = Read-Host 'Number of the USB key to ERASE'
$disk = $usb | Where-Object Number -eq ([int]$n)
if (-not $disk) { Fail "Disk $n is not a USB disk, refusing." }
if ($disk.Size -lt 7GB) { Fail 'The key must be 8 GB or more.' }
if ((Read-Host "Everything on disk $n ($($disk.FriendlyName)) will be erased. Type ERASE") -cne 'ERASE') { exit 1 }

Write-Host '[1/4] Erasing the key (FAT32)'
Clear-Disk -Number $disk.Number -RemoveData -RemoveOEM -Confirm:$false
if ((Get-Disk -Number $disk.Number).PartitionStyle -eq 'RAW') {
    Initialize-Disk -Number $disk.Number -PartitionStyle MBR
}
# Windows only formats FAT32 up to 32 GB: on bigger keys the partition stops at 31 GB (plenty).
$size = [math]::Min($disk.Size - 2MB, 31GB)
$part = New-Partition -DiskNumber $disk.Number -Size $size -AssignDriveLetter -IsActive
Format-Volume -Partition $part -FileSystem FAT32 -NewFileSystemLabel $Vol -Confirm:$false | Out-Null
$K = (Get-Partition -DiskNumber $disk.Number -PartitionNumber $part.PartitionNumber).DriveLetter + ':\'

Write-Host '[2/4] OpenCore and configs'
Copy-Item -Recurse 'EFI' (Join-Path $K 'EFI')
New-Item -ItemType Directory (Join-Path $K 'install') | Out-Null
& $Py -I tools\make-config.py $Mode (Join-Path $K 'EFI\OC\config.plist') (Join-Path $K 'install\config-internal.plist')
if ($LASTEXITCODE -ne 0) { Fail 'make-config.py failed' }
# Unix line endings, no BOM: these files are read by the macOS Recovery shell.
[IO.File]::WriteAllText((Join-Path $K 'install\mode'), "$Mode`n")
foreach ($f in 'install.sh','firstboot.sh','org.y13.firstboot.plist') {
    $t = [IO.File]::ReadAllText("key\$f") -replace "`r`n", "`n"
    [IO.File]::WriteAllText((Join-Path $K "install\$f"), $t)
}
# Function-key support: scripts with Unix line endings, the compiled listener as is.
New-Item -ItemType Directory (Join-Path $K 'install\fkeys') | Out-Null
foreach ($f in 'y13-fkeys.sh','y13-dnd-toggle','fkeys.conf','org.y13.fkeys.plist','org.y13.fkeyd.plist') {
    $t = [IO.File]::ReadAllText("key\fkeys\$f") -replace "`r`n", "`n"
    [IO.File]::WriteAllText((Join-Path $K "install\fkeys\$f"), $t)
}
Copy-Item 'key\fkeys\y13-fkeyd' (Join-Path $K 'install\fkeys')

Write-Host '[3/4] Recovery (BaseSystem)'
$R = Join-Path $K 'com.apple.recovery.boot'; New-Item -ItemType Directory $R | Out-Null
Copy-Item (Join-Path $Src 'BaseSystem.dmg'), (Join-Path $Src 'BaseSystem.chunklist') $R

Write-Host '[4/4] Installer image, in 1.5 GB parts (FAT32 truncates files over 2 GB) - about 10 minutes'
$esd = Join-Path $Src 'InstallESD.dmg'
[IO.File]::WriteAllText((Join-Path $K 'install\InstallESD.size'), "$((Get-Item $esd).Length)`n")
$chunk = 1500MB; $buf = New-Object byte[] (8MB); $i = 0
$in = [IO.File]::OpenRead($esd)
try {
    while ($in.Position -lt $in.Length) {
        $name = 'InstallESD.part_' + [char][int](97 + [math]::Floor($i / 26)) + [char][int](97 + ($i % 26))
        $out = [IO.File]::Create((Join-Path $K "install\$name"))
        try {
            $left = $chunk
            while ($left -gt 0 -and ($r = $in.Read($buf, 0, [math]::Min($buf.Length, $left))) -gt 0) { $out.Write($buf, 0, $r); $left -= $r }
        } finally { $out.Close() }
        Write-Host "   $name"; $i++
    }
} finally { $in.Close() }

Write-Host ''; Write-Host "Key ready ($K). Eject it, then follow the README, step 3."
