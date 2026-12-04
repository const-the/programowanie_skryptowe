<#
.SYNOPSIS
    Zadanie 6 - analiza nieudanych logowan (Event ID 4625) z dziennika Security.
.DESCRIPTION
    Parsuje sekcje XML <EventData> kazdego zdarzenia, mapuje LogonType na opis
    slowny, buduje raport CSV i wskazuje najaktywniejszy adres IP. Odczyt dziennika
    Security wymaga uruchomienia konsoli jako Administrator.
.PARAMETER Days
    Liczba dni wstecz do analizy (domyslnie 14).
.PARAMETER OutputPath
    Opcjonalna sciezka raportu CSV (domyslnie failed_logons_<timestamp>.csv).
.EXAMPLE
    .\Zadanie6.ps1 -Days 14
#>

[CmdletBinding()]
param(
    [int]$Days = 14,
    [string]$OutputPath
)

# Domyslna sciezka CSV: katalog skryptu + timestamp w nazwie
if (-not $OutputPath) {
    $timestamp = Get-Date -Format 'yyyy-MM-dd-HH-mm'
    $OutputPath = Join-Path -Path $PSScriptRoot -ChildPath "failed_logons_$timestamp.csv"
}

# Slownik (Hashtable) mapujacy kod LogonType na czytelny opis
$logonTypes = @{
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

$poczatek = (Get-Date).AddDays(-$Days)

# Pobranie zdarzen 4625 - Filter Left + try/catch z bledem terminujacym
try {
    $zdarzenia = Get-WinEvent -FilterHashtable @{
        LogName   = 'Security'
        Id        = 4625
        StartTime = $poczatek
    } -ErrorAction Stop
}
catch {
    Write-Host "Nie udalo sie pobrac zdarzen z dziennika Security." -ForegroundColor Red
    Write-Host "Przyczyna: $($_.Exception.Message)" -ForegroundColor Red
    Write-Host "Uruchom konsole jako Administrator i sprawdz, czy istnieja zdarzenia 4625." -ForegroundColor Yellow
    return
}

# Parsowanie XML kazdego zdarzenia i budowa raportu
$raport = $zdarzenia | ForEach-Object {

    # Sparsowanie calego zdarzenia do XML i wyciagniecie sekcji <EventData>
    $xml = [xml]$_.ToXml()
    $pola = $xml.Event.EventData.Data

    # Pola pobieramy po stalej, angielskiej nazwie (.Name) i wartosci (.'#text')
    $logonTypeRaw = ($pola | Where-Object { $_.Name -eq 'LogonType' }).'#text'
    $kod = [int]$logonTypeRaw

    # Mapowanie kodu na opis ze slownika (switch/Hashtable)
    $opis = if ($logonTypes.ContainsKey($kod)) { $logonTypes[$kod] } else { 'Nieznany' }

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

# Wyswietlenie raportu w konsoli
$raport |
    Select-Object TimeCreated, TargetUserName, IpAddress, LogonType, LogonTypeDesc, SubStatus |
    Format-Table -AutoSize

# Zapis raportu do CSV - zabezpieczony try/catch z bledem terminujacym
try {
    $raport | Export-Csv -Path $OutputPath -NoTypeInformation -Encoding UTF8 -ErrorAction Stop
    Write-Host "Zapisano raport CSV: $OutputPath"
}
catch {
    Write-Host "Blad zapisu raportu do '$OutputPath': $($_.Exception.Message)" -ForegroundColor Red
}

# Najaktywniejszy adres IP (bez pustych i "-") oraz godzina ostatniej proby
Write-Host ""
Write-Host "=== Analiza zrodel ataku ===" -ForegroundColor Cyan
$wgIP = $raport |
    Where-Object { $_.IpAddress -and $_.IpAddress -ne '-' } |
    Group-Object IpAddress |
    Sort-Object Count -Descending

if ($wgIP) {
    $najgorszy = $wgIP | Select-Object -First 1
    $ostatnia = $najgorszy.Group |
        Sort-Object TimeCreated -Descending |
        Select-Object -First 1 -ExpandProperty TimeCreated
    Write-Host "Najwiecej prob z adresu: $($najgorszy.Name) ($($najgorszy.Count) prob)"
    Write-Host "Ostatnia proba z tego adresu: $ostatnia"
}
else {
    Write-Host "Brak zdarzen z uzytecznym adresem IP."
}

# Zestawienie liczby nieudanych logowan wg adresu IP (malejaco)
Write-Host ""
Write-Host "=== Nieudane logowania wg adresu IP ===" -ForegroundColor Cyan
$wgIP |
    Select-Object @{ Name = 'IpAddress'; Expression = { $_.Name } },
                  @{ Name = 'Proby';     Expression = { $_.Count } } |
    Format-Table -AutoSize
