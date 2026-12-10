import argparse
import csv
import time
from datetime import datetime
from pathlib import Path

import psutil

BASE_DIR = Path(__file__).resolve().parent
RAPORT = BASE_DIR / "raport_hosta.csv"


def pobierz_metryki() -> dict:
    cpu = psutil.cpu_percent(interval=0.5)
    mem = psutil.virtual_memory()
    partycja = Path.cwd().anchor or "/"
    disk = psutil.disk_usage(partycja)
    uptime_sek = time.time() - psutil.boot_time()

    return {
        "timestamp": datetime.now().isoformat(timespec="seconds"),
        "cpu_percent": cpu,
        "ram_used_mb": round(mem.used / (1024 ** 2), 1),
        "ram_available_mb": round(mem.available / (1024 ** 2), 1),
        "ram_percent": mem.percent,
        "disk_used_gb": round(disk.used / (1024 ** 3), 2),
        "disk_free_gb": round(disk.free / (1024 ** 3), 2),
        "disk_percent": disk.percent,
        "uptime_hours": round(uptime_sek / 3600, 2),
    }


def sprawdz_progi(pomiar: dict, args: argparse.Namespace) -> list[str]:
    przekroczenia = []
    if pomiar["cpu_percent"] > args.cpu_warn:
        przekroczenia.append(f"CPU {pomiar['cpu_percent']}% > {args.cpu_warn}%")
    if pomiar["ram_percent"] > args.ram_warn:
        przekroczenia.append(f"RAM {pomiar['ram_percent']}% > {args.ram_warn}%")
    if pomiar["disk_percent"] > args.disk_warn:
        przekroczenia.append(f"Dysk {pomiar['disk_percent']}% > {args.disk_warn}%")
    return przekroczenia


def zapisz_csv(pomiar: dict, sciezka: Path) -> None:
    nowy_plik = not sciezka.exists() or sciezka.stat().st_size == 0
    with open(sciezka, "a", newline="", encoding="utf-8") as plik:
        writer = csv.DictWriter(plik, fieldnames=list(pomiar.keys()))
        if nowy_plik:
            writer.writeheader()
        writer.writerow(pomiar)


def main() -> None:
    parser = argparse.ArgumentParser(description="Monitor zasobów hosta")
    parser.add_argument("--cpu-warn", type=float, default=85.0, help="próg CPU w %%")
    parser.add_argument("--ram-warn", type=float, default=80.0, help="próg RAM w %%")
    parser.add_argument("--disk-warn", type=float, default=90.0, help="próg dysku w %%")
    args = parser.parse_args()

    pomiar = pobierz_metryki()
    przekroczenia = sprawdz_progi(pomiar, args)
    pomiar["status"] = "WARNING" if przekroczenia else "OK"
    pomiar["przekroczenia"] = "; ".join(przekroczenia)

    print(f"Czas pomiaru: {pomiar['timestamp']}")
    print(f"CPU: {pomiar['cpu_percent']}%")
    print(f"RAM: zajęte {pomiar['ram_used_mb']} MB, dostępne {pomiar['ram_available_mb']} MB "
          f"({pomiar['ram_percent']}%)")
    print(f"Dysk: zajęte {pomiar['disk_used_gb']} GB, wolne {pomiar['disk_free_gb']} GB "
          f"({pomiar['disk_percent']}%)")
    print(f"Uptime: {pomiar['uptime_hours']} h")
    print(f"Status: {pomiar['status']}")
    for opis in przekroczenia:
        print(f"  Przekroczony próg: {opis}")

    zapisz_csv(pomiar, RAPORT)
    print(f"zapisano {RAPORT.name}")


if __name__ == "__main__":
    main()
