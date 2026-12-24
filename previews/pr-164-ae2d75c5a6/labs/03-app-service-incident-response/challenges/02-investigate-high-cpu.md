---
title: Investigate High CPU
summary: Start a CPU burn inside the API, let the High CPU alert fire, and review the agent's investigation and its proposed fix.
phase: Incident
group: Incidents
tags:
- CPU
- App Service plan
---

# Challenge 02 — Investigate High CPU

> **Capabilities added in this challenge**: Metric triage · Traffic correlation · Approved remediation

## Purpose

* Watch the agent reason from an alert to a root cause with evidence.
* Practise approving, or rejecting, a proposed fix.
* Expected time: 30-40 minutes.

## Introduction

Plan CPU can rise because traffic grew or because the app is doing work no request asked for. The two look the same on a chart. The right fix differs: scaling helps the first and only hides the second.

## Description

Trigger the CPU fault with traffic held steady, wait for **App Service High CPU**, and review how the agent separates load from waste.

You will:

* Start steady traffic and a baseline
* Trigger the fault and wait for the alert
* Read the investigation and check each claim against the evidence
* Approve the fix and verify recovery

### Solution steps

#### 1. Start steady traffic

```bash
cd labs/03-app-service-incident-response
make traffic
```

Leave it running in a second terminal. Request volume stays flat for the whole challenge.

#### 2. Trigger the fault

```bash
make trigger-cpu
```

The alert needs about 5 minutes of sustained CPU above the threshold, then a minute or two to reach the agent.

#### 3. Review the investigation

Open the incident thread in the agent. Check that it:

* names the metric, window and values it used
* compares CPU with request volume and concludes that traffic did not change
* names at least one alternative it ruled out

#### 4. Approve the fix

The agent should propose ending the burn (restart the web app or reset the fault setting) rather than scaling up. Approve it. Verify that CPU returns to baseline and the alert resolves.

#### 5. Reset

```bash
make restore-cpu
```

## Success Criteria

- [ ] The agent cites plan `CpuPercentage` and a time window
- [ ] It shows that request volume was flat while CPU rose
- [ ] It names an alternative cause it ruled out
- [ ] The fix runs only after you approve it, and CPU returns to baseline
- [ ] **Explain in your own words** (two or three written sentences) — why is scaling up the wrong first move when traffic did not change?

## Learning Resources

* [App Service metrics](https://learn.microsoft.com/azure/app-service/web-sites-monitor)
* [Azure Monitor metric alerts](https://learn.microsoft.com/azure/azure-monitor/alerts/alerts-metric-overview)
* [Application Insights requests telemetry](https://learn.microsoft.com/azure/azure-monitor/app/data-model-complex-types)

## Tips

* CPU belongs to the plan; all apps on the plan share it.
* A restart is a fix here only because the burn lives in memory.

## Hints and notes

> Hidden until you click. Expand a section only when you want it.

<details>
<summary><strong>Background</strong></summary>

* The API starts background threads that spin CPU when you call `/admin/cpu/on`. State is in memory, so a restart clears it.
* Scaling the plan out or up would lower percentage but leave the wasted work.

</details>

<details>
<summary><strong>Expected Output</strong></summary>

* A chart or table of CPU with a flat request count beside it.
* A proposed restart or reset, not a SKU change.

</details>

<details>
<summary><strong>Common Issues and Hints</strong></summary>

* **Symptom:** The alert never fires. **Fix:** confirm `make trigger-cpu` printed a success response, wait 6-7 minutes, and check the plan CPU metric in the portal.
* **Symptom:** The agent starts but cannot read metrics. **Fix:** Terraform grants Reader and Monitoring Reader on the resource group; allow a few minutes for roles to propagate.
* **Symptom:** The agent proposes scaling. **Fix:** ask for the request-volume comparison and whether the extra capacity addresses the cause.

</details>
