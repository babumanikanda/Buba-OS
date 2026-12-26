# Buba OS check for Windows. Start it with buba-check.cmd (double-click), not alone.
#
# It only reads. It never changes partitions, BitLocker, Secure Boot, Grub2Win, boot entries, power
# settings or the registry. It deletes nothing and does not use the internet.
# It writes its report (buba-report.txt, next to this script) and, only after a "yes",
# the ISO file joined from its parts, the copy of the ISO file and the text on the clipboard.
# For Windows PowerShell 5.1. Keep this file ASCII.

# An ISO is good when its SHA-256 is in the file SHA256SUMS that came with it, or in this list.
$KnownBuilds = @{
    '16a15ae662571a1cdf66b04581edecd18da13cb78ed5dc7216b403d617644e57' = 'known build'
}
# These could stop while starting, or did not find the disk of some Intel laptops.
$OldBuilds = '36fd21feae429abf64534ea3bc36bb45695031c4c9092c9b1377d6742de1c082',
    '52519ec2f9f6024a2f1b4592abab10eb9ccbe5df4892afb3c51515273959dd3b',
    'a9256aa2ec4d2beb41832c6de6d86a8e1532a3ecbbbf6904b77efbce732350ab'
$Sums = @()
$IsoName = 'buba-os-x86_64.iso'
$ReportName = 'buba-report.txt'
$Room = 60GB

# Single quotes: PowerShell must not touch $iso_path and $isodev.
$IsoCode = @'
insmod part_gpt
insmod part_msdos
insmod ntfs
insmod fat
insmod exfat
insmod iso9660
insmod loopback
insmod search_fs_file
set iso_path=/buba-os-x86_64.iso
export iso_path
search --no-floppy --set=isodev --file $iso_path
if [ -n "$isodev" ] ; then
  loopback buba ($isodev)$iso_path
  set root=(buba)
  configfile /boot/grub/loopback.cfg
else
  echo "GRUB cannot see $iso_path on any disk. Disks it can see:"
  ls
  sleep 60
fi
'@
$InstalledCode = @'
insmod part_gpt
insmod part_msdos
insmod ext2
search --no-floppy --set=root --label BUBA_ROOT
configfile /boot/grub/grub.cfg
'@

$Report = @()
$WinLetter = "$env:SystemDrive".TrimEnd(':')
if (-not $WinLetter) { $WinLetter = 'C' }

# ---------- small helpers ----------

function Say([string]$Text = '', [string]$Color = 'Gray') {
    # One line for the screen and for the report file.
    $script:Report += $Text
    Write-Host $Text -ForegroundColor $Color
}

function Read-Safe([scriptblock]$Code, $Fallback = 'unknown') {
    # One failing command must not stop the report.
    try { $answer = & $Code } catch { $answer = $null }
    if ($null -eq $answer) { $Fallback } else { $answer }
}

function Get-RegValue([string]$Path, [string]$Name) {
    (Get-ItemProperty -LiteralPath $Path -Name $Name -ErrorAction Stop).$Name
}

function Format-GB($Bytes) { '{0:0.#} GB' -f ($Bytes / 1GB) }

function Hide-User([string]$Path) { $Path -replace '^[A-Za-z]:\\Users\\[^\\]+', '~' }

function Format-Device($Device) {
    # Name and PCI number, for example [10DE:1F99]. The rest of the device ID is left out.
    $id = if ("$($Device.PNPDeviceID)" -match 'VEN_(\w{4})&DEV_(\w{4})') { " [$($Matches[1]):$($Matches[2])]" }
    "$($Device.Name)$id"
}

function Confirm-Yes([string]$Question) {
    while ($true) {
        $answer = "$(Read-Host "$Question Type yes or no")".Trim()
        if ($answer -match '^(y|yes)$') { return $true }
        if ($answer -match '^(n|no)?$') { return $false }
    }
}

function Save-Report {
    $file = "$PSScriptRoot\$ReportName"
    try {
        Set-Content -LiteralPath $file -Value $script:Report -Encoding UTF8 -ErrorAction Stop
        Write-Host "The report is saved as $ReportName, next to buba-check.cmd." -ForegroundColor Cyan
    } catch { Write-Host "The report file could not be written. Take photos of this window." -ForegroundColor Yellow }
}

