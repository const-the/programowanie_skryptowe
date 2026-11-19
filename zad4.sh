#!/bin/bash

export LC_ALL=C #psuło sie bez

if [[ $# -ne 2 ]]; then
    echo "zła ilość argumentów" >&2
    exit 1
fi

KATALOG="$1"
RAPORT="$2"

if [[ ! -d "$KATALOG" ]]; then
    echo "'$KATALOG' nie istnieje" >&2
    exit 2
fi

TMP=$(mktemp)
trap 'rm -f "$TMP"' EXIT #żeby kod nie popełniał samobójstwa

zbadane=0
usuniete=0

while IFS= read -r -d '' plik; do
    zbadane=$((zbadane + 1))

    rozmiar_b=$(stat -c %s -- "$plik")
    rozmiar_kb=$(awk -v b="$rozmiar_b" 'BEGIN { printf "%.2f", b / 1024 }')

    tryb=$(stat -c %a -- "$plik")
    if (( 8#$tryb & 8#111 )); then
        mial_x="TAK"
        chmod a-x -- "$plik"
        usuniete=$((usuniete + 1))
    else
        mial_x="NIE"
    fi

    # Nazwa w cudzysłowie tylko wtedy, gdy zawiera przecinek lub cudzysłów
    nazwa="$plik"
    if [[ "$nazwa" == *[,\"]* ]]; then
        nazwa="\"${nazwa//\"/\"\"}\""
    fi

    echo "$nazwa,$rozmiar_kb,$mial_x" >> "$TMP"
done < <(find "$KATALOG" -type f ! -name '*.sh' -print0)

cat "$TMP" > "$RAPORT"

echo "$zbadane"
echo "$usuniete"
