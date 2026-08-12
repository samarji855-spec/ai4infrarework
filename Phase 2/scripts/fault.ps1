param(
  [switch]$DryRun
)

$ErrorActionPreference = 'Stop'

# Intended impact:
# Break app-to-database connectivity by blocking TCP 1433 from the app subnet.
#
# Scope:
# Only NSG 'nsg-db', only destination port 1433, only source 10.0.1.0/24.
#
# Prerequisites:
# 1) Azure CLI installed and logged in (az login).
# 2) Restore has been proven and marker file exists: RESTORE_TESTED.txt.
# 3) Target resource group and NSG exist.
#
# Run command:
# .\fault.ps1
# (Optional preview: .\fault.ps1 -DryRun)

$ResourceGroup = 'rg-ailab-samarjith'
$NsgName = 'nsg-db'
$FaultRuleName = 'DenySQLFromApp'
$ProofFile = Join-Path $PSScriptRoot 'RESTORE_TESTED.txt'

function Invoke-AzCli {
  param(
    [Parameter(Mandatory = $true)]
    [string]$Command
  )

  Write-Host "> $Command"
  Invoke-Expression $Command
}

Write-Host '=== FAULT: Inject deny rule for SQL 1433 from app subnet ==='

# Safety interlock: restore must be proven first
if (-not (Test-Path $ProofFile)) {
  Write-Error 'Restore not proven yet. Run and verify restore.ps1 first.'
  exit 1
}

# Pre-check 1: confirm Azure login
try {
  $null = az account show --output none 2>$null
} catch {
  Write-Error 'Azure CLI is not logged in. Run az login first.'
  exit 1
}

# Pre-check 2: confirm NSG exists
$nsgId = az network nsg show `
  --resource-group $ResourceGroup `
  --name $NsgName `
  --query id `
  --output tsv 2>$null

if (-not $nsgId) {
  Write-Error "NSG '$NsgName' was not found in resource group '$ResourceGroup'."
  exit 1
}

if ($DryRun) {
  Write-Host "[DryRun] Would create NSG rule '$FaultRuleName' on '$NsgName' with priority 90 to deny TCP 1433 from 10.0.1.0/24."
  Write-Host '[DryRun] Would then list rules sorted by priority.'
  exit 0
}

# Create or update the deny rule with higher priority than AllowSQLFromApp (100)
Invoke-AzCli "az network nsg rule create --resource-group $ResourceGroup --nsg-name $NsgName --name $FaultRuleName --priority 90 --direction Inbound --access Deny --protocol Tcp --source-address-prefixes 10.0.1.0/24 --source-port-ranges '*' --destination-address-prefixes '*' --destination-port-ranges 1433"

# Confirm NSG rule ordering by priority
Write-Host 'Listing NSG rules sorted by priority...'
Invoke-AzCli "az network nsg rule list --resource-group $ResourceGroup --nsg-name $NsgName --query \"sort_by([], &priority)[].{priority:priority,name:name,access:access,direction:direction,port:destinationPortRange,source:sourceAddressPrefix}\" --output table"

Write-Host 'FAULT INJECTED - SQL 1433 from app subnet is now blocked'
