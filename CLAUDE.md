# CLAUDE.md – gra 2048 na iPhone'a

Rozmawiaj z użytkownikiem (Bartosz) **po polsku**. Kod, nazwy w kodzie i **komentarze w kodzie są po angielsku** (komunikaty commitów mogą być po polsku).

**Języki aplikacji: angielski i polski**, wybierane automatycznie według języka systemu (String Catalog `Localizable.xcstrings`, język bazowy `en`, tłumaczenie `pl`). Każdy tekst widoczny w aplikacji musi mieć obie wersje.

## Cel

Minimalistyczna gra na iPhone'a i iPada na zasadach klasycznej gry **2048**: pastelowe kolory, proste, lekkie czcionki, nic zbędnego na ekranie. U góry dwie wartości: **aktualny wynik** i **rekord na tym urządzeniu**. Bez reklam, bez kont, bez zbierania danych, całkowicie offline. Aplikacja ma trafić do App Store.

## Projekt (stan wyjściowy)

- Xcode 27, SwiftUI, nowy format projektu `2048.xcodeproj/project.xcproj` (JSON-owy, z folderami synchronizowanymi – nowe pliki w folderze `2048/` dołączają się same).
- Katalog repozytorium: `~/Documents/xcode Projects/2048/2048` (Git już zainicjowany, jeden „Initial Commit”).
- Target i schemat: `2048`. Nazwa modułu Swift nie może zaczynać się od cyfry – nie zmieniaj tego ręcznie, Xcode sam nada poprawną nazwę modułu.

### Ustawienia do poprawienia na starcie (w `project.xcproj`)

- `PRODUCT_BUNDLE_IDENTIFIER`: `com.bartoszholecko.gra2048` (zamiast `devplaceholder…`); widget (jeśli powstanie): `com.bartoszholecko.gra2048.widget`.
- `IPHONEOS_DEPLOYMENT_TARGET`: `26.0`.
- iPhone i iPad: `SUPPORTED_PLATFORMS = "iphoneos iphonesimulator"`, `TARGETED_DEVICE_FAMILY = "1,2"`, `SDKROOT = "iphoneos"`.
- iPhone tylko pion (`INFOPLIST_KEY_UISupportedInterfaceOrientations_iPhone = "UIInterfaceOrientationPortrait"`), iPad wszystkie cztery orientacje. Na iPadzie (`horizontalSizeClass == .regular`) większe teksty i plansza; w poziomie układ obok siebie.
- `INFOPLIST_KEY_CFBundleDisplayName`: `2048 Ranked` (nazwa pod ikoną, patrz sekcja *Nazwa*).
- `INFOPLIST_KEY_ITSAppUsesNonExemptEncryption = NO`, `INFOPLIST_KEY_LSApplicationCategoryType = "public.app-category.puzzle-games"`.
- `MARKETING_VERSION = 1.0`, `CURRENT_PROJECT_VERSION = 1`.
- Podpisywanie automatyczne, Team użytkownika (płatne konto Apple Developer) – Team ustawia użytkownik w Xcode, nie zmieniaj `DEVELOPMENT_TEAM`, jeśli już jest ustawiony.

## Zasady gry (dokładnie jak w oryginale)

- Plansza 4×4. Start: dwa losowe kafelki.
- Po każdym ruchu, który cokolwiek zmienił, pojawia się jeden nowy kafelek na losowym pustym polu: **2 z prawdopodobieństwem 90%, 4 – 10%**. Ruch, który niczego nie zmienia, nie dodaje kafelka.
- Ruch (przesunięcie palcem w górę/dół/lewo/prawo) przesuwa wszystkie kafelki maksymalnie w danym kierunku.
- Dwa sąsiednie kafelki o tej samej wartości łączą się w jeden o podwójnej wartości. **Każdy kafelek łączy się najwyżej raz na ruch** (np. `2 2 2 2` w lewo → `4 4 _ _`, a `2 2 4 _` w lewo → `4 4 _ _`, nie `8`). Łączenie zaczyna się od strony, w którą przesuwamy (`2 2 2 _` w lewo → `4 2 _ _`).
- Wynik rośnie o wartość każdego nowo powstałego kafelka.
- Osiągnięcie **2048** = wygrana: komunikat z wyborem „Graj dalej” / „Nowa gra”. Gra dalej działa bez limitu.
- Koniec gry: brak pustych pól i brak możliwych połączeń.
- **Rekord** (najlepszy wynik) zapisywany lokalnie na urządzeniu i aktualizowany na bieżąco.
- Stan rozgrywki zapisuje się automatycznie (Codable) – po zamknięciu i ponownym otwarciu aplikacji gra trwa dalej.
- Przycisk „Nowa gra” (z potwierdzeniem, jeśli trwa gra z wynikiem > 0).
- **Bez cofania ruchu** (decyzja użytkownika).

