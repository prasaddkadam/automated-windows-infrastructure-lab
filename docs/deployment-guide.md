# Deployment and usage guide

This guide documents the **implemented** Automated Windows Infrastructure Lab. It describes a hybrid manual/automated workflow, **not** a one-command installer. Do not apply the published Terraform configuration to an existing or unrelated Proxmox environment without checking its identity, state and plan.

## 1. Implemented components

| Component | Provisioning | Guest configuration |
|---|---|---|
| Bare Metal Host | Manual Proxmox VE installation | Standalone node, `vmbr0` bridge, `local` and `local-lvm` storage |
| WIN2025-BASE (VM100) | Manual Windows Server installation and Sysprep; Terraform manages template definition | Windows Server 2025, VirtIO drivers, QEMU Guest Agent |
| DC01 (VM201) | Terraform full clone | AD DS, integrated DNS, Group Policy and identity automation |
| FS01 (VM202) | Terraform full clone | Domain join, SMB share and NTFS ACLs; separate manually attached 20 GiB data disk |
| ZABBIX01 (VM203) | Manually created Ubuntu Server VM | Zabbix Server, PostgreSQL, Nginx, Agent 2 and Proxmox HTTP integration |

CLIENT01 is optional and not deployed. Backup/restore testing and induced failure simulations are outside the agreed v1.0.0 scope.

## 2. Prerequisites and safety

- A prepared Proxmox VE host with sufficient resource headroom and existing `vmbr0` and `local-lvm`.
- A Sysprepped Windows Server 2025 baseline (VM100), created and imported into the **original lab's Terraform state**. Creating the OS image and generalising it are manual steps.
- Terraform CLI **1.17 or later** and the `bpg/proxmox` provider **0.111.x** (see `terraform/proxmox/versions.tf` and its checked-in lock file).
- An appropriately scoped Proxmox API identity. Supply the provider's authentication configuration through secure, locally controlled values. Verify the provider's supported authentication variables in its documentation; **never commit credentials**.
- Windows PowerShell 5.1, ActiveDirectory and GroupPolicy modules, and sufficient lab-domain permissions for the relevant guest configuration.

**Safety warning:** The published Terraform code assumes the existing VM IDs 100, 201 and 202 and their original managed state. **Do not run `terraform apply` on a fresh host** expecting it to install Windows, promote a domain controller or import pre-existing VM state automatically. Never run `terraform destroy` against the persistent lab infrastructure.

## 3. Terraform review

From a management workstation in the repository:

```powershell
Set-Location .\terraform\proxmox
terraform init -lockfile=readonly
terraform fmt -check
terraform validate
terraform plan
```

The sole required module variable is `proxmox_node_name`. Set it privately using `TF_VAR_proxmox_node_name` or an untracked local `.tfvars` file; real node identity and credentials must remain outside the public repository. Provider authentication is intentionally not embedded in `providers.tf`.

- `main.tf`: Windows baseline template definition.
- `dc01.tf` and `fs01.tf`: cloned Windows infrastructure VMs.
- `prevent_destroy`: protects DC01 and FS01 from ordinary Terraform destroy/replacement attempts; it does **not** replace review, backups or account access controls.
- `ignore_changes = [disk]` on FS01: avoids attempting reconciliation of the additional manually attached disk. A clean plan does **not** verify that disk.
- Previously validated disposable VM lifecycle: create, modify, destroy. Do not repeat the destructive test on DC01/FS01.

Only plan and apply changes intentionally, after checking against the live state.

## 4. Guest-side Windows configuration

Windows guest setup does **not** occur automatically when Terraform clones a VM:

1. Verify unique guest identity, Windows Server setup, VirtIO drivers, QEMU Guest Agent, networking and DNS.
2. Install and configure AD DS/DNS on DC01, promote the domain controller and verify domain health. Forest name and addressing are environment-specific and intentionally omitted.
3. Join FS01 to the lab domain; verify its secure channel.
4. Attach, initialise and format FS01's additional 20 GiB data disk manually. Create the `LabData` SMB share and configure share and NTFS permissions; these steps are not automated by the published scripts.
5. Move FS01's computer object to the member-server OU before relying on the baseline GPO.

