---
title: Investigate High Latency
summary: Add a delay inside the API's request path, let the High Latency alert fire, and review whether the agent proves the delay is in the app and not in Cosmos DB.
phase: Incident
group: Incidents
tags:
- latency
- Application Insights
---

# Challenge 04 — Investigate High Latency

> **Capabilities added in this challenge**: Request vs dependency time · Throttling check · Ruling out causes

## Purpose

* Watch the agent locate where the time goes.
* Check that it rules out the database before it blames the app.
* Expected time: 30-40 minutes.

## Introduction

Slow responses blame the database first by habit. Application Insights records both the request and its Cosmos DB dependency call, so the agent can compare them. If the request is slow but the dependency is fast, the delay is inside the app.

## Description

Inject latency into `/items`, send traffic so the alert can fire, and review how the agent splits the time.

You will:

* Trigger the delay and keep traffic running
* Read the request-versus-dependency comparison
* Confirm throttling (`429`) was checked
* Approve the fix and verify the response time returns to baseline

### Solution steps

#### 1. Start traffic

```bash
cd labs/03-app-service-incident-response
make traffic
```

#### 2. Trigger the fault

```bash
make trigger-latency          # adds 3000 ms; pass a number of ms to change it
```

#### 3. Review the investigation

Check that the agent:

* shows slow routes (`/items`) and that `/healthz` stays fast
* compares request duration with Cosmos DB dependency duration
* checks Cosmos DB for `429` throttling
* concludes the delay is inside the app and names how it knows

#### 4. Approve the fix

The agent should propose resetting the fault and restarting the app, not scaling. Approve it and confirm `HttpResponseTime` returns to baseline.

#### 5. Reset

```bash
make restore-latency
```

## Success Criteria

- [ ] The agent identifies the slow route and a baseline to compare with
- [ ] It shows request time against Cosmos DB dependency time
- [ ] It checks and reports on throttling
- [ ] The fix runs only after approval, and response time returns to baseline
- [ ] **Explain in your own words** (two or three written sentences) — what evidence separates "the database is slow" from "the app is slow"?

## Learning Resources

* [Application Insights dependency tracking](https://learn.microsoft.com/azure/azure-monitor/app/asp-net-dependencies)
* [Diagnose and troubleshoot Azure Cosmos DB request rate too large (429)](https://learn.microsoft.com/azure/cosmos-db/nosql/troubleshoot-request-rate-too-large)
* [Troubleshoot slow app performance in App Service](https://learn.microsoft.com/azure/app-service/troubleshoot-performance-degradation)

## Tips

* `HttpResponseTime` is in seconds; the alert threshold is 1.5 s.
* The delay applies only to `/items`, so the health check stays green.

## Hints and notes

> Hidden until you click. Expand a section only when you want it.

<details>
<summary><strong>Background</strong></summary>

* The delay runs in the request path before the Cosmos DB call, so dependency duration is unchanged.
* The alert needs traffic: no requests means no response time to average.

</details>

<details>
<summary><strong>Expected Output</strong></summary>

* Alert **App Service High Latency**, Sev2.
* A table where request duration jumps and dependency duration does not.

</details>

<details>
<summary><strong>Common Issues and Hints</strong></summary>

* **Symptom:** The alert never fires. **Fix:** confirm `make traffic` is running and that `/items` takes about 3 seconds. The delay is held in memory, so a web app restart (including `make restore-cosmos`) clears it; run `make trigger-latency` again and keep traffic running for at least 6 minutes.
* **Symptom:** The agent proposes scaling out. **Fix:** ask for the dependency comparison and whether more instances shorten a delay added in code.

</details>
