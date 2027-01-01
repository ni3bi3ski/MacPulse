# MacPulse dla iPhone'a

Aplikacja towarzysząca, która pokazuje parametry Maca na iPhonie lub iPadzie.

## Jak działa

- Mac ogłasza usługę Bonjour `_macpulse._tcp` w sieci lokalnej.
- iPhone znajduje Maca, wysyła PIN parowania i dostaje aktualne metryki co sekundę.
- Dane nie opuszczają sieci lokalnej. Udostępnianie na Macu jest domyślnie wyłączone.

## Uruchomienie

1. Na Macu uruchom MacPulse, wejdź w Ustawienia → Podgląd na iPhonie i włącz udostępnianie.
2. Otwórz `MacPulse-iOS/MacPulseMobile.xcodeproj` w Xcode.
3. W Signing & Capabilities ustaw swój Team.
4. Uruchom aplikację na iPhonie i zaakceptuj dostęp do sieci lokalnej.
5. Wpisz PIN z ustawień MacPulse na Macu.