## Architektura

- Logika gry w czystym Swifcie, **oddzielona od UI**: `GameModel` / `Board` (struktury, bez SwiftUI), funkcja ruchu zwracająca nową planszę, zdobyte punkty i informację, czy coś się zmieniło. Losowość wstrzykiwana (generator), żeby testy były deterministyczne.
- Każdy kafelek ma stabilny identyfikator (`id`), żeby animacje przesuwania i łączenia działały płynnie.
- `@Observable` view model łączący logikę z widokiem; zapis stanu i rekordu w `UserDefaults` (rekord) i pliku/`UserDefaults` (stan gry).
- **Testy jednostkowe** (Swift Testing) dla zasad ruchu i łączenia – co najmniej przypadki z sekcji *Zasady gry*, wygrana, koniec gry, brak nowego kafelka po pustym ruchu.

## Wygląd

- Minimalizm: dużo przestrzeni, zaokrąglone kafelki, delikatne cienie albo bez cieni, brak zbędnych ozdobników.
- Czcionki: systemowe, zaokrąglone i lekkie (`.system(design: .rounded)`, wagi light/regular/semibold), liczby z `monospacedDigit()`.
- U góry: dwie małe karty „WYNIK” i „REKORD” (etykieta drobnymi wersalikami, wartość większa), obok/pod nimi przycisk „Nowa gra” i ikona ustawień.
- **Styl e-ink:** tło przypominające papier z delikatną fakturą (subtelne ziarno, nie nachalne), stonowane, matowe kolory jak na kolorowym czytniku e-ink.
- **Kolory kafelków** rosną intensywnością z wartością: 2 i 4 – delikatne zielenie, potem pastelowy żółty, ochra, brzoskwinia, a wyższe wartości coraz bardziej „agresywne” – czerwień, karmin, śliwka, fiolet (2048), głęboki indygo-fiolet (4096), a **8192 i wyżej – czarny kafelek** (w trybie ciemnym prawie czarny z delikatną jaśniejszą obwódką, żeby odcinał się od tła). Czytelny kontrast liczby z tłem. Puste pola – subtelnie odcięte od tła planszy.
- **Tryb jasny i ciemny (standard użytkownika):**
  - osobna, gustowna, pastelowa paleta dla obu trybów (`Theme` z wariantami `dark:`),
  - mały przycisk z ikoną zębatki w prawym górnym rogu otwiera mały, półprzezroczysty pop-up (`.popover` + `.presentationCompactAdaptation(.popover)` + `.presentationBackground(.ultraThinMaterial)`) z wyborem **Automatyczny / Jasny / Ciemny**, domyślnie **Automatyczny**, wybór zapamiętany na stałe,
  - tryb stosowany przez `window.overrideUserInterfaceStyle` (niezawodny powrót do trybu automatycznego),
  - jeśli powstanie widget – ustawienie trybu i rekord współdzielone przez **App Group** `group.com.bartoszholecko.gra2048`, a widget respektuje tryb wybrany w aplikacji.
- Animacje: płynne przesunięcie kafelków, delikatne „pulsnięcie” przy łączeniu, pojawianie się nowego kafelka (skala od 0). Krótkie (ok. 0,1–0,15 s), żeby gra była responsywna.
- Haptyka: lekka przy ruchu, wyraźniejsza przy łączeniu dużych kafelków; mocna przy wygranej/końcu gry.
- **iPhone Duo (składany):** na szerokim ekranie (szerokość > 1,2 × wysokość) układ obok siebie – tytuł, wynik i przycisk na lewej połowie, plansza na prawej, żeby nie leżała na zgięciu. Na zewnętrznym ekranie zwykły układ pionowy. Sprawdzaj w symulatorze `iPhone Duo` w stanach zamkniętym, półotwartym i otwartym.
- Dostępność: Dynamic Type dla tekstów poza kafelkami, etykiety VoiceOver (np. „Wynik 1234”), wystarczający kontrast w obu trybach.

## Światowy ranking (Game Center)

