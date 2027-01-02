# On-demand Windows server health checks

`Test-LabServerHealth.ps1` is a **read-only, manually invoked** diagnostic utility validated on the Windows Server 2025 lab guests DC01 and FS01. It is **not scheduled**; Zabbix provides continuous monitoring.

## Prerequisites

- Windows PowerShell 5.1 and an elevated administrative session.
- Execute **locally** on a server named `DC01` or `FS01`. Other hostnames are deliberately rejected.
- Windows Storage and SMB cmdlets available. On DC01, the `ActiveDirectory` module and working AD/DNS services must also be available.
- On FS01, the domain secure channel and the `LabData` SMB share must exist.

## Run

From the directory containing the script:

```powershell
.\Test-LabServerHealth.ps1
```

Override the default **minimum percentage of disk space that must remain free** (20%):

```powershell
.\Test-LabServerHealth.ps1 -DiskWarningPercent 15
```

Each check emits `PASS`, `WARN` or `FAIL`, followed by a summary. Exit code `0` means no warnings/failures, `1` means at least one warning without failures, and `2` means at least one failure.

## Scope

| All servers | DC01 | FS01 |
|---|---|---|
| NTFS volume free space and reported health | NTDS, DNS, KDC and Netlogon services; SYSVOL/NETLOGON shares; AD DNS SRV lookup | Domain secure channel; SMB Server service; LabData share; Secure Boot state |

The tool is intentionally small and environment-specific. Some missing-service/module errors can stop execution rather than produce per-check failures. It does not validate backups, perform recovery, repair services, modify configurations or replace continuous Zabbix monitoring.
