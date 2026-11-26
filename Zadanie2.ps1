param(
    [Parameter(Mandatory = $true)]
    [string]$Zrodlo
)

if (-not (Test-Path -LiteralPath $Zrodlo -PathType Container)) {
    Write-Host "Katalog nie istnieje"
    exit 1
}


$pliki = Get-ChildItem -Path $Zrodlo -Recurse -File |
    Where-Object { $_.Extension -in '.txt', '.log' }

$liczbaTxt = ($pliki | Where-Object Extension -EQ '.txt' | Measure-Object).Count
$liczbaLog = ($pliki | Where-Object Extension -EQ '.log' | Measure-Object).Count
$razem     = $liczbaTxt + $liczbaLog

Write-Host "$liczbaTxt"
Write-Host "$liczbaLog"
Write-Host "$razem"


$katalogWyjsciowy = Get-Location
$csv    = Join-Path -Path $katalogWyjsciowy -ChildPath 'zestawienie.csv'
$raport = Join-Path -Path $katalogWyjsciowy -ChildPath 'raport.log'

$pliki |
    Sort-Object Extension, Name |
    Select-Object `
        @{Name = 'Nazwa';           Expression = { $_.Name }},
        @{Name = 'PelnaSciezka';    Expression = { $_.FullName }},
        @{Name = 'RozmiarKB';       Expression = { [math]::Round($_.Length / 1KB, 2) }},
        @{Name = 'DataUtworzenia';  Expression = { $_.CreationTime }},
        @{Name = 'DataModyfikacji'; Expression = { $_.LastWriteTime }},
        @{Name = 'Atrybuty';        Expression = { $_.Attributes }} |
    Export-Csv -Path $csv -NoTypeInformation -Encoding UTF8 -Delimiter ';'

Write-Host "$csv"

$data = Get-Date -Format 'yyyy-MM-dd HH:mm:ss'
"$data znaleziono txt = $liczbaTxt, log = $liczbaLog ($razem)" |
    Out-File -FilePath $raport -Append -Encoding UTF8
