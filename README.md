# Wils-CISA-KEV-Check

Lettvekts sikkerhetsskanning for **WARLORD** (`Ubuntu 26.04.1 LTS resolute`, kjerne `6.18.34-tkg--wils-v2.0`) med både **KEV** (CISA KEV) og **CEV** (lokal sårbarhets- og avklaringsflyt mot Ubuntu Security API).

## Innhold i repoet
- `warlord-kev-sync.sh`: Henter CISA KEV JSON, sjekker pakker og skriver `KEV-REPORT-YYYY-MM-DD.md`.
- `warlord-cve-scan.py`: Live oppslag mot Ubuntu Security API (`resolute`, fail-closed), verifisering av `VENTER_SIKRING`, atomisk lagring av `reviewed-cve.json` og rapportgenerering.
- `warlord-posture.sh`: Samler kjerne, tjenester, `reboot_required`, `ufw` og hvelvstatus.
- `gitsync.sh`: Synkroniserer tilknyttede Git-repoer.
- `examples/`: Eksempellister (bl.a. `cve-liste.example.txt`).

## CEV-bruk (`cvecheck`)
- Standard skann og rapport: `cvecheck`
- Stage tiltak (`VENTER_SIKRING`):
  `python3 /home/wils/GitHub/panzerdroideka/Wils-CISA-KEV-Check/warlord-cve-scan.py --stage <CVE-ID> <type> <mål> [min_ver] [tiltak] [require_reboot]`
- Angre staging (`UAVKLART`):
  `python3 /home/wils/GitHub/panzerdroideka/Wils-CISA-KEV-Check/warlord-cve-scan.py --unstage <CVE-ID> [notat]`

## Stier og lagring
- **Rapporter:** `Warlord-Logs-Public/security/kev/` og `Warlord-Logs-Public/security/cev/`
- **Lokal state og kandidatliste:** `~/.local/share/warlord-cve/reviewed-cve.json` og `~/.local/share/warlord-cve/cve-liste.txt` (holdes utenfor Git)

## Hurtigstart
1. Kopier `warlord-kev-sync.sh` og `warlord-posture.sh` til `/usr/local/bin/` og gjør dem kjørbare (`sudo chmod +x`).
2. Tilpass `KEV_OUT` (eller `OUT`), overvåkede pakker og brukernavn for `linger`.
3. Opprett `$HOME/.local/share/warlord-kev/reviewed.json` med utgangspunkt i `examples/reviewed.example.json`.
4. Legg inn `kevcheck()` fra `examples/bashrc-kevcheck.sh` i `~/.bashrc` og kjør `source ~/.bashrc`.
