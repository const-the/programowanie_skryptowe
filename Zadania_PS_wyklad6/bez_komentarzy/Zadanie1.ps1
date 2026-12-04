function Find-ProcessByName {
    [CmdletBinding()]
    param([Parameter(Mandatory = $true, Position = 0)][string]$pat)

    $p = Get-Process -Name "*$pat*" -ErrorAction SilentlyContinue

    if (-not $p) {
        Write-Host "Nie znaleziono procesow dla wzorca '*$pat*'." -ForegroundColor Yellow
        return
    }

    $p |
        Select-Object Name, Id,
            @{ Name = 'RAM_MB'; Expression = { [math]::Round($_.WorkingSet64 / 1MB, 2) } } |
        Sort-Object RAM_MB -Descending |
        Format-Table -AutoSize

    $m = $p | Measure-Object -Property WorkingSet64 -Sum -Average

    Write-Host "--- Podsumowanie dla wzorca '*$pat*' ---"
    Write-Host "Liczba procesow        : $($m.Count)"
    Write-Host "Laczne zuzycie RAM (MB): $([math]::Round($m.Sum / 1MB, 2))"
    Write-Host "Srednie zuzycie RAM(MB): $([math]::Round($m.Average / 1MB, 2))"
    Write-Host ""
}

foreach ($w in 'powershell', 'msedge', 'svchost', 'brak_procesu') {
    Write-Host "==================== $w ====================" -ForegroundColor Cyan
    Find-ProcessByName -pat $w
}
