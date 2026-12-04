<#
.SYNOPSIS
    Zadanie 4 - skrypt z udokumentowana funkcja Get-SystemHealth zbierajaca
    metryki CPU, RAM, dysku, uslug oraz polityki wykonywania skryptow.
.PARAMETER CsvPath
    Sciezka pliku CSV, do ktorego dopisywany jest pomiar (domyslnie system_health.csv).
.PARAMETER JsonPath
    Sciezka pliku JSON ze stanem biezacym (domyslnie system_health.json).
.PARAMETER DriveLetter
    Litera analizowanego dysku (domyslnie "C").
.EXAMPLE
    .\Zadanie4.ps1
.EXAMPLE
    .\Zadanie4.ps1 -DriveLetter D
#>

[CmdletBinding()]
param(
    [string]$CsvPath     = (Join-Path -Path $PSScriptRoot -ChildPath 'system_health.csv'),
    [string]$JsonPath    = (Join-Path -Path $PSScriptRoot -ChildPath 'system_health.json'),
    [string]$DriveLetter = 'C'
)

function Get-SystemHealth {
    <#
    .SYNOPSIS
        Zbiera aktualne metryki zasobow, uslug i bezpieczenstwa sesji Windows.
    .DESCRIPTION
        Zwraca pojedynczy obiekt [PSCustomObject] z metrykami CPU, RAM (GB),
        dysku (GB), liczba dzialajacych uslug, efektywna polityka wykonywania
        oraz znacznikiem czasu. Gdy polityka to Bypass lub Unrestricted, zglasza
        ostrzezenie o obnizonej ochronie.
    .PARAMETER DriveLetter
        Litera dysku do analizy miejsca (domyslnie "C").
    .EXAMPLE
        Get-SystemHealth
    .EXAMPLE
        Get-SystemHealth -DriveLetter D | Export-Csv health.csv -NoTypeInformation -Encoding UTF8
    #>
    [CmdletBinding()]
    param(
        [string]$DriveLetter = 'C'
    )

    # 1. CPU - LoadPercentage z Win32_Processor, usredniony (wiele gniazd)
    $cpu = Get-CimInstance -ClassName Win32_Processor | Measure-Object -Property LoadPercentage -Average
    $cpuLoad = [math]::Round($cpu.Average, 2)

    # 2. RAM - Win32_OperatingSystem podaje wartosci w KB, dzielimy przez 1MB na GB
    $os = Get-CimInstance -ClassName Win32_OperatingSystem
    $ramTotalGB = [math]::Round($os.TotalVisibleMemorySize / 1MB, 2)
    $ramFreeGB  = [math]::Round($os.FreePhysicalMemory     / 1MB, 2)
    $ramUsedGB  = [math]::Round($ramTotalGB - $ramFreeGB, 2)
    $ramUsedPct = [math]::Round(($ramUsedGB / $ramTotalGB) * 100, 2)

    # 3. Dysk - Get-PSDrive podaje wartosci w bajtach, dzielimy przez 1GB na GB
    $dysk = Get-PSDrive -Name $DriveLetter
    $diskUsedGB  = [math]::Round($dysk.Used / 1GB, 2)
    $diskFreeGB  = [math]::Round($dysk.Free / 1GB, 2)
    $diskTotal   = $dysk.Used + $dysk.Free
    $diskFreePct = if ($diskTotal -gt 0) { [math]::Round(($dysk.Free / $diskTotal) * 100, 2) } else { 0 }

    # 4. Uslugi - liczba uslug w stanie Running
    $running = (Get-Service | Where-Object { $_.Status -eq 'Running' }).Count

    # 5. ExecutionPolicy - efektywna polityka; ostrzezenie przy slabej ochronie
    $policy = Get-ExecutionPolicy
    if ($policy -in 'Bypass', 'Unrestricted') {
        Write-Warning "ExecutionPolicy = $policy - obnizona ochrona przed niepodpisanymi skryptami."
    }

    # 6. Obiekt wynikowy [PSCustomObject] ze znacznikiem czasu
    [PSCustomObject]@{
        Timestamp         = Get-Date -Format 'yyyy-MM-dd HH:mm:ss'
        CPU_Load_Percent  = $cpuLoad
        RAM_Total_GB      = $ramTotalGB
        RAM_Free_GB       = $ramFreeGB
        RAM_Used_GB       = $ramUsedGB
        RAM_Used_Percent  = $ramUsedPct
        Disk              = $DriveLetter
        Disk_Used_GB      = $diskUsedGB
        Disk_Free_GB      = $diskFreeGB
        Disk_Free_Percent = $diskFreePct
        Services_Running  = $running
        ExecutionPolicy   = $policy.ToString()
    }
}

# --- Demonstracja uzycia funkcji ---

# Wyswietlenie metryk w konsoli
Write-Host "=== Get-SystemHealth - metryki biezace ===" -ForegroundColor Cyan
$health = Get-SystemHealth -DriveLetter $DriveLetter
$health | Format-List

# Dopisanie pomiaru w potoku do pliku CSV (Export-Csv -Append)
$health | Export-Csv -Path $CsvPath -Append -NoTypeInformation -Encoding UTF8
Write-Host "Dopisano pomiar do CSV: $CsvPath"

# Zapis aktualnego stanu do pliku JSON (ConvertTo-Json)
$health | ConvertTo-Json | Set-Content -Path $JsonPath -Encoding UTF8
Write-Host "Zapisano stan do JSON:  $JsonPath"
