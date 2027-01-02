#Requires -Version 5.1

<#
.SYNOPSIS
    Read-only health checks for lab Windows servers.

.DESCRIPTION
    Detects DC01 or FS01 by hostname.
    Reports service, storage and role-specific health.
    Makes no configuration changes.
#>

[CmdletBinding()]
param(
    [ValidateRange(1, 99)]
    [int]$DiskWarningPercent = 20
)

$ErrorActionPreference = 'Stop'
$Results = [System.Collections.Generic.List[object]]::new()

function Add-HealthResult {
    param(
        [string]$Check,
        [ValidateSet('PASS', 'WARN', 'FAIL')]
        [string]$Status,
        [string]$Details
    )

    $Results.Add([PSCustomObject]@{
        Server  = $env:COMPUTERNAME
        Check   = $Check
        Status  = $Status
        Details = $Details
    })
}

$Server = $env:COMPUTERNAME.ToUpperInvariant()

if ($Server -notin @('DC01', 'FS01')) {
    throw "Unsupported server: $Server"
}

# Common: disk health and free space
foreach ($Volume in (Get-Volume | Where-Object {
    $_.DriveLetter -and $_.FileSystem -eq 'NTFS' -and $_.Size -gt 0
})) {
    $FreePercent = [math]::Round(
        ($Volume.SizeRemaining / $Volume.Size) * 100, 1
    )

    if ($Volume.HealthStatus -ne 'Healthy') {
        $Status = 'FAIL'
    }
    elseif ($FreePercent -lt $DiskWarningPercent) {
        $Status = 'WARN'
    }
    else {
        $Status = 'PASS'
    }

    Add-HealthResult "Disk $($Volume.DriveLetter):" $Status `
        "$FreePercent% free; $($Volume.HealthStatus)"
}

# Role-specific checks
if ($Server -eq 'DC01') {

    Import-Module ActiveDirectory

    foreach ($Name in @('NTDS', 'DNS', 'KDC', 'Netlogon')) {
        $Service = Get-Service -Name $Name

        $Status = if ($Service.Status -eq 'Running') {
            'PASS'
        }
        else {
            'FAIL'
        }

        Add-HealthResult "Service $Name" $Status `
            "$($Service.Status)"
    }

    foreach ($Name in @('SYSVOL', 'NETLOGON')) {
        try {
            $Share = Get-SmbShare -Name $Name
            Add-HealthResult "Share $Name" 'PASS' $Share.Path
        }
        catch {
            Add-HealthResult "Share $Name" 'FAIL' $_.Exception.Message
        }
    }

    try {
        $Domain = (Get-ADDomain).DNSRoot

        $Records = @(Resolve-DnsName `
            "_ldap._tcp.dc._msdcs.$Domain" `
            -Type SRV -ErrorAction Stop |
            Where-Object Type -eq 'SRV')

        if ($Records.Count -gt 0) {
            Add-HealthResult 'AD DNS SRV' 'PASS' `
                "$($Records.Count) record(s) found"
        }
        else {
            Add-HealthResult 'AD DNS SRV' 'FAIL' 'No SRV records'
        }
    }
    catch {
        Add-HealthResult 'AD DNS SRV' 'FAIL' $_.Exception.Message
    }
}

if ($Server -eq 'FS01') {

    try {
        $Trust = Test-ComputerSecureChannel -ErrorAction Stop

        $Status = if ($Trust) { 'PASS' } else { 'FAIL' }

        Add-HealthResult 'Domain secure channel' $Status `
            "Secure channel: $Trust"
    }
    catch {
        Add-HealthResult 'Domain secure channel' 'FAIL' `
            $_.Exception.Message
    }

    $Service = Get-Service -Name LanmanServer

    $Status = if ($Service.Status -eq 'Running') {
        'PASS'
    }
    else {
        'FAIL'
    }

    Add-HealthResult 'SMB Server service' $Status `
        "$($Service.Status)"

    try {
        $Share = Get-SmbShare -Name LabData

        $Status = if ($Share.ShareState -eq 'Online') {
            'PASS'
        }
        else {
            'FAIL'
        }

        Add-HealthResult 'LabData SMB share' $Status `
            "$($Share.ShareState)"
    }
    catch {
        Add-HealthResult 'LabData SMB share' 'FAIL' `
            $_.Exception.Message
    }

    try {
        $SecureBoot = Confirm-SecureBootUEFI

        $Status = if ($SecureBoot) { 'PASS' } else { 'WARN' }

        Add-HealthResult 'Secure Boot' $Status `
            "Enabled: $SecureBoot"
    }
    catch {
        Add-HealthResult 'Secure Boot' 'WARN' `
            $_.Exception.Message
    }
}

# Output summary
Write-Host "`n===== LAB SERVER HEALTH =====" -ForegroundColor Cyan

$Results | Format-Table -AutoSize

$PassCount = @($Results | Where-Object Status -eq 'PASS').Count
$WarnCount = @($Results | Where-Object Status -eq 'WARN').Count
$FailCount = @($Results | Where-Object Status -eq 'FAIL').Count

Write-Host "PASS: $PassCount | WARN: $WarnCount | FAIL: $FailCount"

if ($FailCount -gt 0) {
    exit 2
}
elseif ($WarnCount -gt 0) {
    exit 1
}
else {
    exit 0
}