# Project log

## 2026-11-21 — Phase 0: Architecture planning

**Status:** Planning; no infrastructure changes performed.

**Agreed baseline:** Standalone Proxmox VE; Terraform on the management workstation for VM lifecycle; PowerShell for guest and AD configuration; DC01 and FS01 as mandatory Windows Server VMs; CLIENT01 optional. Internal NVMe is the initial live VM storage. External removable storage may be assessed for backups, not critical running VMs.

**Repository requirements:** Public documentation must not identify the physical host's manufacturer/model or other sensitive hardware details. Commit messages use `component: summary`. All content and visual diagrams require approval before committing.

**Next checkpoint:** Read-only physical host and storage assessment, followed by finalised Proxmox installation plan.

**Verification evidence:** No installation or operational validation evidence yet. Document actual results only after checks are executed.


## 2026-12-28 — Phases 1–3: Platform, baseline and Terraform lifecycle

**Status:** Initial Proxmox platform, Windows Server baseline and Terraform VM lifecycle validation completed.

### Phase 1 — Proxmox platform

- Installed Proxmox VE on a standalone bare-metal host.
- Updated and validated the Proxmox 9.3.1 environment.
- Configured management networking, Linux bridge and local VM storage.
- Verified host connectivity, storage and time synchronisation.
- Configured a dedicated Terraform API identity with scoped permissions.

### Phase 2 — Windows Server baseline

- Installed Windows Server 2025 Standard Evaluation.
- Installed VirtIO drivers and QEMU Guest Agent.
- Verified Windows networking, storage and driver health.
- Resolved an AppX language-pack provisioning issue blocking Sysprep.
- Successfully generalised Windows using Sysprep.
- Converted the baseline into a Proxmox template managed by Terraform.
- Verified template state and preservation of system and EFI disks.

### Phase 3 — Terraform automation

- Configured Terraform CLI and the bpg/proxmox provider.
- Provisioned and managed a Windows Server VM using Terraform.
- Tested cloning from the Windows Server template.
- Completed Windows OOBE and validated independent guest identity.
- Verified guest networking, drivers and QEMU Guest Agent communication.
- Tested an in-place VM configuration modification.
- Successfully destroyed the disposable test VM.
- Confirmed that the baseline template remained unchanged.
- Validated Terraform state reconciliation with a clean plan.
- Parameterised environment-specific configuration to avoid publishing private infrastructure identifiers.

**Lifecycle validation:** Create → Modify → Destroy — passed.

**Final state:** One reusable Windows Server template retained; disposable test VM removed.

**Implementation boundary:** Windows installation and Sysprep were performed manually. Terraform manages the resulting template and VM lifecycle.

**Next checkpoint:** Review and commit Terraform source and documentation, followed by DC01 and FS01 provisioning and PowerShell-based guest configuration.

## 2026-12-29 — Phases 4–5: Domain infrastructure and access-control validation

**Status:** Phase 4 core services completed; Phase 5 identity and access validation partially completed. Automation, JML and Group Policy remain outstanding.

### Phase 4 — Active Directory, DNS and file-server foundation

- Provisioned DC01 and FS01 as full clones of the approved Windows Server 2025 baseline, using Terraform-managed Proxmox VMs.
- Completed guest setup, hostname configuration and fixed/reserved addressing without changing household DHCP/DNS defaults.
- Installed AD DS and DNS; promoted DC01 to the first domain controller of an isolated lab forest at Windows Server 2025 functional level.
- Configured the domain controller to use its own DNS service with upstream forwarding.
- Verified internal host and LDAP SRV records, external DNS resolution, essential AD services, SYSVOL/NETLOGON and successful dcdiag Advertising, Services, SysVolCheck and NetLogons tests.
- Joined FS01 to the domain and confirmed its secure channel.
- Enabled and verified the QEMU Guest Agent on both permanent Windows VMs.
- Installed File Server services and configured a separate, healthy 20 GiB NTFS data volume on FS01.

**Storage/IaC exception:** Attempting to add an additional disk through the pinned Proxmox Terraform provider caused apply-time reconciliation to attempt removal of the inherited Windows boot disk. Proxmox rejected that action; subsequent checks confirmed the boot disk remained intact. The new data disk was instead attached through the Proxmox interface, and FS01's Terraform resource deliberately ignores disk changes. Disk configuration is therefore a documented manual-management exception; a clean Terraform plan does not validate disk drift for FS01.

