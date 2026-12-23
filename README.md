# Borai 2.14.0

Launcher i menu modów Minecraft Java Edition dla Linux x86_64.

## Uruchomienie

Wymagania: Bash, Python 3.11+, Quickshell z Qt Quick Controls i SVG, Java 21 (Minecraft 1.21.11) lub Java 25 (26.1.2 i 26.2).

```bash
./launch
```

Jeśli czcionka Material Symbols nie została jeszcze odtworzona z archiwum, skrypt zrobi to automatycznie (wymaga `unzip` i `sha256sum`).

## Struktura projektu

| Katalog | Zawartość |
| --- | --- |
| `launcher/ui/` | Interfejs QML i komponenty Quickshell |
| `launcher/ui/art/` | Grafiki, czcionki i dźwięki |
| `launcher/backend/` | Moduły Python i manifesty JSON |
| `launcher/backend/ingame/dist/` | Gotowe mody JAR dla obsługiwanych wersji |
| `scripts/` | Skrypty pomocnicze |
| `docs/` | Instrukcje i dokumentacja |
| `release-parts/` | Tymczasowe części oryginalnej dystrybucji ZIP |

## Wydania

[GitHub Releases](https://github.com/VibeCodingExpertOfDecade/borai/releases)

Pełna instrukcja, wymagania i informacje o prywatności: [docs/START.txt](docs/START.txt).

Czcionki Poppins i Material Symbols mają osobne licencje w `launcher/ui/art/fonts/`.
