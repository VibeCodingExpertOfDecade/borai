# Oryginalna dystrybucja

W katalogu głównym repozytorium:

```bash
cat release-parts/Borai-2.14.0-Linux-x86_64.zip.part* > Borai-2.14.0-Linux-x86_64.zip
sha256sum Borai-2.14.0-Linux-x86_64.zip
bash scripts/restore-font.sh
```

Oczekiwany SHA-256 ZIP: `19e800872be01ba216c3a227dc8e2539927f134c24a590a47fb73d4a94b1df38`.
