#!/bin/bash

# log_generator.sh - Generuje plik access.log z ruchem symulującym ataki
# Autor: Antigravity

LOG_FILE="access.log"
LINES=1000

echo "Generowanie $LINES linii logów do pliku $LOG_FILE..."

# Tablice danych do losowania
IPS=("192.168.1.10" "10.0.0.5" "172.16.0.23" "192.168.1.105" "45.33.22.11" "203.0.113.5" "198.51.100.2" "192.168.0.1" "10.10.10.10")
AGENTS=("Mozilla/5.0" "curl/7.68.0" "Python-urllib/3.8" "Mozilla/4.0 (compatible; MSIE 6.0)" "Googlebot/2.1")
METHODS=("GET" "POST" "PUT" "DELETE")
PATHS=("/index.html" "/about" "/contact" "/products" "/api/v1/users" "/login" "/admin" "/wp-admin" "/config.php")
STATUSES=("200" "200" "200" "200" "200" "301" "404" "403" "500") # Więcej 200 dla realizmu

# Funkcja generująca losową datę (uproszczona - hardcoded aby uniknąć problemów z env)
random_date() {
    echo "10/Oct/2023:13:55:36 +0000"
}

# Czyścimy stary plik
> "$LOG_FILE"

# 1. Generujemy normalny ruch (szum)
for ((i=0; i<LINES; i++)); do
    IP=${IPS[$((RANDOM % ${#IPS[@]}))]}
    METHOD=${METHODS[$((RANDOM % ${#METHODS[@]}))]}
    PATH=${PATHS[$((RANDOM % ${#PATHS[@]}))]}
    STATUS=${STATUSES[$((RANDOM % ${#STATUSES[@]}))]}
    SIZE=$((RANDOM % 5000 + 200))
    AGENT=${AGENTS[$((RANDOM % ${#AGENTS[@]}))]}
    DATE=$(random_date)
    
    echo "$IP - - [$DATE] \"$METHOD $PATH HTTP/1.1\" $STATUS $SIZE \"-\" \"$AGENT\"" >> "$LOG_FILE"
done

# 2. Wstrzykujemy ataki (to co chcemy wykryć)

# Atak 1: Brute Force na /admin z IP 66.66.66.66
ATTACKER_IP="66.66.66.66"
echo "Wstrzykiwanie ataku Brute Force z $ATTACKER_IP..."
for ((i=0; i<50; i++)); do
    DATE=$(random_date)
    echo "$ATTACKER_IP - - [$DATE] \"POST /admin/login HTTP/1.1\" 401 340 \"-\" \"Python-urllib/3.8\"" >> "$LOG_FILE"
done

# Atak 2: SQL Injection z IP 13.37.13.37
HACKER_IP="13.37.13.37"
echo "Wstrzykiwanie ataku SQL Injection z $HACKER_IP..."
PAYLOADS=("/products?id=1' OR '1'='1" "/users?id=1 UNION SELECT user,password FROM users" "/login?user=admin'--")
for payload in "${PAYLOADS[@]}"; do
    for ((j=0; j<15; j++)); do
        DATE=$(random_date)
        echo "$HACKER_IP - - [$DATE] \"GET $payload HTTP/1.1\" 200 1200 \"-\" \"Mozilla/5.0 (Kali Linux)\"" >> "$LOG_FILE"
    done
done

# Atak 3: Skanowanie portów/zasobów (404 flood) z IP 44.44.44.44
SCANNER_IP="44.44.44.44"
echo "Wstrzykiwanie skanowania zasobów z $SCANNER_IP..."
BAD_PATHS=("/phpmyadmin" "/backup.zip" "/.env" "/id_rsa" "/db.sql" "/test" "/old")
for path in "${BAD_PATHS[@]}"; do
    for ((k=0; k<8; k++)); do
        DATE=$(random_date)
        echo "$SCANNER_IP - - [$DATE] \"GET $path HTTP/1.1\" 404 150 \"-\" \"Go-http-client/1.1\"" >> "$LOG_FILE"
    done
done

echo "Gotowe! Plik $LOG_FILE został wygenerowany."
