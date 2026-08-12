@echo off
setlocal

REM ============================================================
REM FinBridge Network Tower - Restore Script
REM Purpose:
REM Restore baseline connectivity by removing the injected NSG
REM deny rule DenySQLFromApp from nsg-db.
REM Scope:
REM Resource Group: rg-ailab-samarjith
REM NSG: nsg-db
REM Fault Rule: DenySQLFromApp
REM Port: TCP 1433
REM Safety:
REM Idempotent. If the rule does not exist, script exits cleanly.
REM ============================================================

set RG=rg-ailab-samarjith
set NSG=nsg-db
set FAULT_RULE=DenySQLFromApp
set ALLOW_RULE=AllowSQLFromApp

echo ============================================================
echo RESTORE STARTED - FinBridge Network Tower
echo ============================================================
echo Resource Group: %RG%
echo NSG: %NSG%
echo Fault Rule to remove: %FAULT_RULE%
echo Baseline Allow Rule: %ALLOW_RULE%
echo.

echo [PRECHECK] Verifying Azure CLI login...
az account show --output table
if errorlevel 1 (
echo ERROR: Azure CLI is not logged in. Run az login first.
exit /b 1
)

echo.
echo [PRECHECK] Verifying NSG exists...
az network nsg show --resource-group %RG% --name %NSG% --query "{Name:name,ResourceGroup:resourceGroup,Location:location}" --output table
if errorlevel 1 (
echo ERROR: NSG %NSG% not found in resource group %RG%.
exit /b 1
)

echo.
echo [CHECK] Checking if fault rule %FAULT_RULE% exists...
az network nsg rule show --resource-group %RG% --nsg-name %NSG% --name %FAULT_RULE% --output none 2>nul

if errorlevel 1 (
echo DenySQLFromApp not present.
) else (
echo Fault rule %FAULT_RULE% found. Removing it now...
az network nsg rule delete --resource-group %RG% --nsg-name %NSG% --name %FAULT_RULE%
if errorlevel 1 (
echo ERROR: Failed to delete fault rule %FAULT_RULE%.
exit /b 1
)
echo Fault rule %FAULT_RULE% deleted successfully.
)

echo.
echo [RESTORE] Setting %ALLOW_RULE% priority back to 100...
az network nsg rule update --resource-group %RG% --nsg-name %NSG% --name %ALLOW_RULE% --priority 100 --output none
if errorlevel 1 (
echo ERROR: Failed to update %ALLOW_RULE% priority to 100.
exit /b 1
)

echo.
echo [VERIFY] Current NSG rules after restore:
az network nsg rule list --resource-group %RG% --nsg-name %NSG% --query "[].{Priority:priority,Name:name,Access:access,Direction:direction,Protocol:protocol,Source:sourceAddressPrefix,Port:destinationPortRange}" --output table

echo.
echo RESTORE COMPLETE - baseline restored
echo ============================================================

exit /b 0
