#!/bin/bash

# forensic_analyzer_no_pipes.sh - Wersja bez potoków (dla porównania wydajności)

LOG_FILE="access.log"

if [ ! -f "$LOG_FILE" ]; then
    echo "Błąd: Nie znaleziono pliku $LOG_FILE."
    exit 1
fi

# Tworzenie plików tymczasowych
TMP_DIR=$(mktemp -d)
T1="$TMP_DIR/step1.txt"
T2="$TMP_DIR/step2.txt"
T3="$TMP_DIR/step3.txt"
T4="$TMP_DIR/step4.txt"
T5="$TMP_DIR/step5.txt"
T6="$TMP_DIR/step6.txt"
T7="$TMP_DIR/step7.txt"

# Krok 1: grep
grep -E "401|404|UNION|SELECT|admin|login|password|\.env|\.sql" "$LOG_FILE" > "$T1"

# Krok 2: sed
sed 's/\"//g; s/\[//g; s/\]//g' "$T1" > "$T2"

# Krok 3: awk (ekstrakcja)
awk '{print $1, $6, $7, $9}' "$T2" > "$T3"

# Krok 4: sort
sort "$T3" > "$T4"

# Krok 5: uniq -c
uniq -c "$T4" > "$T5"

# Krok 6: sort -nr
sort -nr "$T5" > "$T6"

# Krok 7: head
head -n 10 "$T6" > "$T7"

# Krok 8: Finalne formatowanie (wyświetlenie na ekran)
echo "======================================================="
echo "   CYBER-FORENSIC LOG ANALYZER (NO PIPES)"
echo "======================================================="
printf "%-5s | %-15s | %-20s | %-10s\n" "RANK" "ADRES IP" "RODZAJ ATAKU" "LICZBA"
echo "-------------------------------------------------------"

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
' "$T7"

echo "-------------------------------------------------------"
echo "Analiza zakończona."

# Sprzątanie
rm -rf "$TMP_DIR"
