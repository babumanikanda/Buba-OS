# Runs tools/windows/buba-check.ps1 on Linux with stand-ins for the Windows commands:
#   pwsh -NoProfile -File tests/windows-check.ps1 [-Show]
# It proves the logic, the texts and the clipboard bytes. It does not prove the real Windows commands.
param([switch]$Show)
if ($env:OS -eq 'Windows_NT') { throw 'Run this test on Linux: it uses its own drives C, D and E.' }

$repo = Split-Path $PSScriptRoot
$temp = Join-Path ([IO.Path]::GetTempPath()) "buba-check-$PID"
$global:TestFolder = 'C:\Users\Mugil Test\Downloads'
$iso = 'buba-os-x86_64.iso'
$env:SystemDrive = 'C:'; $env:USERPROFILE = 'C:\Users\Mugil Test'; $env:USERNAME = 'Mugil Test'; $env:COMPUTERNAME = 'MUGILPC'
$fails = 0

# The script under test: only the hash list and its own folder are changed.
$null = New-Item -ItemType Directory $temp
Set-Content "$temp/good" 'tiny good iso'
$hash = (Get-FileHash "$temp/good").Hash.ToLower()
$text = Get-Content -Raw "$repo/tools/windows/buba-check.ps1"
$text = ($text -replace "'[0-9a-f]{64}' =", "'$hash' =").Replace('$PSScriptRoot', '$TestFolder')
Set-Content "$temp/other" 'tiny new iso'; Set-Content "$temp/old" 'tiny old iso'
$other, $old = 'other', 'old' | ForEach-Object { (Get-FileHash "$temp/$_").Hash.ToLower() }
$text = $text -replace "'[0-9a-f]{64}'(,?\r?\n)", "'$old'`$1"
Set-Content "$temp/check.ps1" $text

# The two GRUB texts, taken from README.md so that both stay the same.
$blocks = [regex]::Matches((Get-Content -Raw "$repo/README.md"), '(?s)   ```\n(   insmod.*?)\n   ```') |
    ForEach-Object { $_.Groups[1].Value -replace '(?m)^   ' -replace "`n", "`r`n" }

# ---------- stand-ins: they read $M, the machine of the current case ----------
function Need($Value) { if ($M.Broken -or $null -eq $Value) { throw 'stand-in error' }; $Value }
function Confirm-SecureBootUEFI { [CmdletBinding()] param() Need $M.SecureBoot }
function Get-Disk { [CmdletBinding()] param() Need $M.Disks }
function Get-Partition { [CmdletBinding()] param($DiskNumber) Need ($M.Parts | Where-Object DiskNumber -EQ $DiskNumber) }
function Get-Volume { [CmdletBinding()] param($Partition) Need $Partition.Vol }
function Get-PartitionSupportedSize { [CmdletBinding()] param($DiskNumber, $PartitionNumber)
    if ($DiskNumber -eq 0) { throw 'not for the Windows drive' }; Need @{ SizeMin = 200GB; SizeMax = 465GB } }
function Get-BitLockerVolume { [CmdletBinding()] param()
    foreach ($k in (Need $M.BitLocker).Keys) { [pscustomobject]@{ MountPoint = "${k}:"; VolumeStatus = $M.BitLocker[$k]
        ProtectionStatus = 'Off'; LockStatus = 'Unlocked'; KeyProtector = 'RECOVERYKEY-111111' } } }
function Get-ItemProperty { [CmdletBinding()] param($LiteralPath, $Name) $null = $LiteralPath; Need $M.Reg[$Name]; [pscustomobject]@{ $Name = $M.Reg[$Name] } }
function Get-CimInstance { [CmdletBinding()] param($ClassName, $Namespace, $Filter) $null = $Namespace, $Filter; Need $M.Cim[$ClassName] }
function Set-Clipboard { [CmdletBinding()] param($Value) $M.Clipboard = Need $Value }
function Read-Host($Prompt) { Write-Host "$Prompt"; if ($M.Answers.Count) { $M.Answers[0]; $M.Answers = @($M.Answers | Select-Object -Skip 1) } }

