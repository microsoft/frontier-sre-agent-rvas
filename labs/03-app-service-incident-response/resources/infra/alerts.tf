# Alert rule names become the incident titles that the SRE Agent response plans match on
# (titleContains). Keep them unique and in sync with azure-sre-agent-config/automations.
# No action group is attached: the agent's Azure Monitor integration picks up fired alerts itself.

resource "azurerm_monitor_metric_alert" "cpu" {
  name                = "App Service High CPU"
  resource_group_name = azurerm_resource_group.main.name
  scopes              = [azurerm_service_plan.main.id]
  description         = "Average App Service plan CPU is above ${var.cpu_alert_threshold_percent}% for 5 minutes."
  severity            = 2
  frequency           = "PT1M"
  window_size         = "PT5M"
  auto_mitigate       = true
  tags                = local.tags

  criteria {
    metric_namespace = "Microsoft.Web/serverfarms"
    metric_name      = "CpuPercentage"
    aggregation      = "Average"
    operator         = "GreaterThan"
    threshold        = var.cpu_alert_threshold_percent
  }
}

# The health check probes /healthz, which queries Cosmos DB, so any Cosmos failure lowers this metric.
resource "azurerm_monitor_metric_alert" "health" {
  name                = "App Service Health Check Failed"
  resource_group_name = azurerm_resource_group.main.name
  scopes              = [azurerm_linux_web_app.api.id]
  description         = "The App Service health check (/healthz, which verifies Cosmos DB) is failing."
  severity            = 1
  frequency           = "PT1M"
  window_size         = "PT5M"
  auto_mitigate       = true
  tags                = local.tags

  criteria {
    metric_namespace = "Microsoft.Web/sites"
    metric_name      = "HealthCheckStatus"
    aggregation      = "Average"
    operator         = "LessThan"
    threshold        = 100
  }
}

resource "azurerm_monitor_metric_alert" "latency" {
  name                = "App Service High Latency"
  resource_group_name = azurerm_resource_group.main.name
  scopes              = [azurerm_linux_web_app.api.id]
  description         = "Average HTTP response time is above ${var.latency_alert_threshold_seconds} seconds for 5 minutes."
  severity            = 2
  frequency           = "PT1M"
  window_size         = "PT5M"
  auto_mitigate       = true
  tags                = local.tags

  criteria {
    metric_namespace = "Microsoft.Web/sites"
    metric_name      = "HttpResponseTime"
    aggregation      = "Average"
    operator         = "GreaterThan"
    threshold        = var.latency_alert_threshold_seconds
  }
}
