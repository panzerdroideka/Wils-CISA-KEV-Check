# Eksempel på kevcheck()-funksjon til ~/.bashrc
# Tilpass REPORT_DIR til samme mappe som OUT i warlord-kev-sync.sh.
kevcheck() {
  local state_dir="${XDG_DATA_HOME:-$HOME/.local/share}/warlord-kev"
  local report_dir="${KEV_REPORT_DIR:-$HOME/GitHub/<bruker>/<logg-repo>/security/kev}"
  local prev_sha="" cur_sha="" report=""

  mkdir -p "$state_dir"
  [[ -f "$state_dir/latest.sha256" ]] && prev_sha="$(cat "$state_dir/latest.sha256")"

  /usr/local/bin/warlord-kev-sync.sh
  cur_sha="$(sha256sum "$state_dir/kev.json" 2>/dev/null | awk '{print $1}')"

  echo "=== KEV-DATA STATUS ==="
  if [[ -n "$cur_sha" && "$cur_sha" == "$prev_sha" ]]; then
    echo "UENDRET: CISA KEV-data har samme SHA-256 som forrige kjøring (${cur_sha:0:12}...)"
  else
    echo "OPPDATERT: Ny SHA-256 (${cur_sha:0:12}...)"
    [[ -n "$cur_sha" ]] && printf '%s\n' "$cur_sha" > "$state_dir/latest.sha256"
  fi

  echo ""
  echo "=== POSTURE ==="
  /usr/local/bin/warlord-posture.sh

  report="$(ls -1t "$report_dir"/KEV-REPORT-*.md 2>/dev/null | head -n 1 || true)"
  if [[ -n "$report" ]]; then
    echo ""
    echo "=== KEV-RAPPORT ==="
    python3 - "$report" <<'PY'
import datetime, re, sys
from pathlib import Path

text = Path(sys.argv[1]).read_text(encoding="utf-8")
tty = sys.stdout.isatty()
today = datetime.date.today()

def color(s, code):
    return f"\033[{code}m{s}\033[0m" if tty else s

for line in text.splitlines():
    if line.lstrip().startswith("- Notes:"):
        m = re.search(r"\(Dato sjekket:\s*(\d{4}-\d{2}-\d{2})\)", line)
        if not m:
            line = color(line + " [MANGLER DATO - SJEKK PÅ NYTT]", "31")
        else:
            d = datetime.date.fromisoformat(m.group(1))
            age = (today - d).days
            tag = f" [verifisert for {age} d siden]"
            line = color(line + tag, "31" if age > 90 else "33")
    print(line)
PY
  fi
}
