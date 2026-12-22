#!/usr/bin/env python3
import json
import sys


def load_snap(path: str) -> dict:
    with open(path, "r", encoding="utf-8") as f:
        return json.load(f)


def main() -> int:
    if len(sys.argv) != 3:
        print("Usage: drift_diff.py <old_snapshot.json> <new_snapshot.json>", file=sys.stderr)
        return 2

    old = load_snap(sys.argv[1])
    new = load_snap(sys.argv[2])
    drifts = []

    if old.get("egress", {}).get("ipv4") != new.get("egress", {}).get("ipv4"):
        drifts.append(f"ipv4: {old.get('egress', {}).get('ipv4')} -> {new.get('egress', {}).get('ipv4')}")

    if old.get("egress", {}).get("ipv6") != new.get("egress", {}).get("ipv6"):
        drifts.append(f"ipv6: {old.get('egress', {}).get('ipv6')} -> {new.get('egress', {}).get('ipv6')}")

    if new.get("egress", {}).get("ipv6_leaked"):
        drifts.append("ipv6_leaked: true")

    if old.get("dns", {}).get("resolv_conf_raw") != new.get("dns", {}).get("resolv_conf_raw"):
        drifts.append(f"dns: {old.get('dns', {}).get('resolv_conf_raw')} -> {new.get('dns', {}).get('resolv_conf_raw')}")

    if old.get("default_routes") != new.get("default_routes"):
        drifts.append("default_routes changed")

    if drifts:
        print("DRIFT DETECTED:")
        for d in drifts:
            print(f"  - {d}")
        return 1

    print("OK: no drift detected")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
