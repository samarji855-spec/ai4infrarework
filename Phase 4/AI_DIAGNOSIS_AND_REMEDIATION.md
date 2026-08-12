# Incident Diagnosis and Remediation

## 1. Incident Summary
The incident is a controlled network fault in nsg-db where SQL traffic from vm-app (10.0.1.10) to vm-db (10.0.2.10) on TCP 1433 was intentionally blocked by NSG rule precedence changes. The post-restore NSG configuration appears baseline-correct, but the latest recovery connectivity check still reports TcpTestSucceeded = False.

## 2. Timeline
1. Baseline state: AllowSQLFromApp at priority 100 and AllowRDPFromApp at priority 110.
2. Fault injected: AllowSQLFromApp moved to priority 200 and DenySQLFromApp created at priority 100.
3. Fault effect observed: vm-app to vm-db:1433 connectivity fails.
4. Recovery action: DenySQLFromApp removed and AllowSQLFromApp restored to priority 100.
5. Post-recovery test: connectivity command still reports TcpTestSucceeded = False.

## 3. Root Cause
Primary root cause of the outage was NSG rule precedence: DenySQLFromApp at priority 100 matched the same flow and was evaluated before AllowSQLFromApp at priority 200, causing inbound SQL traffic to vm-db to be denied.

## 4. Evidence Mapping
- 09-nsg-after-fault.txt:
  Proves fault state in nsg-db: DenySQLFromApp at 100 and AllowSQLFromApp at 200 for the same source/port path.
- 14-nsg-after-restore.txt:
  Proves NSG baseline rule order was restored: AllowSQLFromApp back at 100 and AllowRDPFromApp at 110; deny fault rule absent.
- 15-recovery-connectivity-test-from-vmapp.txt:
  Proves symptom persists at test time: Test-NetConnection to 10.0.2.10:1433 from 10.0.1.10 reports TcpTestSucceeded = False.
- EVIDENCE_LOG.md:
  Corroborates narrative of baseline, fault injection intent, recovery actions, and note that additional investigation is required because TCP still fails.

## 5. Why the Fault Occurred
Azure NSG evaluates rules in ascending priority. During fault state, both rules matched source 10.0.1.0/24 and destination TCP 1433, but DenySQLFromApp at priority 100 was processed first. Once matched, evaluation stopped and the allow rule at 200 was never applied.

## 6. Why Connectivity Is Still Reporting False After Restore
Most likely explanation is that the network policy fault was fixed, but a non-NSG dependency is still preventing successful SQL handshake. Common post-restore causes are:
1. SQL service on vm-db is not running or not listening on TCP 1433.
2. Guest OS firewall on vm-db blocks inbound 1433.
3. Service startup lag or transient state during/after rule changes.
4. Test context issues (for example, stale run-command timing).

Based on available evidence, the NSG itself no longer shows the injected deny condition.

## 7. Recommended Additional Validation
1. Re-run connectivity from vm-app to vm-db:1433 and confirm current result.
2. Validate effective NSG on nic-db to ensure no other deny path targets source 10.0.1.0/24 and port 1433.
3. On vm-db, verify SQL listener is active on 1433.
4. On vm-db, verify guest firewall rule permits inbound TCP 1433 from 10.0.1.0/24.
5. Check vm-db service health and recent system/application logs around the test window.

## 8. Lessons Learned
1. NSG priority changes are high impact and can override valid allow paths instantly.
2. Recovery should include both control-plane restore and data-plane validation.
3. Incident runbooks should separate network verification from guest OS/service verification.
4. Evidence logs should stay cleanly formatted to avoid ambiguity during analysis.

## 9. Preventive Controls
1. Add change guardrails preventing risky priority edits without peer approval.
2. Enforce pre-flight simulation for NSG changes on critical dependency ports.
3. Add automated post-change tests for vm-app to vm-db:1433.
4. Monitor SQL reachability and alert on sustained TcpTestSucceeded = False.
5. Maintain idempotent restore scripts that always reset baseline priorities.

## 10. Final Remediation Recommendation
Keep the NSG in restored baseline state (as shown in 14-nsg-after-restore.txt) and proceed with targeted host/service remediation on vm-db. Prioritize validating SQL listener status and guest firewall policy on TCP 1433, then re-run connectivity from vm-app. If connectivity remains false after host-level fixes, capture effective NSG and route diagnostics again to rule out secondary network controls.