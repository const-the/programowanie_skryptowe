<#
.SYNOPSIS
    Zadanie 3 - analiza i anonimizacja pliku logu: incydenty (Select-String),
    ekstrakcja IPv4 ([regex]::Matches) oraz anonimizacja (-replace).
.PARAMETER LogPath
    Sciezka do pliku logu wejsciowego (domyslnie app_security.log w katalogu skryptu).
.EXAMPLE
    .\Zadanie3.ps1 -LogPath .\app_security.log
#>

[CmdletBinding()]
param(
    [string]$LogPath = (Join-Path -Path $PSScriptRoot -ChildPath 'app_security.log')
)

if (-not (Test-Path -Path $LogPath -PathType Leaf)) {
    Write-Error "Nie znaleziono pliku logu '$LogPath'."
    return
}

# === 1. Wyszukiwanie incydentow (Select-String - obiektowy grep) ===
Write-Host "=== 1. Incydenty (ERROR / FAILED / UNAUTHORIZED) ===" -ForegroundColor Cyan

# Select-String zwraca obiekty MatchInfo z polami Filename, LineNumber, Line
Select-String -Path $LogPath -Pattern 'ERROR', 'FAILED', 'UNAUTHORIZED' |
    Select-Object Filename, LineNumber, Line |
    Format-Table -AutoSize -Wrap

# === 2. Ekstrakcja wszystkich adresow IPv4 ([regex]::Matches) ===
Write-Host "=== 2. Zestawienie adresow IPv4 (malejaco) ===" -ForegroundColor Cyan

# Wczytanie calej tresci jako jeden string (-Raw) i dopasowanie wzorca IPv4.
# [regex]::Matches zwraca wszystkie trafienia, takze dwa adresy w jednym wierszu.
$trescLogu = Get-Content -Path $LogPath -Raw
$wzorzecIP = '\b(?:\d{1,3}\.){3}\d{1,3}\b'

[regex]::Matches($trescLogu, $wzorzecIP) |
    ForEach-Object { $_.Value } |
    Group-Object |
    Sort-Object Count -Descending |
    Select-Object `
        @{ Name = 'AdresIP';   Expression = { $_.Name } },
        @{ Name = 'Wystapien'; Expression = { $_.Count } } |
    Format-Table -AutoSize

# === 3. Anonimizacja danych wrazliwych (-replace) ===
Write-Host "=== 3. Anonimizacja (IP -> [UKRYTE_IP], e-mail -> [UKRYTY_EMAIL]) ===" -ForegroundColor Cyan

$wzorzecEmail = '[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}'
$plikWyj = Join-Path -Path $PSScriptRoot -ChildPath 'app_security_anon.log'

# Operator -replace dziala na calym lancuchu; zapis z kodowaniem UTF-8
(Get-Content -Path $LogPath -Raw) `
    -replace $wzorzecIP, '[UKRYTE_IP]' `
    -replace $wzorzecEmail, '[UKRYTY_EMAIL]' |
    Set-Content -Path $plikWyj -Encoding UTF8

Write-Host "Zapisano zanonimizowana kopie: $plikWyj"
