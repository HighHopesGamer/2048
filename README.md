# 2048 Ranked

Minimalistyczna gra 2048 na iPhone'a, wzorowana na papierze i kolorowych czytnikach e-ink: stonowane pastelowe kolory, lekkie zaokrąglone czcionki i nic zbędnego na ekranie. Światowy ranking w Game Center od Apple. Bez reklam, bez własnych kont i serwerów, bez zbierania danych; gra działa offline.

Strona, wsparcie i polityka prywatności: <https://highhopesgamer.github.io/2048/>

## Zasady gry

- Plansza 4×4; na start dwa losowe kafelki.
- Przesunięcie palcem w górę, w dół, w lewo lub w prawo przesuwa wszystkie kafelki maksymalnie w tym kierunku.
- Dwa sąsiednie kafelki o tej samej wartości łączą się w jeden o podwójnej wartości. Każdy kafelek łączy się najwyżej raz na ruch, a łączenie zaczyna się od strony, w którą przesuwamy (`2 2 2 2` w lewo → `4 4 _ _`, `2 2 2 _` w lewo → `4 2 _ _`).
- Wynik rośnie o wartość każdego nowo powstałego kafelka.
- Po każdym ruchu, który coś zmienił, pojawia się nowy kafelek: 2 (90%) albo 4 (10%).
- Kafelek 2048 to wygrana – potem można grać dalej bez limitu.
- Gra kończy się, gdy nie ma pustych pól ani możliwych połączeń.
- Bez cofania ruchu.

## Funkcje

- Trzy kafelki: wynik, mój rekord i rekord świata; automatyczny zapis rozgrywki.
- Światowy ranking (Game Center): pierwsza dziesiątka, kreska i miejsce gracza. Stuknięcie „Mój rekord” albo nowy rekord na koniec gry proponuje publikację wyniku (po potwierdzeniu, pod pseudonimem Game Center).
- Paleta e-ink: od zieleni (2, 4) przez żółć, ochrę i brzoskwinię po czerwień, śliwkę, fiolet (2048), indygo (4096) i czarny kafelek od 8192.
- Tryb Automatyczny / Jasny / Ciemny wybierany w pop-upie pod zębatką.
- Płynne animacje przesuwania i łączenia, haptyka; respektuje „Ogranicz ruch”.
- Język angielski i polski według ustawień systemu.
- iPhone Duo: na szerokim ekranie wynik po lewej, plansza po prawej (poza zgięciem).
- VoiceOver (wynik, rekord, ruchy jako akcje) i Dynamic Type.

## Wymagania

- iPhone lub iPad z iOS/iPadOS 26.0 lub nowszym (iPhone w pionie, iPad w każdej orientacji).
- Do budowania: Xcode 27.

## Budowanie i testy

```bash
xcodebuild -project 2048.xcodeproj -scheme 2048 -destination 'platform=iOS Simulator,name=iPhone 18 Pro Max' build
xcodebuild -project 2048.xcodeproj -scheme 2048 -destination 'platform=iOS Simulator,name=iPhone 18 Pro Max' test
```

W konfiguracji Debug można uruchomić gotowe plansze demonstracyjne argumentami `-demoBoard`, `-demoPlay`, `-demoHigh`, `-demoWin` lub `-demoOver`; `-demoRanking` wypełnia ranking przykładowymi graczami, a `-demoRankingSheet` od razu go otwiera.

## Struktura projektu

```
2048/
  MyApp.swift                 punkt wejścia, stosowanie trybu jasny/ciemny
  Game/                       logika gry w czystym Swifcie (bez SwiftUI)
    Board.swift               plansza, kafelki ze stabilnym id, ruch i łączenie
    GameModel.swift           wynik, wygrana, koniec gry, generator losowy z ziarnem
    GameStore.swift           zapis gry i rekordu w UserDefaults
    GameViewModel.swift       @Observable model widoku łączący logikę z UI
    GameViewModel+Launch.swift  plansze demonstracyjne (tylko Debug)
  UI/                         widoki SwiftUI
    GameView.swift            ekran gry, gesty, układ pionowy i szeroki (Duo)
    BoardView.swift           plansza, kafelki, animacje
    Theme.swift               paleta kolorów dla trybu jasnego i ciemnego
    PaperBackground.swift     tło z fakturą papieru
    SettingsButton.swift      pop-up ustawień (wygląd, polityka prywatności)
    AppearanceMode.swift      tryb Automatyczny / Jasny / Ciemny
    AppLinks.swift            adresy stron internetowych aplikacji
    Haptics.swift             haptyka
  Assets.xcassets             ikona „papierowa” (jasna, ciemna, tinted)
  Localizable.xcstrings       tłumaczenia EN/PL
2048Tests/                    testy jednostkowe (Swift Testing)
docs/                         strona, wsparcie i polityka prywatności (GitHub Pages)
tools/IconGenerator.swift     generator ikony: swift tools/IconGenerator.swift <katalog> [paper|tile|board|ink]
```

## Pochodzenie i podziękowania

Zasady gry pochodzą z [2048](https://github.com/gabrielecirulli/2048) autorstwa Gabriele Cirulliego (2014, kod na licencji MIT), która z kolei była inspirowana grami *1024* (Veewo Studio) i *Threes!* (Sirvo). Ta aplikacja jest niezależną implementacją napisaną od zera w Swifcie – nie zawiera kodu ani grafik oryginału i nie jest powiązana z jego autorami. Dziękujemy za świetną łamigłówkę!

## Prywatność

Aplikacja nie zbiera żadnych danych. Rekord, bieżąca gra i ustawienie wyglądu są przechowywane wyłącznie na urządzeniu. Szczegóły: [polityka prywatności](https://highhopesgamer.github.io/2048/privacy.html).
