# Infrastructure architecture

![Single-node infrastructure architecture](diagrams/infrastructure-architecture.svg)

## System boundaries

- **Bare Metal Host:** one standalone Proxmox VE node; integrated Ethernet uplink; existing internal NVMe used for the hypervisor and VM disks.
- **Management Workstation:** separate Windows computer running Terraform, PowerShell 7, Git, and administration tools.
- **DC01:** Windows Server with Active Directory Domain Services (AD DS) and AD-integrated DNS.
- **FS01:** Windows Server joined to the lab domain; SMB shares and NTFS permissions.
- **ZABBIX01:** dedicated Ubuntu Server guest hosting Zabbix Server, PostgreSQL, Nginx and Zabbix Agent 2 for centralised monitoring.
- **CLIENT01:** optional Windows test client, permitted only after storage and memory usage are measured.

The baseline has no dedicated automation server, cluster, Ceph storage, Kubernetes, cloud directory sync, or additional physical storage purchase.

## Logical management and service flows

1. Management workstation to Proxmox HTTPS API: Terraform provisions and changes VM resources through scoped credentials.
2. Management workstation to Windows guests: PowerShell remoting (WinRM) after network, authentication, and firewall prerequisites are verified.
3. Member servers and optional clients to DC01: AD-integrated DNS and domain authentication.
4. Domain users/groups to FS01: authorised SMB access controlled by share and NTFS ACLs.
5. Zabbix Server to Proxmox HTTPS API: dedicated read-only token for node, storage and virtual-machine monitoring.
6. DC01 and FS01 Zabbix Agent 2 active checks to ZABBIX01: guest resource, filesystem and service-state monitoring.
7. ZABBIX01 local agent: Ubuntu CPU, memory and filesystem checks.

## Deployed resource allocation and constraints

| Component | vCPU | Memory | Virtual disk |
|---|---:|---:|---:|
| DC01 | 2 | 4 GiB | 55 GiB |
| FS01 | 2 | 4 GiB | 55 GiB OS + 20 GiB manually attached data disk |
| ZABBIX01 | 2 | 4 GiB | 30 GiB |
| CLIENT01 (optional, not deployed) | 2 | 4 GiB (proposed) | Not allocated |

The deployed single-node Proxmox host has approximately **32 GiB RAM and 256 GB nominal internal NVMe**. The Windows Server 2025 generalised baseline (VM100) is retained as a powered-off template. The virtual disk allocations shown above are logical allocations, not equivalent to physically consumed thin-provisioned space. Monitor resource headroom and actual allocation before adding guests.

**Deployed storage:** Proxmox uses the ext4/LVM-thin layout, with `local` directory storage and `local-lvm` thin-provisioned VM volumes. FS01 has a separate 20 GiB data disk attached and configured manually; Terraform intentionally ignores disk changes on FS01. Avoid sustained snapshots on a nearly full disk. ZABBIX01 was created manually rather than through Terraform.

## Network design

- One Proxmox Linux bridge, `vmbr0`, over the existing Ethernet uplink.
- A static, documented management address; fixed/reserved addresses for server VMs.
- Domain members use DC01 as their DNS resolver.
- Existing home router continues handling LAN DHCP and gateway routing.
- No competing DHCP service or changes to household DNS defaults.
- No internet-facing Proxmox UI, WinRM or SMB administration endpoints.
- Lab DNS and IP configuration are deployed but intentionally omitted from the public repository. Public examples must use reserved documentation names and addresses only.

This initial bridged design trades stronger network isolation for simpler management. Reassess isolation when introducing untrusted devices, additional exposed services or more sensitive workloads.

## Deployment and operations boundaries

- Start from a clean, non-domain-joined Windows Server baseline; generalise before templating. Do not use a promoted domain controller as a general-purpose template.
- Separate provisioning of VMs from guest-side promotion/domain configuration.
- Validate Terraform plans, especially operations that could replace or destroy persistent infrastructure; test destruction on disposable VMs, **not** DC01 or FS01.
- Backup/restore exercises and failure simulations were explicitly removed from this portfolio project's release acceptance scope; no recovery validation is claimed.
- Run Windows health checks only on demand; Zabbix provides ongoing infrastructure monitoring.

## Risks and controls

| Risk | Initial control |
|---|---|
| Host network/driver instability | Check interface identity, kernel messages and sustained connectivity before domain deployment |
| Single NVMe capacity exhaustion | Monitor actual thin-pool allocation and free space, remove disposable artefacts |
| Host reinstallation/data loss | This single-node lab has no demonstrated recovery procedure; installation or migration must be planned separately |
| DNS misconfiguration affects household devices | Retain router DHCP/DNS settings; configure lab members explicitly |
| Terraform destructive change | Review every plan; isolate tests; prevent accidental persistent-VM destroy |
| Public repo leaks credentials/state/identifiers | Ignore local state, secrets and values; inspect Git diff and SVG content before commits |
| Evaluation licensing time window | Verify legal evaluation terms and record installation/expiry dates privately |

## Release acceptance criteria

All the following must have evidence before v1.0.0:

1. Proxmox management, network and storage baseline verified.
2. Terraform successfully creates, modifies and destroys a **disposable** test VM; repeatability demonstrated.
3. DC01 serves working AD DS and DNS; FS01 is domain joined and authenticates.
4. SMB share and NTFS access controls are tested with allowed and denied access.
5. PowerShell scripts safely manage lab OUs, users, groups and JML scenarios on repeat execution.
6. At least one Group Policy application is confirmed and troubleshot if necessary.
7. Health/configuration validation produces meaningful pass/fail/error evidence.
8. Zabbix collects and displays hypervisor, Windows, Linux, virtual-machine and key-service monitoring data; expected lab alerts and security limitations are documented.
9. Documentation, diagrams and sample output are reviewed and sanitised. Create the `v1.0.0` release tag only after the release acceptance audit is approved.

Optional CLIENT01, Ansible, Packer, DSC, and additional infrastructure are outside the mandatory completion criteria.