# ---------- read the computer ----------

function Get-BitLockerState {
    # Letter -> 'off' or 'ON (...)'. "Protection off" is not enough: only FullyDecrypted can be read by GRUB.
    $state = @{}
    try {
        foreach ($v in Get-BitLockerVolume -ErrorAction Stop) {
            if ("$($v.MountPoint)" -notmatch '^([A-Za-z]):') { continue }
            $letter = $Matches[1]
            $state[$letter] = if ("$($v.VolumeStatus)" -eq 'FullyDecrypted') { 'off' }
                elseif ("$($v.LockStatus)" -eq 'Locked') { 'ON (locked)' } else { "ON ($($v.VolumeStatus))" }
        }
    } catch {
        $volumes = @(Read-Safe { Get-CimInstance -Namespace 'root/cimv2/Security/MicrosoftVolumeEncryption' `
            -ClassName Win32_EncryptableVolume -ErrorAction Stop } @())
        foreach ($v in $volumes) {
            if ("$($v.DriveLetter)" -notmatch '^([A-Za-z]):' -or $null -eq $v.ConversionStatus) { continue }
            $state[$Matches[1]] = if ($v.ConversionStatus -eq 0) { 'off' } else { 'ON' }
        }
    }
    $state
}

function Get-DiskList {
    $bitLocker = Get-BitLockerState
    $ldm = '{5808c8aa-7e8f-42e0-85d2-e1e90434cfb3}', '{af9b60a0-1431-4f62-bc68-3311714a69ad}'
    $linux = '{0fc63daf-8483-4772-8e79-3d69d8477de4}'
    foreach ($disk in @(Read-Safe { Get-Disk -ErrorAction Stop | Sort-Object Number } @())) {
        $raw = @(Read-Safe { Get-Partition -DiskNumber $disk.Number -ErrorAction Stop | Sort-Object Offset } @())
        $kinds = @(Read-Safe { Get-CimInstance Win32_DiskPartition -Filter "DiskIndex=$($disk.Number)" -ErrorAction Stop } @())
        $dynamic = @($raw | Where-Object { $_.MbrType -eq 66 -or $ldm -contains "$($_.GptType)" }).Count -gt 0 -or
            @($kinds | Where-Object { "$($_.Type)" -match 'Logical Disk Manager' }).Count -gt 0
        $parts = foreach ($p in $raw) {
            $letter = if ("$($p.DriveLetter)" -match '[A-Za-z]') { $Matches[0] } else { '' }
            $vol = Read-Safe { Get-Volume -Partition $p -ErrorAction Stop } $null
            $fs = "$(if ($vol.FileSystem) { $vol.FileSystem } else { $vol.FileSystemType })" -replace '^(RAW|Unknown)$', ''
            $label = if ($env:USERNAME, $env:COMPUTERNAME -contains $vol.FileSystemLabel) { '(hidden)' } else { "$($vol.FileSystemLabel)" }
            $lock = if (-not $letter) { '' } elseif ($bitLocker[$letter]) { $bitLocker[$letter] } else { 'unknown' }
            $linuxPart = $p.MbrType -eq 131 -or "$($p.GptType)" -eq $linux
            $shrink = $null
            if ($letter -and $fs -eq 'NTFS' -and $letter -ne $WinLetter -and -not $dynamic) {
                Write-Host "Checking how far drive ${letter}: can be shrunk. This can take some minutes..."
                $min = Read-Safe { (Get-PartitionSupportedSize -DiskNumber $disk.Number `
                    -PartitionNumber $p.PartitionNumber -ErrorAction Stop).SizeMin } $null
                if ($null -ne $min) { $shrink = $p.Size - $min }
            }
            [pscustomobject]@{
                Disk = $disk.Number; Number = $p.PartitionNumber; Letter = $letter; Label = $label
                Type = "$($p.Type)"; FileSystem = $fs; Size = $p.Size; Free = $vol.SizeRemaining; Shrink = $shrink
                BitLocker = $lock; Offset = $p.Offset; Extended = 5, 15 -contains $p.MbrType; Linux = $linuxPart
                Unformatted = -not $fs -and -not $linuxPart -and $lock -notlike 'ON*' -and -not $dynamic -and
                    5, 15 -notcontains $p.MbrType -and 'Reserved', 'System', 'Recovery' -notcontains "$($p.Type)"
            }
        }
        [pscustomobject]@{
            Number = $disk.Number; Model = "$($disk.FriendlyName)".Trim(); Size = $disk.Size; Bus = "$($disk.BusType)"
            Style = "$($disk.PartitionStyle)"; Dynamic = $dynamic; Health = "$($disk.HealthStatus)"
            Unallocated = $disk.LargestFreeExtent; Parts = @($parts)
            Windows = @($parts | Where-Object { $_.Letter -eq $WinLetter }).Count -gt 0
        }
    }
}

