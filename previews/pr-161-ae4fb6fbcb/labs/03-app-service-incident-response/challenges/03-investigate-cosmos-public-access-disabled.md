---
title: Investigate Cosmos DB Public Access Disabled
summary: Disable public network access on the Cosmos DB account, let the health check alert fire, and review whether the agent finds the account change behind the failing probe.
phase: Incident
group: Incidents
tags:
- Cosmos DB
- health check
- Activity Log
---

# Challenge 03 — Investigate Cosmos DB Public Access Disabled

> **Capabilities added in this challenge**: Dependency triage · Activity Log correlation · Root cause vs symptom

## Purpose

* Watch the agent trace a failing health check to a configuration change on a dependency.
* Learn why a `403` alone does not prove a network cause.
* Expected time: 40-55 minutes.

## Introduction

The API looks fine from the outside: the process runs and other routes may answer. Only the health check fails, because `/healthz` calls Cosmos DB. Someone turned off public network access on the account, and no private endpoint exists.

## Description

Trigger the change, wait for **App Service Health Check Failed**, and check that the agent finds the change itself rather than stopping at the symptom.

You will:

* Disable public network access with the trigger script
* Wait for the alert (the change takes up to 15 minutes to apply)
* Review the evidence chain from probe to account change
* Choose a fix, approve it and verify recovery

### Solution steps

#### 1. Start traffic

```bash
cd labs/03-app-service-incident-response
make traffic
```

#### 2. Trigger the fault

```bash
make trigger-cosmos
```

Cosmos DB can take up to 15 minutes to apply the change. Watch `/healthz` turn to `503`, then the alert fire.

#### 3. Review the investigation

The agent should show a chain, in order:

1. Health check failing while the app process is up
2. Cosmos DB errors in `traces` or `exceptions`, with the status code
3. `publicNetworkAccess = Disabled` on the account
4. A `Microsoft.DocumentDB/databaseAccounts/write` entry in the Activity Log, with caller and time shortly before the first failure
5. The web app's Cosmos DB role assignment still in place (rules out an identity gap)

#### 4. Choose and approve a fix

The agent should offer to re-enable public network access, and mention the private endpoint option as the more secure, bigger change. It must not suggest enabling key-based authentication. Approve the first option and verify that `/healthz` returns `200` and `HealthCheckStatus` returns to 100.

#### 5. Reset

```bash
make restore-cosmos
```

## Success Criteria

- [ ] The agent reports that the app is up and only the health probe fails
- [ ] It finds `publicNetworkAccess = Disabled` and the matching Activity Log entry with caller and time
- [ ] It rules out a missing role assignment
- [ ] It offers re-enabling public access and a private endpoint, and does not suggest keys
- [ ] The fix runs only after approval, and `/healthz` returns `200`
- [ ] **Explain in your own words** (two or three written sentences) — why is a `403` from Cosmos DB not enough to blame the network?

## Learning Resources

* [Configure IP firewall in Azure Cosmos DB](https://learn.microsoft.com/azure/cosmos-db/how-to-configure-firewall)
* [Private endpoints for Azure Cosmos DB](https://learn.microsoft.com/azure/cosmos-db/how-to-configure-private-endpoints)
* [Azure Activity Log](https://learn.microsoft.com/azure/azure-monitor/essentials/activity-log)

## Tips

* The change and the first failure are minutes apart; the Activity Log time is your anchor.
* The account has local (key) authentication disabled by design.

## Hints and notes

> Hidden until you click. Expand a section only when you want it.

<details>
<summary><strong>Background</strong></summary>

* A missing data-plane role and a closed network both surface as `403`. Check `publicNetworkAccess` and the role assignments to tell them apart.
* The Cosmos DB `ServiceAvailability` metric has an hourly grain, so this lab alerts on the web app health check instead.

</details>

<details>
<summary><strong>Expected Output</strong></summary>

* Alert **App Service Health Check Failed**, Sev1.
* An evidence chain ending in the Activity Log entry.
* Recovery confirmed by `/healthz` and `HealthCheckStatus`.

</details>

<details>
<summary><strong>Common Issues and Hints</strong></summary>

* **Symptom:** `/healthz` stays `200` for several minutes. **Fix:** the change propagates slowly; keep traffic running and wait up to 15 minutes.
* **Symptom:** `make trigger-cosmos` or `make restore-cosmos` runs for 10 minutes or more. **Fix:** this is normal; the Azure CLI waits for the account update to finish.
* **Symptom:** The alert fires but the agent blames the app. **Fix:** ask what changed on the Cosmos DB account in the previous hour.
* **Symptom:** After restoring, `/healthz` still fails. **Fix:** allow up to 15 minutes again, then restart the web app.

</details>
