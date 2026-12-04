[CmdletBinding()]
param([string]$sp = $PSScriptRoot)

Write-Host "=== 1. Audyt zmiennej PATH ===" -ForegroundColor Cyan
Write-Host "Sciezki z PATH, ktore fizycznie nie istnieja:"
$env:PATH -split ';' |
    Where-Object { $_ -ne '' } |
    Where-Object { -not (Test-Path -Path $_) } |
    ForEach-Object { Write-Host "  [BRAK] $_" -ForegroundColor Yellow }

$pm = [Environment]::GetEnvironmentVariable('PATH', 'Machine') -split ';' | Where-Object { $_ -ne '' }
$pu = [Environment]::GetEnvironmentVariable('PATH', 'User')    -split ';' | Where-Object { $_ -ne '' }

Write-Host ""
Write-Host "Liczba sciezek PATH (Machine): $(@($pm).Count)"
Write-Host "Liczba sciezek PATH (User):    $(@($pu).Count)"

Write-Host ""
Write-Host "=== 2. Potencjalne sekrety w zmiennych srodowiskowych ===" -ForegroundColor Cyan
Get-ChildItem -Path Env: |
    Where-Object { $_.Name -match 'KEY|TOKEN|SECRET|PASS' } |
    Select-Object Name |
    Format-Table -AutoSize

Write-Host "=== 3. Podpisy cyfrowe skryptow (.ps1) w '$sp' ===" -ForegroundColor Cyan
if (-not (Test-Path -Path $sp -PathType Container)) {
    Write-Warning "Katalog '$sp' nie istnieje - pomijam weryfikacje podpisow."
    return
}

Get-ChildItem -Path $sp -Filter '*.ps1' -File |
    ForEach-Object { Get-AuthenticodeSignature -FilePath $_.FullName } |
    Select-Object `
        @{ Name = 'Plik';     Expression = { Split-Path -Path $_.Path -Leaf } },
        @{ Name = 'Status';   Expression = { $_.Status } },
        @{ Name = 'Wystawca'; Expression = {
                if ($_.SignerCertificate) { $_.SignerCertificate.Subject } else { '(brak podpisu)' }
            } } |
    Format-Table -AutoSize
