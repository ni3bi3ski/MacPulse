# MacPulse — App Store Release

## Stan projektu

- Bundle ID: `pl.macpulse.app`
- Wersja: `1.0` (build `1`)
- Minimalny macOS: `14.0`
- Kategoria: `Utilities`
- App Sandbox: włączony
- CSV export: `com.apple.security.files.user-selected.read-write`
- Privacy Manifest: `MacPulse/Resources/PrivacyInfo.xcprivacy`
- Aplikacja nie zbiera danych i nie śledzi użytkownika.

## App Store Connect — dane do wpisania

**Nazwa:** MacPulse

**Podtytuł:** Monitor systemu w menu bar

**Kategoria:** Narzędzia (Utilities)

**Cena:** bezpłatna lub wybrana w App Store Connect

**Keywords:**
```
monitor systemu,cpu,ram,temperatura,dysk,sieć,bateria,macos,menu bar
```

**Support URL:** https://github.com/ni3bi3ski/MacPulse

**Privacy Policy URL:** opublikuj `AppStore/privacy-policy.md` przez GitHub Pages i wpisz publiczny adres.

**Copyright:** Jarek Żurawski

## Opis (PL)

MacPulse to lekki monitor systemu dla macOS, który pokazuje najważniejsze parametry Maca bezpośrednio w menu barze i na czytelnym dashboardzie.

Śledź użycie CPU, pamięci RAM, GPU, sieci, dysku, baterii oraz temperaturę w czasie rzeczywistym. Dostosuj kafelki, ukryj niepotrzebne sekcje i zmień ich szerokość. Ustaw progi ostrzeżeń, otrzymuj powiadomienia i eksportuj dane do CSV.

Najważniejsze funkcje:
- Podgląd CPU, RAM, GPU, sieci, dysku, baterii i temperatury
- Wykresy historii i szczegółowe statystyki
- Konfigurowalne kafelki: kolejność, widoczność i szerokość
- Powiadomienia po przekroczeniu progów
- Eksport danych do CSV
- Natywny, przejrzysty interfejs dla macOS

## Opis (EN)

MacPulse is a lightweight macOS system monitor that puts the most important Mac metrics in your menu bar and on a clean dashboard.

Track CPU, memory, GPU, network, disk, battery, and temperature in real time. Rearrange, hide, and resize dashboard tiles. Set warning thresholds, receive notifications, and export metrics to CSV.

## Promotional Text

Twój Mac pod kontrolą — CPU, RAM, temperatura i więcej, zawsze pod ręką.

## What's New — 1.0

Pierwsze wydanie MacPulse. Monitorowanie systemu, konfigurowalne kafelki, powiadomienia i eksport CSV.

## App Privacy

- Data Collection: **No**
- Tracking: **No**
- Third-party advertising: **No**
- Analytics: **No**

## Screenshots

Wymagane przez App Store Connect dla macOS. Przygotuj zrzuty przy rozdzielczości co najmniej 1280 × 800:

1. Dashboard z domyślnymi kafelkami.
2. Dashboard z kafelkiem powiększonym do 2 lub 3 kolumn.
3. Ustawienia → Dashboard z listą kafelków.
4. Widok menu bar z metrykami.
5. Powiadomienie o przekroczeniu progu.

## Przed archiwizacją

1. Ustaw `DEVELOPMENT_TEAM` na swój zespół Apple Developer.
2. Sprawdź, czy `Signing & Capabilities` ma automatyczne podpisywanie.
3. Uruchom `Product → Archive`.
4. W Organizerze wybierz `Distribute App → App Store Connect → Upload`.
5. W App Store Connect uzupełnij metadane, zrzuty ekranu i wyślij do review.

## Ważne

Włączenie App Sandbox może ograniczyć odczyt temperatur przez IOHID/SMC. Przed wysłaniem sprawdź na czystym koncie użytkownika, czy termika, procesy i sieć działają. Jeśli nie, trzeba zastąpić niedozwolone źródła API albo ubiegać się o odpowiednie uprawnienie.
