# Baseline Evidence

UTC Timestamp: 2026-08-12

Environment Status:
- Resource Group: rg-ailab-samarjith
- App VM: vm-app
- DB VM: vm-db
- NSG: nsg-db

Observations:
- Both VMs running
- SQL allow rule present
- No deny rule present
- Infrastructure healthy

Artifacts:
- 01-vms-before.txt
- 02-nsg-before.txt
- 03-terraform-output-before.txt
- 04-resource-list-before.txt
- 05-publicip-before.txt  # Fault Injection Evidence  Fault injected by demoting AllowSQLFromApp to priority 200 and creating DenySQLFromApp at priority 100.  Expected impact: vm-app cannot connect to vm-db on TCP 1433.  Evidence files: 08-fault-injected.txt, 09-nsg-after-fault.txt, 10-fault-connectivity-test-from-vmapp.txt, 11-effective-nsg-after-fault.txt, 12-activity-log-after-fault.txt 
 
# Fault Injection Evidence 
Fault injected by demoting AllowSQLFromApp to priority 200 and creating DenySQLFromApp at priority 100. 
Expected impact: vm-app cannot connect to vm-db on TCP 1433. 
Evidence files: 08-fault-injected.txt, 09-nsg-after-fault.txt, 10-fault-connectivity-test-from-vmapp.txt, 11-effective-nsg-after-fault.txt, 12-activity-log-after-fault.txt 
 
# Fault Detection Evidence 
Fault state confirmed: DenySQLFromApp priority 100 blocks TCP 1433 from app subnet 10.0.1.0/24. 
AllowSQLFromApp was demoted to priority 200, so the deny rule takes precedence. 
Evidence files: 08a-fault-priority-error.txt, 08b-allow-rule-demoted.txt, 08-fault-injected.txt, 09-nsg-after-fault.txt, 10-fault-connectivity-test-from-vmapp.txt, 11-effective-nsg-after-fault.txt, 12-activity-log-after-fault.txt 
 
# Recovery Evidence 
DenySQLFromApp removed successfully. 
AllowSQLFromApp restored to priority 100. 
Connectivity test still reports TcpTestSucceeded False. Additional investigation required. 
 
# Recovery Actions 
# Recovery Actions 
Removed DenySQLFromApp rule from nsg-db. 
Restored AllowSQLFromApp priority from 200 back to 100. 
Recovery evidence captured in 14-nsg-after-restore.txt and 15-recovery-connectivity-test-from-vmapp.txt. 
