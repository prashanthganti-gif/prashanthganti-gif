"""Read-only Azure SQL Database inventory. Python 3.9+; Azure CLI for live mode."""
import argparse
import json
import subprocess
import sys
from pathlib import Path

def az_list(args):
    result = subprocess.run(
        ["az", *args, "--output", "json", "--only-show-errors"],
        check=True, capture_output=True, text=True, timeout=90,
    )
    result_json = json.loads(result.stdout)
    if not isinstance(result_json, list):
        raise ValueError("Expected an Azure CLI list response")
    return result_json

def normalize(server, db):
    sku = db.get("sku") or {}
    access = server.get("publicNetworkAccess")
    return {
        "resource_group": server["resourceGroup"],
        "server": server["name"],
        "database": db["name"],
        "region": db.get("location") or server.get("location"),
        "status": db.get("status"),
        "tier": sku.get("tier"),
        "sku": sku.get("name"),
        "capacity": sku.get("capacity"),
        "max_size_bytes": db.get("maxSizeBytes"),
        "public_network_access": access,
        "network_review": "REVIEW_PUBLIC_ACCESS" if access == "Enabled" else
                          "PUBLIC_ACCESS_DISABLED" if access == "Disabled" else "REVIEW_UNKNOWN",
    }

def collect(subscription, runner=az_list):
    servers = runner(["sql", "server", "list", "--subscription", subscription])
    rows = []
    for server in servers:
        databases = runner(["sql", "db", "list", "--resource-group", server["resourceGroup"],
                            "--server", server["name"], "--subscription", subscription])
        for db in databases:
            if db["name"].lower() != "master":
                rows.append(normalize(server, db))
    return sorted(rows, key=lambda x: (x["resource_group"], x["server"], x["database"]))

def from_fixture(path):
    data = json.loads(Path(path).read_text(encoding="utf-8"))
    return sorted(
        [normalize(item["server"], db) for item in data for db in item["databases"]
         if db["name"].lower() != "master"],
        key=lambda x: (x["resource_group"], x["server"], x["database"])
    )

def main():
    parser = argparse.ArgumentParser(description=__doc__)
    source = parser.add_mutually_exclusive_group(required=True)
    source.add_argument("--subscription", help="Authorized Azure subscription name or ID")
    source.add_argument("--fixture", type=Path, help="Offline sample Azure CLI-shaped data")
    parser.add_argument("--output", type=Path, help="Write JSON report to this local file")
    args = parser.parse_args()
    try:
        rows = from_fixture(args.fixture) if args.fixture else collect(args.subscription)
        report = {"source": "synthetic_fixture" if args.fixture else "azure_cli",
                  "database_count": len(rows), "databases": rows}
        rendered = json.dumps(report, indent=2)
        if args.output:
            args.output.write_text(rendered + "\n", encoding="utf-8")
        else:
            print(rendered)
    except (OSError, ValueError, KeyError, subprocess.SubprocessError) as exc:
        print(f"Inventory failed: {type(exc).__name__}. Check CLI authentication, permissions, and input.", file=sys.stderr)
        return 1
    return 0

if __name__ == "__main__":
    sys.exit(main())