- Ranking prowadzi Game Center (bez własnego serwera). Tablica w App Store Connect: ID `com.bartoszholecko.gra2048.best`, wyższy wynik lepszy, zakres 0–4 000 000. Nie zmieniaj tego ID.
- Uprawnienie `com.apple.developer.game-center` w `2048.entitlements`.
- Kafelki: Wynik / Mój rekord (stuknięcie → publikacja z potwierdzeniem) / Rekord świata (stuknięcie → ranking: top 10, kreska, miejsce gracza). Nazwa gracza to pseudonim Game Center (bez wpisywania, więc bez moderacji treści).
- Po grze z nowym rekordem karta „Nowy rekord!” proponuje publikację; nigdy nie przerywamy gry w trakcie.

## App Store

- Opisy (EN domyślny, PL) w `marketing/metadata.md`; zrzuty w `marketing/appstore/<język>/{iphone,ipad,iphone-duo}/` (surowe w `marketing/raw/`). Zrzuty robione flagami DEBUG: `-demoPlay`, `-demoHigh`, `-demoRanking`, `-demoRankingSheet`, `-demoPublish`, `-demoSettings`, `-appearanceMode light|dark`.
- Pop-up ustawień ma szersze marginesy (16 pt) i maks. szerokość 300 pt – na małych iPhone'ach teksty nie mogą dochodzić do brzegów.

## Pliki publikacyjne (przed wysyłką do App Store)

- `docs/` z polityką prywatności (`privacy.html`) i stroną wsparcia (`support.html`) – PL + EN, publikowane przez GitHub Pages (repozytorium publiczne, Pages z gałęzi `main`, folder `/docs`). Adres: `https://highhopesgamer.github.io/2048/` (repozytorium `HighHopesGamer/2048`; przy innej nazwie zmień `AppLinks.website` i linki w `docs/` oraz README).
- Link „Polityka prywatności” w aplikacji (np. w pop-upie ustawień).
- README po polsku: opis gry, zasady, wymagania, struktura projektu.

## Nazwa – uwaga na App Store

**Ustalona nazwa w App Store: „2048 Ranked”** (od wersji z rankingiem; wcześniej „2048 Paper”, wersja 1.0 z tą nazwą nie została opublikowana). Pod ikoną i w tytule aplikacji: `2048 Ranked`, na samej ikonie tylko „2048”, podtytuł z informacją o braku reklam: EN „No ads. Calm number puzzle”, PL „Bez reklam. Spokojna zagadka”. Nazwa „2048 (No Ads)” była już zajęta w App Store. Rekord w App Store Connect: Apple ID 6843111267.

App Store ma bardzo dużo klonów 2048, a Apple odrzuca kopie bez wyróżnika (wytyczna 4.3 „Spam”). Nazwa w App Store nie może brzmieć po prostu „2048”. Zaproponuj użytkownikowi kilka krótkich, minimalistycznych nazw z wyróżnikiem; wyróżnikami aplikacji są: minimalistyczny pastelowy wygląd, tryb ciemny z wyborem, brak reklam, działanie offline, zapis gry.

## Jak pracować

- Pracuj etapami i po każdym działającym etapie rób **commit** (krótki, opisowy komunikat). Push na GitHub (konto `HighHopesGamer`) po utworzeniu repozytorium przez użytkownika lub przez `gh`, jeśli jest zalogowany.
- Po zmianach buduj: `xcodebuild -project 2048.xcodeproj -scheme 2048 -destination 'platform=iOS Simulator,name=iPhone 18 Pro Max' build` (i `test` dla testów).
- Sprawdzaj wygląd sam: uruchom w symulatorze (`xcrun simctl boot`, `install`, `launch`), rób zrzuty `xcrun simctl io booted screenshot` i oglądaj je – sprawdź oba tryby (`xcrun simctl ui booted appearance dark|light`).
- Nie zmieniaj ustawień podpisywania ani Teamu bez pytania.
- Przy wątpliwościach co do wyglądu lub funkcji – zapytaj użytkownika, zamiast zgadywać.

## Etapy

1. Ustawienia projektu (sekcja wyżej) + logika gry + testy jednostkowe.
2. Ekran gry: plansza, gesty, wynik i rekord, nowa gra, zapis stanu.
3. Animacje i haptyka.
4. Tryb jasny/ciemny z pop-upem ustawień.
5. Ikona aplikacji: papierowa kartka z fakturą włókien i napisem „2048” drukowanym fioletowym atramentem (wariant `paper` w `tools/IconGenerator.swift`); 1024×1024, bez przezroczystości, wersje jasna/ciemna/tinted.
6. (Opcjonalnie) widget z rekordem / ostatnim wynikiem.
7. Strony `docs/`, link do polityki prywatności, README, wersja 1.0 – gotowe do archiwizacji.
