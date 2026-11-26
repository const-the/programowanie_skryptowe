param(
    [Parameter(Mandatory = $true)]
    [string]$Katalog
)

New-Item -ItemType Directory -Path $Katalog -Force | Out-Null

1..5 | ForEach-Object {
    $sciezka = Join-Path -Path $Katalog -ChildPath "plik$_.txt"
    "$_ (Get-Date)" |
        Out-File -FilePath $sciezka -Encoding UTF8
}

$pliki = Get-ChildItem -LiteralPath $Katalog -Filter '*.txt' -File

$csv = Join-Path -Path $Katalog -ChildPath 'zestawienie.csv'
$pliki |
    Sort-Object Name |
    Select-Object `
        @{Name = 'Nazwa';           Expression = { $_.Name }},
        @{Name = 'PelnaSciezka';    Expression = { $_.FullName }},
        @{Name = 'RozmiarKB';       Expression = { [math]::Round($_.Length / 1KB, 2) }},
        @{Name = 'DataUtworzenia';  Expression = { $_.CreationTime }},
        @{Name = 'DataModyfikacji'; Expression = { $_.LastWriteTime }} |
    Export-Csv -Path $csv -NoTypeInformation -Encoding UTF8 -Delimiter ';'

$dataFalszywa = Get-Date -Year 2000 -Month 1 -Day 1 -Hour 12 -Minute 0 -Second 0
$pliki | ForEach-Object {
    $_.CreationTime  = $dataFalszywa
    $_.LastWriteTime = $dataFalszywa
}

$pliki | Select-Object -First 2 | ForEach-Object {
    $_.Attributes = $_.Attributes -bor [System.IO.FileAttributes]::Hidden
}

$raport = Join-Path -Path $Katalog -ChildPath 'raport-ukryte.txt'
Get-ChildItem -LiteralPath $Katalog -File -Force |
    Where-Object { $_.Attributes -band [System.IO.FileAttributes]::Hidden } |
    Select-Object Name, FullName, Attributes |
    Format-Table -AutoSize |
    Out-File -FilePath $raport -Encoding UTF8

Write-Host "$raport"
