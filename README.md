# Borai 2.14.0

A Minecraft Java Edition launcher and mod menu for Linux x86_64.

## Getting started

Requirements: Bash, Python 3.11+, Quickshell with Qt Quick Controls and SVG support, and Java 21 (Minecraft 1.21.11) or Java 25 (26.1.2 and 26.2).

```bash
./launch
```

If the Material Symbols font has not yet been restored from the distribution archive, the launcher restores it automatically using `unzip` and `sha256sum`.

## Project structure

| Directory | Contents |
| --- | --- |
| `launcher/ui/` | QML interface and Quickshell components |
| `launcher/ui/art/` | Graphics, fonts and sounds |
| `launcher/backend/` | Python modules and JSON manifests |
| `launcher/backend/ingame/dist/` | Prebuilt JAR mods for supported Minecraft versions |
| `scripts/` | Utility scripts |
| `docs/` | Documentation and setup instructions |
| `release-parts/` | Temporary parts of the original distribution archive (when present) |

## Releases

[GitHub Releases](https://github.com/VibeCodingExpertOfDecade/borai/releases)

See [docs/START.txt](docs/START.txt) for complete setup instructions, requirements and privacy information.

Poppins and Material Symbols are distributed under their respective licenses in `launcher/ui/art/fonts/`.
