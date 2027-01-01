
#Requires -Modules ActiveDirectory
#Requires -Version 5.1

<#
.SYNOPSIS
    Initialises Active Directory objects for the Windows Infrastructure Lab.

.DESCRIPTION
    Ensures the lab testing OU and AGDLP security groups exist.
    Validates existing group scopes and ensures the required nesting.

    Safe to rerun. Supports -WhatIf and -Confirm.
#>

[CmdletBinding(SupportsShouldProcess = $true)]
param(
    [string]$TestingOUName = "Lab-Testing",
    [string]$ShareName = "LabData"
)

$ErrorActionPreference = "Stop"

Import-Module ActiveDirectory

$Domain = Get-ADDomain
$DomainDN = $Domain.DistinguishedName
$GroupContainer = $Domain.UsersContainer

Write-Host "`n===== LAB AD INITIALISATION =====" -ForegroundColor Cyan
Write-Host "Domain: $($Domain.DNSRoot)"
Write-Host "Target OU: $TestingOUName"
Write-Host "Share: $ShareName"

# 1. Ensure the test OU exists
$OUPath = "OU=$TestingOUName,$DomainDN"

$ExistingOU = Get-ADOrganizationalUnit `
    -Filter "Name -eq '$TestingOUName'" `
    -SearchBase $DomainDN |
    Where-Object DistinguishedName -eq $OUPath

if ($ExistingOU) {
    Write-Host "[EXISTS] OU: $TestingOUName"
}
elseif ($PSCmdlet.ShouldProcess($OUPath, "Create organisational unit")) {
    New-ADOrganizationalUnit `
        -Name $TestingOUName `
        -Path $DomainDN `
        -ProtectedFromAccidentalDeletion $true

    Write-Host "[CREATED] OU: $TestingOUName"
}

# 2. Define Global and Domain Local groups
$Groups = @(
    @{
        Name  = "GG_FS_${ShareName}_RW"
        Scope = "Global"
    },
    @{
        Name  = "GG_FS_${ShareName}_RO"
        Scope = "Global"
    },
    @{
        Name  = "DL_FS_${ShareName}_RW"
        Scope = "DomainLocal"
    },
    @{
        Name  = "DL_FS_${ShareName}_RO"
        Scope = "DomainLocal"
    }
)

foreach ($Group in $Groups) {

    $Name = $Group.Name

    $Existing = Get-ADGroup `
        -Filter "SamAccountName -eq '$Name'"

    if ($Existing) {

        if ($Existing.GroupScope.ToString() -ne $Group.Scope) {
            throw "Group $Name exists with incorrect scope."
        }

        if ($Existing.GroupCategory.ToString() -ne "Security") {
            throw "Group $Name exists but is not a Security group."
        }

        Write-Host "[EXISTS] $Name"

    }
    elseif ($PSCmdlet.ShouldProcess($Name, "Create security group")) {

        New-ADGroup `
            -Name $Name `
            -SamAccountName $Name `
            -GroupScope $Group.Scope `
            -GroupCategory Security `
            -Path $GroupContainer

        Write-Host "[CREATED] $Name"
    }
}

# 3. Ensure AGDLP nesting
$Memberships = @(
    @{
        Parent = "DL_FS_${ShareName}_RW"
        Child  = "GG_FS_${ShareName}_RW"
    },
    @{
        Parent = "DL_FS_${ShareName}_RO"
        Child  = "GG_FS_${ShareName}_RO"
    }
)

foreach ($Membership in $Memberships) {

    $Parent = Get-ADGroup -Identity $Membership.Parent -ErrorAction SilentlyContinue
    $Child  = Get-ADGroup -Identity $Membership.Child -ErrorAction SilentlyContinue

    if (-not $Parent -or -not $Child) {
        if ($WhatIfPreference) {
            Write-Host "[WHATIF] Membership check deferred until groups exist."
            continue
        }

        throw "Required groups are missing for AGDLP nesting."
    }

    $Members = Get-ADGroupMember -Identity $Parent

    if ($Child.DistinguishedName -in $Members.DistinguishedName) {
        Write-Host "[EXISTS] $($Child.Name) -> $($Parent.Name)"
    }
    elseif ($PSCmdlet.ShouldProcess(
        $Parent.Name,
        "Add $($Child.Name) as group member"
    )) {
        Add-ADGroupMember -Identity $Parent -Members $Child
        Write-Host "[ADDED] $($Child.Name) -> $($Parent.Name)"
    }
}

Write-Host "`nAD initialisation completed." -ForegroundColor Green