Do not perform domain creation or domain-controller promotion on an existing environment using unreviewed, guessed commands.

## 5. Published PowerShell automation

On DC01 or an authorised management workstation with appropriate RSAT modules, open an elevated **Windows PowerShell** session in `powershell/ad/`.

### Create lab OU and AGDLP groups

```powershell
.\Initialize-LabAD.ps1 -WhatIf
.\Initialize-LabAD.ps1
```

This ensures `Lab-Testing`, RW/RO global groups, domain-local groups and group nesting.

### Configure the member-server GPO

```powershell
.\Initialize-LabGPO.ps1 -WhatIf
.\Initialize-LabGPO.ps1
```

The script creates/links `GPO_Lab_MemberServer_Baseline` and sets `NoDriveTypeAutoRun` to `255`. On FS01 validate:

```powershell
gpresult /scope computer /r
Get-ItemProperty 'HKLM:\Software\Microsoft\Windows\CurrentVersion\Policies\Explorer' -Name NoDriveTypeAutoRun
```

### Joiner–mover–leaver test workflow

Only disposable identities matching `lab.jml.*` in the dedicated test OU may be managed. Use `-WhatIf` to preview operations.

```powershell
.\Invoke-LabUserLifecycle.ps1 -Action Joiner -SamAccountName 'lab.jml.demo' -DisplayName 'Lab Demo User' -Access RW -WhatIf
.\Invoke-LabUserLifecycle.ps1 -Action Joiner -SamAccountName 'lab.jml.demo' -DisplayName 'Lab Demo User' -Access RW
.\Invoke-LabUserLifecycle.ps1 -Action Mover -SamAccountName 'lab.jml.demo' -Access RO -WhatIf
.\Invoke-LabUserLifecycle.ps1 -Action Leaver -SamAccountName 'lab.jml.demo' -WhatIf
```

For a new Joiner, the script prompts securely for an initial password. Remove `-WhatIf` from Mover/Leaver only when deliberately running those test steps.

## 6. Validate core services

- DC01: test AD and DNS discovery, NTDS/KDC/DNS/Netlogon services, SYSVOL and NETLOGON shares. Historical evidence includes `dcdiag` checks.
- FS01: validate domain secure channel, SMB availability and allowed/denied file reads through test identities.
- Verify GPO application on FS01 with `gpresult`.
- Use the [read-only, on-demand health-check script](../powershell/validation/README.md) for local checks on DC01/FS01. It returns PASS/WARN/FAIL and exit codes 0/1/2. **Never schedule it as part of this lab.**

## 7. Monitoring

ZABBIX01 is a manually provisioned Ubuntu VM with Zabbix Server 8.0.1, PostgreSQL and Nginx. DC01 and FS01 use Zabbix Agent 2 **active checks**. Zabbix also monitors its local Ubuntu guest, and integrates with the Proxmox VE API using the official HTTP template and a dedicated **read-only** token.

Validated telemetry includes VM power status (three running and one stopped baseline), hypervisor CPU/memory/storage/SMART, guest CPU/memory/uptime, FS01 data disk usage, Windows services and active triggers. The [full monitoring dashboard](images/zabbix-monitoring-overview.png) contains accepted lab advisories; it does not establish that all alerts are resolved.

The initial Proxmox collector uses a **temporary TLS certificate-validation exception** due to a self-signed certificate. Replacing it with trusted certificate validation is an outstanding security-hardening task. Do not publish private API endpoints or token values.

## 8. Scope boundaries

- The public repository documents a tested workflow, not unattended infrastructure reconstruction.
- FS01's extra disk, its SMB ACLs, and the Zabbix VM are manually managed.
- The Windows server health check is manually invoked; Zabbix provides continuous telemetry.
- Backup/restore verification, deliberately induced failures and recovery exercises are excluded.
- Lab-specific alerts and security-hardening follow-ups are explicitly documented, not silently marked resolved.
