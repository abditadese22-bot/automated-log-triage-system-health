#Requires -Version 5.1
# Run this file with & or -File. These functions supply sample Windows data
# in this script's scope. No external test framework or network is needed.
[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
$tool = Join-Path $PSScriptRoot '../src/SystemHealthTriage.ps1'
if (-not (Test-Path -LiteralPath $tool -PathType Leaf)) { throw 'Missing src/SystemHealthTriage.ps1' }
$sample = @{
    RamFree = 4MB
    DiskFree = 40GB
    Log = 'Empty'
    Count = 0
    Online = $true
    Probes = 0
    QueryOK = $false
}

function Get-CimInstance {
    [CmdletBinding()] param($ClassName, $Filter)
    if ($ClassName -eq 'Win32_OperatingSystem') {
        [pscustomobject]@{TotalVisibleMemorySize = 8MB; FreePhysicalMemory = $sample.RamFree}
    } elseif ($ClassName -eq 'Win32_LogicalDisk' -and $Filter -eq "DeviceID='C:'") {
        [pscustomobject]@{Size = 100GB; FreeSpace = $sample.DiskFree}
    } else { throw 'Unexpected CIM query' }
}
function Get-NetAdapter {
    [CmdletBinding()] param()
    if ($sample.Online) {
        [pscustomobject]@{Name = 'Ethernet'; Status = 'Up'; ifIndex = 7}
        [pscustomobject]@{Name = 'WiFi'; Status = 'Up'; ifIndex = 15}
    }
    [pscustomobject]@{Name = 'Spare'; Status = 'Down'; ifIndex = 20}
}
function Get-NetIPAddress {
    [CmdletBinding()] param($AddressFamily)
    # The Wi-Fi record deliberately comes first.
    [pscustomobject]@{InterfaceIndex = 15; IPAddress = '192.0.2.15'; AddressState = 'Preferred'}
    [pscustomobject]@{InterfaceIndex = 7; IPAddress = '192.0.2.7'; AddressState = 'Preferred'}
}
function Test-Connection {
    [CmdletBinding()] param($ComputerName, $Count, [switch]$Quiet)
    $sample.Probes += 1
    return $false
}
function Resolve-DnsName {
    [CmdletBinding()] param($Name, $Type, [switch]$DnsOnly)
    $sample.Probes += 1
    [pscustomobject]@{IPAddress = '192.0.2.8'}
}
function Get-WinEvent {
    [CmdletBinding()] param($FilterHashtable)
    $sample.QueryOK = $FilterHashtable.LogName -eq 'System' -and $FilterHashtable.Level -eq 2 -and
        ($FilterHashtable.EndTime - $FilterHashtable.StartTime).TotalHours -eq 24
    switch ($sample.Log) {
        'Empty' { Write-Error -ErrorId 'NoMatchingEventsFound' -Message 'No matches' }
        'Denied' { throw [System.UnauthorizedAccessException]::new('Test access denial') }
        'Error' { throw 'Test read failure' }
        'Events' {
            for ($i = 0; $i -lt $sample.Count; $i++) {
                [pscustomobject]@{
                    TimeCreated = $FilterHashtable.EndTime.AddMinutes(-$i)
                    Id = 8000 + $i
                    ProviderName = 'LabProvider'
                }
            }
        }
    }
}
function Assert-TriageResult {
    param([bool]$Passed, [string]$Description)
    if (-not $Passed) { throw "FAIL  $Description" }
    Write-Output "PASS  $Description"
}

$result = & $tool -SkipNetworkTests | Out-String
Assert-TriageResult ($sample.Probes -eq 0 -and $result.Contains('Ping and DNS | SKIPPED')) 'Skip both probes'
Assert-TriageResult ($result -notmatch '192\.0\.2\.|Computer \||User \||Ethernet|WiFi') 'Hide identifiers by default'
Assert-TriageResult $sample.QueryOK 'Filter the System log to level 2 over 24 hours'
Assert-TriageResult ($result.Contains('System log | NO MATCHES | 0 errors')) 'Separate zero matches from failed reads'
Assert-TriageResult ($result.Contains('RAM | HEALTHY | 50%') -and $result.Contains('C: | HEALTHY | 60%')) 'Compute memory and disk use'

$sample.Log = 'Denied'
$sample.RamFree = 2MB
$sample.DiskFree = 20GB
$result = & $tool -ShowIdentifiers | Out-String
Assert-TriageResult ($result.Contains('Ethernet | UP | IPv4 192.0.2.7') -and $result.Contains('WiFi | UP | IPv4 192.0.2.15') -and $result -notmatch 'Spare') 'Match each active adapter to its own address'
Assert-TriageResult ($sample.Probes -eq 2 -and $result.Contains('NO REPLY') -and $result.Contains('A RECORD FOUND')) 'Report ping and DNS independently'
Assert-TriageResult ($result.Contains('System log | ACCESS DENIED')) 'Recognize access denial'
Assert-TriageResult ($result.Contains('RAM | WARNING | 75%') -and $result.Contains('C: | WARNING | 80%')) 'Check the warning boundaries'

$sample.Log = 'Error'
$sample.RamFree = $null
$sample.DiskFree = 10GB
$sample.Online = $false
$result = & $tool -SkipNetworkTests | Out-String
Assert-TriageResult ($result.Contains('System log | UNAVAILABLE') -and $result -notmatch 'ACCESS DENIED') 'Keep other failures distinct'
Assert-TriageResult ($result.Contains('RAM | UNAVAILABLE') -and $result.Contains('C: | CRITICAL | 90%')) 'Continue after a missing counter'
Assert-TriageResult ($result.Contains('No adapters reported Up')) 'Report inactive adapters'

$sample.Log = 'Events'
$sample.Count = 10
$sample.RamFree = 0
$result = & $tool -SkipNetworkTests | Out-String
Assert-TriageResult ($result.Contains('RAM | CRITICAL | 100%') -and $result.Contains('REVIEW | 10 errors')) 'Handle zero free memory and ten errors'
$sample.Count = 11
$result = & $tool -SkipNetworkTests | Out-String
Assert-TriageResult ($result.Contains('WARNING | 11 errors') -and ([regex]::Matches($result, 'LabProvider')).Count -eq 5 -and $result.Contains('ID 8000') -and $result.Contains('ID 8004')) 'Count all errors and print only the newest five'
