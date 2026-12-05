# Commands and queries

Replace `<rg>`, `<app>`, `<plan>` and `<cosmos>` with names from the resource group in the alert.

## Metrics

```bash
# Plan CPU, one-minute grain, last hour
az monitor metrics list --resource <plan-resource-id> --metric CpuPercentage --interval PT1M --aggregation Average --offset 1h

# Health check and response time on the web app
az monitor metrics list --resource <app-resource-id> --metric HealthCheckStatus --interval PT1M --aggregation Average --offset 1h
az monitor metrics list --resource <app-resource-id> --metric HttpResponseTime --interval PT1M --aggregation Average --offset 1h

# Cosmos requests by status code (look for 403 and 429)
az monitor metrics list --resource <cosmos-resource-id> --metric TotalRequests --filter "StatusCode eq '*'" --interval PT1M --aggregation Count --offset 1h
```

## Cosmos DB account

```bash
az cosmosdb show -g <rg> -n <cosmos> --query "{publicNetworkAccess:publicNetworkAccess, disableLocalAuth:disableLocalAuth, privateEndpoints:privateEndpointConnections[].name, ipRules:ipRules}"
az cosmosdb sql role assignment list -g <rg> -a <cosmos> -o table
```

## Activity Log

```bash
az monitor activity-log list -g <rg> --offset 2h --query "[?contains(operationName.value,'DocumentDB') || contains(operationName.value,'Web/sites')].{time:eventTimestamp, op:operationName.localizedValue, caller:caller, status:status.value}" -o table
```

## Web app

```bash
az webapp show -g <rg> -n <app> --query "{state:state, host:defaultHostName}"
az webapp config appsettings list -g <rg> -n <app> --query "[?starts_with(name,'Fault__') || starts_with(name,'Cosmos__')].{name:name, value:value}" -o table
```

## Application Insights (KQL)

```kusto
// Slowest routes
requests
| where timestamp > ago(1h)
| summarize avg_ms = avg(duration), p95_ms = percentile(duration, 95), count() by name
| order by p95_ms desc

// Request time versus Cosmos dependency time
requests | where timestamp > ago(1h)
| summarize request_ms = avg(duration) by bin(timestamp, 5m)
| join kind=inner (
    dependencies | where timestamp > ago(1h) and target contains "documents.azure.com"
    | summarize dependency_ms = avg(duration), failed = countif(success == false) by bin(timestamp, 5m)
  ) on timestamp
| project timestamp, request_ms, dependency_ms, failed

// Exceptions
exceptions | where timestamp > ago(1h)
| project timestamp, type, outerMessage
| order by timestamp desc

// App warnings
traces | where timestamp > ago(2h) and severityLevel >= 2
| project timestamp, message
| order by timestamp desc
```

## Fix commands (write: need approval)

```bash
# Undo disabled public network access on Cosmos DB
az cosmosdb update -g <rg> -n <cosmos> --public-network-access ENABLED

# Reset fault app settings (restarts the app)
az webapp config appsettings set -g <rg> -n <app> --settings Fault__LatencyMs=0 Fault__CpuBurn=false
az webapp restart -g <rg> -n <app>
```
