# ============================================================

# Automated Log Triage & System Health Tool

# Author: Abdi Tadese Alemu

# Purpose: Perform basic Windows system health checks

#          for IT support and troubleshooting.

# ============================================================

Clear-Host

Write-Host "========================================="

Write-Host "   WINDOWS SYSTEM HEALTH TRIAGE TOOL"

Write-Host "========================================="

Write-Host ""

$ComputerName = $env:COMPUTERNAME

$CurrentUser  = $env:USERNAME

$CheckTime    = Get-Date

Write-Host "Computer Name : $ComputerName"

Write-Host "Current User  : $CurrentUser"

Write-Host "Check Time    : $CheckTime"

Write-Host ""

Write-Host "System health check started successfully."

# =========================

# MEMORY HEALTH CHECK

# =========================

Write-Host ""

Write-Host "----- MEMORY HEALTH -----"

$OS = Get-CimInstance Win32_OperatingSystem

$TotalRAM = [math]::Round($OS.TotalVisibleMemorySize / 1MB, 2)

$FreeRAM = [math]::Round($OS.FreePhysicalMemory / 1MB, 2)

$UsedRAM = [math]::Round($TotalRAM - $FreeRAM, 2)

$MemoryUsage = [math]::Round(($UsedRAM / $TotalRAM) * 100, 2)

Write-Host "Total RAM : $TotalRAM GB"

Write-Host "Used RAM  : $UsedRAM GB"

Write-Host "Free RAM  : $FreeRAM GB"

Write-Host "RAM Usage : $MemoryUsage %"

if ($MemoryUsage -ge 90) {

    Write-Host "Status    : CRITICAL - High memory usage"

}

elseif ($MemoryUsage -ge 75) {

    Write-Host "Status    : WARNING - Memory usage elevated"

}

else {

    Write-Host "Status    : HEALTHY"

}

# =========================

# DISK HEALTH CHECK

# =========================

Write-Host ""

Write-Host "----- DISK HEALTH -----"

$Disk = Get-CimInstance Win32_LogicalDisk -Filter "DeviceID='C:'"

$TotalDisk = [math]::Round($Disk.Size / 1GB, 2)

$FreeDisk = [math]::Round($Disk.FreeSpace / 1GB, 2)

$UsedDisk = [math]::Round($TotalDisk - $FreeDisk, 2)

$DiskUsage = [math]::Round(($UsedDisk / $TotalDisk) * 100, 2)

Write-Host "C: Total : $TotalDisk GB"

Write-Host "C: Used  : $UsedDisk GB"

Write-Host "C: Free  : $FreeDisk GB"

Write-Host "Disk Use : $DiskUsage %"

if ($DiskUsage -ge 90) {

    Write-Host "Status   : CRITICAL - Disk almost full"

}

elseif ($DiskUsage -ge 80) {

    Write-Host "Status   : WARNING - Disk space running low"

}

else {

    Write-Host "Status   : HEALTHY"
}

# =========================

# NETWORK DIAGNOSTICS

# =========================

Write-Host ""

Write-Host "----- NETWORK DIAGNOSTICS -----"

$ActiveAdapter = Get-NetAdapter |

    Where-Object { $_.Status -eq "Up" } |

    Select-Object -First 1

if ($ActiveAdapter) {

    Write-Host "Active Adapter : $($ActiveAdapter.Name)"

    Write-Host "Connection     : UP"

}

else {

    Write-Host "Connection     : DOWN"

}

$IPv4 = Get-NetIPAddress -AddressFamily IPv4 |

    Where-Object {

        $_.IPAddress -notlike "127.*" -and

        $_.PrefixOrigin -ne "WellKnown"

    } |

    Select-Object -First 1

if ($IPv4) {

    Write-Host "IPv4 Address   : $($IPv4.IPAddress)"

}

else {

    Write-Host "IPv4 Address   : Not detected"

}

Write-Host ""

Write-Host "Testing internet connectivity..."

$InternetTest = Test-Connection -ComputerName "1.1.1.1" -Count 2 -Quiet

if ($InternetTest) {

    Write-Host "Internet       : REACHABLE"

}

else {

    Write-Host "Internet       : UNREACHABLE"

}

Write-Host ""

Write-Host "Testing DNS resolution..."

try {

    $null = Resolve-DnsName "example.com" -ErrorAction Stop

    Write-Host "DNS            : WORKING"

}

catch {

    Write-Host "DNS            : FAILED"
}

# =========================

# WINDOWS EVENT LOG TRIAGE

# =========================

Write-Host ""

Write-Host "----- WINDOWS EVENT LOG TRIAGE -----"

$StartTime = (Get-Date).AddHours(-24)

try {

    $SystemErrors = Get-WinEvent -FilterHashtable @{

        LogName   = "System"

        Level     = 2

        StartTime = $StartTime

    } -ErrorAction Stop

    $ErrorCount = @($SystemErrors).Count

    Write-Host "Period          : Last 24 hours"

    Write-Host "System Errors   : $ErrorCount"

    if ($ErrorCount -eq 0) {

        Write-Host "Status          : HEALTHY - No system errors detected"

    }

    elseif ($ErrorCount -le 10) {

        Write-Host "Status          : REVIEW - Some system errors detected"

    }

    else {

        Write-Host "Status          : WARNING - Multiple system errors detected"

    }

    Write-Host ""

    Write-Host "Most Recent Errors:"

    $SystemErrors |

        Select-Object -First 5 TimeCreated, Id, ProviderName |

        Format-Table -AutoSize

}

catch {

    Write-Host "Event Log       : Unable to read System log"

    Write-Host "Status          : CHECK PERMISSIONS"
}

Write-Host ""

Write-Host "============================================"

Write-Host "       SYSTEM HEALTH CHECK COMPLETE"

Write-Host "============================================"

Write-Host ""

Write-Host "Review any WARNING, CRITICAL, or FAILED results above."

Write-Host "Use Event IDs and Provider Names for further troubleshooting."
Write-Host " "