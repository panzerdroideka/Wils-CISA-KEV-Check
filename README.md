# Wils-CISA-KEV-Check

Lettvektig Linux-sikkerhetsskanning mot CISA KEV-katalogen med system-posture, lokal avklaringsfil (`reviewed.json`), rene Markdown-rapporter og trygg Git-synkronisering.

## Innhold i repoet
* `warlord-kev-sync.sh` – henter CISA KEV JSON, sjekker pakker og skriver `KEV-REPORT-YYYY-MM-DD.md` (bruker `KEV_OUT` eller `$HOME/kev-reports`).
* `warlord-posture.sh` – skriver ut kompakt telemetri for kjerne, SSH, `linger`, omstartbehov, rotfilsystem, kernel mitigations, lyttende porter og UFW.
* `gitsync.sh` – synkroniserer Git-repositorier (`fetch` → `commit` → `pull --rebase --autostash` → `push` → `Siste commit`).
* `examples/reviewed.example.json` – eksempel på avklarte CVE-er til `$HOME/.local/share/warlord-kev/reviewed.json`.
* `examples/bashrc-kevcheck.sh` – eksempel på `kevcheck()`-funksjon for `~/.bashrc` med SHA-256-sjekk, farget `Notes:` og 90-dagers aldersvarsel.
* `.gitignore` – holder `*.bak.*`, `*.sha256`, `reviewed.json`, `KEV-REPORT-*.md` og `.directory` utenfor.

## Hurtigstart
1. Kopier `warlord-kev-sync.sh` og `warlord-posture.sh` til `/usr/local/bin/` og gjør dem kjørbare (`sudo chmod +x`).
2. Tilpass `KEV_OUT` (eller `OUT`), overvåkede pakker og brukernavn for `linger`.
3. Opprett `$HOME/.local/share/warlord-kev/reviewed.json` med utgangspunkt i `examples/reviewed.example.json`.
4. Legg inn `kevcheck()` fra `examples/bashrc-kevcheck.sh` i `~/.bashrc` og kjør `source ~/.bashrc`.
