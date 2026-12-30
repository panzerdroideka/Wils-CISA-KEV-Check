#!/usr/bin/env bash
set -euo pipefail

URL="https://raw.githubusercontent.com/cisagov/kev-data/develop/known_exploited_vulnerabilities.json"
OUT="${KEV_OUT:-$HOME/kev-reports}"
STATE="$HOME/.local/share/warlord-kev"
REVIEWED="$STATE/reviewed.json"

mkdir -p "$OUT" "$STATE"
TMP="$(mktemp)"
trap 'rm -f "$TMP"' EXIT

curl -fsSL "$URL" -o "$TMP"
sha256sum "$TMP" > "$STATE/latest.sha256"

python3 - "$TMP" "$OUT/KEV-REPORT-$(date +%F).md" "$(uname -r)" "$REVIEWED" <<'PY'
import json, os, subprocess, sys

src, dst, kernel, reviewed_path = sys.argv[1:]

with open(src, encoding="utf-8") as f:
    d = json.load(f)
vulns = d.get("vulnerabilities", [])

reviewed = {}
if os.path.isfile(reviewed_path):
    try:
        with open(reviewed_path, encoding="utf-8") as f:
            reviewed = json.load(f)
    except (OSError, json.JSONDecodeError):
        reviewed = {}

os_name = "Ukjent Linux"
try:
    with open("/etc/os-release", encoding="utf-8") as f:
        for line in f:
            if line.startswith("PRETTY_NAME="):
                os_name = line.split("=", 1)[1].strip().strip('"')
                break
except OSError:
    pass

pkgs = dict(
    line.split("\t", 1)
    for line in subprocess.check_output(
        ["dpkg-query", "-W", "-f=${Package}\t${Version}\n"], text=True
    ).splitlines()
    if "\t" in line
)

def apt_status(pkg: str):
    out = subprocess.check_output(
        ["apt-cache", "policy", pkg], text=True, stderr=subprocess.DEVNULL
    )
    inst = cand = "ukjent"
    for line in out.splitlines():
        s = line.strip()
        if s.startswith("Installed:"):
            inst = s.split(":", 1)[1].strip()
        elif s.startswith("Candidate:"):
            cand = s.split(":", 1)[1].strip()
    return inst, cand, (inst != "ukjent" and inst == cand)

watch = [
    "falkon",
    "kdeconnect",
    "openssh-server",
    "openssl",
    "curl",
    "systemd",
    "mesa-vulkan-drivers",
]

terms = {
    "openssh-server": ("openssh",),
    "mesa-vulkan-drivers": ("mesa",),
}

lines = [
    f"# CISA KEV — {d.get('catalogVersion')}",
    f"- Miljø: `{os_name}`",
    f"- Kjerne: `{kernel}`",
    f"- Totalt i KEV: {len(vulns)}",
    "",
    "## Nøkkelpakker installert (live sjekk mot KEV + APT)",
    "",
]

for w in watch:
    if w not in pkgs:
        continue
    keys = terms.get(w, (w,))
    hits = []
    for v in vulns:
        haystack = (
            f"{v.get('vendorProject', '')} "
            f"{v.get('product', '')} "
            f"{v.get('shortDescription', '')}"
        ).lower()
        if any(k in haystack for k in keys):
            cve_id = v.get("cveID", "")
            if cve_id:
                hits.append(cve_id)

    inst, cand, up_to_date = apt_status(w)
    apt_note = (
        f"APT: oppdatert (`{inst}`)"
        if up_to_date
        else f"APT: oppdatering tilgjengelig (`{inst}` -> `{cand}`)"
    )

    if hits:
        latest_cve = hits[0]
        ref = f"`hxxps://ubuntu[.]com/security/{latest_cve}`"
        rev = reviewed.get(latest_cve)

        if rev:
            status = rev.get("status", "AVKLART")
            rev_date = rev.get("reviewed", "ukjent dato")
            note = rev.get("note", "")
            checked = rev.get("checked_date", rev_date)
            lines.append(
                f"- `{w}`: `{pkgs[w]}` | {apt_note} | "
                f"Status: **{status}** ({rev_date}) | Ref: {ref}"
            )
            if note:
                lines.append(f"  - Notes: {note} (Dato sjekket: {checked})")
            continue

        try:
            year = int(latest_cve.split("-")[1])
        except (IndexError, ValueError):
            year = 9999

        if year <= 2020:
            lines.append(
                f"- `{w}`: `{pkgs[w]}` | {apt_note} | "
                f"Historisk KEV-treff: `{latest_cve}` (gammel sårbarhet, f.eks. Heartbleed — "
                f"ikke antatt aktiv i {os_name}) | Ref: {ref}"
            )
        else:
            lines.append(
                f"- `{w}`: `{pkgs[w]}` | {apt_note} "
                f"====>>>> Sårbarhet oppdaget! ({len(hits)} treff i KEV) | Ref: {ref}"
            )
    else:
        lines.append(
            f"- `{w}`: `{pkgs[w]}` | {apt_note} | Status: OK (ingen direkte treff i KEV)"
        )

lines += [
    "",
    "## Siste 10 i KEV (ikke oppdaget installert i dette OS, men aktive sårbarheter!)",
    "",
]

for v in sorted(vulns, key=lambda x: x.get("dateAdded", ""), reverse=True)[:10]:
    cve = v.get("cveID", "")
    ref = f"`nvd[.]nist[.]gov/vuln/detail/{cve}`"
    lines.append(
        f"- `{cve}` ({v.get('dateAdded')}) — "
        f"{v.get('vendorProject')} / {v.get('product')} | Ref: {ref}"
    )

with open(dst, "w", encoding="utf-8") as f:
    f.write("\n".join(lines) + "\n")
PY
