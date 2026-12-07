---
title: Deploy the Incident Lab
summary: Deploy a .NET 10 API on App Service with Cosmos DB, monitoring, three alert rules and an Azure SRE Agent, then confirm the healthy baseline.
phase: Setup
group: Foundation
tags:
- Terraform
- App Service
- Cosmos DB
highlight: true
---

# Challenge 00 — Deploy the Incident Lab

> **Capabilities added in this challenge**: App Service API · Cosmos DB · Azure Monitor alerts · SRE Agent resource

## Purpose

* Deploy the application, database, monitoring and agent that every later challenge breaks and investigates.
* Confirm a healthy baseline so you can tell normal from broken.
* Expected time: 45-60 minutes.

## Introduction

The lab app is a small .NET 10 API on Azure App Service. It stores items in Azure Cosmos DB through a managed identity, with no keys. Its `/healthz` endpoint makes a real Cosmos DB call, so a database problem shows up as a failing health check. Three Azure Monitor alert rules watch CPU, health check status and response time.

## Description

Deploy everything with Terraform and zip-deploy the API. Leave the lab in a state where traffic succeeds and no alert is firing.

You will:

* Pass the pre-flight checks
* Deploy the infrastructure, the API and the agent configuration
* Generate traffic and confirm the baseline
* Know where each fault switch lives for later challenges

### Solution steps

Start from the repository root in a Linux shell, signed in to Azure (`az login`).

#### 1. Check prerequisites

```bash
cd labs/03-app-service-incident-response
make preflight
```

The result must show `0 failure(s)`. Register any provider that is not `Registered`, for example `az provider register --namespace Microsoft.DocumentDB`.

#### 2. Deploy the infrastructure

```bash
make infra
```

This creates the resource group `rg-sre-appsvc-rvas`, Log Analytics, Application Insights, a serverless Cosmos DB account, the App Service plan and web app, three alert rules and the SRE Agent. Expect 10-15 minutes. Review the outputs with `make outputs`.

#### 3. Deploy the API and configure the agent

```bash
make deploy-app
make config-agent
```

`make deploy-app` publishes the API, zip-deploys it and waits for `/healthz`. `make config-agent` applies the response plans and skill (challenge 01 explains them).

#### 4. Confirm the baseline

```bash
make validate-lab
make traffic   # let it run for a minute, then Ctrl+C
```

In the Azure portal, open the web app and check that Health check shows all instances healthy.

## Success Criteria

- [ ] `make preflight` reports `0 failure(s)`
- [ ] `curl "$(terraform -chdir=resources/infra output -raw web_app_url)/healthz"` returns `200`
- [ ] `POST /items` and `GET /items` succeed through `make traffic`
- [ ] The three alert rules exist and none is firing
- [ ] **Explain in your own words** (two or three written sentences) — why does `/healthz` call Cosmos DB instead of returning `200` unconditionally?

## Learning Resources

* [Azure App Service health check](https://learn.microsoft.com/azure/app-service/monitor-instances-health-check)
* [Configure role-based access control for Azure Cosmos DB](https://learn.microsoft.com/azure/cosmos-db/how-to-setup-rbac)
* [Azure SRE Agent overview](https://learn.microsoft.com/azure/sre-agent/overview)

## Tips

* The API has no connection string. Its managed identity holds the Cosmos DB Built-in Data Contributor role.
* Admin endpoints for the fault switches need the `X-Admin-Key` header; the scripts read the key from Terraform outputs.

## Hints and notes

> Hidden until you click. Expand a section only when you want it.

<details>
<summary><strong>Background</strong></summary>

* A health check that only proves the process is up hides dependency failures. This one proves the app can reach its database.
* Metric alerts on App Service use two scopes: CPU belongs to the plan, health check and response time belong to the web app.

</details>

<details>
<summary><strong>Expected Output</strong></summary>

* `make validate-lab` ends with `All checks passed.`
* Traffic output shows `201` for POST and `200` for GET.

</details>

<details>
<summary><strong>Common Issues and Hints</strong></summary>

* **Symptom:** Terraform fails registering or creating a resource type. **Fix:** register the provider named in the error and rerun `make infra`.
* **Symptom:** The web app does not start, or the runtime is rejected. **Fix:** confirm .NET 10 is offered in your region with `az webapp list-runtimes --os linux`, or choose another `location`.
* **Symptom:** `terraform apply` fails with `409 ... No available instances` on the App Service plan. **Fix:** the region is out of B1 capacity; rerun with another SKU, for example `make infra TF_VARS='-var=app_service_sku=P0v3'`, and keep the same variable on later runs.
* **Symptom:** The *App Service Health Check Failed* alert fires once right after `make deploy-app`. **Fix:** this is the app restarting during the zip deploy; it resolves on its own after a few minutes.
* **Symptom:** `make deploy-app` times out on `/healthz`. **Fix:** the Cosmos DB role assignment can take a few minutes; run `az webapp log tail -g rg-sre-appsvc-rvas -n <web-app-name>` and retry.
* **Symptom:** Agent creation fails with an authorization error. **Fix:** you need permission to create role assignments on the resource group.

</details>
