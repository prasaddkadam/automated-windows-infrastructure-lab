
#Requires -Version 5.1
#Requires -Modules ActiveDirectory, GroupPolicy

<#
.SYNOPSIS
    Configures the lab member-server baseline GPO.

.DESCRIPTION
    Ensures the member-server OU, GPO, registry setting
    and GPO link exist.

    Does not move computer objects or change DC policies.
    Supports -WhatIf and repeated execution.
#>

[CmdletBinding(SupportsShouldProcess = $true)]
param(
    [string]$OUName = "Lab-MemberServers",
    [string]$GPOName = "GPO_Lab_MemberServer_Baseline"
)

$ErrorActionPreference = "Stop"

Import-Module ActiveDirectory
Import-Module GroupPolicy

$Domain = Get-ADDomain
$DomainDN = $Domain.DistinguishedName
$TargetOU = "OU=$OUName,$DomainDN"

$RegistryKey = "HKLM\Software\Microsoft\Windows\CurrentVersion\Policies\Explorer"
$RegistryValue = "NoDriveTypeAutoRun"
$ExpectedValue = 255

Write-Host "`n===== LAB GPO INITIALISATION =====" -ForegroundColor Cyan
Write-Host "Domain: $($Domain.DNSRoot)"
Write-Host "Target OU: $OUName"
Write-Host "GPO: $GPOName"

# 1. Ensure the target OU exists
$ExistingOU = Get-ADOrganizationalUnit `
    -LDAPFilter "(ou=$OUName)" `
    -SearchBase $DomainDN `
    -SearchScope OneLevel

if (-not $ExistingOU) {
    if ($PSCmdlet.ShouldProcess($TargetOU, "Create OU")) {
        New-ADOrganizationalUnit `
            -Name $OUName `
            -Path $DomainDN `
            -ProtectedFromAccidentalDeletion $true

        Write-Host "[CREATED] OU: $OUName"
    }
}
else {
    Write-Host "[EXISTS] OU: $OUName"
}

# 2. Ensure the GPO exists
$GPO = Get-GPO -All |
    Where-Object DisplayName -eq $GPOName

if (-not $GPO) {
    if ($PSCmdlet.ShouldProcess($GPOName, "Create GPO")) {
        $GPO = New-GPO `
            -Name $GPOName `
            -Comment "Lab member-server baseline"

        Write-Host "[CREATED] GPO: $GPOName"
    }
}
else {
    Write-Host "[EXISTS] GPO: $GPOName"
}

# 3. Configure AutoPlay restriction
if ($GPO) {
    $CurrentValue = $null

    try {
        $CurrentValue = Get-GPRegistryValue `
            -Name $GPOName `
            -Key $RegistryKey `
            -ValueName $RegistryValue `
            -ErrorAction Stop
    }
    catch {
        Write-Host "[INFO] Registry policy not configured or could not be read."
    }

    if (
        $CurrentValue -and
        $CurrentValue.PolicyState -eq "Set" -and
        $CurrentValue.Type -eq "DWord" -and
        $CurrentValue.Value -eq $ExpectedValue
    ) {
        Write-Host "[EXISTS] AutoPlay restriction: 255"
    }
    elseif ($PSCmdlet.ShouldProcess(
        $GPOName,
        "Set NoDriveTypeAutoRun to 255"
    )) {
        Set-GPRegistryValue `
            -Name $GPOName `
            -Key $RegistryKey `
            -ValueName $RegistryValue `
            -Type DWord `
            -Value $ExpectedValue | Out-Null

        Write-Host "[CONFIGURED] AutoPlay restriction"
    }
}

# 4. Link the GPO to the target OU
if ($GPO -and (Get-ADOrganizationalUnit `
    -LDAPFilter "(ou=$OUName)" `
    -SearchBase $DomainDN `
    -SearchScope OneLevel)) {

    $Links = (Get-GPInheritance -Target $TargetOU).GpoLinks

    $ExistingLink = $Links |
        Where-Object DisplayName -eq $GPOName

    if (-not $ExistingLink) {
        if ($PSCmdlet.ShouldProcess($TargetOU, "Link $GPOName")) {
            New-GPLink `
                -Name $GPOName `
                -Target $TargetOU `
                -LinkEnabled Yes | Out-Null

            Write-Host "[LINKED] $GPOName"
        }
    }
    elseif (-not $ExistingLink.Enabled) {
        if ($PSCmdlet.ShouldProcess($TargetOU, "Enable GPO link")) {
            Set-GPLink `
                -Name $GPOName `
                -Target $TargetOU `
                -LinkEnabled Yes | Out-Null

            Write-Host "[ENABLED] GPO link"
        }
    }
    else {
        Write-Host "[EXISTS] GPO link enabled"
    }
}

Write-Host "`nGPO initialisation completed."
