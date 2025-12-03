#!/bin/bash

LOG_FILE="access.log"

if [ ! -f "$LOG_FILE" ]; then
    echo "Błąd: Nie znaleziono pliku $LOG_FILE. Uruchom najpierw log_generator.sh!"
    exit 1
fi

echo "======================================================="
echo "   CYBER-FORENSIC LOG ANALYZER - RAPORT ZAGROŻEŃ"
echo "======================================================="
printf "%-5s | %-15s | %-20s | %-10s\n" "RANK" "ADRES IP" "RODZAJ ATAKU" "LICZBA"
echo "-------------------------------------------------------"

cat "$LOG_FILE" | \
grep -E "401|404|UNION|SELECT|admin|login|password|\.env|\.sql" | \
sed 's/\"//g; s/\[//g; s/\]//g' | \
awk '{print $1, $6, $7, $9}' | \
sort | \
uniq -c | \
sort -nr | \
head -n 10 | \
awk '
BEGIN { rank=1 }
{
    count = $1;
    ip = $2;
    method = $3;
    path = $4;
    code = $5;
    
    attack_type = "Suspicious Activity";
    if (code == "401") attack_type = "Brute Force";
    else if (code == "404") attack_type = "Resource Scanning";
    else if (path ~ /UNION|SELECT|OR/ || code ~ /UNION|SELECT|OR/) attack_type = "SQL Injection";
    else if (path ~ /admin|login/) attack_type = "Admin Probing";

    color = "\033[0m";
    if (count > 20) color = "\033[1;31m";
    else if (count > 5) color = "\033[1;33m";

    printf "%s%-5d | %-15s | %-20s | %-10d\033[0m\n", color, rank, ip, attack_type, count;
    rank++;
}
'

echo "-------------------------------------------------------"
echo "Analiza zakończona."
