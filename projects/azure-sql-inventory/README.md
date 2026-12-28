# Azure SQL Inventory & Network Review

A read-only inventory utility for Azure SQL Database. It captures database status, SKU/tier/capacity, configured storage limit and logical-server public network access. A review flag identifies enabled or unknown access settings; it is not a security compliance verdict.

## Try the offline demo

Python 3.9 or newer is sufficient. No subscription required. Sample identities and values are synthetic.

```bash
python3 inventory.py --fixture sample.json
python3 -m unittest -v
```

## Run on Azure

From Azure Cloud Shell or Linux with Azure CLI and Python available, sign in using an authorized account. The built-in Reader role over the intended resources is an appropriate starting point.

```bash
az login
python3 inventory.py --subscription "<subscription-id>" --output report.json
```

Azure Cloud Shell is normally already authenticated. Use explicit subscription selection. Output can contain real infrastructure names; keep operational reports private.

## Design

The inventory calls only `az sql server list` and `az sql db list`. It does not create, update, or delete resources, query database contents or retrieve credentials. It excludes the master database, sorts results and fails explicitly when an Azure CLI call fails.

Public network access alone does not establish whether a database is reachable; firewall rules, private endpoints, identity and other controls must be checked separately. This utility inventories logical Azure SQL servers, not SQL Managed Instances or SQL Server on VMs.

## Validation

Automated tests exercise the synthetic fixture, review flags and CLI argument construction. Live Azure access has not been tested.

## Documentation

- [Azure CLI SQL server commands](https://learn.microsoft.com/en-us/cli/azure/sql/server)
- [Azure CLI SQL database commands](https://learn.microsoft.com/en-us/cli/azure/sql/db)
