# Phase 4 Prompt Used

Create a file named:

Phase 4/AI_DIAGNOSIS_AND_REMEDIATION.md

Analyse the following incident evidence and provide diagnosis.

Environment:
- Resource Group: rg-ailab-samarjith
- vm-app: 10.0.1.10
- vm-db: 10.0.2.10
- NSG: nsg-db

Baseline:
- AllowSQLFromApp priority 100
- AllowRDPFromApp priority 110

Fault:
- AllowSQLFromApp moved to priority 200
- DenySQLFromApp created at priority 100

Recovery:
- DenySQLFromApp removed
- AllowSQLFromApp restored to priority 100

Evidence:
- 09-nsg-after-fault.txt
- 14-nsg-after-restore.txt
- 15-recovery-connectivity-test-from-vmapp.txt
- EVIDENCE_LOG.md

Answer in sections:

1. Incident Summary
2. Timeline
3. Root Cause
4. Evidence Mapping
5. Why the Fault Occurred
6. Why Connectivity Is Still Reporting False After Restore
7. Recommended Additional Validation
8. Lessons Learned
9. Preventive Controls
10. Final Remediation Recommendation

Save to Phase 4/AI_DIAGNOSIS_AND_REMEDIATION.md

## Human Validation

Kept:
- NSG priority analysis
- Root cause determination
- Remediation recommendation

Changed:
- Manual validation steps reviewed before execution

Rejected:
- VM restart recommendation if evidence does not support it