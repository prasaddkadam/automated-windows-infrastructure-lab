
#Requires -Version 5.1
#Requires -Modules ActiveDirectory

<#
.SYNOPSIS
    Manages Joiner, Mover and Leaver operations for lab test accounts.

.DESCRIPTION
    Restricts operations to the Lab-Testing OU.
    Manages only lab file-share access groups.
    Supports -WhatIf and -Confirm.
#>

[CmdletBinding(SupportsShouldProcess = $true, ConfirmImpact = 'Medium')]
param(
    [Parameter(Mandatory = $true)]
    [ValidateSet('Joiner', 'Mover', 'Leaver')]
    [string]$Action,

    [Parameter(Mandatory = $true)]
    [ValidatePattern('^lab\.jml\.[a-z0-9.-]+$')]
    [string]$SamAccountName,

    [ValidateSet('RW', 'RO', 'None')]
    [string]$Access = 'None',

    [string]$DisplayName,

    [SecureString]$InitialPassword
)

$ErrorActionPreference = 'Stop'
Import-Module ActiveDirectory

$Domain = Get-ADDomain
$OUPath = "OU=Lab-Testing,$($Domain.DistinguishedName)"

# Confirm the dedicated test OU exists
Get-ADOrganizationalUnit -Identity $OUPath -ErrorAction Stop |
    Out-Null

$Groups = @{
    RW = 'GG_FS_LabData_RW'
    RO = 'GG_FS_LabData_RO'
}

foreach ($GroupName in $Groups.Values) {
    Get-ADGroup -Identity $GroupName -ErrorAction Stop | Out-Null
}

$User = Get-ADUser -Filter "SamAccountName -eq '$SamAccountName'" `
    -Properties Enabled, MemberOf

# Never modify a same-named account outside the testing OU
if ($User -and $User.DistinguishedName -notlike "*,$OUPath") {
    throw "Account exists outside the lab testing OU."
}
# Prevent access changes for disabled accounts
if ($Action -eq 'Mover' -and $User -and -not $User.Enabled) {
    throw "Cannot change access for a disabled account."
}

if ($Action -eq 'Joiner') {

    if ($User) {
    if (-not $User.Enabled) {
        throw "Existing account $SamAccountName is disabled. Refusing to reprovision."
    }

    Write-Host "[EXISTS] $SamAccountName"
    Write-Host "[INFO] Reconciling requested group membership."
}
elseif (-not $DisplayName) {
    throw 'DisplayName is required for a new Joiner.'
}

    if (-not $User -and -not $InitialPassword -and -not $WhatIfPreference) {
        $InitialPassword = Read-Host `
            "Initial password for $SamAccountName" -AsSecureString
    }

    if (-not $User -and $PSCmdlet.ShouldProcess($SamAccountName, 'Create lab user')) {
        New-ADUser `
            -Name $DisplayName `
            -DisplayName $DisplayName `
            -SamAccountName $SamAccountName `
            -UserPrincipalName "$SamAccountName@$($Domain.DNSRoot)" `
            -Path $OUPath `
            -AccountPassword $InitialPassword `
            -Enabled $true `
            -ChangePasswordAtLogon $false

        Write-Host "[CREATED] $SamAccountName"
    }

    if ($WhatIfPreference) {
        if ($Access -ne 'None') {
            Write-Host "[WHATIF] Assign $Access access on creation."
        }
        return
    }

    $User = Get-ADUser -Identity $SamAccountName
}

elseif (-not $User) {
    throw "Account $SamAccountName does not exist."
}

# Leaver: revoke lab access and disable the account.
if ($Action -eq 'Leaver') {

    foreach ($GroupName in $Groups.Values) {
        $Members = Get-ADGroupMember -Identity $GroupName

        if ($SamAccountName -in $Members.SamAccountName) {
            if ($PSCmdlet.ShouldProcess(
                $SamAccountName, "Remove from $GroupName"
            )) {
                Remove-ADGroupMember `
                    -Identity $GroupName `
                    -Members $User `
                    -Confirm:$false
            }
        }
    }

    if ($User.Enabled -and $PSCmdlet.ShouldProcess(
        $SamAccountName, 'Disable lab account'
    )) {
        Disable-ADAccount -Identity $User
    }

    Write-Host "[LEAVER PROCESSED] $SamAccountName"
    return
}

# Joiner/Mover: reconcile RW and RO memberships.
$TargetGroup = if ($Access -eq 'None') {
    $null
}
else {
    $Groups[$Access]
}

foreach ($GroupName in $Groups.Values) {

    $CurrentMembers = Get-ADGroupMember -Identity $GroupName
    $IsMember = $SamAccountName -in $CurrentMembers.SamAccountName

    if ($GroupName -eq $TargetGroup -and -not $IsMember) {
        if ($PSCmdlet.ShouldProcess(
            $SamAccountName, "Add to $GroupName"
        )) {
            Add-ADGroupMember -Identity $GroupName -Members $User
            Write-Host "[ADDED] $SamAccountName -> $GroupName"
        }
    }

    if ($GroupName -ne $TargetGroup -and $IsMember) {
        if ($PSCmdlet.ShouldProcess(
            $SamAccountName, "Remove from $GroupName"
        )) {
            Remove-ADGroupMember `
                -Identity $GroupName `
                -Members $User `
                -Confirm:$false

            Write-Host "[REMOVED] $SamAccountName <- $GroupName"
        }
    }
}

Write-Host "[$Action COMPLETE] $SamAccountName"