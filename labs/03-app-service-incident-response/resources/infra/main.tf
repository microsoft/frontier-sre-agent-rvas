data "azurerm_client_config" "current" {}

locals {
  tags = {
    workload        = "sre-appsvc"
    program         = "azure-sre-agent"
    managed-by      = "terraform"
    SecurityControl = "Ignore"
  }
}

resource "random_string" "suffix" {
  length  = 6
  upper   = false
  special = false
}

# Shared secret for the /admin fault endpoints. The scenario scripts read it from the Terraform output.
resource "random_password" "admin_key" {
  length  = 24
  special = false
}

resource "azurerm_resource_group" "main" {
  name     = var.resource_group_name
  location = var.location
  tags     = local.tags
}

resource "azurerm_log_analytics_workspace" "main" {
  name                = "log-sre-appsvc"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name
  sku                 = "PerGB2018"
  retention_in_days   = 30
  tags                = local.tags
}

resource "azurerm_application_insights" "app" {
  name                = "appi-sre-appsvc"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name
  workspace_id        = azurerm_log_analytics_workspace.main.id
  application_type    = "web"
  tags                = local.tags
}

# ── Cosmos DB ────────────────────────────────────────────────────────────────
# Entra-only access: the API uses its managed identity and a data-plane role.
# public_network_access_enabled is the setting the "Cosmos public access" scenario flips.

resource "azurerm_cosmosdb_account" "main" {
  name                = "cosmos-sre-appsvc-${random_string.suffix.result}"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name
  offer_type          = "Standard"
  kind                = "GlobalDocumentDB"

  local_authentication_enabled  = false
  public_network_access_enabled = true

  capabilities {
    name = "EnableServerless"
  }

  consistency_policy {
    consistency_level = "Session"
  }

  geo_location {
    location          = azurerm_resource_group.main.location
    failover_priority = 0
  }

  tags = local.tags
}

resource "azurerm_cosmosdb_sql_database" "main" {
  name                = "incidentdb"
  resource_group_name = azurerm_resource_group.main.name
  account_name        = azurerm_cosmosdb_account.main.name
}

resource "azurerm_cosmosdb_sql_container" "items" {
  name                = "items"
  resource_group_name = azurerm_resource_group.main.name
  account_name        = azurerm_cosmosdb_account.main.name
  database_name       = azurerm_cosmosdb_sql_database.main.name
  partition_key_paths = ["/category"]
}

# Built-in "Cosmos DB Built-in Data Contributor" role.
resource "azurerm_cosmosdb_sql_role_assignment" "api" {
  name                = random_uuid.api_role_assignment.result
  resource_group_name = azurerm_resource_group.main.name
  account_name        = azurerm_cosmosdb_account.main.name
  role_definition_id  = "${azurerm_cosmosdb_account.main.id}/sqlRoleDefinitions/00000000-0000-0000-0000-000000000002"
  principal_id        = azurerm_linux_web_app.api.identity[0].principal_id
  scope               = azurerm_cosmosdb_account.main.id
}

resource "random_uuid" "api_role_assignment" {}

resource "azurerm_monitor_diagnostic_setting" "cosmos" {
  name                       = "to-log-analytics"
  target_resource_id         = azurerm_cosmosdb_account.main.id
  log_analytics_workspace_id = azurerm_log_analytics_workspace.main.id

  enabled_log {
    category = "DataPlaneRequests"
  }

  enabled_metric {
    category = "Requests"
  }
}

# ── App Service ──────────────────────────────────────────────────────────────

resource "azurerm_service_plan" "main" {
  name                = "asp-sre-appsvc"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name
  os_type             = "Linux"
  sku_name            = var.app_service_sku
  tags                = local.tags
}

resource "azurerm_linux_web_app" "api" {
  name                = "app-sre-incident-${random_string.suffix.result}"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name
  service_plan_id     = azurerm_service_plan.main.id
  https_only          = true
  tags                = local.tags

  identity {
    type = "SystemAssigned"
  }

  site_config {
    always_on                         = true
    ftps_state                        = "Disabled"
    health_check_path                 = "/healthz"
    health_check_eviction_time_in_min = 2

    application_stack {
      dotnet_version = "10.0"
    }
  }

  app_settings = {
    APPLICATIONINSIGHTS_CONNECTION_STRING = azurerm_application_insights.app.connection_string
    Cosmos__Endpoint                      = azurerm_cosmosdb_account.main.endpoint
    Cosmos__Database                      = azurerm_cosmosdb_sql_database.main.name
    Cosmos__Container                     = azurerm_cosmosdb_sql_container.items.name
    Admin__Key                            = random_password.admin_key.result
    Fault__LatencyMs                      = "0"
    Fault__CpuBurn                        = "false"
  }
}

resource "azurerm_monitor_diagnostic_setting" "web_app" {
  name                       = "to-log-analytics"
  target_resource_id         = azurerm_linux_web_app.api.id
  log_analytics_workspace_id = azurerm_log_analytics_workspace.main.id

  enabled_log {
    category = "AppServiceHTTPLogs"
  }

  enabled_log {
    category = "AppServiceConsoleLogs"
  }

  enabled_log {
    category = "AppServiceAppLogs"
  }

  enabled_metric {
    category = "AllMetrics"
  }
}
