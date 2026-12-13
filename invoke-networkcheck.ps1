<#
.SYNOPSIS
    Automated Network Diagnostic & Connectivity Check for Help Desk Triage.
.DESCRIPTION
    Tests local adapter configuration, default gateway reachability, DNS resolution,
    external internet connectivity, and common service ports (HTTP/HTTPS/DNS).
    Exports results to a timestamped CSV log.
.PARAMETER TargetHost
    The domain or IP address to test external connectivity and port checks against.
.EXAMPLE
    .\invoke-networkcheck.ps1 -TargetHost "google.com"
#>

[CmdletBinding()]
param (
    [string]$TargetHost = "google.com"
)

$Timestamp = Get-Date -Format "yyyyMMdd-HHmmss"
$LogDir = Join-Path -Path $PSScriptRoot -ChildPath "logs"
if (-not (Test-Path $LogDir)) { New-Item -Path $LogDir -ItemType Directory | Out-Null }
$LogFile = Join-Path -Path $LogDir -ChildPath "netcheck-$Timestamp.csv"

$Results = [System.Collections.Generic.List[PSCustomObject]]::new()

function Add-CheckResult {
    param ($Category, $Target, $Status, $Details)
    $Results.Add([PSCustomObject]@{
        Timestamp = (Get-Date -Format "yyyy-MM-dd HH:mm:ss")
        Category  = $Category
        Target    = $Target
        Status    = $Status
        Details   = $Details
    })
}

Write-Host "`nStarting Network Diagnostics..." -ForegroundColor Cyan

# 1. Local IP & Default Gateway Check
$NetConfig = Get-NetIPConfiguration | Where-Object { $_.IPv4DefaultGateway -ne $null } | Select-Object -First 1
if ($NetConfig) {
    $LocalIP = $NetConfig.IPv4Address.IPAddress
    $Gateway = $NetConfig.IPv4DefaultGateway.NextHop
    Add-CheckResult -Category "Local Adapter" -Target $NetConfig.InterfaceAlias -Status "PASS" -Details "IP: $LocalIP | Gateway: $Gateway"
    
    # 2. Ping Default Gateway
    $GwPing = Test-Connection -ComputerName $Gateway -Count 2 -Quiet
    $GwStatus = if ($GwPing) { "PASS" } else { "FAIL" }
    Add-CheckResult -Category "Gateway Ping" -Target $Gateway -Status $GwStatus -Details "Local router reachability"
} else {
    Add-CheckResult -Category "Local Adapter" -Target "None" -Status "FAIL" -Details "No active IPv4 default gateway found"
}

# 3. DNS Resolution Check
try {
    $DnsTest = Resolve-DnsName -Name $TargetHost -Type A -ErrorAction Stop | Select-Object -First 1
    Add-CheckResult -Category "DNS Resolution" -Target $TargetHost -Status "PASS" -Details "Resolved to $($DnsTest.IPAddress)"
} catch {
    Add-CheckResult -Category "DNS Resolution" -Target $TargetHost -Status "FAIL" -Details "Could not resolve hostname"
}

# 4. External ICMP Ping (Cloudflare 1.1.1.1)
$ExtPing = Test-Connection -ComputerName "1.1.1.1" -Count 2 -Quiet
$ExtStatus = if ($ExtPing) { "PASS" } else { "FAIL" }
Add-CheckResult -Category "External Ping" -Target "1.1.1.1" -Status $ExtStatus -Details "Public internet ICMP check"

# 5. TCP Port Checks (HTTPS 443 & DNS 53)
$Ports = @(443, 53)
foreach ($Port in $Ports) {
    $PortTarget = if ($Port -eq 53) { "1.1.1.1" } else { $TargetHost }
    $TcpTest = Test-NetConnection -ComputerName $PortTarget -Port $Port -WarningAction SilentlyContinue
    $PortStatus = if ($TcpTest.TcpTestSucceeded) { "PASS" } else { "FAIL" }
    Add-CheckResult -Category "TCP Port Check" -Target "${PortTarget}:$Port" -Status $PortStatus -Details "Port $Port connectivity"
}

# Display Summary & Export CSV
$Results | Format-Table -AutoSize
$Results | Export-Csv -Path $LogFile -NoTypeInformation
Write-Host "Diagnostics complete. Report saved to: $LogFile`n" -ForegroundColor Green