### Phase 5 — Identity and file access (in progress)

- Created global and domain-local AD security groups following the AGDLP model for read/write and read-only access.
- Configured an SMB test share on FS01 with explicit share permissions and NTFS ACLs, including access-based enumeration.
- Created disposable RW, RO and no-access domain test users in a dedicated test OU.
- Verified RW account access to read, create, modify and delete a test file.
- Verified RO account access to read an existing file and denial of file creation.
- Verified that the no-access account could not read the test file; share connection itself was established, so broader enumeration/creation-denial checks remain optional additional coverage.
- Conducted access tests through authenticated SMB sessions from a separate management workstation.

**Next checkpoint:** Convert the verified manual configuration into reviewed, repeatable PowerShell automation; implement and test JML workflows and at least one GPO; then proceed with operational health checks and supported backup/restore validation.

## 2027-01-01 — Phase 5: Identity lifecycle and Group Policy automation validated

**Status:** Phase 5 core acceptance criteria complete. File-server share provisioning and disk attachment remain documented manual operations.

### Automated configuration

- Published three PowerShell scripts: `powershell/ad/Initialize-LabAD.ps1`, `powershell/ad/Invoke-LabUserLifecycle.ps1` and `powershell/ad/Initialize-LabGPO.ps1`.
- Validated AD initialisation with `-WhatIf`, execution and repeated execution. Existing test OU, global/domain-local security groups, group scopes and AGDLP nesting were recognised without duplicate creation.
- Validated the Joiner → Mover → Leaver workflow with a disposable lab identity: account creation and RW assignment; change from RW to RO with old membership removed; disablement and removal of both lab-access memberships.
- Confirmed repeat Leaver processing completes without error, disabled account reprovisioning is refused, and repeated Joiner processing for an enabled test identity reconciles existing RO membership without recreation or another password prompt.
- Validated GPO automation with `-WhatIf` and two normal executions. The member-server OU, baseline GPO, enabled GPO link and AutoPlay restriction were recognised without unnecessary changes.

### Applied policy and file-service evidence

- Scoped the baseline computer GPO to the member-server OU containing FS01, without linking it to the Domain Controllers OU.
- Verified `gpresult /scope computer /r` on FS01 lists the lab member-server baseline GPO as applied from DC01.
- Verified the computer policy sets the `NoDriveTypeAutoRun` DWORD to `255` on FS01.
- Previously validated authenticated SMB access: RW user could read/create/modify/delete; RO user could read and was denied file creation; the no-access user was denied reading an existing file.
- **Scope limitation:** SMB share creation, NTFS/share ACL configuration and the separate FS01 data disk were implemented manually and functionally tested, not yet automated. The no-access test established denied file reads, not denial of all possible share operations.

**Source checkpoint:** Phase 4 Terraform resources and the three Phase 5 PowerShell scripts were committed and published to the default branch.

**Next checkpoint:** Phase 6 — operational health checks, monitoring, backup and recovery verification.

## Milestone status

| Phase | Status | Evidence |
|---|---|---|
| 0 — Planning | Complete | Architecture and design decisions established |
| 1 — Proxmox platform | Complete | Installation, upgrade, networking and storage validated |
| 2 — Guest baseline | Complete | Windows Server 2025 Sysprepped and converted to template |
| 3 — Terraform automation | Complete | Disposable VM created, modified and destroyed successfully |
| 4 — Active Directory and DNS | Complete | DC promotion, DNS, domain join and core services verified |
| 5 — Identity, file services and GPO | Complete | AD/JML and GPO automation validated; SMB permissions tested (share provisioning remains manual) |
| 6 — Monitoring and operational checks | Complete | Zabbix host, VM, filesystem, service-trigger and dashboard monitoring validated; security follow-ups documented |
| 7 — Release | Complete | Acceptance checks passed; v1.0.0 published 2027-01-02 and tag verified |


## 2027-01-02 — Phase 6: Operational checks and Zabbix monitoring

**Status:** Monitoring implementation validated. Selected non-critical lab alerts and security-hardening tasks remain open.

### Implemented and verified