function New-Part($Disk, $Number, $Letter, $Fs, $Size, $Free, $Type = 'IFS', $Mbr = 7, $Gpt = '') {
    [pscustomobject]@{ DiskNumber = $Disk; PartitionNumber = $Number; DriveLetter = $(if ($Letter) { [char]$Letter } else { [char]0 }); Size = $Size
        Offset = $Number * 1TB; Type = $Type; MbrType = $Mbr; GptType = $Gpt
        Vol = $(if ($Fs) { [pscustomobject]@{ FileSystem = $Fs; FileSystemLabel = "Label$Letter"; SizeRemaining = $Free } }) }
}
function New-Disk($Number, $Model, $Bus, $Style, $FreeExtent) {
    [pscustomobject]@{ Number = $Number; FriendlyName = $Model; Size = 465GB; BusType = $Bus; PartitionStyle = $Style
        HealthStatus = 'Healthy'; LargestFreeExtent = $FreeExtent; SerialNumber = 'SERIAL-123' }
}
function New-Machine {
    $gpt = '{ebd0a0a2-b9e5-4433-87c0-68b6b72699c7}'
    @{  SecureBoot = $false; BitLocker = @{ C = 'FullyDecrypted'; D = 'FullyDecrypted' }; Answers = @(); Clipboard = 'old'; Broken = $false
        Disks = @((New-Disk 0 'Test NVMe' 'NVMe' 'GPT' 0), (New-Disk 1 'WDC WD5000LPCX' 'SATA' 'MBR' 1MB))
        Parts = @((New-Part 0 1 '' 'FAT32' 100MB 50MB 'System' 0), (New-Part 0 2 '' '' 16MB 0 'Reserved' 0),
            (New-Part 0 3 'C' 'NTFS' 464GB 90GB 'Basic' 0 $gpt), (New-Part 1 1 'D' 'NTFS' 465GB 300GB))
        Reg = @{ PEFirmwareType = 2; HiberbootEnabled = 1; DisplayVersion = '23H2' }
        Cim = @{ Win32_OperatingSystem = @{ Caption = 'Microsoft Windows 11 Home'; BuildNumber = '22631'; OSArchitecture = '64-bit'; CSName = 'MUGILPC' }
            Win32_ComputerSystem = @{ Manufacturer = 'HP'; Model = 'Test Laptop 15'; TotalPhysicalMemory = 15.8GB; UserName = 'MUGILPC\Mugil Test' }
            Win32_Processor = @{ Name = 'Test CPU  ' }
            Win32_VideoController = @(@{ Name = 'Intel UHD'; PNPDeviceID = 'PCI\VEN_8086&DEV_9BC4&SUBSYS_1' }, @{ Name = 'NVIDIA GTX'; PNPDeviceID = 'PCI\VEN_10DE&DEV_1F99' })
            Win32_NetworkAdapter = @(@{ Name = 'Realtek 802.11ac Adapter'; NetConnectionID = 'Wi-Fi'; MACAddress = 'AA:BB:CC' }, @{ Name = 'Microsoft Wi-Fi Direct Virtual Adapter' })
            Win32_DiskPartition = @(@{ Type = 'Installable File System' }) } }
}

function Test-Case([string]$Name, [scriptblock]$Setup, [string[]]$Files, [string[]]$Want, [string[]]$Never = @(), [scriptblock]$Check = { $true }) {
    # Files: "drive path = good or bad". Want and Never: patterns for the report file, OK/FIX/LOOK only at a line start.
    $Want = $Want -replace '^(OK|FIX|LOOK) ', '(?m)^$1 '; $Never = $Never -replace '^(OK|FIX|LOOK) ', '(?m)^$1 '
    foreach ($d in 'C', 'D', 'E') {
        if (Get-PSDrive $d -ErrorAction Ignore) { Remove-PSDrive $d }
        $root = "$temp/$Name/$d"; $null = New-Item -ItemType Directory -Force $root, "$temp/$Name/C/Users/Mugil Test/Downloads/buba-os-iso", "$temp/$Name/C/grub2"
        $null = New-PSDrive $d FileSystem $root -Scope Global
    }
    Set-Content "$temp/$Name/C/grub2/grub.cfg" '# Grub2Win version 2.3.8.1'
    foreach ($f in $Files) { $path, $kind = $f -split ' = '; if ($kind -eq 'bad') { Set-Content $path 'something else' } else { Copy-Item "$temp/$kind" $path } }
    $global:M = New-Machine
    . $Setup
    $problems = @()
    try { $screen = & "$temp/check.ps1" *>&1 | Out-String -Width 400 } catch { $screen = "$_"; $problems += "stopped: $_ $($_.ScriptStackTrace)" }
    $report = if (Test-Path "$TestFolder\buba-report.txt") { Get-Content -Raw "$TestFolder\buba-report.txt" } else { '' }
    $problems += $Want | Where-Object { $report -notmatch $_ } | ForEach-Object { "missing: $_" }
    $problems += if ($screen -match 'Mugil Test') { 'user name on the screen' }
    $problems += $Never + 'Mugil', 'SERIAL', 'RECOVERYKEY', 'AA:BB', '\[pscustom', '@\{' | Where-Object { $report -match $_ } | ForEach-Object { "must not be there: $_" }
    if (-not (. $Check)) { $problems += "check failed: $Check" }
    if ($problems) { $script:fails++; "FAIL $Name"; $problems; $screen } else { "ok   $Name"; if ($Show) { $screen } }
}

