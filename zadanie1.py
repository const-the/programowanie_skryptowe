import re
from collections import Counter
from pathlib import Path

BASE_DIR = Path(__file__).resolve().parent
PLIK_LOGU = BASE_DIR / "auth_sample.log"

WZORZEC = re.compile(
    r"sshd\[\d+\]: (?P<status>Failed|Accepted) password for (?P<user>\w+) "
    r"from (?P<ip>\d+\.\d+\.\d+\.\d+) port (?P<port>\d+)"
)


def wczytaj_logi(sciezka: Path) -> list[dict]:
    zdarzenia = []
    with open(sciezka, "r", encoding="utf-8") as plik:
        for linia in plik:
            if "sshd[" not in linia:
                continue
            wynik = WZORZEC.search(linia)
            if wynik:
                wpis = wynik.groupdict()
                wpis["port"] = int(wpis["port"])
                zdarzenia.append(wpis)
    return zdarzenia


def klasyfikuj_zdarzenie(wpis: dict) -> str:
    match wpis["status"]:
        case "Failed" if wpis["user"] in ("root", "admin"):
            return "ALERT_UPRZYWILEJOWANY"
        case "Failed":
            return "BLAD_LOGOWANIA"
        case "Accepted":
            return "LOGOWANIE_OK"
        case _:
            return "idk"


def main() -> None:
    logi = wczytaj_logi(PLIK_LOGU)

    for wpis in logi:
        wpis["kategoria"] = klasyfikuj_zdarzenie(wpis)

    kategorie = Counter(wpis["kategoria"] for wpis in logi)
    print("Liczba zdarzeń w kategoriach:")
    for kategoria, liczba in kategorie.items():
        print(f"{kategoria}: {liczba}")

    unikalne_ip = {wpis["ip"] for wpis in logi}
    print(f"\nadresy IP: {unikalne_ip}")

    bledy_per_ip = Counter(wpis["ip"] for wpis in logi if wpis["status"] == "Failed")
    print("\nTop 3 adresów IP:")
    for i, (ip, liczba) in enumerate(bledy_per_ip.most_common(3), start=1):
        print(f"  {i}. {ip} – {liczba}")


if __name__ == "__main__":
    main()