function Get-Grub2Win {
    $folder = 'C:\grub2'
    if (-not (Test-Path -LiteralPath $folder)) { return 'not found' }
    $files = @(Get-ChildItem -LiteralPath $folder -Recurse -Depth 1 -File -ErrorAction SilentlyContinue)
    foreach ($f in $files | Where-Object { $_.Name -like 'grub2win*.exe' }) {
        if ("$($f.VersionInfo.FileVersion)" -match '\d+(\.\d+)+') { return $Matches[0] }
    }
    foreach ($f in $files | Where-Object { '.cfg', '.txt', '.ini', '.log' -contains $_.Extension }) {
        $hit = $f | Select-String -Pattern 'grub2win\D{0,40}(\d+(\.\d+){2,3})' -List
        if ($hit) { return $hit.Matches[0].Groups[1].Value }
    }
    'found, version not known'
}

function Get-Build([string]$Hash) {
    if ($OldBuilds -contains $Hash) { return }
    if ($KnownBuilds[$Hash]) { $KnownBuilds[$Hash] } elseif ($Sums -contains $Hash) { 'same as SHA256SUMS' }
}

function Get-IsoInfo([string]$Path) {
    $size = Read-Safe { (Get-Item -LiteralPath $Path -ErrorAction Stop).Length } 0
    Write-Host "Checking the ISO file $(Hide-User $Path) ($(Format-GB $size)). This takes 1 or 2 minutes. Please wait..."
    $hash = Read-Safe { (Get-FileHash -LiteralPath $Path -Algorithm SHA256 -ErrorAction Stop).Hash }
    [pscustomobject]@{
        Path = $Path; Size = $size; Hash = "$hash".ToLower(); Build = Get-Build "$hash"; Old = $OldBuilds -contains "$hash"
        Letter = $Path.Substring(0, 1); Top = $Path -match '^[A-Za-z]:\\[^\\]+$'; NameOk = $Path -like "*\$IsoName"
    }
}

