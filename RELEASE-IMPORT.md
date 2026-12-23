# Borai 2.14.0 import

The original distribution is stored in three parts because the connector limits individual payload size. Restore the exact archive and missing font from the repository root:

```bash
cat release-parts/Borai-2.14.0-Linux-x86_64.zip.part* > Borai-2.14.0-Linux-x86_64.zip
sha256sum Borai-2.14.0-Linux-x86_64.zip
unzip -p Borai-2.14.0-Linux-x86_64.zip Borai/art/fonts/MaterialSymbolsRounded.ttf > art/fonts/MaterialSymbolsRounded.ttf
```

Expected SHA-256: `19e800872be01ba216c3a227dc8e2539927f134c24a590a47fb73d4a94b1df38`.
