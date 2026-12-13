# Network Diagnostics & Connectivity Tool (PowerShell)

A lightweight Windows PowerShell diagnostic utility built for Level 1/2 Help Desk triage. It isolates network faults across the OSI layers—verifying local IP assignment, gateway reachability, DNS resolution, external internet access, and TCP port connectivity—and exports a timestamped CSV report for ticketing documentation.

## Features
- **Adapter & Gateway Audit:** Detects active network interfaces, local IPv4 addresses, and default gateways.
- **DNS & ICMP Testing:** Separates local LAN/router issues from ISP outages and DNS failures.
- **Port Connectivity Checks:** Verifies outbound TCP ports (`443` HTTPS and `53` DNS).
- **Automated CSV Logging:** Exports timestamped results to `logs/` for easy attachment to IT support tickets.

## Usage
```powershell
# Run with default target (google.com)
.\invoke-networkcheck.ps1

# Run against a custom domain
.\invoke-networkcheck.ps1 -TargetHost "microsoft.com"