function Get-SearchFolder {
    # Next to the script and one folder above it (after "Extract All"), in Downloads, one folder below them,
    # and the top folder of each drive.
    $downloads = Read-Safe { Get-RegValue 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\User Shell Folders' `
        '{374DE290-123F-4565-9164-39C4925E467B}' } "$env:USERPROFILE\Downloads"
    $folders = foreach ($top in $PSScriptRoot, ($PSScriptRoot -replace '\\[^\\]+$', ''), $downloads) {
        if ($top -notlike '?:\*') { continue }
        $top
        Read-Safe { Get-ChildItem -LiteralPath $top -Directory -ErrorAction Stop | ForEach-Object { "$($top.TrimEnd('\'))\$($_.Name)" } } @()
    }
    $drives = @(Read-Safe { Get-PSDrive -PSProvider FileSystem -ErrorAction Stop |
        Where-Object { $_.Name -match '^[A-Za-z]$' } | ForEach-Object { "$($_.Name):\" } } @())
    @($folders) + $drives | Select-Object -Unique
}

function Join-Iso([string[]]$Folders) {
    # A file of a GitHub release must be smaller than 2 GB, so the ISO comes in parts there: ...iso.001, ...iso.002
    foreach ($folder in $Folders) {
        $folder = $folder.TrimEnd('\')
        $parts = @(Read-Safe { Get-ChildItem -LiteralPath "$folder\" -Filter "$IsoName.0*" -File -ErrorAction Stop | Sort-Object Name } @())
        if (-not $parts -or (Test-Path -LiteralPath "$folder\$IsoName")) { continue }
        $listed = @(Read-Safe { Get-Content -LiteralPath "$folder\SHA256SUMS" -ErrorAction Stop } @() |
            Where-Object { "$_" -match "($([regex]::Escape($IsoName))\.0\d\d)\s*$" } | ForEach-Object { $Matches[1] })
        $missing = @($listed | Where-Object { $parts.Name -notcontains $_ })
        if ($missing -or $parts.Count -lt 2) {
            Write-Host "A part of the ISO is missing in $(Hide-User $folder)$(if ($missing) { ": $($missing -join ', ')" }). Download it too, then start this check again." -ForegroundColor Yellow
            continue
        }
        $size = ($parts | Measure-Object Length -Sum).Sum
        $drive = $Disks | ForEach-Object { $_.Parts } | Where-Object { $_.Letter -eq $folder.Substring(0, 1) } | Select-Object -First 1
        if ($drive -and $drive.Free -lt $size + 1GB) {
            Write-Host "The ISO is here in parts, but drive $($drive.Letter): needs $(Format-GB ($size + 1GB)) of free space to join them." -ForegroundColor Yellow
            continue
        }
        if (-not (Confirm-Yes "The ISO is here in $($parts.Count) parts ($(Hide-User $folder)). Join them into one file of $(Format-GB $size)?")) { continue }
        Write-Host 'Joining. This can take some minutes. Do not close this window...'
        try {
            $out = (New-Item -ItemType File -Path "$folder\$IsoName" -ErrorAction Stop).OpenWrite()
            try {
                foreach ($p in $parts) { $in = $p.OpenRead(); try { $in.CopyTo($out, 4MB) } finally { $in.Dispose() } }
            } finally { $out.Dispose() }
        } catch { Write-Host "Joining failed: $($_.Exception.Message)" -ForegroundColor Red }
    }
}

function Find-Iso([string[]]$Folders) {
    $script:Sums = @(foreach ($folder in $Folders) {
        Read-Safe { Get-Content -LiteralPath "$($folder.TrimEnd('\'))\SHA256SUMS" -ErrorAction Stop } @() |
            Where-Object { "$_" -match '^([0-9a-fA-F]{64})\s' } | ForEach-Object { $_.Substring(0, 64) }
    })
    $seen = @{}
    foreach ($folder in $Folders) {
        $names = @(Read-Safe { Get-ChildItem -LiteralPath $folder -Filter 'buba-os*.iso' -File -ErrorAction Stop } @())
        foreach ($n in $names) {
            $path = "$($folder.TrimEnd('\'))\$($n.Name)"
            if (-not $seen[$path]) { $seen[$path] = $true; Get-IsoInfo $path }
        }
    }
}

# ---------- result ----------

function Mark([string]$Kind, [string]$Text, [switch]$AskFirst) {
    if ($AskFirst) { $script:MustAsk = $true }
    Say ('{0,-5}{1}' -f $Kind, $Text) (@{ OK = 'Green'; FIX = 'Red'; LOOK = 'Yellow' }[$Kind])
}

function Get-DriveProblem([string]$Letter) {
    # Empty text: the boot menu can read this drive.
    $drive = $Disks | ForEach-Object { $_.Parts } | Where-Object { $_.Letter -eq $Letter } | Select-Object -First 1
    if (-not $drive) { 'could not be checked' }
    elseif ($drive.BitLocker -like 'ON*') { 'is encrypted by BitLocker' }
    elseif ('NTFS', 'exFAT', 'FAT32' -notcontains $drive.FileSystem) { 'is not NTFS, exFAT or FAT32' }
    elseif ($drive.BitLocker -ne 'off') { 'has an unknown BitLocker state' }
    else { '' }
}

function Get-ReadyIso {
    $Isos | Where-Object { $_.Top -and $_.NameOk -and $_.Build -and -not (Get-DriveProblem $_.Letter) } | Select-Object -First 1
}

function Get-CopyTarget([long]$Size) {
    # Drives that can hold the ISO, best first: not USB, then the Windows disk, which is an SSD in most laptops
    # and makes the start and the installation much faster, then most free space.
    $found = foreach ($disk in $Disks | Where-Object { -not $_.Dynamic }) {
        foreach ($p in $disk.Parts | Where-Object { $_.Letter -and 'System', 'Recovery' -notcontains $_.Type }) {
            if ((Get-DriveProblem $p.Letter) -or $p.Free -lt $Size + 1GB) { continue }
            if ($p.FileSystem -eq 'FAT32' -and $Size -ge 4GB) { continue }
            $p | Select-Object *, @{ n = 'Windows'; e = { $disk.Windows } }, @{ n = 'Usb'; e = { $disk.Bus -eq 'USB' } },
                @{ n = 'Model'; e = { $disk.Model } }
        }
    }
    $found | Sort-Object Usb, @{ e = 'Windows'; Descending = $true }, @{ e = 'Free'; Descending = $true }
}

function Show-Result {
    $script:MustAsk = $false
    Say; Say 'RESULT' 'White'
    if ($SecureBoot -eq 'off') { Mark OK 'Secure Boot is off.' }
    elseif ($SecureBoot -eq 'on') {
        Mark FIX 'Secure Boot is on. Buba OS cannot start with it. Ask first, do not change it yet: the BitLocker recovery key must be saved before.' -AskFirst
    } else { Mark LOOK 'Secure Boot could not be read.' -AskFirst }

    if ($Firmware -eq 'UEFI') { Mark OK 'The laptop starts in UEFI mode.' }
    elseif ($Firmware -eq 'unknown') { Mark LOOK 'The start mode (UEFI or old BIOS) could not be read.' -AskFirst }
    else { Mark LOOK "The start mode is $Firmware, not UEFI. Ask first." -AskFirst }

    # The ISO file and its drive
    $good = @($Isos | Where-Object { $_.Build })
    $ready = Get-ReadyIso
    $target = if ($good) { Get-CopyTarget $good[0].Size | Select-Object -First 1 }
    # The boot menu takes the first drive that has the file, so a bad one is a problem even next to a good one.
    $bad = @($Isos | Where-Object { $_.Top -and $_.NameOk -and -not $_.Build })
    foreach ($f in $bad) { Mark FIX "$($f.Path) is $(if ($f.Old) { 'an older build' } else { 'damaged or not known' }). Do not start it. Rename it or remove it yourself." }
    if (-not $Isos) { Mark FIX "$IsoName was not found. Download it, unzip it in Downloads, then start this check again." }
    elseif (-not $good) { Mark FIX 'No good ISO file was found. Download the newest one, unzip it, then start this check again.' }
    elseif ($ready) {
        Mark OK "The ISO is good and in the right place: $($ready.Path)"
        Mark OK "Drive $($ready.Letter): is not encrypted, the boot menu can read it."
    } else {
        $placed = $good | Where-Object { $_.Top -and $_.NameOk } | Select-Object -First 1
        $or = if ($target) { " Or copy the ISO to drive $($target.Letter): (question below)." }
        if ($placed) {
            $problem = Get-DriveProblem $placed.Letter
            Mark $(if ($problem -match 'could not|unknown') { 'LOOK' } else { 'FIX' }) "Drive $($placed.Letter): $problem, so the boot menu may not read the ISO there. Ask first, do not change it yet.$or" -AskFirst:(-not $target)
        } elseif ($target) { Mark FIX "The ISO is good, but it is not in the top folder of a drive with the name $IsoName. Say yes to the copy question below." }
        else { Mark FIX 'The ISO is good, but no drive is right for it (not encrypted, enough free space). Ask first.' -AskFirst }
    }

    # The disks
    if (-not $Disks) { Mark LOOK 'The disks could not be read.' -AskFirst }
    foreach ($d in $Disks) {
        if ($d.Dynamic) { Mark FIX "STOP: disk $($d.Number) is a dynamic disk. Do not install Buba OS there. Ask first." -AskFirst }
        if ($d.Bus -eq 'USB') { Mark LOOK "Disk $($d.Number) is a USB disk. The boot menu may not see it." }
        if ($d.Health -and $d.Health -ne 'Healthy') { Mark LOOK "Disk $($d.Number) reports a problem ($($d.Health)). Save your files on another disk first." }
        foreach ($p in $d.Parts | Where-Object { $_.Unformatted }) {
            Mark LOOK "Windows cannot read partition $($p.Number) on disk $($d.Number) ($(Format-GB $p.Size)). It can be empty or hold Linux. Do not format it."
        }
    }

    # Room for the new partition. 1 percent less is fine, Windows rounds.
    $places = foreach ($d in $Disks | Where-Object { -not $_.Dynamic } | Sort-Object { $_.Bus -eq 'USB' }, Windows) {
        $ext = $d.Parts | Where-Object { $_.Extended } | Select-Object -First 1
        $main = @($d.Parts | Where-Object { -not $ext -or $_.Extended -or $_.Offset -lt $ext.Offset -or $_.Offset -ge $ext.Offset + $ext.Size })
        $full = $d.Style -eq 'MBR' -and $main.Count -ge 4
        foreach ($p in $d.Parts | Where-Object { $_.Unformatted -and $_.Size -ge 0.99 * $Room }) {
            [pscustomobject]@{ Disk = $d.Number; Full = $false; Text = "partition $($p.Number) on disk $($d.Number) is not formatted ($(Format-GB $p.Size))" }
        }
        if ($d.Unallocated -ge 0.99 * $Room) {
            [pscustomobject]@{ Disk = $d.Number; Full = $full; Text = "disk $($d.Number) has $(Format-GB $d.Unallocated) unallocated" }
        }
        foreach ($p in $d.Parts | Where-Object { $_.Shrink -ge $Room }) {
            [pscustomobject]@{ Disk = $d.Number; Full = $full; Text = "drive $($p.Letter): on disk $($d.Number) can shrink by $(Format-GB $p.Shrink)" }
        }
    }
    $place = $places | Sort-Object Full | Select-Object -First 1
    if (-not $place) { Mark LOOK "Room for a $(Format-GB $Room) partition was not found or could not be read. Do not delete or shrink anything yet. Ask first." }
    elseif ($place.Full) { Mark LOOK "Disk $($place.Disk) is MBR and has 4 partitions already. Do not add one: Windows would make the disk dynamic. Ask first." }
    else { Mark OK "Room for a $(Format-GB $Room) partition: $($place.Text)." }

    if ($FastStartup -eq 'off') { Mark OK 'Fast Startup is off.' }
    else { Mark LOOK "Fast Startup is $(if ($FastStartup -eq 'on') { 'on' } else { 'not known' }). To start Buba OS use Restart, not Shut down." }
    if ($Grub2Win -eq 'not found') { Mark LOOK 'Grub2Win was not found in C:\grub2.' }

    Say
    Say ('NEXT STEP: ' + $(if ($MustAsk) { "Change nothing yet. Send $ReportName in the chat and ask." }
        elseif (-not $good) { 'Download the newest ISO, unzip it in Downloads, then start this check again.' }
        elseif ($bad) { "Rename or remove $($bad[0].Path) yourself, then start this check again." }
        elseif (-not $ready) { 'Say yes to the copy question below.' }
        elseif ($Grub2Win -eq 'not found') { "Send $ReportName in the chat and ask about Grub2Win." }
        else { 'Take the Grub2Win code (question below), add it in Grub2Win, then use Restart.' })) 'White'
}

# ---------- the two steps that write, each after a yes ----------

function Copy-Iso {
    $source = $Isos | Where-Object { $_.Build } | Select-Object -First 1
    if (-not $source -or (Get-ReadyIso)) { return }
    $targets = @(Get-CopyTarget $source.Size)
    if (-not $targets) { return }
    Write-Host ''
    Write-Host 'COPY THE ISO: where should it go? The first one is the best.' -ForegroundColor White
    for ($i = 0; $i -lt $targets.Count; $i++) {
        $t = $targets[$i]
        $note = if ($t.Windows) { ', Windows disk' } elseif ($t.Usb) { ', USB disk' }
        Write-Host "  $($i + 1) = drive $($t.Letter): $($t.Label), $(Format-GB $t.Free) free, $($t.Model)$note"
    }
    $pick = "$(Read-Host 'Type the number, or press Enter to skip')".Trim()
    if ($pick -notmatch '^\d{1,2}$' -or [int]$pick -lt 1 -or [int]$pick -gt $targets.Count) { Write-Host 'Nothing was copied.'; return }
    $to = "$($targets[[int]$pick - 1].Letter):\$IsoName"
    if (Test-Path -LiteralPath $to) {
        Write-Host "$to is there already, but it is a different file. This tool does not replace it. Rename the old file yourself, then start again." -ForegroundColor Yellow
        return
    }
    if (-not (Confirm-Yes "Copy the ISO ($(Format-GB $source.Size)) to $to now?")) { Write-Host 'Nothing was copied.'; return }
    Write-Host 'Copying. This can take some minutes. Do not close this window...'
    try { Copy-Item -LiteralPath $source.Path -Destination $to -ErrorAction Stop }
    catch { Write-Host "The copy failed: $($_.Exception.Message)" -ForegroundColor Red; return }
    $copy = Get-IsoInfo $to
    $script:Isos = @($script:Isos) + $copy
    if ($copy.Hash -eq $source.Hash) { Write-Host 'The copy is good.' -ForegroundColor Green }
    else { Write-Host 'The copy is damaged. Do not start it.' -ForegroundColor Red }
    $script:Report = $script:Report[0..($FactLines - 1)]    # the old result is out of date
    Say "Copied to ${to}: $(if ($copy.Build) { 'SHA-256 OK' } else { 'WRONG SHA-256' })"
    Show-Result
    Save-Report
}

function Copy-GrubCode {
    Write-Host ''
    Write-Host 'CODE FOR GRUB2WIN' -ForegroundColor White
    Write-Host '  1 = start Buba OS from the ISO file (now)'
    Write-Host '  2 = start Buba OS from its own partition (later, after the install)'
    $pick = "$(Read-Host 'Type 1 or 2, or press Enter to skip')".Trim()
    if ('1', '2' -notcontains $pick) { Write-Host 'The clipboard was not changed.'; return }
    if (-not (Confirm-Yes 'Put this code on the clipboard now? It replaces what you copied before.')) { Write-Host 'The clipboard was not changed.'; return }
    $code = if ($pick -eq '1') { $IsoCode } else { $InstalledCode }
    $title = if ($pick -eq '1') { 'Buba OS live' } else { 'Buba OS' }
    try { Set-Clipboard -Value ($code -replace "`r?`n", "`r`n") -ErrorAction Stop }
    catch { Write-Host 'The clipboard did not work. Here is the code, copy it by hand:'; Write-Host $code; return }
    Write-Host 'The code is on the clipboard. Now do this:' -ForegroundColor Green
    Write-Host '  1. Open Grub2Win. Click "Manage Boot Menu", then "Add A New Entry". Do NOT use "Import ISO".'
    Write-Host "  2. Type: Custom Code. Title: $title"
    Write-Host '  3. Click "Edit Custom Code". Remove what is in it, press Ctrl+V, then File > Save and File > Exit.'
    Write-Host '  4. Click OK, then Apply, then OK on the main window.'
    Write-Host "  5. In Windows choose Restart, not Shut down. In the boot menu choose $title."
}

# ---------- main ----------

Write-Host 'Buba OS check. It only reads. It asks before it copies something.' -ForegroundColor White
Write-Host 'If this window stands still after a mouse click, press the Esc key once.'
Write-Host ''
Write-Host 'Reading the computer...'

$os = Read-Safe { Get-CimInstance Win32_OperatingSystem -ErrorAction Stop } $null
$pc = Read-Safe { Get-CimInstance Win32_ComputerSystem -ErrorAction Stop } $null
$cpu = Read-Safe { (Get-CimInstance Win32_Processor -ErrorAction Stop | ForEach-Object { "$($_.Name)".Trim() }) -join '; ' }
$gpu = Read-Safe { (Get-CimInstance Win32_VideoController -ErrorAction Stop | ForEach-Object { Format-Device $_ }) -join '; ' }
$wifi = Read-Safe { (Get-CimInstance Win32_NetworkAdapter -ErrorAction Stop | Where-Object {
        "$($_.Name) $($_.NetConnectionID)" -match 'Wi-?Fi|Wireless|WLAN|802\.11' -and $_.Name -notmatch 'Virtual|Bluetooth' } |
    ForEach-Object { Format-Device $_ }) -join '; ' }
$release = Read-Safe { Get-RegValue 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion' 'DisplayVersion' } ''
$Firmware = Read-Safe { @{ 1 = 'old BIOS'; 2 = 'UEFI' }[[int](Get-RegValue 'HKLM:\SYSTEM\CurrentControlSet\Control' 'PEFirmwareType')] }
if ($Firmware -eq 'unknown' -and $env:firmware_type) { $Firmware = @{ UEFI = 'UEFI'; Legacy = 'old BIOS' }[$env:firmware_type] }
$SecureBoot = Read-Safe { if (Confirm-SecureBootUEFI -ErrorAction Stop) { 'on' } else { 'off' } }
if ($SecureBoot -eq 'unknown') {
    $SecureBoot = Read-Safe { @{ 0 = 'off'; 1 = 'on' }[[int](Get-RegValue 'HKLM:\SYSTEM\CurrentControlSet\Control\SecureBoot\State' 'UEFISecureBootEnabled')] }
}
if ($SecureBoot -eq 'unknown' -and $Firmware -eq 'old BIOS') { $SecureBoot = 'off' }
$FastStartup = Read-Safe { @{ 0 = 'off'; 1 = 'on' }[[int](Get-RegValue 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Power' 'HiberbootEnabled')] }
$Grub2Win = Read-Safe { Get-Grub2Win }

Write-Host 'Reading the disks...'
$Disks = @(Get-DiskList)
$Folders = @(Get-SearchFolder)
Join-Iso $Folders
$Isos = @(Find-Iso $Folders)

Write-Host ''
Say "Buba OS check, $(Get-Date -Format 'yyyy-MM-dd HH:mm')" 'White'
Say "Windows: $(if ($os) { "$($os.Caption) $release, build $($os.BuildNumber), $($os.OSArchitecture)" } else { 'unknown' })"
Say "Laptop: $(if ($pc) { "$(($pc.Manufacturer, $pc.Model, $pc.SystemFamily | Where-Object { $_ }) -join ' '), RAM $('{0:0}' -f ($pc.TotalPhysicalMemory / 1GB)) GB" } else { 'unknown' })"
Say "CPU: $cpu"
Say "Graphics: $gpu"
Say "Wi-Fi: $wifi"
Say "Start mode: $Firmware, Secure Boot $SecureBoot, Fast Startup $FastStartup"
Say "Grub2Win: $Grub2Win"
foreach ($d in $Disks) {
    Say
    Say ("Disk $($d.Number): $($d.Model), $(Format-GB $d.Size), $($d.Bus), $($d.Style), $(if ($d.Dynamic) { 'DYNAMIC' } else { 'basic' }), " +
        "$($d.Health)$(if ($d.Windows) { ' (Windows disk)' })")
    foreach ($p in $d.Parts) {
        $line = "  $($p.Number) $(if ($p.Letter) { "$($p.Letter):" } else { '--' })"
        if ($p.Label) { $line += " `"$($p.Label)`"" }
        $line += " $($p.Type) $(if ($p.Linux) { 'Linux' } elseif ($p.Unformatted) { 'NOT FORMATTED (RAW)' } else { $p.FileSystem })".TrimEnd()
        $line += ", $(Format-GB $p.Size)"
        if ($p.FileSystem -and $p.Letter) { $line += ", free $(Format-GB $p.Free)" }
        if ($null -ne $p.Shrink) { $line += ", can shrink by $(Format-GB $p.Shrink)" }
        elseif ($p.Letter) { $line += ", shrink not $(if ($p.Letter -eq $WinLetter) { 'checked (Windows drive)' } else { 'known' })" }
        if ($p.Letter) { $line += ", BitLocker $($p.BitLocker)" }
        Say $line
    }
    Say "  Unallocated (largest piece): $(Format-GB $d.Unallocated)"
}
Say
Say "ISO files: $(if (-not $Isos) { 'none found' })".TrimEnd()
foreach ($f in $Isos) {
    Say "  $(Hide-User $f.Path), $(Format-GB $f.Size), $(if ($f.Build) { "SHA-256 OK ($($f.Build))" } elseif ($f.Old) { 'OLDER BUILD' } else { "WRONG SHA-256 $($f.Hash)" })"
}
$FactLines = $Report.Count

Show-Result
Write-Host ''
Save-Report
Copy-Iso
Copy-GrubCode
Write-Host ''
Write-Host "Done. Send the file $ReportName in the chat. You can close this window now." -ForegroundColor White
