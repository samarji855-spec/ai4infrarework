@echo off
setlocal

REM ============================================================
REM FinBridge Network Tower - Fault Injection Script
REM Purpose:
REM Inject controlled NSG fault by blocking SQL Server TCP 1433
REM from the app subnet to the DB subnet.
REM Intended Impact:
REM App subnet 10.0.1.0/24 cannot connect to SQL Server port 1433 on vm-db.
REM Scope:
REM Resource Group: rg-ailab-samarjith
REM NSG: nsg-db
REM Fault Rule: DenySQLFromApp
REM Port: TCP 1433
REM Safety:
REM Script refuses to run unless RESTORE_TESTED.txt exists.
REM ============================================================

set RG=rg-ailab-samarjith
set NSG=nsg-db
set FAULT_RULE=DenySQLFromApp
set SOURCE=10.0.1.0/24
set PORT=1433
set PRIORITY=90
set PROOF_FILE=Phase 2\scripts\RESTORE_TESTED.txt

echo ============================================================
echo FAULT STARTED - FinBridge Network Tower
echo ============================================================
echo Resource Group: %RG%
echo NSG: %NSG%
echo Fault Rule: %FAULT_RULE%
echo Source: %SOURCE%
echo Port: %PORT%
echo Priority: %PRIORITY%
echo.

echo [SAFETY CHECK] Verifying restore proof file exists...
if not exist "%PROOF_FILE%" (
echo ERROR: Restore not proven yet. Run restore.cmd first.
exit /b 1
)

echo Restore proof file found: %PROOF_FILE%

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
echo [CHECK] Checking if fault rule already exists...
az network nsg rule show --resource-group %RG% --nsg-name %NSG% --name %FAULT_RULE% --output none 2>nul

if not errorlevel 1 (
echo Fault rule %FAULT_RULE% already exists. No duplicate created.
) else (
echo Creating deny rule %FAULT_RULE%...
az network nsg rule create ^
--resource-group %RG% ^
--nsg-name %NSG% ^
--name %FAULT_RULE% ^
--priority %PRIORITY% ^
--direction Inbound ^
--access Deny ^
--protocol Tcp ^
--source-address-prefixes %SOURCE% ^
--source-port-ranges * ^
--destination-address-prefixes * ^
--destination-port-ranges %PORT% ^
--description "CAPSTONE FAULT: Block SQL 1433 from app subnet"

if errorlevel 1 (
echo ERROR: Failed to create fault rule %FAULT_RULE%.
exit /b 1
)
)

echo.
echo [VERIFY] Current NSG rules after fault injection:
az network nsg rule list --resource-group %RG% --nsg-name %NSG% --query "[].{Priority:priority,Name:name,Access:access,Direction:direction,Protocol:protocol,Source:sourceAddressPrefix,Port:destinationPortRange}" --output table

echo.
echo FAULT INJECTED - SQL 1433 from app subnet is now blocked
echo ============================================================

exit /b 0
