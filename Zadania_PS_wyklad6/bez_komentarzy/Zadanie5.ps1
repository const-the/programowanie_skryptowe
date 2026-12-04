[CmdletBinding()]
param(
    [int]$Days = 7,
    [string]$csv = (Join-Path -Path $PSScriptRoot -ChildPath 'application_report.csv')
)

$lv = @{ 2 = 'Error'; 3 = 'Warning' }
$st = (Get-Date).AddDays(-$Days)

$ev = Get-WinEvent -FilterHashtable @{
    LogName   = 'Application'
    Level     = 2, 3
    StartTime = $st
} -ErrorAction SilentlyContinue

if (-not $ev) {
    Write-Warning "Brak zdarzen Error/Warning w dzienniku Application z ostatnich $Days dni."
    return
}

$r = $ev | ForEach-Object {
    $msg = ($_.Message -replace "`r?`n", ' ').Trim()
    $rf = '-'
    if ($msg -match '([A-Za-z0-9_.-]+\.(?:exe|dll))') { $rf = $Matches[1] }
    [PSCustomObject]@{
        TimeCreated  = $_.TimeCreated.ToString('yyyy-MM-dd HH:mm:ss')
        ProviderName = $_.ProviderName
        EventID      = $_.Id
        Level        = $lv[[int]$_.Level]
        RelatedFile  = $rf
        Message      = $msg
    }
}

$r |
    Select-Object TimeCreated, ProviderName, EventID, Level, RelatedFile |
    Format-Table -AutoSize

$r | Export-Csv -Path $csv -NoTypeInformation -Encoding UTF8
Write-Host "Zapisano raport CSV: $csv"

Write-Host ""
Write-Host "=== Zdarzenia wg ProviderName ===" -ForegroundColor Cyan
$r |
    Group-Object ProviderName |
    Sort-Object Count -Descending |
    Select-Object @{ Name = 'ProviderName'; Expression = { $_.Name } },
                  @{ Name = 'Liczba';       Expression = { $_.Count } } |
    Format-Table -AutoSize

Write-Host "=== Zdarzenia wg poziomu (Level) ===" -ForegroundColor Cyan
$r |
    Group-Object Level |
    Sort-Object Count -Descending |
    Select-Object @{ Name = 'Level';  Expression = { $_.Name } },
                  @{ Name = 'Liczba'; Expression = { $_.Count } } |
    Format-Table -AutoSize
