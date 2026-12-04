<#
.SYNOPSIS
    Zadanie 2 - audyt zmiennej PATH, wykrywanie sekretow w Env: oraz
    weryfikacja podpisow cyfrowych skryptow .ps1 (Authenticode).
.PARAMETER ScriptsPath
    Katalog ze skryptami .ps1 do sprawdzenia (domyslnie $PSScriptRoot).
.EXAMPLE
    .\Zadanie2.ps1 -ScriptsPath C:\Skrypty
#>

[CmdletBinding()]
param(
    [string]$ScriptsPath = $PSScriptRoot
)

# === 1. Audyt zmiennej PATH ===
Write-Host "=== 1. Audyt zmiennej PATH ===" -ForegroundColor Cyan

# Rozbicie PATH wzgledem ';' i wypisanie wpisow, ktore nie istnieja na dysku
Write-Host "Sciezki z PATH, ktore fizycznie nie istnieja:"
$env:PATH -split ';' |
    Where-Object { $_ -ne '' } |
    Where-Object { -not (Test-Path -Path $_) } |
    ForEach-Object { Write-Host "  [BRAK] $_" -ForegroundColor Yellow }

# Odczyt PATH osobno dla zakresu Machine i User przez klase [Environment]
$pathMachine = [Environment]::GetEnvironmentVariable('PATH', 'Machine') -split ';' | Where-Object { $_ -ne '' }
$pathUser    = [Environment]::GetEnvironmentVariable('PATH', 'User')    -split ';' | Where-Object { $_ -ne '' }

Write-Host ""
Write-Host "Liczba sciezek PATH (Machine): $(@($pathMachine).Count)"
Write-Host "Liczba sciezek PATH (User):    $(@($pathUser).Count)"

# === 2. Wykrywanie potencjalnych sekretow w Env: (tylko nazwy) ===
Write-Host ""
Write-Host "=== 2. Potencjalne sekrety w zmiennych srodowiskowych ===" -ForegroundColor Cyan

# Celowo wybieramy tylko Name (bez .Value), aby nie ujawnic kluczy/tokenow w logach
Get-ChildItem -Path Env: |
    Where-Object { $_.Name -match 'KEY|TOKEN|SECRET|PASS' } |
    Select-Object Name |
    Format-Table -AutoSize

# === 3. Weryfikacja podpisow cyfrowych skryptow .ps1 ===
Write-Host "=== 3. Podpisy cyfrowe skryptow (.ps1) w '$ScriptsPath' ===" -ForegroundColor Cyan

if (-not (Test-Path -Path $ScriptsPath -PathType Container)) {
    Write-Warning "Katalog '$ScriptsPath' nie istnieje - pomijam weryfikacje podpisow."
    return
}

# Dla kazdego pliku .ps1 sprawdzamy podpis Authenticode i wyswietlamy status
Get-ChildItem -Path $ScriptsPath -Filter '*.ps1' -File |
    ForEach-Object { Get-AuthenticodeSignature -FilePath $_.FullName } |
    Select-Object `
        @{ Name = 'Plik';     Expression = { Split-Path -Path $_.Path -Leaf } },
        @{ Name = 'Status';   Expression = { $_.Status } },
        @{ Name = 'Wystawca'; Expression = {
                if ($_.SignerCertificate) { $_.SignerCertificate.Subject } else { '(brak podpisu)' }
            } } |
    Format-Table -AutoSize
