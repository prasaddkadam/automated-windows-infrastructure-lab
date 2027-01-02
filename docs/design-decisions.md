# Design decisions and repository standards

This file records the agreed design and collaboration conventions. Changes require review before committing.

## ADR-001 — Single-node Proxmox VE

**Decision:** Deployed standalone Proxmox VE on the existing Bare Metal Host, replacing the earlier ESXi installation. **Why:** A small single-node lab can practise VM administration and API-based provisioning without a paid virtualisation management layer or cluster complexity. **Trade-off:** One host and one internal disk remain single points of failure; backup/restore validation is excluded from the agreed portfolio scope.

## ADR-002 — Separate provisioning and Windows configuration

**Decision:** Terraform provisions Proxmox resources; PowerShell configures Windows guest roles, AD DS, DNS, file services and identities. **Why:** Clear separation of desired infrastructure from OS/service configuration simplifies verification and troubleshooting. **Trade-off:** Deployment needs explicit guest readiness and ordering checks.

## ADR-003 — Minimum viable Windows infrastructure

**Decision:** Deployed DC01 and FS01 as the core Windows infrastructure and manually added ZABBIX01 for monitoring. CLIENT01 remains optional and undeployed; clustering remains out of scope. **Why:** The physical machine has limited internal disk capacity; completion matters more than breadth.

## ADR-004 — Public repository information controls

**Decision:** Refer to the physical computer only as **Bare Metal Host**. Never publish the original equipment manufacturer or model, serial numbers, hardware asset identifiers, identifiable screenshots, real user data, secrets, live Terraform state or actual private network assignments. **Why:** Avoid disclosure of the physical host's origin and environment-specific details. Sanitise scripts, logs and diagrams before publication.

## ADR-005 — Visual diagrams

**Decision:** Store approved, self-contained SVG architecture diagrams under `docs/diagrams/` and embed them in Markdown. Prefer clear dark-theme layouts, visible labels, consistent spacing and accessible text. Diagrams are architecture-only: no project phase, date, milestone, deployment status or temporary progress badges. **Why:** SVG is scalable, diffable and renders on GitHub. **Control:** Review both the visual rendering and raw SVG for unwanted text or links before committing. Avoid remote assets and scripts in SVGs.

## ADR-006 — Commit format and approval gate

**Decision:** Commit messages follow **`component: concise description`**, for example `docs: establish project foundation and architecture`, `terraform: add VM lifecycle configuration`, or `powershell: add AD identity checks`. Do **not** use `feat(terraform):` or similar Conventional Commits scopes. **Control:** Present planned files, content and diagrams for explicit user review and approval **before each commit**.

## ADR-007 — Minimal Git workflow

**Decision:** `main` represents an approved working baseline; use descriptively named branches for implementation where warranted. Record milestones and exceptions in the project log. **Why:** A traceable, reviewable portfolio with manageable overhead.

## Implementation notes and remaining follow-ups

- Proxmox VE and Windows Server baseline are deployed; provider version and resource declarations are retained in `terraform/proxmox/`.
- Public documentation omits actual DNS names, IPs, authentication material and physical machine identifiers. The lab's environment-specific settings are not portable without local configuration.
- The FS01 data disk and its share ACLs were manually configured; ZABBIX01 was also provisioned manually. These are intentional automation boundaries.
- Replace the temporary Proxmox monitoring TLS certificate-verification exception with trusted certificate validation. The monitoring token remains read-only.
- Future production-style backup and recovery design is outside this lab's release acceptance scope.

## ADR-008 — Zabbix monitoring and operational scope

**Decision:** Deploy a dedicated Ubuntu monitoring guest with Zabbix Server and Agent 2, use active Zabbix agents for Windows guests, and use an official HTTP template with a dedicated read-only API token for Proxmox. The custom Windows health diagnostic is used on demand only, never scheduled.

**Why:** Centralised infrastructure telemetry, service-state triggers and an alert-bearing dashboard provide demonstrable operations experience without introducing unnecessary failure simulation or recovery exercises.

**Trade-offs and follow-ups:** ZABBIX01 was provisioned manually, not through Terraform. Non-critical lab alerts are retained for visibility; they do not imply active remediation. The current Proxmox HTTPS integration requires a temporary certificate-verification exception, which should be replaced by trusted CA validation. Granting `Sys.Modify` merely for a USB-count check is explicitly rejected.

**Scope update:** Backup/restore validation and induced failure simulations are not mandatory project deliverables. Production recovery readiness must not be inferred from this lab.
