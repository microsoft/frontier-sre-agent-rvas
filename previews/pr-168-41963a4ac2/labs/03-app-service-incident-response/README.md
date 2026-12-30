# App Service Incident Response lab

Five challenges put Azure SRE Agent on the receiving end of real Azure Monitor alerts. A .NET 10 API runs on Azure App Service and stores data in Azure Cosmos DB. You break it three different ways and watch the agent investigate, explain and propose a fix that you approve.

The lab is inspired by the Tech Community post [Reactive incident response with Azure SRE Agent: from alert to resolution in minutes](https://techcommunity.microsoft.com/blog/azurearchitectureblog/reactive-incident-response-with-azure-sre-agent-from-alert-to-resolution-in-minu/4492938).

**Capability progression:** Deploy and baseline → Alerts and response plans → CPU incident → Dependency (Cosmos DB) incident → Latency incident

## Challenges

| # | Challenge | Capability |
|---|-----------|------------|
| [00](challenges/00-deploy-and-preflight.md) | Deploy the Incident Lab | Terraform · App Service · Cosmos DB · Healthy baseline |
| [01](challenges/01-connect-agent-and-alerts.md) | Connect the Agent to Alerts | Azure Monitor alerts · Response plans · Review mode |
| [02](challenges/02-investigate-high-cpu.md) | Investigate High CPU | Plan metrics · Traffic correlation · Restart as a fix |
| [03](challenges/03-investigate-cosmos-public-access-disabled.md) | Investigate Cosmos DB Public Access Disabled | Health check · Activity Log · Root cause vs symptom |
| [04](challenges/04-investigate-high-latency.md) | Investigate High Latency | Request vs dependency time · Ruling out causes |

## Requirements

Run every command in Linux Bash. Check the shared [requirements and environment setup](../../README.md#requirements) first, then work through challenge 00 to deploy and run the pre-flight checks.

## Lab resources and access

| Resource | Requirement |
|---|---|
| Azure subscription | Owner, or Contributor plus User Access Administrator (the lab creates role assignments) |
| Azure SRE Agent | Created by Terraform in the lab resource group; the Azure Monitor incident platform, response plans, subagent and skill are applied by `make config-agent` |
| Hosting | Azure App Service (Linux, B1 by default) running .NET 10 |
| Database | Azure Cosmos DB for NoSQL, serverless, Entra-only authentication |
| Monitoring | Log Analytics, Application Insights and three Azure Monitor metric alerts |
| Local tools | Linux Bash, Azure CLI, Terraform 1.5+, .NET 10 SDK, `jq`, `curl` |

## Lab resources

| Path | Purpose |
|---|---|
| [`resources/api`](resources/api) | .NET 10 minimal API with a real Cosmos DB health check and fault switches |
| [`resources/infra`](resources/infra) | Terraform: app, Cosmos DB, monitoring, alerts, SRE Agent |
| [`resources/azure-sre-agent-config`](resources/azure-sre-agent-config) | Incident platform, three response plans, subagent and skill |
| [`resources/scenarios/scripts`](resources/scenarios/scripts) | Scripts that trigger and restore each fault, generate traffic and validate the lab |

## Suggested Agenda

| Block | Challenges | Est. Time | Focus |
|---|---|---:|---|
| Setup | 00-01 | 75-90 min | Deploy, baseline, connect alerts to the agent |
| Incidents | 02-04 | 105-135 min | One fault per challenge, then debrief |

Pre-deploy challenge 00 before the session to save about 30 minutes.

## Working principles

1. **Evidence before conclusions.** Name the metric, log line or resource property behind every claim.
2. **Root cause, not symptom.** A failing health check is a symptom. Find the change behind it.
3. **Review before action.** The agent runs in Review mode: it proposes and you approve.
4. **Undo before you scale.** Reverse the change that caused the problem before adding capacity.
5. **Keep Cosmos DB keyless.** Never fix a failure by turning key-based authentication back on.

## Per-challenge guide

| Ch | Title | Key Concepts | Known Blockers & Hints | Est. Time | Get Unstuck If |
|---|---|---|---|---:|---|
| 00 | Deploy the Incident Lab | Terraform, zip deploy, health baseline | Provider not registered; .NET 10 runtime not available in the region | **45-60 min** | After 20 min if `terraform apply` keeps failing on the same resource |
| 01 | Connect the Agent to Alerts | Incident platform, response plans, Review mode | Role assignments need a few minutes; filter title mismatch | **30-40 min** | When an alert fires but no investigation thread appears |
| 02 | Investigate High CPU | Plan CPU, traffic correlation, restart | Alert needs about 5 min of sustained CPU | **30-40 min** | When the agent proposes scaling up first |
| 03 | Investigate Cosmos DB Public Access Disabled | Health check, Activity Log, 403 vs role gap | Network change takes up to 15 min to apply | **40-55 min** | When the agent blames the app instead of the account change |
| 04 | Investigate High Latency | Request vs dependency time, throttling check | Latency alert needs traffic | **30-40 min** | When no dependency comparison is shown |

## What you produce and how you check it

Each challenge ends with a short written explanation. Only you can supply it. The other criteria check the agent's output.

| Ch | You produce | Checked by |
|---|---|---|
| 00 | A running API with a healthy baseline | `make validate-lab` |
| 01 | Three response plans in Review mode | Agent lists the three plans when asked |
| 02 | An approved CPU fix and a verified recovery | Alert resolves, CPU back to baseline |
| 03 | An approved Cosmos DB fix with the Activity Log link | `/healthz` returns 200 again |
| 04 | An approved latency fix and a ruled-out cause | Response time back to baseline |

## Cleanup

```bash
cd labs/03-app-service-incident-response
make destroy
```

If you deployed with a different SKU (see challenge 00), pass the same `TF_VARS` here.

Deleting a Codespace does not delete Azure resources. Keep your Terraform state until `make destroy` completes.
