# Borai 2.14.0

[![Discord](https://img.shields.io/badge/Discord-Join%20the%20community-5865F2?style=for-the-badge&logo=discord&logoColor=white)](https://discord.gg/crackfee) [![Website](https://img.shields.io/badge/Website-crackfee.xyz-111111?style=for-the-badge&logoColor=white)](https://crackfee.xyz) [![GitHub](https://img.shields.io/badge/GitHub-Borai-181717?style=for-the-badge&logo=github&logoColor=white)](https://github.com/VibeCodingExpertOfDecade/borai)

![Version](https://img.shields.io/badge/Version-2.14.0-24292f?style=flat-square) ![Linux](https://img.shields.io/badge/Linux-x86__64-FCC624?style=flat-square&logo=linux&logoColor=black) ![Python](https://img.shields.io/badge/Python-3.11%2B-3776AB?style=flat-square&logo=python&logoColor=white) ![Qt](https://img.shields.io/badge/Qt-QML-41CD52?style=flat-square&logo=qt&logoColor=white) ![Java](https://img.shields.io/badge/Java-21%20%7C%2025-E76F00?style=flat-square&logo=openjdk&logoColor=white)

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
