param(
    [Parameter(Mandatory = $true)]
    [string]$Zrodlo,

    [Parameter(Mandatory = $true)]
    [string]$Cel
)


if (-not (Test-Path -LiteralPath $Zrodlo -PathType Container)) {
    Write-Host "Katalog nie istnieje"
    exit 1
}

$katTekstowe = Join-Path -Path $Cel -ChildPath 'Tekstowe'
$katLogi     = Join-Path -Path $Cel -ChildPath 'Logi'

New-Item -ItemType Directory -Path $katTekstowe -Force | Out-Null
New-Item -ItemType Directory -Path $katLogi     -Force | Out-Null

$liczbaTxt = Get-ChildItem -LiteralPath $Zrodlo -Filter '*.txt' -File |
    ForEach-Object {
        $celPliku = Join-Path -Path $katTekstowe -ChildPath "kopia-$($_.Name)"
        Copy-Item -LiteralPath $_.FullName -Destination $celPliku
        $_
    } | Measure-Object | Select-Object -ExpandProperty Count

$liczbaLog = Get-ChildItem -LiteralPath $Zrodlo -Filter '*.log' -File |
    ForEach-Object {
        $celPliku = Join-Path -Path $katLogi -ChildPath "kopia-$($_.Name)"
        Copy-Item -LiteralPath $_.FullName -Destination $celPliku
        $_
    } | Measure-Object | Select-Object -ExpandProperty Count

Write-Host "$liczbaTxt"
Write-Host "$liczbaLog"