function Split-Other([string]$Folder) {   # what a GitHub release holds: the ISO in two parts and the sums of all files
    $text = Get-Content -Raw "$temp/other"
    Set-Content -NoNewline -LiteralPath "$Folder\$iso.001" -Value $text.Substring(0, 5)
    Set-Content -NoNewline -LiteralPath "$Folder\$iso.002" -Value $text.Substring(5)
    Set-Content -LiteralPath "$Folder\SHA256SUMS" -Value "$other  $iso", "$('0' * 64)  $iso.001", "$('1' * 64)  $iso.002"
}
$downloaded = "$TestFolder\buba-os-iso\$iso = good"
Test-Case 'fine, copy to the Windows disk' { $M.Answers = '1', 'yes', '1', 'yes' } $downloaded `
    'OK +Secure Boot is off', 'OK +The ISO is good and in the right place: C:', 'Copied to C:\\buba-os-x86_64.iso: SHA-256 OK', 'OK +Room for a 60 GB.*drive D: on disk 1',
    'LOOK +Fast Startup is on', 'Grub2Win: 2\.3\.8\.1', '~\\Downloads\\buba-os-iso', 'NEXT STEP: Take', '8086:9BC4.*10DE:1F99' 'FIX', 'unknown' `
    { $M.Clipboard -ceq $blocks[0] -and (Get-FileHash "C:\$iso").Hash -eq $hash }
Test-Case 'already in place, code 2' { $M.Answers = '2', 'y' } "D:\$iso = good" 'NEXT STEP: Take' 'FIX' { $M.Clipboard -ceq $blocks[1] }
Test-Case 'no to everything' { $M.Answers = '1', 'no', '1', 'no' } $downloaded 'FIX +The ISO is good, but it is not in the top' 'Copied' `
    { $M.Clipboard -eq 'old' -and -not (Test-Path "C:\$iso") -and -not (Test-Path "D:\$iso") }
Test-Case 'Secure Boot on' { $M.SecureBoot = $true } "D:\$iso = good" 'FIX +Secure Boot is on.*do not change it yet', 'NEXT STEP: Change nothing yet'
Test-Case 'ISO drive encrypted, other drive free' { $M.BitLocker.C = 'FullyEncrypted' } "C:\$iso = good" 'FIX +Drive C: is encrypted by BitLocker.*Or copy the ISO to drive D:', 'NEXT STEP: Say yes'
Test-Case 'all drives encrypted' { $M.BitLocker = @{ C = 'FullyEncrypted'; D = 'EncryptionInProgress' } } "D:\$iso = good" 'FIX +Drive D: is encrypted', 'NEXT STEP: Change nothing yet' 'Or copy'
Test-Case 'dynamic disk' { $M.Parts[3].MbrType = 66; $M.Parts[3].Vol.FileSystemLabel = 'mugil test' } "D:\$iso = good" 'FIX +STOP: disk 1 is a dynamic disk', 'DYNAMIC', 'NEXT STEP: Change nothing yet' 'OK +Room'
Test-Case 'USB disk' { $M.Disks[1].BusType = 'USB' } "D:\$iso = good" 'LOOK +Disk 1 is a USB disk', 'OK +Room'
Test-Case 'ISO missing' { } @() 'FIX +buba-os-x86_64.iso was not found', 'NEXT STEP: Download'
Test-Case 'wrong hash' { } "D:\$iso = bad" 'FIX +D:\\buba-os-x86_64.iso is damaged', 'WRONG SHA-256', 'NEXT STEP: Download'
Test-Case 'new build, known only from SHA256SUMS' { Copy-Item "$temp/other" "$TestFolder\buba-os-iso\$iso"; Set-Content "$TestFolder\buba-os-iso\SHA256SUMS" "$other  ./$iso"
    $M.Answers = '1', 'yes' } @() 'Copied to C:.*SHA-256 OK', 'same as SHA256SUMS', 'OK +The ISO is good'
Test-Case 'release, ISO in two parts' { Split-Other "$TestFolder"; $M.Answers = 'yes', '1', 'yes' } @() 'Copied to C:.*SHA-256 OK', 'same as SHA256SUMS', 'OK +The ISO is good' 'FIX' `
    { (Get-FileHash "$TestFolder\$iso").Hash -eq $other -and (Get-FileHash "C:\$iso").Hash -eq $other -and $screen -match 'in 2 parts' }
