# Automated Windows Infrastructure Lab

A hands-on, single-node infrastructure engineering lab for provisioning, administering, validating, and monitoring Windows Server infrastructure using **Proxmox VE**, **Terraform**, **PowerShell**, **Active Directory**, **DNS**, and **Zabbix**.

![Infrastructure architecture](docs/diagrams/infrastructure-architecture.svg)

## Objectives

- Operate a standalone Proxmox VE host with documented networking, storage, scoped access control and monitoring.
- Provision and manage Windows Server VMs reproducibly through Terraform.
- Configure AD DS, integrated DNS, a domain-joined member server, SMB shares, and Group Policy using PowerShell where appropriate.
- Automate basic user/group/OU administration and joiner–mover–leaver (JML) test scenarios.
- Produce repeatable validation, troubleshooting evidence, infrastructure monitoring, and a documented v1.0.0 release.

## Infrastructure components

| Component | Role | Design allocation |
|---|---|---|
| Bare Metal Host | Standalone Proxmox VE node | Shared physical resources |
| Management Workstation | Terraform, PowerShell, Git and documentation | Separate Windows workstation |
| DC01 | Windows Server domain controller and DNS | 2 vCPU, 4 GiB RAM, 55 GiB virtual disk |
| FS01 | Windows Server member server and SMB file services | 2 vCPU, 4 GiB RAM, 55 GiB OS disk + 20 GiB data disk |
| ZABBIX01 | Ubuntu Server monitoring VM (manually provisioned) | 2 vCPU, 4 GiB RAM, 30 GiB virtual disk |
| CLIENT01 | Optional domain-joined test client | Provisioned when sufficient resources are available |

Resource allocations describe the deployed lab configuration and are monitored for actual utilisation. VM virtual-disk sizes are not the same as physical space consumed on thin-provisioned storage. Exact addresses, host identifiers, credentials, and hardware inventory are excluded from this public repository.

## Automation boundaries

**Terraform** provisions and manages Proxmox virtual resources. **PowerShell** configures Windows and its infrastructure roles. The management workstation runs both tools initially; a dedicated automation VM is not required.

## Deployment and usage

Follow the [deployment and usage guide](docs/deployment-guide.md) for Terraform configuration, Windows PowerShell scripts, validation commands, manual steps and operational limitations. This is a hybrid manual/automated lab, not an unattended end-to-end deployment.

## Roadmap

| Phase | Outcome | Verification checkpoint |
|---|---|---|
| 0 — Plan | Hardware assessment, architecture, repository baseline | Design and installation risks reviewed |
| 1 — Platform | Proxmox installation, network, storage, admin access | Stable management, storage and network checks |
| 2 — Guest baseline | Clean Windows Server installation/template | Reusable baseline and remote administration tested |
| 3 — Infrastructure as code | Terraform VM provisioning and lifecycle | Disposable VM plan/apply/change/destroy tested |
| 4 — Core services | DC01 AD DS/DNS and domain-joined FS01 | DNS, domain membership, authentication validated |
| 5 — Identity and access | AD, JML, file permissions and GPO automation | Idempotence and intended access behaviour verified |
| 6 — Monitoring | On-demand health checks and Zabbix infrastructure monitoring | Live OS, service, VM and hypervisor monitoring validated |
| 7 — Release | Integration, documentation, sanitisation | Acceptance criteria met and v1.0.0 tagged |

The optional client and supplementary frameworks are not v1.0.0 prerequisites. Project completion is defined by the acceptance criteria in [Architecture](docs/architecture.md).

## Monitoring & observability

The lab uses **Zabbix 8.0** to monitor the Proxmox VE hypervisor and its Windows Server and Linux guests. ZABBIX01 runs Ubuntu Server, Zabbix Server, PostgreSQL and Nginx. The monitoring dashboard displays live metrics, VM status, infrastructure availability and active alerts.

![Zabbix infrastructure dashboard with live service and VM alerts](docs/images/zabbix-monitoring-overview.png)

*The dashboard includes accepted lab warnings; alert visibility demonstrates trigger evaluation, not an all-clear production environment.*

| Monitored system | Collection method | Verified capabilities |
|---|---|---|
| Bare Metal Host (Proxmox VE) | Official Proxmox VE by HTTP template with read-only API token | Hypervisor CPU, memory, storage, SMART health, guest discovery and VM power states |
| DC01 | Zabbix Agent 2 (active) | CPU, memory, uptime and discovered NTDS, DNS and Netlogon service alerts |
| FS01 | Zabbix Agent 2 (active) | CPU, memory, uptime, C:/D: disk utilisation and discovered SMB Server and Netlogon service alerts |
| ZABBIX01 | Zabbix Agent 2 | Linux resource, uptime and filesystem monitoring |

**Operational boundaries:** PowerShell health checks are on-demand only. Backup/restore tests and failure simulations were explicitly excluded from this lab's release scope. Expected or noncritical alerts remain visible. Proxmox's temporary certificate-validation exception must be replaced with trusted TLS verification; the read-only monitoring account is not granted modification privileges for USB inventory checks.

## On-demand Windows validation

The read-only [Windows server health-check script](powershell/validation/Test-LabServerHealth.ps1) validates disk, AD/DNS and SMB health when manually executed on DC01 or FS01. It is not scheduled; see the [usage guide](powershell/validation/README.md) for prerequisites, checks and exit codes.

## Documentation

- [Deployment and usage guide](docs/deployment-guide.md)
- [Architecture, resource assumptions, and acceptance criteria](docs/architecture.md)
- [Design decisions and project conventions](docs/design-decisions.md)
- [Project log and milestone status](docs/project-log.md)

## Release verification

The [v1.0.0 acceptance checklist](docs/release-checklist-v1.0.0.md) records verification evidence and accepted lab limitations. The [v1.0.0 release notes](docs/release-notes-v1.0.0.md) summarise the completed milestone. **Version [v1.0.0](https://github.com/prasaddkadam/automated-windows-infrastructure-lab/releases/tag/v1.0.0) was published on 2 January 2027** from commit `957cc21`. Later documentation corrections on `main` do not modify that immutable release snapshot.
