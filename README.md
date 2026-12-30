# Windows system health and event log triage

**Abdi Tadese Alemu** · Windows PowerShell 5.1 · IT support lab

I built a PowerShell script to check a Windows PC when a user reports slow performance or a connection problem. It shows memory and disk use, checks each active network adapter and summarizes errors from the Windows System log.

On my laptop, ping and DNS both succeeded, but the script flagged **12 System log errors in 24 hours**. I grouped the events by source and ID, then checked the firewall settings because half of the errors came from Windows Firewall.

[PowerShell script](./src/SystemHealthTriage.ps1) · [Automated tests](./tests/Test-SystemHealthTriage.ps1) · [MIT license](./LICENSE)

## Windows results · 30 December 2026

| Evidence | What I checked | Result |
| --- | --- | --- |
| [01 · Tests and local checks](./screenshots/01-Automated-Tests-and-Local-Health.png) | I ran the tests with simulated inputs, then checked the laptop with `-SkipNetworkTests`. | All 14 tests passed. The local run showed 38.03% RAM use and 74.29% disk use on C:. It skipped ping and DNS. |
| [02 · Network checks](./screenshots/02-Network-Health-Check.png) | I ran the script again with network checks enabled. | Three interfaces were up, each with one preferred IPv4 address. `1.1.1.1` replied to ping and DNS returned an A record for `example.com`. |
| [03 · System events and firewall](./screenshots/03-System-Events-and-Firewall.png) | I used separate PowerShell commands to group the errors and check the effective firewall profiles. | The 12 events fell into three groups. All three firewall profiles showed `Enabled = True`. |

## Investigating the warning

The script counts every matching error and displays the five newest. Both runs reported 12 errors over overlapping 24-hour periods. I used `Get-WinEvent` to review the full count and read the latest message in each group.

| Source | Event ID | Count | Latest message in the group |
| --- | ---: | ---: | --- |
| Windows Firewall with Advanced Security | 2042 | 6 | The firewall could not read configuration 18. Windows reported access denied. |
| VBoxNetLwf | 12 | 3 | The driver reported an internal error. |
| Microsoft-Windows-TPM-WMI | 1796 | 3 | The Secure Boot update for SBAT failed. |

I checked the Domain, Private and Public profiles with `Get-NetFirewallProfile`. Their current settings could not explain why the earlier reads failed. I left the three findings open and made no configuration changes.

For a follow-up, I would compare event times with any reported symptoms, check whether the driver errors recur during a connection problem and look for the outcome of the next Secure Boot update attempt.

<details>
<summary>How to repeat the event and firewall checks</summary>

Group System log errors from the last 24 hours and show the latest message in each group. The time window moves with each run, so the counts can change.

```powershell
$filter = @{
    LogName   = 'System'
    Level     = 2
    StartTime = (Get-Date).AddHours(-24)
}
Get-WinEvent -FilterHashtable $filter |
    Group-Object -Property ProviderName, Id |
    Sort-Object -Property Count -Descending |
    Format-List Count, Name, @{Label='LatestMessage'; Expression={$_.Group[0].Message}}
```

Check which firewall profiles are enabled.

```powershell
Get-NetFirewallProfile -PolicyStore ActiveStore |
    Select-Object -Property Name, Enabled
```

</details>

## Run the tool

Extract the project ZIP or clone the repository. Open Windows PowerShell 5.1 in the folder containing `src` and `tests`.

**Local checks** read memory, the C: drive, network adapters and the System log. This mode skips both external probes.

```powershell
.\src\SystemHealthTriage.ps1 -SkipNetworkTests
```

**Full checks** also send two pings to `1.1.1.1` and request an IPv4 record for `example.com`. Use this mode where those checks are permitted. A successful result only covers those two destinations.

```powershell
.\src\SystemHealthTriage.ps1
```

The script prints to the console and hides the computer name, username, adapter names and local IP addresses by default. Add `-ShowIdentifiers` for local troubleshooting. Review screenshots before sharing, especially if you include full event messages from the follow-up commands.

### How the script flags results

I chose these thresholds for the lab. They help decide what to investigate first.

| Check | Warning | Critical |
| --- | --- | --- |
| RAM used | 75% to below 90% | 90% or more |
| C: drive used | 80% to below 90% | 90% or more |

For the System log, the script counts level 2 errors over 24 hours. It reports `NO MATCHES` for zero, `REVIEW` for 1–10 and `WARNING` for more than 10. It reports access denial and other query failures separately.

### Run the offline tests

```powershell
.\tests\Test-SystemHealthTriage.ps1
```

The tests use simulated Windows responses and stop at the first failure. A successful run prints 14 `PASS` lines. One test returns the Wi-Fi address first while listing Ethernet first. Matching addresses by interface index keeps each address with the right adapter. Other tests cover missing counters, empty event results, access denial and warning thresholds.
