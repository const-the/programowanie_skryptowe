[CmdletBinding()]
param(
    [int]$Days = 14,
    [string]$op
)

if (-not $op) {
    $ts = Get-Date -Format 'yyyy-MM-dd-HH-mm'
    $op = Join-Path -Path $PSScriptRoot -ChildPath "failed_logons_$ts.csv"
}

$lt = @{
    2  = 'Interaktywne'
    3  = 'Sieciowe'
    4  = 'Batch'
    5  = 'Usluga'
    7  = 'Odblokowanie'
    8  = 'NetworkCleartext'
    9  = 'NewCredentials'
    10 = 'RDP'
    11 = 'CachedInteractive'
}

$st = (Get-Date).AddDays(-$Days)

try {
    $ev = Get-WinEvent -FilterHashtable @{
        LogName   = 'Security'
        Id        = 4625
        StartTime = $st
    } -ErrorAction Stop
}
catch {
    Write-Host "Nie udalo sie pobrac zdarzen z dziennika Security." -ForegroundColor Red
    Write-Host "Przyczyna: $($_.Exception.Message)" -ForegroundColor Red
    Write-Host "Uruchom konsole jako Administrator i sprawdz, czy istnieja zdarzenia 4625." -ForegroundColor Yellow
    return
}

$r = $ev | ForEach-Object {
    $xml = [xml]$_.ToXml()
    $pola = $xml.Event.EventData.Data
    $kod = [int]($pola | Where-Object { $_.Name -eq 'LogonType' }).'#text'
    $opis = if ($lt.ContainsKey($kod)) { $lt[$kod] } else { 'Nieznany' }
    [PSCustomObject]@{
        TimeCreated      = $_.TimeCreated.ToString('yyyy-MM-dd HH:mm:ss')
        TargetUserName   = ($pola | Where-Object { $_.Name -eq 'TargetUserName' }).'#text'
        TargetDomainName = ($pola | Where-Object { $_.Name -eq 'TargetDomainName' }).'#text'
        IpAddress        = ($pola | Where-Object { $_.Name -eq 'IpAddress' }).'#text'
        WorkstationName  = ($pola | Where-Object { $_.Name -eq 'WorkstationName' }).'#text'
        LogonType        = $kod
        LogonTypeDesc    = $opis
        FailureReason    = ($pola | Where-Object { $_.Name -eq 'FailureReason' }).'#text'
        SubStatus        = ($pola | Where-Object { $_.Name -eq 'SubStatus' }).'#text'
    }
}

$r |
    Select-Object TimeCreated, TargetUserName, IpAddress, LogonType, LogonTypeDesc, SubStatus |
    Format-Table -AutoSize

try {
    $r | Export-Csv -Path $op -NoTypeInformation -Encoding UTF8 -ErrorAction Stop
    Write-Host "Zapisano raport CSV: $op"
}
catch {
    Write-Host "Blad zapisu raportu do '$op': $($_.Exception.Message)" -ForegroundColor Red
}

Write-Host ""
Write-Host "=== Analiza zrodel ataku ===" -ForegroundColor Cyan
$g = $r |
    Where-Object { $_.IpAddress -and $_.IpAddress -ne '-' } |
    Group-Object IpAddress |
    Sort-Object Count -Descending

if ($g) {
    $top = $g | Select-Object -First 1
    $last = $top.Group | Sort-Object TimeCreated -Descending | Select-Object -First 1 -ExpandProperty TimeCreated
    Write-Host "Najwiecej prob z adresu: $($top.Name) ($($top.Count) prob)"
    Write-Host "Ostatnia proba z tego adresu: $last"
}
else {
    Write-Host "Brak zdarzen z uzytecznym adresem IP."
}

Write-Host ""
Write-Host "=== Nieudane logowania wg adresu IP ===" -ForegroundColor Cyan
$g |
    Select-Object @{ Name = 'IpAddress'; Expression = { $_.Name } },
                  @{ Name = 'Proby';     Expression = { $_.Count } } |
    Format-Table -AutoSize
