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



## Milestone status

| Phase | Status | Evidence |
|---|---|---|
| 0 — Planning | Complete | Architecture and design decisions established |
| 1 — Proxmox platform | Complete | Installation, upgrade, networking and storage validated |
| 2 — Guest baseline | Complete | Windows Server 2025 Sysprepped and converted to template |
| 3 — Terraform automation | Complete | Disposable VM created, modified and destroyed successfully |
| 4 — Active Directory and DNS | Not started | — |
| 5 — Identity, file services and GPO | Not started | — |
| 6 — Operations and recovery | Not started | — |
| 7 — Release | Not started | — |

