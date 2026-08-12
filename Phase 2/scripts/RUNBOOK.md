# Phase 2 NETWORK Tower Fault Injection Runbook

Restore was tested before fault injection: YES

## Run Order
1. az login (if needed)
2. restore.cmd (prove rollback works on clean state - should say nothing to remove)
3. create the proof file: echo tested > Phase 2\scripts\RESTORE_TESTED.txt
4. fault.cmd (inject)
5. detect (Phase 3)
6. restore.cmd (recover)

## Intended Impact
Introduce a controlled, reversible outage of app-to-database SQL connectivity by blocking inbound TCP 1433 from source subnet 10.0.1.0/24.

## Scope
Only nsg-db in rg-ailab-samarjith, only TCP port 1433, only source 10.0.1.0/24.

## Prerequisites
- Azure CLI installed.
- Authenticated Azure session via az login.
- Existing NSG rule AllowSQLFromApp at priority 100 on nsg-db.
- Restore proof file before fault execution: Phase 2\scripts\RESTORE_TESTED.txt.

## Rollback Statement
Rollback is immediate by running restore.cmd, which removes DenySQLFromApp and returns nsg-db to baseline behavior.
