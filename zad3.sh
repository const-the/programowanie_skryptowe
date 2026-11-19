#!/bin/bash

LOG="$1"


echo "-----------------------------------------"
awk 'NF >= 6 {
    host = $4
    sub(/:$/, "", host)
    printf "timestamp: %s %s %s, host: %s, user: %s, adres_ip: %s;\n",
           $1, $2, $3, host, $5, $6
}' "$LOG"
echo


echo "-----------------------------------------"
awk 'NF >= 6 { print $5 }' "$LOG" | sort | uniq -c | sort -rn
