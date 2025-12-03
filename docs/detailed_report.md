# Raport Techniczny: Analiza Forensic Analyzer i Access Log

Ten dokument stanowi szczegółowy opis techniczny działania skryptu `forensic_analyzer.sh` oraz struktury przetwarzanych danych w pliku `access.log`.

## 1. Struktura pliku `access.log`

Plik `access.log` symuluje standardowy format logów serwera WWW (zbliżony do formatu Apache/Nginx "Common Log Format"). Każda linia reprezentuje jedno żądanie HTTP skierowane do serwera.

### Przykładowa linia:
```text
192.168.1.10 - - [10/Oct/2023:13:55:36 +0000] "GET /index.html HTTP/1.1" 200 4520 "-" "Mozilla/5.0"
```

### Rozbicie na pola:
1.  **`192.168.1.10`** - **Adres IP klienta**. To jest nasz główny identyfikator "kto" wykonuje żądanie.
2.  **`-`** - RFC 1413 identity (zazwyczaj puste/nieużywane).
3.  **`-`** - User ID (zazwyczaj puste, chyba że użyto autoryzacji HTTP).
4.  **`[10/Oct/2023:13:55:36 +0000]`** - **Znacznik czasu (Timestamp)**. Data i godzina otrzymania żądania.
5.  **`"GET /index.html HTTP/1.1"`** - **Linia żądania**.
    *   `GET` - Metoda HTTP (co klient chce zrobić: pobrać, wysłać, usunąć).
    *   `/index.html` - Zasób (ścieżka do pliku lub endpointu).
    *   `HTTP/1.1` - Wersja protokołu.
6.  **`200`** - **Kod statusu HTTP**. Mówi o rezultacie:
    *   `2xx` (np. 200) - Sukces.
    *   `3xx` (np. 301) - Przekierowanie.
    *   `4xx` (np. 404, 401) - Błąd klienta (nie znaleziono, brak dostępu).
    *   `5xx` (np. 500) - Błąd serwera.
7.  **`4520`** - Rozmiar odpowiedzi w bajtach.
8.  **`"-"`** - Referer (skąd przyszedł użytkownik).
9.  **`"Mozilla/5.0"`** - User-Agent (przeglądarka/klient).

---

## 2. Zasada działania `forensic_analyzer.sh`

Skrypt opiera się na koncepcji **przetwarzania potokowego (pipelining)**. W systemach Unix/Linux, potok (`|`) pozwala przekazać wyjście (stdout) jednego polecenia bezpośrednio na wejście (stdin) kolejnego. Dzięki temu możemy budować skomplikowane "fabryki" przetwarzania danych z prostych klocków.

### Analiza Krok po Kroku

Oto co dzieje się z danymi w naszym 9-elementowym potoku:

#### Krok 1: `cat "$LOG_FILE"`
*   **Co robi:** Odczytuje zawartość pliku i wysyła ją na standardowe wyjście.
*   **Efekt:** Strumień wszystkich linii logów wpada do rury.

#### Krok 2: `grep -E "401|404|UNION|SELECT|admin|login|password|\.env|\.sql"`
*   **Co robi:** Działa jak sito. Przepuszcza dalej TYLKO te linie, które pasują do wzorca (wyrażenia regularnego).
*   **Cel:** Odrzucamy normalny ruch (np. wejścia na stronę główną z kodem 200), a zostawiamy tylko to, co wygląda podejrzanie: błędy logowania (401), szukanie nieistniejących plików (404) lub próby ataku SQL (UNION, SELECT).

#### Krok 3: `sed 's/\"//g; s/\[//g; s/\]//g'`
*   **Co robi:** Edytor strumieniowy. Usuwa znaki, które przeszkadzają w łatwym podziale na kolumny: cudzysłowy (`"`) oraz nawiasy kwadratowe (`[` `]`).
*   **Dlaczego:** Dzięki temu data `[10/Oct/...]` staje się `10/Oct/...`, a żądanie `"GET /..."` staje się `GET /...`. To upraszcza liczenie kolumn w następnym kroku.

#### Krok 4: `awk '{print $1, $6, $7, $9}'`
*   **Co robi:** Wyciąga konkretne kolumny z każdej linii.
    *   `$1` -> Adres IP (np. `192.168.1.10`)
    *   `$6` -> Metoda (np. `GET`) - *uwaga: po usunięciu cudzysłowów i nawiasów numeracja się zmienia!*
    *   `$7` -> Ścieżka (np. `/admin`)
    *   `$9` -> Kod statusu (np. `401`)
*   **Efekt:** Zredukowaliśmy gigantyczne linie logów do zwięzłych informacji potrzebnych śledczemu.

#### Krok 5: `sort`
*   **Co robi:** Sortuje linie alfabetycznie.
*   **Dlaczego:** To jest wymagane przez następne polecenie `uniq`. `uniq` widzi duplikaty tylko jeśli są obok siebie.

#### Krok 6: `uniq -c`
*   **Co robi:** Kompresuje powtarzające się linie do jednej i dodaje na początku liczbę wystąpień.
*   **Przykład:**
    Zamiast 50 linii: `66.66.66.66 POST /admin 401`
    Dostajemy jedną: `50 66.66.66.66 POST /admin 401`

#### Krok 7: `sort -nr`
*   **Co robi:** Sortuje ponownie, ale tym razem numerycznie (`-n`) i odwraca kolejność (`-r` - reverse).
*   **Cel:** Chcemy widzieć najczęstsze ataki na samej górze listy.

#### Krok 8: `head -n 10`
*   **Co robi:** Ucina strumień po 10 liniach.
*   **Cel:** Interesuje nas tylko "Top 10" zagrożeń.

#### Krok 9: `awk '...'` (Formatowanie końcowe)
*   **Co robi:** To jest "mózg" prezentacji. Ten skrypt AWK:
    1.  Czyta policzone dane.
    2.  Analizuje kod błędu i ścieżkę, aby nadać ludzką nazwę atakowi (np. "Brute Force" jeśli widzi kod 401).
    3.  Dodaje kolory ANSI (czerwony dla >20 ataków).
    4.  Wypisuje ładną tabelkę używając `printf`.

## Podsumowanie

Skrypt `forensic_analyzer.sh` to przykład jak z prostych narzędzi systemowych (`grep`, `sed`, `awk`) zbudować zaawansowany system detekcji anomalii, który przetwarza tysiące linii tekstu w ułamku sekundy, nie wymagając przy tym ciężkich baz danych czy skomplikowanego oprogramowania.