Test-Case 'release, no to joining' { Split-Other "$TestFolder"; $M.Answers = 'no' } @() 'FIX +buba-os-x86_64.iso was not found' 'OK +The ISO' { -not (Test-Path "$TestFolder\$iso") }
Test-Case 'release, one part missing' { Split-Other "$TestFolder"; Remove-Item "$TestFolder\$iso.002" } @() 'FIX +buba-os-x86_64.iso was not found' 'OK +The ISO' { $screen -match 'part of the ISO is missing.*iso\.002' -and -not (Test-Path "$TestFolder\$iso") }
Test-Case 'release, disk too full to join' { Split-Other "$TestFolder"; $M.Parts | Where-Object DriveLetter -EQ 'C' | ForEach-Object { $_.Vol.SizeRemaining = 1GB } } @() 'FIX +buba-os-x86_64.iso was not found' 'OK +The ISO' { $screen -match 'to join them' }
Test-Case 'older build' { Set-Content "$TestFolder\buba-os-iso\SHA256SUMS" "$old  ./$iso" } "D:\$iso = old" 'FIX +D:.*an older build', 'OLDER BUILD', 'NEXT STEP: Download the newest' 'OK +The ISO'
Test-Case 'never overwrites' { $M.Answers = '2', 'yes' } $downloaded, "D:\$iso = bad" 'FIX +D:\\buba', 'NEXT STEP: Rename or remove D:' 'Copied' { (Get-Content "D:\$iso") -eq 'something else' }
Test-Case 'bad copy next to a good one' { } "D:\$iso = good", "C:\$iso = bad" 'OK +The ISO is good.*D:', 'FIX +C:', 'NEXT STEP: Rename or remove C:'
Test-Case 'MBR disk with four partitions' { $M.Parts += 2..4 | ForEach-Object { New-Part 1 $_ '' 'NTFS' 1GB 0 } } "D:\$iso = good" 'LOOK +Disk 1 is MBR and has 4 partitions' 'OK +Room'
Test-Case 'unformatted partition' { $M.Parts += New-Part 1 2 'E' '' 60GB 0 } "D:\$iso = good" 'OK +Room.*partition 2 on disk 1 is not formatted', 'LOOK +Windows cannot read partition 2 on disk 1', 'NOT FORMATTED'
Test-Case 'no BitLocker command, use the other way' { $M.BitLocker = $null; $M.Cim.Win32_EncryptableVolume = @(@{ DriveLetter = 'C:'; ConversionStatus = 1 }, @{ DriveLetter = 'D:'; ConversionStatus = 0 }) } `
    "D:\$iso = good" 'OK +Drive D: is not encrypted', 'BitLocker ON'
Test-Case 'every Windows command fails' { $M.Broken = $true; $M.Answers = '1', 'yes' } "D:\$iso = good" 'LOOK +Secure Boot could not be read', 'LOOK +The disks could not be read', 'NEXT STEP: Change nothing yet'

Remove-Item -Recurse -Force $temp

# The script may only read. Four commands write, and each may stand there once.
$ast = [Management.Automation.Language.Parser]::ParseFile("$repo/tools/windows/buba-check.ps1", [ref]$null, [ref]$null)
$own = $ast.FindAll({ $args[0] -is [Management.Automation.Language.FunctionDefinitionAst] }, $true).Name
$writes = $ast.FindAll({ $args[0] -is [Management.Automation.Language.CommandAst] }, $true) | ForEach-Object { "$($_.GetCommandName())" } |
    Where-Object { $_ -and $own -notcontains $_ -and $_ -notmatch '^(Get|Test|Confirm|Read|Select|Where|Sort|ForEach|Measure|Write)-' } | Sort-Object
if ("$writes" -ne 'Copy-Item New-Item Set-Clipboard Set-Content') { $fails++; "FAIL commands that write: $writes" }
if ($blocks.Count -ne 2) { $fails++; "FAIL README.md should hold two GRUB texts, found $($blocks.Count)" }
if ($fails) { "$fails failed"; exit 1 }
'Windows check ok (stand-ins on Linux, not a real Windows)'
