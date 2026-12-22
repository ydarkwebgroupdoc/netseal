#!/usr/bin/env bash
set -euo pipefail

OUT_DIR="${1:-$HOME/netseal/snapshots}"
TS="$(date -u +%Y%m%dT%H%M%SZ)"
OUT_FILE="$OUT_DIR/snap_${TS}.json"

IFACES_JSON="$(ip -j addr 2>/dev/null || echo '[]')"
ROUTES_JSON="$(ip -j route 2>/dev/null || echo '[]')"
RESOLV_CONF="$(tr '\n' ' ' < /etc/resolv.conf 2>/dev/null || true)"

EGRESS_IPV4="$(curl -4 -fsS --max-time 4 https://api.ipify.org 2>/dev/null || true)"
EGRESS_IPV6="$(curl -6 -fsS --max-time 4 https://api64.ipify.org 2>/dev/null || true)"

python3 - "$TS" "$RESOLV_CONF" "$EGRESS_IPV4" "$EGRESS_IPV6" "$IFACES_JSON" "$ROUTES_JSON" "$OUT_FILE" <<'PY'
import hashlib, json, sys

ts, resolv, ip4, ip6, if_raw, rt_raw, out_file = sys.argv[1:]
try:
    ifaces = json.loads(if_raw)
except Exception:
    ifaces = []
try:
    routes = json.loads(rt_raw)
except Exception:
    routes = []

payload = {
    "schema": "netseal.snapshot.v1",
    "timestamp_utc": ts,
    "egress": {
        "ipv4": ip4 or None,
        "ipv6": ip6 or None,
        "ipv6_leaked": bool(ip6),
    },
    "dns": {
        "resolv_conf_raw": resolv.strip(),
    },
    "interfaces": [i.get("ifname") for i in ifaces if isinstance(i, dict)],
    "default_routes": [
        {"dst": r.get("dst"), "dev": r.get("dev"), "gateway": r.get("gateway")}
        for r in routes
        if isinstance(r, dict) and r.get("dst") == "default"
    ],
}
raw = json.dumps(payload, indent=2, sort_keys=True)
payload["sha256"] = hashlib.sha256(raw.encode()).hexdigest()

with open(out_file, "w", encoding="utf-8") as f:
    json.dump(payload, f, indent=2, sort_keys=True)
    f.write("\n")
print(out_file)
PY
