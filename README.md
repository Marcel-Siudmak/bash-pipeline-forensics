# Walkthrough - Cyber-Forensic Log Analyzer

Udało się stworzyć potężne narzędzie do analizy logów, które wykorzystuje **9-elementowy potok (pipeline)** w Bashu do wykrywania cyberataków.

## Jak to działa?

Skrypt `forensic_analyzer.sh` przetwarza surowe logi serwera w jednym ciągłym strumieniu danych:

```bash
cat "$LOG_FILE" | \                                                 # 1. Strumień wejściowy
grep -E "401|404|UNION|SELECT|admin|login|password|\.env|\.sql" | \ # 2. Filtracja podejrzanych zdarzeń
sed 's/\"//g; s/\[//g; s/\]//g' | \                                 # 3. Czyszczenie składni (usuwanie śmieci)
awk '{print $1, $6, $7, $9}' | \                                    # 4. Ekstrakcja kolumn (IP, Metoda, Ścieżka, Kod)
sort | \                                                            # 5. Sortowanie przed agregacją
uniq -c | \                                                         # 6. Zliczanie unikalnych ataków
sort -nr | \                                                        # 7. Sortowanie malejąco (najwięksi hakerzy na górze)
head -n 10 | \                                                      # 8. Wybór TOP 10
awk '...'                                                           # 9. Formatowanie i kolorowanie raportu
```

## Rezultaty

Narzędzie poprawnie identyfikuje 3 typy wstrzykniętych ataków:
1. **Brute Force** (IP: 66.66.66.66) - duża liczba błędów 401 na endpointach logowania.
2. **SQL Injection** (IP: 13.37.13.37) - próby wstrzyknięcia kodu SQL (UNION SELECT).
3. **Resource Scanning** (IP: 44.44.44.44) - masowe błędy 404 przy szukaniu wrażliwych plików.

### Przykładowy Raport

```text
=======================================================
   CYBER-FORENSIC LOG ANALYZER - RAPORT ZAGROŻEŃ
=======================================================
RANK  | ADRES IP        | RODZAJ ATAKU (HINT)  | LICZBA    
-------------------------------------------------------
1     | 66.66.66.66     | Brute Force          | 50        
2     | 13.37.13.37     | SQL Injection        | 15        
3     | 13.37.13.37     | Admin Probing        | 15        
4     | 44.44.44.44     | Resource Scanning    | 8         
...
```

## Jak uruchomić?

1. Wygeneruj dane:
   ```bash
   ./log_generator.sh
   ```
2. Uruchom analizę:
   ```bash
   ./forensic_analyzer.sh
   ```
