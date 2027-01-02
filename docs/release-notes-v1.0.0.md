# Automated Windows Infrastructure Lab — v1.0.0

**Release status: Published 2 January 2027.** Tag: [`v1.0.0`](https://github.com/prasaddkadam/automated-windows-infrastructure-lab/releases/tag/v1.0.0) · Tagged commit: `957cc2114a4c1406ace699875ede985d224cc887`.

The first documented release of a single-node Windows infrastructure lab built on Proxmox VE, Terraform, Windows Server 2025 and PowerShell, with Zabbix infrastructure monitoring.

## Included
- Proxmox VE 9.3.1 and a reusable Windows Server 2025 baseline template.
- Terraform-managed DC01 and FS01 full-clone virtual machines and documented protection against accidental destruction.
- AD DS, DNS, Group Policy, domain-joined file services, SMB/NTFS access control and joiner–mover–leaver lab automation.
- Read-only, **on-demand** Windows Server diagnostic script with status summaries and exit codes.
- Zabbix 8.0.1 monitoring for Windows guests, the Ubuntu monitoring guest and the Proxmox hypervisor; dashboard and alert evidence.
- Public deployment guide, architecture SVG, monitoring screenshot, design decisions and milestone record.

## Verification
- Terraform 1.17.2 / bpg-proxmox 0.111.1: configuration valid, live plan **no changes**, exit 0.
- DC01: 8 PASS / 0 WARN / 0 FAIL.
- FS01: 5 PASS / 1 accepted WARN / 0 FAIL (Secure Boot disabled).
- Zabbix: 3/3 agent hosts available, 3 running VMs, live guest/hypervisor metrics and visible alerts.
- Source documentation checked for broken repository links and obvious private identifiers. This does **not** constitute a full history-wide secret scan.

## Deliberate boundaries
The repo is **not** a one-click infrastructure installer. Windows installation, AD promotion, FS01 supplemental disk and permissions, and ZABBIX01 provisioning involve manual steps. Backup/restore exercises, failure simulations and scheduled PowerShell diagnostics are outside scope.

## Known limitations
Some lab and security alerts remain visible (including Windows memory warnings, TPM/Secure Boot advisories, an offline-template guest-agent alert, service inventory and Proxmox update notifications). The Proxmox Zabbix API integration temporarily bypasses TLS certificate verification pending trusted-certificate configuration. The monitoring token remains read-only.

Refer to [deployment guide](deployment-guide.md), [acceptance checklist](release-checklist-v1.0.0.md), [architecture](architecture.md) and [dashboard evidence](images/zabbix-monitoring-overview.png).
