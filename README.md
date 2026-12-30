# MacPulse

Natywny monitor systemowy dla macOS napisany w SwiftUI i Swift 6. Zbiera dane przez Mach kernel, IOKit, AppleSMC, `ProcessInfo`, `NWPathMonitor` oraz `IOReport`/Metal tam, gdzie publiczne API na to pozwala.

## Wymagania

- macOS 14 Sonoma lub nowszy
- Xcode 16 lub nowszy
- Apple Silicon lub Intel

## Budowanie

1. Otwórz `MacPulse.xcodeproj` w Xcode.
2. Wybierz scheme **MacPulse** i target **My Mac**.
3. Ustaw własny Team w zakładce *Signing & Capabilities* (opcjonalnie; do uruchomienia lokalnego wystarczy signing „Sign to Run Locally”).
4. Naciśnij **⌘R**.

Budowanie z terminala:

```bash
xcodebuild -project MacPulse.xcodeproj -scheme MacPulse -configuration Debug build
```

## Architektura

- `Models/` — niemutowalne, `Sendable` struktury danych (`SystemSnapshot` i metryki).
- `Collectors/` — niezależne kolektory niskopoziomowe. `SystemSampler` jest aktorem i zbiera cały snapshot poza głównym wątkiem.
- `Services/` — `SnapshotStore`, ustawienia, powiadomienia i eksport CSV.
- `Views/` — dashboard, karty, wykresy Swift Charts, pasek menu i ustawienia.

Jeden sampler tworzy `SystemSnapshot`, a widoki wyłącznie renderują dane. Szybkie metryki są odświeżane co 1 s, wolne (temperatury, GPU, dysk, bateria) co 3 s. Interwał można zmienić w Ustawieniach.

## Zbierane metryki

- CPU: łączne i per-core użycie, user/system/idle, taktowanie, rdzenie P/E, load average.
- GPU: użycie, pamięć, model, liczba rdzeni, temperatura.
- RAM: użycie, ciśnienie, swap, wired, compressed, dostępna pamięć.
- Dysk: zajętość, wolne miejsce, odczyt/zapis, IOPS, SMART (jeśli dostępny).
- Sieć: download/upload, pakiety, interfejsy, status `NWPathMonitor`.
- Bateria: poziom, kondycja, cykle, temperatura, napięcie, pobór mocy, czas.
- Termika: temperatury CPU/GPU przez SMC, wentylatory, thermal pressure i throttling.
- System: uptime, wersja macOS, model, load average, liczba procesów.
- Procesy: top 5 po CPU i RAM z PID, nazwą i zużyciem.

## Brak sensorów

Każde pole opcjonalne jest prezentowane jako „Niedostępne”. Aplikacja nie wymaga `sudo`, nie crashuje przy braku SMC, baterii, wentylatorów ani statystyk IOKit. Sandbox jest wyłączony, ponieważ odczyt SMC i statystyk dysku wymaga dostępu do IORegistry; aplikacja nie wykonuje żadnych połączeń sieciowych poza lokalnym `NWPathMonitor`.

## Prywatność

Brak telemetrii, analityki i wysyłania danych. Publiczne IP nie jest pobierane. Eksport CSV odbywa się wyłącznie lokalnie przez `NSSavePanel`.

## Lokalizacja

Interfejs dostępny jest w języku polskim i angielskim. Tłumaczenia znajdują się w `MacPulse/Resources/{en,pl}.lproj/Localizable.strings`. System automatycznie wybiera język na podstawie ustawień macOS.

## Uprawnienia

Aplikacja nie wymaga uprawnień administratora. Przy pierwszym uruchomieniu system może poprosić o zgodę na powiadomienia — jest ona opcjonalna. Odczyt metryk sprzętowych nie wymaga wpisów w `NSPrivacyAccessedAPITypes` ani uprawnień TCC.
