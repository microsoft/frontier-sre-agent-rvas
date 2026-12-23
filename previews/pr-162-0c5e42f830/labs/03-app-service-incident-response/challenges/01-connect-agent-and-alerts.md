---
title: Connect the Agent to Alerts
summary: Connect Azure Monitor as the incident platform, route three alerts to an App Service specialist through Review-mode response plans, and check the wiring by asking the agent.
phase: Alert routing
group: Foundation
tags:
- Azure Monitor
- response plans
- Review mode
---

# Challenge 01 — Connect the Agent to Alerts

> **Capabilities added in this challenge**: Incident platform · Response plans · Subagent · Skill

## Purpose

* See how an Azure Monitor alert becomes an agent investigation.
* Understand why the agent runs in Review mode and what that changes.
* Expected time: 30-40 minutes.

## Introduction

`make config-agent` already applied the agent's configuration. This challenge has you read it and check that the agent knows it. The agent has three response plans, one per alert. Each plan matches an alert title and hands the incident to `app-service-incident-handler`, which loads the `app-service-cosmos-diagnostics` skill.

## Description

Verify that the agent is set up to investigate these alerts and cannot change anything until you approve.

You will:

* Inspect the incident platform, response plans, subagent and skill
* Find the alert titles that each plan matches
* Confirm that the plans use Review mode
* Ask the agent to list its plans and what each one matches

### Solution steps

#### 1. Read the configuration

Open `resources/azure-sre-agent-config`. Note the three files in `automations/incident-filters/` and the `titleContains` value in each.

#### 2. Check it in the portal

Open the agent in the Azure portal (`sre_agent_name` output). Confirm that Azure Monitor is the incident platform and that three response plans exist, all in Review mode, all handled by `app-service-incident-handler`.

#### 3. Match the alert names

```bash
az monitor metrics alert list -g rg-sre-appsvc-rvas --query "[].{name:name, severity:severity}" -o table
```

Each alert name must contain the text of exactly one response plan.

#### 4. Prove the wiring

In the agent chat, ask: "What response plans do you have and what do they match?" The agent must list all three. Challenge 02 then shows an alert reaching the agent.

## Success Criteria

- [ ] Azure Monitor is connected as the incident platform
- [ ] Three response plans exist, each in Review mode, each handled by `app-service-incident-handler`
- [ ] Each alert name matches exactly one response plan title
- [ ] The agent lists its three plans when you ask
- [ ] **Explain in your own words** (two or three written sentences) — what does Review mode protect you from, and what does it cost you during an incident?

## Learning Resources

* [Incident response plans in Azure SRE Agent](https://learn.microsoft.com/azure/sre-agent/incident-response-plan)
* [Run modes in Azure SRE Agent](https://learn.microsoft.com/azure/sre-agent/run-modes)
* [Azure Monitor metric alerts](https://learn.microsoft.com/azure/azure-monitor/alerts/alerts-types#metric-alerts)

## Tips

* The plan matches on the alert title, so renaming an alert silently breaks the route.
* Review mode is the right start: the agent reads freely and asks before it writes.

## Hints and notes

> Hidden until you click. Expand a section only when you want it.

<details>
<summary><strong>Background</strong></summary>

* Terraform creates the agent resource and its Azure access. The incident platform, plans, subagent and skill are data-plane settings applied by `make config-agent`.
* The skill holds the triage procedure. The subagent holds the role and guardrails.

</details>

<details>
<summary><strong>Expected Output</strong></summary>

* Three plans: `app-service-high-cpu`, `app-service-health-check-failed`, `app-service-high-latency`.
* The agent describes each plan and its matching text.

</details>

<details>
<summary><strong>Common Issues and Hints</strong></summary>

* **Symptom:** No plans visible. **Fix:** rerun `make config-agent` and read the first error line.
* **Symptom:** Authorization error applying the config. **Fix:** Terraform grants you the SRE Agent Administrator role; allow a few minutes for it to propagate.

</details>