- Deployed ZABBIX01 manually on Ubuntu Server with Zabbix Server 8.0.1, PostgreSQL, Nginx and Zabbix Agent 2. Validated agent metrics and filesystem discovery.
- Installed Zabbix Agent 2 on DC01 and FS01 using active checks. Verified live Windows CPU, memory, uptime, filesystem and agent-health data.
- Confirmed discovered Windows service monitoring items and triggers for NTDS, DNS and Netlogon (DC01), and LanmanServer and Netlogon (FS01).
- Connected Proxmox VE through the official HTTP template using a dedicated **read-only** PVEAuditor API identity. Validated host metrics, NVMe SMART status, both Proxmox storage resources, and four discovered QEMU VMs (three running, one stopped template).
- Diagnosed and corrected Zabbix Server's initial PostgreSQL authentication configuration and the Proxmox collector's initial TLS verification error. Manual and scheduled resource collection subsequently returned correct VM inventory and counts.
- Created the **Windows Infrastructure Lab — Overview** dashboard with live availability, active alerts, guest resources, hypervisor resources, storage utilisation and running VM count.
- Tested an on-demand Windows health-check utility on both Windows servers; it is intentionally **not scheduled**. Source publication requires separate review.

### Agreed scope and limitations

- Backups, restores, failure simulations and scheduled PowerShell health-check execution are **excluded** from the current project scope.
- Memory-pressure warnings, the powered-off template's guest-agent warning, TPM/Secure Boot advisories, available updates and some non-critical discovered-service alerts remain accepted and visible. These are not presented as resolved.
- Proxmox's initial monitoring setup temporarily disables TLS certificate validation. Trusted CA verification remains a hardening task. The monitoring token retains audit permissions and is not elevated to `Sys.Modify` for USB device inventory.
- The FS01 second data disk and ZABBIX01 guest were configured manually; infrastructure management is not claimed as fully automated end-to-end.

**Evidence:** [Full Zabbix dashboard with active alerts](images/zabbix-monitoring-overview.png).

## 2027-01-02 — Phase 7: Release acceptance review

**Status:** Technical acceptance checks passed within the defined lab scope; release subsequently published on 2 January 2027. See the publication record below.

- Terraform `1.17.2` and `bpg/proxmox` `0.111.1` validated successfully. The live plan refreshed the template and two Windows guests; **No changes**, exit code `0`.
- DC01 on-demand Windows health check: **8 PASS, 0 WARN, 0 FAIL**, exit `0`. Core AD DS/DNS/KDC/Netlogon services, SYSVOL and NETLOGON shares, DNS SRV lookup and C: volume passed.
- FS01 on-demand Windows health check: **5 PASS, 1 WARN, 0 FAIL**, exit `1`. Domain secure channel, SMB Server, `LabData` share and both volumes passed; Secure Boot disabled is accepted as a lab advisory.
- Current Zabbix overview: **3/3 agent hosts available**, **3 running VMs**, live guest and hypervisor CPU/memory/storage data, and working alert evaluation. The powered-off Windows baseline remains intentionally stopped.
- Repository contains the architecture SVG, original alert-bearing monitoring image, Terraform configuration, AD/JML/GPO scripts, on-demand health-check script and deployment instructions.
- Outstanding technical hardening includes trusted TLS verification for the Proxmox monitoring integration. Existing lab alerts remain visible and have not been claimed resolved.

**Release controls:** See the completed [v1.0.0 acceptance checklist](release-checklist-v1.0.0.md) and [release notes](release-notes-v1.0.0.md). The release was published and the tag verified on 2 January 2027.

**Historical note:** Earlier Phase 5/6 next-step statements and source-publication comments represent their status at the time they were recorded; the on-demand health-check source was subsequently published and backup/recovery exercises were removed from the agreed release scope.

## 2027-01-02 — v1.0.0 publication and post-release documentation review

**Release status:** [v1.0.0](https://github.com/prasaddkadam/automated-windows-infrastructure-lab/releases/tag/v1.0.0) was published on 2 January 2027 at 06:19 UTC as a stable GitHub release (not draft or pre-release). The tag was independently verified to point to commit `957cc2114a4c1406ace699875ede985d224cc887`.

- Phase 7 is complete within the agreed scope; Terraform no-drift, DC01/FS01 diagnostics, Zabbix telemetry and publication checks are recorded above and in the acceptance checklist.
- Post-release updates on `main` correct previously stale draft/pending wording in the README, release notes, acceptance checklist and project log. These documentation corrections do **not** move the `v1.0.0` tag or change the published release snapshot.
- Accepted advisories, manually managed components and the Proxmox monitoring TLS hardening follow-up remain documented.
