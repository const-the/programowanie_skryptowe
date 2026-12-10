import argparse
import csv
import sys
from datetime import datetime
from pathlib import Path

BASE_DIR = Path(__file__).resolve().parent


def zbierz_pliki(katalog: Path, ext: str | None, min_size: int) -> list[dict]:
    pliki = []
    for plik in katalog.rglob("*"):
        if not plik.is_file():
            continue
        if ext and plik.suffix != ext:
            continue
        info = plik.stat()
        if info.st_size < min_size:
            continue
        pliki.append({
            "nazwa": plik.name,
            "rozszerzenie": plik.suffix,
            "rozmiar": info.st_size,
            "data_modyfikacji": datetime.fromtimestamp(info.st_mtime).strftime("%Y-%m-%dT%H:%M:%S"),
        })
    return pliki


def zapisz_csv(pliki: list[dict], sciezka: Path) -> None:
    with open(sciezka, "w", newline="", encoding="utf-8") as plik:
        writer = csv.DictWriter(plik, fieldnames=["nazwa", "rozszerzenie", "rozmiar", "data_modyfikacji"])
        writer.writeheader()
        writer.writerows(pliki)


def main():
    parser = argparse.ArgumentParser(description="Inwentaryzacja plików w katalogu")
    parser.add_argument("--dir", type=Path, default=Path("."), help="dir path")
    parser.add_argument("--ext", default=None, help= "file ext")
    parser.add_argument("--min-size", type=int, default=0, help="min siz")
    parser.add_argument("--out", type=Path, default=BASE_DIR / "raport_plikow.csv", help="o-file path")
    args = parser.parse_args()

    if not args.dir.exists() or not args.dir.is_dir():
        sys.stderr.write(f"to nie katalog")
        sys.exit(1)

    pliki = zbierz_pliki(args.dir, args.ext, args.min_size)
    pliki = sorted(pliki, key=lambda p: p["rozmiar"], reverse=True)
    zapisz_csv(pliki, args.out)

    suma = sum(p["rozmiar"] for p in pliki)
    print(f"# plików: {len(pliki)}")
    print(f"rozmiar: {suma} B ({suma / 1024:.2f} KB)")

    wg_rozszerzenia = {}
    for p in pliki:
        rozszerzenie = p["rozszerzenie"] or "(-)"
        wg_rozszerzenia[rozszerzenie] = wg_rozszerzenia.get(rozszerzenie, 0) + 1
    print("# plików wg ext:")
    for rozszerzenie, liczba in wg_rozszerzenia.items():
        print(f"{rozszerzenie}: {liczba}")

    if pliki:
        najwiekszy = pliki[0]
        print(f"{najwiekszy['nazwa']} ({najwiekszy['rozmiar']} B)")

    print(f"zapisano {args.out}")


if __name__ == "__main__":
    main()
