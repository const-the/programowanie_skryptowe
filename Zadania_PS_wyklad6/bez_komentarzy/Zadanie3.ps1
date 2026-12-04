[CmdletBinding()]
param([string]$lp = (Join-Path -Path $PSScriptRoot -ChildPath 'app_security.log'))

if (-not (Test-Path -Path $lp -PathType Leaf)) {
    Write-Error "Nie znaleziono pliku logu '$lp'."
    return
}

Write-Host "=== 1. Incydenty (ERROR / FAILED / UNAUTHORIZED) ===" -ForegroundColor Cyan
Select-String -Path $lp -Pattern 'ERROR', 'FAILED', 'UNAUTHORIZED' |
    Select-Object Filename, LineNumber, Line |
    Format-Table -AutoSize -Wrap

Write-Host "=== 2. Zestawienie adresow IPv4 (malejaco) ===" -ForegroundColor Cyan
$t = Get-Content -Path $lp -Raw
$rxIp = '\b(?:\d{1,3}\.){3}\d{1,3}\b'

[regex]::Matches($t, $rxIp) |
    ForEach-Object { $_.Value } |
    Group-Object |
    Sort-Object Count -Descending |
    Select-Object `
        @{ Name = 'AdresIP';   Expression = { $_.Name } },
        @{ Name = 'Wystapien'; Expression = { $_.Count } } |
    Format-Table -AutoSize

Write-Host "=== 3. Anonimizacja (IP -> [UKRYTE_IP], e-mail -> [UKRYTY_EMAIL]) ===" -ForegroundColor Cyan
$rxMail = '[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}'
$out = Join-Path -Path $PSScriptRoot -ChildPath 'app_security_anon.log'

(Get-Content -Path $lp -Raw) `
    -replace $rxIp, '[UKRYTE_IP]' `
    -replace $rxMail, '[UKRYTY_EMAIL]' |
    Set-Content -Path $out -Encoding UTF8

Write-Host "Zapisano zanonimizowana kopie: $out"
