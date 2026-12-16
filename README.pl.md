# Twist

[English](README.md) · [Українська](README.uk.md) · **Polski**

Aplikacja na pasek menu macOS, która zamienia kapsel **Żabka Triki** (kontroler BLE z czujnikiem ruchu) w pilota do Maca.

![Ustawienia](docs/screenshots/settings.png)
![Dane na żywo](docs/screenshots/live.png)

<sub>Interfejs aplikacji jest obecnie po ukraińsku.</sub>

## Pobieranie

Pobierz **Twist-<wersja>.dmg** z [Releases](https://github.com/wayheming/twist/releases/latest), otwórz i przeciągnij **Twist** do **Applications**.

Aplikacja nie jest notaryzowana przez Apple, więc macOS blokuje pierwsze uruchomienie: otwórz **System Settings → Privacy & Security** i kliknij **Open Anyway** przy Twist.

Wymagania: macOS 15+, **Apple Silicon**, kapsel Żabka Triki.

## Możliwości

- **Obrót lub przechył → głośność i jasność.** Dwa kanały, każdy „zawsze” albo „z przyciskiem”; gdy przycisk jest wciśnięty, kanał „zawsze” stoi.
- **Jasność ekranu pod kursorem:** wbudowany — natywnie, monitory zewnętrzne — przez DDC/CI, bez DDC — programowe przyciemnianie.
- **Głośność i wyciszenie** przez CoreAudio, a gdy dźwięk idzie na monitor HDMI/DisplayPort — przez DDC jego głośników.
- **Wiele przycisków z jednego:** pozycja kapsla (logo w górę/w dół, na boku…) × wzorzec naciśnięcia (klik, podwójny, potrójny, przytrzymanie, długie przytrzymanie) → wyciszenie, mikrofon, play/pause, utwory, komenda shell, otwarcie aplikacji/URL.
- **Okienko** przy każdej akcji, **wykresy na żywo** gyro/accel, bateria, RSSI, zapis strumienia do CSV.
- Płynne sterowanie: filtr 1€ z regulacją wygładzania.

## Uprawnienia

- **Bluetooth** — połączenie z kapslem (pytanie przy pierwszym uruchomieniu).
- **Accessibility** — tylko dla klawiszy multimedialnych (play/pause, utwory).

Naciśnij przycisk na kapslu, żeby go wybudzić — Twist połączy się sam. Żappka powinna być w tym czasie zamknięta: kapsel przyjmuje jedno połączenie.

## Budowanie ze źródeł

Wymagany macOS 15+ i Swift 6 (Xcode lub Command Line Tools). Xcode IDE nie jest potrzebne.

```bash
./scripts/make-dev-cert.sh   # raz: certyfikat „Twist Dev” dla stałego podpisu
./build.sh                   # → build/Twist.app
open build/Twist.app
swift test                   # testy logiki (parser, przycisk, mapery, ustawienia)
./scripts/release.sh         # → build/Twist-<wersja>.dmg
```

Bez certyfikatu `build.sh` podpisuje ad-hoc i macOS pyta o uprawnienia po każdym budowaniu.

Zdjęcie kapsla w oknie to lokalny plik `Resources/triki.png` (nie ma go w repozytorium — to grafika Żabki); bez niego wyświetla się zaślepka.

## Ograniczenia

- Jasność i DDC korzystają z prywatnych API macOS i mogą przestać działać po aktualizacji systemu.
- Monitor z wyłączonym DDC/CI w swoim menu — tylko programowe przyciemnianie (ciemniej, ale nie jaśniej).
- Kapsel przyjmuje jedno połączenie: Żappka i Twist nie działają jednocześnie.

## Podziękowania

Protokół kapsla pochodzi z reverse-engineeringu projektów [TrikiScope](https://github.com/Maku-hub/TrikiScope) i [TrikiEmu](https://github.com/Maku-hub/TrikiEmu).

---

Nieoficjalny projekt, niezwiązany z Żabka Polska. „Żabka” i „Triki” to ich znaki towarowe.
