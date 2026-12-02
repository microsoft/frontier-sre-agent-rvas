---
name: app-service-cosmos-diagnostics
description: Triage incidents on a .NET API on Azure App Service backed by Azure Cosmos DB. Covers high plan CPU, failing health checks caused by Cosmos DB connectivity (for example public network access disabled), and high request latency, using Azure Monitor metrics, Application Insights, the Activity Log and Azure CLI.
---

# app-service-cosmos-diagnostics

Use this skill for alerts on an App Service web app that depends on Azure Cosmos DB. Commands and queries are in `references/commands.md`.

## Pick the branch from the alert

| Alert name contains | Metric that fired | Go to |
| --- | --- | --- |
| High CPU | Plan `CpuPercentage` | CPU |
| Health Check Failed | Web app `HealthCheckStatus` | Health check |
| High Latency | Web app `HttpResponseTime` | Latency |

If several alerts fire together, handle the health check first: a dependency outage can also raise latency and CPU.

## CPU

1. Confirm the plan metric and compare it with the baseline over the last 24 hours.
2. Check whether CPU follows traffic: compare `requests` volume in Application Insights with CPU. High CPU with flat traffic points to work done outside request handling.
3. Search `traces` for warnings about background work started shortly before the alert.
4. Rule out a scale problem: more requests per instance than before, or an undersized SKU. Cite the evidence.
5. Fix: remove the cause. Background work held in memory ends with an app restart; also check app settings for a flag that starts it. Scaling up only hides the cause, so propose it only as a temporary mitigation.

## Health check

The health check probes `/healthz`, which makes a real call to Cosmos DB and returns 503 when that call fails.

1. Confirm the app is up: other routes and the process respond, only the probe fails.
2. Read `traces` and `exceptions` around the first failure. Record the Cosmos status code (403 differs from 429 or a timeout).
3. Read the Cosmos account properties: `publicNetworkAccess`, private endpoints, firewall rules and `disableLocalAuth`.
4. Check the Activity Log for `Microsoft.DocumentDB/databaseAccounts/write` in the hour before the first failure. Name who made the change and when.
5. Rule out an identity problem: the web app's managed identity still has its Cosmos DB data-plane role assignment.
6. A 403 alone does not prove a network cause, because a missing data-plane role also returns 403. Call it a network cause only when `publicNetworkAccess` is `Disabled` and no private path exists.
7. Fix options, with trade-offs; ask which to apply:
   - Re-enable public network access (restores the previous state; can take up to 15 minutes to apply).
   - Add a private endpoint, private DNS and VNet integration (more secure, more change).
8. Never switch on key-based authentication to work around the failure.
9. Verify with the same probe: `HealthCheckStatus` returns to 100 and `/healthz` returns 200.

## Latency

1. Compare average response time with the baseline and find the slow routes (`requests` grouped by `name`).
2. Split the time: compare request duration with its Cosmos dependency call duration. Normal dependency time with slow requests means the delay is inside the app. Rising dependency time means look at Cosmos.
3. Check Cosmos for throttling (`TotalRequests` by `StatusCode` 429) before blaming the database.
4. Look for an app-side delay: warnings in logs, recent app setting changes, or a recent deployment.
5. Fix: undo the change that added the delay (reset the offending app setting and restart). Do not scale first when the delay is inside the request path.
6. Verify: `HttpResponseTime` falls back to baseline.

## Reporting

End with: impact, UTC timeline, root cause, evidence, ruled-out causes, the change applied or proposed, and how recovery was verified.
