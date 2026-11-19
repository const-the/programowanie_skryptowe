#!/bin/bash

PLIK="panTadeusz.txt"

export LC_ALL=C.UTF-8


echo "-----------------------------------------"
echo "lw: $(wc -l < "$PLIK")"
echo "ls:  $(wc -w < "$PLIK")"
echo

echo "-----------------------------------------"
LITWA='\<Litw(a|y|ie|ę|ą|o)\>'
echo "$(grep -oiE "$LITWA" "$PLIK" | wc -l)"
grep -oiE "$LITWA" "$PLIK" | sort | uniq -c | sort -rn
echo


echo "-----------------------------------------"
grep -oE '\<[[:upper:]][[:alpha:]]*\>' "$PLIK" | sort | uniq -c | sort -rn | head -20
echo

echo "-----------------------------------------"
grep -niE '\<ojczy(zn|źn)[[:alpha:]]*' "$PLIK" \
    | sed 's/.*/\U&/'
