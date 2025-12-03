#!/bin/bash

# benchmark.sh - Porównanie wydajności potoków vs pliki tymczasowe

GENERATOR="./log_generator.sh"
ANALYZER_PIPES="./forensic_analyzer.sh"
ANALYZER_NO_PIPES="./forensic_analyzer_no_pipes.sh"
LOG_FILE="access.log"

# Upewnij się, że skrypty są wykonywalne
chmod +x "$GENERATOR" "$ANALYZER_PIPES" "$ANALYZER_NO_PIPES"

# Funkcja do pomiaru czasu
measure_time() {
    local cmd=$1
    local name=$2
    
    echo "Uruchamianie: $name..."
    # Używamy time z formatem POSIX dla łatwego parsowania
    # %e to czas rzeczywisty (wall clock) w sekundach
    /usr/bin/time -p $cmd > /dev/null 2> time_tmp.txt
    local real_time=$(grep "real" time_tmp.txt | awk '{print $2}')
    echo "Czas wykonania ($name): ${real_time}s"
    rm time_tmp.txt
}

run_benchmark() {
    local lines=$1
    echo "======================================================="
    echo " TEST WYDAJNOŚCIOWY: $lines linii logów"
    echo "======================================================="
    
    # Modyfikacja generatora "w locie" aby zmienić liczbę linii
    # (To trochę hack, ale działa bez psucia oryginalnego pliku na stałe)
    sed -i.bak "s/LINES=[0-9]*/LINES=$lines/" "$GENERATOR"
    
    echo "Generowanie danych..."
    $GENERATOR > /dev/null
    
    # Przywracanie oryginału
    mv "${GENERATOR}.bak" "$GENERATOR"
    
    echo "Rozmiar pliku logów: $(du -h $LOG_FILE | awk '{print $1}')"
    echo "-------------------------------------------------------"
    
    measure_time "$ANALYZER_PIPES" "Z POTOKAMI (Pipes)"
    measure_time "$ANALYZER_NO_PIPES" "BEZ POTOKÓW (No Pipes)"
    echo ""
}

# Test 1: Mały plik (10,000 linii)
run_benchmark 10000

# Test 2: Średni plik (100,000 linii)
run_benchmark 100000

# Test 3: Duży plik (500,000 linii)
# Uwaga: To może chwilę potrwać
run_benchmark 500000
