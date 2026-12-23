#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "$(readlink -f -- "$0")")/.."
font="launcher/ui/art/fonts/MaterialSymbolsRounded.ttf"
if [[ -f "$font" ]]; then exit 0; fi
if ! command -v unzip >/dev/null || ! command -v sha256sum >/dev/null; then
    echo "Do odtworzenia czcionki potrzebne są unzip i sha256sum." >&2
    exit 1
fi
tmp="$(mktemp -d)"
trap 'rm -rf -- "$tmp"' EXIT
cat release-parts/Borai-2.14.0-Linux-x86_64.zip.part* > "$tmp/Borai.zip"
echo "19e800872be01ba216c3a227dc8e2539927f134c24a590a47fb73d4a94b1df38  $tmp/Borai.zip" | sha256sum -c -
unzip -p "$tmp/Borai.zip" Borai/art/fonts/MaterialSymbolsRounded.ttf > "$tmp/font.ttf"
echo "7e74e36533ccee12c2b81e75bfcf3ccf123d3bb7e7e46d65d94445f23db0c97c  $tmp/font.ttf" | sha256sum -c -
mv -- "$tmp/font.ttf" "$font"
