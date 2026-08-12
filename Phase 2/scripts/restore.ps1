param(
  [switch]$DryRun
)

$ErrorActionPreference = 'Stop'

$ResourceGroup = 'rg-ailab-samarjith'
$NsgName = 'nsg-db'
$FaultRuleName = 'DenySQLFromApp'

function Invoke-AzCli {
  param(
    [Parameter(Mandatory = $true)]
    [string]$Command
  )

  Write-Host "> $Command"
  Invoke-Expression $Command
}

Write-Host '=== RESTORE: Remove fault deny rule from DB NSG ==='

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

# Idempotency check: detect whether fault rule exists
$ruleName = az network nsg rule show `
  --resource-group $ResourceGroup `
  --nsg-name $NsgName `
  --name $FaultRuleName `
  --query name `
  --output tsv 2>$null

if (-not $ruleName) {
  Write-Host "Rule '$FaultRuleName' does not exist. Nothing to remove."
  Write-Host 'Listing current NSG rules for confirmation...'
  Invoke-AzCli "az network nsg rule list --resource-group $ResourceGroup --nsg-name $NsgName --query \"sort_by([], &priority)[].{priority:priority,name:name,access:access,direction:direction,port:destinationPortRange,source:sourceAddressPrefix}\" --output table"
  Write-Host 'RESTORE COMPLETE - baseline restored'
  exit 0
}

if ($DryRun) {
  Write-Host "[DryRun] Would delete rule '$FaultRuleName' from NSG '$NsgName' in resource group '$ResourceGroup'."
  Write-Host '[DryRun] Would list remaining NSG rules afterward.'
  exit 0
}

# Remove the injected deny rule
Invoke-AzCli "az network nsg rule delete --resource-group $ResourceGroup --nsg-name $NsgName --name $FaultRuleName"

# Confirm resulting rules
Write-Host 'Listing current NSG rules after restore...'
Invoke-AzCli "az network nsg rule list --resource-group $ResourceGroup --nsg-name $NsgName --query \"sort_by([], &priority)[].{priority:priority,name:name,access:access,direction:direction,port:destinationPortRange,source:sourceAddressPrefix}\" --output table"

Write-Host 'RESTORE COMPLETE - baseline restored'
