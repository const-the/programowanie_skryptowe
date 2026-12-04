[CmdletBinding()]
param(
    [string]$csv = (Join-Path -Path $PSScriptRoot -ChildPath 'system_health.csv'),
    [string]$json = (Join-Path -Path $PSScriptRoot -ChildPath 'system_health.json'),
    [string]$dl = 'C'
)

function Get-SystemHealth {
    <#
    .SYNOPSIS
        Zbiera aktualne metryki zasobow, uslug i bezpieczenstwa sesji Windows.
    .DESCRIPTION
        Zwraca [PSCustomObject] z metrykami CPU, RAM (GB), dysku (GB), liczba
        dzialajacych uslug, polityka wykonywania oraz znacznikiem czasu.
    .PARAMETER dl
        Litera dysku do analizy (domyslnie "C").
    .EXAMPLE
        Get-SystemHealth
    #>
    [CmdletBinding()]
    param([string]$dl = 'C')

    $c = Get-CimInstance -ClassName Win32_Processor | Measure-Object -Property LoadPercentage -Average
    $cl = [math]::Round($c.Average, 2)

    $os = Get-CimInstance -ClassName Win32_OperatingSystem
    $rt = [math]::Round($os.TotalVisibleMemorySize / 1MB, 2)
    $rf = [math]::Round($os.FreePhysicalMemory / 1MB, 2)
    $ru = [math]::Round($rt - $rf, 2)
    $rp = [math]::Round(($ru / $rt) * 100, 2)

    $d = Get-PSDrive -Name $dl
    $du = [math]::Round($d.Used / 1GB, 2)
    $fr = [math]::Round($d.Free / 1GB, 2)
    $tot = $d.Used + $d.Free
    $fp = if ($tot -gt 0) { [math]::Round(($d.Free / $tot) * 100, 2) } else { 0 }

    $rn = (Get-Service | Where-Object { $_.Status -eq 'Running' }).Count

    $ep = Get-ExecutionPolicy
    if ($ep -in 'Bypass', 'Unrestricted') {
        Write-Warning "ExecutionPolicy = $ep - obnizona ochrona przed niepodpisanymi skryptami."
    }

    [PSCustomObject]@{
        Timestamp         = Get-Date -Format 'yyyy-MM-dd HH:mm:ss'
        CPU_Load_Percent  = $cl
        RAM_Total_GB      = $rt
        RAM_Free_GB       = $rf
        RAM_Used_GB       = $ru
        RAM_Used_Percent  = $rp
        Disk              = $dl
        Disk_Used_GB      = $du
        Disk_Free_GB      = $fr
        Disk_Free_Percent = $fp
        Services_Running  = $rn
        ExecutionPolicy   = $ep.ToString()
    }
}

Write-Host "=== Get-SystemHealth - metryki biezace ===" -ForegroundColor Cyan
$h = Get-SystemHealth -dl $dl
$h | Format-List

$h | Export-Csv -Path $csv -Append -NoTypeInformation -Encoding UTF8
Write-Host "Dopisano pomiar do CSV: $csv"

$h | ConvertTo-Json | Set-Content -Path $json -Encoding UTF8
Write-Host "Zapisano stan do JSON:  $json"
