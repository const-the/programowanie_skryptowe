<#
.SYNOPSIS
    Zadanie 5 - analiza bledow i ostrzezen w dzienniku Application (bez XML).
.PARAMETER Days
    Liczba dni wstecz do analizy (domyslnie 7).
.PARAMETER CsvPath
    Sciezka wynikowego pliku CSV (domyslnie application_report.csv w katalogu skryptu).
.EXAMPLE
    .\Zadanie5.ps1 -Days 7
#>

[CmdletBinding()]
param(
    [int]$Days = 7,
    [string]$CsvPath = (Join-Path -Path $PSScriptRoot -ChildPath 'application_report.csv')
)

# Slownik czytelnych nazw poziomow (Level 2 = Error, 3 = Warning)
$poziomy = @{ 2 = 'Error'; 3 = 'Warning' }
$poczatek = (Get-Date).AddDays(-$Days)

# Filter Left: serwerowe filtrowanie po LogName/Level/StartTime w -FilterHashtable
$zdarzenia = Get-WinEvent -FilterHashtable @{
    LogName   = 'Application'
    Level     = 2, 3
    StartTime = $poczatek
} -ErrorAction SilentlyContinue

# Obsluga pustego wyniku (Get-WinEvent rzuca NoMatchingEventsFound)
if (-not $zdarzenia) {
    Write-Warning "Brak zdarzen Error/Warning w dzienniku Application z ostatnich $Days dni."
    return
}

# Budowa raportu - RelatedFile wyciagniety operatorem -match i zmienna $Matches
$raport = $zdarzenia | ForEach-Object {

    # Oczyszczenie Message ze znakow nowej linii operatorem -replace
    $message = ($_.Message -replace "`r?`n", ' ').Trim()

    # Pierwsza nazwa pliku .exe/.dll w tresci; brak -> "-"
    $relatedFile = '-'
    if ($message -match '([A-Za-z0-9_.-]+\.(?:exe|dll))') {
        $relatedFile = $Matches[1]
    }

    [PSCustomObject]@{
        TimeCreated  = $_.TimeCreated.ToString('yyyy-MM-dd HH:mm:ss')
        ProviderName = $_.ProviderName
        EventID      = $_.Id
        Level        = $poziomy[[int]$_.Level]
        RelatedFile  = $relatedFile
        Message      = $message
    }
}

# Wyswietlenie raportu w konsoli i zapis do CSV
$raport |
    Select-Object TimeCreated, ProviderName, EventID, Level, RelatedFile |
    Format-Table -AutoSize

$raport | Export-Csv -Path $CsvPath -NoTypeInformation -Encoding UTF8
Write-Host "Zapisano raport CSV: $CsvPath"

# Liczba zdarzen wg dostawcy (ProviderName), posortowana malejaco
Write-Host ""
Write-Host "=== Zdarzenia wg ProviderName ===" -ForegroundColor Cyan
$raport |
    Group-Object ProviderName |
    Sort-Object Count -Descending |
    Select-Object @{ Name = 'ProviderName'; Expression = { $_.Name } },
                  @{ Name = 'Liczba';       Expression = { $_.Count } } |
    Format-Table -AutoSize

# Liczba zdarzen wg poziomu (Level)
Write-Host "=== Zdarzenia wg poziomu (Level) ===" -ForegroundColor Cyan
$raport |
    Group-Object Level |
    Sort-Object Count -Descending |
    Select-Object @{ Name = 'Level';  Expression = { $_.Name } },
                  @{ Name = 'Liczba'; Expression = { $_.Count } } |
    Format-Table -AutoSize
