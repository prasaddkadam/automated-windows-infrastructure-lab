# v1.0.0 release acceptance checklist

**Status:** Acceptance verified and `v1.0.0` officially published on 2 January 2027.  
**Baseline reviewed:** `main` at `b77544d5ce820612b25837f218b5348138aee94b` (2027-01-02).

This checklist separates historical milestones, newly supplied live validation, and accepted limitations. A `PASS` indicates a demonstrated check within the defined lab scope, **not** production readiness.

| # | Acceptance criterion | Evidence / result | Status |
|---|---|---|---|
| 1 | Proxmox management, network and storage baseline | Proxmox VE 9.3.1, standalone host with bridge and local / LVM-thin storage; monitored hypervisor metrics | PASS (historical and dashboard) |
| 2 | Disposable VM Terraform create/change/destroy | Phase 3 lifecycle recorded in project log. Fresh plan: Terraform 1.17.2, bpg/proxmox 0.111.1, refreshed VM100/201/202; **no changes**, exit 0 | PASS |
| 3 | AD DS/DNS, membership and authentication | DC01 health: NTDS, DNS, KDC, Netlogon, SYSVOL, NETLOGON and DNS SRV checks all passed. FS01 secure channel passed | PASS |
| 4 | SMB/NTFS permissions, allowed and denied access | Phase 5 share and NTFS access tests documented; FS01 `LabData` online and SMB service running | PASS (within tested file-read scope) |
| 5 | AD OU/group/JML PowerShell scripts | Three scripts published; Phase 5 initialisation, repeated execution and identity operations recorded | PASS (historical) |
| 6 | Group Policy application | Member-server baseline application verified in Phase 5; GPO script published | PASS (historical) |
| 7 | Read-only health validation with results | DC01: 8 PASS / 0 WARN / 0 FAIL / exit 0. FS01: 5 PASS / 1 WARN / 0 FAIL / exit 1 | PASS with accepted warning |
| 8 | Zabbix telemetry, discovery and visible alerts | Screenshot: 3/3 monitored agent hosts available, 3 running VMs; DC01 and FS01 CPU/memory; FS01 data-disk usage; Proxmox CPU/memory/storage metrics and active alerts | PASS |
| 9 | Source/docs/screenshot sanitisation and release publication | GitHub source and links reviewed; published SVG and screenshot exist. [`v1.0.0`](https://github.com/prasaddkadam/automated-windows-infrastructure-lab/releases/tag/v1.0.0) published 2027-01-02 and verified at commit `957cc21` | PASS |

## Detailed live evidence (2027-01-02)

### Terraform
- CLI `1.17.2`; provider `bpg/proxmox` `0.111.1`.
- `terraform validate`: configuration valid.
- `terraform plan -detailed-exitcode`: **No changes**, exit **0**, after restoring local endpoint/token variables; VM100 template, VM201 DC01, VM202 FS01 refreshed.
- The plan does not validate FS01's manually attached disk or the manually provisioned Zabbix VM.

### Windows health validation
- **DC01:** 8/8 PASS; C: 42.1% free; NTDS, DNS, KDC, Netlogon running; SYSVOL and NETLOGON shares available; AD DNS SRV record found.
- **FS01:** 5 PASS, 1 WARN, no failures; C: 45.5% free, D: 99.7% free; secure channel true; SMB Server running; `LabData` share online; Secure Boot disabled (accepted lab warning).
- The published script is intentionally manual/on-demand, not scheduled.

### Zabbix dashboard
- Monitored agent hosts: **3 available / 0 unavailable** (two active-agent, one passive-agent). This count does not include the HTTP-only Proxmox host.
- Running VM count: **3**. The baseline Windows template is stopped.
- DC01 CPU 1.1%, memory 81.83%; FS01 CPU 3.0%, memory 77.44%; FS01 data disk used 0.28%.
- Proxmox CPU 0.73%, memory 41.97%, `local` storage 46.40%, VM storage 53.40%.
- Dashboard includes accepted or informational alerts: high Windows guest memory, offline template guest agent, TPM/Secure Boot, service inventory, and Proxmox updates.

## Accepted limitations and exclusions

1. **Not production-hardened:** Proxmox Zabbix HTTP checks temporarily bypass self-signed certificate validation; trusted TLS is a follow-up.
2. **Read-only monitoring:** Proxmox API identity retains audit-only privileges; unsupported USB inventory requiring higher permissions is not escalated.
3. **Accepted security advisories:** Secure Boot/TPM warnings and the other displayed Zabbix alerts are not claimed resolved.
4. **Manual scope:** Windows installation/Sysprep and role deployment, FS01 supplemental disk/share ACLs, and ZABBIX01 deployment are not end-to-end Terraform automation.
5. **Not covered:** Backup/restore verification, disaster-recovery exercises, intentional failure injection, scheduled PowerShell health checks and production-level HA.

## Release decision

All nine acceptance criteria have documented evidence within the defined lab scope, including the completed and verified `v1.0.0` release. The original tag points to commit `957cc2114a4c1406ace699875ede985d224cc887` and remains unchanged.

**Released:** [Automated Windows Infrastructure Lab — v1.0.0](https://github.com/prasaddkadam/automated-windows-infrastructure-lab/releases/tag/v1.0.0) on 2 January 2027.

Post-release documentation improvements on `main` do not alter the tagged `v1.0.0` contents; a new version would be required for an updated immutable release snapshot.
