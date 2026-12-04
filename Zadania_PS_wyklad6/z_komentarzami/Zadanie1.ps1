<#
.SYNOPSIS
    Zadanie 1 - funkcja Find-ProcessByName wyszukujaca procesy po wzorcu nazwy.
.DESCRIPTION
    Dla kazdego dopasowanego procesu wyswietla Name, Id oraz zuzycie pamieci
    fizycznej (WorkingSet) w MB, a na koncu podsumowanie: liczbe procesow oraz
    laczne i srednie zuzycie RAM.
#>

function Find-ProcessByName {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true, Position = 0)]
        [string]$Pattern
    )

    # Wyszukanie procesow po masce *wzorzec* - blad braku procesu wyciszony
    $procesy = Get-Process -Name "*$Pattern*" -ErrorAction SilentlyContinue

    # Pulapka: brak trafien zwraca $null - sprawdzamy w if (jak przy $Matches)
    if (-not $procesy) {
        Write-Host "Nie znaleziono procesow dla wzorca '*$Pattern*'." -ForegroundColor Yellow
        return
    }

    # Projekcja: Name, Id oraz WorkingSet przeliczony z bajtow na MB
    $procesy |
        Select-Object Name, Id,
            @{ Name = 'RAM_MB'; Expression = { [math]::Round($_.WorkingSet64 / 1MB, 2) } } |
        Sort-Object RAM_MB -Descending |
        Format-Table -AutoSize

    # Agregacja instancji przez Measure-Object (Count, Sum, Average)
    $statystyki = $procesy | Measure-Object -Property WorkingSet64 -Sum -Average

    # Podsumowanie koncowe
    Write-Host "--- Podsumowanie dla wzorca '*$Pattern*' ---"
    Write-Host "Liczba procesow        : $($statystyki.Count)"
    Write-Host "Laczne zuzycie RAM (MB): $([math]::Round($statystyki.Sum / 1MB, 2))"
    Write-Host "Srednie zuzycie RAM(MB): $([math]::Round($statystyki.Average / 1MB, 2))"
    Write-Host ""
}

# Przykladowe wywolania funkcji dla roznych wzorcow (w tym nieistniejacego)
foreach ($wzorzec in 'powershell', 'msedge', 'svchost', 'brak_procesu') {
    Write-Host "==================== $wzorzec ====================" -ForegroundColor Cyan
    Find-ProcessByName -Pattern $wzorzec
}
