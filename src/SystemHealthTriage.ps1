#Requires -Version 5.1
<#
.SYNOPSIS
    Show a local Windows support snapshot and recent System log errors.
.DESCRIPTION
    Author: Abdi Tadese Alemu
    The optional network probes send two pings to 1.1.1.1 and request an A
    record for example.com. The script makes no configuration changes.
.PARAMETER ShowIdentifiers
    Include computer name, user name, adapter names and IPv4 addresses.
.PARAMETER SkipNetworkTests
    Skip the ping and DNS probes. Local adapter details are still checked.
#>
[CmdletBinding()]
param(
    [switch]$ShowIdentifiers,
    [switch]$SkipNetworkTests
)

function Write-UsageSummary {
    param($Label, $Total, $Free, $UnitsPerGiB, $WarningAt)

    if ($null -eq $Total -or $null -eq $Free -or $Total -le 0 -or
        $Free -lt 0 -or $Free -gt $Total) {
        Write-Output "$Label | UNAVAILABLE | Invalid or missing counters"
        return
    }

    $used = [double]$Total - [double]$Free
    $percent = [math]::Round(100 * $used / $Total, 2)
    $status = if ($percent -ge 90) { 'CRITICAL' }
              elseif ($percent -ge $WarningAt) { 'WARNING' }
              else { 'HEALTHY' }

    Write-Output ('{0} | {1} | {2}% used | {3:N2} GiB used, {4:N2} free, {5:N2} total' -f
        $Label, $status, $percent, ($used / $UnitsPerGiB), ($Free / $UnitsPerGiB), ($Total / $UnitsPerGiB))
}

$checkTime = Get-Date
Write-Output "Windows system health | $($checkTime.ToString('yyyy-MM-dd HH:mm:ss zzz'))"
if ($ShowIdentifiers) {
    Write-Output "Computer | $env:COMPUTERNAME"
    Write-Output "User | $env:USERNAME"
}

# Windows reports physical memory in KiB and disk space in bytes.
try {
    $os = Get-CimInstance -ClassName Win32_OperatingSystem -ErrorAction Stop
    Write-UsageSummary -Label 'RAM' -Total $os.TotalVisibleMemorySize -Free $os.FreePhysicalMemory -UnitsPerGiB 1048576 -WarningAt 75
} catch {
    Write-Output 'RAM | UNAVAILABLE | Could not read operating system counters'
}
try {
    $disk = Get-CimInstance -ClassName Win32_LogicalDisk -Filter "DeviceID='C:'" -ErrorAction Stop
    Write-UsageSummary -Label 'C:' -Total $disk.Size -Free $disk.FreeSpace -UnitsPerGiB 1GB -WarningAt 80
} catch {
    Write-Output 'C: | UNAVAILABLE | Could not read the volume'
}

# Match addresses by interface index, even if Windows returns them out of order.
try {
    $adapters = @(Get-NetAdapter -ErrorAction Stop | Where-Object { $_.Status -eq 'Up' })
    if ($adapters.Count -eq 0) {
        Write-Output 'Network | No adapters reported Up'
    } else {
        $addresses = @(Get-NetIPAddress -AddressFamily IPv4 -ErrorAction Stop |
            Where-Object { $_.AddressState -eq 'Preferred' -and $_.IPAddress -notlike '127.*' })
        foreach ($adapter in $adapters) {
            $index = $adapter.ifIndex
            $ips = @($addresses | Where-Object { $_.InterfaceIndex -eq $index } |
                Select-Object -ExpandProperty IPAddress)
            $label = "Interface $index"
            if ($ShowIdentifiers) { $label = $adapter.Name }
            if ($ips.Count -eq 0) {
                Write-Output "$label | UP | No preferred IPv4 address"
            } elseif ($ShowIdentifiers) {
                Write-Output "$label | UP | IPv4 $($ips -join ', ')"
            } else {
                Write-Output "$label | UP | Preferred IPv4 addresses $($ips.Count)"
            }
        }
    }
} catch {
    Write-Output 'Network | UNAVAILABLE | Could not read adapter or IPv4 information'
}

if ($SkipNetworkTests) {
    Write-Output 'Ping and DNS | SKIPPED'
} else {
    try {
        if (Test-Connection -ComputerName '1.1.1.1' -Count 2 -Quiet -ErrorAction Stop) {
            Write-Output 'Ping 1.1.1.1 | REPLY'
        } else {
            Write-Output 'Ping 1.1.1.1 | NO REPLY'
        }
    } catch {
        Write-Output 'Ping 1.1.1.1 | CHECK FAILED'
    }
    try {
        $records = @(Resolve-DnsName -Name 'example.com' -Type A -DnsOnly -ErrorAction Stop |
            Where-Object { $_.IPAddress })
        if ($records.Count -gt 0) {
            Write-Output 'DNS example.com | A RECORD FOUND'
        } else {
            Write-Output 'DNS example.com | NO A RECORD'
        }
    } catch {
        Write-Output 'DNS example.com | LOOKUP FAILED'
    }
}

# Get-WinEvent can report an empty result as a NoMatchingEventsFound error.
$filter = @{ LogName = 'System'; Level = 2; StartTime = $checkTime.AddHours(-24); EndTime = $checkTime }
try {
    $events = @(Get-WinEvent -FilterHashtable $filter -ErrorAction Stop)
} catch [System.UnauthorizedAccessException] {
    Write-Output 'System log | ACCESS DENIED | Check log read permissions'
    return
} catch {
    if (($_.FullyQualifiedErrorId -split ',')[0] -eq 'NoMatchingEventsFound') {
        $events = @()
    } else {
        Write-Output 'System log | UNAVAILABLE | Query failed'
        return
    }
}

$status = if ($events.Count -eq 0) { 'NO MATCHES' }
          elseif ($events.Count -le 10) { 'REVIEW' }
          else { 'WARNING' }
Write-Output "System log | $status | $($events.Count) errors in the last 24 hours"
# The default Get-WinEvent order is newest first. Omit the full message text.
foreach ($item in ($events | Select-Object -First 5)) {
    Write-Output ('  {0:yyyy-MM-dd HH:mm:ss} | ID {1} | {2}' -f $item.TimeCreated, $item.Id, $item.ProviderName)
}
